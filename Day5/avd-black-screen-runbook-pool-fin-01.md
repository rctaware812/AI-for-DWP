# Title: Runbook: AVD Black Screen Recovery (POOL-FIN-01)
# Version: 1.0
# Date: 07/08/2026
# Author: Sathishbabu
# Reviewed: self
# Status: draft
# Change: initial version from RCA

# Runbook: AVD Black Screen Recovery (POOL-FIN-01)

## 1. Prerequisites

Complete all items before starting.

### Access Rights
- Azure RBAC role that can manage Azure Virtual Desktop host pools and session hosts (for example: Desktop Virtualization Contributor).
- Permission to change session host connection state (`Allow new sessions` on/off). **[Elevated permissions required]**
- Permission to reimage or redeploy session hosts from approved image baseline. **[Elevated permissions required]**
- Access to the incident ticketing system (update status, add evidence, close ticket).
- Permission to sign in to affected session hosts (`SHFIN-01-A` and peers) and control host (`SHFIN-02-A`) for log review.

### Tools
- Azure Portal.
- Windows Event Viewer on session hosts.
- Remote Desktop (Windows App) for user validation sign-ins.
- Access to incident change record containing known-good image identifier.

### Systems and Data Required
- AVD host pools: `POOL-FIN-01` (affected) and `POOL-FIN-02` (control).
- At least one affected user account for canary login test.
- Three Finance test users for final verification.
- Incident time window (start from first symptom report around 07:00).

## 2. Procedure

Execute steps in order. Each step is one action.

1. Open the active incident ticket in the ticketing portal.
Expected result: Ticket details page is displayed.

2. Set the incident ticket field `Status` to `In Progress`.
Expected result: Ticket status shows `In Progress` after save.

3. In Azure Portal, use the top search bar and open `Azure Virtual Desktop`.
Expected result: Azure Virtual Desktop overview blade opens.

4. In the left menu, select `Host pools`.
Expected result: Host pool list blade is displayed.

5. Select host pool `POOL-FIN-01`.
Expected result: `POOL-FIN-01` overview blade is displayed.

6. Select the `Session hosts` tab.
Expected result: Session host grid for `POOL-FIN-01` is visible.

7. Select session host `SHFIN-01-A`.
Expected result: `SHFIN-01-A` details pane opens.

8. Set `Allow new sessions` to `No` for `SHFIN-01-A`. **[Elevated permissions required]**
Expected result: `Allow new sessions` value for `SHFIN-01-A` reads `No`.

9. Set `Allow new sessions` to `No` for each additional symptomatic host listed in the same grid. **[Elevated permissions required]**
Expected result: Every symptomatic host shows `Allow new sessions: No`.

10. Confirm at least one non-symptomatic host in `POOL-FIN-01` still shows `Allow new sessions: Yes`.
Expected result: At least one host remains open for controlled access.

11. Connect to `SHFIN-01-A` by RDP.
Expected result: Interactive desktop session opens on `SHFIN-01-A`.

12. Open `Event Viewer` on `SHFIN-01-A`.
Expected result: Event Viewer console is open.

13. Navigate to `Windows Logs` > `Application`.
Expected result: Application event list is displayed.

14. Click `Filter Current Log...` in the Actions pane.
Expected result: Filter dialog opens.

15. Enter `1000` in the `Event IDs` field.
Expected result: Filter dialog shows Event ID field value `1000`.

16. Set `Logged` to `Custom range...` and enter the incident start and end times.
Expected result: Custom time range is populated in the filter dialog.

17. Click `OK` in the filter dialog.
Expected result: Application log shows only Event ID `1000` entries for the selected window.

18. Open one filtered Event ID `1000` entry and check the `General` tab value for `Faulting application name`.
Expected result: `Faulting application name: dwm.exe` is present.

19. In the same event, check the `General` tab value for `Faulting module name`.
Expected result: `Faulting module name: igdumd64.dll` is present.

20. Navigate to `Applications and Services Logs` > `Microsoft` > `Windows` > `TerminalServices-LocalSessionManager` > `Operational`.
Expected result: TerminalServices LocalSessionManager Operational event list is displayed.

21. Filter the Operational log to Event IDs `21,40` for the same incident time range.
Expected result: Only Event ID `21` and `40` entries appear for the selected window.

22. Confirm one username has Event ID `21` followed by Event ID `40` within 2 minutes.
Expected result: Post-logon disconnect loop is confirmed for at least one affected user.

23. Connect by RDP to comparison host `SHFIN-02-A`.
Expected result: Interactive desktop session opens on `SHFIN-02-A`.

24. Open `Event Viewer` > `Windows Logs` > `Application` on `SHFIN-02-A`.
Expected result: Application event list is displayed for control host.

25. Apply the same Event ID `1000` and custom time-range filter used on `SHFIN-01-A`.
Expected result: No filtered entries show `dwm.exe` faults on `SHFIN-02-A`.

26. In Azure Portal, open `POOL-FIN-01` > `Session hosts`.
Expected result: `POOL-FIN-01` session host grid is visible.

27. Start reimage or redeploy for `SHFIN-01-A` using the known-good image ID from the approved change record. **[Elevated permissions required]**
Expected result: Operation notification shows request accepted and provisioning state moves to `Updating` or equivalent.

28. Start reimage or redeploy for each additional drained symptomatic host using the same known-good image ID. **[Elevated permissions required]**
Expected result: Each target host shows an active remediation operation.

29. Wait until one remediated host shows `Status: Available` in the `Session hosts` grid.
Expected result: One remediated host is healthy and ready for canary.

30. Set `Allow new sessions` to `Yes` on that one remediated host only. **[Elevated permissions required]**
Expected result: Exactly one remediated host is open to new sessions.

31. Ask one previously affected Finance user to sign in to workspace `POOL-FIN-01` in Remote Desktop (Windows App).
Expected result: User reaches desktop within 60 seconds and stays connected for 5 minutes.

32. On the canary host, filter `Application` log for Event ID `1000` over the last 10 minutes.
Expected result: Zero new Event ID `1000` entries for `dwm.exe` are present after canary login.

33. Set `Allow new sessions` to `Yes` for one additional remediated host. **[Elevated permissions required]**
Expected result: One additional remediated host opens successfully.

34. Repeat step 33 in batches of at most two hosts per batch. **[Elevated permissions required]**
Expected result: All remediated hosts reopen without new black-screen reports between batches.

35. Post a ticket update with drained hostnames, remediated hostnames, canary user result, and current impact count.
Expected result: Service Desk has a timestamped operational update with exact routing guidance.

## 3. Verification

Complete all checks before closure.

1. In Azure Portal, open `Azure Virtual Desktop` > `Host pools` > `POOL-FIN-01` > `Session hosts`.
Pass condition: Every remediated host row shows `Status: Available` and `Allow new sessions: Yes`.

2. Record the count of remediated hosts shown in the `Session hosts` grid.
Pass condition: Count matches the remediation target list from the incident ticket.

3. Run login test for Finance User 1 in Remote Desktop (Windows App).
Pass condition: Desktop loads within 60 seconds and session remains connected for 5 minutes.

4. Run login test for Finance User 2 in Remote Desktop (Windows App).
Pass condition: Desktop loads within 60 seconds and session remains connected for 5 minutes.

5. Run login test for Finance User 3 in Remote Desktop (Windows App).
Pass condition: Desktop loads within 60 seconds and session remains connected for 5 minutes.

6. On each canary-tested host, open `Event Viewer` > `Windows Logs` > `Application`.
Pass condition: Application log view opens successfully on each checked host.

7. On each canary-tested host, filter `Application` log to Event ID `1000` for last 30 minutes.
Pass condition: Zero events contain both `Faulting application name: dwm.exe` and `Faulting module name: igdumd64.dll`.

8. On each canary-tested host, open `TerminalServices-LocalSessionManager` > `Operational`.
Pass condition: Operational log view opens and shows current-session entries.

9. On each canary-tested host, filter Operational log to Event IDs `21,40` for last 30 minutes.
Pass condition: No Event ID `40` for a test user occurs within 2 minutes after that same user Event ID `21`.

10. In Service Desk queue, apply filter `Category = AVD` and search term `black screen` for last 30 minutes.
Pass condition: Zero new tickets for `POOL-FIN-01` are returned.

11. Attach host-state screenshot and event-log exports to the incident ticket.
Pass condition: Ticket contains evidence files for host status, Application log, and Operational log.

12. Set incident ticket status to `Resolved`.
Pass condition: Ticket closes with all verification evidence present and closure time recorded.

## 4. Rollback

Use this 3-minute emergency rollback when black-screen symptoms return during recovery.

1. Open Azure Portal and navigate to `Azure Virtual Desktop` > `Host pools` > `POOL-FIN-01` > `Session hosts`.
Expected result: The `POOL-FIN-01` session host grid is visible.

2. In the `Session hosts` grid, multi-select every host reopened in the current change window. **[Elevated permissions required]**
Expected result: All rollback-target hosts are selected in one batch.

3. Click `Allow new sessions` > `No` in the top action bar for the selected hosts. **[Elevated permissions required]**
Expected result: Each selected host displays `Allow new sessions: No`.

4. In Azure Portal search, open `Host pools` > `POOL-FIN-02` > `Session hosts`.
Expected result: The control-pool host grid is visible.

5. Confirm at least one known-healthy `POOL-FIN-02` host shows `Status: Available` and `Allow new sessions: Yes`.
Expected result: Stable user routing capacity is confirmed.

6. Return to `POOL-FIN-01` > `Session hosts`, select one failed host, and open `Virtual machine` link from host details. **[Elevated permissions required]**
Expected result: The linked VM blade for the failed session host opens.

7. In VM blade, start `Redeploy + reapply` (or your approved equivalent rollback action) to force host refresh to known-good state path. **[Elevated permissions required]**
Expected result: Azure operation status shows `Accepted` or `Running`.

8. Repeat step 7 for each failed reopened host. **[Elevated permissions required]**
Expected result: Every failed reopened host has an active rollback operation.

9. In the incident ticket, post: `Emergency rollback started`, drained host list, timestamp, and target healthy pool (`POOL-FIN-02`).
Expected result: Service Desk has immediate routing instructions.

10. Escalate to DWP engineering lead with hostnames and operation IDs from Azure `Notifications`.
Expected result: Engineering receives actionable rollback evidence without waiting for more triage.

Execution target: Steps 1 through 10 must be initiated within 3 minutes; host rebuild completion is asynchronous and happens after initiation.

## 5. Notes

- Known incident signature: Event ID `21` (logon success) followed by Event ID `1000` (`dwm.exe` in `igdumd64.dll`) and Event ID `40` (disconnect).
- `POOL-FIN-02` is the control pool and should remain unchanged during remediation for comparison.
- Edge case: user desktop may recover after about 30 seconds; still treat host as incident-positive if DWM crash signature exists.
- Edge case: if only a subset of hosts shows the signature, remediate only impacted hosts and keep known-healthy hosts online.
- Warning: do not reopen all remediated hosts at once; use canary then small batches.
- Warning: if DWM Event ID `1000` persists after rollback, stop rollout and escalate immediately.
- Related artifacts:
  - `Day4/avd-black-screen-rca-20240315.md`
  - `Day4/avd-black-screen-analysis-hypothesis-20240315.md`
  - `Day4/known-error-record-avd-black-screen-20240315.md`
