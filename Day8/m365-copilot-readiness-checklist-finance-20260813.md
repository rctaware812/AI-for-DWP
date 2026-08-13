# Microsoft 365 Copilot Readiness Checklist — Finance Department
**Date:** 2026-08-13  
**Scope:** Finance department, ~200 users  
**Sensitivity:** High — payroll, board packs, M&A documents, client financial data  
**Prepared by:** DWP Engineer

> **Priority note:** Permissions and oversharing remediation is the highest-risk workstream for this department. Copilot surfaces content that the signed-in user can already access — unaudited 2019-era permissions mean Copilot could expose payroll, M&A, or board-pack content to users who should not see it. **Complete Section 2 before assigning any Copilot licences.**

---

## Section 1 — Licensing Prerequisites

- [ ] Confirm all ~200 Finance users hold an active **M365 E5** licence (`Microsoft 365 admin centre > Users > Active users > Export`)
- [ ] Confirm **Microsoft 365 Copilot add-on** licences are procured in sufficient quantity for the Finance rollout wave
- [ ] Assign Copilot add-on licences to the **pilot group only** — do not assign broadly until Sections 2 and 3 are fully signed off
- [ ] Verify no Finance users are on legacy E3 or F-series licences that would block Copilot eligibility

---

## Section 2 — SharePoint & OneDrive Permissions and Oversharing ⚠️ HIGHEST PRIORITY — COMPLETE BEFORE LICENCE ASSIGNMENT

> Copilot respects existing permissions — it will surface anything a user can already reach. A permission structure inherited from a 2019 migration and never audited is a direct data-exposure risk for payroll, M&A, and board-pack content. This section is not optional and is not a single tick. Work through every item below and obtain data-owner sign-off before proceeding.

### 2a — Site and Library Permissions Audit

- [ ] Run a **SharePoint Advanced Management (SAM) Site Access Review** across all Finance SharePoint sites to enumerate permission assignments and inheritance breaks introduced since 2019
- [ ] Export all sites, libraries, and folders where **"Everyone"**, **"Everyone except external users"**, or any broad company-wide group has been granted access — treat each as a remediation item
- [ ] Review all **SharePoint permission group memberships** — confirm no broad Entra/AD groups inadvertently place out-of-scope staff in Owner or Member roles
- [ ] Identify all **unique permissions** (inheritance breaks) on Finance sites and document whether each was intentional — remove or regularise any that cannot be justified by a named business owner
- [ ] Flag all **guest and external user** access on Finance sites — suspend all external access pending explicit re-approval by the Finance data owner

### 2b — High-Sensitivity Library Controls

- [ ] Confirm **payroll, board pack, M&A, and client financial** document libraries each have **explicit, narrow permission groups** — not inherited from a parent site
- [ ] Remove any **Edit or Full Control** assignments that cannot be traced to a named, current member of Finance staff
- [ ] Assign a **named data owner** to each high-sensitivity library and record this in a permissions register
- [ ] Set **access request notifications** to route to the named data owner, not a generic IT mailbox
- [ ] Enable **version history** on all high-sensitivity libraries to preserve an audit trail before Copilot begins processing content

### 2c — OneDrive Oversharing

- [ ] Run the **SharePoint / OneDrive data access governance report** to identify Finance users who have shared files via broad or anonymous links from personal OneDrive
- [ ] Revoke **"Share with anyone" (anonymous) links** on Finance user OneDrives — communicate the change to users before enforcement
- [ ] Confirm the SharePoint admin centre **restricts external sharing** for Finance accounts to "Existing guests only" or "Only people in your organisation"
- [ ] Review **"Shared with everyone" items** in Finance OneDrives flagged by the governance report and work with owners to re-scope or remove sharing

---

## Section 3 — Sensitivity Labelling

- [ ] Confirm **Microsoft Purview sensitivity labels** (at minimum: Confidential, Highly Confidential) are published to all Finance users
- [ ] Use **Content Explorer** in the Purview compliance portal to identify unlabelled documents across Finance SharePoint sites and OneDrives
- [ ] Apply a **default sensitivity label** to each high-sensitivity Finance library so new documents inherit a label automatically
- [ ] Confirm that **Highly Confidential** labels apply encryption and that decryption rights are scoped to authorised Finance roles only
- [ ] Confirm or configure **auto-labelling policies** to detect and label content containing payroll figures, financial account numbers, or M&A-related keywords in Finance locations
- [ ] Test that a Highly Confidential labelled file is **not surfaced by Copilot** to a user without the corresponding decryption rights

---

## Section 4 — Identity and MFA Readiness

- [ ] Confirm all ~200 Finance users are **registered for MFA** (`Entra ID > Reports > Authentication methods > Registration details`)
- [ ] Confirm no Finance accounts are in **Conditional Access policy exclusion groups** that would allow MFA bypass
- [ ] Confirm all Finance accounts are **cloud-synced to Entra ID** — Copilot requires Entra-backed identity; identify any remaining on-prem-only accounts
- [ ] Verify **no shared or service accounts** are in scope for Copilot licence assignment — licences must map to named individuals
- [ ] Confirm **sign-in risk Conditional Access policies** are active for Finance users — high-risk sign-ins should be blocked or require step-up authentication given data sensitivity

---

## Section 5 — Microsoft 365 Apps Client Version

- [ ] Confirm all Finance devices are running **Microsoft 365 Apps for Enterprise on Current Channel or Monthly Enterprise Channel**, build **16.0.16924 or later**
- [ ] Run an Intune device inventory or software report to identify Finance devices on Semi-Annual Channel or older builds
- [ ] Update out-of-date devices before licence assignment — co-ordinate with the active Win11 migration workstream
- [ ] Confirm **new Teams client** is deployed — Teams meeting summary and chat features require the new Teams, not classic

---

## Section 6 — End-User Communications and Enablement

- [ ] Brief Finance management on **what Copilot can access** — specifically that it will surface any SharePoint or OneDrive content the signed-in user has permission to reach (reinforces urgency of the Section 2 remediation to managers)
- [ ] Publish a **Finance-specific Copilot acceptable use guide** covering: do not use Copilot to generate outputs from Highly Confidential documents for external sharing; do not treat Copilot summaries as authoritative without human review
- [ ] Deliver a **30-minute pre-launch briefing** for Finance users: what Copilot does, what it can see, how labels protect sensitive content, and how to report unexpected data surfacing
- [ ] Identify **2–3 Finance champion users** for the pilot wave — peer support reduces support ticket volume in the first two weeks
- [ ] Open a **dedicated feedback channel** (Teams channel or shared form) for Finance users to report unexpected behaviour during the pilot
- [ ] Schedule a **two-week post-launch review** with Finance management before extending rollout beyond the pilot group

---

## Go / No-Go Sign-Off Gate

| Section | Owner | Completed | Sign-off date |
|---------|-------|-----------|---------------|
| 1 — Licensing | IT Admin | | |
| **2 — Permissions & Oversharing** | **DWP Engineer + Finance Data Owner** | **GATE: must complete first** | |
| **3 — Sensitivity Labelling** | **Compliance / IT Security** | **GATE: must complete before licence assign** | |
| 4 — Identity & MFA | Identity Team | | |
| 5 — M365 Apps Version | Desktop Engineering | | |
| 6 — Comms & Enablement | DWP Engineer + Finance Manager | | |

**Go / No-Go rule:** Sections 2 and 3 must be fully signed off before any Copilot licence is assigned to a Finance user. All remaining sections must be complete before rollout extends beyond the pilot group.
