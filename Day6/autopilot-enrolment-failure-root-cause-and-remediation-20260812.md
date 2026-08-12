# Autopilot Enrolment Failure Analysis and Confirmed Remediation

Author: DWP Analyst  
Date: 2026-08-12  
Platform: Windows 11 + Intune + Windows Autopilot

---

## 1) Incident Scope and Confirmed Facts

- EnrollmentState: Failed
- ErrorCode: 0x80180014
- ErrorDescription: The device is already enrolled in MDM.
- MDMEnrolled: Yes (previous enrolment from 2023-11-04)
- EnrolmentSource: Legacy manual MDM enrolment
- ProfilesApplied: 0 of 4
- LastError: 0x80070005 (Access denied)
- AzureADJoined: Yes
- IntuneP1License: Yes
- AutopilotLicense: Yes
- Network: All endpoints reachable, no proxy

---

## 2) Confirmed Root Cause

The device had an existing legacy manual MDM enrolment record (from 2023-11-04). This conflicted with the Autopilot-driven MDM enrolment flow, causing enrolment to fail with 0x80180014.

Error code confirmations from collected data:
- 0x80180014: Device already enrolled in MDM (explicitly stated in export).
- 0x80070005: Access denied (explicitly stated in export).

---

## 3) Exact Remediation Steps (Intune Admin Center + Device Actions)

Use the sequence below exactly to avoid re-creating stale object conflicts.

### Step A - Capture identifiers before cleanup
- Scope: Admin Center only
- Action:
	1. In Microsoft Intune admin center, open Devices -> All devices.
	2. Search and record Device name, Intune device ID, Serial number, and Azure AD device ID.
	3. In Devices -> Windows -> Windows enrollment -> Devices (Autopilot devices), search by serial and record the Autopilot object.
- Outcome: You can safely identify all stale and active records for the same hardware.

### Step B - Remove stale Intune managed device record(s)
- Scope: Admin Center only
- Action:
	1. Go to Devices -> All devices.
	2. Open the stale device record tied to the manual/legacy enrolment.
	3. Trigger Retire if the device is still actively managed by the stale channel.
	4. After retire completes (or if device is already orphaned), Delete the stale device record.
- Outcome: Removes old MDM channel state in Intune.

### Step C - Remove duplicate/stale Entra device object if present
- Scope: Admin Center only
- Action:
	1. Go to Microsoft Entra admin center -> Devices -> All devices.
	2. Find duplicates for the same serial/device identity.
	3. Keep the object required for the upcoming Autopilot flow and delete stale duplicate object(s) that map to the prior legacy enrolment.
- Outcome: Prevents identity conflicts between old manual enrolment and new Autopilot enrolment.

### Step D - Validate Autopilot registration still exists and is correctly assigned
- Scope: Admin Center only
- Action:
	1. In Intune admin center, open Devices -> Windows -> Windows enrollment -> Devices (Autopilot devices).
	2. Locate device by serial number.
	3. Confirm the device has the intended deployment profile assignment.
	4. Confirm intended user assignment (if user-driven mode is used).
- Outcome: Ensures the device will receive the correct Autopilot profile after reset/retry.

### Step E - Remove legacy enrolment artifacts on the endpoint
- Scope: Device access required (physical or remote with local admin rights)
- Action:
	1. On the device, open Settings -> Accounts -> Access work or school.
	2. Disconnect the old work/school connection that represents the legacy MDM enrolment.
	3. Reboot the device.
	4. Validate the old MDM enrolment artifacts are gone (old MDM certificates/tasks/registration traces no longer active).
- Outcome: Clears device-side remnants that can re-trigger already-enrolled state.

### Step F - Re-provision via clean Autopilot path
- Scope: Device access required (physical or remote hands)
- Action:
	1. Reset to OOBE state (Autopilot Reset or Fresh Start/Windows reset as approved by operational policy).
	2. Start OOBE and proceed through the assigned Autopilot deployment.
	3. Sign in with the intended user (for user-driven deployment).
- Outcome: Device re-enrols through the correct Autopilot MDM channel.

### Step G - Force first sync and confirm policy delivery
- Scope: Device access required (or admin center remote action if available)
- Action:
	1. After enrolment, trigger Sync from Intune admin center (device blade) and from the local device Company Portal/Settings sync path.
	2. Wait for compliance and configuration check-in cycle.
- Outcome: Drives immediate profile and compliance evaluation.

---

## 4) Correct Order of Operations

1. Admin Center only: Capture identifiers and map stale vs active objects.
2. Admin Center only: Remove stale Intune managed record(s).
3. Admin Center only: Remove duplicate/stale Entra device object(s), if present.
4. Admin Center only: Verify Autopilot registration and profile assignment by serial.
5. Device access required: Disconnect legacy work/school enrolment and reboot.
6. Device access required: Re-provision through OOBE Autopilot flow.
7. Device access required plus Admin Center only: Force sync and validate policy/configuration success.

---

## 5) Verification Checks After Remediation

Autopilot is considered successful only when all checks below are true:

- Enrolment status check:
	- Expected: EnrollmentState shows success in diagnostics.
	- Expected: no repeat of 0x80180014.

- MDM channel check:
	- Expected: only one active, current Intune MDM enrolment record for the device.
	- Expected: enrolment source corresponds to current Autopilot-managed flow, not legacy manual record.

- Policy application check:
	- Expected: profiles progress from 0 of 4 to all targeted profiles applied successfully.
	- Expected: no persistent 0x80070005 during profile application.

- Admin center health check:
	- Expected in Intune device blade: recent check-in, compliant/expected state trend, assigned profiles show success.

- Identity and service prerequisites re-check:
	- Expected: Azure AD joined remains Yes.
	- Expected: Intune and Autopilot licensing remain valid.
	- Expected: endpoint connectivity remains healthy.

---

## 6) Preventive Action for Estate-Wide Recurrence

Implement a pre-Autopilot legacy enrolment gate in the device intake/provisioning process.

Required control:
- Before assigning an Autopilot profile to any reused device, run a mandatory stale-enrolment screening checklist:
	1. Check for existing Intune managed record by serial/device ID.
	2. Check for duplicate/stale Entra device objects.
	3. Confirm no legacy manual MDM enrolment remains on-device.
	4. Only then approve device for Autopilot reprovisioning.

Recommended implementation detail:
- Create an operations runbook and service desk checklist called Pre-Autopilot Legacy Enrolment Clearance.
- Add this as a formal quality gate in provisioning workflow so devices with prior manual enrolment cannot proceed until cleanup is complete.

---

## 7) Final Resolution Statement

Resolution is finalized as removal of stale legacy MDM enrolment state (tenant-side and device-side), followed by clean Autopilot reprovisioning and successful profile application verification.
