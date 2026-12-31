#requires -Version 5.1
[CmdletBinding()]
param(
    [ValidateSet('DC-01', 'WS-01')]
    [string]$Role,
    [string]$InterfaceAlias
)

function Invoke-LabCheck {
    param(
        [string]$Id,
        [string]$Expected,
        [scriptblock]$Probe
    )
    $result = [ordered]@{ id = $Id; expected = $Expected; status = 'ERROR'; observed = $null }
    try {
        $ErrorActionPreference = 'Stop'
        $observation = & $Probe
        $result.status = $observation.status
        $result.observed = $observation.observed
    }
    catch {
        $result.observed = $_.Exception.Message
    }
    [pscustomobject]$result
}

function Compare-LabValue {
    param([bool]$ConditionMet, $Observed)
    $status = if ($ConditionMet) { 'PASS' } else { 'FAIL' }
    @{ status = $status; observed = $Observed }
}

function Read-LabCommand {
    param([string]$Name, [string[]]$Arguments)
    $output = & $Name @Arguments
    if ($LASTEXITCODE -ne 0) {
        throw "$Name returned exit code $LASTEXITCODE"
    }
    $output -join [Environment]::NewLine
}

function Invoke-LabWindows {
    param([string]$Role, [string]$InterfaceAlias)
    $domain = 'corp.sentinel.test'
    $dcAddress = '192.168.50.10'
    $address = if ($Role -eq 'DC-01') { $dcAddress } else { '192.168.50.20' }

    Invoke-LabCheck 'host' $Role {
        Compare-LabValue ($env:COMPUTERNAME -eq $Role) $env:COMPUTERNAME
    }
    if ($env:COMPUTERNAME -ne $Role) { return }

    Invoke-LabCheck 'corplab-address' "$address/24; no IPv4 default route on CorpLab" {
        $addresses = @(Get-NetIPAddress -InterfaceAlias $InterfaceAlias -AddressFamily IPv4 -ErrorAction Stop | Where-Object { $null -ne $_ })
        $routes = @(Get-NetRoute -InterfaceAlias $InterfaceAlias -AddressFamily IPv4 -ErrorAction Stop | Where-Object { $null -ne $_ })
        if ($addresses.Count -eq 0) {
            return @{ status = 'ERROR'; observed = "No IPv4 address data returned for interface '$InterfaceAlias'." }
        }
        $expectedAddress = @($addresses | Where-Object { $_.IPAddress -eq $address -and $_.PrefixLength -eq 24 })
        $defaultRoutes = @($routes | Where-Object DestinationPrefix -eq '0.0.0.0/0')
        Compare-LabValue ($expectedAddress.Count -eq 1 -and $defaultRoutes.Count -eq 0) @{
            addresses = @($addresses | ForEach-Object { "$($_.IPAddress)/$($_.PrefixLength)" })
            defaultRoutes = @($defaultRoutes | Select-Object -ExpandProperty NextHop)
        }
    }
    $dnsExpected = if ($Role -eq 'DC-01') {
        "CorpLab IPv4 DNS uses $dcAddress (or loopback 127.0.0.1 on DC-01)"
    } else {
        "CorpLab IPv4 DNS uses $dcAddress"
    }
    Invoke-LabCheck 'dns-client' $dnsExpected {
        $rawDns = @(Get-DnsClientServerAddress -InterfaceAlias $InterfaceAlias -AddressFamily IPv4 -ErrorAction Stop | Where-Object { $null -ne $_ })
        if ($rawDns.Count -eq 0) {
            return @{ status = 'ERROR'; observed = "No DNS client interface returned for '$InterfaceAlias'." }
        }
        $servers = @($rawDns | ForEach-Object { $_.ServerAddresses } | Where-Object { $null -ne $_ })
        $valid = if ($Role -eq 'DC-01') {
            $unexpected = @($servers | Where-Object { $_ -notin @($dcAddress, '127.0.0.1') })
            $servers.Count -ge 1 -and $unexpected.Count -eq 0
        } else {
            $servers.Count -eq 1 -and $servers[0] -eq $dcAddress
        }
        Compare-LabValue $valid $servers
    }
    Invoke-LabCheck 'ad-dns' "DC-01 A and LDAP SRV records resolve through $dcAddress" {
        $hostRecords = @(Resolve-DnsName "dc-01.$domain" -Server $dcAddress -Type A -DnsOnly)
        $srvRecords = @(Resolve-DnsName "_ldap._tcp.dc._msdcs.$domain" -Server $dcAddress -Type SRV -DnsOnly)
        $addresses = @($hostRecords | Where-Object Type -eq A | ForEach-Object IPAddress)
        $targets = @($srvRecords | Where-Object Type -eq SRV | ForEach-Object { $_.NameTarget.TrimEnd('.') })
        Compare-LabValue (($addresses -contains $dcAddress) -and ($targets -contains "dc-01.$domain")) @{
            addresses = $addresses; ldapTargets = $targets
        }
    }
    Invoke-LabCheck 'firewall-profiles' 'Domain, Private and Public enabled' {
        $profiles = @(Get-NetFirewallProfile -PolicyStore ActiveStore)
        $enabled = @($profiles | Where-Object { $_.Enabled -eq 'True' } | ForEach-Object Name)
        Compare-LabValue (('Domain' -in $enabled) -and ('Private' -in $enabled) -and ('Public' -in $enabled)) $enabled
    }
    Invoke-LabCheck 'icmp-rule' 'Enabled inbound allow rule for ICMPv4 echo from CorpLab only' {
        $rules = @(Get-NetFirewallRule -DisplayName 'CorpLab - Allow ICMPv4 Echo' -PolicyStore ActiveStore)
        $details = @(foreach ($rule in $rules) {
            $port = $rule | Get-NetFirewallPortFilter
            $filter = $rule | Get-NetFirewallAddressFilter
            [pscustomobject]@{
                enabled = [string]$rule.Enabled; direction = [string]$rule.Direction; action = [string]$rule.Action
                protocol = [string]$port.Protocol; type = @($port.IcmpType); remote = @($filter.RemoteAddress)
            }
        })
        $scoped = @($details | Where-Object {
            $_.enabled -eq 'True' -and $_.direction -eq 'Inbound' -and $_.action -eq 'Allow' -and
            $_.protocol -in 'ICMPv4', '1' -and $_.type.Count -eq 1 -and $_.type[0] -in '8', '8:*' -and
            $_.remote.Count -eq 1 -and $_.remote[0] -in '192.168.50.0/24', '192.168.50.0/255.255.255.0'
        })
        Compare-LabValue ($details.Count -eq 1 -and $scoped.Count -eq 1) $details
    }
    Invoke-LabCheck 'wazuh-agent-service' 'WazuhSvc running' {
        $service = Get-Service -Name WazuhSvc
        Compare-LabValue ($service.Status -eq 'Running') ([string]$service.Status)
    }
    Invoke-LabCheck 'time-source' 'Operator verifies source and measured clock offset' {
        @{ status = 'SKIP'; observed = (Read-LabCommand w32tm.exe @('/query', '/source')) }
    }

    if ($Role -eq 'DC-01') {
        Invoke-LabCheck 'dc-services' 'NTDS, DNS and Netlogon running; SYSVOL and NETLOGON shared' {
            $services = @(Get-Service -Name NTDS, DNS, Netlogon)
            $shares = @(Get-SmbShare -Name SYSVOL, NETLOGON)
            Compare-LabValue ($services.Count -eq 3 -and @($services | Where-Object Status -ne Running).Count -eq 0 -and $shares.Count -eq 2) @{
                services = @($services | Select-Object Name, @{ Name = 'Status'; Expression = { [string]$_.Status } })
                shares = @($shares | ForEach-Object Name)
            }
        }
        $departments = [ordered]@{ IT = 5; HR = 4; Finance = 6; Operations = 10 }
        foreach ($department in $departments.Keys) {
            Invoke-LabCheck "ad-membership-$department" "$($departments[$department]) enabled departmental accounts with matching direct group membership" {
                $base = (Get-ADDomain -Identity $domain).DistinguishedName
                $users = @(Get-ADUser -Filter * -SearchBase "OU=$department,OU=Sentinel,$base" -SearchScope OneLevel -Properties Department)
                $members = @(Get-ADGroupMember -Identity "SG-$department")
                $membershipMatches = $users.Count -eq $departments[$department] -and $members.Count -eq $users.Count
                foreach ($user in $users) {
                    if (!$user.Enabled -or $user.Department -ne $department -or $user.DistinguishedName -notin $members.DistinguishedName) {
                        $membershipMatches = $false
                    }
                }
                Compare-LabValue $membershipMatches @{ users = $users.Count; directMembers = $members.Count }
            }
            Invoke-LabCheck "share-$department" 'Expected path, access-based enumeration and department SMB Change grant' {
                $share = Get-SmbShare -Name $department
                $access = @(Get-SmbShareAccess -Name $department)
                $grant = @($access | Where-Object {
                    $_.AccountName -eq "SENTINEL\SG-$department" -and $_.AccessRight -eq 'Change' -and $_.AccessControlType -eq 'Allow'
                })
                Compare-LabValue ($share.Path -eq "C:\DepartmentShares\$department" -and $share.FolderEnumerationMode -eq 'AccessBased' -and $grant.Count -eq 1) @{
                    path = $share.Path; enumeration = [string]$share.FolderEnumerationMode; matchingGrant = $grant.Count
                }
            }
            Invoke-LabCheck "ntfs-$department" 'Operator reviews complete effective SMB and NTFS permissions' {
                $acl = Get-Acl -LiteralPath "C:\DepartmentShares\$department"
                @{ status = 'SKIP'; observed = @{
                    inheritanceProtected = $acl.AreAccessRulesProtected
                    rules = @($acl.Access | Select-Object @{ Name = 'identity'; Expression = { $_.IdentityReference.Value } },
                        @{ Name = 'rights'; Expression = { [string]$_.FileSystemRights } },
                        @{ Name = 'type'; Expression = { [string]$_.AccessControlType } }, IsInherited)
                } }
            }
        }
        return
    }

    Invoke-LabCheck 'secure-channel' "$domain and healthy workstation secure channel" {
        $system = Get-CimInstance Win32_ComputerSystem
        $healthy = $system.PartOfDomain -and $system.Domain -eq $domain -and (Test-ComputerSecureChannel)
        Compare-LabValue $healthy @{ domain = $system.Domain; healthy = $healthy }
    }
    Invoke-LabCheck 'workstation-gpo' 'Workstation baseline listed under applied computer GPOs (English output)' {
        $report = Read-LabCommand gpresult.exe @('/r', '/scope', 'computer')
        $applied = [regex]::Match($report, '(?ms)^\s*Applied Group Policy Objects[^\r\n]*\r?\n\s*-+\s*\r?\n(?<list>.*?)(?:\r?\n[ \t]*\r?\n|\z)')
        if (!$applied.Success) { return @{ status = 'SKIP'; observed = 'Review gpresult output manually.' } }
        $listed = $applied.Groups['list'].Value -match '(?m)^\s*Sentinel - Workstation Security Baseline\s*$'
        Compare-LabValue $listed $listed
    }
    Invoke-LabCheck 'workstation-settings' 'Script block logging enabled, timeout 600 seconds, built-in Guest disabled' {
        $logging = Get-ItemPropertyValue 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\PowerShell\ScriptBlockLogging' EnableScriptBlockLogging
        $timeout = Get-ItemPropertyValue 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System' InactivityTimeoutSecs
        $guest = @(Get-LocalUser | Where-Object { $_.SID.Value -match '-501$' })
        Compare-LabValue ($logging -eq 1 -and $timeout -eq 600 -and $guest.Count -eq 1 -and !$guest[0].Enabled) @{
            logging = $logging; inactivitySeconds = $timeout; guestEnabled = $guest.Enabled
        }
    }
    Invoke-LabCheck 'audit-policy' 'Operator compares effective subcategories with the control matrix' {
        @{ status = 'SKIP'; observed = (Read-LabCommand auditpol.exe @('/get', '/category:*', '/r')) }
    }
}

if ($MyInvocation.InvocationName -ne '.') {
    if (!$Role -or !$InterfaceAlias) { throw 'Specify -Role and -InterfaceAlias.' }
    $checks = @(Invoke-LabWindows -Role $Role -InterfaceAlias $InterfaceAlias)
    [pscustomobject]@{
        timestampUtc = [DateTime]::UtcNow.ToString('o')
        host = $env:COMPUTERNAME
        role = $Role
        checks = $checks
    } | ConvertTo-Json -Depth 8
    if ($checks.status -contains 'ERROR' -or $checks.status -contains 'FAIL') { exit 1 }
}
