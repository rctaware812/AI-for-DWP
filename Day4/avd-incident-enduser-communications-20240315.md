# AVD Incident Communications Pack (Same Facts, Different Audiences)

## Audience 1 - Non-Technical Executive
Your access is restored and your data is safe. This morning, about 40% of Finance users in the Finance desktop group saw a black screen after sign-in; for some it cleared in about 30 seconds, for others it did not. The issue began after a 2:00 AM overnight update applied only to the Finance group, while the IT desktop group was unaffected. We removed the bad host state, restored known-good service, and confirmed full recovery at 10:00 AM. No action needed unless the issue returns.

## Audience 2 - Affected End-User Team (Non-Technical)
Hi team - your access is back and your data is safe. This morning, about 40% of users in the Finance desktop group saw a black screen after sign-in because an overnight 2:00 AM update affected only that group; some sessions recovered in about 30 seconds and others did not, while the IT desktop group stayed fine. We removed the affected host state, restored known-good service, and verified at 10:00 AM that logins were working with no further issues. If you see it again, sign out, wait one minute, sign in again, then contact FinBridge Service Desk.

## Audience 3 - Engineer-to-Engineer Internal Note
Incident facts (must remain aligned across audiences):
- Date: 2024-03-15
- Symptom: black screen post-logon in AVD; some sessions recover in about 30s, others persist/disconnect.
- Scope: about 40% of Finance users on POOL-FIN-01.
- Control: POOL-FIN-02 (IT) unaffected.
- Timing clue: issue started around 07:00 after 02:00 overnight image update to POOL-FIN-01 only.
- Restoration: resolved at 10:00 with successful POOL-FIN-01 user logons and no further reports.

Root cause:
- Update-induced image regression on POOL-FIN-01 causing post-logon desktop composition failure.
- Evidence signature on affected host SHFIN-01-A: repeated Event 1000 (Application Error) for dwm.exe faulting in igdumd64.dll, exception 0xc0000005, followed by Event 40 disconnect and Event 9009 DWM exit.
- Comparison host SHFIN-02-A (POOL-FIN-02, pre-update image 10.0.22621.2861-build-20240313): Event 9011 DWM started successfully; no matching Event 1000 in incident window.

Exact action taken:
- Contained impact by removing/draining affected POOL-FIN-01 exposure paths.
- Restored service via known-good host state/path for impacted sessions.
- Performed controlled validation and returned stable capacity.

Config detail:
- Updated pool: POOL-FIN-01 received 02:00 wave.
- Unchanged pool: POOL-FIN-02 excluded from wave and remained healthy.
- Affected crash path: dwm.exe -> igdumd64.dll (0xc0000005) during post-logon desktop initialization.

Verification step:
- Verified at 10:00 that users could log in to POOL-FIN-01 hosts without black-screen recurrence.
- Service desk confirmed no ongoing issue reports after remediation.

Preventive action needed:
- Enforce image promotion gate for post-logon stability (block release on DWM crash signature).
- Pin validated graphics driver versions in image pipeline; prevent drift/reinjection.
- Keep canary rollout + unaffected control pool each wave.
- Alert on sequence: Event 21 logon success -> Event 1000 dwm.exe/igdumd64.dll -> Event 40 disconnect.