<#
.SYNOPSIS
    Creates the GreenReso folder tree, applies the NTFS rights of the rights matrix (AGDLP)
    and publishes the SMB share tree. Run once on SRV-DC as administrator.
.NOTES
    Share permission = Authenticated Users (Full); the real restriction is done by NTFS
    (when share and NTFS rights are combined, the most restrictive one applies).
    Access-Based Enumeration: users only see the folders they can open.
#>
$Base  = "C:\Shares"
$Users = Join-Path $Base "Users"

# Rights matrix of the subject: folder -> Domain Local group with Modify (RW) / Read (R)
$Matrix = @(
    @{ Name = "Common";     RW = "DL_Common_RW";     R = $null }
    @{ Name = "Management"; RW = "DL_Management_RW"; R = $null }
    @{ Name = "HR";         RW = "DL_HR_RW";         R = "DL_HR_R" }
    @{ Name = "Accounting"; RW = "DL_Accounting_RW"; R = "DL_Accounting_R" }
    @{ Name = "Sales";      RW = "DL_Sales_RW";      R = "DL_Sales_R" }
    @{ Name = "Support";    RW = "DL_Support_RW";    R = "DL_Support_R" }
)

# Helper: one NTFS rule (applies to the folder, its subfolders and files)
function New-Rule($Identity, $Right) {
    New-Object System.Security.AccessControl.FileSystemAccessRule(
        $Identity, $Right, "ContainerInherit,ObjectInherit", "None", "Allow")
}

# 1. Department and Common folders
foreach ($Item in $Matrix) {
    $Path = Join-Path $Base $Item.Name
    if (-not (Test-Path $Path)) { New-Item -Path $Path -ItemType Directory | Out-Null }

    $Acl = Get-Acl $Path
    $Acl.SetAccessRuleProtection($true, $false)          # cut inheritance: "Users" of C:\ no longer has access
    $Acl.AddAccessRule((New-Rule "BUILTIN\Administrators" "FullControl"))
    $Acl.AddAccessRule((New-Rule "NT AUTHORITY\SYSTEM"    "FullControl"))
    $Acl.AddAccessRule((New-Rule "GREENRESO\$($Item.RW)"  "Modify"))           # RW in the matrix
    if ($Item.R) { $Acl.AddAccessRule((New-Rule "GREENRESO\$($Item.R)" "ReadAndExecute")) }   # R in the matrix
    Set-Acl -Path $Path -AclObject $Acl

    if (-not (Get-SmbShare -Name $Item.Name -ErrorAction SilentlyContinue)) {
        New-SmbShare -Name $Item.Name -Path $Path -FullAccess "Authenticated Users" -FolderEnumerationMode AccessBased | Out-Null
    }
    Write-Host "OK  $Path  (RW: $($Item.RW)  R: $($Item.R))"
}

# 2. Personal spaces: hidden share Users$, each user only sees and owns his own folder
if (-not (Test-Path $Users)) { New-Item -Path $Users -ItemType Directory | Out-Null }
$Acl = Get-Acl $Users
$Acl.SetAccessRuleProtection($true, $false)
$Acl.AddAccessRule((New-Rule "BUILTIN\Administrators" "FullControl"))
$Acl.AddAccessRule((New-Rule "NT AUTHORITY\SYSTEM"    "FullControl"))
# CREATOR OWNER: full control on the folder the user creates (his personal folder), not on the others
$Acl.AddAccessRule((New-Object System.Security.AccessControl.FileSystemAccessRule(
    "CREATOR OWNER", "FullControl", "ContainerInherit,ObjectInherit", "InheritOnly", "Allow")))
# Domain Users: can only list the root and create their own folder (this folder only)
$Acl.AddAccessRule((New-Object System.Security.AccessControl.FileSystemAccessRule(
    "GREENRESO\Domain Users", "ReadAndExecute, CreateDirectories", "None", "None", "Allow")))
Set-Acl -Path $Users -AclObject $Acl
if (-not (Get-SmbShare -Name "Users$" -ErrorAction SilentlyContinue)) {
    New-SmbShare -Name "Users$" -Path $Users -FullAccess "Authenticated Users" -FolderEnumerationMode AccessBased | Out-Null
}
Write-Host "Folder tree, NTFS rights and SMB shares created." -ForegroundColor Green
