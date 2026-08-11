# L2/L3 Knowledge Base: AVD Black Screen Incident (POOL-FIN-01)

Version: v 1.0  
Date: 07/08/2026  
Status: Draft

## Background
Azure Virtual Desktop (AVD) provides Finance users with their daily working desktop. If this service fails at sign-in, users cannot access business apps, which directly impacts start-of-day operations, ticket volume, and SLA performance.

## Symptom
Engineer observations:
- Affected scope is limited to `POOL-FIN-01`.
- Users authenticate successfully, then see a black screen.
- Some sessions recover after about 30 seconds; others disconnect and reconnect repeatedly.
- `POOL-FIN-02` remains healthy during the same time window.

User reports:
- "I can sign in but only see a black screen."
- "The session keeps disconnecting and reconnecting."

## Root Cause
Specific cause:
- Regression introduced by overnight update on `POOL-FIN-01` caused repeated `dwm.exe` crashes in `igdumd64.dll` during post-logon desktop initialization.

Evidence that confirms root cause:
- Affected host `SHFIN-01-A`:
  - Event ID `1` (`Kernel-General`): host boot after update (boot time 02:03:11).
  - Event ID `21` (`TerminalServices-LocalSessionManager`): logon success.
  - Event ID `1000` (`Application Error`): `Faulting application name: dwm.exe`, `Faulting module name: igdumd64.dll`, `Exception code: 0xc0000005`.
  - Event ID `40` (`TerminalServices-LocalSessionManager`): disconnect after logon.
  - Event ID `9009` (`Desktop Window Manager`): DWM exit (`0x40010004`).
- Comparison host `SHFIN-02-A` in `POOL-FIN-02`:
  - Event ID `21` logon success.
  - Event ID `9011` (`Desktop Window Manager`) startup success.
  - No Event ID `1000` for `dwm.exe` in same window.

## Detection
Target: complete detection in under 3 minutes before remediation.

PowerShell quick path (run on each host after RDP sign-in):

```powershell
$start = Get-Date "2024-03-15 07:00:00"
$end = Get-Date "2024-03-15 07:30:00"

# Affected signature in Application log: Event 1000 + dwm.exe + igdumd64.dll
Get-WinEvent -FilterHashtable @{ LogName = 'Application'; Id = 1000; StartTime = $start; EndTime = $end } |
Where-Object {
  $_.Message -match 'Faulting application name:\s*dwm\.exe' -and
  $_.Message -match 'Faulting module name:\s*igdumd64\.dll' -and
  $_.Message -match 'Exception code:\s*0xc0000005'
} |
Select-Object TimeCreated, Id, ProviderName, MachineName

# DWM failure confirmation: Event 9009
Get-WinEvent -FilterHashtable @{ LogName = 'Microsoft-Windows-Desktop Window Manager/Operational'; Id = 9009; StartTime = $start; EndTime = $end } |
Select-Object TimeCreated, Id, Message

# Post-logon disconnect loop: Event 21 then Event 40
Get-WinEvent -FilterHashtable @{ LogName = 'Microsoft-Windows-TerminalServices-LocalSessionManager/Operational'; Id = 21,40; StartTime = $start; EndTime = $end } |
Select-Object TimeCreated, Id, Message

# Control baseline on POOL-FIN-02 host: Event 9011 should exist
Get-WinEvent -FilterHashtable @{ LogName = 'Microsoft-Windows-Desktop Window Manager/Operational'; Id = 9011; StartTime = $start; EndTime = $end } |
Select-Object TimeCreated, Id, Message
```

Detailed confirmation steps:

1. RDP to affected host SHFIN-01-A and run the PowerShell quick path.
Log location: Application log.
Event IDs required: 1000 and 9009.
Expected evidence: at least one Event 1000 where Message contains Faulting application name dwm.exe, Faulting module name igdumd64.dll, and Exception code 0xc0000005; plus Event 9009 present in DWM Operational log.

2. On SHFIN-01-A, open Event Viewer and validate the same Event 1000 entry fields.
Log location: Event Viewer > Windows Logs > Application > Event 1000 > General.
Field checks: Faulting application name = dwm.exe; Faulting module name = igdumd64.dll; Exception code = 0xc0000005.

3. On SHFIN-01-A, validate logon-disconnect pattern.
Log location: Event Viewer > Applications and Services Logs > Microsoft > Windows > TerminalServices-LocalSessionManager > Operational.
Event IDs required: 21 and 40.
Field checks: same username has Event 21 followed by Event 40 within 2 minutes.

4. RDP to control host SHFIN-02-A in POOL-FIN-02 and run the PowerShell quick path.
Log location: Microsoft-Windows-Desktop Window Manager/Operational and Application.
Healthy baseline required: Event 9011 exists on SHFIN-02-A and no Event 1000 with dwm.exe signature appears in Application log for the same window.

5. Use this decision rule before acting.
Confirm incident as matched only if SHFIN-01-A shows Event 1000 (dwm.exe + igdumd64.dll) and Event 9009, while SHFIN-02-A shows healthy Event 9011 and no matching Event 1000 signature.

## Resolution
Target completion: initiate all fix actions in 5-10 minutes.

Fast path (Azure CLI):

```bash
# Set context
SUBSCRIPTION_ID="<subscription-id>"
RG_AVD="<resource-group-containing-hostpool>"
RG_VM="<resource-group-containing-vms>"
HOSTPOOL="POOL-FIN-01"
CONTROL_POOL="POOL-FIN-02"
CANARY_HOST="SHFIN-01-A"

az account set --subscription "$SUBSCRIPTION_ID"

# List session hosts and current allow-new-session/status values
az desktopvirtualization session-host list \
  --resource-group "$RG_AVD" \
  --host-pool-name "$HOSTPOOL" \
  --query "[].{name:name,allowNewSession:allowNewSession,status:status}" -o table

# Drain one host
az desktopvirtualization session-host update \
  --resource-group "$RG_AVD" \
  --host-pool-name "$HOSTPOOL" \
  --name "$CANARY_HOST" \
  --allow-new-session false

# Reimage a VM that backs a failed session host
az vm reimage --resource-group "$RG_VM" --name "$CANARY_HOST" --no-wait
```

Portal path (exact): Azure Portal > Azure Virtual Desktop > Host pools > POOL-FIN-01 > Session hosts.

1. Open Azure Portal > Azure Virtual Desktop > Host pools > POOL-FIN-01 > Session hosts.
Expected result: Session hosts table shows columns including Name, Status, and Allow new sessions.

2. Select SHFIN-01-A > Set Allow new sessions to No. **[Elevated permissions required]**
Expected result: SHFIN-01-A shows Allow new sessions = No.

3. Select each additional impacted host > Set Allow new sessions to No. **[Elevated permissions required]**
Expected result: Every impacted host shows Allow new sessions = No.

4. Keep at least one known-good host in POOL-FIN-01 with Allow new sessions = Yes.
Expected result: Limited service remains available.

5. For each drained impacted host, open host row > Virtual machine link. **[Elevated permissions required]**
Expected result: VM blade opens for selected host.

6. On VM blade, run Reimage (or approved rollback image action in your change model). **[Elevated permissions required]**
Expected result: Operation status in Notifications is Accepted/Running.

7. Repeat step 6 for all drained impacted hosts. **[Elevated permissions required]**
Expected result: Each impacted VM has an active reimage/redeploy operation.

8. Wait until one remediated host returns to Status = Available in Azure Portal > Azure Virtual Desktop > Host pools > POOL-FIN-01 > Session hosts.
Expected result: Canary candidate host is available.

9. Set Allow new sessions = Yes on only one remediated canary host. **[Elevated permissions required]**
Expected result: Exactly one remediated host is open.

10. Run one user sign-in test to the Finance desktop assignment.
Expected result: User reaches desktop in under 60 seconds and stays connected for 5 minutes.

11. On canary host, check Application log for Event ID 1000 in last 10 minutes.
Expected result: Zero new dwm.exe/igdumd64.dll Event ID 1000 entries.

12. Reopen additional remediated hosts in batches of two by setting Allow new sessions = Yes. **[Elevated permissions required]**
Expected result: Capacity is restored with no new black-screen reports.

## Verification
Fast path (Azure CLI):

```bash
# Host state verification
az desktopvirtualization session-host list \
  --resource-group "$RG_AVD" \
  --host-pool-name "$HOSTPOOL" \
  --query "[].{name:name,status:status,allowNewSession:allowNewSession}" -o table

# Control pool comparison state
az desktopvirtualization session-host list \
  --resource-group "$RG_AVD" \
  --host-pool-name "$CONTROL_POOL" \
  --query "[].{name:name,status:status,allowNewSession:allowNewSession}" -o table
```

Portal path (exact): Azure Portal > Azure Virtual Desktop > Host pools > POOL-FIN-01 > Session hosts.

1. Open Azure Portal > Azure Virtual Desktop > Host pools > POOL-FIN-01 > Session hosts.
Pass condition: All remediated hosts show Status = Available and Allow new sessions = Yes.

2. Open Azure Portal > Azure Virtual Desktop > Host pools > POOL-FIN-02 > Session hosts.
Pass condition: At least one control host shows Status = Available and Allow new sessions = Yes.

3. Run three Finance user sign-in tests.
Pass condition: Each user loads desktop in under 60 seconds and remains connected for 5 minutes.

4. On each validation host, open Event Viewer > Windows Logs > Application and filter Event ID 1000 for last 30 minutes.
Pass condition: Zero Event ID 1000 entries contain Faulting application name dwm.exe and Faulting module name igdumd64.dll.

5. On each validation host, open Event Viewer > Applications and Services Logs > Microsoft > Windows > TerminalServices-LocalSessionManager > Operational and filter Event IDs 21 and 40.
Pass condition: No Event ID 40 occurs within 2 minutes after Event ID 21 for the same verification user.

6. In Service Desk queue, filter Category = AVD and keyword = black screen for last 30 minutes.
Pass condition: Zero new POOL-FIN-01 black-screen incidents.

## Rollback
Use immediately if validation fails or user impact increases.

Fast path (Azure CLI):

```bash
# Drain all reopened hosts quickly
for h in <host1> <host2> <host3>; do
  az desktopvirtualization session-host update \
    --resource-group "$RG_AVD" \
    --host-pool-name "$HOSTPOOL" \
    --name "$h" \
    --allow-new-session false
done

# Confirm control pool capacity
az desktopvirtualization session-host list \
  --resource-group "$RG_AVD" \
  --host-pool-name "$CONTROL_POOL" \
  --query "[?status=='Available' && allowNewSession==\`true\`].name" -o table

# Reimage failed hosts
for vm in <host1> <host2> <host3>; do
  az vm reimage --resource-group "$RG_VM" --name "$vm" --no-wait
done
```

Portal path (exact): Azure Portal > Azure Virtual Desktop > Host pools > POOL-FIN-01 > Session hosts.

1. Open Azure Portal > Azure Virtual Desktop > Host pools > POOL-FIN-01 > Session hosts.
Expected result: Affected host grid is visible.

2. Multi-select all hosts reopened in current change window and set Allow new sessions = No. **[Elevated permissions required]**
Expected result: Each selected host shows Allow new sessions = No.

3. Open Azure Portal > Azure Virtual Desktop > Host pools > POOL-FIN-02 > Session hosts.
Expected result: Control pool host grid is visible.

4. Confirm at least one POOL-FIN-02 host shows Status = Available and Allow new sessions = Yes.
Expected result: User routing can continue on known-good capacity.

5. For each failed POOL-FIN-01 host, open host row > Virtual machine > Reimage (or approved rollback image action). **[Elevated permissions required]**
Expected result: Azure Notifications shows Accepted/Running for each rollback action.

6. Post Service Desk update with drained host list, rollback start time, and routing target POOL-FIN-02.
Expected result: Frontline teams have immediate user guidance.

7. Escalate to DWP engineering lead with hostnames, Azure operation IDs, and latest event exports.
Expected result: Engineering can continue deep remediation without delay.

## Preventive
1. Image release gate for black-screen signature. Owner: image owner + release engineer; Timing: before deployment; Mode: automated. [REQUIRES: pre-prod AVD smoke-test pipeline]
Pass/Fail signal: pass only if 10 test logons generate zero Event ID `1000` (`dwm.exe` + `igdumd64.dll`) and zero Event ID `9009` in 10 minutes.
If fail: block promotion, auto-create defect linked to change, notify change manager, rerun gate after fix.

2. Canary rollout control in CAB. Owner: change manager; Timing: during deployment; Mode: manual.
Pass/Fail signal: first batch <=10% of `POOL-FIN-01`, soak 60 minutes, and zero `21 -> 1000 -> 40` sequences with <=1 black-screen ticket.
If fail: freeze rollout immediately, keep `POOL-FIN-02` as user target, start rollback section of this KB.
Automation note: enforce batch-size and soak-time checks via deployment orchestration policy.

3. Control-pool comparison gate. Owner: DWP engineer; Timing: during deployment; Mode: manual. [REQUIRES: unchanged control pool process]
Pass/Fail signal: in the same 30-minute window, `POOL-FIN-02` must show Event ID `9011` and zero matching Event ID `1000` (`dwm.exe` + `igdumd64.dll`).
If fail: halt further batches and open incident as update regression candidate.

4. In-flight correlation alert. Owner: service desk lead + DWP engineer; Timing: during deployment; Mode: automated. [REQUIRES: SIEM correlation rule]
Pass/Fail signal: High alert fires when same host/user shows Event ID `21`, then Event ID `1000` (`dwm.exe`, `igdumd64.dll`), then Event ID `40` within 2 minutes.
If fail: if no alert during monthly simulation, raise monitoring defect and run 15-minute manual log polling until fixed.

5. Graphics component pinning control. Owner: image owner; Timing: before deployment; Mode: automated. [REQUIRES: image pipeline compliance policy]
Pass/Fail signal: build manifest exactly matches approved graphics component version/hash list; any drift is fail.
If fail: fail build, quarantine artifact, require approved exception or rebuild from baseline.

6. Change-closure evidence checklist. Owner: change manager; Timing: after deployment; Mode: manual.
Pass/Fail signal: change cannot close without 4 artifacts: affected-host exports, control-host exports, canary results, post-fix Event ID `1000` scan.
If fail: reject closure and keep change in monitoring state for another 30 minutes.
Automation note: make those 4 attachments mandatory fields in ITSM workflow.

7. Explicit rollback trigger threshold. Owner: DWP engineer; Timing: during deployment and after deployment; Mode: manual.
Pass/Fail signal: trigger rollback if >=2 black-screen tickets in 15 minutes, or any new Event ID `1000` (`dwm.exe` + `igdumd64.dll`) after canary reopen.
If fail: execute rollback steps immediately and notify service desk with impacted host list.

8. Post-deployment validation gate. Owner: release engineer; Timing: after deployment; Mode: manual.
Pass/Fail signal: for 60 minutes post-rollout, Event ID `9009` count on `POOL-FIN-01` must remain 0 and no `21 -> 40` reconnect loop for test users.
If fail: reopen incident, revert change status from implemented to failed, start rollback.

9. Knowledge update control from incident learnings. Owner: DWP engineer; Timing: after deployment; Mode: manual. [REQUIRES: KB governance process]
Pass/Fail signal: runbook, L1 KB, and CAB checklist updated within 2 business days with this incident signature and thresholds.
If fail: block next similar image change until documentation update is approved by change manager.

## Related
- `Day4/avd-black-screen-rca-20240315.md`
- `Day4/avd-black-screen-analysis-hypothesis-20240315.md`
- `Day4/known-error-record-avd-black-screen-20240315.md`
- `Day5/avd-black-screen-runbook-pool-fin-01.md`
- `Day5/avd-black-screen-l1-self-service-kb.md`
