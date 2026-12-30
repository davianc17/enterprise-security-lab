Describe 'Repository-only PowerShell checks' {
    BeforeAll {
        $root = Split-Path (Split-Path $PSScriptRoot)
        $collector = Join-Path $root 'scripts/validation/Get-LabState.ps1'
        $manifest = Join-Path $root 'config/lab-desired.v1.json'
    }

    It 'runs the existing Windows mock regressions' {
        { & "$PSScriptRoot/Test-LabWindows.Tests.ps1" } | Should -Not -Throw
    }

    It 'refuses an unexpected host before collecting' {
        $saved = $env:COMPUTERNAME
        try {
            $env:COMPUTERNAME = 'NOT-A-LAB-GUEST'
            { & $collector -Role DC-01 -ManifestPath $manifest } | Should -Throw '*managed lab scope*'
        }
        finally { $env:COMPUTERNAME = $saved }
    }

    It 'parses new scripts with the current PowerShell parser' {
        $tokens = $null
        $errors = $null
        [System.Management.Automation.Language.Parser]::ParseFile($collector, [ref]$tokens, [ref]$errors) | Out-Null
        @($errors).Count | Should -Be 0
    }

    It 'reports workstation sections independently with mocked probes' {
        function Get-NetFirewallProfile {
            foreach ($name in 'Domain', 'Private', 'Public') { @{ Name = $name; Enabled = 'True' } }
        }
        function Get-ItemPropertyValue {
            param($LiteralPath, $Name)
            if ($Name -eq 'InactivityTimeoutSecs') { 600 } else { 1 }
        }
        function Get-LocalUser { @{ SID = @{ Value = 'S-1-5-21-123-501' }; Enabled = $false } }
        function auditpol.exe { $global:LASTEXITCODE = 4; 'Mocked audit query error' }

        $saved = $env:COMPUTERNAME
        $savedExit = $global:LASTEXITCODE
        try {
            $env:COMPUTERNAME = 'WS-01'
            $result = & $collector -Role WS-01 -ManifestPath $manifest | ConvertFrom-Json
            $result.sections.'security:firewall'.status | Should -Be 'ok'
            $result.sections.'security:policy'.status | Should -Be 'ok'
            $result.sections.'security:audit'.status | Should -Be 'error'
            $result.sections.'security:policy'.records.Count | Should -Be 4
            $result.sections.'security:audit'.records.Count | Should -Be 0
        }
        finally {
            $env:COMPUTERNAME = $saved
            $global:LASTEXITCODE = $savedExit
        }
    }

    It 'scopes DC observations and does not report failed access reads as empty ACLs' {
        function Get-ADDomain { @{ DNSRoot = 'corp.sentinel.test'; DistinguishedName = 'DC=corp,DC=sentinel,DC=test' } }
        function Get-ADOrganizationalUnit {}
        function Get-ADGroup {}
        function Get-ADUser {}
        function Get-ADGroupMember { throw 'Missing groups must not be queried' }
        function Get-SmbShare {
            @{ Name = 'IT'; Path = 'C:\DepartmentShares\IT'; FolderEnumerationMode = 'AccessBased' }
            @{ Name = 'PrivateParentShare'; Path = 'C:\DepartmentShares'; FolderEnumerationMode = 'Unrestricted' }
            @{ Name = 'OutsideScope'; Path = 'C:\Unrelated'; FolderEnumerationMode = 'Unrestricted' }
        }
        function Get-SmbShareAccess { throw 'Mock access denied' }
        function Get-Item { throw [System.Management.Automation.ItemNotFoundException]::new('Mocked missing directory') }

        $saved = $env:COMPUTERNAME
        try {
            $env:COMPUTERNAME = 'DC-01'
            $result = & $collector -Role DC-01 -ManifestPath $manifest | ConvertFrom-Json
            $result.sections.ous.status | Should -Be 'ok'
            $result.sections.'direct:sg-it'.status | Should -Be 'skipped'
            $result.sections.shares.records.Count | Should -Be 2
            @($result.sections.shares.records.id -like 'unlisted-*').Count | Should -Be 1
            $result.sections.'smb:it'.status | Should -Be 'error'
            $result.sections.'smb:hr'.status | Should -Be 'skipped'
            $result.sections.'ntfs:it'.status | Should -Be 'ok'
            $result.sections.'ntfs:it'.records.Count | Should -Be 0
        }
        finally { $env:COMPUTERNAME = $saved }
    }
}
