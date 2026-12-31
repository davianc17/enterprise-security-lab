#requires -Version 5.1
[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [ValidateSet('DC-01', 'WS-01')]
    [string]$Role,
    [string]$ManifestPath = (Join-Path $PSScriptRoot '../../config/lab-desired.v1.json')
)

$ErrorActionPreference = 'Stop'
$manifest = Get-Content -Raw -LiteralPath $ManifestPath -Encoding UTF8 | ConvertFrom-Json
if ($manifest.schemaVersion -ne 1 -or $env:COMPUTERNAME -ne $Role -or
    $manifest.domain -ne 'corp.sentinel.test' -or $manifest.controller -ne 'DC-01' -or
    $manifest.workstation -ne 'WS-01' -or
    $manifest.managedOu -ne 'ou=sentinel,dc=corp,dc=sentinel,dc=test' -or
    $manifest.shareRoot -ne 'C:\DepartmentShares') {
    throw 'The selected role, host or managed lab scope does not match the collector.'
}

function New-LabCollectionError {
    param(
        [Parameter(Mandatory)][string]$Code,
        [Parameter(Mandatory)][string]$Message,
        [int]$ExitCode,
        [string]$Subcategory
    )
    $exception = [InvalidOperationException]::new($Message)
    $exception.Data['LabErrorCode'] = $Code
    if ($PSBoundParameters.ContainsKey('ExitCode')) { $exception.Data['LabExitCode'] = $ExitCode }
    if ($PSBoundParameters.ContainsKey('Subcategory')) { $exception.Data['LabSubcategoryId'] = $Subcategory }
    $exception
}

function Read-LabSection {
    param([scriptblock]$Probe)
    $allowedErrorCodes = @(
        'probe_exception'
        'auditpol_exit_nonzero'
        'auditpol_empty_output'
        'auditpol_invalid_header'
        'auditpol_malformed_csv'
        'auditpol_invalid_columns'
        'auditpol_invalid_guid'
        'auditpol_invalid_target'
        'auditpol_missing_subcategory'
        'auditpol_duplicate_subcategory'
        'auditpol_ambiguous_value'
        'auditpol_invalid_value'
        'ambiguous_group'
        'ambiguous_user'
        'ambiguous_share'
        'ou_scope_unavailable'
        'group_identities_unavailable'
        'invalid_share_root'
        'invalid_share_directory'
        'guest_account_not_found'
    )
    $allowedExceptionTypes = @(
        'System.InvalidOperationException'
        'System.Management.Automation.RuntimeException'
        'System.Management.Automation.CommandNotFoundException'
        'System.Management.Automation.ItemNotFoundException'
        'System.Management.Automation.PSArgumentException'
        'System.UnauthorizedAccessException'
        'System.Security.SecurityException'
        'System.IO.IOException'
        'System.ComponentModel.Win32Exception'
        'Microsoft.ActiveDirectory.Management.ADIdentityNotFoundException'
        'Microsoft.ActiveDirectory.Management.ADServerDownException'
        'Microsoft.ActiveDirectory.Management.ADException'
        'Microsoft.Management.Infrastructure.CimException'
        'UnknownException'
    )
    $allowedSubcategories = @(
        'audit-logon'
        'audit-account-lockout'
        'audit-user-management'
        'audit-security-group-management'
        'audit-process-creation'
    )
    try {
        @{ status = 'ok'; records = @(& $Probe) }
    }
    catch {
        # Provider exceptions can contain account names, paths and environment details.
        $rawExceptionType = $_.Exception.GetType().FullName
        $exceptionType = if ([Array]::IndexOf($allowedExceptionTypes, $rawExceptionType) -ge 0) {
            $rawExceptionType
        } else { 'UnknownException' }
        $rawErrorCode = if ($_.Exception.Data -and $_.Exception.Data.Contains('LabErrorCode')) {
            $_.Exception.Data['LabErrorCode']
        } else {
            'probe_exception'
        }
        $errorCode = if ($rawErrorCode -is [string] -and [Array]::IndexOf($allowedErrorCodes, $rawErrorCode) -ge 0) {
            $rawErrorCode
        } else { 'probe_exception' }
        $diagnostic = @{
            code = $errorCode
            exceptionType = $exceptionType
        }
        if ($_.Exception.Data -and $_.Exception.Data.Contains('LabExitCode')) {
            $exitCode = $_.Exception.Data['LabExitCode']
            if (($exitCode -is [int] -or $exitCode -is [long]) -and
                $exitCode -ge [int]::MinValue -and $exitCode -le [int]::MaxValue) {
                $diagnostic.exitCode = [int]$exitCode
            }
        }
        if ($_.Exception.Data -and $_.Exception.Data.Contains('LabSubcategoryId')) {
            $subId = $_.Exception.Data['LabSubcategoryId']
            if ($subId -is [string] -and [Array]::IndexOf($allowedSubcategories, $subId) -ge 0) {
                $diagnostic.subcategory = $subId
            }
        }
        @{ status = 'error'; records = @(); error = $diagnostic }
    }
}

function ConvertFrom-LabAuditCsv {
    param([object[]]$Lines)
    $inclusionMap = [hashtable]::new(@{
        'no auditing' = 0
        'success' = 1
        'failure' = 2
        'success and failure' = 3
    }, [StringComparer]::OrdinalIgnoreCase)
    $subcategories = [ordered]@{
        'audit-logon' = '0cce9215-69ae-11d9-bed3-505054503030'
        'audit-account-lockout' = '0cce9217-69ae-11d9-bed3-505054503030'
        'audit-user-management' = '0cce9235-69ae-11d9-bed3-505054503030'
        'audit-security-group-management' = '0cce9237-69ae-11d9-bed3-505054503030'
        'audit-process-creation' = '0cce922b-69ae-11d9-bed3-505054503030'
    }
    $header6 = @('machine name', 'policy target', 'subcategory', 'subcategory guid', 'inclusion setting', 'exclusion setting')
    $header7 = $header6 + 'setting value'

    $text = (@($Lines | ForEach-Object { [string]$_ }) -join "`n")
    if ($text.Trim().Length -eq 0) {
        throw (New-LabCollectionError -Code 'auditpol_empty_output' -Message 'Audit policy CSV is empty.')
    }
    if ($text -match '[\x00-\x08\x0B\x0C\x0E-\x1F\x7F]') {
        throw (New-LabCollectionError -Code 'auditpol_malformed_csv' -Message 'Unexpected control character in audit policy CSV.')
    }

    # A final newline lets the same boundary logic close the last row with or without
    # a line ending. A blank separator has no delimiters or quoted fields.
    $text += "`n"
    $rows = [System.Collections.Generic.List[string[]]]::new()
    $fields = [System.Collections.Generic.List[string]]::new()
    $field = [System.Text.StringBuilder]::new()
    $inQuotes = $false
    $justClosedQuote = $false
    $fieldStarted = $false
    $len = $text.Length
    $i = 0

    while ($i -lt $len) {
        $ch = $text[$i]
        if ($inQuotes) {
            if ($ch -eq '"') {
                if (($i + 1) -lt $len -and $text[$i + 1] -eq '"') {
                    [void]$field.Append('"')
                    $i += 2
                    continue
                }
                $inQuotes = $false
                $justClosedQuote = $true
                $i++
                continue
            }
            [void]$field.Append($ch)
            $i++
            continue
        }

        if ($ch -eq '"') {
            if ($fieldStarted -or $justClosedQuote) {
                throw (New-LabCollectionError -Code 'auditpol_malformed_csv' -Message 'Unexpected quote in audit policy CSV.')
            }
            $inQuotes = $true
            $fieldStarted = $true
            $i++
            continue
        }
        if ($ch -eq ',') {
            $fields.Add($field.ToString())
            [void]$field.Clear()
            $justClosedQuote = $false
            $fieldStarted = $false
            $i++
            continue
        }
        if ($ch -eq "`r" -or $ch -eq "`n") {
            if ($ch -eq "`r" -and ($i + 1) -lt $len -and $text[$i + 1] -eq "`n") {
                $i++
            }
            if ($fields.Count -gt 0 -or $justClosedQuote -or $field.ToString().Trim().Length -gt 0) {
                $fields.Add($field.ToString())
                $rows.Add($fields.ToArray())
            }
            $fields.Clear()
            [void]$field.Clear()
            $justClosedQuote = $false
            $fieldStarted = $false
            $i++
            continue
        }
        if ($justClosedQuote) {
            throw (New-LabCollectionError -Code 'auditpol_malformed_csv' -Message 'Unexpected character after closing quote in audit policy CSV.')
        }
        [void]$field.Append($ch)
        $fieldStarted = $true
        $i++
    }
    if ($inQuotes) {
        throw (New-LabCollectionError -Code 'auditpol_malformed_csv' -Message 'Unterminated quoted field in audit policy CSV.')
    }
    if ($rows.Count -eq 0) {
        throw (New-LabCollectionError -Code 'auditpol_empty_output' -Message 'Audit policy CSV is empty.')
    }

    $headerRow = @($rows[0] | ForEach-Object { $_.Trim() })
    $headerText = $headerRow -join '|'
    $expectedColumns = 0
    if ($headerRow.Count -eq 6 -and [string]::Equals($headerText, ($header6 -join '|'), [StringComparison]::OrdinalIgnoreCase)) {
        $expectedColumns = 6
    }
    elseif ($headerRow.Count -eq 7 -and [string]::Equals($headerText, ($header7 -join '|'), [StringComparison]::OrdinalIgnoreCase)) {
        $expectedColumns = 7
    }
    else {
        throw (New-LabCollectionError -Code 'auditpol_invalid_header' -Message 'Unrecognized audit policy CSV header.')
    }

    $idsByGuid = @{}
    foreach ($id in $subcategories.Keys) { $idsByGuid[$subcategories[$id]] = $id }
    $rowsByGuid = @{}
    $guidDigits = '[0-9A-Fa-f]{8}-(?:[0-9A-Fa-f]{4}-){3}[0-9A-Fa-f]{12}'
    for ($idx = 1; $idx -lt $rows.Count; $idx++) {
        $row = $rows[$idx]
        if ($row.Count -ne $expectedColumns) {
            throw (New-LabCollectionError -Code 'auditpol_invalid_columns' -Message 'Unexpected audit policy CSV column count.')
        }
        $guidField = $row[3].Trim()
        if ($guidField -cnotmatch "\A(?:$guidDigits|\{$guidDigits\})\z") {
            throw (New-LabCollectionError -Code 'auditpol_invalid_guid' -Message 'Invalid audit policy subcategory GUID.')
        }
        $guid = $guidField.Trim('{}').ToLowerInvariant()
        $id = $idsByGuid[$guid]
        if ($rowsByGuid.ContainsKey($guid)) {
            throw (New-LabCollectionError -Code 'auditpol_duplicate_subcategory' -Message 'Duplicate audit policy subcategory.' -Subcategory $id)
        }
        if (![string]::Equals($row[1].Trim(), 'System', [StringComparison]::OrdinalIgnoreCase)) {
            throw (New-LabCollectionError -Code 'auditpol_invalid_target' -Message 'Audit policy target must be System.' -Subcategory $id)
        }
        $rowsByGuid[$guid] = $row
    }
    if ($rowsByGuid.Count -eq 0) {
        throw (New-LabCollectionError -Code 'auditpol_empty_output' -Message 'Audit policy CSV contains no data rows.')
    }

    foreach ($id in $subcategories.Keys) {
        $row = $rowsByGuid[$subcategories[$id]]
        if ($null -eq $row) {
            throw (New-LabCollectionError -Code 'auditpol_missing_subcategory' -Message 'Audit policy subcategory missing.' -Subcategory $id)
        }
        if ($row[5].Trim().Length -gt 0) {
            throw (New-LabCollectionError -Code 'auditpol_ambiguous_value' -Message 'Non-empty audit policy exclusion setting.' -Subcategory $id)
        }
        $rawInclusion = $row[4].Trim()
        $mappedInclusion = $null
        if ($rawInclusion.Length -gt 0) {
            if (-not $inclusionMap.ContainsKey($rawInclusion)) {
                throw (New-LabCollectionError -Code 'auditpol_invalid_value' -Message 'Unrecognized audit policy inclusion setting.' -Subcategory $id)
            }
            $mappedInclusion = $inclusionMap[$rawInclusion]
        }

        if ($expectedColumns -eq 7) {
            $rawValue = $row[6].Trim()
            if ($rawValue -notmatch '^[0-3]$') {
                throw (New-LabCollectionError -Code 'auditpol_invalid_value' -Message 'Missing or invalid numeric audit policy value.' -Subcategory $id)
            }
            $resolvedValue = [int]$rawValue
            if ($null -ne $mappedInclusion -and $mappedInclusion -ne $resolvedValue) {
                throw (New-LabCollectionError -Code 'auditpol_ambiguous_value' -Message 'Audit policy inclusion and numeric value disagree.' -Subcategory $id)
            }
        }
        else {
            if ($null -eq $mappedInclusion) {
                throw (New-LabCollectionError -Code 'auditpol_invalid_value' -Message 'Missing or unrecognized audit policy inclusion setting.' -Subcategory $id)
            }
            $resolvedValue = $mappedInclusion
        }
        @{ id = $id; value = $resolvedValue }
    }
}

function Protect-LabIdentifier {
    param([string]$Value, [string[]]$Approved)
    if ($Value -in $Approved) { return $Value }
    $algorithm = [Security.Cryptography.SHA256]::Create()
    try {
        $bytes = [Text.Encoding]::UTF8.GetBytes($Value.Trim().ToLowerInvariant())
        'unlisted-' + [BitConverter]::ToString($algorithm.ComputeHash($bytes)).Replace('-', '').ToLowerInvariant()
    }
    finally { $algorithm.Dispose() }
}

function Get-LabMembershipRecord {
    param([string]$Group, [switch]$Recursive)
    foreach ($member in Get-ADGroupMember -Identity $Group -Server $controller -Recursive:$Recursive) {
        @{
            id = Protect-LabIdentifier $member.SamAccountName $approvedUsers
            type = $member.ObjectClass
        }
    }
}

function ConvertTo-LabPrincipal {
    param($Identity)
    $reference = if ($Identity -is [Security.Principal.IdentityReference]) {
        $Identity
    } elseif ([string]$Identity -match '^S-1-(?:\d+-)+\d+$') {
        [Security.Principal.SecurityIdentifier]::new([string]$Identity)
    } else {
        New-Object Security.Principal.NTAccount -ArgumentList ([string]$Identity)
    }
    try { $sid = $reference.Translate([Security.Principal.SecurityIdentifier]).Value }
    catch [Security.Principal.IdentityNotMappedException] { return (Protect-LabIdentifier ([string]$Identity)) }
    if ($groupBySid.ContainsKey($sid)) { return $groupBySid[$sid] }
    Protect-LabIdentifier $sid @('S-1-5-18', 'S-1-5-32-544')
}

$sections = [ordered]@{}
if ($Role -eq 'DC-01') {
    $controller = "$Role.$($manifest.domain)"
    $domain = Get-ADDomain -Identity $manifest.domain -Server $controller
    if ($domain.DNSRoot -ne $manifest.domain) { throw 'Directory scope mismatch.' }
    $approvedUsers = @($manifest.sections.users.id)
    $approvedGroups = @($manifest.sections.groups.id)
    $approvedOus = @($manifest.sections.ous.id)
    $approvedShares = @($manifest.sections.shares.id)
    $base = $manifest.managedOu

    $sections.ous = Read-LabSection {
        $roots = @(Get-ADOrganizationalUnit -Filter * -SearchBase $domain.DistinguishedName -SearchScope OneLevel -Server $controller |
            Where-Object DistinguishedName -eq $base)
        foreach ($root in $roots) {
            Get-ADOrganizationalUnit -Filter * -SearchBase $root.DistinguishedName -SearchScope Subtree -Server $controller |
                ForEach-Object { @{ id = Protect-LabIdentifier $_.DistinguishedName $approvedOus } }
        }
    }
    $groupBySid = @{}
    $groups = @{}
    $sections.groups = Read-LabSection {
        foreach ($name in $approvedGroups) {
            $matchingRecords = @(Get-ADGroup -Filter { SamAccountName -eq $name } -Server $controller)
            if ($matchingRecords.Count -gt 1) { throw (New-LabCollectionError -Code 'ambiguous_group' -Message 'Ambiguous group.') }
            if ($matchingRecords.Count -eq 1) {
                $group = $matchingRecords[0]
                $groups[$name] = $group
                $groupBySid[$group.SID.Value] = $name
                @{ id = $name; category = [string]$group.GroupCategory }
            }
        }
        if ($sections.ous.status -ne 'ok') { throw (New-LabCollectionError -Code 'ou_scope_unavailable' -Message 'OU scope unavailable.') }
        if ($base -in $sections.ous.records.id) {
            Get-ADGroup -Filter * -SearchBase $base -Server $controller |
                Where-Object SamAccountName -NotIn $approvedGroups |
                ForEach-Object { @{ id = Protect-LabIdentifier $_.SamAccountName; category = [string]$_.GroupCategory } }
        }
    }
    $sections.users = Read-LabSection {
        $users = @{}
        foreach ($name in $approvedUsers) {
            $matchingRecords = @(Get-ADUser -Filter { SamAccountName -eq $name } -Server $controller -Properties Department)
            if ($matchingRecords.Count -gt 1) { throw (New-LabCollectionError -Code 'ambiguous_user' -Message 'Ambiguous user.') }
            if ($matchingRecords.Count -eq 1) { $users[$name] = $matchingRecords[0] }
        }
        if ($sections.ous.status -ne 'ok') { throw (New-LabCollectionError -Code 'ou_scope_unavailable' -Message 'OU scope unavailable.') }
        if ($base -in $sections.ous.records.id) {
            foreach ($user in Get-ADUser -Filter * -SearchBase $base -Server $controller -Properties Department) {
                $users[$user.SamAccountName] = $user
            }
        }
        foreach ($user in $users.Values) {
            $known = $user.SamAccountName -in $approvedUsers
            $parent = $user.DistinguishedName -replace '^(?:\\.|[^,])+,', ''
            $department = if ($known -and $user.Department -in @('IT','HR','Finance','Operations')) {
                $user.Department
            } else { 'unlisted' }
            @{
                id = Protect-LabIdentifier $user.SamAccountName $approvedUsers
                ou = Protect-LabIdentifier $parent $approvedOus
                department = $department
                enabled = [bool]$user.Enabled
            }
        }
    }
    foreach ($name in $approvedGroups) {
        if ($sections.groups.status -ne 'ok' -or !$groups.ContainsKey($name)) {
            $status = if ($sections.groups.status -eq 'ok') { 'skipped' } else { 'error' }
            $sections["direct:$name"] = @{ status = $status; records = @() }
            $sections["recursive:$name"] = @{ status = $status; records = @() }
            continue
        }
        $sections["direct:$name"] = Read-LabSection { Get-LabMembershipRecord $name }
        $sections["recursive:$name"] = Read-LabSection { Get-LabMembershipRecord $name -Recursive }
    }

    $shareByName = @{}
    $sections.shares = Read-LabSection {
        $rootPrefix = $manifest.shareRoot.TrimEnd('\') + '\'
        foreach ($share in Get-SmbShare) {
            $underRoot = $share.Path -and (
                $share.Path.TrimEnd('\') -eq $manifest.shareRoot -or
                $share.Path.StartsWith($rootPrefix, [StringComparison]::OrdinalIgnoreCase)
            )
            if ($share.Name -notin $approvedShares -and !$underRoot) { continue }
            if ($shareByName.ContainsKey($share.Name)) { throw (New-LabCollectionError -Code 'ambiguous_share' -Message 'Ambiguous share.') }
            $shareByName[$share.Name] = $share
            $knownPath = $share.Path -eq (Join-Path $manifest.shareRoot $share.Name)
            $path = if ($share.Name -in $approvedShares -and $knownPath) { $share.Path } else { 'unlisted-path' }
            @{ id = Protect-LabIdentifier $share.Name $approvedShares
                path = $path; enumeration = [string]$share.FolderEnumerationMode }
        }
    }
    foreach ($name in $approvedShares) {
        $key = $name.ToLowerInvariant()
        if ($sections.shares.status -ne 'ok' -or !$shareByName.ContainsKey($name)) {
            $status = if ($sections.shares.status -eq 'ok') { 'skipped' } else { 'error' }
            $sections["smb:$key"] = @{ status = $status; records = @() }
        } else {
            $sections["smb:$key"] = Read-LabSection {
                if ($sections.groups.status -ne 'ok') { throw (New-LabCollectionError -Code 'group_identities_unavailable' -Message 'Group identities unavailable.') }
                @{ id = $name; entries = @(Get-SmbShareAccess -Name $name | ForEach-Object {
                    @{ principal = ConvertTo-LabPrincipal $_.AccountName; rights = [string]$_.AccessRight; type = [string]$_.AccessControlType }
                }) }
            }
        }
        $sections["ntfs:$key"] = Read-LabSection {
            $path = Join-Path $manifest.shareRoot $name
            try { $root = Get-Item -LiteralPath $manifest.shareRoot }
            catch [System.Management.Automation.ItemNotFoundException] { return }
            if (!$root.PSIsContainer -or ($root.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
                throw (New-LabCollectionError -Code 'invalid_share_root' -Message 'The expected share root is not a regular directory.')
            }
            try { $folder = Get-Item -LiteralPath $path }
            catch [System.Management.Automation.ItemNotFoundException] { return }
            if (!$folder.PSIsContainer -or ($folder.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
                throw (New-LabCollectionError -Code 'invalid_share_directory' -Message 'The expected directory is not a regular directory.')
            }
            if ($sections.groups.status -ne 'ok') { throw (New-LabCollectionError -Code 'group_identities_unavailable' -Message 'Group identities unavailable.') }
            $acl = Get-Acl -LiteralPath $folder.FullName
            @{ id = $name; entries = @($acl.GetAccessRules($true, $true, [Security.Principal.SecurityIdentifier]) | ForEach-Object {
                @{ principal = ConvertTo-LabPrincipal $_.IdentityReference; rights = [int]$_.FileSystemRights
                    type = [string]$_.AccessControlType; inherited = [bool]$_.IsInherited
                    inheritanceFlags = [int]$_.InheritanceFlags; propagationFlags = [int]$_.PropagationFlags }
            }) }
        }
    }
} else {
    $sections['security:firewall'] = Read-LabSection {
        foreach ($firewallProfile in Get-NetFirewallProfile -PolicyStore ActiveStore) {
            @{ id = "firewall-$($firewallProfile.Name)"; value = ($firewallProfile.Enabled -eq 'True') }
        }
    }
    $sections['security:policy'] = Read-LabSection {
        $settings = @{
            'script-block-logging' = @('HKLM:\SOFTWARE\Policies\Microsoft\Windows\PowerShell\ScriptBlockLogging','EnableScriptBlockLogging')
            'inactivity-seconds' = @('HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System','InactivityTimeoutSecs')
            'advanced-audit-override' = @('HKLM:\SYSTEM\CurrentControlSet\Control\Lsa','SCENoApplyLegacyAuditPolicy')
        }
        foreach ($id in $settings.Keys) {
            $location, $property = $settings[$id]
            $value = try { Get-ItemPropertyValue -LiteralPath $location -Name $property }
            catch [System.Management.Automation.ItemNotFoundException] { 0 }
            catch [System.Management.Automation.PSArgumentException] { 0 }
            @{ id = $id; value = [int]$value }
        }
        $guest = @(Get-LocalUser | Where-Object { $_.SID.Value -match '-501$' })
        if ($guest.Count -ne 1) { throw (New-LabCollectionError -Code 'guest_account_not_found' -Message 'Built-in Guest account could not be located.') }
        @{ id = 'guest-enabled'; value = [bool]$guest[0].Enabled }
    }
    $sections['security:audit'] = Read-LabSection {
        $previousPref = $ErrorActionPreference
        try {
            $ErrorActionPreference = 'Continue'
            $audit = & auditpol.exe /get /category:* /r 2>$null
        }
        finally {
            $ErrorActionPreference = $previousPref
        }
        if ($LASTEXITCODE -ne 0) {
            throw (New-LabCollectionError -Code 'auditpol_exit_nonzero' -Message 'Audit policy query failed.' -ExitCode $LASTEXITCODE)
        }
        ConvertFrom-LabAuditCsv -Lines @($audit)
    }
}
[ordered]@{ schemaVersion = 1; scope = $manifest.domain; role = $Role; sections = $sections } |
    ConvertTo-Json -Depth 12
