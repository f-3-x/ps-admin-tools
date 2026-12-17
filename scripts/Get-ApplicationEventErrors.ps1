<#
.SYNOPSIS
    Analyzes Error and Warning events from the Windows Application event log.
.DESCRIPTION
    Retrieves Error (Level 2) and Warning (Level 3) events from the Application log
    for the specified number of days, extracts referenced .exe/.dll filenames from
    event messages, exports the full report to CSV, and displays provider/level summaries.
.PARAMETER Days
    Number of past days to query (1-365). Defaults to 7.
.PARAMETER OutputPath
    Path to the output CSV report. Defaults to ..\outputs\application_events.csv.
.EXAMPLE
    .\Get-ApplicationEventErrors.ps1
.EXAMPLE
    .\Get-ApplicationEventErrors.ps1 -Days 14 -OutputPath ".\outputs\app_errors.csv"
#>

[CmdletBinding()]
param (
    [ValidateRange(1, 365)]
    [int]$Days = 7,
    [string]$OutputPath = (Join-Path -Path $PSScriptRoot -ChildPath "..\outputs\application_events.csv")
)

Write-Host "`n[INFO] Querying Application Log (Errors & Warnings, last $Days days)" -ForegroundColor Cyan
Write-Host ("-" * 67) -ForegroundColor DarkGray

$filter = @{
    LogName   = "Application"
    Level     = 2, 3
    StartTime = (Get-Date).AddDays(-$Days)
}

$events = Get-WinEvent -FilterHashtable $filter -ErrorAction SilentlyContinue

if (-not $events) {
    Write-Host "[OK] No Error or Warning events found in the last $Days days.`n" -ForegroundColor Green
    exit 0
}

$report = $events | ForEach-Object {
    $rawMessage = if ($_.Message) { $_.Message } else { "" }

    $relatedFile = "-"
    if ($rawMessage -match "[\w.-]+\.(?:exe|dll)") {
        $relatedFile = $Matches[0]
    }

    $cleanMessage = ($rawMessage -replace "[\r\n]+", " ").Trim()

    [PSCustomObject]@{
        TimeCreated  = $_.TimeCreated
        ProviderName = $_.ProviderName
        EventID      = $_.Id
        Level        = $_.LevelDisplayName
        RelatedFile  = $relatedFile
        Message      = $cleanMessage
    }
}

$report | Format-Table -Property TimeCreated, ProviderName, EventID, Level, RelatedFile -AutoSize

$outputDir = Split-Path -Path $OutputPath -Parent
if ($outputDir -and -not (Test-Path -Path $outputDir -PathType Container)) {
    New-Item -Path $outputDir -ItemType Directory -Force | Out-Null
}

$report | Export-Csv -Path $OutputPath -NoTypeInformation -Encoding UTF8
Write-Host "[OK] Full report exported to CSV: $OutputPath" -ForegroundColor Green

Write-Host "`n[INFO] Event Count by Provider" -ForegroundColor Cyan
Write-Host ("-" * 67) -ForegroundColor DarkGray

$report |
    Group-Object -Property ProviderName -NoElement |
    Sort-Object -Property Count -Descending |
    Select-Object `
        @{Name = "ProviderName"; Expression = { $_.Name }},
        @{Name = "EventCount";   Expression = { $_.Count }} |
    Format-Table -AutoSize

Write-Host "`n[INFO] Event Count by Level" -ForegroundColor Cyan
Write-Host ("-" * 67) -ForegroundColor DarkGray

$report |
    Group-Object -Property Level -NoElement |
    Sort-Object -Property Count -Descending |
    Select-Object `
        @{Name = "Level";      Expression = { $_.Name }},
        @{Name = "EventCount"; Expression = { $_.Count }} |
    Format-Table -AutoSize
