# Triage Summary

## Summary (one line)
Ticket T-1006: User reports overall performance is slow after upgrading to Windows 11 two days ago.

## Impact (who/how many/ business urgency)
- Who: reporting end user on upgraded Windows 11 device.
- How many: one reported user so far (to-verify).
- Business urgency: broad performance degradation can affect all day-to-day tasks and productivity (to-verify).

## known facts
- Ticket reference: T-1006.
- Reported symptom: "Everything is slow."
- Timing context: Windows 11 upgrade completed two days ago.

## Missing information to gather
- Specific workloads impacted (boot, sign-in, app launch, browser, file operations) (to-verify).
- Whether slowness is constant or periodic (to-verify).
- Device resource state during slowdown (CPU, memory, disk, network) (to-verify).
- Whether issue started immediately after upgrade or later (to-verify).
- Whether other upgraded devices show similar behavior (to-verify).
- Whether background sync/indexing/update activity is still running (to-verify).

## likely catagory
Post-upgrade Windows 11 performance degradation (to-verify).

## First diagnostic step
Capture a baseline from Task Manager during active slowness to identify the top resource bottleneck and whether the behavior is driven by a process, startup workload, or ongoing post-upgrade activity.