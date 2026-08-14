# Floor 6 Login Performance Issue — L2/L3 Diagnostic & Technical Handbook

**Version:** 1.0  
**Date:** 2026-08-14  
**Status:** Draft  
**Audience:** DWP Engineers, L2/L3 Technical Support  
**Related Documents:** runbook-floor6-login-performance.md, incident-response-remediation-floor6.md

---

## Background: What the System Does and Why It Matters

### System Context
Floor 6 (Legal department, 45 staff) runs Windows 11 professional devices enrolled in Microsoft Intune for centralized device management. Devices receive applications, security policies, and configuration settings via Intune deployment rings. Users sign in daily using Azure AD credentials, triggering a multi-stage logon process: credential verification → network profile load → local profile initialization → app startup components → shell extension load → desktop ready.

### Business Criticality
Login performance directly affects billable time for legal staff. A 10-minute login delay = 45 staff × 10 minutes = 450 billable minutes lost. Secondary impact: Partner perception of FinBridge infrastructure stability; reputational damage if "legal team can't log in Monday morning."

### Why Logon Component Issues Matter
Logon-time processes run **synchronously** in the user context, blocking further profile initialization until complete. Unlike background services, these cannot be skipped. A hung logon component = hung user logon pipeline = complete user lockout or severe delay.

---

## Symptoms: What the Engineer Observes and What Users Report

### User-Reported Symptoms
- "My computer is stuck at the login screen"
- "I've been waiting 10+ minutes and it's still loading"
- "The login screen shows my username but nothing happens when I enter password"
- "Everything is frozen until I wait a really long time (then it suddenly works)"
- Timing pattern: Reported Monday 09:00–09:30 AM (all at once, not spread across the day)
- Geographic pattern: **Only Floor 6**, no reports from other floors

### Engineer Observations (on affected device)
1. **Event Log Pattern (Security log):**
   - Event ID 4624 (successful logon) present
   - **Time delta between 4625 attempt and 4624 success = 3–10 minutes** (vs. 20–40 seconds on unaffected control device)
   - Multiple 4625 (failed logon) entries **before final 4624** (user retried password multiple times thinking they mistyped)

2. **Event Log Pattern (System log):**
   - Event ID 1511 (user profile load started)
   - Event ID 1515 (user profile load completed)
   - **Time delta 1511→1515 = 5–12 minutes** (vs. 20–40 seconds on control device)
   - No events between 1511 and 1515 indicating stalled state

3. **Endpoint Analytics (if enabled):**
   - Logon Duration metric: Floor 6 cohort = 300–600 seconds (5–10 minutes)
   - Floor 5 cohort (unaffected) = 20–35 seconds
   - **Difference is statistically significant and floor-specific**

4. **Performance Observation (during hung logon):**
   - CPU: 10–20% (not maxed, indicating wait on I/O or network call)
   - Disk: Moderate activity (10–30 MB/s reads)
   - Network: Intermittent traffic (app trying to reach external service, getting no response)
   - Memory: Normal (not bloated)
   - **Pattern indicates network timeout, not local resource exhaustion**

5. **Application Log (on device):**
   - Service timeout entries (app logon component calling external service)
   - Connection refused or DNS resolution timeout
   - Repeated retry attempts (every 30–60 seconds, indicating no backoff logic)

---

## Root Cause: The Specific Technical Cause with Confirming Evidence

### Root Cause Statement
A new document management application (FinBridge Connect v1.0) deployed to Floor 6 on Friday afternoon includes a **user-context logon-time shell extension that executes synchronously** during the Windows logon sequence (after credential validation, before desktop ready). The extension makes **synchronous network calls to a backend license-check and content-index service** without configurable timeout or fallback logic.

On Monday morning, 45 Floor 6 users attempted logon simultaneously at 09:00–09:15 AM. The app service backend, not provisioned for 45-concurrent requests, became unresponsive. The shell extension, lacking timeout logic, blocked the logon pipeline indefinitely while attempting to contact the unresponsive service.

### Evidence Chain

**Evidence 1: Deployment Timing**
- **Timeline:** App deployed Friday 14:30 via Intune assignment "Floor 6 - Windows 11 Legal"
- **Correlation:** Issues reported Monday 09:14 (exact cohort, exact deployment target)
- **Control:** No other floors deployed this app; no login issues reported from other floors
- **Conclusion:** Change-correlated issue, not environmental or random

**Evidence 2: Affected Cohort is 100% Deployment Target**
- Intune assignment reports 45 devices in "Floor 6 - Windows 11 Legal" group
- Help Desk reports 12–15 **confirmed** slow logins, 20–25 **probable** (reported second-hand), 5+ **not yet confirmed**
- **All 45 devices were targeted by deployment**
- **No devices outside deployment show issues**

**Evidence 3: Event Log Confirmation (Critical)**

On an affected Floor 6 device, run:
```powershell
# Event ID 4624 = Successful Logon
# Event ID 4625 = Failed Logon Attempt
# Compare time deltas on Floor 6 device vs. unaffected Floor 5 device

# Floor 6 Device (AFFECTED)
Get-WinEvent -LogName Security -FilterHashtable @{
    ID = 4624
    StartTime = (Get-Date).AddHours(-4)
} -MaxEvents 3 | Select-Object TimeCreated

# Expected result: TimeCreated shows logon at 09:15:30, then no further logons for 5–10 minutes
# (user retried login multiple times, each attempt failing in 4625, finally succeeded in 4624 after long wait)

# Floor 5 Device (CONTROL - UNAFFECTED)
Get-WinEvent -LogName Security -FilterHashtable @{
    ID = 4624
    StartTime = (Get-Date).AddHours(-4)
} -MaxEvents 3 | Select-Object TimeCreated

# Expected result: Logon events cluster within 30 seconds of each other
```

**Evidence 4: Application Log — Service Timeout Pattern (Critical)**

On affected Floor 6 device:
```powershell
# Application Log events showing app service timeout/retry pattern
Get-WinEvent -LogName Application -FilterHashtable @{
    ProviderName = "FinBridge*"
    Level = 2  # Error
    StartTime = (Get-Date).AddHours(-4)
} | Select-Object TimeCreated, Message | Format-List

# Expected error messages:
# - "License service timeout after 30 seconds"
# - "Unable to reach index server (retry 1 of 5)"
# - "Content synchronization failed, retrying..."
# - "Logon component still waiting for service response..."
```

**Evidence 5: Process Tracing During Logon**

Start Process Monitor on affected device before user logon:
```
Process: explorer.exe (Windows Shell)
Child Process: FinBridgeLogonExt.exe
Network: TCP connection to license.finbridge.internal:443
Status: TIMEOUT (>5 minutes with no response)
Retry Pattern: Connection attempt every 30–60 seconds
```

**Evidence 6: Intune Compliance Status**

In Intune Admin Center → Devices → Windows → Manage Devices → Filter "Floor 6":
- App Installation Status: "Installed" (app was installed to devices Friday, but user hasn't signed in yet to trigger logon component)
- OR "Pending" (waiting for user logon to trigger component)
- **No other floors show this app in their compliance list**

**Evidence 7: Vendor Documentation Gap**

App packaging documentation does NOT mention:
- Logon component behavior (synchronous vs. asynchronous)
- External dependencies (license check, index service)
- Timeout behavior
- Performance impact

This is a vendor error: no prerequisites or performance notes provided to DWP.

---

## Detection: How to Confirm This Is the Issue Before Acting

### Detection Checklist (Do These Before Taking Action)

**Step 1: Confirm Affected Device List**
- [ ] In Intune Admin Center, navigate to: **Devices** → **Windows** → **Manage Devices**
- [ ] Filter: **Group = "Floor 6 - Windows 11 Legal"**
- [ ] Check app compliance status column for "FinBridge Connect"
- [ ] Expected: 30–45 devices show app status "Installed" or "Pending"
- [ ] Document device count and status breakdown

**Step 2: Confirm Timeline Correlation**
- [ ] In Intune Admin Center: **Devices** → **Windows** → **Manage Devices** → **FinBridge Connect** (app)
- [ ] Click **Assignments** tab
- [ ] Check **Last Modified** timestamp: Should show Friday afternoon (14:00–17:00)
- [ ] Confirm assignment target group: "Floor 6 - Windows 11 Legal"
- [ ] Expected: Single assignment, 45 devices, deployment started Friday afternoon

**Step 3: Event Log Confirmation on Sample Device (CRITICAL)**
- [ ] Remote to affected device: `FLOOR6-PC01` (or any device with reported slow login)
- [ ] Open Event Viewer: **eventvwr.msc**
- [ ] Navigate to: **Windows Logs** → **Security**
- [ ] Right-click **Security** → **Filter Current Log**
- [ ] Set filter:
  ```
  Event ID: 4624 OR 4625
  Time: Last 4 hours
  ```
- [ ] Click OK
- [ ] Document **timestamps** of first failed attempt (4625) and final successful attempt (4624)
- [ ] Calculate time delta: `(Successful logon time) - (First failed attempt time) = X minutes`
- [ ] Expected: **>3 minutes delta on Floor 6 device** vs. **<1 minute on unaffected device**

**Step 4: Application Log — App Error Pattern**
- [ ] Same device (FLOOR6-PC01)
- [ ] Open Event Viewer → **Windows Logs** → **Application**
- [ ] Right-click **Application** → **Filter Current Log**
- [ ] Set filter:
  ```
  Source: FinBridge* (or app-specific source name)
  Event Level: Error, Warning
  Time: Last 4 hours
  ```
- [ ] Click OK
- [ ] Look for entries containing:
  - "timeout"
  - "connection refused"
  - "service unavailable"
  - "license check"
  - "retry"
- [ ] Expected: Multiple entries between times of 09:00–09:15 (Monday morning)

**Step 5: Endpoint Analytics Comparison (if available)**
- [ ] Navigate to: Azure Portal → **Intune** → **Endpoint Analytics** → **Startup Performance**
- [ ] Filter: **Device Group = Floor 6**
- [ ] Observe **Logon Duration** metric (milliseconds)
- [ ] Expected: Floor 6 = 300,000–600,000 ms (5–10 minutes)
- [ ] Switch filter to: **Device Group = Floor 5** (control)
- [ ] Expected: Floor 5 = 20,000–40,000 ms (20–40 seconds)
- [ ] **Difference >250 seconds is statistically significant**

**Step 6: Comparison Check (Validate Scoping)**
- [ ] Repeat Steps 3–4 on an **unaffected device** (e.g., FLOOR5-PC01 or any non-Floor 6 device)
- [ ] Expected results:
  - Security log: Logon duration <30 seconds
  - Application log: **No FinBridge errors** (app not deployed to this device)
- [ ] If unaffected device shows **any** FinBridge errors, expand investigation

### Detection Confidence Threshold

**You can confirm "THIS IS THE ISSUE" when:**
- ✅ Event log shows >3-minute logon delay on affected device AND <1-minute on control
- ✅ Application log shows app timeout/retry errors during logon window
- ✅ Intune shows app deployed only to Floor 6
- ✅ Endpoint Analytics shows >250-second floor-level difference
- ✅ Help Desk reports cluster of same issue (same floor, same timeframe)

---

## Resolution: Step-by-Step Fix with Expected Result After Each Step

### Pre-Remediation Checklist
- ⚠️ **Requires Intune Admin role** — flag if you lack this access
- ⚠️ **Requires direct device access or PSRemoting** for advanced steps
- ✅ All remediation commands are **read-only or unassign only** (no files deleted)

### STEP 1: Locate Deployment Assignment (Intune Admin Center)
**Portal Path:** `https://intune.microsoft.com` → **Devices** → **Windows** → **Manage Devices** → **Apps**

1. Search for app name: Type "FinBridge Connect" in search box
2. Click app name to open properties
3. Go to **Assignments** tab
4. Locate target group entry: Should show "Floor 6 - Windows 11 Legal"
5. **Record:**
   - App ID (from URL or properties): e.g., `12345678-1234-5678-1234-567812345678`
   - Target Group ID: e.g., `87654321-4321-8765-4321-876543218765`
   - Deployment Intent: (should show "Required")

**Expected Result:** You have app ID and target group ID documented. Console shows no errors.

---

### STEP 2: Remove Floor 6 Assignment from Deployment
**Portal Path:** Same as Step 1, **Assignments** tab

1. Locate "Floor 6 - Windows 11 Legal" in assignment list
2. Click **X** or **Remove** button next to assignment
3. Confirm removal: "Are you sure you want to remove this assignment?"
4. Click **Confirm** or **Save**
5. Wait for console to refresh (typically <1 minute)

**Expected Result:** 
- Assignment disappears from list
- Console displays: "Assignment removed successfully"
- Intune stops sending "install this app" commands to Floor 6 devices

**Verification:** Refresh the page (F5). Floor 6 should not appear in assignment list.

---

### STEP 3: Trigger Device Compliance Sync (Remote)
**Method A — Via Intune Console:**

1. **Portal Path:** Intune → **Devices** → **Windows** → **Manage Devices**
2. Filter devices: Hostname contains "FLOOR6"
3. Select all visible devices (use "Select All" if available)
4. Click **Sync** button at top
5. Confirm: "Devices will check in with Intune within 5 minutes"
6. Click **Sync Devices**

**Expected Result:** Console shows "Sync initiated" message. Device status changes to "Sync Pending" momentarily.

**Method B — Via PowerShell (Faster for Large Cohorts):**
```powershell
# Requires: Microsoft Graph PowerShell SDK, Intune Admin role
Connect-MgGraph -Scopes "DeviceManagementManagedDevices.Read.All"

# Get all Floor 6 devices
$Floor6Devices = Get-MgDeviceManagementManagedDevice -Filter "deviceName startswith 'FLOOR6'"

# Trigger sync for each device
foreach ($Device in $Floor6Devices) {
    try {
        Invoke-MgGraphRequest -Method POST `
            -Uri "https://graph.microsoft.com/beta/deviceManagement/managedDevices/$($Device.Id)/syncDevice" `
            -ErrorAction Stop
        Write-Host "✓ Sync triggered for $($Device.DeviceName)"
    } catch {
        Write-Host "✗ Failed to sync $($Device.DeviceName): $($_.Exception.Message)"
    }
}
```

**Expected Result:** 
- PowerShell outputs "✓ Sync triggered" for each device
- No errors (or minimal errors if a few devices are offline)
- Device will check in within 2–5 minutes

---

### STEP 4: Verify Removal Took Effect (Monitor Device Compliance)
**Portal Path:** Intune → **Devices** → **Windows** → **Manage Devices** → Filter "Floor 6"

1. For 3–5 sample devices, check app compliance status
2. Observe status change from "Installed" or "Pending" to one of:
   - "Not Targeted" (app no longer assigned to device)
   - "Uninstall Pending" (device received uninstall command and is processing)
3. Wait 10–15 minutes for status to settle
4. Expected: All Floor 6 devices show "Not Targeted" or "Uninstall Pending"

**Timing Expectation:** 
- 0–5 min: Devices sync and receive unassignment command
- 5–15 min: App removal process completes (if app was running)
- >15 min: All devices should show "Not Targeted"

---

### STEP 5: Validate User Logon Performance (Sample Device)
**On Device:** FLOOR6-PC01 (or any device with reported slow login)

1. Ask user to **completely log off** (not just lock or sleep):
   - Click Windows button → Click their name → Click "Sign out"
   - Confirm screen goes blank and login screen reappears
   - This ensures cached app components are flushed

2. Wait 3 minutes for device sync to complete

3. User **logs back in** and you measure logon time:
   - **Start:** User enters password and presses Enter
   - **End:** Desktop appears and system tray is responsive (no spinners)
   - **Expected Duration:** 20–40 seconds (normal baseline)
   - **Flag if:** >60 seconds (indicates issue persists or device didn't sync)

4. **Observation during login:**
   - No hang/freeze on login screen
   - No "Loading..." messages lasting >5 seconds
   - Desktop appears smoothly, not in segments

**Expected Result:** Login completes in <45 seconds. User can immediately open Outlook, Teams, or other apps without further delay.

**If login is STILL slow (>2 min):**
- Device may not have received sync yet
- Try again: Trigger manual sync and repeat after 10 minutes
- If still slow after 2nd attempt → escalate to L3

---

### STEP 6: Full Cohort Validation
**Action 1 — Monitor Endpoint Analytics**

Portal Path: Azure Portal → **Intune** → **Endpoint Analytics** → **Startup Performance**
1. Filter: **Device Group = Floor 6**
2. Observe **Logon Duration** metric over next 30 minutes
3. Expected trend: **Downward slope** (e.g., 500 sec → 400 sec → 200 sec → 30 sec)
4. Success marker: By +30 min post-remediation, metric should approach 20–40 sec baseline

**Action 2 — Help Desk Feedback Loop**

1. Contact Floor 6 IT point of contact or Help Desk supervisor
2. Ask: "Are you still receiving login-delay complaints from Floor 6?"
3. Expected answer: "No new complaints since 10:30 AM" or "Issues resolved"
4. If Help Desk still receiving complaints: Escalate to L3

**Action 3 — Sample a Second Device (Different User)**

Repeat Step 5 procedure on a different Floor 6 device to confirm pattern

**Expected Result — ALL OF:**
- Endpoint Analytics shows downward logon duration trend
- Help Desk reports no new complaints for >1 hour
- 2nd sample device login time <45 seconds
- No app-related errors in Application log for past 30 minutes

---

## Verification: How to Confirm the Fix Worked

### Verification Checklist (Run After Remediation)

- [ ] **Intune Console Check:**
  - Navigate to **Devices** → **Windows** → **Manage Devices** → Filter "Floor 6"
  - Sample 5 devices, check app compliance status
  - Expected: All 5 show "Not Targeted" or "Uninstall Pending"
  - Success: ✅ 5/5 show expected status

- [ ] **Event Log Check (Sample Device):**
  - Remote to FLOOR6-PC02 (different device from remediation test)
  - Open Event Viewer → **Windows Logs** → **Security**
  - Filter: Event ID 4624, last 2 hours
  - Expected: Most recent logon event shows duration <30 seconds
  - Success: ✅ No 5–10 minute delays in recent events

- [ ] **Application Log Check (Same Device):**
  - Event Viewer → **Windows Logs** → **Application**
  - Filter: FinBridge errors, last 1 hour
  - Expected: Zero or near-zero errors (if any appear, they should be old timestamps from before remediation)
  - Success: ✅ No errors in last 60 minutes

- [ ] **Endpoint Analytics Validation:**
  - Azure Portal → **Intune** → **Endpoint Analytics** → **Startup Performance**
  - Filter: **Floor 6**
  - Expected: Logon Duration metric has decreased from Monday peak (300+ sec) to <50 sec
  - Success: ✅ Clear downward trend visible

- [ ] **Help Desk Ticket Volume:**
  - Query help desk system: Login-related tickets from Floor 6 in last hour
  - Expected: 0–1 tickets (residual, not systemic)
  - Success: ✅ No cluster of tickets

### Fix Is Verified When:
✅ **ALL FIVE checks pass.** If any fail, escalate to L3 with specific failing check.

---

## Rollback: What to Do If the Fix Makes Things Worse

### When to Rollback
**Rollback ONLY if:**
- Users report NEW issues that did not exist before remediation (e.g., app features missing, document access broken)
- Login time got SLOWER after remediation (unlikely but possible if underlying app corruption exists)
- App dependency failure cascades to other services

### Rollback Procedure (Restore Floor 6 to Deployment)

**⚠️ REQUIRES Intune Admin Access**

**Step 1: Re-Add Floor 6 Assignment**

Portal Path: Intune → **Devices** → **Windows** → **Manage Devices** → **Apps** → FinBridge Connect → **Assignments**

1. Click **Add Assignment** button
2. Select group: "Floor 6 - Windows 11 Legal"
3. Set Intent: **"Available"** (NOT "Required" — use Available to allow user-initiated install)
4. Click **Next**
5. Confirm and **Save**

**Expected Result:** Assignment reappears in console.

**Step 2: Trigger Device Sync**
- Use PowerShell method from Resolution Step 3
- Devices will receive "install this app" command again

**Step 3: Monitor Logon Performance**
- Wait 30 minutes for deployment
- Check Endpoint Analytics logon duration
- If login time increases back to 5+ minutes, problem was indeed app-related (your fix was correct; user's issue is different)

### Escalation Alternative (If Rollback Needed)

**If you must restore app functionality WITHOUT deploying full app to Floor 6:**
1. Escalate to application vendor
2. Request updated version with **asynchronous logon component** (non-blocking)
3. Require vendor to provide updated app and performance guarantee
4. DO NOT re-deploy original version

---

## Preventive: Specific Changes to Process or Tooling to Stop This Recurring

### Preventive Measure 1: Deployment Ring Governance (REQUIRED)

**Process Change:** Implement mandatory **4-ring deployment process** for all new applications.

**Implementation:**
1. Create policy document: "Application Deployment Governance - Mandatory Phased Rollout"
2. Assign ownership to: Application Packaging and DWP Engineering

**Ring 1 (Pilot):**
- Audience: 5 L3 engineers (staging environment, Windows 11 Intune)
- Duration: 4 hours minimum
- Success criteria: Zero logon delays, zero app errors
- Gate: L3 sign-off required before proceeding to Ring 2

**Ring 2 (User Pilot):**
- Audience: 20 volunteers (production environment, same floor/team as target)
- Duration: 48 hours minimum
- Success criteria: No login delays, no blocking issues reported
- Gate: Help Desk sign-off required

**Ring 3 (Staged Rollout):**
- Audience: 50% of target cohort (e.g., 23 of 45 users on Floor 6)
- Duration: 24 hours minimum
- Success criteria: No issues reported by 50% cohort
- Gate: Automatic rollout to Ring 4 OR escalation to L3 if issues detected

**Ring 4 (Full Deployment):**
- Audience: Remaining 100% of target cohort
- Deployment: Only after all prior rings pass

**Rollback Trigger:** If any ring reports issue, automatic rollback to previous ring + vendor investigation

**Tool Implementation:**
- Intune: Use **app assignment collections** to implement rings
- Create Azure AD groups: "App-Pilot-Ring1", "App-Pilot-Ring2", etc.
- Assign app to Ring 1 group first; automatically promote to Ring 2 after success criteria met

---

### Preventive Measure 2: Application Vendor Requirements Checklist (REQUIRED)

**Process Change:** Require vendor to provide **pre-deployment technical specification** for all LOB (Line of Business) apps.

**Specification Must Include:**
- [ ] **Logon Component Behavior:** Synchronous vs. asynchronous; timeout values (max 5 seconds)
- [ ] **External Dependencies:** List all services/servers app contacts; availability SLAs
- [ ] **Performance Impact:** Documented logon-time overhead (e.g., "+2 seconds maximum")
- [ ] **Fallback Logic:** What happens if external service is unreachable (skip feature vs. block logon)
- [ ] **Large-Scale Testing:** Vendor has tested with >50 simultaneous users; results attached
- [ ] **Uninstall Cleanups:** Documented removal procedure (what gets left behind)

**Tool Implementation:**
- Require vendors to complete pre-deployment questionnaire
- DWP approval required before app is added to Intune
- Template document location: `Z:\IT\ApplicationPackaging\PreDeploymentChecklist.docx`

---

### Preventive Measure 3: Deployment Change Review Board (ACRB) (REQUIRED)

**Process Change:** Establish **Application Change Review Board** for deployments >20 users.

**Composition:**
- DWP Engineer (L3)
- Application Packaging Lead
- IT Ops Manager
- Security (if data-sensitive app)

**Meeting Frequency:** Weekly (Thursdays 2 PM)

**Approval Gate:**
- All new apps deploying to >20 users require ACRB sign-off
- Review checklist: Vendor spec (Measure 2), ring plan, rollback procedure
- Gate decision: Approve for Ring 1 pilot, Deny (request vendor changes), or Defer (more info needed)

**Tool Implementation:**
- Create recurring meeting in Outlook
- Create shared OneNote: `https://teams.microsoft.com/ACRB-Approvals`
- All app deployment requests submitted 5 business days before desired ring deployment date

---

### Preventive Measure 4: Endpoint Analytics Alerting (AUTOMATED)

**Technical Change:** Configure **automated alerts** for logon performance degradation.

**Alert Threshold:**
- Trigger alert if: Any floor's logon duration increases >25% from baseline in single hour
- Alert recipient: DWP Engineering distribution list
- Alert action: Auto-escalate to L3; create incident ticket

**Implementation:**
```powershell
# Azure Monitor - Intune Alert Query
# Set to run every 15 minutes

$Floor6Baseline = 30000  # 30 seconds in milliseconds
$AlertThreshold = $Floor6Baseline * 1.25  # 37.5 seconds

$RecentLogonDuration = Get-MgDeviceManagementManagedDevice -Filter "deviceName startswith 'FLOOR6'" | 
    Select-Object -ExpandProperty LogonDuration

if ($RecentLogonDuration -gt $AlertThreshold) {
    Send-AlertEmail -To "DWPEngineering@company.com" `
        -Subject "⚠️ Login Performance Alert: Floor 6 degradation detected" `
        -Body "Logon duration: $RecentLogonDuration ms (threshold: $AlertThreshold ms)"
}
```

**Tool Implementation:**
- Azure Monitor scheduled query rule + Logic App + email action
- Estimated setup time: 2 hours
- Ongoing maintenance: Quarterly baseline review

---

### Preventive Measure 5: Help Desk Escalation Routing (PROCESS)

**Process Change:** Create **automatic escalation routing** for login-related complaints.

**Routing Rule:**
- L1 Help Desk receives login complaint
- L1 runs basic checks: "Restart your device" / "Sign out and back in"
- If issue persists >10 minutes: Auto-escalate to L2 with:
  - Device name
  - First failure time
  - Affected user count (1 vs. many)
- If >5 users from same floor report login delay in 30-min window: Auto-escalate to L3 (possible deployment issue)

**Tool Implementation:**
- Help desk ticketing system: Create escalation rules
- Ticket tag: "Login-Cluster-Alert" if >5 tickets same floor same hour
- Automatic routing: "Login-Cluster-Alert" → L3 DWP Engineering

---

## Related: Other Incidents or KB Articles This Connects To

- **Related Incident:** Copilot unauthorized access (Floor 6, Rank 1 security concern) — **separate investigation required**
- **Related Incident:** Desktop shortcuts missing (Floor 6, may be profile corruption) — **separate ticket to be opened**
- **Related KB Article:** "Windows 11 Logon Process Overview" — reference for understanding multi-stage logon
- **Related KB Article:** "Intune Deployment Rings Best Practice" — reference for governance model
- **Related KB Article:** "Endpoint Analytics Logon Performance Troubleshooting" — reference for performance metrics

---

**Document End**

