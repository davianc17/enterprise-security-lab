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

function Read-LabSection {
    param([scriptblock]$Probe)
    try {
        @{ status = 'ok'; records = @(& $Probe) }
    }
    catch {
        # Provider exceptions can contain account names, paths and environment details.
        @{ status = 'error'; records = @() }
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
            if ($matchingRecords.Count -gt 1) { throw 'Ambiguous group.' }
            if ($matchingRecords.Count -eq 1) {
                $group = $matchingRecords[0]
                $groups[$name] = $group
                $groupBySid[$group.SID.Value] = $name
                @{ id = $name; category = [string]$group.GroupCategory }
            }
        }
        if ($sections.ous.status -ne 'ok') { throw 'OU scope unavailable.' }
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
            if ($matchingRecords.Count -gt 1) { throw 'Ambiguous user.' }
            if ($matchingRecords.Count -eq 1) { $users[$name] = $matchingRecords[0] }
        }
        if ($sections.ous.status -ne 'ok') { throw 'OU scope unavailable.' }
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
            if ($shareByName.ContainsKey($share.Name)) { throw 'Ambiguous share.' }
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
                if ($sections.groups.status -ne 'ok') { throw 'Group identities unavailable.' }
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
                throw 'The expected share root is not a regular directory.'
            }
            try { $folder = Get-Item -LiteralPath $path }
            catch [System.Management.Automation.ItemNotFoundException] { return }
            if (!$folder.PSIsContainer -or ($folder.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
                throw 'The expected directory is not a regular directory.'
            }
            if ($sections.groups.status -ne 'ok') { throw 'Group identities unavailable.' }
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
        if ($guest.Count -ne 1) { throw 'Built-in Guest account could not be located.' }
        @{ id = 'guest-enabled'; value = [bool]$guest[0].Enabled }
    }
    $sections['security:audit'] = Read-LabSection {
        $audit = & auditpol.exe /get /category:* /r
        if ($LASTEXITCODE -ne 0) { throw 'Audit policy query failed.' }
        $subcategories = @{
            'audit-logon' = '0cce9215-69ae-11d9-bed3-505054503030'
            'audit-account-lockout' = '0cce9217-69ae-11d9-bed3-505054503030'
            'audit-user-management' = '0cce9235-69ae-11d9-bed3-505054503030'
            'audit-security-group-management' = '0cce9237-69ae-11d9-bed3-505054503030'
            'audit-process-creation' = '0cce922b-69ae-11d9-bed3-505054503030'
        }
        $rows = @($audit | ConvertFrom-Csv -Header Machine,Target,Subcategory,Guid,Inclusion,Exclusion,Value)
        foreach ($id in $subcategories.Keys) {
            $matchingRecords = @($rows | Where-Object { $_.Guid -and $_.Guid.Trim('{}') -eq $subcategories[$id] })
            if ($matchingRecords.Count -ne 1 -or $matchingRecords[0].Value -notmatch '^[0-3]$') { throw 'Unrecognized audit policy CSV.' }
            @{ id = $id; value = [int]$matchingRecords[0].Value }
        }
    }
}
[ordered]@{ schemaVersion = 1; scope = $manifest.domain; role = $Role; sections = $sections } |
    ConvertTo-Json -Depth 12
