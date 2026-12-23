
Import-Module ActiveDirectory

$domain = Get-ADDomain
$base = "OU=Sentinel,$($domain.DistinguishedName)"

$employees = @"
FirstName,LastName,Department
Alex,Morgan,IT
Jordan,Reed,IT
Taylor,Chen,IT
Marcus,Hayes,IT
Sofia,Bennett,IT
Emma,Wilson,HR
Daniel,Brooks,HR
Olivia,Martinez,HR
Isabella,Clark,HR
Noah,Mitchell,Finance
Ava,Patel,Finance
Liam,Anderson,Finance
Mia,Roberts,Finance
Lucas,Garcia,Finance
Ethan,Cooper,Finance
James,Walker,Operations
Amelia,Scott,Operations
Benjamin,Lee,Operations
Charlotte,Young,Operations
Henry,Allen,Operations
Harper,King,Operations
Elijah,Wright,Operations
Evelyn,Lopez,Operations
Sebastian,Hill,Operations
Abigail,Green,Operations
"@ | ConvertFrom-Csv

$password = Read-Host "Enter temporary lab password" -AsSecureString

foreach ($employee in $employees) {
    $first = $employee.FirstName
    $last = $employee.LastName
    $dept = $employee.Department
    $username = "$first.$last".ToLower()

    try {
        $existing = Get-ADUser -Filter "SamAccountName -eq '$username'"

        if (-not $existing) {
            New-ADUser `
                -Name "$first $last" `
                -GivenName $first `
                -Surname $last `
                -DisplayName "$first $last" `
                -SamAccountName $username `
                -UserPrincipalName "$username@$($domain.DNSRoot)" `
                -Department $dept `
                -Path "OU=$dept,$base" `
                -AccountPassword $password `
                -Enabled $true `
                -ChangePasswordAtLogon $true `
                -ErrorAction Stop

            Write-Host "Created: $username" -ForegroundColor Green
        }

        Add-ADGroupMember `
            -Identity "SG-$dept" `
            -Members $username `
            -ErrorAction Stop

        Write-Host "Group assigned: $username -> SG-$dept"
    }
    catch {
        Write-Warning "Failed to process $username : $_"
    }
}

# Verify employee distribution
Get-ADUser -Filter * -SearchBase $base -Properties Department |
    Group-Object Department |
    Select-Object Name, Count
