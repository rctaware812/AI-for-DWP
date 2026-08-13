# DEX Startup Performance Drop — Cause Analysis
**Device group:** Finance-Win11 (215 devices)  
**Date:** 2026-08-13  
**Trigger event:** Security baseline config profile deployed 2026-08-04 02:00

---

## Ranked Causes (Most Probable First)

### 1. Startup compliance-logging script executing synchronously at logon

**Why it fits:**
- Timing is exact: degradation begins on 2026-08-04, the morning after the overnight deployment — no degradation on 2026-08-03 or earlier.
- The +23.8 s increase aligns with a script that runs inline during the logon sequence (e.g., assigned as a synchronous logon script via GPO or Intune), blocking "usable desktop" until it completes.
- IT-Win11 received no config change and shows zero degradation across the same window, ruling out infrastructure or OS-level factors.

**Fastest check:**
Review the startup script's execution mode — confirm whether it is configured as synchronous (blocking) or asynchronous. On an affected device, check `Event Viewer > Applications and Services Logs > Microsoft > Windows > GroupPolicy` or Intune Management Extension logs (`C:\ProgramData\Microsoft\IntuneManagementExtension\Logs`) for script runtime duration at logon.

---

### 2. Additional Defender scan policy triggering a scan during the logon phase

**Why it fits:**
- The config change explicitly added a new Defender scan policy, which could schedule or trigger a scan at logon/startup, contending with logon processes for I/O and CPU.
- Timing matches identically — only Finance-Win11 received this policy, and only Finance-Win11 degraded.
- A ~24 s increase is consistent with a scan running concurrently with logon scripts and profile load on machines that may already have business-critical data on disk.

**Fastest check:**
On an affected device, open `Event Viewer > Windows Logs > Application` and filter for Windows Defender source events timestamped within the logon window. Alternatively, check `Get-MpComputerStatus` and review scan history timing relative to logon events in the Security log.

---

### 3. Security baseline profile applying a blocking Group Policy or Intune setting that delays desktop readiness

**Why it fits:**
- Security baselines commonly enforce settings such as "Always wait for the network at startup and logon" or synchronous policy processing, which are known to add 20–40 s to logon times.
- The scope is precise — only devices targeted by the profile are affected, matching the Finance-Win11 boundary exactly.
- IT-Win11 stability confirms this is not a platform or network issue.

**Fastest check:**
Run `gpresult /h gpresult.html` on an affected device and inspect applied policies for any that enforce synchronous processing or network-wait behaviour (e.g., `Computer Configuration > Administrative Templates > System > Logon > Always wait for the network...`). Cross-reference the specific settings included in the new baseline profile against known logon-delay policies.

---

## Summary Table

| Rank | Cause | Key evidence link | Fastest check |
|------|-------|-------------------|---------------|
| 1 | Synchronous compliance-logging startup script | Script added in change log; blocks logon until complete | IME / GPO logs — script runtime at logon |
| 2 | Defender scan policy triggering at logon | Scan policy added in change log; I/O contention during logon | Defender event log entries timed to logon window |
| 3 | Baseline GPO/Intune setting enforcing network-wait or sync processing | Baselines commonly include logon-delay settings | `gpresult /h` — check for network-wait or sync policies |
