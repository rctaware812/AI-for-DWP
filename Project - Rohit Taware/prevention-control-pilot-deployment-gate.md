# Prevention Control Recommendation — Floor 6 Login Performance Incident

**Recommendation Date:** 2026-08-14  
**Incident:** Document management app logon-time component blocking login  
**Recommended By:** Senior Digital Workplace Engineer (L3)

---

## Prevention Control

### Name
**Mandatory Pilot Deployment Ring: 5-Device, 4-Hour Baseline Gate**

---

### Purpose
Prevent application deployments to production cohorts (>10 users) without validating that the application does not block or significantly delay Windows logon on at least 5 representative production devices.

**Problem Prevented:** Deployment of applications with synchronous logon-time components, hanging services, or resource-intensive startup behaviors that impact user login performance at scale.

---

### Implementation

#### Definition
**Pilot Deployment Ring** = A required, non-negotiable intermediate deployment stage for all new applications deploying to >10 users.

**Scope:**
- Applies to: All line-of-business (LOB) applications deployed via Intune, SCCM, or Microsoft 365 admin center
- Exception: Only security patches or critical updates to existing applications (already in production) may skip this stage
- No exceptions for applications deploying to >10 users for the first time

#### Step-by-Step Process

**Step 1: Create Ring-1 Deployment Group in Azure AD**
- Group name: `APP-Pilot-{AppName}-{YYYYMMDD}` (e.g., `APP-Pilot-FinBridgeConnect-20260814`)
- Membership: 5 representative test devices from production environment matching target cohort configuration
- For Floor 6 app: Select 5 Windows 11 + Intune devices from actual Floor 6 (not staging)
- Approval: DWP Engineer + Application Owner sign-off on device list

**Step 2: Deploy to Ring 1 Only**
- In Intune: Assign application to `APP-Pilot-{AppName}-{YYYYMMDD}` group only
- Set assignment intent: **"Required"** (same as production will be)
- DO NOT assign to production group yet
- Deployment time: Friday 14:00 (afternoon, during work hours when test users are present)

**Step 3: Run 4-Hour Observation Window**
- **Observation period:** 14:00–18:00 (4 hours minimum, same day)
- **Who observes:** DWP Engineer assigned to pilot
- **Monitoring method:** 
  - Have all 5 test users sign out and sign back in during observation window
  - Measure logon time for each device: baseline (before app) vs. post-app (after install)
  - Monitor Event Viewer on all 5 devices for errors during logon
  - Monitor Resource Monitor for hung processes or excessive resource usage

**Step 4: Baseline Validation Gate (PASS/FAIL)**

**Pilot passes if AND ONLY IF:**
- ✅ **Logon Time:** All 5 devices logon in <30 seconds OR increase <2 seconds from baseline
  - Baseline = logon time on similar device without app
  - Measurement: Start (user enters password) to End (desktop responsive)
  - Acceptable: If all 5 devices show <30 sec, pilot passes
  - Failure: If ANY device shows >60 sec, pilot fails → escalate to vendor

- ✅ **Zero Critical Errors:** Event Viewer (Application and System logs) shows zero critical or error-level events related to application during 4-hour window
  - Acceptable: Informational or warning messages
  - Failure: Any "Timeout," "Service Unavailable," "Logon Hang" errors → pilot fails

- ✅ **Responsiveness:** Desktop and core applications (Outlook, Teams) launch and respond within 10 seconds of logon completion
  - Acceptable: Apps start normally without delay
  - Failure: Apps hang or are non-responsive post-logon → pilot fails

**Step 5: Document Gate Decision**
- Create document: `Pilot-Validation-Report-{AppName}-{Date}.md` 
- Include:
  - [ ] All 5 device names and logon times (all <30 sec? YES / NO)
  - [ ] Event log screenshots (zero errors? YES / NO)
  - [ ] Test user sign-off (worked as expected? YES / NO)
  - [ ] DWP Engineer approval signature and timestamp
- File location: `Z:\IT\ApplicationPackaging\PilotValidation\` (shared auditable location)

**Step 6: Gate Decision — Proceed or Halt**

**IF PILOT PASSES:**
- Proceed to Ring 2 (50-user pilot, next business day)
- Remove `APP-Pilot-{AppName}` group
- Create `APP-Ring2-{AppName}` group with 50 users
- Assign app to Ring 2 group
- Wait 24 hours for Ring 2 to report (or pass if no issues)
- Only then proceed to full production deployment (Ring 3)

**IF PILOT FAILS:**
- **HALT all production deployment immediately**
- Escalate to Application Packaging + Vendor
- Vendor provides root-cause analysis and updated version
- Require vendor to provide technical specification addressing failure reason
- Reschedule pilot for updated version only after vendor confirmation
- DO NOT proceed to production until new pilot passes all gates

---

### Success Criteria

**Measurable, Auditable Success:**

| Criterion | Pass | Fail | Verification |
|-----------|------|------|--------------|
| **Logon Time Baseline** | All 5 pilot devices: logon <30 sec OR increase <2 sec from baseline | Any device logon >60 sec | Event Viewer + manual time measurement on each device |
| **Error-Free Logon** | Zero critical/error events in Application/System logs during 4-hour window | Any logon-related error events present | Event Viewer screenshot (exported to pilot report) |
| **Application Responsiveness** | Outlook, Teams respond within 10 sec of logon | Apps hang or non-responsive | User report in pilot validation document |
| **Gate Documentation Complete** | Pilot-Validation-Report signed and filed with all criteria checked | Report missing, unsigned, or incomplete | Audit file location `Z:\IT\ApplicationPackaging\PilotValidation\` |
| **No Bypass** | Pilot ring deployment completed for 100% of applications to >10 users | Ring 1 skipped OR full production deployment without pilot gate approval | Intune deployment history audit |

**Audit Verification (Quarterly):**
- Query Intune deployment history: Filter for applications deploying to >10 users
- Check: Does each deployment have documented Ring 1 (pilot) stage with >4-hour observation period?
- Required artifacts: Pilot-Validation-Report file with pass/fail gate decision
- Compliance target: 100% of new deployments must have completed pilot gate

---

### Control Owner

- **Primary:** DWP Engineering (L3) — ensures pilot gate runs and decision is enforced
- **Secondary:** Application Packaging — provides pilot test plan and device list
- **Approval Authority:** IT Operations Manager — approves escalation if pilot fails

---

### Why It Would Have Prevented This Incident

#### The Specific Prevention Chain

**Friday, 14:00 — Pilot Deployment Would Have Occurred**
- Instead of deploying FinBridge Connect to all 45 Floor 6 users, app would deploy ONLY to 5 pilot test devices (e.g., FLOOR6-PC01, FLOOR6-PC02, FLOOR6-PC03, FLOOR6-PC04, FLOOR6-PC05)
- Test devices are actual Windows 11 Intune production devices (not staging)

**Friday, 14:15 — Pilot Test Users Sign In**
- DWP Engineer asks the 5 test users to sign out and sign back in
- First test user (FLOOR6-PC01) enters credentials, presses Enter
- **Logon hangs for 5+ minutes** — user sees "Loading..." screen
- Engineer notices delay immediately and checks Event Viewer
- **Event log shows:** "FinBridge License Service timeout" errors

**Friday, 14:30 — Pilot FAILS Gate (4-hour window, 15 minutes in)**
- Logon time: 5+ minutes (FAIL — exceeds 30-second baseline)
- Event log: Critical timeout errors (FAIL — non-zero errors detected)
- Decision: **HALT production deployment**

**Friday, 14:45 — Escalation**
- DWP Engineer escalates to Application Packaging + vendor
- Vendor notified: "Application causes 5-minute logon delay; cannot deploy to 45 users"
- Floor 6 deployment **cancelled**, not scheduled to proceed to Ring 2

**Monday, 09:00 — Incident Prevention**
- FinBridge Connect was never deployed to production
- Floor 6 users log in normally
- **No Monday morning incident**

#### What Would Have Happened Without This Control

- Deployment on Friday afternoon to all 45 users → Issues manifest Monday morning at scale → 450+ lost staff-hours → Partner impact

#### What Happens With This Control

- Deployment on Friday afternoon to 5 pilot users → Issues caught within 4 hours → Escalate to vendor → Deployment cancelled before production impact → No Monday morning incident

---

### Enforcement Mechanism

**How to Ensure Control Is Followed:**

1. **Intune Governance:**
   - Set policy: Applications with scope ">10 users" cannot be assigned to production groups directly
   - Require assignment to pilot group first
   - Technical block: Use Intune conditional access to require pilot group assignment approval before production group assignment allowed

2. **Quarterly Audit:**
   - Query Intune deployment history for all applications deployed in last 90 days
   - Filter: Scope >10 users
   - Verify: Each has documented pilot stage with validation report
   - Non-compliance: Escalate to IT Operations Manager

3. **Runbook Requirement:**
   - Add to application deployment runbook (mandatory reference)
   - L2/L3 must acknowledge pilot gate requirement before app is added to Intune
   - Signature: Application Owner + DWP Engineer sign pilot gate acknowledgment

---

### Implementation Timeline

- **Week 1:** Create Azure AD template groups (`APP-Pilot-*`, `APP-Ring2-*`, `APP-Ring3-*`)
- **Week 2:** Document pilot gate procedure and add to application deployment runbook
- **Week 3:** Train L2/L3 engineers and application packaging team on new process
- **Week 4:** Begin enforcement for all NEW applications deploying to >10 users
- **Ongoing:** Quarterly audit of deployment history for compliance

---

