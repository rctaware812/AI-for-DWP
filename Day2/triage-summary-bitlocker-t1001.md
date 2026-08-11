# Triage Summary

## Summary (one line)
Ticket T-1001: A new Windows 11 laptop prompts for the BitLocker recovery key at every boot.

## Impact (who/how many/ business urgency)
- Who: reporting end user with the new Windows 11 laptop.
- How many: one device/user reported so far (to-verify).
- Business urgency: recurring pre-login recovery prompt blocks normal startup flow and can prevent timely access to work systems (to-verify).

## known facts
- Ticket reference: T-1001.
- Device context: new Windows 11 laptop.
- Reported behavior: BitLocker recovery key prompt appears every boot.

## Missing information to gather
- Whether the user can successfully enter the recovery key and complete boot each time (to-verify).
- When the behavior started: first boot only, after setup, or after an update/change (to-verify).
- Whether any recent firmware, BIOS/UEFI, TPM, secure boot, docking, or hardware changes occurred (to-verify).
- Whether this affects only this laptop or multiple newly deployed laptops (to-verify).
- Whether the device is domain/Azure AD joined and compliant in management tooling (to-verify).
- Whether recovery key escrow is confirmed and accessible to support channels (to-verify).
- Any on-screen message details accompanying the recovery prompt (to-verify).

## likely catagory
Endpoint security / BitLocker startup recovery-loop behavior (to-verify).

## First diagnostic step
Verify the user can complete one successful boot with a valid recovery key, then collect the exact on-screen recovery prompt details and check for recent device security-state changes (for example firmware/TPM-related changes) before further remediation.