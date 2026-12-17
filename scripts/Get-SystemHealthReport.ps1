<#
.SYNOPSIS
    Collects Windows system health metrics and exports them to CSV and JSON.
.DESCRIPTION
    Defines the Get-SystemHealth function to gather CPU load, RAM usage, disk space,
    running service count, and effective PowerShell ExecutionPolicy. Displays the
    snapshot in the console, appends it to a CSV file, and writes the latest state to JSON.
.PARAMETER DriveLetter
    Target filesystem drive letter to inspect. Defaults to "C".
.PARAMETER CsvPath
    Path to the output CSV file. Defaults to ..\outputs\system_health.csv.
.PARAMETER JsonPath
    Path to the output JSON file. Defaults to ..\outputs\system_health.json.
.EXAMPLE
    .\Get-SystemHealthReport.ps1
.EXAMPLE
    .\Get-SystemHealthReport.ps1 -DriveLetter "D" -CsvPath ".\outputs\custom_health.csv"
#>

[CmdletBinding()]
param (
    [string]$DriveLetter = "C",
    [string]$CsvPath = (Join-Path -Path $PSScriptRoot -ChildPath "..\outputs\system_health.csv"),
    [string]$JsonPath = (Join-Path -Path $PSScriptRoot -ChildPath "..\outputs\system_health.json")
)

function Get-SystemHealth {
    <#
    .SYNOPSIS
        Gathers current CPU, RAM, disk, service, and ExecutionPolicy metrics.
    .DESCRIPTION
        Queries CIM classes (Win32_Processor, Win32_OperatingSystem), filesystem drives,
        Windows services, and the effective ExecutionPolicy, returning a single PSCustomObject.
    .PARAMETER DriveLetter
        Target drive letter to check. Defaults to "C".
    .EXAMPLE
        Get-SystemHealth
    .EXAMPLE
        Get-SystemHealth -DriveLetter "D" | Format-List
    #>

    [CmdletBinding()]
    param (
        [string]$DriveLetter = "C"
    )

    # [ 1. CPU load ] =============
    $cpuInfo = Get-CimInstance -ClassName Win32_Processor
    $cpuAverage = ($cpuInfo | Measure-Object -Property LoadPercentage -Average).Average
    $cpuPercent = [math]::Round($cpuAverage, 2)

    # [ 2. Physical memory ] =============
    $osInfo = Get-CimInstance -ClassName Win32_OperatingSystem
    $ramTotalGB = [math]::Round(($osInfo.TotalVisibleMemorySize * 1KB) / 1GB, 2)
    $ramFreeGB = [math]::Round(($osInfo.FreePhysicalMemory * 1KB) / 1GB, 2)
    $ramUsedGB = [math]::Round($ramTotalGB - $ramFreeGB, 2)
    $ramUsedPercent = [math]::Round(($ramUsedGB / $ramTotalGB) * 100, 2)

    # [ 3. Disk usage ] =============
    $drive = Get-PSDrive -Name $DriveLetter -PSProvider FileSystem
    $driveUsedGB = [math]::Round($drive.Used / 1GB, 2)
    $driveFreeGB = [math]::Round($drive.Free / 1GB, 2)
    $driveTotalGB = $driveUsedGB + $driveFreeGB
    $driveFreePercent = [math]::Round(($driveFreeGB / $driveTotalGB) * 100, 2)

    # [ 4. Running services ] =============
    $runningServices = (Get-Service | Where-Object { $_.Status -eq "Running" }).Count

    # [ 5. Effective ExecutionPolicy ] =============
    $executionPolicy = (Get-ExecutionPolicy).ToString()
    if ($executionPolicy -in "Bypass", "Unrestricted") {
        Write-Warning "Active ExecutionPolicy ($executionPolicy) reduces protection against unsigned scripts."
    }

    [PSCustomObject]@{
        Timestamp        = (Get-Date -Format "yyyy-MM-dd HH:mm:ss")
        CpuLoadPercent   = $cpuPercent
        RamTotalGB       = $ramTotalGB
        RamFreeGB        = $ramFreeGB
        RamUsedGB        = $ramUsedGB
        RamUsedPercent   = $ramUsedPercent
        DriveLetter      = $DriveLetter
        DriveUsedGB      = $driveUsedGB
        DriveFreeGB      = $driveFreeGB
        DriveFreePercent = $driveFreePercent
        RunningServices  = $runningServices
        ExecutionPolicy  = $executionPolicy
    }
}

Write-Host "`n[INFO] System Health Snapshot (Get-SystemHealth)" -ForegroundColor Cyan
Write-Host ("-" * 67) -ForegroundColor DarkGray

$snapshot = Get-SystemHealth -DriveLetter $DriveLetter
$snapshot | Format-List

foreach ($path in @($CsvPath, $JsonPath)) {
    $dir = Split-Path -Path $path -Parent
    if ($dir -and -not (Test-Path -Path $dir -PathType Container)) {
        New-Item -Path $dir -ItemType Directory -Force | Out-Null
    }
}

$snapshot | Export-Csv -Path $CsvPath -Append -NoTypeInformation -Encoding UTF8
Write-Host "[OK] Appended metrics to CSV: $CsvPath" -ForegroundColor Green

$snapshot | ConvertTo-Json | Set-Content -Path $JsonPath -Encoding UTF8
Write-Host "[OK] Saved current snapshot to JSON: $JsonPath`n" -ForegroundColor Green
