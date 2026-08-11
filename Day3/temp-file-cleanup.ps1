#Requires -Version 5.1
<#!
.SYNOPSIS
    Safe temporary-file cleanup utility for Windows endpoints.

.DESCRIPTION
    Cleans temporary files from one or more folders by moving eligible files
    into a rollback store (quarantine) instead of permanently deleting them.
    This design enables rollback and keeps execution idempotent.

.NOTES
    Intended for DWP engineering operations.
#>

[CmdletBinding(DefaultParameterSetName = 'Cleanup', SupportsShouldProcess = $true)]
param(
    # --- Cleanup mode parameters ---
    [Parameter(ParameterSetName = 'Cleanup')]
    [string[]]$TargetPath = @($env:TEMP, "$env:WINDIR\Temp"),

    [Parameter(ParameterSetName = 'Cleanup')]
    [ValidateRange(0, 36500)]
    [int]$OlderThanDays = 0,

    [Parameter(ParameterSetName = 'Cleanup')]
    [switch]$DryRun,

    [Parameter(ParameterSetName = 'Cleanup')]
    [string]$RollbackRoot = "$env:ProgramData\DWP\TempCleanup\Rollback",

    # --- Rollback mode parameters ---
    [Parameter(ParameterSetName = 'Rollback', Mandatory = $true)]
    [switch]$Rollback,

    [Parameter(ParameterSetName = 'Rollback', Mandatory = $true)]
    [ValidateNotNullOrEmpty()]
    [string]$ManifestPath,

    # --- Common parameters ---
    [string]$LogRoot = "$PSScriptRoot\logs"
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

# ---------------------------------------------------------------
# SECTION 1 - INITIALIZATION
# Creates working folders, timestamp/session identifiers, summary
# counters, and helper functions used by both cleanup and rollback.
# ---------------------------------------------------------------
$timestamp = Get-Date -Format 'yyyyMMdd_HHmmss'
$sessionId = "cleanup_$timestamp"

if (-not (Test-Path -LiteralPath $LogRoot)) {
    New-Item -ItemType Directory -Path $LogRoot -Force | Out-Null
}

$logFile = Join-Path $LogRoot "temp-cleanup_$timestamp.log"

$script:Summary = [ordered]@{
    Mode                 = $PSCmdlet.ParameterSetName
    FilesScanned         = 0
    CandidateFiles       = 0
    FilesProcessed       = 0
    FilesMovedToRollback = 0
    FilesRestored        = 0
    LockedFilesSkipped   = 0
    MissingFilesSkipped  = 0
    AlreadyHandledSkipped = 0
    Errors               = 0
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

function Test-FileLocked {
    param([Parameter(Mandatory = $true)][string]$Path)

    try {
        $stream = [System.IO.File]::Open($Path, 'Open', 'ReadWrite', 'None')
        if ($stream) {
            $stream.Close()
            $stream.Dispose()
        }
        return $false
    }
    catch {
        return $true
    }
}

function Get-SafeRelativeName {
    param([Parameter(Mandatory = $true)][string]$InputPath)

    # Replace characters that are invalid in a file name so paths can be stored safely.
    return ($InputPath -replace '[:\\/\*\?""<>\|]', '_')
}

function Write-Summary {
    Write-Host ""
    Write-Host "===== TEMP CLEANUP SUMMARY =====" -ForegroundColor Cyan
    $script:Summary.GetEnumerator() | ForEach-Object {
        Write-Host ("{0,-22}: {1}" -f $_.Key, $_.Value)
    }
    Write-Host ("LogFile               : {0}" -f $logFile)
    Write-Host "================================" -ForegroundColor Cyan
}

# ---------------------------------------------------------------
# SECTION 2 - ROLLBACK MODE
# Restores files previously moved to rollback storage by reading
# the manifest generated during cleanup operations.
# ---------------------------------------------------------------
if ($Rollback) {
    Write-Log -Message "Starting rollback mode. Manifest: $ManifestPath"

    if (-not (Test-Path -LiteralPath $ManifestPath)) {
        Write-Log -Level ERROR -Message "Manifest file not found: $ManifestPath"
        throw "Manifest file not found: $ManifestPath"
    }

    $entries = Import-Csv -Path $ManifestPath
    foreach ($entry in $entries) {
        $script:Summary.FilesScanned++

        try {
            $originalPath = $entry.OriginalPath
            $rollbackPath = $entry.RollbackPath

            if ([string]::IsNullOrWhiteSpace($originalPath) -or [string]::IsNullOrWhiteSpace($rollbackPath)) {
                $script:Summary.Errors++
                Write-Log -Level ERROR -Message "Invalid manifest row detected; missing paths."
                continue
            }

            if (-not (Test-Path -LiteralPath $rollbackPath)) {
                $script:Summary.MissingFilesSkipped++
                Write-Log -Level WARN -Message "Rollback source missing; skipped: $rollbackPath"
                continue
            }

            if (Test-Path -LiteralPath $originalPath) {
                $script:Summary.AlreadyHandledSkipped++
                Write-Log -Level WARN -Message "Original file already exists; skipped restore: $originalPath"
                continue
            }

            $parent = Split-Path -Path $originalPath -Parent
            if (-not (Test-Path -LiteralPath $parent)) {
                New-Item -ItemType Directory -Path $parent -Force | Out-Null
            }

            Move-Item -LiteralPath $rollbackPath -Destination $originalPath -Force -ErrorAction Stop
            $script:Summary.FilesProcessed++
            $script:Summary.FilesRestored++
            Write-Log -Message "Restored file: $originalPath"
        }
        catch {
            $script:Summary.Errors++
            Write-Log -Level ERROR -Message ("Restore failed for entry '{0}': {1}" -f ($entry.OriginalPath), $_.Exception.Message)
        }
    }

    Write-Log -Message "Rollback mode complete."
    Write-Summary
    return
}

# ---------------------------------------------------------------
# SECTION 3 - CLEANUP DISCOVERY
# Enumerates files from each target folder and filters candidates
# by last write time using the configurable age threshold.
# ---------------------------------------------------------------
Write-Log -Message "Starting cleanup mode. DryRun=$($DryRun.IsPresent); OlderThanDays=$OlderThanDays"
Write-Log -Message "Target paths: $($TargetPath -join '; ')"

$threshold = (Get-Date).AddDays(-1 * $OlderThanDays)
$rollbackSessionDir = Join-Path $RollbackRoot $sessionId
$manifestPath = Join-Path $rollbackSessionDir 'manifest.csv'

if (-not $DryRun) {
    New-Item -ItemType Directory -Path $rollbackSessionDir -Force | Out-Null
}

$candidates = @()
foreach ($path in $TargetPath) {
    if ([string]::IsNullOrWhiteSpace($path)) {
        continue
    }

    if (-not (Test-Path -LiteralPath $path)) {
        Write-Log -Level WARN -Message "Target path not found; skipped: $path"
        continue
    }

    Write-Log -Message "Scanning path: $path"

    Get-ChildItem -LiteralPath $path -File -Recurse -Force -ErrorAction SilentlyContinue |
        ForEach-Object {
            $script:Summary.FilesScanned++
            if ($_.LastWriteTime -le $threshold) {
                $candidates += $_
            }
        }
}

$script:Summary.CandidateFiles = $candidates.Count
Write-Log -Message "Candidate files found: $($candidates.Count)"

# ---------------------------------------------------------------
# SECTION 4 - CLEANUP EXECUTION
# In dry-run mode, prints files that would be removed.
# In normal mode, attempts per-file move to rollback storage with
# locked-file detection and try/catch error handling per file.
# ---------------------------------------------------------------
if ($DryRun) {
    Write-Host ""
    Write-Host "===== DRY RUN: FILES THAT WOULD BE CLEANED =====" -ForegroundColor Yellow
    foreach ($file in $candidates) {
        Write-Host $file.FullName
        Write-Log -Message "DRYRUN would clean: $($file.FullName)"
    }

    Write-Log -Message "Dry run complete. No files moved."
    Write-Summary
    return
}

$manifestRows = New-Object System.Collections.Generic.List[object]

foreach ($file in $candidates) {
    try {
        if (-not (Test-Path -LiteralPath $file.FullName)) {
            $script:Summary.MissingFilesSkipped++
            Write-Log -Level WARN -Message "File no longer exists; skipped: $($file.FullName)"
            continue
        }

        if (Test-FileLocked -Path $file.FullName) {
            $script:Summary.LockedFilesSkipped++
            Write-Log -Level WARN -Message "Locked file skipped: $($file.FullName)"
            continue
        }

        $safeName = Get-SafeRelativeName -InputPath $file.FullName
        $destination = Join-Path $rollbackSessionDir $safeName

        # If destination already exists, this file was already handled in this session.
        if (Test-Path -LiteralPath $destination) {
            $script:Summary.AlreadyHandledSkipped++
            Write-Log -Level WARN -Message "Already handled in this session; skipped: $($file.FullName)"
            continue
        }

        Move-Item -LiteralPath $file.FullName -Destination $destination -Force -ErrorAction Stop

        $manifestRows.Add([pscustomobject]@{
            OriginalPath = $file.FullName
            RollbackPath = $destination
            SessionId    = $sessionId
            MovedAt      = (Get-Date).ToString('o')
        }) | Out-Null

        $script:Summary.FilesProcessed++
        $script:Summary.FilesMovedToRollback++
        Write-Log -Message "Moved to rollback: $($file.FullName) => $destination"
    }
    catch {
        $script:Summary.Errors++
        Write-Log -Level ERROR -Message ("Failed to clean file '{0}': {1}" -f $file.FullName, $_.Exception.Message)
    }
}

# ---------------------------------------------------------------
# SECTION 5 - MANIFEST AND FINAL OUTPUT
# Writes the rollback manifest and prints operator guidance so the
# same run can be reverted later using -Rollback -ManifestPath.
# ---------------------------------------------------------------
if ($manifestRows.Count -gt 0) {
    $manifestRows | Export-Csv -Path $manifestPath -NoTypeInformation -Encoding UTF8
    Write-Log -Message "Rollback manifest written: $manifestPath"
}
else {
    Write-Log -Message "No files were moved; manifest not created."
}

Write-Log -Message "Cleanup mode complete."
Write-Summary

if ($manifestRows.Count -gt 0) {
    Write-Host ""
    Write-Host "Rollback command:" -ForegroundColor Cyan
    Write-Host (".\{0} -Rollback -ManifestPath `"{1}`"" -f (Split-Path -Path $PSCommandPath -Leaf), $manifestPath)
}
