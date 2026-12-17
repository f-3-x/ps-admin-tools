<#
.SYNOPSIS
    Monitors running processes matching a name pattern and summarizes their RAM usage.
.DESCRIPTION
    Defines the Find-ProcessByName function to query active Windows processes by wildcard
    pattern, display their PID and physical memory usage (WorkingSet in MB), and calculate
    total and average memory consumption.
.PARAMETER Pattern
    Optional process name pattern. If omitted, runs a set of default demonstration queries.
.EXAMPLE
    .\Get-ProcessMemoryUsage.ps1
.EXAMPLE
    .\Get-ProcessMemoryUsage.ps1 -Pattern "chrome"
#>

[CmdletBinding()]
param (
    [string]$Pattern
)

function Find-ProcessByName {
    [CmdletBinding()]
    param (
        [string]$Pattern = "powershell"
    )

    $processes = Get-Process -Name "*$Pattern*" -ErrorAction SilentlyContinue

    Write-Host "`n[INFO] Process memory check for pattern: '$Pattern'" -ForegroundColor Cyan
    Write-Host ("-" * 67) -ForegroundColor DarkGray

    if (-not $processes) {
        Write-Host "[WARN] No running processes found matching: '$Pattern'.`n" -ForegroundColor Yellow
        return
    }

    $processes |
        Sort-Object -Property WorkingSet -Descending |
        Select-Object `
            @{Name = "Name";   Expression = { $_.Name }},
            @{Name = "PID";    Expression = { $_.Id }},
            @{Name = "RAM_MB"; Expression = { [math]::Round($_.WorkingSet / 1MB, 2) }} |
        Format-Table -AutoSize

    $stats = $processes | Measure-Object -Property WorkingSet -Sum -Average
    $totalMB = [math]::Round($stats.Sum / 1MB, 2)
    $averageMB = [math]::Round($stats.Average / 1MB, 2)

    Write-Host "  Total processes : $($stats.Count)"
    Write-Host "  Total RAM usage : $totalMB MB"
    Write-Host "  Avg RAM usage   : $averageMB MB`n"

    
}

if (-not [string]::IsNullOrWhiteSpace($Pattern)) {
    Find-ProcessByName -Pattern $Pattern
} else {
    Find-ProcessByName -Pattern "powershell"
    Find-ProcessByName -Pattern "msedge"
    Find-ProcessByName -Pattern "svchost"
    Find-ProcessByName -Pattern "nonexistent_process"
}
