# Floor 6 Login Performance Issue — L2 Technical Handbook

**Version:** 1.0  
**Audience:** L2 Support Engineers, Help Desk Tier 2  
**Date:** 2026-08-14  
**Related Document:** runbook-floor6-login-performance.md

---

## Overview

A new document management application deployed to Floor 6 on Friday afternoon contains a logon-time component that executes synchronously during user profile initialization. The component does not complete within acceptable timeout, blocking profile load and causing login delays of 3–10+ minutes. The remediation is to remove Floor 6 from the app deployment assignment in Intune, which prevents new install attempts and allows devices to complete logon without interference.

**Root Cause:** Synchronous app logon component (shell extension or startup service) not designed for Intune environment with large user population

**Impact:** 45 Floor 6 devices, 12+ users reporting login failure or severe delays

**Remediation Status:** Assignment removal completed; device sync in progress

---

## Scope of Problem

### Affected Cohort
- **Devices:** All 45 Windows 11 + Intune-enrolled Floor 6 devices
- **Users:** Floor 6 Legal department (all job titles)
- **Deployment Window:** App deployed Friday afternoon; issues manifested Monday 09:14 (first business-day logon)
- **Symptom Variation:**
  - 12–15 users: Complete login failure (unable to reach desktop, logon stuck indefinitely)
  - 20–25 users: Slow login (30 seconds → 3–10 minutes)
  - 5–10 users: Potential issue (reported in conversation; not independently verified)

### Why It Affects Floor 6 Specifically
1. **Deployment scope:** Only Floor 6 was targeted by this app; other floors unaffected
2. **Friday afternoon + Monday morning:** App installed Friday but not tested by users until Monday
3. **Large cohort, synchronized load:** All 45 users hitting logon pipeline simultaneously at 09:00 AM Monday
4. **No phased rollout:** Deployment was 100% at scale, not 10-user pilot first

---

## Technical Root Cause

### App Component Behavior
The document management app includes a logon-time component (likely a shell extension registered in Windows logon sequence) that:
- Executes in **user context** (not system context)
- Runs **synchronously** during profile load (blocking further profile initialization)
- Makes external calls (license validation, content index sync, or file-server mount)
- Does not timeout or fail gracefully
- On Monday, faced 45 simultaneous requests from Floor 6 users

### Why Logon Hangs
1. **Contention:** All 45 devices attempting to contact app service simultaneously at 09:00 AM
2. **Service overload:** App service backend not provisioned for 45-user spike
3. **Network dependency:** If app requires file-server or cloud-service access, latency compounds logon duration
4. **No fallback:** Component has no "skip on timeout" logic; logon waits indefinitely

### Contributing Factors
- **No pre-production testing:** App was not tested on Windows 11 Intune environment similar to Floor 6
- **Deployment governance:** No phased rollout (5-device pilot) before 45-device production deployment
- **No deployment ring:** Assignment was "Required" to entire cohort without staged release
- **Vendor documentation missing:** No logon component prerequisites or performance notes provided

---

## Diagnostic Evidence

### Event Log Indicators (on affected Floor 6 devices)
Look for these patterns in **System** and **Application** logs:

1. **System Log → Event ID 7001 / 7002 (Logon events)**
   - Shows 10–15 minute gap between logon attempt (7001) and successful logon (7002)
   - Compare to control devices: typically <30 seconds

2. **Application Log → App-Related Errors**
   - Service timeout errors
   - Connection refused to app service
   - Shell extension load failures
   - Search/indexing service errors

3. **Endpoint Analytics** (if enabled)
   - Logon Duration metric: Floor 6 cohort shows 300+ seconds (5+ minutes)
   - Other floors: 20–40 seconds (normal)

### Intune Compliance Status
- **App Installation Status:** "Pending" (device waiting for user logon to trigger install) OR "Installed" (app present, logon component active)
- **Device Compliance:** "Not compliant" (app install not finished within expected window)

### User Report Indicators
- "My computer is frozen at the login screen"
- "I've been waiting 10 minutes and Windows is still loading"
- "Nothing opens until I wait a really long time"
- Multiple reports at same time (09:00–09:30 AM Monday)

---

## Remediation Procedure (Summary for L2)

For complete step-by-step, refer to: **runbook-floor6-login-performance.md**

### Quick Fix Path
1. **Intune Admin Center** → **Devices → Windows → Manage devices → Apps**
2. Find "FinBridge Connect" (or actual app name)
3. Go to **Assignments** tab
4. Click **X** next to "Floor 6 - Windows 11 Legal"
5. Confirm removal
6. **Result:** Floor 6 removed from deployment; devices will sync within 30 minutes

### Validation
- Ask user to sign out completely, wait 2 minutes, sign back in
- Login time should drop to <1 minute (baseline)
- Check Intune: app status should show "Not Targeted" or "Uninstall Pending" for Floor 6 devices

---

## User-Facing Troubleshooting

### If User Reports "Still Slow"
1. **Confirm device has synced:**
   - In Intune, check "Last check-in" — should be < 10 minutes
   - If older, trigger manual sync (Intune console or Ctrl+Alt+Del → Task Manager → dmwappushservice restart)

2. **Confirm user signed out completely:**
   - Ask: "Did you see the Windows sign-out screen?" (not just lock screen)
   - If yes → sign in again
   - If no → walk through: Start menu → User profile → Sign out

3. **Confirm no retry loops:**
   - Check Application event log for repeated install attempts
   - If present, escalate to L3 (device may have corrupted install cache)

### If User Reports "Desktop Shortcuts Missing"
- **This is a separate issue** (not app-related)
- Likely profile path / OneDrive KFM issue
- **Create separate ticket** for L3 profile investigation
- **Do not attempt to restore shortcuts** — may mask underlying path problem

---

## Escalation Criteria

### Escalate to L3 if:
- Login time still >2 minutes after user signs out/in (indicates device didn't receive sync or cached app is still running)
- Event logs show repeated install/uninstall cycles (indicates deployment state corruption)
- App uninstall fails on any device
- Desktop shortcut issue persists independently of login issue
- Any user reports data loss or corrupted files

### Contact L3:
- Internal ticket system: Create "Floor 6 Login Performance — Escalation Required"
- L3 will diagnose with advanced tools (WMI, registry, profile inspection)

---

## Prevention (Vendor Engagement)

**Do not re-deploy this app** without:
1. Vendor confirmation that logon component is **asynchronous** (does not block profile load)
2. 10-device pilot in staging environment (Windows 11 Intune-enrolled devices)
3. Performance baseline: logon duration must remain <30 seconds even with app installed
4. Updated deployment ring: "Available" (user-initiated) NOT "Required" (forced)

---

## Key Takeaways for Help Desk

✅ **User experiences slow login →** Likely app logon component  
✅ **Deployed Friday, issues Monday →** Change-correlated problem  
✅ **All Floor 6, no other floors →** Scoped deployment issue  
✅ **Sign out, wait 2 min, sign in →** Users can self-remediate once app is removed  
✅ **If still slow after remediation → Escalate to L3**

---

