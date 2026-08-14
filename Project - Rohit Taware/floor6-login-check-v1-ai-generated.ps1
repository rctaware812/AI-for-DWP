# Floor 6 Login Performance Diagnostic Script - AI GENERATED (INITIAL)
# Purpose: Check for document management app logon-time component delays
# Read-Only Script: No system modifications
# PowerShell Version: 5.1

param(
    [switch]$DryRun = $false
)

Write-Host "Floor 6 Login Performance Check - AI Generated Version" -ForegroundColor Yellow
Write-Host "Role: DWP Service-Desk Analyst" -ForegroundColor Cyan
Write-Host "Scope: Read-only diagnostic only" -ForegroundColor Cyan
Write-Host ""

# ============================================================================
# SECTION 1: Verify prerequisites and elevated access
# ============================================================================
Write-Host "=== SECTION 1: Prerequisites Check ===" -ForegroundColor Green

# Check if running as administrator - VERIFY BEFORE RUNNING: Ensure you have local admin or equivalent on this device
if (-not ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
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
$AppSearchPaths = @(
    "C:\Program Files\*Document*",
    "C:\Program Files (x86)\*Document*",
    "C:\Program Files\*DMS*",
    "C:\ProgramData\*Document*"
)

$AppInstances = @()
foreach ($Path in $AppSearchPaths) {
    $Found = Get-ChildItem -Path $Path -Directory -ErrorAction SilentlyContinue
    if ($Found) {
        $AppInstances += $Found
        Write-Host "Found app instance: $($Found.FullName)" -ForegroundColor Cyan
    }
}

if ($AppInstances.Count -eq 0) {
    Write-Host "No document management app instances found in standard paths. Check if app name contains different keywords." -ForegroundColor Yellow
}

# ============================================================================
# SECTION 3: Check for startup/logon components
# ============================================================================
Write-Host "`n=== SECTION 3: Startup/Logon Component Check ===" -ForegroundColor Green

# 3A: Registry startup entries - VERIFY BEFORE RUNNING: This query targets HKLM and HKCU Run keys
Write-Host "`n3A: Registry Run Keys (HKLM and HKCU)" -ForegroundColor Cyan
$RegPathsRun = @(
    "HKLM:\Software\Microsoft\Windows\CurrentVersion\Run",
    "HKCU:\Software\Microsoft\Windows\CurrentVersion\Run"
)

foreach ($RegPath in $RegPathsRun) {
    try {
        $RunKeys = Get-ItemProperty -Path $RegPath -ErrorAction SilentlyContinue
        if ($RunKeys) {
            $AppRelated = $RunKeys.PSObject.Properties | Where-Object { $_.Value -match "Document|DMS|App" }
            if ($AppRelated) {
                Write-Host "Startup entry found in $RegPath" -ForegroundColor Yellow
                $AppRelated | ForEach-Object { Write-Host "  Name: $($_.Name) | Value: $($_.Value)" -ForegroundColor Cyan }
            }
        }
    } catch {
        Write-Host "Unable to read $RegPath - may require elevation" -ForegroundColor Yellow
    }
}

# 3B: Windows Services - VERIFY BEFORE RUNNING: Service names are case-insensitive; confirm service names in your app
Write-Host "`n3B: Windows Services" -ForegroundColor Cyan
$AppServices = Get-Service -ErrorAction SilentlyContinue | Where-Object { $_.Name -match "Document|DMS|App" }
if ($AppServices) {
    Write-Host "Services found:" -ForegroundColor Cyan
    $AppServices | Format-Table -AutoSize -Property Name, DisplayName, Status, StartType
} else {
    Write-Host "No matching services found." -ForegroundColor Gray
}

# 3C: Scheduled Tasks - VERIFY BEFORE RUNNING: Check task scheduler for logon-triggered tasks
Write-Host "`n3C: Scheduled Tasks (Logon Trigger)" -ForegroundColor Cyan
try {
    $Tasks = Get-ScheduledTask -ErrorAction SilentlyContinue | Where-Object { $_.Triggers.Subscription -match "Logon" }
    $AppTasks = $Tasks | Where-Object { $_.Description -match "Document|DMS|App" -or $_.TaskName -match "Document|DMS|App" }
    if ($AppTasks) {
        Write-Host "Logon-triggered tasks found:" -ForegroundColor Cyan
        $AppTasks | Format-Table -AutoSize -Property TaskName, Description, State
    } else {
        Write-Host "No logon-triggered app tasks found." -ForegroundColor Gray
    }
} catch {
    Write-Host "Unable to query scheduled tasks - may require elevation" -ForegroundColor Yellow
}

# ============================================================================
# SECTION 4: Event log analysis - login delay signals
# ============================================================================
Write-Host "`n=== SECTION 4: Event Log Analysis ===" -ForegroundColor Green

# 4A: System log for logon events - VERIFY BEFORE RUNNING: This queries the last 24 hours
Write-Host "`n4A: System Log - Logon Events (Last 24 hours)" -ForegroundColor Cyan
$LogonEvents = Get-WinEvent -LogName System -FilterHashtable @{
    ID = @(7001, 7002)  # Network logon success/failure
    StartTime = (Get-Date).AddHours(-24)
} -ErrorAction SilentlyContinue | Select-Object -First 10

if ($LogonEvents) {
    Write-Host "Recent logon events:" -ForegroundColor Cyan
    $LogonEvents | Format-Table -AutoSize -Property TimeCreated, ID, Message
} else {
    Write-Host "No recent logon events in System log." -ForegroundColor Gray
}

# 4B: Application log for app-specific errors - VERIFY BEFORE RUNNING: Filter string matches document/DMS app events
Write-Host "`n4B: Application Log - App Errors (Last 24 hours)" -ForegroundColor Cyan
$AppErrors = Get-WinEvent -LogName Application -FilterHashtable @{
    StartTime = (Get-Date).AddHours(-24)
} -ErrorAction SilentlyContinue | Where-Object { $_.Message -match "Document|DMS|App" } | Select-Object -First 10

if ($AppErrors) {
    Write-Host "Recent app-related errors:" -ForegroundColor Cyan
    $AppErrors | Format-Table -AutoSize -Property TimeCreated, LevelDisplayName, ProviderName, Message
} else {
    Write-Host "No recent app-related errors in Application log." -ForegroundColor Gray
}

# ============================================================================
# SECTION 5: Current process and performance snapshot
# ============================================================================
Write-Host "`n=== SECTION 5: Process and Performance Snapshot ===" -ForegroundColor Green

# 5A: Check if app processes are running - VERIFY BEFORE RUNNING: Process names should match actual app executables
Write-Host "`n5A: Running Processes (App-related)" -ForegroundColor Cyan
$RunningProcs = Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -match "Document|DMS|App" }
if ($RunningProcs) {
    Write-Host "App processes running:" -ForegroundColor Cyan
    $RunningProcs | Format-Table -AutoSize -Property Name, ID, Handles, WorkingSet, CPU
} else {
    Write-Host "No matching app processes currently running." -ForegroundColor Gray
}

# 5B: CPU and disk utilization baseline - VERIFY BEFORE RUNNING: This takes 5-second sample
Write-Host "`n5B: System Performance Baseline (5-second sample)" -ForegroundColor Cyan
$CPUBefore = (Get-WmiObject Win32_PerfFormattedData_PerfOS_Processor | Where-Object { $_.Name -eq "_Total" }).PercentProcessorTime
$DiskReads = (Get-WmiObject Win32_PerfFormattedData_PerfDisk_LogicalDisk | Where-Object { $_.Name -eq "C:" }).DiskReadsPersec

Write-Host "CPU Usage: $CPUBefore%" -ForegroundColor Cyan
Write-Host "Disk Reads/sec (C:): $DiskReads" -ForegroundColor Cyan

# ============================================================================
# SECTION 6: Summary and next steps
# ============================================================================
Write-Host "`n=== SECTION 6: Summary and Recommendations ===" -ForegroundColor Green

Write-Host "`nDiagnostic Output:" -ForegroundColor Cyan
Write-Host "- If app startup entries or services found: likely culprit for logon delay" -ForegroundColor Yellow
Write-Host "- If app processes show high CPU/memory: indicates heavy first-run work" -ForegroundColor Yellow
Write-Host "- If Application log shows errors: investigate specific error codes" -ForegroundColor Yellow

Write-Host "`nNext Steps:" -ForegroundColor Cyan
Write-Host "1. Review startup entries and services - disable app startup if present and test login" -ForegroundColor White
Write-Host "2. Check event logs for app-specific errors during logon window" -ForegroundColor White
Write-Host "3. Monitor process CPU/memory during next sign-in to confirm bottleneck" -ForegroundColor White

Write-Host "`nScript Complete. No system changes were made (read-only mode)." -ForegroundColor Green
