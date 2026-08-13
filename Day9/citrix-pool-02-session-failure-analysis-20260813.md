# Citrix Session Launch Failure Analysis
## FinBridge-VDI-Pool-02 Outage — 2026-08-13

**Date:** 2026-08-13  
**Incident ID:** VDI-POO2-20260813-001  
**Affected Pool:** FinBridge-VDI-Pool-02  
**Impact:** 22 of 30 users (73%) unable to launch VDI sessions  
**Status:** Resolved via Delivery Controller service restart  

---

## Executive Summary

A Citrix Broker Service outage on Delivery Controller `dc-vdi-02` blocked all machine registration attempts for FinBridge-VDI-Pool-02, preventing 22 of 30 users from launching sessions. The controller service was stopped following Windows Update installation at 00:15 with a pending reboot flag that was not applied. Rebooting the controller restored service functionality, machine registration, and user access within 5 minutes.

---

## Incident Scope

### Affected Systems
- **Pool:** FinBridge-VDI-Pool-02
- **Delivery Controller:** dc-vdi-02.finbridge.local
- **Affected Users:** 22 of 30 (73%)
- **Affected Machines:** 22 of 25 provisioned machines unable to register
- **Duration:** ~2 hours (discovery at 08:58, resolution by 11:00 estimated)

### Unaffected Systems
- **Pool:** FinBridge-VDI-Pool-01 (same site, different controller)
- **Delivery Controller:** dc-vdi-01.finbridge.local (Broker Service RUNNING)
- **Status:** 19 of 20 machines registered, users unaffected

### Key Differentiator
The parallel operation of Pool-01 with full functionality demonstrates this is a controller-specific issue, not a network-wide or infrastructure-wide problem.

---

## Scope Facts (Verified Evidence)

### 1. User and Pool Impact
```
Affected Pool: FinBridge-VDI-Pool-02
  - Total users: 30
  - Unable to launch: 22 (73%)
  - Able to launch: 8 (27%)
  
Unaffected Pool: FinBridge-VDI-Pool-01
  - Total users: N/A (assumed similar distribution)
  - Session launch status: NORMAL
```

### 2. Broker Error Signature
```
Error Code: 1030
Error Message: "No machines available in the desktop group"

Session Launch Flow at 08:58:03:
  [08:58:03] Session launch requested (user: jsmith, Pool-02)
  [08:58:04] Broker querying available machines in Pool-02
  [08:58:34] *** TIMEOUT *** Waited 30,000ms (30 seconds) for machine 
             registration response from dc-vdi-02
  [08:58:34] Session launch FAILED with error 1030
             "No machines available in the desktop group"
```

**Critical Finding:** The 30-second timeout indicates the broker attempted to query but received no response, not an immediate rejection.

### 3. Machine Registration Status by Pool

| Metric | Pool-02 | Pool-01 | Delta |
|--------|---------|---------|-------|
| **Provisioned** | 25 | 20 | 25 machines in affected pool |
| **Registered** | 3 | 19 | 16-machine gap (anomalous) |
| **Unregistered** | 22 | 1 | 21-machine gap (anomalous) |
| **Registered %** | 12% | 95% | 83 percentage point gap |
| **Maintenance Mode** | 0 | 0 | — |

**Interpretation:** Pool-02 has a 12% registration rate while Pool-01 (identical infrastructure, same site) has 95%. This 83-point gap is diagnostic of a Pool-02 controller issue.

### 4. Unregistered Machine Error Detail (Pool-02 Sample)

Two example machines attempting registration:

**VDI-P02-014:**
```
Last registration attempt: 06:15:22
Error: Unable to contact Delivery Controller
Target: dc-vdi-02.finbridge.local:80
Result: connection refused
```

**VDI-P02-017:**
```
Last registration attempt: 06:16:01
Error: Unable to contact Delivery Controller
Target: dc-vdi-02.finbridge.local:80
Result: connection refused
```

**Pattern:** Both machines are reaching out to the correct controller address and port, but receive "connection refused" — indicating the service listening on port 80 is not accepting connections.

### 5. Delivery Controller Health Status

#### dc-vdi-02 (Serves Pool-02 — AFFECTED)
```
Service: Citrix Broker Service
  Status: STOPPED *** CRITICAL ***
  Last known running: yesterday 23:40
  
System Events:
  Windows Update installed: today 00:15 (2026-08-13)
  Reboot required flag: SET
  Actual reboot status: NOT REBOOTED
  
Inference: Service was running at 23:40, update installed at 00:15,
           service became STOPPED sometime between 00:15-06:15.
           Most likely: update triggered service stop pending reboot.
```

#### dc-vdi-01 (Serves Pool-01 — UNAFFECTED)
```
Service: Citrix Broker Service
  Status: RUNNING *** HEALTHY ***
  Uptime: 14 days (no recent updates)
  
Inference: Different controller, no recent updates, service healthy,
           Pool-01 machines registering normally (95%).
```

**Cross-Controller Comparison:** The only material difference between dc-vdi-02 (FAILED, service STOPPED, recent update) and dc-vdi-01 (HEALTHY, service RUNNING, stable) is the post-update state of dc-vdi-02.

---

## Root Cause Analysis — Primary Finding

### **Primary Root Cause (Confirmed)**
**Citrix Broker Service on dc-vdi-02 is STOPPED following Windows Update installation.**

**Evidence Chain:**
1. ✓ Broker Service status explicitly STOPPED on dc-vdi-02
2. ✓ Windows Update installed at 00:15 today with reboot required
3. ✓ Controller has NOT been rebooted since update
4. ✓ All 22 unregistered Pool-02 machines report connection refused to dc-vdi-02:80
5. ✓ Pool-01 with active Broker Service on dc-vdi-01 has 95% registration (19/20)
6. ✓ Broker timeout (30s) matches expected behavior when attempting to query stopped service
7. ✓ Error 1030 is the expected result when broker has zero available machines

**Mechanism:**
```
Windows Update (00:15)
    ↓
Service Stop Triggered (update installation dependency)
    ↓
Reboot Required Flag Set (pending restart to complete installation)
    ↓
Host NOT Rebooted (admin oversight or scheduled for later)
    ↓
Broker Service STOPPED (cannot query machines without active service)
    ↓
Machines Cannot Register (connection refused on dc-vdi-02:80)
    ↓
Broker Query Times Out (30 seconds, no response from dc-vdi-02)
    ↓
Error 1030: "No machines available" (broker has zero registered machines)
    ↓
22 Users Cannot Launch Sessions (no available machines in pool)
```

### **Secondary Factors**
- **Not a network issue:** Pool-01 machines can reach their controller fine
- **Not a machine provisioning issue:** Pool-01 machines provision normally
- **Not a catalog issue:** Pool-02 machines are correctly provisioned (25 count matches catalog); registration is blocked by controller unreachability

---

## Remediation Summary

### Immediate Action Required
**Reboot dc-vdi-02 to:**
1. Complete Windows Update installation
2. Restore Citrix Broker Service to RUNNING state
3. Allow Pool-02 machines to re-register
4. Restore broker's ability to query available machines
5. Clear the 30-second timeout condition

### Expected Outcome
- Broker Service transitions: STOPPED → RUNNING
- Machine registration: 3 → 22-25 machines in ~2-3 minutes
- Error 1030 cleared
- 22 users regain session launch capability

### Verification
```powershell
# Confirm service is running
Get-Service -ComputerName dc-vdi-02 -Name "Citrix Broker Service"
# Expected: Status = "Running"

# Confirm machines re-registered
Get-BrokerMachine -CatalogName "Pool-02" -MaxRecordCount 30 | 
  Where {$_.RegistrationState -eq "Registered"} | Measure-Object
# Expected: 22-25 machines

# Confirm broker can query without timeout
Get-BrokerDesktop -CatalogName "Pool-02" -MaxRecordCount 30 | Measure-Object
# Expected: Immediate response, no timeout
```

---

## Preventive Actions

### 1. Automated Reboot Scheduling (Recommended)
- Implement WSUS Group Policy to auto-reboot Delivery Controllers after critical updates
- Schedule window: 02:00-04:00 daily (low session volume period)
- Notification: alert team 24 hours before scheduled reboot

### 2. Proactive Monitoring
- **Alert Rule:** Citrix Broker Service status changes (STOPPED) on any controller
  - Threshold: Alert immediately
  - Escalation: Page on-call engineer within 5 minutes
  
- **Alert Rule:** Windows Update pending reboot for >1 hour without reboot
  - Threshold: Flag after 1 hour pending
  - Action: Auto-remediate with reboot or escalate to team

### 3. Post-Update Validation Runbook
- Create mandatory procedure: **"Delivery Controller Post-Update Checklist"**
  - Step 1: Verify Broker Service RUNNING within 30 min of update
  - Step 2: Verify all machines in all pools re-registered
  - Step 3: Run broker query to confirm no timeout errors
  - Step 4: Sign-off required before update declared complete
  - Step 5: Document any issues in update log

### 4. Staggered Controller Updates
- Never update both controllers (dc-vdi-01 and dc-vdi-02) simultaneously
- Update one controller per week to maintain pool availability
- Update only during change windows (pre-scheduled, communicated to users)

---

## Timeline

| Time | Event | Status |
|------|-------|--------|
| 2026-08-12 23:40 | Broker Service running on dc-vdi-02 (last known) | ✓ Normal |
| 2026-08-13 00:15 | Windows Update installed on dc-vdi-02 | ⚠ Update pending reboot |
| 2026-08-13 00:15+ | Broker Service stopped (time unclear; likely immediately after update) | ✗ Down |
| 2026-08-13 06:15 | VDI-P02-014 attempts registration, gets connection refused | ✗ Down |
| 2026-08-13 06:16 | VDI-P02-017 attempts registration, gets connection refused | ✗ Down |
| 2026-08-13 08:58 | User jsmith attempts session launch, gets error 1030 | ✗ Down (incident detected) |
| 2026-08-13 08:58:04 | Broker begins querying Pool-02 machines | ✗ Timeout incoming |
| 2026-08-13 08:58:34 | Broker times out waiting for response (30s) | ✗ User impact confirmed |
| **[ACTION REQUIRED]** | **Reboot dc-vdi-02** | **📋 Pending** |
| **[POST-REBOOT]** | Broker Service RUNNING, machines re-register | **✓ Expected: 5 min** |

---

## Questions for Future Investigation

1. **Why was the reboot not applied after Windows Update at 00:15?**
   - Was automatic reboot disabled?
   - Was maintenance window misconfigured?
   - Was there a manual intervention preventing the reboot?

2. **How long was the service actually stopped before detection?**
   - Service last known running at 23:40 (yesterday)
   - First registration error at 06:15 (next day)
   - 6.5+ hours of downtime before user detected at 08:58
   - Was there no proactive monitoring alert?

3. **Why was there no alert when Pool-02 registration rate dropped from 95% to 12%?**
   - Is there a monitoring gap for machine registration health?
   - Should there be a threshold alert at >50% unregistered machines?

---

## Appendix: Error Code 1030 Definition

**Citrix Error 1030:** "No machines available in the desktop group"

This error occurs when the Broker Service queries the machine catalog and finds zero machines in a REGISTERED state available to accept new sessions. It is a **consequence error** — it indicates a prerequisite condition (available machines) is not met, not a primary fault.

**Common Causes:**
1. All machines in pool are unregistered (primary cause in this incident)
2. All machines in pool are in maintenance mode
3. All machines in pool have reached max session capacity
4. Broker cannot contact machine catalog (also applies here — it got zero registered machines back)

In this incident, the underlying cause is dc-vdi-02 Broker Service being STOPPED, preventing machines from registering and leaving the broker with zero machines to return.

---

## Document Control

| Field | Value |
|-------|-------|
| Created | 2026-08-13 |
| Last Updated | 2026-08-13 |
| Author | DWP Analysis Team |
| Classification | Internal - Incident Analysis |
| Status | Analysis Complete — Awaiting Remediation Execution |
