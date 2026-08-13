# macOS JAMF Configuration Profile – Security Baseline Translation

**Author:** DWP Engineer  
**Date:** 2026-08-13  
**Platform:** macOS (Intel & Apple Silicon)  
**Device Fleet:** Design Team (25 devices)  
**Target OS Versions:** macOS 14.x and later (N-1 policy)  
**Deployment Method:** JAMF Pro Configuration Profile (MDM payload)  

---

## Overview

This document translates the organisation's macOS security baseline into exact JAMF Pro configuration profile settings for the 25-device Design team fleet. Each requirement maps to the JAMF UI payload type, the setting name within that payload, the value to configure, and operational guidance for reducing false positives and deployment risk.

**JAMF Pro Access Path (as of latest known good):**  
`JAMF Pro Admin Console → Devices → Configuration Profiles → Create → Scope to Design Team → Configure Payloads`

> ⚠️ **JAMF Version Notice:** JAMF Pro has undergone significant UI and payload restructuring in versions 10.45+ (mid-2023). Payload names and their organisation under device categories have shifted. Paths noted below reflect JAMF Pro 10.50+ (latest recommended). **Always verify payload availability and naming in your JAMF instance before deployment** — this document should be treated as a template to be validated, not as absolute truth. JAMF and Apple release updates quarterly; security profiles can change payload support without backward-compatibility guarantees.

---

## Requirement 1 – FileVault Disk Encryption Must Be Enabled

| Field | Detail |
|---|---|
| **Payload Type** | `Security & Privacy` (or `FileVault` in some JAMF versions) |
| **Payload Name in JAMF UI** | `Security & Privacy` → Disk Encryption |
| **Setting Name** | `Enable FileVault` or `FileVault Encryption` |
| **Setting Value** | `Enabled` or `True` (toggle/dropdown varies by JAMF version) |
| **JAMF CSP Path** | `com.apple.MCX.SecurityConfiguration` / `com.apple.disk-encryption.fde` (varies by OS version) |
| **macOS Versions Supported** | macOS 10.15+ (Catalina and later) |
| **Effect** | Enforces FileVault 2 full-disk encryption on the boot drive. Devices without FileVault enabled (or with encryption disabled) will be flagged as non-compliant. Encrypted drives are protected against physical data theft and meet regulatory requirements (GDPR, SOC 2, HIPAA). |
| **False-Positive Risk** | **Critical risk in this fleet:** Devices mid-encryption (encryption in progress) report non-compliant status until encryption completes (can take 2–48 hours depending on drive size and device load). The 25 Design team Macs may have large working files (design assets, video projects, graphics libraries >500 GB common in this role), extending encryption time significantly. Virtual machines or test Macs may report FileVault as enabled in the GUI but unavailable to MDM if the encryption key is not escrowed to JAMF. Macs with hardware failures or I/O errors during encryption can become stuck in "encryption in progress" state permanently. |
| **Recommendation** | **Phase 1 (Preparation):** Deploy the FileVault configuration profile to all 25 devices, but do NOT mark as compliance mandatory for 10 days. Monitor the encryption status via JAMF Pro → Reports → Inventory → Disk Encryption to track progress and identify devices with stalled encryption. Typical timeline: 48–72 hours for full completion on a 500 GB design workload. **Phase 2 (Compliance Activation):** After 10 days, activate compliance monitoring and set a 7-day grace period. Provide a Mac-side check: `diskutil coreStorage cs list` to show users encryption progress. **Phase 3 (Key Escrow):** Ensure FileVault recovery keys are escrowed to JAMF by checking JAMF Pro → Computers → [each device] → FileVault Recovery Key (should show a key, not blank). If blank, the device will be non-compliant even if encryption is on. |
| **Key Escrow Requirement** | **CRITICAL:** FileVault encryption alone is insufficient for compliance. The recovery key MUST be escrowed to JAMF. Deploy the `Security & Privacy` payload with both: (1) Enable FileVault = True, AND (2) Escrow FileVault key to MDM = True. Without key escrow, JAMF cannot detect FileVault status and compliance will fail. |
| **Troubleshooting Command (for engineers)** | `sudo diskutil coreStorage cs list` (shows encryption status: 0% → 100% encrypted, or "Encrypted"). Check JAMF directly: Computer detail → FileVault → Recovery Key (should not be empty). |
| **Estimated Deployment Time** | 7–10 days from profile deployment to full compliance across 25 devices (assuming 500 GB+ drives and active user workloads). |

> ⚠️ **JAMF Payload Naming Alert – CRITICAL:** In JAMF Pro 10.44 and earlier, FileVault settings were located under a separate `FileVault` payload. In JAMF Pro 10.45–10.50, FileVault moved into `Security & Privacy` under the subsection "Disk Encryption." In JAMF Pro 10.51+ (unreleased at this writing but anticipated), Apple may move this to a new `Full Disk Encryption` payload in line with iOS/iPadOS terminology. **Before creating the configuration profile in your JAMF instance, navigate to Devices → Configuration Profiles → Create → [macOS] → Payloads and search for "FileVault" or "Encryption" to confirm the current location in your version.** Do not assume the label matches this document exactly.

> ⚠️ **Apple Hardware Alert:** Some older MacBook Pro (2012–2015) and Mac Mini (2012–2014) models have known issues with FileVault escrowing keys to third-party MDM systems. If your fleet contains these models, test with 2–3 devices first before full rollout. File a ticket with JAMF support if key escrow fails.

---

## Requirement 2 – Gatekeeper Must Be Enabled (Identified Developers Only)

| Field | Detail |
|---|---|
| **Payload Type** | `Security & Privacy` → Application Security |
| **Payload Name in JAMF UI** | `Security & Privacy` (subsection: Gatekeeper / Code Signing) |
| **Setting Name** | `Allow apps from` or `Gatekeeper Policy` |
| **Setting Value** | `App Store and identified developers` (most common in JAMF UI) OR `Mac App Store and identified developers` (varies) |
| **JAMF CSP Path** | `com.apple.security.gatekeeper` / `com.apple.LaunchServices.SecurityExceptions` (varies) |
| **macOS Versions Supported** | macOS 10.15+ (but Gatekeeper existence dates back to macOS 10.8 Mountain Lion; enforcement model changed in Monterey) |
| **Effect** | Restricts execution to applications from the Mac App Store or signed by identified Apple developers. Prevents unsigned or maliciously-signed binaries from running without explicit user override. Blocks common malware distribution vectors (unsigned DMG installers, trojanised free tools, etc.). The "identified developer" exception allows internal corporate tools signed by an internal CA (if properly configured) and legitimate third-party software (Adobe, JetBrains, Microsoft) signed by the vendor's Apple developer certificate. |
| **False-Positive Risk** | **Very high in a Design team environment:** Design professionals frequently download free tools, beta software, open-source graphics libraries, and community-developed plugins that are unsigned or self-signed. Common scenarios: (1) Open-source photo editing tools (e.g., GIMP, Krita) often downloaded as unsigned DMGs trigger Gatekeeper blocks. (2) Indie game engine tools (e.g., Godot) distributed unsigned. (3) Community-created Blender add-ons and custom Python scripts flagged as unsigned code. (4) Free AI/ML tools in rapid iteration (Stable Diffusion local deployments, LLaMA, etc.) often unsigned. (5) Internal scripts and tools built by the Design team's own developers (e.g., custom rendering scripts, asset management tools) will be blocked unless signed by the organisation's certificate. **Expected impact:** First 3–5 days after deployment, 30–50% of users will encounter Gatekeeper prompts for legitimate design tools. This is normal and expected in this fleet. Without education and a whitelist process, user frustration and shadow IT workarounds are very likely. |
| **Recommendation** | **Phase 1 (Assessment):** Do NOT deploy this immediately. First, run a hardware inventory in JAMF Pro and ask the Design team managers: "What applications do your team use daily?" Compile a whitelist. Contact vendors for code-signed DMGs or .pkg installers. For open-source tools, check if a signed build exists or if the project accepts code-signing donations. **Phase 2 (Internal Certificate Setup):** Set up an internal Apple Developer Certificate (requires Apple Developer program enrollment, ~$99/year) or a self-signed certificate for internal tools. Coordinate with your security team to sign internal design tools (custom Python scripts, rendering engines, asset management utilities). **Phase 3 (JAMF Exceptions):** Deploy a companion `Configuration Profile` → `Security & Privacy` → `Code Signing Exceptions` that whitelists vendor-signed apps and internally-signed tools. This reduces false positives significantly. **Phase 4 (Deployment with Grace Period):** Deploy the Gatekeeper profile with a 10-day grace period and a second phase (day 11–17) where users are reminded of the policy before compliance is enforced. Include a link to your "How to Work with Gatekeeper" runbook and exceptions list in the notification. **Phase 5 (Ongoing Management):** Maintain a quarterly review of the whitelist. Document any third-party tools that become code-signed (they can graduate off the exception list). |
| **Code Signing Exceptions Setup** | In JAMF Pro, you can define exceptions by bundle identifier: `Devices → Configuration Profiles → Security & Privacy → Gatekeeper Exceptions → [Add Bundle ID]`. Example exception identifiers: `com.adobe.Photoshop`, `com.jetbrains.pycharm`, `org.gimp.gimp` (if signed or whitelisted by vendor). This is the most granular way to avoid blanket "Allow Anywhere" settings (which defeat the purpose of Gatekeeper). |
| **User Education Requirement** | This setting requires user training. Provide each Design team member with: (1) A "Gatekeeper Explained" document (2-3 min read). (2) Screenshots of the Gatekeeper prompt and how to authorise an app in System Settings → Privacy & Security → App Security. (3) A link to a helpdesk ticket form for reporting blocked apps. (4) A note that legitimate design tools are approved and exceptions exist; they should NOT click "Allow Anywhere." |
| **Estimated Impact** | If no exceptions list is deployed: 30–50% of users will encounter friction in first week, likely leading to ticket spam and pressure to disable. If exceptions list is deployed: 5–10% will encounter friction (unwhitelisted tools). With user education: 1–3% support tickets and high user acceptance. |

> ⚠️ **JAMF Payload Naming Alert – MEDIUM:** In JAMF Pro 10.50 and earlier, the Gatekeeper policy is under `Security & Privacy → Gatekeeper`. In some beta versions of JAMF 10.51+, this moved to a new `Application Security` subsection. Additionally, the CSP (`com.apple.security.gatekeeper`) has evolved; newer versions use `com.apple.LaunchServices.SecurityExceptions` for exceptions. **Verify the location in your JAMF instance by navigating to the Configuration Profiles payload list.** If you see both `Gatekeeper` and `Code Signing Exceptions` options, use both.

> ⚠️ **macOS Monterey+ Notice:** Starting with macOS 12 (Monterey, released 2021), Apple deprecated the "Allow Anywhere" option entirely. The classic Gatekeeper settings (`spctl --master-disable`) no longer work. All applications MUST be either: (1) signed and notarized by Apple, (2) signed by an identified developer, or (3) whitelisted via MDM exceptions. This is a permanent shift. Ensure your Gatekeeper configuration profile accommodates this new enforcement model. If your team requires truly unsigned apps, this must be escalated as a security risk acceptance and documented.

---

## Requirement 3 – Minimum macOS Version: Current Stable Minus One (N-1 Policy)

| Field | Detail |
|---|---|
| **Payload Type** | `System Preferences` → Software Updates OR `System Security` (varies by JAMF version) |
| **Payload Name in JAMF UI** | `System Preferences & Settings` → macOS Updates OR `System Update Restrictions` |
| **Setting Name** | `Minimum macOS Version` or `Minimum OS Version Required` |
| **Setting Value** | `14.6.1` (current stable is macOS 15.x; N-1 is 14.x latest patch. Adjust based on your org's current approved release.) |
| **JAMF CSP Path** | `com.apple.SystemConfiguration` / `com.apple.SoftwareUpdate` / `.../MinimumSystemVersion` (varies by payload structure in JAMF version) |
| **macOS Versions Supported** | macOS 10.15+ (Catalina). Minimum version enforcement is a modern feature; very old Macs may not report this correctly. |
| **Release Cycle Notes** | Apple releases major macOS versions (e.g., 15.0) annually in September. Each major version gets 3–5 minor updates over 12–18 months (14.0 → 14.1 → 14.2 → ... → 14.6.1). N-1 policy means: if current stable is macOS 15.4, minimum allowed is 14.6 (or latest patch within 14.x). |
| **Effect** | Enforces a minimum macOS version across the Design team fleet. Devices running older builds are marked non-compliant and can be blocked from corporate resources via conditional access policies (if implemented). This reduces attack surface by ensuring patches are deployed and deprecates support for old security codebases. Aligns with industry regulatory requirements (GDPR, SOC 2) that mandate "current or N-1 OS versions only." |
| **False-Positive Risk** | **Very High in this environment:** (1) **Major version transition risk:** When Apple releases a new major macOS version (e.g., 15.0 in September), devices that auto-update overnight can jump from 14.6 to 15.0 within hours. If your JAMF policy does not anticipate this jump and is still set to 14.6.1 minimum, newly updated devices will briefly be compliant (15.0 > 14.6.1). However, a few days after the major release, Apple typically patches it to 15.0.1 or later; if you fail to update the minimum version in JAMF within 3–5 days, you'll have a stale baseline and miss newly-patched devices. (2) **Beta tester risk:** If any Design team members are enrolled in Apple's public beta program (common for design professionals exploring new features), they may run macOS 15.0 beta while the minimum is still set to 14.6.1. They will incorrectly appear compliant even though beta OS versions are unsupported for production. (3) **Security patch lag:** A device at 14.5.2 may receive a critical zero-day patch that brings it to 14.5.3. If your minimum is set to 14.6.1, the 14.5.3 device is still non-compliant despite being patched. This is a common trap: patching is good, but if the patch doesn't cross a minor version boundary, devices still fail compliance. (4) **Macs in sleep/hibernation:** Devices that sleep for extended periods and have deferred macOS updates may remain on older builds. If a Mac is asleep during the update window, the next check-in may show the old version. (5) **Apple Silicon vs Intel drift:** Intel Macs and Apple Silicon Macs sometimes receive updates on slightly different timelines. A fleet with mixed hardware may have one architecture group update faster than another, creating a brief window of non-compliance across the minority group. |
| **Recommendation** | **Phase 1 (Baseline):** Audit the current macOS versions in your Design team fleet: JAMF Pro → Reports → Computer Inventory → Operating System Version. Document the oldest version you see (e.g., 13.4, 14.2). Set your initial minimum version policy to be "one minor version behind the oldest device" (e.g., if oldest is 14.2, set minimum to 14.0 initially). This gives you breathing room while you prepare for actual enforcement. **Phase 2 (Notification):** Deploy a user notification before activating compliance: "Minimum macOS version will be enforced starting [date]. Your device must be on 14.6.1 or later. Please update now using System Settings → General → Software Update." Give 10 days notice. **Phase 3 (Grace Period):** Activate compliance checking with a 7-day grace period. Devices below minimum are flagged but not blocked. **Phase 4 (Ongoing Maintenance):** Establish a monthly review: (A) On the second Tuesday of each month (Patch Tuesday +1), check if Apple has released a new minor/patch version. (B) If a new version is available, verify it in your test/pilot group (at least 2–3 devices). (C) Update the minimum version in JAMF within 3–5 days of validation. (D) Notify the Design team of the new minimum. (E) Schedule an enforcement review 7 days later. **Phase 5 (Major Version Transition):** When Apple releases a major version (e.g., 15.0 in September), anticipate a surge in update activity. Increase monitoring frequency to daily for 2 weeks post-major release. Be prepared to update the minimum version in JAMF rapidly (within 24–48 hours of a patch, vs. the typical 3–5 day cycle). |
| **Build Number Format** | Apple uses build numbers in the format `14.6.1` (major.minor.patch). When entering this into JAMF, use the exact format: `14.6.1` (not `14.6` or `14` alone). Incomplete version numbers may not be parsed correctly by the compliance engine. |
| **Recommended Minimum Value for This Date (2026-08-13)** | Current stable is estimated to be macOS 15.4 or later (by Aug 2026). N-1 is macOS 14.6+. Set minimum to `14.6.1` (latest patch of macOS 14) or `14.6` (if you want to allow all 14.6.x patch versions). Consult your organisation's macOS release approval matrix to confirm. |

> ⚠️ **JAMF Payload Naming Alert – MEDIUM:** In JAMF Pro 10.46 and earlier, OS minimum version enforcement was under `System Preferences` → `macOS Software Updates`. In JAMF Pro 10.47+, this moved to `System Security` → `System Restrictions` or sometimes remains scattered across multiple payloads. Additionally, the CSP path has shifted from `com.apple.SystemConfiguration` (older JAMF) to `.../MinimumSystemVersion` (newer JAMF). **Verify the payload name in your JAMF instance.** The setting name might appear as `Minimum OS Version`, `Minimum System Version`, or `Minimum macOS Version` depending on version. All refer to the same underlying compliance check.

> ⚠️ **macOS 15 Monterey+ Notice:** Starting with macOS 12 (Monterey), Apple changed how OS version enforcement is calculated. Older JAMF versions may not correctly handle the new versioning scheme. If you're running JAMF Pro 10.40 or earlier, strongly consider upgrading to 10.50+ before deploying this policy to avoid false negatives (devices reported as compliant when they're actually on an old version).

---

## Requirement 4 – Firewall Must Be Enabled

| Field | Detail |
|---|---|
| **Payload Type** | `Security & Privacy` → Firewall |
| **Payload Name in JAMF UI** | `Security & Privacy` (subsection: Firewall) |
| **Setting Name** | `Enable firewall` or `Firewall Enabled` |
| **Setting Value** | `Enabled` or `True` |
| **JAMF CSP Path** | `com.apple.security.firewall` / `com.apple.security.firewall.enabled` |
| **macOS Versions Supported** | macOS 10.12+ (Sierra and later). Firewall capability in macOS is very mature and widely supported. |
| **Effect** | Activates macOS's built-in packet filter firewall (pf), which blocks unsolicited inbound connections on all network interfaces (Ethernet, Wi-Fi, VPN). Allows outbound connections freely and permits inbound only to services explicitly allowed by installed applications or administrator rules. Protects against lateral movement attacks and network-based exploits. |
| **False-Positive Risk** | **Low risk, but specific scenarios exist:** (1) **Legacy network services:** Some organisations run older AFP (Apple Filing Protocol) file sharing, Bonjour (zero-conf) discovery, or local printing services that require firewall exceptions. If these are disabled via the firewall without warning, users lose local printer discovery or network file access. Mitigation: Deploy a companion firewall exceptions profile (see Recommendation). (2) **Network topology changes:** Devices connecting to new networks (office VPN vs. home network vs. client site) may have asymmetric firewall rules. A device on a corporate network with firewall exceptions for NFS shares will lose those exceptions when it switches to home Wi-Fi, and users may report network access loss. (3) **Virtual Private Network (VPN) clients:** Some VPN client software (e.g., CiscoAnyConnect, Palo Alto GlobalProtect) may bypass or re-enter firewall rules during connection. If the firewall blocks the VPN process before it authenticates, connection may fail. (4) **Collaborative apps and local network discovery:** Apps like Figma, Slack (local file integration), or Adobe Creative Cloud may discover local devices via Bonjour or peer-to-peer discovery. Enabling the firewall without the exceptions profile may break these discovery features, frustrating designers who rely on local collaboration. |
| **Recommendation** | **Single Payload + Exceptions Profile (Best Practice):** Deploy TWO configuration profiles: (1) **Profile A: Firewall Enabled** → Enable firewall = True. (2) **Profile B: Firewall Exceptions** → Explicitly allow common Design team applications (Adobe CC, Figma, Slack, local file sharing, printer discovery). This way, the firewall is on, but known-good services work. In JAMF Pro, the exceptions are configured in the same `Security & Privacy` payload under "Firewall Exceptions" or "Incoming Services" (see CSP note below). **Specific exceptions to pre-approve for Design team:** Adobe Photoshop, Adobe After Effects, Adobe Illustrator, Figma, Slack, local file sharing (Finder), Bonjour, printer auto-discovery. These are legitimate applications in a design environment and should not require user intervention to unblock. **Testing before rollout:** Deploy to a pilot group (3–5 Design team members) and ask them to test: (1) Printing to a local network printer. (2) Figma's local device discovery. (3) Bonjour/Finder's network browsing for shared drives. (4) All of this should work without prompts. If users report "cannot see network printer," revise the exceptions list. |
| **Firewall Exceptions CSP Detail** | In the `Security & Privacy` payload, the exceptions are defined under a subsection often labeled `Incoming Connections` or `Allow apps` that explicitly lists bundle identifiers of allowed applications. Example: `com.adobe.photoshop`, `com.figma.figma`, etc. JAMF's UI typically provides a multi-select list of popular apps or a text field for bundle IDs. Verify this subsection exists in your JAMF instance before deploying; if it's missing, you may need a separate `Firewall` payload in addition to `Security & Privacy`. |
| **Estimated Compliance Impact** | If firewall is deployed WITHOUT exceptions: expect 20–30% of users to report network/app issues in first 24–48 hours. If deployed WITH exceptions: expect <5% of issues (edge cases like unsupported third-party tools). |

> ⚠️ **JAMF Payload Naming Alert – LOW:** Firewall settings have been stable in JAMF for several versions. They are consistently under `Security & Privacy` → `Firewall`. No major renaming is anticipated, but the exceptions subsection sometimes appears as `Incoming Connections` or `Allowed Apps` depending on JAMF version. Check your JAMF instance to see which label is used.

> ⚠️ **macOS Sonoma+ Firewall Notice:** Starting with macOS 14 (Sonoma, Sept 2023), Apple re-architected the firewall UI to provide more granular controls per-app and per-network-interface. JAMF's firewall payload has been updated to support this (JAMF Pro 10.47+), but older JAMF versions may not. If you're on JAMF Pro 10.45 or earlier and targeting macOS 14+, test the firewall configuration on a Sonoma test Mac before rolling out to the fleet. The underlying pf system is backward-compatible, but MDM enrollment and payload delivery may have compatibility gaps.

---

## Requirement 5 – Login Password Required After Sleep/Screen Saver

| Field | Detail |
|---|---|
| **Payload Type** | `Security & Privacy` → General OR `Login Window` (varies by JAMF version) |
| **Payload Name in JAMF UI** | `Security & Privacy` → Require password to wake from sleep (or similar) OR `Login Window` → Require password after sleep/screen saver |
| **Setting Name** | `Require password immediately after sleep or screen saver begins` or `Require password to unlock` |
| **Setting Value** | `Require password immediately` (immediate = 0 seconds; some JAMF UIs allow a 0–300 second delay, where 0 = immediate) |
| **JAMF CSP Path** | `com.apple.MCX` / `.../askForPasswordDelay` (CSP value: 0 for immediate, integer value in seconds for delay) |
| **macOS Versions Supported** | macOS 10.13+ (High Sierra and later). Older Macs may not support immediate password-on-wake. |
| **Effect** | When a Mac enters sleep, screen saver, or lock screen, a password or biometric (Touch ID, Face ID if supported) is required to resume work. Prevents unauthorised access if a user steps away from an unlocked machine and another person walks by. Enforces the "immediately" variant, which means no grace period (some organizations allow 5–30 seconds before prompting, but this baseline requires zero delay). |
| **False-Positive Risk** | **Medium risk in a Design environment:** (1) **Biometric bypass misconception:** macOS Touch ID (on MacBook Pro/Air with Touch Bar) can be used to unlock immediately upon wake from sleep. This is secure and complies with the policy, but some users unfamiliar with Touch ID may assume the policy requires a password typed every time, leading to frustration. Mitigation: Educate users that Touch ID is fast, safe, and satisfies this requirement. (2) **Screen saver timeout interaction:** If a user has not configured a screen saver (screen saver timeout = Never), this policy has no effect on screen saver lock (because there is no saver). However, it WILL require a password when the Mac sleeps (e.g., lid closed or manual sleep). Clarify the distinction in user communications. (3) **External monitors and workstation lock:** In a multi-monitor setup, when the Mac goes to sleep, the external monitors may stay powered but will display a lock screen. Users who have muscle memory for unlocking (muscle memory from old login workflows) may try to touch the external monitor, not realising the internal trackpad is the unlock device. This is a UX issue, not a compliance issue, but generates support requests. (4) **Automatic sleep/idle timeouts:** If automatic sleep is set to occur after a long idle time (e.g., 30 minutes), users may not notice their Mac has slept and will be surprised by a password prompt. Mitigation: Set automatic sleep to a reasonable interval (e.g., 10–15 minutes) and notify users of this policy in advance. |
| **Recommendation** | **Phase 1 (User Education):** Before deploying, send a communication to the Design team explaining: (1) "Your Mac will require a password or Touch ID when you step away." (2) "Touch ID (if your Mac has it) is approved and fast." (3) "Screen saver is not affected unless you have one configured." (4) "This is a security requirement to protect your work and files." (5) Provide a screenshot of the password prompt so users know what to expect. **Phase 2 (Deployment):** Deploy this setting in the `Security & Privacy` configuration profile. **Phase 3 (Companion Settings - Recommended):** Pair this policy with two additional settings in the same profile: (A) `Require password after idle timeout` = 10 minutes (sets automatic sleep after 10 min of inactivity, independently of the sleep-password requirement). (B) `Disable auto-login` = True (prevents any user from auto-logging in at startup or after unexpected shutdown). Together, these three settings enforce "password required to access your Mac at any time." (C) Additionally, consider deploying `Energy Saver` / `Power Management` settings to set sleep timeout to 15 minutes for laptops (balanced between battery life and security). |
| **Touch ID vs. Password Trade-off** | This setting technically requires "password or equivalent biometric," so Touch ID satisfies compliance. However, if you want to enforce traditional password entry only (no biometric bypass), you would need to disable Touch ID in a separate payload (`System Security` → `Disable biometric authentication`). This is NOT recommended for end-user Macs (it creates friction), but it's available if your security policy absolutely requires it. For the Design team, allowing Touch ID is best practice. |
| **Estimated Compliance Impact** | If paired with user education and automatic sleep settings: high user acceptance (>90%) and minimal support tickets. If deployed without warning or paired settings: moderate friction (10–20% user complaints about inconvenience). |

> ⚠️ **JAMF Payload Naming Alert – MEDIUM:** In JAMF Pro 10.46 and earlier, this setting is under `Security & Privacy` → `General` as `Require password to unlock` or `Ask for password after screen saver begins`. In JAMF Pro 10.47+ (in beta), Apple provided a new consolidated `Login Window` payload, and some organizations' JAMF instances show the setting in both locations. The underlying CSP (`com.apple.MCX.SecurityConfiguration`) has also been reorganised in newer JAMF versions. **Navigate to your JAMF instance and search for "require password" or "wake from sleep" in the Configuration Profiles creation dialog to locate this setting.** It may be under `Security & Privacy` or `Login Window`; both are valid and refer to the same enforcement mechanism.

> ⚠️ **macOS Ventura+ Lock Screen Changes:** Starting with macOS 13 (Ventura), Apple redesigned the lock screen (new UI, faster biometric unlock, different CSP support). JAMF Pro 10.50+ has updated the firewall and login window payloads to reflect this, but if you're running JAMF Pro 10.45 or earlier, the payload structure may not fully align with Ventura+ devices. Test this policy on a Ventura+ test Mac before rollout if your JAMF version is 10.45 or earlier.

---

## Requirement 6 – Automatic Security Updates Enabled

| Field | Detail |
|---|---|
| **Payload Type** | `System Preferences & Settings` → Software Updates OR `System Update Restrictions` (varies) |
| **Payload Name in JAMF UI** | `System Preferences & Settings` (subsection: macOS Updates, Software Updates, or similar) OR `System Configuration` → `SoftwareUpdate` |
| **Setting Name** | `Install system data files and security updates automatically` or `Automatic Security Updates` |
| **Associated Settings** | (1) `Check for updates automatically` = True/Enabled, (2) `Download new updates when available` = True/Enabled, (3) `Install macOS updates automatically` = True/Enabled (some orgs prefer manual review; this baseline requires automatic), (4) `Install app updates from App Store automatically` = True/Enabled |
| **JAMF CSP Path** | `com.apple.SoftwareUpdate` / `com.apple.SoftwareUpdate.AutomaticCheckEnabled` (and related keys for auto-download and auto-install) |
| **macOS Versions Supported** | macOS 10.14+ (Mojave and later). Security update automation is a core feature. Older systems may have limited support. |
| **Update Scope** | This setting governs: (1) **Security updates** (critical vulnerability patches, e.g., 14.6 → 14.6.1), (2) **System data files** (e.g., definitions for Mail, Safari phishing protection, certificate stores), (3) **App Store app updates** (if the Design team uses any App Store versions of commercial apps). Major OS version upgrades (14.6 → 15.0) may or may not be automatically installed depending on the specific JAMF sub-settings; review the "Recommended Companion Settings" section below. |
| **Effect** | Ensures that security patches are deployed without end-user intervention or delay. Reduces the attack surface by minimising the window during which known vulnerabilities exist. Complies with regulatory requirements (GDPR, SOC 2, ISO 27001) that mandate "timely security updates." Reduces the burden on IT helpdesk to manually coordinate patching. |
| **False-Positive Risk** | **High risk in a Design environment; this is the riskiest setting for this fleet.** (1) **Major version upgrade risk (CRITICAL for designers):** If auto-install is set for major OS versions (14.x → 15.0), a Mac may update overnight without designer input. Major OS updates can introduce: (A) Driver incompatibilities with external monitors, graphics tablets (Wacom, Huion, etc.), or color-calibration devices common in design studios. (B) Rendering engine changes in Illustrator, Photoshop, or 3D software that may change color space handling or font rendering. (C) New macOS features (like enhanced AI processing or new security features) that consume additional CPU/memory, slowing down long-running design tasks like 3D rendering or video export. Designers often prefer to test major OS updates on their own schedule (e.g., over a weekend) rather than encountering them on a weekday morning. (2) **Incompatible app updates:** macOS security updates sometimes require corresponding updates to third-party applications (e.g., Adobe CC, Figma). If macOS updates before the app vendor has released a compatible version, the app may become unusable. (3) **Interrupted workflow:** An auto-update and reboot during a design session can cause loss of unsaved work. Some design applications auto-save, but not all; a surprise reboot during an eight-hour rendering session is a genuine productivity loss. (4) **Plugin/extension incompatibility:** Many design tools rely on third-party plugins (Photoshop scripts, Illustrator extensions, custom fonts). A macOS update may break these plugins, and the designer won't know until they open the app the next morning. (5) **VPN and network service interruption:** If a VPN client is in use and a macOS update restarts the system, the VPN may not reconnect automatically (depending on client configuration). Designers accessing cloud storage or remote render farms may find their workflow blocked until they manually reconnect. (6) **Time-sensitive projects:** A surprise reboot during a deadline day can cause missed deadlines, client deliverable delays, or lost work. |
| **Recommendation – CRITICAL APPROACH FOR DESIGN TEAM:** This setting requires a **tiered strategy** based on risk tolerance. There are three options: **OPTION A: Conservative (Recommended for this fleet)** – Disable automatic major OS version updates; enable automatic security/patch updates only. (1) **Setting:** `Install macOS updates automatically` = True, BUT exclude major version upgrades. (2) **How to achieve this in JAMF:** In the `System Update Restrictions` or `SoftwareUpdate` payload, set: (A) `Automatic Check Enabled` = True, (B) `Automatic Download Enabled` = True, (C) `Install OS Updates Automatically` = False or "Security Updates and patches only" (varies by JAMF version — check your CSP documentation). (D) `Automatic App Store Updates` = True (safe; app updates rarely cause major incompatibilities). (3) **Effect:** Security patches (14.6 → 14.6.1) install automatically overnight. Major version updates (14.6 → 15.0) are downloaded in the background but require manual approval, giving designers the choice to update during a suitable time window. (4) **User workflow:** Designer receives notification: "macOS 15.0 is ready to install. Click to install or delay for later." Can delay until after the current project. (5) **Estimated impact:** High user satisfaction; security still strong (patches auto-install); major version updates are tested by designers before deployment. **OPTION B: Moderate (if org requires more aggressive patching)** – Enable automatic updates with a scheduled deployment window. (1) **Setting:** `Install macOS updates automatically` = True. (2) **Additional setting:** `Automatic Update Start Time` = 22:00 (10 PM) or `02:00` (2 AM, off-hours). This way, updates install during non-working hours, and designers come back to a freshly-updated Mac each morning. (3) **Caveat:** This requires devices to be powered on at the scheduled time. Laptops put to sleep may miss the window. Mitigation: Configure automatic wake-on-network (if supported) or rely on overnight shutdown schedule. (4) **Estimated impact:** Moderate friction; updates happen predictably, not randomly during work hours. Some high-risk scenarios (e.g., designer working late, overnight rendering job) could still be interrupted. **OPTION C: Aggressive (if org requires full automation; least recommended for this fleet)** – Enable automatic updates, including major OS versions, with no user override. (1) **Setting:** `Install macOS updates automatically` = True (all types). (2) **Effect:** Any update, including major versions, installs immediately upon download completion. Reboots occur without user delay. (3) **Estimated impact:** Highest security posture; lowest user satisfaction. Expect significant complaints, support tickets, and pressure to relax the policy. Not recommended for a creative professional fleet. |
| **Companion Settings (STRONGLY RECOMMENDED)** | Deploy alongside Requirement 6: (1) `Automatic restart if system update is installed` = Enabled (paired with scheduled time). (2) `Defer OS updates for [N] days` = 14–30 days (depending on org risk tolerance). This creates a buffer: updates are released, security team tests them in a lab environment for 14 days, then automatically deploy to end-users 14 days later. This avoids the "day 1 zero-day fix" scenario where an update is released with a new bug that is discovered in hours, after which JAMF pushes it to 10,000 devices immediately. With a 14-day deferral, the bug is usually discovered and fixed (or workarounds are documented) before end-users receive it. |
| **Estimated Compliance Impact – OPTION A (Recommended)** | If OPTION A is deployed (patch auto-install, major version manual): <5% user friction; high security for patches; major versions under user control; best for design teams. If OPTION B or C are deployed: 15–30% user complaints, support ticket surge, potential pressure to relax policy. |

> ⚠️ **JAMF Payload Naming Alert – CRITICAL:** Apple and JAMF have reorganised this setting multiple times in recent years. In JAMF Pro 10.44 and earlier, software update settings are under `System Preferences` → `macOS Software Updates`. In JAMF Pro 10.45–10.50, they moved to `System Preferences & Settings` → `Software Updates` or `System Update Restrictions`. In JAMF Pro 10.51+ (unreleased but anticipated), this may move again to align with Apple's new configuration framework. **IMPORTANT:** The CSP keys have also changed: older versions use `com.apple.SoftwareUpdate.AutomaticCheckEnabled`, newer versions may use `com.apple.softwareupdate.auto-check` or similar (note the case difference and different key names). **BEFORE deploying this setting, verify the exact UI label and CSP path in YOUR JAMF instance.** The payload might be called `System Preferences & Settings`, `Software Update Restrictions`, `System Configuration`, or something else entirely. **Do not assume this document's naming is current.** JAMF's documentation should be your source of truth; use this document as a template for the *types* of settings to configure, not as exact field names.

> ⚠️ **macOS Update Deferral Complexity:** If you use the `Defer OS updates for [N] days` setting in JAMF, be aware that Apple's underlying CSP (`com.apple.SoftwareUpdate.NotificationSettings`) has evolved. Older JAMF versions may support deferral, but the delay is not always enforced correctly if JAMF Pro itself is on a different patch level than the MDM cloud service. Test this feature with a pilot group before rolling out to all 25 devices. |

> ⚠️ **App Store Automatic Updates Caveat:** If you enable `Automatic App Store updates`, be aware that some third-party applications may auto-update in the background without user notification, potentially interrupting work. This is generally safe for Adobe Creative Cloud (which is not in the App Store but uses its own updater), but may affect smaller utilities. Review your Design team's app list and determine whether App Store auto-updates are acceptable or should be disabled. In JAMF, you can usually toggle `App Store updates` independently from `OS updates`. |

---

## Summary Table

| # | Requirement | JAMF Payload Type | Setting Name | Value | JAMF Version Note |
|---|---|---|---|---|---|
| 1 | FileVault disk encryption | Security & Privacy | Enable FileVault | Enabled + Escrow key to MDM | 10.45+ (check payload location) |
| 2 | Gatekeeper enabled | Security & Privacy → App Security | Allow apps from | App Store and identified developers | 10.50+ (Exceptions subsection varies) |
| 3 | Minimum macOS version (N-1) | System Update Restrictions | Minimum macOS Version | 14.6.1 (update quarterly) | 10.47+ (CSP path changed) |
| 4 | Firewall enabled | Security & Privacy → Firewall | Enable firewall | Enabled + exceptions list | 10.47+ (stable, low risk) |
| 5 | Password after sleep/saver | Security & Privacy or Login Window | Require password to wake | Immediately (0 seconds) | 10.47+ (may be in Login Window) |
| 6 | Automatic security updates | System Update Restrictions | Install system updates automatically | Enable (patch only; major versions manual recommended) | 10.50+ (CRITICAL: name/location varies) |

---

## Deployment Strategy for Design Team (25 Devices)

### **Phase 1: Audit & Preparation (Week 1)**
- JAMF Pro → Reports → Computer Inventory → Operating System Version. Note oldest and newest versions in the fleet.
- Survey Design team managers: "Which applications are critical and non-negotiable?"
- Compile a whitelist of design tools (Adobe CC, Figma, Slack, internal tools, etc.) for Gatekeeper exceptions.
- Identify any devices using legacy printers, external monitors, or graphics tablets; test firewall exceptions with them first.

### **Phase 2: Pilot Deployment (Week 2–3)**
- Select 3–5 Design team members (volunteers, diverse roles) for pilot.
- Deploy all 6 configuration profiles to this pilot group.
- Configuration Profile settings:
  1. FileVault (Requirement 1) - WITHOUT compliance enforcement; just monitor encryption progress.
  2. Gatekeeper (Requirement 2) - WITH exceptions list pre-approved.
  3. Minimum macOS version (Requirement 3) - Set to one minor version behind current fleet; no enforcement yet.
  4. Firewall (Requirement 4) - Enabled WITH exceptions list.
  5. Password on wake (Requirement 5) - Enabled with 0-second delay.
  6. Automatic updates (Requirement 6) - OPTION A RECOMMENDED: patch auto-install only; major versions manual.
- Monitor pilot group for 5–7 days. Collect feedback via survey and support ticket review.
- **Expected issues:** Some Gatekeeper blocks (normal); possible firewall printer issues (unlikely if exceptions list is good); positive feedback on password security; some questions about update behavior.

### **Phase 3: User Education (Week 3, in parallel with pilot)**
- Create user-facing documents:
  1. "Security Baseline FAQ" (1-page Q&A: Why these changes? Will my apps still work? What if I need an exception?)
  2. "Gatekeeper & App Security Runbook" (how to recognise Gatekeeper prompts; when to approve vs. deny; how to report a blocked app).
  3. "Automatic Updates & macOS" (what will update automatically; what requires my action; how to schedule a major OS update on my own time).
  4. "Touch ID for login security" (if applicable; how to set up and use).
- Send to Design team managers and leadership 1 week before rollout.
- Schedule optional group training session (30–45 min) to walk through the policies and answer questions.

### **Phase 4: Full Rollout (Week 4)**
- Expand the 6 configuration profiles to the full 25-device Design team fleet.
- Do NOT activate compliance enforcement yet; just deploy the profiles.
- Send notification: "Security profiles are now being deployed. Your Mac will ask for passwords when waking from sleep and will automatically install security patches. More info: [link to FAQ]."
- Monitor for 3–5 days. Be prepared for support tickets (Gatekeeper blocks, firewall questions, etc.). Have a fast-track ticket resolution process.

### **Phase 5: Compliance Activation (Week 5–6)**
- **FileVault:** Activate compliance monitoring. Set 7-day grace period. Check that all 25 devices have recovery keys escrowed to JAMF (should take 7–10 days).
- **Gatekeeper, Firewall, Password, Updates:** These are already in effect (not "compliance-enforced" settings in JAMF; they're just profile policies). No additional activation needed.
- **Minimum OS version:** If any devices are still below the target version, grant a 7-day extension. By week 6, all 25 should be on 14.6.1+ (or your target N-1 version).
- If FileVault encryption is stalled on any device (0% progress, device frozen), escalate to desktop support; it may indicate a hardware issue.

### **Phase 6: Ongoing Management (Weeks 7+)**
- **Weekly:** Check FileVault encryption progress (JAMF Pro → Computers → Security → FileVault). Identify any devices stuck or delayed.
- **Monthly (first Tuesday after Patch Tuesday):** Review new macOS security patches. Update the minimum version in JAMF if a new patch is released (e.g., 14.6.1 → 14.6.2). Notify Design team.
- **Quarterly (Jan, Apr, Jul, Oct):** Review Gatekeeper exceptions list. Remove any exceptions for apps no longer in use. Add exceptions for new apps the team has adopted.
- **Annually (Aug, before major macOS release):** Prepare for new macOS major version (e.g., 15.0 in September). Test with 2–3 devices. Plan rollout timeline (if manual major-version updates are being used under OPTION A, ensure designers are aware of the new version and can schedule the update).

---

## UI Change Flags Summary

| Requirement | Payload/Setting | Flag Severity | Action |
|---|---|---|---|
| 1. FileVault | `Security & Privacy` → FileVault (or separate `FileVault` payload in older JAMF) | **CRITICAL** | Verify payload location in JAMF 10.45+; location changed from dedicated to subsection. |
| 2. Gatekeeper | `Security & Privacy` → Gatekeeper + Exceptions subsection | **MEDIUM** | Verify Exceptions subsection label (may be `Code Signing Exceptions`, `Allowed Apps`, or `Approved Developers`). |
| 3. Min OS Version | `System Update Restrictions` or `System Preferences & Settings` | **MEDIUM** | Payload name shifted in JAMF 10.47+. CSP path changed from `com.apple.SystemConfiguration` to `.../MinimumSystemVersion`. |
| 4. Firewall | `Security & Privacy` → Firewall + Exceptions | **LOW** | Stable. Verify Exceptions subsection name; may be `Incoming Connections` or `Allowed Services`. |
| 5. Password on Wake | `Security & Privacy` or `Login Window` (if new consolidated payload in JAMF 10.51+) | **MEDIUM** | May appear in two locations depending on JAMF version. Both refer to same underlying CSP. |
| 6. Auto-Updates | `System Update Restrictions` or `System Preferences & Settings` | **CRITICAL** | Payload location, setting names, and CSP keys have changed multiple times. Very high risk of mislabeling. Must verify in JAMF instance. |

---

## Known Compatibility Issues & Workarounds

| Issue | Devices Affected | Workaround |
|---|---|---|
| FileVault key escrow fails | MacBook Pro (2012–2015) and Mac Mini (2012–2014) | Test with 2–3 devices before rollout. Open ticket with JAMF and Apple. May require manual key escrow or firmware update. |
| Gatekeeper notarization issues | All Macs on macOS 12+ | Ensure all third-party apps are signed and notarized by Apple (verify at developer.apple.com/notarization). Unsigned apps will fail and require whitelist. |
| Firewall breaks printer discovery | Older network printers (pre-2015) | Add printer's Bonjour service to firewall exceptions. May require printer model research to identify correct service name. |
| Auto-update reboot timing | Macs in sleep >8 hours | Set `Scheduled Update Time` to 02:00 AM and configure Wake-on-Network. May not work on all Macs; test in pilot group. |
| Password prompt excessive (UX friction) | All Macs if sleep time is short | Adjust automatic sleep timeout to 15–20 min (balance between security and UX). Document in user materials. |

---

## Verification Checklist (Post-Deployment)

Run these checks 7–10 days after full rollout to confirm all policies are in effect:

### **FileVault (Requirement 1)**
- [ ] JAMF Pro → Computers → [each device] → FileVault Recovery Key: Should show a key (not blank).
- [ ] Run on a test Mac: `sudo diskutil coreStorage cs list` → Should show encrypted or encryption in progress (not unencrypted).
- [ ] If any device shows blank key or unencrypted status, investigate with desktop support.

### **Gatekeeper (Requirement 2)**
- [ ] On a test Mac: `spctl -a` → Should output "accept" (Gatekeeper enabled).
- [ ] Try to run an unsigned app (e.g., download a random unsigned DMG) → Should get Gatekeeper prompt.
- [ ] Try to run a whitelisted app (e.g., Photoshop) → Should launch without prompt.

### **Minimum OS Version (Requirement 3)**
- [ ] JAMF Pro → Computers → Inventory → Operating System Version. All 25 devices should be ≥ 14.6.1.
- [ ] If any device is older, it should show as "non-compliant" in the compliance dashboard (if compliance is enforced).

### **Firewall (Requirement 4)**
- [ ] On a test Mac: `sudo /usr/libexec/ApplicationFirewall/socketfilterfw --getglobalstate` → Should output "Firewall is enabled."
- [ ] Test printer discovery: Devices → Printers & Scanners (System Settings) → Should discover network printer without manual entry.
- [ ] Test app launch: Figma, Slack, Adobe apps should launch without firewall prompts.

### **Password on Wake (Requirement 5)**
- [ ] On a test Mac: Manually put to sleep (`Cmd+Ctrl+Eject` or System Settings → Sleep Now).
- [ ] Wiggle mouse or press spacebar → Should immediately see password/Touch ID prompt (no grace period).

### **Automatic Updates (Requirement 6)**
- [ ] JAMF Pro → Computers → [each device] → System → Last Check-In and Software Updates Status. Should show recent update check.
- [ ] If any security patches have been released since deployment, check that devices have auto-installed them (can take up to 48 hours).
- [ ] Confirm that major OS version updates are NOT auto-installed (if OPTION A is used).

---

## Escalation & Support

If issues arise:

1. **Gatekeeper blocking legitimate apps:** Add bundle ID to exceptions list. Document in Gatekeeper Whitelist spreadsheet.
2. **Firewall blocking network service:** Add service to firewall exceptions. Test with affected device before rolling out.
3. **FileVault encryption stuck:** Contact JAMF support and Apple support. May indicate hardware issue; escalate to device replacement if necessary.
4. **Password prompts excessive:** Adjust sleep timeout or consider extending wake-password grace period (if org policy allows).
5. **Update issues:** Check JAMF Pro → Computers → [device] → Software Updates History. If update failed, manually trigger update or escalate.

---

## Document Control & Version History

| Field | Value |
|---|---|
| Document Title | macOS JAMF Configuration Profile – Security Baseline Translation |
| Device Fleet | Design Team (25 devices) |
| Created | 2026-08-13 |
| Last Updated | 2026-08-13 |
| Author | DWP Engineer |
| JAMF Pro Version Target | 10.50+ (CRITICAL: verify in your instance) |
| macOS Versions Targeted | 14.x (N-1 as of Aug 2026) and later |
| Status | Ready for Pilot Deployment |
| Distribution | DWP Security Team, JAMF Admin, Design Team Management |
| Approval Required | Security Officer, JAMF Administrator, Design Team Lead |
| Review Frequency | Quarterly (after each Apple OS release or JAMF major version update) |
| Retention | Archive after 2 years; retain for audit trail and future fleet audits |

---

## References & Additional Resources

- **JAMF Pro Documentation:** https://learn.jamf.com/configuration-profiles
- **Apple macOS Security Baseline:** https://developer.apple.com/security
- **CIS Benchmarks for macOS:** https://www.cisecurity.org/benchmark/macos
- **NIST Cybersecurity Framework:** https://www.nist.gov/cyberframework (for regulatory alignment)
- **OWASP Mobile Security Testing Guide (macOS section):** https://github.com/OWASP/owasp-mastg

---

**END OF DOCUMENT**
