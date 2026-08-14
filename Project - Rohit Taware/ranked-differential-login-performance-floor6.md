# Ranked Differential: Floor 6 Login and Performance Incident

1. New document management app logon-time component (service/agent/shell extension) may be hanging at sign-in because it starts in user context on every login, to confirm.
Likely reason: Friday deployment may have introduced a startup dependency that blocks or delays shell readiness on affected endpoints, to confirm.
Single fastest check: On one affected device, temporarily disable only that app startup/service component and perform one controlled sign-in test.
Deployment evidence:
- Confirm deployment cause if sign-in time drops immediately and logs show delay around that component, to confirm.
- Rule out deployment cause if there is no measurable sign-in improvement, to confirm.

2. Friday deployment may have created repeated install or repair retries (Intune detection-rule mismatch or failed dependency), consuming CPU and disk during logon, to confirm.
Likely reason: The app may not be reaching compliant install state and may be repeatedly retrying at user sign-in, to confirm.
Single fastest check: In Intune, compare install state and error codes for affected Floor 6 devices versus unaffected controls.
Deployment evidence:
- Confirm deployment cause if affected devices cluster on the same app retry/failure code and timeline, to confirm.
- Rule out deployment cause if install states are healthy and equally distributed, to confirm.

3. App package may conflict with existing Office/AVD/profile components after Win11 migration, causing profile-load slowdown, to confirm.
Likely reason: New binaries, add-ins, or hooks may collide with existing components during user profile initialization, to confirm.
Single fastest check: Review Application/System logs for MSI/AppX/app-specific errors in the first 10 minutes after sign-in on two affected devices.
Deployment evidence:
- Confirm deployment cause if recurring conflict signatures align to the post-deployment window, to confirm.
- Rule out deployment cause if no consistent conflict signatures exist, to confirm.

4. Deployment may have triggered heavy first-run indexing/cache build on Monday, saturating disk/CPU during first interactive sessions, to confirm.
Likely reason: Deferred post-install tasks may execute at first business-day usage and degrade sign-in performance, to confirm.
Single fastest check: During slow sign-in, capture top CPU/disk processes and correlate to the new app executables.
Deployment evidence:
- Confirm deployment cause if the app processes dominate sustained resource usage during delay, to confirm.
- Rule out deployment cause if bottleneck processes are unrelated, to confirm.

5. Network dependency introduced by the app (license check/content mount) may be timing out for Floor 6 routing, to confirm.
Likely reason: New app may require external/internal endpoint reachability that is unstable on affected path, to confirm.
Single fastest check: From an affected endpoint during incident window, test DNS and TCP reachability to required app endpoints.
Deployment evidence:
- Confirm deployment cause if repeated timeout/latency occurs only for affected segment/users, to confirm.
- Rule out deployment cause if connectivity is normal and comparable to controls, to confirm.

6. Rollout scope may have targeted the wrong user/device group attributes, concentrating impact in vulnerable endpoints, to confirm.
Likely reason: Assignment logic may have included a cohort with known profile instability or weaker hardware, to confirm.
Single fastest check: Diff deployment assignment membership against affected user/device list.
Deployment evidence:
- Confirm deployment cause if affected population strongly overlaps rollout target and controls do not, to confirm.
- Rule out deployment cause if many affected users are outside assignment, to confirm.

7. Monday policy refresh plus app rollout may have caused synchronous policy/script execution at logon, to confirm.
Likely reason: Policy and app install actions may contend at sign-in and extend logon duration, to confirm.
Single fastest check: Check DeviceManagement-Enterprise-Diagnostics and GroupPolicy operational logs for long-running events at login.
Deployment evidence:
- Confirm deployment cause if delay maps directly to rollout-linked scripts/policies, to confirm.
- Rule out deployment cause if policy processing durations are normal, to confirm.

8. Desktop shortcut loss and slow sign-in may share a profile redirection/KFM disruption triggered around deployment, to confirm.
Likely reason: User profile path/redirection issue may have been introduced or exposed during rollout period, to confirm.
Single fastest check: Validate Desktop/KFM status and profile-load events on one affected user against incident timing.
Deployment evidence:
- Confirm deployment cause if profile path errors begin immediately after rollout and co-occur with app install, to confirm.
- Rule out deployment cause if profile/KFM health is normal across affected users, to confirm.
