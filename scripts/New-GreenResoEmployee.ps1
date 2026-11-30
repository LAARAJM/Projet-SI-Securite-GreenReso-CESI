<#
.SYNOPSIS
    HR onboarding script: creates the Active Directory account of a new GreenReso employee.
.DESCRIPTION
    Run by the HR department from an HR computer (RSAT installed), with delegated rights.
    1. builds the login (first letter of first name + last name, lowercase, no accents)
    2. adds a number if the login already exists (jmartin, jmartin2, ...)
    3. creates the account in the OU of the department
    4. adds the account to the department global group (AGDLP: Account -> Global group)
.EXAMPLE
    .\New-GreenResoEmployee.ps1 -FirstName "Julie" -LastName "Martin" -Department Sales
#>
#Requires -Modules ActiveDirectory
param(
    [Parameter(Mandatory)] [string]$FirstName,
    [Parameter(Mandatory)] [string]$LastName,
    [Parameter(Mandatory)]
    [ValidateSet("Management", "HR", "Accounting", "Sales", "Support")]
    [string]$Department
)

Import-Module ActiveDirectory

# 1. Build the login without accents, spaces or special characters (e.g. "Helene Le Gall" -> "hlegall")
function Remove-Accents([string]$Text) {
    $Normalized = $Text.Normalize([Text.NormalizationForm]::FormD)
    ($Normalized.ToCharArray() | Where-Object { [Globalization.CharUnicodeInfo]::GetUnicodeCategory($_) -ne 'NonSpacingMark' }) -join ''
}
$Base = (Remove-Accents ($FirstName.Substring(0,1) + $LastName)).ToLower() -replace '[^a-z0-9]', ''

# 2. If the login is already used, add a number until it is free
$Login = $Base
$i = 2
while (Get-ADUser -Filter "SamAccountName -eq '$Login'") {
    $Login = "$Base$i"
    $i++
}

# 3. Account settings in a table (splatting): no line continuation needed
$OU       = "OU=$Department,OU=Users,OU=GreenReso,DC=greenreso,DC=local"
$Password = Read-Host "Temporary password for $Login (12 characters minimum)" -AsSecureString
$NewUser  = @{
    Name                  = "$FirstName $LastName"
    GivenName             = $FirstName
    Surname               = $LastName
    SamAccountName        = $Login
    UserPrincipalName     = "$Login@greenreso.local"
    Department            = $Department
    Path                  = $OU
    AccountPassword       = $Password
    ChangePasswordAtLogon = $true
    Enabled               = $true
}

# 4. Create the account, then add it to its global group; stop at the first error and undo
try {
    New-ADUser @NewUser -ErrorAction Stop
    Add-ADGroupMember -Identity "GG_$Department" -Members $Login -ErrorAction Stop
    Write-Host "Account '$Login' created in OU $Department and added to GG_$Department." -ForegroundColor Green
}
catch {
    $Reason = $_.Exception.Message
    # Rollback: New-ADUser creates the account BEFORE setting the password.
    # If the password is refused, a disabled "ghost" account would remain: delete it.
    if (Get-ADUser -Filter "SamAccountName -eq '$Login'") {
        Remove-ADUser -Identity $Login -Confirm:$false
        Write-Host "Partially created account '$Login' removed." -ForegroundColor Yellow
    }
    Write-Host "FAILED - no account created: $Reason" -ForegroundColor Red
    Write-Host "Run the script again (password: 12 characters minimum, complexity required)." -ForegroundColor Red
}
