<#
.SYNOPSIS
    Audits failed Windows logon attempts (Event ID 4625) from the Security event log.
.DESCRIPTION
    Retrieves Event ID 4625 records for the specified time window, parses XML EventData
    fields, maps numeric LogonType codes to readable descriptions, exports the full report
    to CSV, and identifies the top source IP addresses. Requires Administrator privileges.
.PARAMETER Days
    Number of past days to query (1-365). Defaults to 14.
.PARAMETER OutputPath
    Optional path to the output CSV file. Defaults to ..\outputs\failed_logons_<timestamp>.csv.
.EXAMPLE
    .\Get-FailedLogonsAudit.ps1
.EXAMPLE
    .\Get-FailedLogonsAudit.ps1 -Days 7 -OutputPath ".\outputs\failed_logons.csv"
#>

[CmdletBinding()]
param (
    [ValidateRange(1, 365)]
    [int]$Days = 14,
    [string]$OutputPath = ""
)

if ([string]::IsNullOrWhiteSpace($OutputPath)) {
    $timestamp = Get-Date -Format "yyyy-MM-dd-HH-mm"
    $OutputPath = Join-Path -Path $PSScriptRoot -ChildPath "..\outputs\failed_logons_$timestamp.csv"
}

$logonTypes = @{
    "2"  = "Interactive"
    "3"  = "Network"
    "4"  = "Batch"
    "5"  = "Service"
    "7"  = "Unlock"
    "8"  = "Network (Cleartext)"
    "9"  = "NewCredentials"
    "10" = "RDP"
    "11" = "CachedInteractive"
}

# [ 1. Query Security log for Event ID 4625  ] =============
Write-Host "`n[INFO] Querying Security Log for Event ID 4625 (last $Days days)" -ForegroundColor Cyan
Write-Host ("-" * 67) -ForegroundColor DarkGray

$filter = @{
    LogName   = "Security"
    Id        = 4625
    StartTime = (Get-Date).AddDays(-$Days)
}

try {
    $events = Get-WinEvent -FilterHashtable $filter -ErrorAction Stop
} catch {
    Write-Host "[ERROR] Failed to retrieve Security log events." -ForegroundColor Red
    Write-Host "  Details: $($_.Exception.Message)"
    Write-Host "  Ensure you are running PowerShell as Administrator and that Event ID 4625 exists in the last $Days days.`n"
    exit 1
}

# [ 2. Parse XML EventData and build report  ] =============
$report = $events | ForEach-Object {
    $xml = [xml]$_.ToXml()

    $eventData = @{}
    foreach ($node in $xml.Event.EventData.Data) {
        $eventData[$node.Name] = $node.'#text'
    }

    $logonCode = $eventData["LogonType"]
    $logonDesc = if ($logonTypes.ContainsKey($logonCode)) {
        $logonTypes[$logonCode]
    } else {
        "Other ($logonCode)"
    }

    [PSCustomObject]@{
        TimeCreated      = $_.TimeCreated
        TargetUserName   = $eventData["TargetUserName"]
        TargetDomainName = $eventData["TargetDomainName"]
        IpAddress        = $eventData["IpAddress"]
        WorkstationName  = $eventData["WorkstationName"]
        LogonType        = $logonCode
        LogonTypeDesc    = $logonDesc
        FailureReason    = $eventData["FailureReason"]
        SubStatus        = $eventData["SubStatus"]
    }
}

# [ 3. Display report and export to CSV  ] =============
$report | Format-Table -AutoSize

try {
    $outputDir = Split-Path -Path $OutputPath -Parent
    if ($outputDir -and -not (Test-Path -Path $outputDir -PathType Container)) {
        New-Item -Path $outputDir -ItemType Directory -Force | Out-Null
    }

    $report | Export-Csv -Path $OutputPath -NoTypeInformation -Encoding UTF8 -ErrorAction Stop
    Write-Host "[OK] Report exported to CSV: $OutputPath" -ForegroundColor Green
} catch {
    Write-Host "[ERROR] Failed to write CSV report to '$OutputPath'." -ForegroundColor Red
    Write-Host "  Details: $($_.Exception.Message)"
}

# [ 4. Source IP analysis  ] =============
Write-Host "`n[INFO] Source IP Analysis" -ForegroundColor Cyan
Write-Host ("-" * 67) -ForegroundColor DarkGray

$validIpEntries = $report | Where-Object {
    -not [string]::IsNullOrWhiteSpace($_.IpAddress) -and $_.IpAddress -ne "-"
}

if ($validIpEntries) {
    $ipSummary = $validIpEntries |
        Group-Object -Property IpAddress |
        Sort-Object -Property Count -Descending

    $topGroup = $ipSummary | Select-Object -First 1
    $topIp = $topGroup.Name
    $topCount = $topGroup.Count
    $lastAttempt = ($topGroup.Group | Sort-Object -Property TimeCreated -Descending | Select-Object -First 1).TimeCreated

    Write-Host "[WARN] Top source IP : $topIp ($topCount failed attempts)" -ForegroundColor Yellow
    Write-Host "  Last attempt       : $($lastAttempt.ToString('yyyy-MM-dd HH:mm:ss'))"

    $ipSummary |
        Select-Object `
            @{Name = "IpAddress";      Expression = { $_.Name }},
            @{Name = "FailedAttempts"; Expression = { $_.Count }} |
        Format-Table -AutoSize
} else {
    Write-Host "[OK] No events with a valid source IP address found.`n" -ForegroundColor Green
}
