# Floor 6 Ranked Triage Summary

## Rank 1 of 3
Title: Potential Unauthorized Matter Exposure via Copilot
Urgency: Critical
Impact: Critical

Summary: Reported possible exposure of a client matter to a paralegal who states she never had access; treat as a potential security incident, to confirm.

Known facts:
- At 09:14, IT Ops reported one paralegal said Copilot surfaced a client matter she believes she never had access to.
- Floor 6 (Legal) had a new document management app rollout on Friday afternoon.
- No logs or pre-built exports are currently provided.

Missing info to gather:
- User identity, device name, exact timestamp, and prompt used, to confirm.
- Exact content shown (title/snippet/metadata/full text) and where it appeared, to confirm.
- Current and historical permissions for that matter in source systems (DMS/M365/SharePoint), to confirm.
- Whether similar reports exist from other Floor 6 users, to confirm.
- Relevant audit logs (Copilot interaction logs, M365 audit, DMS access logs), to confirm.

Likely category: Security incident - suspected unauthorized information disclosure (to confirm after evidence review).

First diagnostic step: Preserve evidence and initiate security triage immediately by recording user/device/time/prompt and requesting audit-log retention hold; why: volatile evidence may be lost and this stream has highest business risk.

## Rank 2 of 3
Title: Floor 6 Login Failures and Slow Sign-In
Urgency: High
Impact: High

Summary: Multiple Floor 6 users report inability to log in or very slow sign-in on Monday morning after Friday app deployment; likely change-correlated issue, to confirm.

Known facts:
- IT Ops reported at least a dozen Floor 6 users cannot log in or experience very slow login.
- Floor 6 recently migrated to Windows 11 and enrolled in Intune.
- A new document management app was rolled out to Floor 6 on Friday afternoon.
- No logs or pre-built exports are currently provided.

Missing info to gather:
- Exact affected-user list, device hostnames, and whether issue is universal or subset, to confirm.
- Symptom timing details (first failure time, login stage where delay occurs), to confirm.
- Intune deployment status per device (install success/fail/pending/retry), to confirm.
- Endpoint performance and event evidence during logon (CPU, disk, profile, AppX/MSI, network/auth events), to confirm.
- Whether unaffected control users exist on other floors with same app version, to confirm.

Likely category: Major incident - endpoint/login performance degradation potentially linked to recent change (to confirm).

First diagnostic step: Correlate affected devices against Friday deployment assignment and install outcome, then compare with a small unaffected control set; why: fastest way to validate or weaken deployment causality.

## Rank 3 of 3
Title: Missing Desktop Shortcuts
Urgency: Medium
Impact: Medium

Summary: At least one report of missing desktop shortcuts on Floor 6 following recent migration and app rollout; likely endpoint configuration/profile symptom, to confirm.

Known facts:
- IT Ops reported at least one user said desktop shortcuts vanished.
- Floor 6 is recently on Windows 11 and Intune.
- New document management app deployment occurred Friday afternoon.
- No logs or pre-built exports are currently provided.

Missing info to gather:
- Number of affected users and whether issue persists after sign-out/restart, to confirm.
- Which shortcuts are missing (local app links, mapped resources, policy-pinned items), to confirm.
- Whether Desktop path redirection/OneDrive KFM is enabled and healthy, to confirm.
- Recent policy/script/package actions modifying user or public Desktop paths, to confirm.
- Presence/absence of shortcut files in user and public desktop locations, to confirm.

Likely category: Endpoint configuration/profile issue potentially change-related (to confirm).

First diagnostic step: Check user and public Desktop paths plus recent policy/script execution on an affected endpoint; why: quickly separates visibility/path issues from actual shortcut removal.
