$ErrorActionPreference = 'Stop'
$source = Join-Path (Split-Path (Split-Path $PSScriptRoot)) 'scripts/validation/Test-LabWindows.ps1'
. $source

function Assert-Result($Result, $Id, $Status) {
    $check = @($Result | Where-Object id -eq $Id)
    if ($check.Count -ne 1 -or $check[0].status -ne $Status) {
        throw "Expected $Id to be $Status. Observed: $($check | ConvertTo-Json -Depth 8 -Compress)"
    }
}

function Get-NetIPAddress {
    if ($script:MissingAdapter) { return }
    if ($script:AdapterError) { throw 'No MSFT_NetIPAddress objects found.' }
    @{ IPAddress = $script:Address; PrefixLength = 24 }
}
function Get-NetRoute {
    if ($script:AdapterError) { throw 'No MSFT_NetRoute objects found.' }
    if ($script:BadRoute) { [pscustomobject]@{ DestinationPrefix = '0.0.0.0/0'; NextHop = '192.168.50.1' } }
}
function Get-DnsClientServerAddress {
    if ($script:MissingAdapter) { return }
    if ($script:AdapterError) { throw 'No MSFT_DNSClientServerAddress objects found.' }
    @{ ServerAddresses = $script:DnsServers }
}
function Resolve-DnsName {
    param($Name, $Server, $Type, [switch]$DnsOnly)
    if ($script:FailedDns) { throw 'Mock resolver timeout' }
    if ($Type -eq 'A') { [pscustomobject]@{ Type = 'A'; IPAddress = '192.168.50.10' } }
    else { [pscustomobject]@{ Type = 'SRV'; NameTarget = 'dc-01.corp.sentinel.test.' } }
}
function Get-NetFirewallProfile { foreach ($name in 'Domain','Private','Public') { [pscustomobject]@{ Name = $name; Enabled = 'True' } } }
function Get-NetFirewallRule { [pscustomobject]@{ Enabled = 'True'; Direction = 'Inbound'; Action = 'Allow' } }
function Get-NetFirewallPortFilter { @{ Protocol = 'ICMPv4'; IcmpType = '8' } }
function Get-NetFirewallAddressFilter { @{ RemoteAddress = '192.168.50.0/24' } }
function Get-Service { param($Name) foreach ($service in $Name) { [pscustomobject]@{ Name = $service; Status = 'Running' } } }
function Get-SmbShare {
    param($Name)
    foreach ($share in $Name) {
        [pscustomobject]@{ Name = $share; Path = "C:\DepartmentShares\$share"; FolderEnumerationMode = 'AccessBased' }
    }
}
function Get-SmbShareAccess {
    param($Name)
    [pscustomobject]@{ AccountName = "SENTINEL\SG-$Name"; AccessRight = 'Change'; AccessControlType = 'Allow' }
}
function Get-ADDomain { @{ DistinguishedName = 'DC=corp,DC=sentinel,DC=test' } }
function Get-ADUser {
    param($Filter, $SearchBase, $SearchScope, $Properties)
    $department = ($SearchBase -split '[=,]')[1]
    for ($index = 1; $index -le $script:Counts[$department]; $index++) {
        [pscustomobject]@{ DistinguishedName = "CN=$department-$index"; Department = $department; Enabled = $true }
    }
}
function Get-ADGroupMember {
    param($Identity)
    $department = $Identity.Substring(3)
    for ($index = 1; $index -le $script:Counts[$department]; $index++) {
        $name = if ($script:WrongMember -and $index -eq 1) { 'unexpected' } else { "$department-$index" }
        [pscustomobject]@{ DistinguishedName = "CN=$name" }
    }
}
function Get-Acl { @{ Access = @(); AreAccessRulesProtected = $true } }
function Get-CimInstance { @{ PartOfDomain = $true; Domain = 'corp.sentinel.test' } }
function Test-ComputerSecureChannel { $true }
function Get-ItemPropertyValue {
    param($Path, $Name)
    if ($Name -eq 'EnableScriptBlockLogging') { 1 } else { 600 }
}
function Get-LocalUser { @{ SID = @{ Value = 'S-1-5-21-123-501' }; Enabled = $false } }
function Read-LabCommand {
    param($Name, $Arguments)
    if ($Name -eq 'gpresult.exe') {
        $baseline = '    Sentinel - Workstation Security Baseline'
        if ($script:UnappliedGpo) {
            "Applied Group Policy Objects`n----------------`n    Default Domain Policy`n`nDenied GPOs`n$baseline"
        } else {
            "Applied Group Policy Objects`n----------------`n$baseline`n`nDenied GPOs"
        }
    } else { 'Mock observation' }
}

$previousHost = $env:COMPUTERNAME
try {
    $env:COMPUTERNAME = 'WS-01'
    $script:Address = '192.168.50.20'
    $script:DnsServers = @('192.168.50.10')
    $results = @(Invoke-LabWindows WS-01 Ethernet)
    foreach ($id in 'host','corplab-address','dns-client','ad-dns','firewall-profiles','icmp-rule','secure-channel','workstation-gpo','workstation-settings') {
        Assert-Result $results $id PASS
    }
    Assert-Result $results audit-policy SKIP

    $script:DnsServers = @('127.0.0.1')
    Assert-Result @(Invoke-LabWindows WS-01 Ethernet) dns-client FAIL

    $script:DnsServers = @()
    Assert-Result @(Invoke-LabWindows WS-01 Ethernet) dns-client FAIL

    $script:MissingAdapter = $true
    $results = @(Invoke-LabWindows WS-01 MissingNic)
    Assert-Result $results corplab-address ERROR
    Assert-Result $results dns-client ERROR
    $script:MissingAdapter = $false

    $script:AdapterError = $true
    $results = @(Invoke-LabWindows WS-01 BadNic)
    Assert-Result $results corplab-address ERROR
    Assert-Result $results dns-client ERROR
    $script:AdapterError = $false

    $script:DnsServers = @('192.168.50.10')
    $script:BadRoute = $true
    $script:FailedDns = $true
    $script:UnappliedGpo = $true
    $results = @(Invoke-LabWindows WS-01 Ethernet)
    Assert-Result $results corplab-address FAIL
    Assert-Result $results ad-dns ERROR
    Assert-Result $results workstation-gpo FAIL
    Assert-Result $results secure-channel PASS

    $results = @(Invoke-LabWindows DC-01 Ethernet)
    Assert-Result $results host FAIL
    if ($results.Count -ne 1) { throw 'Wrong-host invocation ran additional checks.' }

    $env:COMPUTERNAME = 'DC-01'
    $script:Address = '192.168.50.10'
    $script:DnsServers = @('192.168.50.10')
    $script:BadRoute = $false
    $script:FailedDns = $false
    $script:Counts = @{ IT = 5; HR = 4; Finance = 6; Operations = 10 }
    $results = @(Invoke-LabWindows DC-01 Ethernet)
    Assert-Result $results dns-client PASS
    Assert-Result $results dc-services PASS
    foreach ($department in $script:Counts.Keys) {
        Assert-Result $results "ad-membership-$department" PASS
        Assert-Result $results "share-$department" PASS
        Assert-Result $results "ntfs-$department" SKIP
    }
    $script:DnsServers = @('127.0.0.1')
    Assert-Result @(Invoke-LabWindows DC-01 Ethernet) dns-client PASS
    $script:DnsServers = @('192.168.50.10', '127.0.0.1')
    Assert-Result @(Invoke-LabWindows DC-01 Ethernet) dns-client PASS
    $script:DnsServers = @('127.0.0.1', '8.8.8.8')
    Assert-Result @(Invoke-LabWindows DC-01 Ethernet) dns-client FAIL
    $script:WrongMember = $true
    Assert-Result @(Invoke-LabWindows DC-01 Ethernet) ad-membership-IT FAIL
}
finally {
    $env:COMPUTERNAME = $previousHost
}
'Windows validation mock tests passed.'
