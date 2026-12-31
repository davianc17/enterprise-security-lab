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
        function auditpol.exe { $global:LASTEXITCODE = 4; 'Mocked audit query error with sensitive-token' }

        $saved = $env:COMPUTERNAME
        $savedExit = $global:LASTEXITCODE
        try {
            $env:COMPUTERNAME = 'WS-01'
            $raw = & $collector -Role WS-01 -ManifestPath $manifest
            $raw | Should -Not -Match 'sensitive-token'
            $result = $raw | ConvertFrom-Json
            $result.sections.'security:firewall'.status | Should -Be 'ok'
            $result.sections.'security:policy'.status | Should -Be 'ok'
            $result.sections.'security:audit'.status | Should -Be 'error'
            $result.sections.'security:audit'.error.code | Should -Be 'auditpol_exit_nonzero'
            $result.sections.'security:audit'.error.exitCode | Should -Be 4
            $result.sections.'security:audit'.error.exceptionType | Should -Be 'System.InvalidOperationException'
            $result.sections.'security:policy'.records.Count | Should -Be 4
            $result.sections.'security:audit'.records.Count | Should -Be 0
        }
        finally {
            $env:COMPUTERNAME = $saved
            $global:LASTEXITCODE = $savedExit
        }
    }

    It 'parses 6-column auditpol CSV output by GUID' {
        function Get-NetFirewallProfile {
            foreach ($name in 'Domain', 'Private', 'Public') { @{ Name = $name; Enabled = 'True' } }
        }
        function Get-ItemPropertyValue {
            param($LiteralPath, $Name)
            if ($Name -eq 'InactivityTimeoutSecs') { 600 } else { 1 }
        }
        function Get-LocalUser { @{ SID = @{ Value = 'S-1-5-21-123-501' }; Enabled = $false } }
        function auditpol.exe {
            $global:LASTEXITCODE = 0
            @(
                'Machine Name,Policy Target,Subcategory,Subcategory GUID,Inclusion Setting,Exclusion Setting'
                'WS-01,System,Localized Logon,{0CCE9215-69AE-11D9-BED3-505054503030},Success and Failure,'
                'WS-01,System,Account Lockout,{0CCE9217-69AE-11D9-BED3-505054503030},Failure,'
                'WS-01,System,User Account Management,{0CCE9235-69AE-11D9-BED3-505054503030},Success and Failure,'
                'WS-01,System,Security Group Management,{0CCE9237-69AE-11D9-BED3-505054503030},Success and Failure,'
                'WS-01,System,Process Creation,{0CCE922B-69AE-11D9-BED3-505054503030},Success,'
                'WS-01,System,Other Setting,{0CCE9299-69AE-11D9-BED3-505054503030},No Auditing,'
            )
        }

        $saved = $env:COMPUTERNAME
        $savedExit = $global:LASTEXITCODE
        try {
            $env:COMPUTERNAME = 'WS-01'
            $result = & $collector -Role WS-01 -ManifestPath $manifest | ConvertFrom-Json
            $result.sections.'security:audit'.status | Should -Be 'ok'
            $byId = @{}
            foreach ($rec in $result.sections.'security:audit'.records) { $byId[$rec.id] = $rec.value }
            $byId['audit-logon'] | Should -Be 3
            $byId['audit-account-lockout'] | Should -Be 2
            $byId['audit-user-management'] | Should -Be 3
            $byId['audit-security-group-management'] | Should -Be 3
            $byId['audit-process-creation'] | Should -Be 1
        }
        finally {
            $env:COMPUTERNAME = $saved
            $global:LASTEXITCODE = $savedExit
        }
    }

    It 'parses 7-column auditpol CSV output with numeric Setting Value' {
        function Get-NetFirewallProfile {
            foreach ($name in 'Domain', 'Private', 'Public') { @{ Name = $name; Enabled = 'True' } }
        }
        function Get-ItemPropertyValue {
            param($LiteralPath, $Name)
            if ($Name -eq 'InactivityTimeoutSecs') { 600 } else { 1 }
        }
        function Get-LocalUser { @{ SID = @{ Value = 'S-1-5-21-123-501' }; Enabled = $false } }
        function auditpol.exe {
            $global:LASTEXITCODE = 0
            @(
                'Machine Name,Policy Target,Subcategory,Subcategory GUID,Inclusion Setting,Exclusion Setting,Setting Value'
                'WS-01,System,Logon,{0CCE9215-69AE-11D9-BED3-505054503030},Success and Failure,,3'
                'WS-01,System,Account Lockout,{0CCE9217-69AE-11D9-BED3-505054503030},,,2'
                'WS-01,System,User Account Management,{0CCE9235-69AE-11D9-BED3-505054503030},Success and Failure,,3'
                'WS-01,System,Security Group Management,{0CCE9237-69AE-11D9-BED3-505054503030},Success and Failure,,3'
                'WS-01,System,Process Creation,{0CCE922B-69AE-11D9-BED3-505054503030},No Auditing,,0'
            )
        }

        $saved = $env:COMPUTERNAME
        $savedExit = $global:LASTEXITCODE
        try {
            $env:COMPUTERNAME = 'WS-01'
            $result = & $collector -Role WS-01 -ManifestPath $manifest | ConvertFrom-Json
            $result.sections.'security:audit'.status | Should -Be 'ok'
            $byId = @{}
            foreach ($rec in $result.sections.'security:audit'.records) { $byId[$rec.id] = $rec.value }
            $byId['audit-logon'] | Should -Be 3
            $byId['audit-account-lockout'] | Should -Be 2
            $byId['audit-process-creation'] | Should -Be 0
        }
        finally {
            $env:COMPUTERNAME = $saved
            $global:LASTEXITCODE = $savedExit
        }
    }

    It 'rejects ambiguous, duplicate, missing, malformed, and unrecognized auditpol CSV data' {
        function Get-NetFirewallProfile {
            foreach ($name in 'Domain', 'Private', 'Public') { @{ Name = $name; Enabled = 'True' } }
        }
        function Get-ItemPropertyValue {
            param($LiteralPath, $Name)
            if ($Name -eq 'InactivityTimeoutSecs') { 600 } else { 1 }
        }
        function Get-LocalUser { @{ SID = @{ Value = 'S-1-5-21-123-501' }; Enabled = $false } }

        $baseLines = @(
            'Machine Name,Policy Target,Subcategory,Subcategory GUID,Inclusion Setting,Exclusion Setting,Setting Value'
            ''
            'WS-01,System,Logon,{0CCE9215-69AE-11D9-BED3-505054503030},Success and Failure,,3'
            'WS-01,System,Account Lockout,{0CCE9217-69AE-11D9-BED3-505054503030},Failure,,2'
            'WS-01,System,User Account Management,{0CCE9235-69AE-11D9-BED3-505054503030},Success and Failure,,3'
            'WS-01,System,Security Group Management,{0CCE9237-69AE-11D9-BED3-505054503030},Success and Failure,,3'
            'WS-01,System,Process Creation,{0CCE922B-69AE-11D9-BED3-505054503030},Success,,1'
        )
        $cases = @(
            @{ name = 'contradictory value'; code = 'auditpol_ambiguous_value'; sub = 'audit-logon'; lines = ($baseLines -replace 'Success and Failure,,3', 'Success and Failure,,1') }
            @{ name = 'non-empty exclusion'; code = 'auditpol_ambiguous_value'; sub = 'audit-logon'; lines = ($baseLines -replace 'Success and Failure,,3', 'Success and Failure,Failure,3') }
            @{ name = 'unrecognized inclusion'; code = 'auditpol_invalid_value'; sub = 'audit-process-creation'; lines = ($baseLines -replace 'Success,,1', 'Audit Everything,,') }
            @{ name = 'unrecognized inclusion with valid numeric value'; code = 'auditpol_invalid_value'; sub = 'audit-logon'; lines = ($baseLines -replace 'Success and Failure,,3', 'UnexpectedValue,,3') }
            @{ name = 'empty inclusion and value'; code = 'auditpol_invalid_value'; sub = 'audit-process-creation'; lines = ($baseLines -replace 'Success,,1', ',,') }
            @{ name = '7-column missing required numeric value'; code = 'auditpol_invalid_value'; sub = 'audit-process-creation'; lines = ($baseLines -replace 'Success,,1', 'Success,,') }
            @{ name = 'non-numeric value'; code = 'auditpol_invalid_value'; sub = 'audit-process-creation'; lines = ($baseLines -replace 'Success,,1', 'Success,,abc') }
            @{ name = 'out-of-range numeric value'; code = 'auditpol_invalid_value'; sub = 'audit-process-creation'; lines = ($baseLines -replace 'Success,,1', 'Success,,4') }
            @{ name = 'duplicate subcategory'; code = 'auditpol_duplicate_subcategory'; sub = 'audit-logon'; lines = ($baseLines + $baseLines[2]) }
            @{ name = 'missing subcategory'; code = 'auditpol_missing_subcategory'; sub = 'audit-process-creation'; lines = $baseLines[0..5] }
            @{ name = '5-column row'; code = 'auditpol_invalid_columns'; sub = $null; lines = ($baseLines -replace 'Success,,1', 'Success') }
            @{ name = '8-column row with blank extra field'; code = 'auditpol_invalid_columns'; sub = $null; lines = ($baseLines -replace 'Success,,1', 'Success,,1,') }
            @{ name = '9-column row with content after blank eighth field'; code = 'auditpol_invalid_columns'; sub = $null; lines = ($baseLines -replace 'Success,,1', 'Success,,1,,extra') }
            @{ name = 'extra columns'; code = 'auditpol_invalid_columns'; sub = $null; lines = ($baseLines -replace 'Success,,1', 'Success,,1,unexpected') }
            @{ name = 'unterminated quoted field'; code = 'auditpol_malformed_csv'; sub = $null; lines = ($baseLines -replace 'Process Creation', '"Process Creation') }
            @{ name = 'stray quote in unquoted field'; code = 'auditpol_malformed_csv'; sub = $null; lines = ($baseLines -replace 'Process Creation', 'Process"Creation') }
            @{ name = 'character after closing quote'; code = 'auditpol_malformed_csv'; sub = $null; lines = ($baseLines -replace 'Process Creation', '"Process"Creation') }
            @{ name = 'missing header'; code = 'auditpol_invalid_header'; sub = $null; lines = $baseLines[2..6] }
            @{ name = 'unrecognized header'; code = 'auditpol_invalid_header'; sub = $null; lines = (@('Bad,Header,Line,Here,Now,Please,Now') + $baseLines[2..6]) }
            @{ name = 'non-System policy target'; code = 'auditpol_invalid_target'; sub = 'audit-process-creation'; lines = ($baseLines -replace 'WS-01,System,Process Creation', 'WS-01,User,Process Creation') }
            @{ name = 'unmatched GUID braces'; code = 'auditpol_invalid_guid'; sub = $null; lines = ($baseLines -replace '\{(0CCE922B-[^}]+)\}', '{{$1') }
            @{ name = 'parenthesized GUID'; code = 'auditpol_invalid_guid'; sub = $null; lines = ($baseLines -replace '\{(0CCE922B-[^}]+)\}', '($1)') }
            @{ name = 'nonhex GUID'; code = 'auditpol_invalid_guid'; sub = $null; lines = ($baseLines -replace '0CCE922B', '0CCE922G') }
            @{ name = 'GUID without dashes'; code = 'auditpol_invalid_guid'; sub = $null; lines = ($baseLines -replace '0CCE922B-69AE-11D9-BED3-505054503030', '0CCE922B69AE11D9BED3505054503030') }
            @{ name = 'duplicate GUID across supported formats'; code = 'auditpol_duplicate_subcategory'; sub = 'audit-process-creation'; lines = ($baseLines + ($baseLines[6] -replace '[{}]', '')) }
            @{ name = 'quoted empty record'; code = 'auditpol_invalid_columns'; sub = $null; lines = ($baseLines + '""') }
            @{ name = 'quoted whitespace record'; code = 'auditpol_invalid_columns'; sub = $null; lines = ($baseLines + '"  "') }
            @{ name = 'embedded control character'; code = 'auditpol_malformed_csv'; sub = $null; lines = ($baseLines -replace 'Process Creation', "Process`0Creation") }
            @{ name = 'ignorable character in header'; code = 'auditpol_invalid_header'; sub = $null; lines = ($baseLines -replace 'Machine Name', ('Machine' + [char]0x00AD + ' Name')) }
            @{ name = 'ignorable character in target'; code = 'auditpol_invalid_target'; sub = 'audit-process-creation'; lines = ($baseLines -replace 'System,Process Creation', ('Sys' + [char]0x00AD + 'tem,Process Creation')) }
            @{ name = 'ignorable character in inclusion'; code = 'auditpol_invalid_value'; sub = 'audit-process-creation'; lines = ($baseLines -replace 'Success,,1', ('Suc' + [char]0x00AD + 'cess,,1')) }
            @{ name = 'empty output'; code = 'auditpol_empty_output'; sub = $null; lines = @() }
        )

        $saved = $env:COMPUTERNAME
        $savedExit = $global:LASTEXITCODE
        try {
            $env:COMPUTERNAME = 'WS-01'
            foreach ($case in $cases) {
                $global:AuditLines = $case.lines
                function auditpol.exe { $global:LASTEXITCODE = 0; $global:AuditLines }
                $result = & $collector -Role WS-01 -ManifestPath $manifest | ConvertFrom-Json
                $result.sections.'security:audit'.status | Should -Be 'error' -Because $case.name
                $result.sections.'security:audit'.records.Count | Should -Be 0 -Because $case.name
                $result.sections.'security:audit'.error.code | Should -Be $case.code -Because $case.name
                if ($case.sub) {
                    $result.sections.'security:audit'.error.subcategory | Should -Be $case.sub -Because $case.name
                }
            }
        }
        finally {
            $env:COMPUTERNAME = $saved
            $global:LASTEXITCODE = $savedExit
            Remove-Variable -Scope Global -Name AuditLines -ErrorAction SilentlyContinue
        }
    }

    It 'accepts blank separator lines and properly quoted auditpol CSV fields' {
        function Get-NetFirewallProfile {
            foreach ($name in 'Domain', 'Private', 'Public') { @{ Name = $name; Enabled = 'True' } }
        }
        function Get-ItemPropertyValue {
            param($LiteralPath, $Name)
            if ($Name -eq 'InactivityTimeoutSecs') { 600 } else { 1 }
        }
        function Get-LocalUser { @{ SID = @{ Value = 'S-1-5-21-123-501' }; Enabled = $false } }
        function auditpol.exe {
            $global:LASTEXITCODE = 0
            @(
                ''
                'Machine Name,Policy Target,Subcategory,Subcategory GUID,Inclusion Setting,Exclusion Setting,Setting Value'
                ''
                'WS-01,System,"Logon, ""System""","{0CCE9215-69AE-11D9-BED3-505054503030}",Success and Failure,,3'
                ',System,Account Lockout,0cce9217-69ae-11d9-bed3-505054503030,,,2'
                '   '
                'WS-01,System,User Account Management,{0CCE9235-69AE-11D9-BED3-505054503030},Success and Failure,,3'
                'WS-01,System,Security Group Management,{0CCE9237-69AE-11D9-BED3-505054503030},Success and Failure,,3'
                'WS-01,System,Process Creation,{0CCE922B-69AE-11D9-BED3-505054503030},Success,,1'
                ''
            )
        }

        $saved = $env:COMPUTERNAME
        $savedExit = $global:LASTEXITCODE
        try {
            $env:COMPUTERNAME = 'WS-01'
            $result = & $collector -Role WS-01 -ManifestPath $manifest | ConvertFrom-Json
            $result.sections.'security:audit'.status | Should -Be 'ok'
            $result.sections.'security:audit'.records.Count | Should -Be 5
        }
        finally {
            $env:COMPUTERNAME = $saved
            $global:LASTEXITCODE = $savedExit
        }
    }

    It 'suppresses raw native stderr and strips non-allowlisted diagnostic fields' {
        function Get-NetFirewallProfile {
            foreach ($name in 'Domain', 'Private', 'Public') { @{ Name = $name; Enabled = 'True' } }
        }
        function Get-ItemPropertyValue {
            param($LiteralPath, $Name)
            if ($Name -eq 'InactivityTimeoutSecs') { 600 } else { 1 }
        }
        function Get-LocalUser { @{ SID = @{ Value = 'S-1-5-21-123-501' }; Enabled = $false } }
        function auditpol.exe {
            & cmd.exe /d /c 'echo CONFIDENTIAL_STDOUT_MARKER_9911 & echo CONFIDENTIAL_STDERR_MARKER_9911 1>&2 & exit /b 5'
        }

        $saved = $env:COMPUTERNAME
        $savedExit = $global:LASTEXITCODE
        try {
            $env:COMPUTERNAME = 'WS-01'
            $raw = & $collector -Role WS-01 -ManifestPath $manifest 2>&1
            $joined = ($raw | Out-String)
            $joined | Should -Not -Match 'CONFIDENTIAL_STDERR_MARKER_9911'
            $joined | Should -Not -Match 'CONFIDENTIAL_STDOUT_MARKER_9911'
            $result = $joined | ConvertFrom-Json
            $result.sections.'security:audit'.status | Should -Be 'error'
            $result.sections.'security:audit'.error.code | Should -Be 'auditpol_exit_nonzero'
            $result.sections.'security:audit'.error.exitCode | Should -Be 5
            $result.sections.'security:audit'.error.exceptionType | Should -Be 'System.InvalidOperationException'
            $result.sections.'security:audit'.records.Count | Should -Be 0
        }
        finally {
            $env:COMPUTERNAME = $saved
            $global:LASTEXITCODE = $savedExit
        }
    }

    It 'accepts exact diagnostic tokens and signed 32-bit integral exit codes only' {
        $tokens = $null
        $parseErrors = $null
        $ast = [System.Management.Automation.Language.Parser]::ParseFile($collector, [ref]$tokens, [ref]$parseErrors)
        $definition = $ast.Find({
            param($node)
            $node -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $node.Name -eq 'Read-LabSection'
        }, $false)
        . ([scriptblock]::Create($definition.Extent.Text))
        $cases = @(
            @{ exitCode = [int]::MinValue; allowed = $true }
            @{ exitCode = [long][int]::MaxValue; allowed = $true }
            @{ exitCode = ([long][int]::MinValue - 1); allowed = $false }
            @{ exitCode = ([long][int]::MaxValue + 1); allowed = $false }
            @{ exitCode = $true; allowed = $false }
            @{ exitCode = 4.0; allowed = $false }
            @{ exitCode = '4'; allowed = $false }
        )
        foreach ($case in $cases) {
            $packet = Read-LabSection {
                $exception = [ArgumentException]::new('synthetic confidential marker')
                $exception.Data['LabErrorCode'] = 'auditpol_exit_' + [char]0x00AD + 'nonzero'
                $exception.Data['LabSubcategoryId'] = 'AUDIT-LOGON'
                $exception.Data['LabExitCode'] = $case.exitCode
                throw $exception
            }
            $packet.status | Should -Be 'error'
            $packet.error.code | Should -BeExactly 'probe_exception'
            $packet.error.exceptionType | Should -BeExactly 'UnknownException'
            $packet.error.ContainsKey('subcategory') | Should -BeFalse
            $packet.error.ContainsKey('exitCode') | Should -Be $case.allowed
            if ($case.allowed) { $packet.error.exitCode | Should -Be $case.exitCode }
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
        function Get-SmbShareAccess { throw 'Mock access denied for secret-account at C:\SecretPath' }
        function Get-Item { throw [System.Management.Automation.ItemNotFoundException]::new('Mocked missing directory') }

        $saved = $env:COMPUTERNAME
        try {
            $env:COMPUTERNAME = 'DC-01'
            $raw = & $collector -Role DC-01 -ManifestPath $manifest
            $raw | Should -Not -Match 'secret-account'
            $raw | Should -Not -Match 'SecretPath'
            $result = $raw | ConvertFrom-Json
            $result.sections.ous.status | Should -Be 'ok'
            $result.sections.'direct:sg-it'.status | Should -Be 'skipped'
            $result.sections.shares.records.Count | Should -Be 2
            @($result.sections.shares.records.id -like 'unlisted-*').Count | Should -Be 1
            $result.sections.'smb:it'.status | Should -Be 'error'
            $result.sections.'smb:it'.error.code | Should -Be 'probe_exception'
            $result.sections.'smb:it'.error.exceptionType | Should -Be 'System.Management.Automation.RuntimeException'
            $result.sections.'smb:hr'.status | Should -Be 'skipped'
            $result.sections.'ntfs:it'.status | Should -Be 'ok'
            $result.sections.'ntfs:it'.records.Count | Should -Be 0
        }
        finally { $env:COMPUTERNAME = $saved }
    }
}
