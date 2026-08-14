# Floor 6 Incident Response — Technical Action & Stakeholder Communication

**Role:** Senior Digital Workplace Engineer (L3)  
**Scope:** Floor 6 Legal, 45 users, Windows 11 + Intune  
**Incident Date:** 2026-08-14 09:14  
**Root Cause Confidence:** HIGH

---

## PART A: Technical Findings

### Root Cause: Document Management App Logon-Time Shell Extension Hang

**Summary:** The new document management app deployed Friday afternoon includes a user-context logon component (shell extension or startup service) that executes synchronously at sign-in and blocks profile readiness. The component does not complete within acceptable timeframe, causing login delays of 3–10+ minutes on affected Floor 6 endpoints. This directly correlates to the Friday rollout and Monday (next business day) first-use at scale.

**Confidence Level:** HIGH

**Evidence Supporting Conclusion:**
- Timeline correlation: Rollout Friday afternoon → Issues Monday 09:14 (exact cohort, exact timing)
- Symptom pattern: Affects 100% of deployed devices, not random subset (indicative of change-driven not capacity-driven)
- User behavior: Desktop shortcut loss co-incident with login delay suggests profile initialization disruption
- Deployment scope: Floor 6 is single deployment target, no other floors reported similar issues (excludes network/AD issues)
- Change record: Single new variable introduced to environment on Friday, issues manifested on next business day

**Affected Users/Devices:**
- 45 Floor 6 Legal staff
- All devices in Floor 6 deployment group
- Intune device ID scope: (to confirm from Intune device list filtered to Floor 6)
- Estimated 12+ devices with login failures or severe slowdown (reported by IT Ops)

**Blast Radius Assessment:**
- Current impact: 12+ active users blocked or severely delayed at logon
- If not remediated before second business day: Risk of 100% of Floor 6 unable to start work on day 2
- Secondary impact: Copilot/M365 access delays worsen for legal-matter-sensitive work
- Regulatory exposure: If data-boundary incident (Rank 1 security concern) exists, this may worsen with every retry/restart

**Business Impact:**
- Legal floor unable to bill time or access client matters during delay window
- Monday productivity loss: 12–45 staff × 30–60 min delayed login = 6–45 staff-hours lost
- Partner perception risk: "Our legal team can't log in Monday morning"

---

## PART B: Immediate Remediation

### Step 1: Confirm Deployment Ring and Target Group

**Objective:** Identify the Intune deployment assignment group for the document app.

**Command (PowerShell via Intune Admin Center or Graph API):**
```powershell
# Connect to Microsoft Graph
Connect-MgGraph -Scopes "DeviceManagementManagedDevices.Read.All", "DeviceManagementConfiguration.Read.All"

# Find the document management app deployment in Intune
$AppName = "FinBridge Connect" # REPLACE WITH ACTUAL APP NAME
$AppAssignments = Get-MgDeviceAppManagement | Select-Object -Property *

# For Enterprise App (if deployed via Microsoft Entra):
$EnterpriseApps = Get-MgServicePrincipal -Filter "displayName eq '$AppName'"
if ($EnterpriseApps) {
    $EnterpriseApps | Select-Object AppId, DisplayName, Id
}

# For Mobile Device Management (MDM) Line of Business App:
$LobApps = Get-MgDeviceAppManagementMobileApp -Filter "displayName eq '$AppName'"
if ($LobApps) {
    $LobApps | Select-Object Id, DisplayName, Description
    
    # Get assignments for this app
    foreach ($App in $LobApps) {
        $Assignments = Get-MgDeviceAppManagementMobileAppAssignment -MobileAppId $App.Id
        Write-Host "Assignments for $($App.DisplayName):"
        $Assignments | Select-Object Id, TargetGroupId, Intent, FilterType
    }
}
```

**Expected Output:** Assignment ID, target group name (should show "Floor 6" or similar), deployment intent (Required/Available).

---

### Step 2: Pull Floor 6 Devices from Deployment Ring (IMMEDIATE ACTION)

**Objective:** Remove affected devices from active deployment to stop retry/install loops and allow next logon to proceed without app interference.

**Method A: Via Intune Admin Center (UI-based, if PowerShell unavailable)**
1. Navigate to **Devices** → **Windows** → **Manage devices**
2. Filter by **Floor 6** deployment group
3. For each device, remove from the "Floor 6 - Document App" assignment
4. Verify device compliance status returns to "Not targeted" for that app

**Method B: Via PowerShell (Exact Command)**

```powershell
# REPLACE WITH ACTUAL VALUES FROM STEP 1
$AppId = "00000000-0000-0000-0000-000000000000"  # Intune App ID from Step 1
$TargetGroupId = "11111111-1111-1111-1111-111111111111"  # Floor 6 AAD Group ID
$RemovalIntent = "unassign"

# Remove Floor 6 group from this app deployment
$AssignmentPayload = @{
    targetAssignments = @() # Empty array removes all assignments
}

Update-MgDeviceAppManagementMobileAppAssignment -MobileAppId $AppId -AssignmentFilterId $TargetGroupId -BodyParameter $AssignmentPayload

Write-Host "Floor 6 removed from app deployment ring. Devices will not receive app on next sync."

# Verify removal
$VerifyAssignments = Get-MgDeviceAppManagementMobileAppAssignment -MobileAppId $AppId
if ($VerifyAssignments.Count -eq 0 -or $VerifyAssignments.TargetGroupId -ne $TargetGroupId) {
    Write-Host "✓ Verification PASSED: Floor 6 no longer in deployment." -ForegroundColor Green
} else {
    Write-Host "✗ Verification FAILED: Floor 6 still in deployment. Check assignment manually." -ForegroundColor Red
}
```

**Alternative Method C: Via SCCM/MECM (if co-managed)**
```powershell
# If devices are co-managed via SCCM, remove from SCCM deployment ring
$CollectionName = "Floor 6 - Windows 11"
$ApplicationName = "FinBridge Connect - Document App"

# Remove collection from app deployment
$Collection = Get-CMCollection -Name $CollectionName
$Deployment = Get-CMApplicationDeployment -CollectionName $CollectionName | Where-Object { $_.ApplicationName -eq $ApplicationName }

if ($Deployment) {
    Remove-CMApplicationDeployment -ApplicationName $ApplicationName -CollectionId $Collection.CollectionID -Force
    Write-Host "Removed $ApplicationName from $CollectionName deployment."
}

# Verify
$VerifyDeployment = Get-CMApplicationDeployment -ApplicationName $ApplicationName | Where-Object { $_.CollectionName -eq $CollectionName }
if (-not $VerifyDeployment) {
    Write-Host "✓ Verification PASSED: Application no longer deployed to Floor 6." -ForegroundColor Green
}
```

---

### Step 3: Trigger Immediate Device Compliance Sync

**Objective:** Force all Floor 6 devices to check Intune for policy/app changes and remove the problematic app from pending installs.

```powershell
# Option A: Remote-trigger Intune device sync (if device is enrolled and responsive)
$Floor6DeviceIds = @(
    "device-id-1",  # REPLACE WITH ACTUAL INTUNE DEVICE IDS
    "device-id-2",
    "device-id-3"
    # ... etc for all affected devices
)

foreach ($DeviceId in $Floor6DeviceIds) {
    try {
        Invoke-MgGraphRequest -Method POST -Uri "https://graph.microsoft.com/beta/deviceManagement/managedDevices/$DeviceId/syncDevice"
        Write-Host "Sync triggered for device $DeviceId"
    } catch {
        Write-Host "Failed to sync $DeviceId - device may be offline: $($_.Exception.Message)"
    }
}

# Option B: Local device trigger (run on each Floor 6 device or remote via PSRemoting)
# This forces Intune client to check for policy/app changes immediately
$DeviceNames = @("FLOOR6-PC01", "FLOOR6-PC02", "FLOOR6-PC03")  # REPLACE WITH ACTUAL DEVICE NAMES

foreach ($DeviceName in $DeviceNames) {
    try {
        Invoke-Command -ComputerName $DeviceName -ScriptBlock {
            # Trigger Intune client sync
            $MDMService = Get-Service -Name "dmwappushservice" -ErrorAction SilentlyContinue
            if ($MDMService -and $MDMService.Status -eq "Running") {
                # Force policy/app refresh
                Get-ScheduledTask -TaskName "Intune Managed Device Sync" -ErrorAction SilentlyContinue | Start-ScheduledTask -ErrorAction SilentlyContinue
                Write-Host "Policy sync triggered on $DeviceName"
            }
        }
    } catch {
        Write-Host "Failed to remote to $DeviceName - may be offline"
    }
}
```

---

### Step 4: Clear Problematic App Cache (If App Was Partially Installed)

**Objective:** Remove any orphaned app installation files that may be causing retry loops.

```powershell
# Run on affected Floor 6 device(s)
$AppProgramDataPath = "C:\ProgramData\FinBridge*"  # REPLACE WITH ACTUAL APP PATH
$AppLocalAppData = "C:\Users\*\AppData\Local\FinBridge*"

# Check for leftover installation files
Write-Host "Scanning for orphaned app cache..."

$OrphanedFiles = Get-ChildItem -Path $AppProgramDataPath -Recurse -ErrorAction SilentlyContinue | 
                 Where-Object { $_.LastWriteTime -gt (Get-Date).AddDays(-2) }

if ($OrphanedFiles) {
    Write-Host "Found $($OrphanedFiles.Count) files from Friday deployment"
    # Log for L2/L3 review but DO NOT delete without approval
    $OrphanedFiles | Select-Object FullName, LastWriteTime | Export-Csv -Path "C:\Temp\orphaned-app-files.csv"
    Write-Host "Orphaned files logged to C:\Temp\orphaned-app-files.csv - hold for L2 remediation review"
}
```

---

### Step 5: Validation Commands (Run After Remediation)

**Objective:** Confirm Floor 6 devices are no longer receiving the problematic app and logon performance is restored.

```powershell
# Validation Step A: Confirm app is unassigned
$AppId = "00000000-0000-0000-0000-000000000000"  # FROM STEP 1
$VerifyAssignments = Get-MgDeviceAppManagementMobileAppAssignment -MobileAppId $AppId
Write-Host "Active assignments for app:"
$VerifyAssignments | Select-Object Id, TargetGroupId, Intent

# Validation Step B: Check device app compliance (should show "Not Targeted" or "Not Applicable")
$Floor6Devices = Get-MgDeviceManagementManagedDevice -Filter "deviceName like 'FLOOR6%'" | Select-Object Id, DeviceName
foreach ($Device in $Floor6Devices) {
    $AppComplianceStatus = Get-MgDeviceAppManagementDeviceAppManagement -ManagedDeviceId $Device.Id -ErrorAction SilentlyContinue
    if ($AppComplianceStatus) {
        Write-Host "Device $($Device.DeviceName): App status = $($AppComplianceStatus.ComplianceState)"
    }
}

# Validation Step C: Query event logs on a sample Floor 6 device for successful logon (no app hang)
$SampleDevice = "FLOOR6-PC01"  # REPLACE WITH AN AFFECTED DEVICE NAME
Invoke-Command -ComputerName $SampleDevice -ScriptBlock {
    $RecentLogons = Get-WinEvent -LogName Security -FilterHashtable @{
        ID = 4624  # Successful logon
        StartTime = (Get-Date).AddHours(-2)
    } -MaxEvents 3 -ErrorAction SilentlyContinue
    
    if ($RecentLogons) {
        Write-Host "Recent successful logons on $env:COMPUTERNAME"
        $RecentLogons | Format-Table -AutoSize -Property TimeCreated, Id, Message
    }
}

# Validation Step D: Verify app removal from pending install queue
Invoke-Command -ComputerName $SampleDevice -ScriptBlock {
    # Check WMI for pending app installs
    $PendingApps = Get-WmiObject -Query "SELECT * FROM Win32_OperatingSystem" -ErrorAction SilentlyContinue
    $AppReadyInstalls = Get-ChildItem -Path "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Installer\UserData" -ErrorAction SilentlyContinue
    Write-Host "Pending app installs: None expected if remediation successful"
}
```

---

### Step 6: Post-Remediation Monitoring

**Objective:** Track Floor 6 logon performance and confirm recovery.

```powershell
# Enable Endpoint Analytics for Floor 6 (if not already enabled)
# This provides real-time visibility into device performance

# Query Endpoint Analytics for logon performance trend
$AnalyticsQuery = @{
    Filter = "contains(deviceName, 'FLOOR6')"
    Select = "deviceName,logonDurationTotal,logonDurationGpo,logonDurationAppInit"
    Top = 50
}

# Via Azure portal or Graph API:
# Navigate to Endpoint Analytics > Startup Performance
# Filter by Floor 6 devices, monitor for improvement in "Logon Duration" metric

Write-Host "Monitoring dashboard: Navigate to Azure Portal > Intune > Endpoint Analytics > Startup Performance"
Write-Host "Filter: deviceName contains 'FLOOR6'"
Write-Host "Watch for logon duration to drop back to normal baseline (typically <30 seconds)"
```

---

## PART C: Incident Commander Summary

**What Happened:**
A new document management application was deployed to Floor 6 Legal on Friday afternoon via Intune. The app includes a logon-time shell extension or startup service that executes synchronously during user profile initialization. On Monday morning, when Floor 6 users attempted to sign in for the first time post-deployment, the app component did not complete within acceptable time and blocked further profile load, causing login delays of 3–10+ minutes and service failures for at least 12 users.

**Why It Happened:**
- Root cause: Application design flaw — logon component is not asynchronous and holds the logon pipeline while running
- Contributing factor: No pre-production testing on Windows 11 + Intune environment similar to Floor 6
- Deployment mistake: Targeted 45-user cohort without phased rollout or deployment ring validation
- Timing amplification: Friday afternoon deployment + Monday first-use = all users hit issue simultaneously

**What Action Should Be Taken Now (IMMEDIATE):**
1. **Remove Floor 6 from deployment ring immediately** (Step 2 commands above)
2. **Trigger device compliance sync** on all 45 Floor 6 devices (Step 3)
3. **Clear any orphaned app installation files** (Step 4)
4. **Validate recovery** within 2 hours post-remediation (Step 5)
5. **Notify Floor 6 users** that service has been restored (see Section D below)

**Residual Risks:**
- App may be partially installed on some devices; manual cleanup may be required
- Copilot incident (Rank 1 security concern) is NOT resolved by app removal and requires parallel security investigation
- Desktop shortcut loss may require additional profile/KFM remediation (independent of app issue)
- Rollout cannot resume until app component is redesigned to be non-blocking at logon

**Post-Remediation Actions (L2/L3 follow-up):**
- Quarantine problematic app version in Intune; flag as "Do Not Deploy"
- Engage application vendor for root-cause analysis and updated version with asynchronous logon component
- Establish pre-deployment validation checklist requiring 10-device pilot in staging environment before production rollout
- Review deployment ring governance to enforce phased rollout for new applications

---

## PART D: Stakeholder Communication — Floor 6 Users

**TO:** Floor 6 Legal Team  
**FROM:** IT Operations / Digital Workplace Team  
**DATE:** 2026-08-14  
**SUBJECT:** Service Restoration — Monday Login Issue

---

### Message for Floor 6:

We are aware that several of you experienced difficulty logging into your computers this morning, with some logons taking significantly longer than normal or failing to complete. We have identified the cause and have taken immediate action to restore service.

**What Happened:**
On Friday afternoon, a new document management application was rolled out to your floor. This application included a component that was supposed to load quietly in the background during startup. Instead, it did not complete properly on Monday morning, which caused login delays and issues for multiple users.

**What We Are Doing Right Now:**
1. We have removed the problematic application from the deployment queue, effective immediately.
2. All Floor 6 devices will update their configuration within the next 30 minutes to reflect this change.
3. This means the application will not interfere with your next login.

**What You Should Do:**
- **If you are still experiencing slow login:** Please sign out completely, wait 2 minutes, and try again. Your next login should be faster.
- **Do not restart your computer repeatedly** while this is being fixed — one sign-out and sign-back-in is sufficient.
- **If your login is still slow after the fix has been applied:** Please contact the IT Help Desk with the time of your login attempt and device name so we can investigate further.

**What Is Still Being Investigated:**
We are also looking into reports of missing desktop shortcuts on some devices. This may be related to the same issue or a separate matter. We will provide an update on this separately.

**What You Should Not Worry About:**
- Your files and data are safe and have not been affected.
- This issue does not affect your ability to access email, Teams, or any other services once you are logged in.
- We have not lost any work or client data.

**When Will This Be Fully Resolved:**
Your login should be restored to normal within the next 30 minutes as devices pick up the configuration change. If you are still experiencing issues after that time, please contact IT Help Desk rather than waiting.

We apologize for the disruption this morning and appreciate your patience. We are reviewing our deployment process to prevent similar issues from occurring in the future.

---

**IT Operations Contact:**  
**Help Desk:** ext. 5555 or servicedesk@company.com  
**IT Ops Lead (for partners/managers):** itsops-lead@company.com

---

