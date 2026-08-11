# Triage Summary

## Summary (one line)
Ticket T-1005: Teams audio is not working on three machines in the same meeting room.

## Impact (who/how many/ business urgency)
- Who: users of the affected meeting room systems.
- How many: three machines reported in the same room.
- Business urgency: meeting collaboration is impaired for any sessions requiring audio in that room (to-verify).

## known facts
- Ticket reference: T-1005.
- Reported issue: Teams audio is dead.
- Scope: three machines.
- Location pattern: all in the same meeting room.

## Missing information to gather
- Whether input, output, or both audio paths are affected (to-verify).
- Whether issue is Teams-only or system-wide audio on those machines (to-verify).
- Shared peripheral details (dock, speakerphone, USB hub, AV controller) across room devices (to-verify).
- Whether recent room hardware/cabling/policy changes occurred (to-verify).
- Whether other meeting rooms are unaffected (to-verify).
- Exact user-observed symptoms/messages in Teams (to-verify).

## likely catagory
Meeting room endpoint/peripheral audio failure affecting Teams (to-verify).

## First diagnostic step
Test system audio playback and recording on one affected room machine outside Teams, then verify selected Teams audio devices to determine whether the fault is shared hardware/peripheral or Teams configuration.