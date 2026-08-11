#Requires -Version 5.1
# =============================================================
# Endpoint Health Report
# Purpose : Read-only diagnostic snapshot for DWP engineers.
#           No system state is modified anywhere in this script.
# Usage   : Run from an elevated PowerShell 5.1 prompt.
# =============================================================


# ---------------------------------------------------------------
# SECTION 1 – SYSTEM UPTIME
# Queries Win32_OperatingSystem via WMI to get the last boot time,
# then calculates elapsed time to show days / hours / minutes up.
# ---------------------------------------------------------------

Write-Host ""
Write-Host "===== SECTION 1: SYSTEM UPTIME =====" -ForegroundColor Cyan

# [VERIFY] WMI requires appropriate permissions; may need local admin on hardened endpoints.
$os       = Get-WmiObject -Class Win32_OperatingSystem
$lastBoot = $os.ConvertToDateTime($os.LastBootUpTime)
$uptime   = (Get-Date) - $lastBoot

Write-Host "Last Boot : $lastBoot"
Write-Host ("Uptime    : {0}d {1}h {2}m" -f $uptime.Days, $uptime.Hours, $uptime.Minutes)


# ---------------------------------------------------------------
# SECTION 2 – FREE DISK SPACE
# Retrieves all fixed local drives (DriveType 3) and reports
# free space, total size, and percentage used per drive.
# Sizes are converted from bytes to GB for readability.
# ---------------------------------------------------------------

Write-Host ""
Write-Host "===== SECTION 2: FREE DISK SPACE =====" -ForegroundColor Cyan

# [VERIFY] DriveType 3 = local fixed disks only; adjust filter if USB or mapped drives are needed.
$disks = Get-WmiObject -Class Win32_LogicalDisk -Filter "DriveType = 3"

foreach ($disk in $disks) {
    $totalGB = [math]::Round($disk.Size      / 1GB, 2)
    $freeGB  = [math]::Round($disk.FreeSpace / 1GB, 2)
    $usedPct = [math]::Round((($disk.Size - $disk.FreeSpace) / $disk.Size) * 100, 1)

    Write-Host ("Drive {0} | Free: {1} GB of {2} GB | Used: {3}%" -f `
        $disk.DeviceID, $freeGB, $totalGB, $usedPct)
}


# ---------------------------------------------------------------
# SECTION 3 – PENDING REBOOT CHECK
# Inspects three registry locations that Windows uses to signal
# a reboot is required: Windows Update, Component-Based Servicing
# (CBS), and pending file rename operations left by installers.
# Only reads the registry — does NOT trigger or schedule a reboot.
# ---------------------------------------------------------------

Write-Host ""
Write-Host "===== SECTION 3: PENDING REBOOT =====" -ForegroundColor Cyan

$rebootPending = $false
$rebootReasons = @()

# Windows Update reboot flag
# [VERIFY] Key path is correct for Windows 10/11 and Server 2016+; confirm on any older OS builds.
$wuKey = "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired"
if (Test-Path $wuKey) {
    $rebootPending = $true
    $rebootReasons += "Windows Update requires a reboot"
}

# Component-Based Servicing reboot flag
$cbsKey = "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending"
if (Test-Path $cbsKey) {
    $rebootPending = $true
    $rebootReasons += "CBS (Component Based Servicing) requires a reboot"
}

# Pending file rename operations written by software installers
$sessionMgrPath = "HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager"
$pfro = Get-ItemProperty -Path $sessionMgrPath -Name "PendingFileRenameOperations" -ErrorAction SilentlyContinue
if ($null -ne $pfro) {
    $rebootPending = $true
    $rebootReasons += "Pending file rename operations detected (set by an installer)"
}

if ($rebootPending) {
    Write-Host "REBOOT PENDING : YES" -ForegroundColor Yellow
    $rebootReasons | ForEach-Object { Write-Host "  - $_" }
} else {
    Write-Host "REBOOT PENDING : No" -ForegroundColor Green
}


# ---------------------------------------------------------------
# SECTION 4 – TOP 5 PROCESSES BY MEMORY (WORKING SET)
# Lists the five processes consuming the most physical RAM.
# WorkingSet64 (bytes) is divided by 1 MB for display.
# ---------------------------------------------------------------

Write-Host ""
Write-Host "===== SECTION 4: TOP 5 PROCESSES BY MEMORY (Working Set) =====" -ForegroundColor Cyan

# [VERIFY] ErrorAction SilentlyContinue suppresses access-denied errors for protected OS processes; confirm this is acceptable per your logging policy.
Get-Process -ErrorAction SilentlyContinue |
    Sort-Object WorkingSet64 -Descending |
    Select-Object -First 5 -Property Name, Id,
        @{ Name = "ExecutablePath"; Expression = { if ($_.Path) { $_.Path } else { "N/A (access denied or system process)" } } },
        @{ Name = "WorkingSet_MB"; Expression = { [math]::Round($_.WorkingSet64 / 1MB, 1) } } |
    Format-Table -AutoSize


# ---------------------------------------------------------------
# SECTION 5 – TOP 5 PROCESSES BY CPU
# Lists the five processes with the highest cumulative CPU time.
# The CPU property is total processor-seconds since process start,
# NOT a live percentage — interpret values relative to uptime.
# ---------------------------------------------------------------

Write-Host ""
Write-Host "===== SECTION 5: TOP 5 PROCESSES BY CPU (Cumulative CPU Seconds) =====" -ForegroundColor Cyan

# [VERIFY] CPU figures are cumulative seconds, not instantaneous %. A high value may simply mean a long-running process.
Get-Process -ErrorAction SilentlyContinue |
    Where-Object { $_.CPU -ne $null } |
    Sort-Object CPU -Descending |
    Select-Object -First 5 -Property Name, Id,
        @{ Name = "ExecutablePath"; Expression = { if ($_.Path) { $_.Path } else { "N/A (access denied or system process)" } } },
        @{ Name = "CPU_Seconds"; Expression = { [math]::Round($_.CPU, 1) } } |
    Format-Table -AutoSize


# ---------------------------------------------------------------
# SECTION 6 – LAST 5 SYSTEM LOG ERRORS
# Reads the Windows System event log and returns the five most
# recent entries with EntryType = Error.
# Get-EventLog is available natively in PowerShell 5.1.
# ---------------------------------------------------------------

Write-Host ""
Write-Host "===== SECTION 6: LAST 5 SYSTEM LOG ERRORS =====" -ForegroundColor Cyan

# [VERIFY] Reading the System event log may require local admin rights depending on endpoint group policy.
try {
    $events = Get-EventLog -LogName System -EntryType Error -Newest 5 -ErrorAction Stop

    foreach ($evt in $events) {
        Write-Host ("[{0}]  Source: {1}  |  EventID: {2}" -f $evt.TimeGenerated, $evt.Source, $evt.EventID)
        # Show only the first line of the message to keep output concise.
        $firstLine = ($evt.Message -split "`n")[0].Trim()
        Write-Host "  $firstLine"
        Write-Host ""
    }
} catch {
    Write-Host "ERROR: Could not read System event log - $_" -ForegroundColor Red
}

Write-Host "===== END OF REPORT =====" -ForegroundColor Cyan
Write-Host ""
