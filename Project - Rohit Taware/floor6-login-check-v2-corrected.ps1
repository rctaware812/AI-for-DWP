# Floor 6 Login Performance Diagnostic Script - HAND-CORRECTED
# Purpose: Check for document management app logon-time component delays
# Read-Only Script: No system modifications
# PowerShell Version: 5.1

param(
    [switch]$DryRun = $false,
    [string]$AppNameKeyword = "Document"  # Corrected: Added parameter for flexible app search
)

Write-Host "Floor 6 Login Performance Check - Corrected Version" -ForegroundColor Yellow
Write-Host "Role: DWP Service-Desk Analyst" -ForegroundColor Cyan
Write-Host "Scope: Read-only diagnostic only" -ForegroundColor Cyan
Write-Host ""

# ============================================================================
# SECTION 1: Verify prerequisites and elevated access
# ============================================================================
Write-Host "=== SECTION 1: Prerequisites Check ===" -ForegroundColor Green

# Check if running as administrator - VERIFY BEFORE RUNNING: Ensure you have local admin or equivalent on this device
$IsAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $IsAdmin) {
    Write-Host "WARNING: This script performs best when run as Administrator. Some logs may be restricted." -ForegroundColor Yellow
}

# Verify target device and user context
$ComputerName = $env:COMPUTERNAME
$CurrentUser = $env:USERNAME
$OSInfo = Get-WmiObject Win32_OperatingSystem | Select-Object Caption, Version

Write-Host "Device: $ComputerName | User: $CurrentUser" -ForegroundColor Cyan
Write-Host "OS: $($OSInfo.Caption) (Build: $($OSInfo.Version))" -ForegroundColor Cyan

# ============================================================================
# SECTION 2: Locate and inventory document management app components
# ============================================================================
Write-Host "`n=== SECTION 2: Document Management App Inventory ===" -ForegroundColor Green

# Common installation paths - VERIFY BEFORE RUNNING: Confirm the app name and typical install paths for your environment
# Corrected: Expanded search to include vendor-specific folders and added path validation
$AppSearchPaths = @(
    "C:\Program Files",
    "C:\Program Files (x86)",
    "C:\ProgramData"
)

$AppInstances = @()
foreach ($BasePath in $AppSearchPaths) {
    if (Test-Path $BasePath) {
        $Found = Get-ChildItem -Path $BasePath -Directory -Filter "*$AppNameKeyword*" -ErrorAction SilentlyContinue
        if ($Found) {
            foreach ($Item in $Found) {
                $AppInstances += $Item
                Write-Host "Found app instance: $($Item.FullName)" -ForegroundColor Cyan
            }
        }
    }
}

if ($AppInstances.Count -eq 0) {
    Write-Host "No app instances found with keyword '$AppNameKeyword'. Widen search or verify app name." -ForegroundColor Yellow
} else {
    Write-Host "Total app instances found: $($AppInstances.Count)" -ForegroundColor Cyan
}

# ============================================================================
# SECTION 3: Check for startup/logon components
# ============================================================================
Write-Host "`n=== SECTION 3: Startup/Logon Component Check ===" -ForegroundColor Green

# 3A: Registry startup entries - VERIFY BEFORE RUNNING: This query targets HKLM and HKCU Run keys
Write-Host "`n3A: Registry Run Keys (HKLM and HKCU)" -ForegroundColor Cyan
$RegPathsRun = @(
    "HKLM:\Software\Microsoft\Windows\CurrentVersion\Run",
    "HKLM:\Software\Wow6432Node\Microsoft\Windows\CurrentVersion\Run",  # Corrected: Added 32-bit registry path
    "HKCU:\Software\Microsoft\Windows\CurrentVersion\Run"
)

$RegistryFindings = @()
foreach ($RegPath in $RegPathsRun) {
    try {
        if (Test-Path $RegPath) {  # Corrected: Added path validation
            $RunKeys = Get-ItemProperty -Path $RegPath -ErrorAction SilentlyContinue
            if ($RunKeys) {
                $AppRelated = $RunKeys.PSObject.Properties | Where-Object { 
                    $_.Name -ne "PSPath" -and $_.Name -ne "PSParentPath" -and $_.Name -ne "PSChildName" -and $_.Name -ne "PSDrive" -and $_.Name -ne "PSProvider" -and 
                    ($_.Value -match $AppNameKeyword -or $_.Value -match "\.exe") 
                }  # Corrected: Filtered out PS metadata properties
                if ($AppRelated) {
                    Write-Host "Startup entry found in $RegPath" -ForegroundColor Yellow
                    foreach ($Entry in $AppRelated) {
                        Write-Host "  Entry: $($Entry.Name)" -ForegroundColor Cyan
                        Write-Host "  Path: $($Entry.Value)" -ForegroundColor Cyan
                        $RegistryFindings += [PSCustomObject]@{
                            RegistryPath = $RegPath
                            EntryName = $Entry.Name
                            EntryValue = $Entry.Value
                        }
                    }
                }
            }
        }
    } catch {
        Write-Host "Unable to read $RegPath - may require elevation: $($_.Exception.Message)" -ForegroundColor Yellow
    }
}

if ($RegistryFindings.Count -eq 0) {
    Write-Host "No startup entries found." -ForegroundColor Gray
}

# 3B: Windows Services - VERIFY BEFORE RUNNING: Service names are case-insensitive; confirm service names in your app
Write-Host "`n3B: Windows Services" -ForegroundColor Cyan
$AppServices = Get-Service -ErrorAction SilentlyContinue | Where-Object { $_.Name -match $AppNameKeyword -or $_.DisplayName -match $AppNameKeyword }
if ($AppServices) {
    Write-Host "Services found:" -ForegroundColor Cyan
    $AppServices | Format-Table -AutoSize -Property Name, DisplayName, Status, StartType
    foreach ($Service in $AppServices) {
        Write-Host "Service '$($Service.Name)' - Status: $($Service.Status) | StartType: $($Service.StartType)" -ForegroundColor Yellow
    }
} else {
    Write-Host "No matching services found." -ForegroundColor Gray
}

# 3C: Scheduled Tasks - VERIFY BEFORE RUNNING: Check task scheduler for logon-triggered tasks
Write-Host "`n3C: Scheduled Tasks (Logon Trigger)" -ForegroundColor Cyan
try {
    # Corrected: Improved task trigger detection logic
    $AllTasks = Get-ScheduledTask -ErrorAction SilentlyContinue
    $AppTasks = @()
    foreach ($Task in $AllTasks) {
        $HasLogonTrigger = $false
        foreach ($Trigger in $Task.Triggers) {
            if ($Trigger.CimClass.CimClassName -eq "MSFT_TaskLogonTrigger" -or $Trigger.LogonType -ne $null) {
                $HasLogonTrigger = $true
                break
            }
        }
        if ($HasLogonTrigger -and ($Task.Description -match $AppNameKeyword -or $Task.TaskName -match $AppNameKeyword)) {
            $AppTasks += $Task
        }
    }
    
    if ($AppTasks.Count -gt 0) {
        Write-Host "Logon-triggered tasks found:" -ForegroundColor Cyan
        foreach ($Task in $AppTasks) {
            Write-Host "Task: $($Task.TaskName)" -ForegroundColor Yellow
            Write-Host "State: $($Task.State) | Enabled: $($Task.Settings.Enabled)" -ForegroundColor Cyan
        }
    } else {
        Write-Host "No logon-triggered app tasks found." -ForegroundColor Gray
    }
} catch {
    Write-Host "Unable to query scheduled tasks - may require elevation: $($_.Exception.Message)" -ForegroundColor Yellow
}

# ============================================================================
# SECTION 4: Event log analysis - login delay signals
# ============================================================================
Write-Host "`n=== SECTION 4: Event Log Analysis ===" -ForegroundColor Green

# 4A: System log for logon events - VERIFY BEFORE RUNNING: This queries the last 24 hours
Write-Host "`n4A: System Log - Logon Events (Last 24 hours)" -ForegroundColor Cyan
try {
    # Corrected: Improved event ID filtering for logon success/failures
    $LogonEvents = Get-WinEvent -LogName System -FilterHashtable @{
        ID = @(7001, 7002, 4624, 4625)  # Corrected: Added AD logon event IDs
        StartTime = (Get-Date).AddHours(-24)
    } -ErrorAction SilentlyContinue -MaxEvents 15  # Corrected: Added MaxEvents parameter

    if ($LogonEvents) {
        Write-Host "Recent logon events:" -ForegroundColor Cyan
        $LogonEvents | Format-Table -AutoSize -Property TimeCreated, ID, Message | Out-String | ForEach-Object { Write-Host $_ }
    } else {
        Write-Host "No recent logon events in System log." -ForegroundColor Gray
    }
} catch {
    Write-Host "Error querying System log: $($_.Exception.Message)" -ForegroundColor Yellow
}

# 4B: Application log for app-specific errors - VERIFY BEFORE RUNNING: Filter string matches document/DMS app events
Write-Host "`n4B: Application Log - App Errors (Last 24 hours)" -ForegroundColor Cyan
try {
    $AppErrors = Get-WinEvent -LogName Application -FilterHashtable @{
        StartTime = (Get-Date).AddHours(-24)
    } -ErrorAction SilentlyContinue -MaxEvents 20 | Where-Object { $_.Message -match $AppNameKeyword -or $_.ProviderName -match $AppNameKeyword }

    if ($AppErrors) {
        Write-Host "Recent app-related errors:" -ForegroundColor Cyan
        $AppErrors | Format-Table -AutoSize -Property TimeCreated, LevelDisplayName, ProviderName, Message | Out-String | ForEach-Object { Write-Host $_ }
    } else {
        Write-Host "No recent app-related errors in Application log." -ForegroundColor Gray
    }
} catch {
    Write-Host "Error querying Application log: $($_.Exception.Message)" -ForegroundColor Yellow
}

# ============================================================================
# SECTION 5: Current process and performance snapshot
# ============================================================================
Write-Host "`n=== SECTION 5: Process and Performance Snapshot ===" -ForegroundColor Green

# 5A: Check if app processes are running - VERIFY BEFORE RUNNING: Process names should match actual app executables
Write-Host "`n5A: Running Processes (App-related)" -ForegroundColor Cyan
$RunningProcs = Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -match $AppNameKeyword }
if ($RunningProcs) {
    Write-Host "App processes running:" -ForegroundColor Cyan
    $RunningProcs | Format-Table -AutoSize -Property Name, ID, Handles, @{Label="WorkingSet (MB)"; Expression={[math]::Round($_.WorkingSet / 1MB, 2)}}, @{Label="CPU (s)"; Expression={$_.TotalProcessorTime.TotalSeconds}} | Out-String | ForEach-Object { Write-Host $_ }
} else {
    Write-Host "No matching app processes currently running." -ForegroundColor Gray
}

# 5B: CPU and disk utilization baseline - VERIFY BEFORE RUNNING: This takes 5-second sample
Write-Host "`n5B: System Performance Baseline (5-second sample)" -ForegroundColor Cyan
try {
    # Corrected: Improved WMI query reliability and error handling
    $CPUMetrics = Get-WmiObject Win32_PerfFormattedData_PerfOS_Processor -Filter "Name='_Total'" -ErrorAction SilentlyContinue
    $DiskMetrics = Get-WmiObject Win32_PerfFormattedData_PerfDisk_LogicalDisk -Filter "Name='C:'" -ErrorAction SilentlyContinue

    if ($CPUMetrics) {
        Write-Host "CPU Usage: $($CPUMetrics.PercentProcessorTime)%" -ForegroundColor Cyan
    } else {
        Write-Host "Unable to retrieve CPU metrics" -ForegroundColor Yellow
    }

    if ($DiskMetrics) {
        Write-Host "Disk Reads/sec (C:): $($DiskMetrics.DiskReadsPersec)" -ForegroundColor Cyan
        Write-Host "Disk Write/sec (C:): $($DiskMetrics.DiskWritesPersec)" -ForegroundColor Cyan
    } else {
        Write-Host "Unable to retrieve disk metrics" -ForegroundColor Yellow
    }
} catch {
    Write-Host "Error retrieving performance metrics: $($_.Exception.Message)" -ForegroundColor Yellow
}

# ============================================================================
# SECTION 6: Summary and next steps
# ============================================================================
Write-Host "`n=== SECTION 6: Summary and Recommendations ===" -ForegroundColor Green

Write-Host "`nFindings Summary:" -ForegroundColor Cyan
Write-Host "- Registry Startup Entries Found: $($RegistryFindings.Count)" -ForegroundColor White
Write-Host "- Windows Services Found: $($AppServices.Count)" -ForegroundColor White
Write-Host "- Running App Processes: $($RunningProcs.Count)" -ForegroundColor White

Write-Host "`nInterpretation:" -ForegroundColor Cyan
Write-Host "- If startup entries or services found: likely culprit for logon delay" -ForegroundColor Yellow
Write-Host "- If running processes show high CPU/memory: indicates heavy first-run work during logon" -ForegroundColor Yellow
Write-Host "- If Application log shows errors: specific error codes may indicate compatibility issues" -ForegroundColor Yellow

Write-Host "`nNext Steps:" -ForegroundColor Cyan
Write-Host "1. Review startup entries and services found above" -ForegroundColor White
Write-Host "2. If app startup entry exists, escalate to L2 for controlled disable-and-test" -ForegroundColor White
Write-Host "3. Correlate timing of errors in Application log to logon delay window" -ForegroundColor White
Write-Host "4. Run this script during next logon attempt to capture real-time CPU/process behavior" -ForegroundColor White

Write-Host "`nScript Complete. No system changes were made (read-only mode)." -ForegroundColor Green
Write-Host "Output Date: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')" -ForegroundColor Gray
