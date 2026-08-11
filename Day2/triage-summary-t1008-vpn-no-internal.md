# Triage Summary

## Summary (one line)
Ticket T-1008: VPN connects, but internal resources are unreachable after a Windows 11 upgrade.

## Impact (who/how many/ business urgency)
- Who: reporting user requiring VPN access to internal resources.
- How many: one reported user so far (to-verify).
- Business urgency: user may be unable to access key internal systems needed for work (to-verify).

## known facts
- Ticket reference: T-1008.
- Reported behavior: VPN connection succeeds.
- Reported behavior: internal resources are not reachable.
- Timing context: issue observed after Windows 11 upgrade.

## Missing information to gather
- Which internal resources are unreachable (file shares, intranet, apps, remote services) (to-verify).
- Whether DNS resolution for internal names works while VPN is connected (to-verify).
- Whether issue affects only this user/device or more upgraded devices (to-verify).
- VPN client/version and tunnel mode details (to-verify).
- Whether local internet remains reachable while VPN is connected (to-verify).
- Whether any post-upgrade network/security policy changes applied to the device (to-verify).

## likely catagory
VPN connected-but-no-internal-access routing/DNS/policy issue post-upgrade (to-verify).

## First diagnostic step
With VPN connected, test reachability to one known internal service by name and by address to quickly separate DNS resolution issues from broader routing/policy path issues.