# Root Cause Analysis (RCA): Autopilot Enrolment Failure

Author: DWP Analyst  
Date: 2026-08-12  
Service: Windows Autopilot / Intune MDM enrolment  
Affected platform: Windows 11

---

## 1) Incident Summary

A Windows 11 device failed during Autopilot enrolment because it already had an active legacy manual MDM enrolment footprint from 2023-11-04. The Autopilot enrolment flow could not complete over this conflicting existing enrolment state.

### Final RCA Statement
Primary root cause: existing legacy/manual MDM enrolment conflict.

---

## 2) Business and Technical Impact

- Device could not complete Autopilot provisioning.
- Corporate policy set did not apply (`0 of 4` profiles applied).
- Device remained in a non-compliant onboarding state until stale enrolment cleanup and reprovisioning.
- End-user readiness was delayed (device not fully policy-managed through intended Autopilot path).

---

## 3) Supporting Evidence

All evidence below comes directly from the MDM diagnostic export used in triage.

| Evidence Item | Observed Value | Interpretation |
|---|---|---|
| EnrollmentState | `Failed` | Autopilot enrolment did not complete |
| ErrorCode | `0x80180014` | Failure code present at enrolment stage |
| ErrorDescription | `The device is already enrolled in MDM.` | Explicit indicator of conflicting existing enrolment |
| MDMEnrolled | `Yes (previous enrolment from 2023-11-04)` | Confirms prior enrolment existed before current attempt |
| EnrolmentSource | `Legacy manual MDM enrolment` | Conflicting channel is legacy/manual, not clean Autopilot path |
| ProfilesApplied | `0 of 4` | Targeted configuration/compliance workload did not apply |
| LastError | `0x80070005 (Access denied)` | Downstream policy phase experienced access-denied state |
| AzureADJoined | `Yes` | Identity join prerequisite was met |
| IntuneP1License | `Yes` | Licensing prerequisite met |
| AutopilotLicense | `Yes` | Licensing prerequisite met |
| Network | `All endpoints reachable, no proxy` | Connectivity prerequisite healthy |

### Evidence Confidence

- High confidence for root cause because the export explicitly states an existing MDM enrolment conflict.
- Medium confidence for downstream policy failure interpretation because `0x80070005` appears after enrolment failure context and may be consequential rather than primary.

---

## 4) Timeline (Known Facts + Evidence Gaps)

Note: The diagnostic snippet does not include full timestamped event logs for every transition. Timeline below separates confirmed points from missing timestamp details.

| Time Reference | Event | Source/Confidence |
|---|---|---|
| 2023-11-04 | Device had prior MDM enrolment established (legacy manual source). | From `MDMEnrolled` field (High) |
| Triage session (current incident) | Autopilot enrolment attempt executed. | Incident context (Medium) |
| During enrolment attempt | Enrolment ended in failed state with `0x80180014`. | `EnrollmentState` + `ErrorCode` + `ErrorDescription` (High) |
| Post-enrolment phase | Policy application showed `0 of 4`; last error `0x80070005`. | `ProfilesApplied` + `LastError` (High) |
| Same triage window | Azure AD join, licensing, and network prerequisites validated healthy. | Export fields (High) |

### Timeline Gaps

- Exact timestamp of the failed Autopilot attempt is not present in provided export snippet.
- Exact timestamp ordering between enrolment failure and policy access-denied event is not fully timestamped in provided data.

---

## 5) 5 Whys Analysis

### Problem Statement
Autopilot enrolment failed for the device.

1. Why did Autopilot enrolment fail?  
Because the enrolment process returned a failure state with code `0x80180014` and description indicating the device was already enrolled in MDM.

2. Why was the device already enrolled in MDM?  
Because a previous enrolment from `2023-11-04` existed and the source was legacy manual MDM enrolment.

3. Why did that legacy enrolment still exist at reprovision time?  
Because stale enrolment records/artifacts were not fully cleared before attempting Autopilot reprovisioning.

4. Why were stale records/artifacts not cleared before reprovisioning?  
Because there was no enforced pre-Autopilot validation gate to check and remove legacy/manual enrolment state in both admin platforms and on device.

5. Why was there no enforced validation gate?  
Because the provisioning workflow lacked a standard control/checklist for reused or previously managed devices to verify enrolment hygiene before Autopilot onboarding.

### 5 Whys Conclusion
The immediate technical failure was an existing MDM enrolment conflict. The process root cause was missing pre-provisioning controls for legacy enrolment cleanup on reused devices.

---

## 6) Root Cause and Contributing Factors

### Primary Root Cause
- Existing legacy manual MDM enrolment from 2023-11-04 conflicted with Autopilot enrolment flow.

### Contributing Factors
- Stale device object/enrolment state likely persisted across management planes (Intune/Entra/device artefacts).
- No mandatory intake gate to block Autopilot attempts when prior manual enrolment exists.
- Policy stage errors (`0x80070005`) occurred while base enrolment was already in failed/conflicted state.

### Explicit Non-Causes (from available evidence)
- Azure AD join state was not the blocker (`Yes`).
- Intune/Autopilot licensing was not the blocker (`Yes/Yes`).
- Network/proxy connectivity was not the blocker (all endpoints reachable, no proxy).

---

## 7) Corrective Actions (Incident-Level)

1. Identify stale device enrolment and object records by serial/device IDs.
2. Remove stale legacy Intune managed-device record(s).
3. Remove stale/duplicate Entra device object(s) where applicable.
4. Confirm valid Autopilot registration/profile assignment remains for target serial.
5. Remove legacy enrolment artifacts on device (requires device access).
6. Reprovision device through clean OOBE Autopilot flow.
7. Trigger sync and confirm profile/compliance application completes.

---

## 8) Preventive Actions (Problem Management)

### Preventive Control 1: Pre-Autopilot Legacy Enrolment Clearance Gate
- Implement a mandatory gating checklist before assigning/reassigning Autopilot profile to reused devices:
  - Check existing Intune device record(s) by serial/device ID.
  - Check duplicate/stale Entra device object(s).
  - Confirm no legacy manual enrolment remains on-device.
  - Block provisioning until all checks pass.

### Preventive Control 2: Standardized Decommission/Reprovision Workflow
- Add explicit retire/delete and identity cleanup steps into offboarding/redeployment SOP.
- Require evidence capture (ticket attachment) before device is marked ready for Autopilot.

### Preventive Control 3: Service Desk Runbook + Training
- Publish an L1/L2 runbook for error pattern where enrolment reports device already enrolled.
- Train engineers to run clearance checks before retrying Autopilot to avoid repeat failures.

### Preventive Control 4: Governance and Audit
- Add monthly audit of reused device batches for stale enrolment indicators.
- Track KPI: percentage of Autopilot failures caused by pre-existing enrolment conflicts.

---

## 9) Verification Criteria After Preventive Rollout

Preventive controls are considered effective when:

- Zero devices with known legacy manual enrolment proceed to Autopilot without clearance.
- Reduction in Autopilot failures with conflict pattern (`already enrolled`) across reporting period.
- First-pass Autopilot success rate improves for reused devices.

---

## 10) Lessons Learned

- Autopilot should be treated as a clean-state enrolment path; legacy/manual state must be removed first.
- Healthy network, valid licensing, and Azure AD join do not compensate for enrolment-state conflicts.
- Process controls at intake/redeployment are as important as technical remediation steps.

---

## 11) Appendix: Source Data Snapshot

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
