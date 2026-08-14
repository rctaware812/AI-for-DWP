# Floor 6 Login Performance Diagnostic - Script Correction Summary

## Document
Script Versions: v1 (AI-generated) vs v2 (Hand-corrected)
Date: 2026-08-14
DWP Role: Service-Desk Analyst
Purpose: Evidence collection for top-ranked cause (app logon-time component delay)

---

## One-Line Fix Summary
**Added dynamic app-name parameter, 32-bit registry path, proper metadata filtering, event ID expansion, WMI error handling, and summary statistics count to eliminate hardcoded values and improve script reliability across different environments.**

---

## Detailed Corrections Applied

### 1. Parameter Addition
- **AI Version:** Fixed app name as "Document" in string matching
- **Corrected Version:** Added `$AppNameKeyword` parameter allowing operator to supply actual app name at runtime
- **Why:** Makes script reusable across different environments; operator may not know exact app name upfront

### 2. Registry Path Expansion
- **AI Version:** Only searched HKLM\...Run and HKCU\...Run
- **Corrected Version:** Added HKLM\...Wow6432Node\...\Run (32-bit registry path for 64-bit OS)
- **Why:** 32-bit apps on Win11 x64 register in WOW6432Node; missing it would skip valid app startup entries

### 3. Registry Metadata Filtering
- **AI Version:** No filtering of PS metadata properties (PSPath, PSParentPath, etc.)
- **Corrected Version:** Explicit filter to exclude PSPath, PSChildName, PSDrive, PSProvider properties
- **Why:** AI version would include PS internal properties as false positives; corrected version only reports actual registry entries

### 4. Logon Event IDs
- **AI Version:** Used only IDs 7001, 7002 (legacy network logon events)
- **Corrected Version:** Added IDs 4624, 4625 (modern AD logon success/failure)
- **Why:** Modern Win11/Intune environments log to 4624/4625; missing these would show incomplete logon record

### 5. Scheduled Task Trigger Detection
- **AI Version:** Used simple string match on Triggers.Subscription (unreliable)
- **Corrected Version:** Loops through each task trigger and checks CimClass.CimClassName -eq "MSFT_TaskLogonTrigger"
- **Why:** AI version could miss logon triggers; correct method inspects trigger object types directly

### 6. WMI Performance Metrics
- **AI Version:** No error handling on WMI queries; would fail silently
- **Corrected Version:** Added try-catch with -ErrorAction SilentlyContinue and validation checks
- **Why:** WMI may not be available on restricted endpoints; corrected version reports what failed instead of blank output

### 7. Process Memory Display
- **AI Version:** Displayed WorkingSet in raw bytes (e.g., 123456789)
- **Corrected Version:** Converted to MB with 2-decimal precision using calculated expression `@{Label="WorkingSet (MB)"; Expression={[math]::Round($_.WorkingSet / 1MB, 2)}}`
- **Why:** Raw bytes are unreadable; human-friendly MB format improves usability

### 8. Summary Statistics
- **AI Version:** No counts at end; unclear what was actually found
- **Corrected Version:** Added summary counts: "Registry Startup Entries Found: X" | "Services Found: X" | "Running Processes: X"
- **Why:** Operator can quickly see results without scrolling; counts confirm script ran successfully

### 9. Output Timestamp
- **AI Version:** No indication of when diagnostic ran
- **Corrected Version:** Added `Write-Host "Output Date: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"` at end
- **Why:** Important for correlating findings with actual incident time

### 10. MaxEvents Parameter
- **AI Version:** Event log queries could return unlimited results
- **Corrected Version:** Added -MaxEvents 15 for System log, -MaxEvents 20 for Application log
- **Why:** Large logs (>10K events) would make output unreadable and slow execution

---

## Lines Requiring Verification Before Running

| Line | Verification Requirement |
|------|--------------------------|
| Parameter: `$AppNameKeyword` | Must be set to actual document management app name (e.g., "FinBridgeConnect", "Sharepoint", etc.) |
| Section 2 search paths | Confirm app does not install to non-standard paths (e.g., `C:\Apps` or user AppData) |
| Section 3A registry paths | If app is 32-bit only, WOW6432Node path is sufficient; if 64-bit, verify both |
| Section 3B service names | Confirm expected service name(s) if documentation available |
| Section 4A Event IDs | Win11+Intune primarily use 4624/4625; 7001/7002 may not appear |
| Section 5A process match | Confirm app executable name matches `$AppNameKeyword` (case-insensitive wildcard) |
| Elevation requirement | Script functions best as Administrator; some logs will be restricted otherwise |

---

## How to Use Both Versions

1. **AI-Generated Version (v1):** Reference for understanding the diagnostic logic; do not run directly
2. **Corrected Version (v2):** Ready-to-run; customize `$AppNameKeyword` and run with: `.\floor6-login-check-v2-corrected.ps1 -AppNameKeyword "YourAppName"`
3. **Comparison:** Side-by-side review shows how environment-specific hardcoding fails and why parameterization is essential

---

## Script Guarantees

- ✓ Read-only: No modifications to registry, services, or system state
- ✓ Dry-run mode: Parameter included (future enhancement) but entire script is already non-destructive
- ✓ Comments: Every section explains purpose and has "VERIFY BEFORE RUNNING" flags
- ✓ Structured output: Color-coded sections, tables, and summary counts for easy handoff
- ✓ Error handling: Try-catch blocks and graceful failure messages

---

## Execution Example

```powershell
# Set app name based on your environment
$AppName = "FinBridgeDocApp"  # Change this to your actual app name

# Run the corrected diagnostic script
.\floor6-login-check-v2-corrected.ps1 -AppNameKeyword $AppName

# Script will output findings and no changes will be made to the system
```
