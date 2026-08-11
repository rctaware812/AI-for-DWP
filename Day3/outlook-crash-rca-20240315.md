# RCA: Outlook Application Crash Incident

## 1. Incident Overview
- Incident type: Repeated Outlook application crash
- Affected app: OUTLOOK.EXE (Microsoft Office 16)
- Review window: 2024-03-15 09:14 to 09:18
- Endpoint context: Windows 11 (based on `KERNELBASE.dll` build family)

## 2. Event ID Meaning

### Event ID 1000 (Source: Application Error)
Records an application crash/fault with key crash metadata.
- What it captures in this case:
  - Faulting process: `OUTLOOK.EXE`
  - Faulting module: `KERNELBASE.dll`
  - Exception code: `0xc0000005` (access violation)
  - Fault offset: `0x000000000003a4b2`
  - Version and path details for executable and module.

### Event ID 1001 (Source: Windows Error Reporting)
Records that Windows Error Reporting (WER) packaged and classified the crash.
- What it captures in this case:
  - Bucket ID (`1847362910`) for crash signature grouping.
  - Event type `APPCRASH`.
  - WER response/cab metadata.

### Event ID 1026 (Source: .NET Runtime)
Records an unhandled .NET exception terminating a process.
- What it captures in this case:
  - Process termination reason: unhandled exception.
  - Exception type: `System.AccessViolationException`.

## 3. Reconstructed Sequence (Plain English)
1. At 09:13:44, Outlook starts (from the Event 1000 start-time field).
2. At 09:14:22, Outlook crashes with Event 1000.
3. At 09:17:45, Outlook crashes again with the same signature (`OUTLOOK.EXE`, `KERNELBASE.dll`, `0xc0000005`, same offset), indicating repeatability.
4. At 09:18:01, Windows Error Reporting logs Event 1001 (`APPCRASH`) and assigns a fault bucket for this crash family.
5. At 09:18:05, .NET Runtime logs Event 1026 showing the process ended due to unhandled `System.AccessViolationException`.

## 4. Most Likely Cause (with Evidence)

Important scope note:
- These logs do not show account lockout activity. They show an application stability issue. There is no security lockout evidence in the provided dataset.

Most likely technical cause:
- Outlook is repeatedly hitting a memory access violation path (`0xc0000005`) in/through `KERNELBASE.dll`, likely triggered by Outlook code path or a loaded add-in/.NET interaction during startup or early session activity.

Evidence:
- Repeated Event 1000 entries with identical exception code and fault offset strongly indicate deterministic crash path.
- Event 1026 confirms unhandled .NET `System.AccessViolationException` leading to termination.
- Event 1001 `APPCRASH` confirms OS-level crash classification rather than user/authentication failure.

What this does NOT prove from current logs alone:
- Whether root trigger is Office binaries, add-in, profile corruption, or external hook/injection.
- Additional corroboration needed from Outlook add-in inventory, Office repair logs, and dump analysis.

## 5. 5-Why Analysis

### Problem Statement
Outlook repeatedly crashes shortly after launch, disrupting user productivity.

### Why 1
Why did Outlook close unexpectedly?
- Because the process terminated after an unhandled exception (Event 1026).

### Why 2
Why was there an unhandled exception?
- Because an access violation (`0xc0000005`) occurred, recorded in Application Error Event 1000.

### Why 3
Why did the access violation occur repeatedly?
- Because two crashes show the same module (`KERNELBASE.dll`) and same fault offset, indicating the same crash path is being hit.

### Why 4
Why is the same crash path being triggered in this environment?
- Most likely due to a consistent startup/runtime condition in Outlook context (for example problematic add-in, profile/state corruption, or binary/runtime mismatch).

### Why 5
Why was the condition not avoided before impact?
- There was no preemptive detection/mitigation on this endpoint before user launch attempts, and crash triage (safe mode/add-in isolation/repair) had not yet been applied.

## 6. Root Cause and Contributing Factors

### Root Cause (most likely)
A repeatable Outlook crash path causing memory access violation at runtime, surfaced through `KERNELBASE.dll` and `.NET` unhandled access violation.

### Contributing Factors
- Potential unstable Outlook add-in interaction.
- Potential Outlook profile/state corruption.
- Potential Office build/runtime integrity issue.

## 7. Recommended Technical Validation Steps

1. Reproduce in Outlook safe mode (`outlook.exe /safe`).
- If stable in safe mode, add-in involvement is likely.

2. Disable all COM add-ins, then re-enable one-by-one.
- Identify offending add-in if crash returns.

3. Create a fresh Outlook profile and test.
- If stable on new profile, profile corruption is likely.

4. Run Office Quick Repair, then Online Repair if needed.
- Validate whether binary/runtime integrity issue is corrected.

5. Capture and analyze crash dump (WER/local dump) for faulting call stack.
- Confirm precise component causing access violation.

## 8. Impact
- User unable to reliably use Outlook during incident window.
- Repeated crash pattern implies high likelihood of recurrence until remediation.

## 9. Evidence Table
| Time | Event ID | Source | Meaning | Key Evidence |
|---|---|---|---|---|
| 09:14:22 | 1000 | Application Error | Application crash | `OUTLOOK.EXE`, `KERNELBASE.dll`, `0xc0000005`, offset `0x3a4b2` |
| 09:17:45 | 1000 | Application Error | Repeat crash | Same signature repeated |
| 09:18:01 | 1001 | Windows Error Reporting | Crash classification | `APPCRASH`, fault bucket `1847362910` |
| 09:18:05 | 1026 | .NET Runtime | Unhandled exception termination | `System.AccessViolationException` |

## 10. Analyst Conclusion
This incident is an Outlook crash loop, not an account lockout. The repeated `0xc0000005` access violation signature and matching offset across Event 1000, combined with Event 1026 unhandled .NET access violation, indicate a deterministic application/runtime fault path that requires add-in/profile/binary validation to isolate and resolve.
