# Triage Summary 03

Rank: 3 of 3
Urgency: Medium
Impact: Medium

Summary: At least one report of missing desktop shortcuts on Floor 6 following recent migration and app rollout; likely endpoint configuration/profile symptom, to confirm.

Impact detail: User productivity friction and possible launch/access delays; current scope appears limited, broader spread to confirm.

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
