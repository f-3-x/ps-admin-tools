# ps-admin-tools

A set of 6 PowerShell scripts for Windows diagnostics, log analysis, and basic security auditing. Originally developed for the *Scripting Programming* course as part of the Cybersecurity program at AGH University of Krakow, then refactored into standalone CLI tools.

## Scripts

| Script | Description | Admin Required |
| :--- | :--- | :---: |
| `Get-ProcessMemoryUsage.ps1` | Finds running processes by name pattern and calculates total/average RAM usage. | No |
| `Invoke-EnvironmentAudit.ps1` | Checks for broken `PATH` entries, scans `Env:` for potential secret names, and verifies `.ps1` Authenticode signatures. | No |
| `Invoke-LogSecurityScan.ps1` | Searches log files for security keywords, counts IPv4 occurrences, and exports an anonymized copy (masks IPs and emails). | No |
| `Get-SystemHealthReport.ps1` | Collects CPU, RAM, disk, running services, and `ExecutionPolicy` metrics; exports to CSV and JSON. | No |
| `Get-ApplicationEventErrors.ps1` | Pulls Error/Warning events from the `Application` log, extracts related `.exe`/`.dll` names, and exports a CSV report. | No |
| `Get-FailedLogonsAudit.ps1` | Parses XML data for Event ID `4625` (`Security` log), maps logon types, identifies top source IPs, and exports to CSV. | Yes |

## Repository Structure

```text
.
├── docs/       # Original assignment specifications (in Polish)
├── outputs/    # Generated reports (ignored by Git)
├── samples/    # Sample log file for testing Invoke-LogSecurityScan.ps1
└── scripts/    # PowerShell scripts
```

## Usage

Run from PowerShell in the repository root:

```powershell
# Check RAM usage for matching processes
.\scripts\Get-ProcessMemoryUsage.ps1

# Audit PATH, environment variables, and script signatures
.\scripts\Invoke-EnvironmentAudit.ps1 -ScriptsPath ".\scripts"

# Scan and anonymize the sample security log
.\scripts\Invoke-LogSecurityScan.ps1 -LogPath ".\samples\app_security.log"

# Collect system health snapshot (CSV + JSON)
.\scripts\Get-SystemHealthReport.ps1

# Get Application log errors from the last 14 days
.\scripts\Get-ApplicationEventErrors.ps1 -Days 14

# Audit failed logons (Event ID 4625) - run PowerShell as Administrator
.\scripts\Get-FailedLogonsAudit.ps1 -Days 7
```

## Requirements

* Windows 10 / 11 or Windows Server
* Windows PowerShell 5.1 or PowerShell 7+
* Administrator privileges for `Get-FailedLogonsAudit.ps1` (access to the `Security` event log)
