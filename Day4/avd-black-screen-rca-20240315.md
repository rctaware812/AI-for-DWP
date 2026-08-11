# RCA: AVD Black Screen Incident (POOL-FIN-01)

## 1. Incident Overview
- Incident type: AVD post-login black screen with intermittent session disconnects
- Affected user group: Finance users on POOL-FIN-01
- Unaffected control group: IT users on POOL-FIN-02
- Initial report logged: 2024-03-15 07:18
- First observed by users: about 07:00
- Service restored: 2024-03-15 10:00
- Final status: Resolved, verified with user login confirmation and no further incident reports

## 2. Executive Summary
On the morning of 2024-03-15, users in POOL-FIN-01 experienced a black screen immediately after AVD logon. Some sessions recovered after about 30 seconds, while others disconnected and required helpdesk intervention. The issue began after an overnight image update that was applied only to POOL-FIN-01 at 02:00. POOL-FIN-02, which was not updated, remained fully healthy.

Event evidence from affected host SHFIN-01-A showed repeated Desktop Window Manager process crashes (dwm.exe) faulting in igdumd64.dll, followed by user session disconnect/reconnect loops. Comparison host SHFIN-02-A in the unaffected pool showed normal DWM startup and no matching application errors.

Resolution actions were applied to remove user exposure to affected hosts and restore service using known-good host state. By 10:00, users were logging in successfully on POOL-FIN-01 with no ongoing black-screen reports.

## 3. Scope and Impact
- Symptom: Black screen after successful AVD login
- Behavior variance:
  - Some users recovered after about 30 seconds
  - Some users experienced persistent black screen and disconnect/reconnect behavior
- Scope: About 40% of users in POOL-FIN-01
- Pool isolation: POOL-FIN-02 unaffected
- Business impact:
  - Interrupted start-of-day access for Finance
  - Increased helpdesk ticket volume and user downtime

## 4. Change and Timing Correlation
- 02:00: Overnight image update deployed to POOL-FIN-01
- POOL-FIN-02 excluded from update wave
- About 07:00 onward: Black-screen issues began in POOL-FIN-01
- Strong timing and control-group signal:
  - Updated pool had failures
  - Non-updated pool remained healthy

## 5. Supporting Technical Evidence

### 5.1 Affected Host: SHFIN-01-A (POOL-FIN-01)
Event window: 07:00 to 07:30

- 07:02:10  Event 21  TerminalServices-LocalSessionManager
  - Session logon succeeded (FINBRIDGE\\mlopez)

- 07:02:14  Event 1  Kernel-General
  - Host boot time recorded as 02:03:11
  - Confirms host restart after overnight image update

- 07:02:16  Event 1000  Application Error
  - Faulting app: dwm.exe
  - Faulting module: igdumd64.dll
  - Exception: 0xc0000005

- 07:02:17  Event 40  TerminalServices-LocalSessionManager
  - Session disconnected (reason code 0)

- 07:02:18  Event 9009  Desktop Window Manager
  - DWM exited with code 0x40010004

- 07:02:44  Event 21  TerminalServices-LocalSessionManager
  - Session logon succeeded (reconnect)

- 07:02:46  Event 1000  Application Error
  - Repeat dwm.exe crash in igdumd64.dll

- 07:02:47  Event 40  TerminalServices-LocalSessionManager
  - Session disconnected again

- 07:03:01  Event 9009  Desktop Window Manager
  - DWM exited again

- 07:03:10  Event 21  TerminalServices-LocalSessionManager
  - Second reconnect succeeded

- 07:08:22  Event 21  TerminalServices-LocalSessionManager
  - Session logon succeeded (FINBRIDGE\\akapoor)

- 07:08:24  Event 1000  Application Error
  - Repeat dwm.exe crash in igdumd64.dll

### 5.2 Comparison Host: SHFIN-02-A (POOL-FIN-02, Unaffected)
Event window: 07:00 to 07:30

- 07:01:44  Event 21  TerminalServices-LocalSessionManager
  - Session logon succeeded

- 07:01:46  Event 9011  Desktop Window Manager
  - DWM started successfully

- No Application Error Event 1000 entries in window

### 5.3 Evidence Interpretation
- Users are authenticating successfully (Event 21), so this is not primarily an identity login failure.
- The immediate failure after logon is desktop composition/runtime (DWM), not pre-logon authentication.
- Repeated identical crash signature (dwm.exe + igdumd64.dll + 0xc0000005) indicates deterministic failure path.
- Control-group host in non-updated pool shows clean DWM startup and no matching crash evidence.

## 6. Timeline (All Times Local)
- 02:00: Image update wave starts for POOL-FIN-01
- 02:03:11: SHFIN-01-A boot time recorded post-update (observed later in Event 1 at 07:02:14)
- About 07:00: First user symptoms begin (black screen post-login)
- 07:18: Incident formally logged by service desk report
- 07:02 to 07:08 evidence window on affected host: repeated logon success, DWM crash, disconnect, reconnect pattern
- 07:00 to 07:30 comparison window on POOL-FIN-02: healthy logon and DWM start
- 10:00: Resolution confirmed; users logging in to POOL-FIN-01 without issues

## 7. Hypothesis Elimination Summary
Initial hypotheses were ranked from scope facts, then tested against event evidence.

1. Updated image regression in POOL-FIN-01
- Result: Supported
- Basis: Update timing boundary + affected-only pool + repeated post-logon DWM crashes

2. Post-update host subset inconsistency
- Result: Plausible but not primary in evidence slice
- Basis: Could explain about 40% impact; requires host-distribution dataset across full pool

3. Shell/startup regression introduced by image
- Result: Supported
- Basis: Event sequence shows successful logon then immediate DWM failure and disconnect

4. FSLogix/profile attach issue
- Result: Not supported by provided window
- Basis: No profile attach error signatures in provided evidence; direct crash signature points elsewhere

5. Resource storm on sign-in
- Result: Not evidenced as primary
- Basis: No resource saturation telemetry in provided logs; deterministic crash signature is stronger

## 8. Root Cause Statement
Root cause was a regression introduced by the overnight POOL-FIN-01 image update, resulting in repeated DWM process failures (dwm.exe) faulting in igdumd64.dll during post-logon desktop initialization. This caused black-screen behavior and session disconnect/reconnect loops for a significant subset of POOL-FIN-01 users.

## 9. 5-Why Analysis

Problem statement:
Finance users on POOL-FIN-01 saw black screens after AVD login, with some sessions disconnecting repeatedly.

Why 1: Why did users see black screens post-login?
- Because the desktop composition process failed after session logon.

Why 2: Why did desktop composition fail?
- Because dwm.exe crashed during session initialization.

Why 3: Why did dwm.exe crash?
- Because dwm.exe repeatedly faulted in igdumd64.dll with exception 0xc0000005.

Why 4: Why was this crash path present in production hosts?
- Because the overnight image update introduced a graphics stack/runtime state that triggered this deterministic failure path on updated POOL-FIN-01 hosts.

Why 5: Why was this not prevented before broad user impact?
- Because pre-production validation and release gating did not sufficiently detect or block this post-logon DWM crash signature before the pool update wave.

## 10. Resolution Actions Performed
- Contained impact by removing or draining affected exposure paths in POOL-FIN-01.
- Restored service using known-good host state/path for impacted sessions.
- Executed controlled validation to confirm clean logon behavior.
- Confirmed no continuing black-screen complaints after corrective action.

## 11. Service Restoration Verification
- Restoration time: 10:00
- Verification outcome:
  - Users were able to log in to hosts in POOL-FIN-01
  - No active black-screen reports after remediation
  - Service desk confirmed incident stabilization

## 12. Preventive and Corrective Actions (CAPA)

### 12.1 Image and Driver Governance
- Pin validated graphics driver versions for AVD image pipelines.
- Prevent unapproved driver drift during image build and host provisioning.
- Maintain explicit compatibility matrix for image build and graphics/runtime components.

### 12.2 Release and Change Controls
- Enforce canary rollout with mandatory soak window before broad deployment.
- Keep at least one control pool unchanged during each update wave for immediate comparison.
- Require rollback readiness (previous image immediately available) as change gate.

### 12.3 Detection and Monitoring
- Add alerts for sequence pattern:
  - Event 21 (logon success)
  - followed by Event 1000 (dwm.exe fault in igdumd64.dll)
  - followed by Event 40 (session disconnect)
- Track per-pool post-login stability KPIs during first business hour after updates.

### 12.4 Operational Runbooks
- Add a black-screen triage branch specific to DWM crash signatures.
- Include host-drain and user-redirect playbook for fast containment.
- Standardize evidence capture checklist (Application + System logs, affected and control host pairs).

### 12.5 Testing Improvements
- Add automated post-logon desktop rendering tests to image certification.
- Test reconnect loops and multi-user sign-ins in pre-prod using production-like host profiles.

## 13. Residual Risk and Follow-up
- Residual risk: Medium until all pool hosts are verified on remediated image baseline.
- Follow-up tasks:
  - Complete post-incident host audit for image/driver consistency across POOL-FIN-01
  - Publish final change record with validation evidence
  - Review update-wave policy with CAB and DWP engineering

## 14. Analyst Conclusion
Evidence supports an update-induced post-logon desktop runtime failure isolated to the updated finance pool. Corrective action restored service by 10:00, and user verification confirms the incident is resolved. Preventive controls should focus on stronger image gating, staged rollout quality checks, and event-sequence alerting for rapid detection in future waves.