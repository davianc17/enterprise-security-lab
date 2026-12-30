#requires -Version 5.1
$ErrorActionPreference = 'Stop'
Import-Module Pester -RequiredVersion 5.7.1
Import-Module PSScriptAnalyzer -RequiredVersion 1.24.0

$root = Split-Path (Split-Path $PSScriptRoot)
$paths = @((Join-Path $root 'scripts'), (Join-Path $root 'testing/unit'))
$files = @(Get-ChildItem -Path $paths -Filter '*.ps1' -Recurse)
$files += Get-Item -LiteralPath $PSCommandPath
$syntaxSettings = @{
    IncludeRules = @('PSAvoidAssignmentToAutomaticVariable', 'PSAvoidUsingInvokeExpression', 'PSUseCompatibleSyntax')
    Rules = @{ PSUseCompatibleSyntax = @{ Enable = $true; TargetVersions = @('5.1') } }
}
$findings = @(foreach ($file in $files) {
    Invoke-ScriptAnalyzer -Path $file.FullName -Severity Error
    if ($file.FullName -notmatch '[\\/]unit[\\/]') {
        Invoke-ScriptAnalyzer -Path $file.FullName -Settings $syntaxSettings
    }
})
if ($findings.Count) {
    $findings | Format-Table -AutoSize | Out-Host
    throw 'PowerShell lint checks failed.'
}
Write-Output "PSScriptAnalyzer passed for $($files.Count) PowerShell scripts."

$pester = New-PesterConfiguration
$pester.Run.Path = Join-Path $root 'testing/unit/LabOffline.Pester.Tests.ps1'
$pester.Run.Exit = $true
$pester.TestRegistry.Enabled = $false
$pester.TestDrive.Enabled = $false
$pester.Output.Verbosity = 'Detailed'
Invoke-Pester -Configuration $pester
