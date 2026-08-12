# L2/L3 Knowledge Base: FAULT-B Finance Shared Drive Access Failure

Version: v 1.0  
Date: 07/08/2026  
Status: Draft

## Background
Finance users require mapped shared drives at sign-in for daily operations. The mapping process was migrated from user logon policy execution to Intune script execution. If mapping runs in the wrong security context or at the wrong time, users authenticate but cannot access shared drives.

## Symptom
Engineer observes:
- Affected scope: Finance devices (`DESKTOP-FB*`, `OU=Finance`), about 45 users.
- Intune log shows `Map-FinBridgeDrives.ps1` executed as `SYSTEM` with failure and exit code `1`.
- System log on affected device shows Event `98` (`Ntfs`) for unassigned `S:` drive.
- Event `7036` shows Workstation service starts after script attempted access.

User reports:
- Finance drive is missing.
- Finance drive letter `S:` is not available.
- Sign-in works but shared folders cannot be opened.

## Root Cause
Specific cause:
- `Map-FinBridgeDrives.ps1` was moved to Intune and executed in `SYSTEM` context.
- UNC path `\\finbridge-fs01\Finance` is unavailable at that stage for mapped-user access.

Evidence confirming root cause:
- Intune Management Extension log: `Script context: SYSTEM account` and `Network name cannot be found`, `Exit code: 1`, `No retry configured`.
- System log: Event `7036` (Workstation service running) appears after script execution started, confirming timing mismatch.
- System log: Event `98` (`Ntfs`) confirms `S:` was not assigned.
- Group Policy Event `1500` succeeded, confirming this is not a GP processing failure.

## Detection
Target: complete detection in under 3 minutes.

PowerShell quick path on affected device:

```powershell
$ime = 'C:\ProgramData\Microsoft\IntuneManagementExtension\Logs\IntuneManagementExtension.log'
Select-String -Path $ime -Pattern 'Map-FinBridgeDrives.ps1|Script context|Network path|Exit code|No retry' |
Select-Object LineNumber, Line

Get-WinEvent -FilterHashtable @{ LogName='System'; Id=7036,1500,98; StartTime=(Get-Date).AddHours(-4) } |
Select-Object TimeCreated, Id, ProviderName, Message
```

1. Open log file `C:\ProgramData\Microsoft\IntuneManagementExtension\Logs\IntuneManagementExtension.log`.
Log location: Intune Management Extension log file.
Field check: line must contain `Executing: Map-FinBridgeDrives.ps1`.

2. In the same file, find script context line.
Log location: Intune Management Extension log file.
Field check: line must contain `Script context: SYSTEM account`.

3. In the same file, find failure details.
Log location: Intune Management Extension log file.
Field check: lines must contain `Network name cannot be found`, `Exit code: 1`, and `No retry configured`.

4. Open Event Viewer and navigate to `Windows Logs > System`.
Log location: Application and Services not required for this fault; use System log.
Field check: Event `7036` from `Service Control Manager` stating Workstation service entered running state.

5. In the same `System` log, confirm Event `98` from `Ntfs`.
Log location: `Event Viewer > Windows Logs > System > Event 98 > General`.
Field check: message states `could not map drive letter S:` or `Drive letter has not been assigned`.

6. In the same `System` log, confirm Event `1500` from GroupPolicy.
Log location: `Event Viewer > Windows Logs > System > Event 1500 > General`.
Field check: message states policy processed successfully.

7. Run comparison on unaffected control device (non-Finance OU or device not targeted by Intune script).
Log location: same IME log path and System log path on control device.
Field check: no `SYSTEM` script-context failure for `Map-FinBridgeDrives.ps1`, no Event `98` for `S:` failure.

Decision rule:
- Confirm FAULT-B only if affected device shows SYSTEM-context script failure plus Event `98`, while control device does not.

## Resolution
Target: initiate containment and fix within 5-10 minutes.

Fast path commands (affected endpoint validation):

```powershell
# On one affected device, run as admin after policy change to validate
gpupdate /force
Start-Sleep -Seconds 10
Get-PSDrive -Name S -ErrorAction SilentlyContinue
```

Cloud fast path commands (Intune assignment check via Microsoft Graph PowerShell):

```powershell
Connect-MgGraph -Scopes "DeviceManagementConfiguration.ReadWrite.All,Group.Read.All"
$oldScript = Get-MgDeviceManagementDeviceManagementScript -All | Where-Object { $_.DisplayName -eq "Map-FinBridgeDrives.ps1" }
$newScript = Get-MgDeviceManagementDeviceManagementScript -All | Where-Object { $_.DisplayName -eq "Map-FinBridgeDrives-UserContext" }
$oldScript | Select-Object DisplayName, Id
$newScript | Select-Object DisplayName, Id
Get-MgDeviceManagementDeviceManagementScriptAssignment -DeviceManagementScriptId $oldScript.Id
Get-MgDeviceManagementDeviceManagementScriptAssignment -DeviceManagementScriptId $newScript.Id
```

1. Open Microsoft Intune admin center > `Devices` > `Scripts and remediations` > `Platform scripts`.
Expected result: script list is visible.

2. Select script `Map-FinBridgeDrives.ps1`.
Expected result: script details blade opens.

3. Open `Assignments` and remove Finance device group assignment (or add Finance group to Excluded groups). **[Elevated permissions required]**
Expected result: Finance devices are no longer targeted by SYSTEM-context script.

4. Open Group Policy Management Console > `Forest` > `Domains` > `<your-domain>` > `OU=Finance` > linked GPO `Finance-Drive-Mapping`.
Expected result: Finance drive-mapping GPO is visible.

5. Open `User Configuration` > `Policies` > `Windows Settings` > `Scripts (Logon/Logoff)` > `Logon`.
Expected result: logon script editor opens.

6. Add or re-enable `Map-FinBridgeDrives.ps1` as user logon script. **[Elevated permissions required]**
Expected result: script appears in Logon script list.

7. On one affected device, run `gpupdate /force` in elevated command prompt. **[Elevated permissions required]**
Expected result: computer and user policy update completes successfully.

8. Ask one Finance user to sign out and sign in once.
Expected result: `S:` drive appears in File Explorer under This PC.

9. In Intune admin center, create a replacement script package named `Map-FinBridgeDrives-UserContext` with `Run this script using the logged on credentials = Yes` and `Enforce script signature check = No` (or org standard). **[Elevated permissions required]**
Expected result: replacement script package is saved.

10. Assign `Map-FinBridgeDrives-UserContext` to Finance user group (not device group). **[Elevated permissions required]**
Expected result: assignment target shows Finance users.

11. Keep old SYSTEM-context script unassigned until change closure.
Expected result: no new Finance device receives old failing behavior.

12. Run `Get-MgDeviceManagementDeviceManagementScriptAssignment -DeviceManagementScriptId $oldScript.Id`.
Expected result: old SYSTEM-context script returns no active Finance assignment.

## Verification
Fast path commands on 3 affected devices:

```powershell
Get-PSDrive -Name S | Select-Object Name, Root
$ime = 'C:\ProgramData\Microsoft\IntuneManagementExtension\Logs\IntuneManagementExtension.log'
Select-String -Path $ime -Pattern 'Map-FinBridgeDrives.ps1|Exit code: 1|SYSTEM account' | Select-Object -Last 20
Get-WinEvent -FilterHashtable @{ LogName='System'; Id=98; StartTime=(Get-Date).AddMinutes(-30)}
```

Cloud assignment verification commands:

```powershell
Connect-MgGraph -Scopes "DeviceManagementConfiguration.Read.All,Group.Read.All"
$oldScript = Get-MgDeviceManagementDeviceManagementScript -All | Where-Object { $_.DisplayName -eq "Map-FinBridgeDrives.ps1" }
$newScript = Get-MgDeviceManagementDeviceManagementScript -All | Where-Object { $_.DisplayName -eq "Map-FinBridgeDrives-UserContext" }
$oldScript | Select-Object DisplayName, Id
$newScript | Select-Object DisplayName, Id
Get-MgDeviceManagementDeviceManagementScriptAssignment -DeviceManagementScriptId $oldScript.Id
Get-MgDeviceManagementDeviceManagementScriptAssignment -DeviceManagementScriptId $newScript.Id
```

1. On each test device, open File Explorer > This PC.
Pass condition: Drive `S:` is present and opens `\\finbridge-fs01\Finance`.

2. On each test device, run `Get-PSDrive -Name S`.
Pass condition: output returns `Name: S` with expected UNC root.

3. Check IME log path `C:\ProgramData\Microsoft\IntuneManagementExtension\Logs\IntuneManagementExtension.log`.
Pass condition: no new `Exit code: 1` entries for `Map-FinBridgeDrives.ps1` after fix window.

4. Check System log path `Event Viewer > Windows Logs > System` for Event `98` in last 30 minutes.
Pass condition: zero new Event `98` for drive letter `S:` on validated devices.

5. Service Desk queue check for Finance shared-drive tickets in last 30 minutes.
Pass condition: zero new incidents from Finance scope.

6. On one unaffected control device, run `Get-PSDrive -Name S`.
Pass condition: no new mapping failure is introduced on control population.

7. Validate Graph assignment output for both scripts.
Pass condition: old SYSTEM-context script has no Finance assignment and user-context script has Finance user-group assignment.

## Rollback
Use immediately if user impact increases after changes.

Fast path commands:

```powershell
# On pilot device, remove mapped drive and force clean retest if needed
net use S: /delete /y
gpupdate /force
```

Cloud rollback commands (Intune assignment rollback via Microsoft Graph PowerShell):

```powershell
Connect-MgGraph -Scopes "DeviceManagementConfiguration.ReadWrite.All,Group.Read.All"
$newScript = Get-MgDeviceManagementDeviceManagementScript -All | Where-Object { $_.DisplayName -eq "Map-FinBridgeDrives-UserContext" }
$oldScript = Get-MgDeviceManagementDeviceManagementScript -All | Where-Object { $_.DisplayName -eq "Map-FinBridgeDrives.ps1" }
$oldScript | Select-Object DisplayName, Id
$newScript | Select-Object DisplayName, Id
Get-MgDeviceManagementDeviceManagementScriptAssignment -DeviceManagementScriptId $newScript.Id
Get-MgDeviceManagementDeviceManagementScriptAssignment -DeviceManagementScriptId $oldScript.Id
```

1. In Intune admin center > Devices > Scripts and remediations > Platform scripts, unassign `Map-FinBridgeDrives-UserContext`. **[Elevated permissions required]**
Expected result: new user-context deployment is stopped.

2. In Group Policy Management Console, disable the re-enabled Finance logon script entry if it causes widespread failures. **[Elevated permissions required]**
Expected result: problematic mapping path is halted.

3. Reassign last known working mapping method from change record (GPO or Intune package) to Finance scope only. **[Elevated permissions required]**
Expected result: stable mapping path is restored for Finance users.

4. Force policy refresh on pilot device with `gpupdate /force`.
Expected result: pilot device receives rollback policy.

5. Validate pilot user sign-in and confirm `S:` access.
Expected result: pilot confirms recovered access before broad rollout.

6. Post Service Desk advisory with rollback active status and expected restore window.
Expected result: users receive clear direction and reduced repeat contacts.

7. Run Graph assignment query commands for rollback validation.
Expected result: assignment state matches rollback target with no conflicting active assignment.

## Preventive
1. Pre-deployment smoke gate. Owner: release engineer; Timing: before deployment; Mode: automated. [REQUIRES: pre-prod endpoint test ring]
Pass/Fail: 10 Finance test logons must map `S:` with zero IME `Exit code: 1`; fail blocks release and opens defect.

2. Context compliance check. Owner: image owner; Timing: before deployment; Mode: automated. [REQUIRES: script QA checklist]
Pass/Fail: any mapping script targeting UNC must run as logged-on user or use approved alternate auth pattern; fail blocks approval.

3. In-flight rollout alert. Owner: DWP engineer + service desk lead; Timing: during deployment; Mode: automated. [REQUIRES: SIEM parser for IME logs]
Pass/Fail: alert if `Exit code: 1` for `Map-FinBridgeDrives.ps1` count >= 3 in 10 minutes across Finance devices; fail pauses rollout.

4. Post-deployment validation gate. Owner: change manager; Timing: after deployment; Mode: manual.
Pass/Fail: sample 5 Finance devices show `S:` mapped and zero Event `98` in 30 minutes; fail reopens change and triggers rollback.

5. Rollback trigger threshold. Owner: DWP engineer; Timing: during and after deployment; Mode: manual.
Pass/Fail: rollback starts if Finance tickets >= 5 in 15 minutes or any pilot shows missing `S:` after sign-in.

6. Knowledge update control. Owner: DWP engineer; Timing: after deployment; Mode: manual. [REQUIRES: KB governance process]
Pass/Fail: runbook, L1 article, and change checklist updated within 2 business days; fail blocks next similar migration.

## Related
- `Day5/fault-b-finance-shared-drives-l1-self-service.md`
- `Day5/avd-black-screen-l1-self-service-kb.md`
- `Day5/avd-black-screen-l2-l3-kb.md`
- Migration change note dated 2024-03-14 23:30 (GPO user logon script -> Intune SYSTEM script)
