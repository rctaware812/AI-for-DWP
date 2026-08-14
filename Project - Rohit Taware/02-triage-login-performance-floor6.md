# Triage Summary 02

Rank: 2 of 3
Urgency: High
Impact: High

Summary: Multiple Floor 6 users report inability to log in or very slow sign-in on Monday morning after Friday app deployment; likely change-correlated issue, to confirm.

Impact detail: At least a dozen reported users with reduced or blocked productivity in Legal; floor-level service degradation, exact count and duration to confirm.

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
