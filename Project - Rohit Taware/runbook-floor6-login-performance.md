# Floor 6 Login Performance Issue — Runbook

**Document Version:** 1.0  
**Last Updated:** 2026-08-14  
**Incident:** Document management app logon-time shell extension blocking login  
**Affected Cohort:** Floor 6 Legal (Windows 11 + Intune)  
**Severity:** High  
**Ownership:** L2/L3 Digital Workplace Engineering

---

## Executive Summary

A new document management application deployed to Floor 6 on Friday afternoon includes a logon-time component (shell extension or startup service) that executes synchronously at user sign-in. The component does not complete within acceptable timeframe, blocking profile readiness and causing login delays of 3–10+ minutes. Users cannot proceed to desktop or access work resources.

**Immediate Action:** Remove Floor 6 from the app deployment ring in Intune to stop delivery and retry loops.

**Expected Outcome:** Users will regain normal login speed (typically <30 seconds) after next sign-in, once device configuration updates (within 30 minutes).

---

## Prerequisites

**Access Requirements:**
- Intune tenant admin access (or delegation to Digital Workplace Engineering)
- Graph API permissions: `DeviceManagementManagedDevices.Read.All`, `DeviceManagementConfiguration.Read.All`
- Optional: PowerShell 5.1 with Microsoft Graph modules
- Optional: PSRemoting enabled on affected Floor 6 devices for direct remediation

**Knowledge Requirements:**
- Familiarity with Intune app deployment concepts (assignment groups, deployment rings, compliance)
- Basic understanding of Windows logon process and startup components
- Ability to interpret event logs (System and Application)

**Equipment/Software:**
- Intune Admin Center access (https://intune.microsoft.com)
- PowerShell console (Windows PowerShell 5.1 or PowerShell 7+)
- Sample Floor 6 device name(s) for testing

**Time Estimate:** 15–20 minutes for remediation + 30 minutes for device sync and validation

---

## Numbered Procedure with Expected Results

### STEP 1: Identify Deployment Assignment and App ID

**Objective:** Locate the Intune app deployment configuration and extract the app ID and target group.

**Procedure:**
1. Open Intune Admin Center: https://intune.microsoft.com
2. Navigate to **Devices** → **Windows** → **Manage devices** → **Apps**
3. Search for "FinBridge" or the document management app name
4. Click on the app name to open its properties
5. Scroll to **Assignments** section
6. Record the target group name (should show "Floor 6" or similar)
7. Copy the **App ID** from the URL bar or properties pane (format: `xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx`)
8. Identify deployment intent: Required / Available / Uninstall

**Expected Result:**
```
App Name: FinBridge Connect - Document Management
App ID: 12345678-1234-5678-1234-567812345678
Target Group: "Floor 6 - Windows 11 Legal"
Group ID: 87654321-4321-8765-4321-876543218765
Deployment Intent: Required
```

**Success Indicator:** You have app ID and target group ID written down. If app is not found, consult app packaging team for deployment name variation.

---

### STEP 2: Verify Affected Device Count and Status

**Objective:** Confirm how many Floor 6 devices are currently targeted by this deployment and their compliance state.

**Procedure:**
1. In Intune Admin Center, remain on the app's **Assignments** tab
2. Click on the target group name (e.g., "Floor 6 - Windows 11 Legal")
3. Intune will display devices in this group and their app installation status
4. Filter for status: "Not installed", "Pending", "Failed", "Installed" to see the install attempt progress
5. Record total device count and count of devices in "Pending" or "Failed" states
6. Note if any devices show repeated install/failure cycles (indicates retry loop)

**Expected Result:**
```
Total Floor 6 devices targeted: 45
Devices with app status:
  - Installed: 5–10 (deployed last Friday, installed over weekend)
  - Pending: 15–25 (waiting for user sign-in to trigger logon component)
  - Failed: 5–10 (install failed, likely due to permissions or logon hang)
```

**Success Indicator:** You can see device counts and status breakdown. If status shows "Installed" but users report slow login, the app component is running at logon and causing the delay. If status shows "Pending" or "Failed", devices are waiting to install and will hit the issue on next logon.

---

### STEP 3: Remove Floor 6 Assignment (Remediation Action)

**Objective:** Unassign the Floor 6 group from the problematic app deployment to stop new installs and retry attempts.

**Procedure — Method A (Intune Admin Center UI):**
1. Navigate to **Devices** → **Windows** → **Manage devices** → **Apps**
2. Select the problematic app (FinBridge Connect)
3. Go to **Assignments** tab
4. Locate "Floor 6 - Windows 11 Legal" in the assignment list
5. Click the **X** or **Remove** button next to that assignment
6. Confirm removal when prompted: "Are you sure you want to remove this assignment?"
7. Click **Save** or **Apply**
8. Wait for status to update (typically <1 minute in console)

**Expected Result after Step 3:**
```
Assignment Status: "Removed"
Floor 6 group no longer appears in assignment list
Console status: "Assignment updated successfully"
```

**Success Indicator:** Floor 6 is removed from the assignment list and console displays no error. Devices will no longer receive instructions to install/retry this app.

---

**Procedure — Method B (PowerShell via Microsoft Graph):**

```powershell
# Authenticate to Microsoft Graph
Connect-MgGraph -Scopes "DeviceManagementConfiguration.ReadWrite.All"

# Replace with values from Step 1
$AppId = "12345678-1234-5678-1234-567812345678"
$TargetGroupId = "87654321-4321-8765-4321-876543218765"

# Get current assignment
$CurrentAssignment = Get-MgDeviceAppManagementMobileAppAssignment -MobileAppId $AppId | 
    Where-Object { $_.TargetGroupId -eq $TargetGroupId }

if ($CurrentAssignment) {
    Write-Host "Found assignment: $($CurrentAssignment.Id)"
    
    # Remove by updating assignment with empty target list
    $RemovalPayload = @{
        targetAssignments = @()  # Empty array = remove all assignments
    }
    
    Update-MgDeviceAppManagementMobileAppAssignment -MobileAppId $AppId `
        -BodyParameter $RemovalPayload -ErrorAction Stop
    
    Write-Host "✓ Floor 6 assignment removed successfully"
} else {
    Write-Host "⚠ Assignment not found. Verify App ID and Group ID from Step 1."
}
```

**Expected Result after Step 3 (PowerShell):**
```
Found assignment: assignment-id-12345
✓ Floor 6 assignment removed successfully
```

**Success Indicator:** Script outputs "removed successfully" without errors. If error occurs, verify app ID and group ID match exactly (case-sensitive for IDs).

---

### STEP 4: Trigger Immediate Device Compliance Sync

**Objective:** Force Floor 6 devices to check Intune for configuration changes and acknowledge removal from deployment.

**Procedure — Option A (Remote sync via Intune):**
1. In Intune Admin Center, go to **Devices** → **Windows**
2. Filter devices by "Floor 6" or device name prefix
3. Select one device at a time (or use bulk selection if available)
4. Click **Sync** or **Refresh** button
5. Confirm sync request: "Device will check in with Intune"
6. Repeat for all 45 Floor 6 devices (or top 10 priority users)

**Expected Result:** Device status changes from "Pending" to "Synced" within 2–5 minutes.

**Success Indicator:** All targeted Floor 6 devices show "Last check-in: < 5 minutes ago" in Intune console.

---

**Procedure — Option B (Local sync on affected device):**

Run this on a Floor 6 device (or remotely via PSRemoting):
```powershell
# Trigger Intune managed device sync
# Run as administrator on the Floor 6 device

# Method 1: Via scheduled task
Get-ScheduledTask -TaskName "Intune Managed Device Sync" -ErrorAction SilentlyContinue | Start-ScheduledTask

# Method 2: Direct service restart (forces new check-in)
Get-Service -Name "dmwappushservice" | Restart-Service

Write-Host "Intune device sync triggered. Check-in should occur within 2 minutes."
Write-Host "User can now sign out and back in to proceed without app delay."
```

**Expected Result:** Intune client on device checks in, receives message "Floor 6 removed from app deployment", and removes app from pending install queue.

**Success Indicator:** No error messages. Event log shows successful sync (System or Intune operational logs).

---

### STEP 5: Validate Remediation on Sample Device

**Objective:** Confirm that a Floor 6 device no longer attempts to install the app and login performance is restored.

**Procedure:**
1. Select one affected Floor 6 device (e.g., FLOOR6-PC01, assigned to a user who reported the issue)
2. Ask user to **sign out completely** from that device
3. Wait 2 minutes for device sync to complete
4. User performs a **fresh sign-in** and measures login time:
   - Note start time (user enters credentials)
   - Note completion time (desktop appears and is responsive)
   - Expected: 15–40 seconds (normal baseline)
   - **If still >2 minutes:** Escalate to Step 6 (extended investigation)
5. Once logged in, user checks for:
   - Desktop loads normally
   - No spinning wheel or "loading..." messages
   - Applications (Outlook, Teams, etc.) start normally
   - No error messages in system tray

**Expected Result:**
```
Login Time: 22 seconds (baseline for Windows 11)
Desktop: Responsive
Error Messages: None
App Installation Status in Intune: "Not Targeted" or "Uninstall Pending"
```

**Success Indicator:** 
- Sign-in time is <1 minute (ideally <30 seconds)
- No app-related errors in Event Viewer
- User can access work applications immediately
- Intune console shows app status as "Not targeted" or "Uninstalled"

---

### STEP 6: Full Validation Across Floor 6 Cohort

**Objective:** Confirm remediation worked across the entire floor.

**Procedure:**
1. Monitor **Endpoint Analytics** dashboard (if enabled):
   - Navigate to Intune → Endpoint Analytics → Startup Performance
   - Filter by "Floor 6" devices
   - Watch "Logon Duration" metric trend over next 30 minutes
   - Expected: Downward trend back to 20–40 second baseline

2. Gather feedback from IT Help Desk:
   - Call or email Floor 6 point of contact
   - Ask: "Are you still seeing login delays this morning?"
   - Expected: "Issues resolved, users logging in normally"

3. Sample a second device (different user):
   - Repeat Step 5 procedure
   - Confirm login time and no errors

4. Check Application Event Log for any residual errors:
   ```powershell
   $SampleDevice = "FLOOR6-PC01"
   Invoke-Command -ComputerName $SampleDevice -ScriptBlock {
       Get-WinEvent -LogName Application -FilterHashtable @{
           StartTime = (Get-Date).AddHours(-1)
           Level = 2  # Error level
       } -MaxEvents 10 | Select-Object TimeCreated, Message
   }
   ```
   Expected: No app-related errors; normal background service messages only.

**Expected Result:**
```
Endpoint Analytics Trend: Login duration 50+ seconds → 25–35 seconds (downward trend)
Help Desk Feedback: "No new login complaints since 10:30 AM"
Sample Device 2 Login Time: 24 seconds
Event Log: No app-related errors in last hour
```

**Success Indicator:** All four validation checks pass. If any check fails, see troubleshooting section below.

---

## Verification Checklist

After completing all steps, verify:

- [ ] Floor 6 removed from app assignment in Intune console (Step 3)
- [ ] No errors during assignment removal (Step 3)
- [ ] All Floor 6 devices show last check-in < 10 minutes (Step 4)
- [ ] Sample device login time < 60 seconds (Step 5)
- [ ] No app-related errors in sample device Application log (Step 5)
- [ ] Endpoint Analytics shows downward trend in logon duration (Step 6)
- [ ] Help Desk reports no new login complaints (Step 6)
- [ ] Second sample device login time < 60 seconds (Step 6)

---

## Rollback Procedure

**If remediation causes NEW problems** (e.g., users need the app for critical work):

1. **Re-add Floor 6 to deployment** (only if formally approved):
   ```powershell
   # In Intune, navigate back to app → Assignments
   # Click "Add assignment"
   # Select "Floor 6 - Windows 11 Legal" group
   # Set intent to "Available" (NOT "Required" during vendor fix)
   # Click Save
   ```

2. **Install app manually only for critical users** (vendor patch required first):
   - Contact app vendor for updated version with asynchronous logon component
   - Require 10-device pilot in staging environment before re-deploying to Floor 6

3. **If you must restore app before vendor fix:**
   - Deploy to smaller test group first (5 devices, L3 engineers only)
   - Verify no login delays for 2 hours
   - Only then expand to Floor 6 cohort if testing passes

---

## Troubleshooting

**Problem:** Login time still >2 minutes after remediation  
**Possible Cause:** Device has not yet synced removal; app partially installed  
**Action:**
1. Run Step 4 sync command again on that specific device
2. User signs out, waits 5 minutes, signs back in
3. If still slow, escalate to L3 for advanced diagnostics

**Problem:** "Assignment removal failed" error in PowerShell  
**Possible Cause:** Incorrect App ID or Group ID; insufficient permissions  
**Action:**
1. Verify App ID and Group ID from Step 1 (check for typos)
2. Confirm user has Intune Admin role
3. Try Intune Admin Center UI method instead of PowerShell

**Problem:** Desktop shortcuts still missing after login remediation  
**Possible Cause:** Separate KFM/profile path issue (not linked to app)  
**Action:**
1. Investigate independently under separate incident ticket
2. Check Desktop and OneDrive KFM folder paths
3. Escalate to L3 Windows profile specialist

**Problem:** Some Floor 6 devices show "Installed" status and refuse to uninstall  
**Possible Cause:** App installed to device without cloud sync; requires manual removal  
**Action:**
1. For each persistent device, escalate to L3 with device name
2. L3 can force uninstall via remote PowerShell or device-local removal
3. Device must be online; offline devices will clean up on next logon

---

## Success Criteria

✅ **Remediation is SUCCESSFUL when:**
1. All 45 Floor 6 devices show app deployment status "Not Targeted" or "Uninstall Pending" in Intune
2. Sample device login time is <60 seconds (baseline <30 seconds)
3. No app-related errors in System or Application event logs within 1 hour post-remediation
4. Endpoint Analytics trend shows logon duration decrease
5. Help Desk receives zero new login-delay complaints from Floor 6 after 10:30 AM

✅ **Incident can be CLOSED when:**
1. All validation checks pass (see Verification Checklist)
2. IT Ops lead confirms Floor 6 can resume normal operations
3. Vendor engagement initiated for app redesign (to prevent future deployment)
4. Deployment governance updated to require phased rollout for new apps

---

## Escalation Criteria

**Escalate to L3 immediately if:**
- >50% of Floor 6 devices still show login delays >2 minutes after Step 6
- App refuses to uninstall from any device
- New errors appear in event logs post-remediation
- Users report data loss or corrupted files

**Escalate to application vendor if:**
- App version requires redesign to support async logon components
- Vendor patch is available and must be tested in staging

**Escalate to Security/Privacy if:**
- Copilot unauthorized access incident is still under investigation (rank 1 security concern)
- Data exposure scope needs expansion beyond single user report

---

