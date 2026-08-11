#Requires -Version 5.1
<#!
.SYNOPSIS
    Archives and cleans Windows event logs with safety controls.

.DESCRIPTION
    For each target log, this script can archive and clear logs only when
    the log contains records older than a configured threshold. It supports
    dry-run mode, detailed logging, summary output, and manifest-based rollback
    workflow.

.NOTES
    Intended for DWP endpoint engineering operations.
#>

[CmdletBinding(DefaultParameterSetName = 'Cleanup')]
param(
    # --- Cleanup mode parameters ---
    [Parameter(ParameterSetName = 'Cleanup')]
    [string[]]$TargetLog = @('Application', 'System', 'Security'),

    [Parameter(ParameterSetName = 'Cleanup')]
    [ValidateRange(0, 36500)]
    [int]$OlderThanDays = 3,

    [Parameter(ParameterSetName = 'Cleanup')]
    [switch]$DryRun,

    [Parameter(ParameterSetName = 'Cleanup')]
    [string]$ArchiveRoot = 'C:\ProgramData\DWP\EventLogArchive',

    # --- Rollback mode parameters ---
    [Parameter(ParameterSetName = 'Rollback', Mandatory = $true)]
    [switch]$Rollback,

    [Parameter(ParameterSetName = 'Rollback', Mandatory = $true)]
    [ValidateNotNullOrEmpty()]
    [string]$ManifestPath,

    # --- Common parameters ---
    [string]$RestoreRoot = 'C:\ProgramData\DWP\EventLogArchive\RollbackRestore',
    [string]$LogRoot = "$PSScriptRoot\logs"
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

# ---------------------------------------------------------------
# SECTION 1 - INITIALIZATION
# Builds timestamp identifiers, ensures required folders exist,
# and defines reusable helper functions and summary counters.
# ---------------------------------------------------------------
$timestamp = Get-Date -Format 'yyyyMMdd_HHmmss'
$todayTag = Get-Date -Format 'yyyyMMdd'
$sessionId = "eventlog_$timestamp"

if (-not (Test-Path -LiteralPath $LogRoot)) {
    New-Item -ItemType Directory -Path $LogRoot -Force | Out-Null
}

$logFile = Join-Path $LogRoot "event-log-cleanup_$timestamp.log"

$script:Summary = [ordered]@{
    Mode                    = $PSCmdlet.ParameterSetName
    LogsScanned             = 0
    LogsEligible            = 0
    RecordsToDelete         = 0
    ArchivesCreated         = 0
    LogsCleared             = 0
    LogsRolledBack          = 0
    AlreadyArchivedSkipped  = 0
    NotOldEnoughSkipped     = 0
    EmptyLogsSkipped        = 0
    MissingArchiveSkipped   = 0
    AlreadyRestoredSkipped  = 0
    Errors                  = 0
}

function Write-Log {
    param(
        [Parameter(Mandatory = $true)][string]$Message,
        [ValidateSet('INFO', 'WARN', 'ERROR')][string]$Level = 'INFO'
    )

    $line = "{0} [{1}] {2}" -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss.fff'), $Level, $Message
    Add-Content -Path $logFile -Value $line
    Write-Host $line
}

function Get-LogMetadata {
    param([Parameter(Mandatory = $true)][string]$LogName)

    $result = [ordered]@{
        LogName       = $LogName
        Exists        = $false
        RecordCount   = 0
        OldestTime    = $null
        IsEligible    = $false
        ErrorMessage  = $null
    }

    try {
        $logInfo = Get-WinEvent -ListLog $LogName -ErrorAction Stop
        $result.Exists = $true
        $result.RecordCount = if ($logInfo.RecordCount) { [int64]$logInfo.RecordCount } else { 0 }

        if ($result.RecordCount -gt 0) {
            try {
                $oldest = Get-WinEvent -LogName $LogName -Oldest -MaxEvents 1 -ErrorAction Stop
                $result.OldestTime = $oldest.TimeCreated
            }
            catch {
                $result.ErrorMessage = 'Could not read oldest event for ' + $LogName
            }
        }
    }
    catch {
        $result.ErrorMessage = 'Could not query log metadata for ' + $LogName
    }

    return [pscustomobject]$result
}

function Write-Summary {
    Write-Host ""
    Write-Host "===== EVENT LOG CLEANUP SUMMARY =====" -ForegroundColor Cyan
    $script:Summary.GetEnumerator() | ForEach-Object {
        Write-Host ("{0,-24}: {1}" -f $_.Key, $_.Value)
    }
    Write-Host ("LogFile                 : {0}" -f $logFile)
    Write-Host "=====================================" -ForegroundColor Cyan
}

# ---------------------------------------------------------------
# SECTION 2 - ROLLBACK MODE
# Reads the cleanup manifest and restores archived EVTX files into
# a rollback restore folder for recovery and forensic use.
# ---------------------------------------------------------------
if ($Rollback) {
    Write-Log -Message "Starting rollback mode. Manifest: $ManifestPath"

    try {
        if (-not (Test-Path -LiteralPath $ManifestPath)) {
            throw "Manifest not found: $ManifestPath"
        }
    }
    catch {
        $script:Summary.Errors++
        Write-Log -Level ERROR -Message $_.Exception.Message
        Write-Summary
        throw
    }

    try {
        $entries = Import-Csv -Path $ManifestPath -ErrorAction Stop
    }
    catch {
        $script:Summary.Errors++
        Write-Log -Level ERROR -Message "Failed to read manifest: $($_.Exception.Message)"
        Write-Summary
        throw
    }

    if (-not (Test-Path -LiteralPath $RestoreRoot)) {
        try {
            New-Item -ItemType Directory -Path $RestoreRoot -Force | Out-Null
        }
        catch {
            $script:Summary.Errors++
            Write-Log -Level ERROR -Message "Failed to create restore root '$RestoreRoot': $($_.Exception.Message)"
            Write-Summary
            throw
        }
    }

    foreach ($entry in $entries) {
        $script:Summary.LogsScanned++

        try {
            if ([string]::IsNullOrWhiteSpace($entry.LogName) -or [string]::IsNullOrWhiteSpace($entry.ArchivePath)) {
                throw "Invalid manifest row. LogName or ArchivePath is missing."
            }

            $archivePath = $entry.ArchivePath
            $logName = $entry.LogName

            if (-not (Test-Path -LiteralPath $archivePath)) {
                $script:Summary.MissingArchiveSkipped++
                Write-Log -Level WARN -Message ('Archive missing; skipped rollback for ' + $logName)
                continue
            }

            $restoreDate = Get-Date -Format 'yyyyMMdd'
            $safeLogName = ($logName -replace '[^A-Za-z0-9_.-]', '_')
            $restorePath = Join-Path $RestoreRoot ("{0}_{1}_restored.evtx" -f $safeLogName, $restoreDate)

            # Idempotency: if the same restore output already exists today, skip creating it again.
            if (Test-Path -LiteralPath $restorePath) {
                $script:Summary.AlreadyRestoredSkipped++
                Write-Log -Level WARN -Message "Restore file already exists for today; skipped: $restorePath"
                continue
            }

            Copy-Item -LiteralPath $archivePath -Destination $restorePath -Force -ErrorAction Stop
            $script:Summary.LogsRolledBack++
            Write-Log -Message ('Rollback copy created for ' + $logName)
        }
        catch {
            $script:Summary.Errors++
            Write-Log -Level ERROR -Message "Rollback failed for manifest row: $($_.Exception.Message)"
        }
    }

    Write-Log -Message "Rollback mode complete."
    Write-Summary
    return
}

# ---------------------------------------------------------------
# SECTION 3 - DISCOVERY AND ELIGIBILITY
# For each target log, collects record count and oldest timestamp,
# then decides whether the log is eligible for archive and cleanup.
# ---------------------------------------------------------------
Write-Log -Message "Starting cleanup mode. DryRun=$($DryRun.IsPresent); OlderThanDays=$OlderThanDays"
Write-Log -Message "Target logs: $($TargetLog -join ', ')"

$threshold = (Get-Date).AddDays(-1 * $OlderThanDays)
Write-Log -Message "Age threshold (older than or equal): $threshold"

$plan = New-Object System.Collections.Generic.List[object]

foreach ($logName in $TargetLog) {
    $script:Summary.LogsScanned++

    try {
        $meta = Get-LogMetadata -LogName $logName

        if ($meta.ErrorMessage) {
            $script:Summary.Errors++
            Write-Log -Level ERROR -Message $meta.ErrorMessage
            continue
        }

        if (-not $meta.Exists) {
            $script:Summary.Errors++
            Write-Log -Level ERROR -Message "Log not found: $logName"
            continue
        }

        if ($meta.RecordCount -eq 0) {
            $script:Summary.EmptyLogsSkipped++
            Write-Log -Message "Log has no records; skipped: $logName"
            continue
        }

        if ($null -eq $meta.OldestTime) {
            $script:Summary.Errors++
            Write-Log -Level ERROR -Message "Could not determine oldest event time for $logName; skipped."
            continue
        }

        if ($meta.OldestTime -gt $threshold) {
            $script:Summary.NotOldEnoughSkipped++
            Write-Log -Message "Log is newer than threshold; skipped: $logName"
            continue
        }

        $logFolder = Join-Path $ArchiveRoot ($logName -replace '[^A-Za-z0-9_.-]', '_')
        $archiveFile = Join-Path $logFolder (("{0}_{1}.evtx" -f ($logName -replace '[^A-Za-z0-9_.-]', '_'), $todayTag))

        if (Test-Path -LiteralPath $archiveFile) {
            $script:Summary.AlreadyArchivedSkipped++
            Write-Log -Message "Archive for today already exists; skipped (idempotent): $archiveFile"
            continue
        }

        $script:Summary.LogsEligible++
        $script:Summary.RecordsToDelete += [int64]$meta.RecordCount

        $plan.Add([pscustomobject]@{
            LogName      = $logName
            RecordCount  = [int64]$meta.RecordCount
            OldestTime   = $meta.OldestTime
            ArchiveDir   = $logFolder
            ArchivePath  = $archiveFile
        }) | Out-Null

        Write-Log -Message ("Eligible log: {0} | Records={1} | Oldest={2}" -f $logName, $meta.RecordCount, $meta.OldestTime)
    }
    catch {
        $script:Summary.Errors++
        Write-Log -Level ERROR -Message ('Unexpected failure while evaluating ' + $logName)
    }
}

# ---------------------------------------------------------------
# SECTION 4 - DRY RUN OUTPUT
# Prints how many records would be deleted per eligible log and
# the total count, without making any changes.
# ---------------------------------------------------------------
if ($DryRun) {
    Write-Host ""
    Write-Host "===== DRY RUN: RECORDS THAT WOULD BE DELETED =====" -ForegroundColor Yellow

    foreach ($item in $plan) {
        Write-Host ("{0,-20} : {1} records" -f $item.LogName, $item.RecordCount)
        Write-Log -Message ("DRYRUN would archive+clear {0} with {1} records" -f $item.LogName, $item.RecordCount)
    }

    Write-Host ("TOTAL RECORDS TO DELETE: {0}" -f $script:Summary.RecordsToDelete)
    Write-Log -Message "Dry run complete. No logs were archived or cleared."
    Write-Summary
    return
}

# ---------------------------------------------------------------
# SECTION 5 - EXECUTION (ARCHIVE + CLEAR)
# Archives each eligible log, then clears it using wevtutil cl /bu
# so backup and cleanup are coupled in a single operation.
# ---------------------------------------------------------------
$manifestRows = New-Object System.Collections.Generic.List[object]

foreach ($item in $plan) {
    try {
        if (-not (Test-Path -LiteralPath $item.ArchiveDir)) {
            try {
                New-Item -ItemType Directory -Path $item.ArchiveDir -Force | Out-Null
            }
            catch {
                throw "Could not create archive folder '$($item.ArchiveDir)': $($_.Exception.Message)"
            }
        }

        # Idempotency re-check before execution to avoid duplicate archive attempts.
        if (Test-Path -LiteralPath $item.ArchivePath) {
            $script:Summary.AlreadyArchivedSkipped++
            Write-Log -Level WARN -Message "Archive appeared during run; skipped: $($item.ArchivePath)"
            continue
        }

        try {
            & wevtutil.exe cl $item.LogName "/bu:$($item.ArchivePath)" 2>$null
            if ($LASTEXITCODE -ne 0) {
                throw "wevtutil exited with code $LASTEXITCODE"
            }
        }
        catch {
            throw "Failed to archive+clear log '$($item.LogName)': $($_.Exception.Message)"
        }

        if (-not (Test-Path -LiteralPath $item.ArchivePath)) {
            throw "Archive file was not created as expected: $($item.ArchivePath)"
        }

        $script:Summary.ArchivesCreated++
        $script:Summary.LogsCleared++

        $manifestRows.Add([pscustomobject]@{
            SessionId    = $sessionId
            LogName      = $item.LogName
            RecordCount  = $item.RecordCount
            ArchivePath  = $item.ArchivePath
            ArchivedAt   = (Get-Date).ToString('o')
            OlderThanDays = $OlderThanDays
        }) | Out-Null

        Write-Log -Message "Archived and cleared log: $($item.LogName) => $($item.ArchivePath)"
    }
    catch {
        $script:Summary.Errors++
        Write-Log -Level ERROR -Message "Execution failed for $($item.LogName): $($_.Exception.Message)"
    }
}

# ---------------------------------------------------------------
# SECTION 6 - MANIFEST AND FINAL REPORT
# Writes a timestamped manifest for rollback operations, then
# prints run summary and operator guidance.
# ---------------------------------------------------------------
if ($manifestRows.Count -gt 0) {
    try {
        $manifestDir = Join-Path $ArchiveRoot 'manifests'
        if (-not (Test-Path -LiteralPath $manifestDir)) {
            New-Item -ItemType Directory -Path $manifestDir -Force | Out-Null
        }

        $manifestOut = Join-Path $manifestDir ("eventlog-cleanup-manifest_{0}.csv" -f $timestamp)
        $manifestRows | Export-Csv -Path $manifestOut -NoTypeInformation -Encoding UTF8
        Write-Log -Message "Manifest written: $manifestOut"

        Write-Host ""
        Write-Host "Rollback command:" -ForegroundColor Cyan
        Write-Host (".\{0} -Rollback -ManifestPath `"{1}`"" -f (Split-Path -Path $PSCommandPath -Leaf), $manifestOut)
    }
    catch {
        $script:Summary.Errors++
        Write-Log -Level ERROR -Message "Failed to write manifest: $($_.Exception.Message)"
    }
}
else {
    Write-Log -Message "No logs were archived/cleared; manifest not created."
}

Write-Log -Message "Cleanup mode complete."
Write-Summary
