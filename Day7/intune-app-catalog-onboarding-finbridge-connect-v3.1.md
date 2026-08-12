# DWP Step-by-Step Guide: Add a Windows App to Intune App Catalog (Pre-Phased Rollout)

Author: DWP Engineer  
Date: 2026-08-12  
Worked example app: FinBridge Connect v3.1 (.intunewin)

---

## Purpose

Use this guide to add a Windows application into the Intune app catalog correctly before any phased rollout begins.

This guide is written for engineers with no prior Intune app deployment experience.

---

## Worked Example Inputs (Use Throughout)

1. App name: FinBridge Connect
2. Version: 3.1
3. Package type: .intunewin
4. Install command: FinBridgeConnect_Setup.exe /silent
5. Uninstall command: FinBridgeConnect_Setup.exe /uninstall /silent
6. Detection method: Registry value
7. Detection path: HKLM\SOFTWARE\FinBridge\Connect
8. Detection value name: Version
9. Detection value data: 3.1
10. Fleet context: 10,000 Windows 11 endpoints
11. Priority context: Finance team (500 users) by end of week 1
12. Constraint context: Around 5% of devices have 4 GB RAM and may struggle with v3.1
13. Rollback option: FinBridge Connect v3.0 remains available in Intune catalog

---

## 1. Where to Add an App in Intune

1. Sign in to Microsoft Intune admin center.
2. Navigate to Apps -> Windows.
3. Select Add.

UI label variation note: Menu labels can differ by tenant version, portal experience, or language pack. If you do not see Apps -> Windows -> Add exactly, locate the equivalent Add app workflow under the Apps area and verify live in your tenant.

4. In App type, select based on package source:
   - For .intunewin package: select Windows app (Win32).
   - For Microsoft Store-delivered app: select Microsoft Store app (new) or your tenant equivalent.
   - For a URL shortcut: select Web link.

UI label variation note: Some teams informally call .intunewin a LOB app, but in most current tenants the selectable app type is shown as Windows app (Win32). Always trust the live app-type labels in your tenant.

---

## 2. Required Fields for a Windows LOB/Win32 App Creation

Follow the Add app wizard pages in order.

### 2.1 App Information

1. Upload the .intunewin package when prompted.
2. Enter Name: FinBridge Connect v3.1.
3. Enter Description: Example text - Finance productivity application for secure bridge workflows.
4. Enter Publisher: FinBridge.
5. Enter App version: 3.1.

UI label variation note: Field names such as App version or Display version can vary. Confirm equivalent fields in your tenant and populate all required metadata before continuing.

### 2.2 Program

1. Install command:
   FinBridgeConnect_Setup.exe /silent
2. Uninstall command:
   FinBridgeConnect_Setup.exe /uninstall /silent
3. Install behavior (context):
   - System context: installs for device, typically used for machine-wide enterprise apps.
   - User context: installs in user context, only use when app specifically requires it.
4. For this worked example, select System unless vendor documentation requires User.

UI label variation note: The Install behavior control may appear as Install as system, Install as user, or Context. Verify your tenant wording and confirm chosen context with vendor install guidance.

### 2.3 Requirements

1. Operating system architecture:
   - Select x64 at minimum (and x86 only if explicitly supported).
2. Minimum operating system:
   - Select a Windows 11 baseline aligned to your estate policy (example: Windows 11 22H2 or later).
3. Optional memory/performance planning:
   - Because 5% of devices have 4 GB RAM risk, plan a pilot exclusion or dedicated test group for low-memory devices before broad assignment.

UI label variation note: Requirement labels and available OS version options can vary by tenant and portal release. Validate against your tenant pick-lists before saving.

### 2.4 Detection Rules (How Intune Confirms Installation)

Detection rule options generally include:
1. Registry rule
2. MSI product code rule
3. File or folder existence/version rule

For FinBridge Connect v3.1, configure Registry detection:
1. Rule type: Registry
2. Key path: HKLM\SOFTWARE\FinBridge\Connect
3. Value name: Version
4. Detection method/operator: String equals
5. Expected value: 3.1

UI label variation note: Operator labels can appear as Equals, String comparison, or Match exactly. Verify the resulting logic is Version equals 3.1.

### 2.5 Return Codes (Install Exit-Code Interpretation)

1. Review default return codes in the wizard.
2. Confirm success and soft reboot handling are correct for the installer.
3. Common baseline mapping:
   - 0 = Success
   - 3010 = Soft reboot required
   - 1641 = Hard reboot initiated/success with restart
4. Mark unknown non-zero codes as failure unless vendor documentation states otherwise.
5. If FinBridge vendor docs define custom success codes, add them explicitly.

UI label variation note: Return code categories and labels can vary slightly. Validate each mapped code category before completing the wizard.

---

## 3. Assignment Basics (Before Phased Rollout)

1. Required assignment:
   - Intune pushes install automatically to targeted users/devices.
2. Available assignment:
   - App is offered in Company Portal; user installs on demand.
3. Uninstall assignment:
   - Intune removes app from targeted users/devices.

Why pilot first, not all 10,000 endpoints directly:
1. Limits blast radius if install, detection, or performance issues appear.
2. Protects Finance week-1 priority by validating early with controlled groups.
3. Allows special handling for 4 GB RAM devices that may struggle with v3.1.
4. Preserves rollback control (v3.0 available) if failure trend appears.

Recommended initial assignment approach for this app:
1. Create Test group (IT engineering devices).
2. Create Pilot group (small business cohort, then Finance pilot subset).
3. Assign as Required only to Test group first.
4. After validation, assign as Required to Finance pilot (not all Finance at once).
5. Keep broad fleet assignments blocked until pilot success criteria are met.

UI label variation note: Assignment blades can appear as Assignments, Included groups, Excluded groups, and Availability. Confirm equivalent controls in your tenant.

---

## 4. Verification Steps

### 4.1 Confirm App Appears Correctly in Catalog

1. Go to Apps -> Windows -> All apps.
2. Search for FinBridge Connect v3.1.
3. Open app record and verify:
   - App metadata (name, publisher, version)
   - Program commands
   - Requirements
   - Detection rule
   - Return codes
   - Assignment scope

UI label variation note: All apps may be labeled as App list or similar. Verify the equivalent app inventory view in your tenant.

### 4.2 Check Install Status on an Assigned Test Device

1. Open the app record.
2. Navigate to Monitor -> Device install status (or equivalent).
3. Filter to your test device(s).
4. Confirm reported state and last check-in time.
5. Cross-check on endpoint:
   - App installed locally.
   - Registry value exists: HKLM\SOFTWARE\FinBridge\Connect\Version = 3.1.

UI label variation note: Monitor and status report labels vary by tenant and UI generation. Verify equivalent status report pages in your environment.

### 4.3 Interpret Common Status Values

1. Installed:
   - Intune detected app as installed and detection rule matched (Version = 3.1).
2. Failed:
   - Install command failed, timed out, detection did not match, or return code mapped to failure.
3. Not applicable:
   - Device/user does not meet assignment or requirements (for example unsupported OS architecture/version, excluded group, or non-targeted context).

Operational note:
1. If many devices show Not applicable unexpectedly, re-check requirements and assignments first.
2. If many devices show Failed, review installer logs, return code mapping, and detection rule accuracy before expanding scope.

---

## 5. Completion Checklist (Do Not Start Phased Rollout Until All Pass)

1. App record for FinBridge Connect v3.1 exists in Intune catalog.
2. Install and uninstall commands are entered exactly.
3. Detection rule validates registry version 3.1 exactly.
4. Return code mapping is reviewed and confirmed.
5. App assigned only to Test/Pilot groups initially.
6. At least one assigned test device reports Installed.
7. No unresolved Failed trend in pilot.
8. Low-memory (4 GB RAM) behavior has been tested or explicitly ring-fenced.
9. Rollback path to v3.0 is confirmed available in catalog.

---

## 6. Handover Note for Phased Rollout Planning

After this catalog onboarding guide is completed, proceed to phased rollout planning and ring deployment execution. Do not assign FinBridge Connect v3.1 to the full 10,000-device fleet until pilot verification and Finance priority outcomes are confirmed.
