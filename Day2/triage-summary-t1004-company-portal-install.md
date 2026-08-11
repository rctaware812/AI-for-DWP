# Triage Summary

## Summary (one line)
Ticket T-1004: A company app fails to install from Company Portal with error 0x87D1041C.

## Impact (who/how many/ business urgency)
- Who: user(s) needing the company app from Company Portal.
- How many: one reported case so far (to-verify).
- Business urgency: user may be blocked from required application access depending on role and app criticality (to-verify).

## known facts
- Ticket reference: T-1004.
- Reported issue: company app installation fails in Company Portal.
- Reported error code: 0x87D1041C.

## Missing information to gather
- App name and app assignment scope (required vs available) (to-verify).
- Whether failure is limited to one device/user or broader (to-verify).
- Device compliance/management status at time of install attempt (to-verify).
- Whether user is signed in correctly to Company Portal with expected account (to-verify).
- Whether storage/network prerequisites are met on device (to-verify).
- Exact timestamp and repeated attempt behavior (to-verify).

## likely catagory
Endpoint app deployment / Company Portal installation failure (to-verify).

## First diagnostic step
Confirm device management/compliance state and app assignment targeting for the affected user/device, then retry install while capturing the exact failure timestamp for portal-side correlation.