<#
.SYNOPSIS
    Audits the Windows PATH variable, scans environment variables for potential secrets,
    and verifies Authenticode digital signatures of PowerShell scripts.
.DESCRIPTION
    Performs three environment and security checks:
    1. Identifies non-existent directories in PATH and counts Machine vs. User entries.
    2. Scans Env: for variable names matching sensitive keywords (KEY, TOKEN, SECRET, PASS)
       without exposing their values.
    3. Verifies Authenticode signatures for all *.ps1 files in the target directory.
.PARAMETER ScriptsPath
    Directory containing .ps1 scripts to verify. Defaults to the script's own directory.
.EXAMPLE
    .\Invoke-EnvironmentAudit.ps1
.EXAMPLE
    .\Invoke-EnvironmentAudit.ps1 -ScriptsPath ".\scripts"
#>

[CmdletBinding()]
param (
    [string]$ScriptsPath = $PSScriptRoot
)

# [ 1. PATH variable audit ] =============
Write-Host "`n[INFO] PATH Variable Audit" -ForegroundColor Cyan
Write-Host ("-" * 67) -ForegroundColor DarkGray

$pathEntries = $env:PATH -split ";" | Where-Object { -not [string]::IsNullOrWhiteSpace($_) }
$missingPaths = $pathEntries | Where-Object { -not (Test-Path -Path $_) }

if ($missingPaths) {
    Write-Host "[WARN] Non-existent directories found in PATH:" -ForegroundColor Yellow
    $missingPaths | ForEach-Object { Write-Host "  -> $_" }
} else {
    Write-Host "[OK] All directories in PATH exist on disk." -ForegroundColor Green
}


$pathMachine = [Environment]::GetEnvironmentVariable("PATH", "Machine")
$pathUser = [Environment]::GetEnvironmentVariable("PATH", "User")

$machineCount = if ($pathMachine) {
    ($pathMachine -split ";" | Where-Object { -not [string]::IsNullOrWhiteSpace($_) }).Count
} else { 0 }

$userCount = if ($pathUser) {
    ($pathUser -split ";" | Where-Object { -not [string]::IsNullOrWhiteSpace($_) }).Count
} else { 0 }

Write-Host "`nPATH entries count:"
Write-Host "  Machine : $machineCount"
Write-Host "  User    : $userCount"

# [ 2. Potential secrets in Env:  ] =============
Write-Host "`n[INFO] Potential Secrets in Environment Variables (Env:)" -ForegroundColor Cyan
Write-Host ("-" * 67) -ForegroundColor DarkGray

$secrets = Get-ChildItem -Path Env: | Where-Object { $_.Name -match "KEY|TOKEN|SECRET|PASS" }

if ($secrets) {
    Write-Host "[WARN] Found environment variables matching sensitive patterns (values hidden):" -ForegroundColor Yellow
    $secrets | Select-Object -Property Name | Format-Table -AutoSize
} else {
    Write-Host "[OK] No environment variables matching sensitive patterns found." -ForegroundColor Green
}

# [ 3. Authenticode signature verification ] =============
Write-Host "`n[INFO] Authenticode Signatures in: $ScriptsPath" -ForegroundColor Cyan
Write-Host ("-" * 67) -ForegroundColor DarkGray

if (-not (Test-Path -Path $ScriptsPath -PathType Container)) {
    Write-Host "[ERROR] Directory '$ScriptsPath' does not exist.`n" -ForegroundColor Red
    exit 1
}

$scripts = Get-ChildItem -Path $ScriptsPath -Filter "*.ps1" -File

if ($scripts) {
    $signatureReport = $scripts | ForEach-Object {
        $signature = Get-AuthenticodeSignature -FilePath $_.FullName
        $issuer = if ($signature.SignerCertificate) {
            $signature.SignerCertificate.Subject
        } else {
            "(unsigned)"
        }

        [PSCustomObject]@{
            FileName = $_.Name
            Status   = $signature.Status
            Issuer   = $issuer
        }
    }

    $signatureReport | Format-Table -AutoSize
} else {
    Write-Host "[WARN] No .ps1 files found in '$ScriptsPath'.`n" -ForegroundColor Yellow
}
