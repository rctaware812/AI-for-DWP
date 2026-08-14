# Floor 6 Login Performance Issue — L3 Advanced Investigation & Remediation Handbook

**Version:** 1.0  
**Audience:** L3 Digital Workplace Engineers, Application Packaging Specialists, Intune Architects  
**Date:** 2026-08-14  
**Related Documents:** runbook-floor6-login-performance.md, incident-response-remediation-floor6.md

---

## Executive Summary for L3

A new document management app deployed to Floor 6 (45 Windows 11 Intune devices) on Friday includes a logon-time shell extension executing synchronously in user context. The component makes external service calls without timeout and blocks profile initialization. On Monday 09:14, 45 users attempted logon simultaneously, overwhelming the app service and causing 3–10+ minute login delays.

**Root Cause:** Synchronous logon component + no load-shedding in app service backend + 45-user simultaneous logon load

**Current Remediation Status:** Assignment removed from Intune; device sync in progress

**L3 Responsibilities:**
- Confirm app removal across all devices
- Investigate any residual installation state corruption
- Coordinate vendor redesign of logon component
- Establish deployment governance to prevent recurrence
- Handle edge cases (devices refusing uninstall, profile corruption, etc.)

---

## Deep Technical Investigation

### Component Analysis

**What to look for on Floor 6 devices:**

1. **Registry Startup Entries**
   ```powershell
   # Find app logon components
   $RegPaths = @(
       "HKLM:\Software\Microsoft\Windows\CurrentVersion\Run",
       "HKLM:\Software\Wow6432Node\Microsoft\Windows\CurrentVersion\Run",
       "HKCU:\Software\Microsoft\Windows\CurrentVersion\Run"
   )
   
   foreach ($Path in $RegPaths) {
       if (Test-Path $Path) {
           Get-ItemProperty -Path $Path | 
               Where-Object { $_ -match "FinBridge|Document" } | 
               Select-Object PSChildName, @{N="Path"; E={$_."(Default)"}}
       }
   }
   ```

2. **Shell Extensions**
   ```powershell
   # Check for ContextMenu or other shell extensions
   Get-ChildItem -Path "HKLM:\Software\Classes\*\shellex" -Recurse -ErrorAction SilentlyContinue | 
       Where-Object { $_ -match "FinBridge" }
   ```

3. **Windows Services**
   ```powershell
   # Identify app-related services
   Get-Service | Where-Object { $_.DisplayName -match "FinBridge|Document" } | 
       Select-Object Name, DisplayName, Status, StartType
   ```

4. **Scheduled Tasks (Logon Trigger)**
   ```powershell
   # Find logon-triggered tasks
   Get-ScheduledTask | 
       Where-Object { $_.Triggers | Where-Object { $_.CimClass.CimClassName -eq "MSFT_TaskLogonTrigger" } } | 
       Where-Object { $_.TaskName -match "FinBridge" }
   ```

### Event Log Deep Dive

**Critical events to analyze:**

1. **Security Log — Logon Events**
   ```powershell
   # Event ID 4624 = successful logon, 4625 = failed
   # Note the logon time field and compare to baseline
   
   $LogonEvents = Get-WinEvent -LogName Security -FilterHashtable @{
       ID = 4624
       StartTime = (Get-Date).AddHours(-24)
   } -MaxEvents 100
   
   $LogonEvents | ForEach-Object {
       $TimeSpan = $_.Message | Select-String "Logon Time: (.*)"
       Write-Host $_.TimeCreated $TimeSpan
   }
   ```

2. **System Log — Profile Load Events**
   ```powershell
   # Events 1511, 1512, 1515 indicate profile load issues
   Get-WinEvent -LogName System -FilterHashtable @{
       ID = @(1511, 1512, 1515)
       StartTime = (Get-Date).AddHours(-24)
   } | Select-Object TimeCreated, ID, Message
   ```

3. **Application Log — App Component Errors**
   ```powershell
   # Search for app-specific errors during logon window
   $AppErrors = Get-WinEvent -LogName Application -FilterHashtable @{
       ProviderName = "FinBridge*"  # OR specific app provider
       Level = 2  # Error only
       StartTime = (Get-Date).AddHours(-24)
   }
   
   # Cross-reference with logon time to confirm correlation
   $AppErrors | Select-Object TimeCreated, Message
   ```

### Performance Metrics

**Baseline comparison (L3 analysis):**

```powershell
# Compare affected Floor 6 device with unaffected control (e.g., Floor 5)
# Query Endpoint Analytics or Intune via Graph API

# Logon Duration Metric (milliseconds)
$Floor6Logon = 600000  # 10 minutes (observed)
$Floor5Logon = 25000   # 25 seconds (expected baseline)
$AppOverhead = $Floor6Logon - $Floor5Logon  # 575 seconds = app component hang

Write-Host "App component added ~$([math]::Round($AppOverhead / 1000)) seconds to logon"
```

---

## Advanced Remediation Scenarios

### Scenario A: Device Shows "Installed" But App Removal Failed

**Problem:** Intune unassignment completed, but device still shows app as "Installed" in Intune console, and user reports login still slow.

**Diagnosis:**
1. Device received unassignment command but app installation cache is corrupted
2. Intune thinks app is still needed; device's app detection rule thinks app is gone
3. Mismatch causes retry loop

**L3 Resolution:**
```powershell
# Connect to affected device
$DeviceName = "FLOOR6-PC01"

Invoke-Command -ComputerName $DeviceName -ScriptBlock {
    # Step 1: Force uninstall via App Management API
    $AppGUID = "{12345678-1234-1234-1234-123456789012}"  # Get from app packaging docs
    
    # If app is MSI
    if (Test-Path "HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\$AppGUID") {
        msiexec /x $AppGUID /qn /norestart
        Write-Host "MSI uninstall initiated"
    }
    
    # Step 2: Remove Intune detection rules
    # Intune detection rules cached locally — remove to force re-evaluation
    Remove-Item -Path "C:\ProgramData\Intune\*FinBridge*" -Recurse -ErrorAction SilentlyContinue
    
    # Step 3: Trigger full device compliance reset
    Get-Service -Name "dmwappushservice" | Restart-Service -Force
    
    Write-Host "Device reset. Intune will re-evaluate app state on next sync."
}

# Step 4: Monitor Intune console — app status should change to "Not Installed" within 10 minutes
# If still shows "Installed" after 15 minutes, escalate to Intune vendor support
```

### Scenario B: App Partially Installed on Device; Uninstall Hangs

**Problem:** Intune commands to remove or uninstall app have no effect. Device still attempts logon and hangs.

**Diagnosis:**
1. Installer may be stuck in registry (MSI state corruption)
2. Service may still be running and preventing app files from being deleted
3. Scheduled task may be re-triggering install

**L3 Resolution:**
```powershell
$DeviceName = "FLOOR6-PC02"

Invoke-Command -ComputerName $DeviceName -ScriptBlock {
    # Step 1: Kill any app-related processes
    Get-Process -Name "*FinBridge*", "*Document*" -ErrorAction SilentlyContinue | Stop-Process -Force
    
    # Step 2: Disable app-related services
    Get-Service -Name "*FinBridge*", "*Document*" -ErrorAction SilentlyContinue | 
        ForEach-Object { Set-Service -Name $_.Name -StartupType Disabled }
    
    # Step 3: Remove orphaned registry entries
    # WARNING: Modify registry only if confirmed app GUID
    $AppGUID = "{12345678-1234-1234-1234-123456789012}"
    Remove-Item -Path "HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\$AppGUID" -ErrorAction SilentlyContinue
    
    # Step 4: Delete app installation directory
    Remove-Item -Path "C:\Program Files*\FinBridge*" -Recurse -Force -ErrorAction SilentlyContinue
    Remove-Item -Path "C:\ProgramData\FinBridge*" -Recurse -Force -ErrorAction SilentlyContinue
    
    # Step 5: Disable any logon-triggered tasks
    Get-ScheduledTask -TaskName "*FinBridge*" -ErrorAction SilentlyContinue | 
        Disable-ScheduledTask
    
    Write-Host "Manual cleanup complete. Trigger Intune sync to reset app compliance state."
}

# Step 6: Re-trigger Intune device sync and monitor
Invoke-MgGraphRequest -Method POST -Uri "https://graph.microsoft.com/beta/deviceManagement/managedDevices/$DeviceIntuneID/syncDevice"
```

### Scenario C: Multiple Devices Show Same Issue; Bulk Remediation Required

**Problem:** 10+ devices show partial app installation with logon hang. Manual remediation too slow.

**L3 Bulk Remediation:**
```powershell
# For 10–45 device cohort
$Floor6Devices = @("FLOOR6-PC01", "FLOOR6-PC02", "FLOOR6-PC03", "FLOOR6-PC04")  # List all 45

# Create remediation script to run on all devices
$RemediationScript = {
    # Kill app processes
    Get-Process -Name "*FinBridge*" -ErrorAction SilentlyContinue | Stop-Process -Force
    
    # Disable services
    Get-Service -Name "*FinBridge*" -ErrorAction SilentlyContinue | 
        ForEach-Object { Set-Service -Name $_.Name -StartupType Disabled }
    
    # Remove files
    Remove-Item -Path "C:\Program Files*\FinBridge*", "C:\ProgramData\FinBridge*" -Recurse -Force -ErrorAction SilentlyContinue
    
    # Restart Intune client
    Restart-Service -Name dmwappushservice
    
    return @{ Status = "Remediation Complete"; Timestamp = Get-Date }
}

# Execute remediation in parallel (5 devices at a time to avoid network saturation)
$Floor6Devices | ForEach-Object -ThrottleLimit 5 -Parallel {
    $Result = Invoke-Command -ComputerName $_ -ScriptBlock $using:RemediationScript
    Write-Host "Device $_ - $($Result.Status) at $($Result.Timestamp)"
}

Write-Host "Bulk remediation complete. Monitor Intune compliance status over next 15 minutes."
```

---

## Vendor Coordination & Root Cause Prevention

### Requirements for Re-Deployment

Before deploying any version of this app to Floor 6 or other cohorts:

1. **Vendor Must Provide:**
   - Technical specification: Logon component is **asynchronous** (does not block profile load)
   - Timeout: All external calls must timeout within 5 seconds maximum
   - Fallback logic: If service unavailable, skip feature and complete logon
   - Performance baseline: Logon duration increase must be <2 seconds even with app running

2. **FinBridge DWP Must Validate:**
   - 10-device pilot deployment (Windows 11 Intune environment, similar to Floor 6)
   - Baseline: Logon duration <30 seconds with app installed
   - Stress test: Simulate 45 simultaneous logons; confirm no degradation
   - Event log review: Zero logon-related errors for 48-hour observation period

3. **Deployment Governance:**
   - Deployment intent: "Available" (user-initiated) NOT "Required" (forced)
   - Deployment ring: 10-user pilot → 50-user ring → floor-wide (if pilot passes)
   - Rollback plan: Documented and tested before production deployment

### Vendor RCA Questionnaire (for escalation)

Send to application vendor:
```
1. Why does the logon component execute synchronously?
2. What external services/resources does the logon component require?
3. What happens if the external service is unreachable or slow?
4. Is there a timeout mechanism? If yes, what is the timeout value?
5. Can the logon component be disabled or made optional?
6. Is there an updated version with asynchronous logon support?
7. What is the estimated logon time impact (in milliseconds) on Windows 11?
8. Have you tested deployment to >40 users simultaneously?
```

---

## Prevention: Deployment Governance Update

**New Process to Implement:**

1. **Application Change Review Board (ACRB)**
   - All new app deployments to >20 users require ACRB approval
   - Review: logon impact, vendor testing, deployment ring plan

2. **Deployment Ring Mandatory Template**
   - Ring 1: L3 engineers only (5 devices, staging environment)
   - Ring 2: Pilot group (10–20 users, production)
   - Ring 3: Cohort expansion (50 users, if Ring 2 passes)
   - Ring 4: Production (entire floor/population, if Rings 2–3 pass)

3. **Pre-Deployment Validation Checklist**
   - [ ] Vendor spec sheet reviewed (logon impact, timeout behavior)
   - [ ] 10-device pilot baseline captured (Endpoint Analytics)
   - [ ] Performance test passed (logon <30 sec, zero errors for 48 hrs)
   - [ ] Deployment ring plan documented
   - [ ] Rollback procedure tested
   - [ ] L3 sign-off obtained

4. **Post-Deployment Monitoring (Mandatory)**
   - Endpoint Analytics logon duration metric — watch for >5 sec increase
   - Help Desk escalation routing — any login-related complaints → L2 → L3 within 30 min
   - Event log review — automated alerting on error patterns

---

## Key Metrics & Dashboards (L3 Ownership)

**Endpoint Analytics Dashboard to Monitor:**
- Logon Duration (floor-level comparison): Floor 6 vs. Floor 5 vs. baseline
- Device Compliance: App status per Floor 6 device (should show "Not Targeted" after remediation)
- App Installation Status Trends: "Pending" count should drop to zero

**Alert Thresholds to Set:**
- Logon duration >120 seconds on any device → Alert L3
- App installation retries >3 in 24 hours → Alert L3
- Help Desk login-related tickets >2 per hour from single floor → Alert L3

---

## Escalation to Intune/Microsoft Support

**Contact Microsoft if:**
- Graph API app-removal commands fail (investigate Intune backend issue)
- Device sync API is not working (investigate MDM service availability)
- App compliance state corruption persists after manual cleanup

**Required Info for Microsoft Support Ticket:**
- Intune Tenant ID
- App ID and affected devices list
- Timeline of app deployment and issue onset
- Event logs from sample device (System, Application, Security)
- Screenshots of Intune compliance status
- Results of manual remediation attempts

---

## Success Criteria for L3 Closure

✅ **Incident is RESOLVED when:**
1. All 45 Floor 6 devices show app status "Not Targeted" in Intune
2. No devices show "Pending Install" or "Installed" status for problematic app
3. Sample devices (5): Login time measured at <60 seconds
4. Endpoint Analytics: Floor 6 logon duration trend is downward
5. Help Desk: Zero new login-delay complaints from Floor 6 for >2 hours post-remediation
6. Event logs (System, Application): No app-related errors in past hour
7. Vendor has provided root-cause analysis and remediation plan

✅ **Prevention is IN PLACE when:**
1. ACRB has approved the new "Deployment Ring Mandatory" process
2. Vendor has committed to asynchronous logon component redesign
3. Pilot test schedule is booked for updated app version
4. Endpoint Analytics dashboard and alerts are configured

---

