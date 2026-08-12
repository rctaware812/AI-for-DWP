# Windows 11 Intune Compliance Policy – Security Baseline Translation

**Author:** DWP Engineer  
**Date:** 2026-08-12  
**Platform:** Windows 11  
**Grace Period:** 7 days applied to all settings  

---

## Overview

This document translates the organisation's Windows 11 security baseline into exact Microsoft Intune compliance policy settings. Each requirement maps to the Intune UI name, the value to configure, and operational guidance for reducing false positives.

**Intune UI Path (as of latest known good):**  
`Microsoft Intune admin center (intune.microsoft.com) → Endpoint security → Device compliance → Policies → Create policy → Windows 10 and later`

> ⚠️ **UI Change Warning:** Microsoft renamed sections and reorganised the compliance blade in 2023–2024. Paths noted below reflect the current admin center layout. Always verify in your tenant as Microsoft updates the UI without versioned release notes.

---

## Requirement 1 – BitLocker Must Be Enabled on the OS Drive

| Field | Detail |
|---|---|
| **Setting Name** | `Require BitLocker` |
| **Intune UI Path** | Device Health → BitLocker |
| **Value** | `Require` |
| **Effect** | Enforces that BitLocker Drive Encryption is active on the OS (C:) drive. Devices without BitLocker enabled will be marked non-compliant after the grace period. |
| **False-Positive Risk** | BitLocker may be enabled but the encryption status reported to Intune lags if the device has not completed a full sync. Devices mid-encryption (encryption in progress) are reported as non-compliant until the process finishes. Virtual machines (e.g. AVD session hosts) may report non-compliant if the host hypervisor does not expose a TPM to the guest. |
| **Recommendation** | Pair this policy with a BitLocker configuration profile (Endpoint security → Disk encryption) to silently enable BitLocker before compliance evaluation. This avoids a race condition where the compliance check runs before the encryption profile has applied. |

---

## Requirement 2 – Secure Boot Must Be Enabled

| Field | Detail |
|---|---|
| **Setting Name** | `Secure Boot enabled` |
| **Intune UI Path** | Device Health → Secure Boot |
| **Value** | `Require` |
| **Effect** | Verifies that Secure Boot is active in device firmware (UEFI). Prevents unsigned boot loaders and root kits from loading before the OS. |
| **False-Positive Risk** | Older hardware in the estate may not support Secure Boot or may have it disabled in BIOS. Dual-boot devices (Linux alongside Windows) commonly require Secure Boot to be off. Legacy BIOS (MBR) devices always fail this check. |
| **Recommendation** | Run a hardware audit (Intune device report → Hardware → Secure Boot capable) before enabling. Create a separate compliance policy scoped to legacy hardware with Secure Boot set to `Not configured` if exemptions are required, and document the risk acceptance. |

---

## Requirement 3 – Minimum OS Build (N-1 Policy)

| Field | Detail |
|---|---|
| **Setting Name** | `Minimum OS version` |
| **Intune UI Path** | Device Properties → Operating system version → Minimum OS version |
| **Value** | `10.0.22621.2861` |
| **Effect** | Blocks devices running a Windows 11 build older than the N-1 approved release (22H2 build 22621.2861). Devices below this build are marked non-compliant and can be blocked from corporate resources via Conditional Access. |
| **False-Positive Risk** | Devices that have received the OS update but have not yet rebooted report the old build number until restart. Managed update rings that intentionally defer updates may flag large numbers of devices if the minimum version is set too aggressively. Devices in the deferral window will be non-compliant until the deferral expires and the update installs. |
| **Recommendation** | Align the minimum version with your Windows Update for Business deferral period. If your ring defers quality updates by 14 days, do not set the minimum to the absolute latest patch. The N-1 value (22621.2861) already provides one release of buffer. Review and update this value monthly after Patch Tuesday validation. |

> ⚠️ **UI Change Notice:** In some tenants the field label appears as `Minimum OS version` and in others as `Minimum OS required`. The underlying CSP is the same (`./DevDetail/OsVersion`). Verify the label in your tenant.

---

## Requirement 4 – Windows Defender Real-Time Protection Must Be On

| Field | Detail |
|---|---|
| **Setting Name** | `Microsoft Defender Antimalware` and `Real-time protection` |
| **Intune UI Path** | System Security → Defender → Microsoft Defender Antimalware → `Require` ; Real-time protection → `Require` |
| **Value** | Both set to `Require` |
| **Effect** | Confirms that Windows Defender Antivirus is running and real-time protection is active. Devices with Defender disabled or a third-party AV that has suppressed Defender will be flagged. |
| **False-Positive Risk** | Organisations that deploy a third-party AV (e.g. CrowdStrike, Trend Micro) in passive mode alongside Defender may see false positives if Defender's real-time protection is handed off to the third-party product. Windows Security Center (WSC) sometimes reports Defender as off when another AV takes primary status. |
| **Recommendation** | If a third-party AV is in use, verify that it registers correctly with Windows Security Center and that Defender is in passive mode (not fully disabled). If third-party AV is the standard, use the Microsoft Defender for Endpoint connector in Intune (Endpoint security → Microsoft Defender for Endpoint) to drive compliance from MDE threat signals instead of this setting. |

> ⚠️ **UI Change Notice:** The compliance blade previously listed these under `Windows Health attestation` and `Defender`. Microsoft consolidated them under `System Security` in 2023. If your tenant shows both locations, use `System Security`.

---

## Requirement 5 – Firewall Must Be Enabled for All Profiles

| Field | Detail |
|---|---|
| **Setting Name** | `Microsoft Defender Firewall` |
| **Intune UI Path** | System Security → Windows Firewall → Microsoft Defender Firewall |
| **Value** | `Require` |
| **Effect** | Enforces that Windows Defender Firewall is enabled across all three network profiles: Domain, Private, and Public. A device with any single profile disabled will be marked non-compliant. |
| **False-Positive Risk** | Third-party firewall products (e.g. Symantec Endpoint Protection) may disable the Windows Firewall for the profile they manage, causing non-compliance. Network appliance agents that modify firewall state at startup can cause transient non-compliance before the agent stabilises. |
| **Recommendation** | If a third-party firewall is in use and it disables Windows Firewall, document and raise a risk acceptance, or switch compliance evaluation to the third-party product's management console signal. For devices using only Windows Firewall, pair with a Firewall configuration profile (Endpoint security → Firewall) to enforce all three profiles proactively. |

---

## Requirement 6 – A PIN or Password Must Be Configured

| Field | Detail |
|---|---|
| **Setting Name** | `Require a password to unlock mobile devices` / `Password required` |
| **Intune UI Path** | System Security → Password → Require a password to unlock mobile devices → `Require` |
| **Value** | `Require` |
| **Supporting Settings** | Minimum password length: `8` ; Password type: `Alphanumeric` or `At least numeric digits` depending on PIN policy ; Maximum minutes of inactivity before password is required: `15` |
| **Effect** | Ensures the device has a PIN, password, or Windows Hello credential configured. Devices with no lock screen credential will be non-compliant. |
| **False-Positive Risk** | Shared kiosk devices and shared workstations configured without a user password (auto-logon) will always fail this check. Windows Hello for Business enrolled devices should satisfy this requirement but may briefly report non-compliant during initial Hello provisioning before the credential is written to the compliance report. |
| **Recommendation** | Exclude kiosk/shared devices from this policy using an AAD group and apply a separate kiosk compliance policy appropriate to their use case. Ensure Windows Hello for Business is deployed via configuration profile before the compliance policy is assigned, to avoid a provisioning gap. |

> ⚠️ **UI Change Notice:** In the Intune admin center, the label `Require a password to unlock mobile devices` applies to both PCs and mobile for Windows compliance policies. This label is a known UI artefact — it applies fully to Windows 11 desktops and laptops. Microsoft has indicated it may be relabelled in a future release.

---

## Requirement 7 – Device Must Not Be Jailbroken or Rooted

| Field | Detail |
|---|---|
| **Setting Name** | `Device threat level` (via Microsoft Defender for Endpoint integration) |
| **Intune UI Path** | Device Health → Device Threat Level → Device threat level |
| **Value** | `Secured` |
| **Effect** | Windows 11 does not have a direct "jailbroken" toggle in Intune compliance (that concept applies natively to iOS/Android). For Windows, the equivalent is MDE Machine Risk Score. Setting Device Threat Level to `Secured` (or `Low`) means any device with an active MDE threat signal — including tampered boot, rootkit detection, or policy bypass — is marked non-compliant. |
| **False-Positive Risk** | Devices not yet onboarded to Microsoft Defender for Endpoint will not have a risk score and may default to a non-compliant state depending on tenant configuration. Security researcher tools, penetration testing software, or forensic utilities installed on endpoint devices can trigger threat signals and cause false positives. |
| **Recommendation** | Ensure all devices are MDE-onboarded before activating this setting (use the MDE onboarding configuration profile). Set the connector in `Microsoft Intune admin center → Tenant administration → Connectors and tokens → Microsoft Defender for Endpoint` and enable `Connect Windows devices version 10.0.15063 and above to Microsoft Defender for Endpoint`. Use `Low` if `Secured` generates too many false positives in initial rollout, then tighten to `Secured` after baseline is established. |

> ⚠️ **UI Change Notice:** This setting requires the MDE–Intune connector to be active. Without it, the setting has no effect even if configured. The connector setup path has moved in recent admin center updates — verify at `Tenant administration → Connectors and tokens → Microsoft Defender for Endpoint`.

---

## Grace Period Configuration

| Setting | Value |
|---|---|
| **Grace period** | `7 days` |
| **Intune UI Path** | When creating or editing the compliance policy → Actions for noncompliance → Mark device noncompliant → Schedule (days after noncompliance): `7` |
| **Effect** | Devices that fall out of compliance are given 7 days before Conditional Access blocks resource access. This allows time for updates to install, reboots to complete, and helpdesk remediation without immediately locking users out. |
| **Recommendation** | Pair the grace period with an automated notification action: set `Send email to end user` at day 1, a reminder at day 5, and `Mark device noncompliant` at day 7. This ensures users are informed before access is blocked. |

---

## Summary Table

| # | Requirement | Intune Setting Name | Value |
|---|---|---|---|
| 1 | BitLocker on OS drive | Require BitLocker | Require |
| 2 | Secure Boot enabled | Secure Boot enabled | Require |
| 3 | Minimum OS build (N-1) | Minimum OS version | 10.0.22621.2861 |
| 4 | Defender real-time protection | Real-time protection | Require |
| 5 | Firewall all profiles | Microsoft Defender Firewall | Require |
| 6 | PIN or password configured | Require a password to unlock mobile devices | Require |
| 7 | Not jailbroken/rooted | Device threat level | Secured |
| – | Grace period | Actions for noncompliance → Mark device noncompliant | 7 days |

---

## UI Change Flags Summary

| Requirement | Flag |
|---|---|
| Req 3 – Minimum OS version | Label may appear as `Minimum OS required` in some tenants |
| Req 4 – Defender real-time protection | Previously under `Windows Health attestation`; now under `System Security` |
| Req 6 – Password | Label reads `Require a password to unlock mobile devices` — applies to PCs; expected to be relabelled |
| Req 7 – Jailbroken/rooted | Requires active MDE connector; connector path moved to `Tenant administration → Connectors and tokens` |

---

*Document owner: DWP Engineering | Review cycle: Monthly (post Patch Tuesday) | Next review: 2026-09-09*
