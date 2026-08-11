# Event Log Archive and Cleanup Script (PowerShell 5.1)

This folder includes:
- Script: `event-log-archive-cleanup.ps1`
- Purpose: safely archive and clean Windows event logs for endpoint operations.

## What the Script Does

1. Evaluates target logs for eligibility based on event age.
2. Supports dry-run mode to show how many records would be deleted.
3. Archives eligible logs to EVTX backup files.
4. Clears eligible logs only after archive action.
5. Logs every action to a timestamped log file.
6. Prints a summary at the end.
7. Creates a manifest for rollback workflow.
8. Enforces idempotency by skipping logs already archived for today's date.

## Safety and Idempotency

- If an archive file with today's date already exists for a log, that log is skipped.
- Every major operation is wrapped in try/catch handling.
- Archive files are preserved for rollback/recovery workflow.

## Parameters

- `-TargetLog <string[]>`
  - Logs to process.
  - Default: `Application`, `System`, `Security`.

- `-OlderThanDays <int>`
  - Eligibility threshold in days.
  - Default: `3`.
  - Log is eligible when oldest event time is older than or equal to `Now - OlderThanDays`.

- `-DryRun`
  - Prints count of records that would be deleted per eligible log and total.
  - Makes no archive or clear changes.

- `-ArchiveRoot <string>`
  - Root folder where EVTX archives and manifests are stored.
  - Default: `$env:ProgramData\DWP\EventLogArchive`.

- `-Rollback`
  - Enables rollback mode.

- `-ManifestPath <string>`
  - Required in rollback mode.
  - Path to manifest CSV from a cleanup run.

- `-RestoreRoot <string>`
  - Rollback destination folder for recovered EVTX files.
  - Default: `$env:ProgramData\DWP\EventLogArchive\RollbackRestore`.

- `-LogRoot <string>`
  - Folder for timestamped execution logs.
  - Default: script-local `logs` folder.

## Usage Examples

### 1) Dry run with defaults

```powershell
.\event-log-archive-cleanup.ps1 -DryRun
```

### 2) Archive and clean logs older than 7 days

```powershell
.\event-log-archive-cleanup.ps1 -OlderThanDays 7
```

### 3) Target specific logs only

```powershell
.\event-log-archive-cleanup.ps1 -TargetLog Application, System -OlderThanDays 5
```

### 4) Rollback using a manifest

```powershell
.\event-log-archive-cleanup.ps1 -Rollback -ManifestPath "C:\ProgramData\DWP\EventLogArchive\manifests\eventlog-cleanup-manifest_20260811_090500.csv"
```

## Rollback Notes

Windows does not provide a native safe API to directly reinsert archived events back into live channels.
The rollback mode restores archived EVTX files into a controlled restore location for recovery, audit, and manual import workflows.

## Operational Notes

- Run from an elevated PowerShell session for full access to protected logs (especially Security).
- If no logs are eligible, no clear operation is performed and no manifest is created.
