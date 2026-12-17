<#
.SYNOPSIS
    Scans a security log file for incidents, counts IPv4 occurrences, and exports an anonymized copy.
.DESCRIPTION
    Performs three log analysis operations:
    1. Searches for lines matching ERROR, FAILED, or UNAUTHORIZED.
    2. Extracts all IPv4 addresses via regex and summarizes their frequency.
    3. Masks all IPv4 addresses and email addresses and writes an anonymized log file.
.PARAMETER LogPath
    Path to the input log file. Defaults to ..\samples\app_security.log.
.PARAMETER OutputPath
    Path for the anonymized log file. Defaults to ..\outputs\app_security_anon.log.
.EXAMPLE
    .\Invoke-LogSecurityScan.ps1
.EXAMPLE
    .\Invoke-LogSecurityScan.ps1 -LogPath ".\samples\app_security.log"
#>

[CmdletBinding()]
param (
    [string]$LogPath = (Join-Path -Path $PSScriptRoot -ChildPath "..\samples\app_security.log"),
    [string]$OutputPath = (Join-Path -Path $PSScriptRoot -ChildPath "..\outputs\app_security_anon.log")
)

if (-not (Test-Path -Path $LogPath -PathType Leaf)) {
    Write-Host "[ERROR] Log file '$LogPath' does not exist." -ForegroundColor Red
    exit 1
}

# [ 1. Incident search ] =============
Write-Host "`n[INFO] Security Incidents (ERROR, FAILED, UNAUTHORIZED)" -ForegroundColor Cyan
Write-Host ("-" * 67) -ForegroundColor DarkGray

$incidents = Select-String -Path $LogPath -Pattern "ERROR|FAILED|UNAUTHORIZED" -Encoding UTF8

if ($incidents) {
    Write-Host "[WARN] Security incidents detected:" -ForegroundColor Yellow
    $incidents | Select-Object -Property Filename, LineNumber, Line | Format-Table -AutoSize -Wrap
} else {
    Write-Host "[OK] No security incidents found in '$LogPath'." -ForegroundColor Green
}

# [ 2. IPv4 extraction and frequency count ] =============
Write-Host "`n[INFO] IPv4 Address Frequency" -ForegroundColor Cyan
Write-Host ("-" * 67) -ForegroundColor DarkGray

$logContent = Get-Content -Path $LogPath -Raw -Encoding UTF8
$ipPattern = "\b(?:\d{1,3}\.){3}\d{1,3}\b"
$ipMatches = [regex]::Matches($logContent, $ipPattern)

if ($ipMatches.Count -gt 0) {
    $ipMatches |
        Select-Object -ExpandProperty Value |
        Group-Object -NoElement |
        Sort-Object -Property Count -Descending |
        Select-Object `
            @{Name = "IpAddress";   Expression = { $_.Name }},
            @{Name = "Occurrences"; Expression = { $_.Count }} |
        Format-Table -AutoSize
} else {
    Write-Host "[WARN] No IPv4 addresses found in log." -ForegroundColor Yellow
}

# [ 3. Log anonymization ] =============
Write-Host "`n[INFO] Log Anonymization" -ForegroundColor Cyan
Write-Host ("-" * 67) -ForegroundColor DarkGray

$emailPattern = "[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}"
$anonymizedContent = $logContent -replace $ipPattern, "[REDACTED_IP]"
$anonymizedContent = $anonymizedContent -replace $emailPattern, "[REDACTED_EMAIL]"

$outputDir = Split-Path -Path $OutputPath -Parent
if ($outputDir -and -not (Test-Path -Path $outputDir -PathType Container)) {
    New-Item -Path $outputDir -ItemType Directory -Force | Out-Null
}

Set-Content -Path $OutputPath -Value $anonymizedContent -Encoding UTF8
Write-Host "[OK] Anonymized log saved to: $OutputPath`n" -ForegroundColor Green
