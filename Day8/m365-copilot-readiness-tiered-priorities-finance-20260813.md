# Microsoft 365 Copilot Readiness — Tiered Priority Ranking
**Date:** 2026-08-13  
**Scope:** Finance department, ~200 users  
**Source checklist:** m365-copilot-readiness-checklist-finance-20260813.md

---

## Why the Permissions Audit Belongs in MUST — Not SHOULD

Licensing and client version are technically simpler to verify, but a failed licence check or an old build produces a **hard, visible error** — Copilot simply does not work, and no data is exposed. A permissions gap produces **no error at all**. Copilot silently surfaces whatever the signed-in user can already reach.

For this Finance department specifically:

- SharePoint permissions have not been audited since a 2019 migration. Seven years of staff changes, project folders, and ad-hoc sharing have accumulated on top of that baseline. No one currently knows the true access boundary.
- The data in scope — payroll figures, board packs, M&A documents, client financials — sits in regulated and commercially sensitive categories. Inadvertent exposure is not a service inconvenience; it is a potential regulatory breach and a reputational event.
- Copilot's summarisation and chat features actively pull content across sites and drives in response to natural-language prompts. A user asking "summarise the latest board pack" or "what is the salary band for senior managers" will get an answer if the underlying files are reachable — regardless of whether that access was intentional.

Licensing and client version checks are **prerequisites for Copilot functioning**. The permissions audit is a **prerequisite for Copilot being safe to deploy**. Both must be true before rollout, but only one of them carries data-breach risk if skipped.

---

## Tier 1 — MUST Complete Before Rollout (Blocking)

These items either prevent Copilot from functioning at all, or create direct data-exposure risk if skipped.

| Item | From section | Why it blocks |
|------|-------------|---------------|
| Confirm M365 E5 licence for all Finance users | 1 | No valid base licence = Copilot add-on cannot be assigned |
| Procure and stage Copilot add-on licences | 1 | Licences must exist before any assignment |
| Run SAM Site Access Review across all Finance SharePoint sites | 2a | Unaudited permissions are the primary exposure risk — must be enumerated before Copilot is enabled |
| Identify and remediate "Everyone" / broad-group access on Finance sites and libraries | 2a | Broad grants would allow Copilot to surface sensitive content to any authenticated user |
| Remove guest and external user access pending re-approval | 2a | External access + Copilot AI summarisation = potential data leakage outside the organisation |
| Confirm payroll, board pack, M&A, and client financial libraries have explicit, narrow permissions | 2b | These are the highest-sensitivity assets; inherited or broken permissions here are a direct regulatory risk |
| Remove untraceable Edit/Full Control assignments from high-sensitivity libraries | 2b | Untracked broad write access compounds the permissions inheritance problem |
| Revoke "Share with anyone" anonymous links on Finance OneDrives | 2c | Anonymous links bypass all identity controls; Copilot content generation could reference anonymously shared files |
| Confirm sensitivity labels (Confidential, Highly Confidential) are published to Finance users | 3 | Labels are the primary technical control Copilot uses to respect access boundaries on encrypted content |
| Apply default labels to high-sensitivity libraries | 3 | Without default labels, new documents are unlabelled and unprotected before Copilot processes them |
| Confirm Highly Confidential labels apply encryption scoped to authorised roles | 3 | Encryption is the last line of defence if permissions are misconfigured |
| Confirm all Finance users are registered for MFA | 4 | Copilot access without MFA means a compromised account has unrestricted AI-assisted access to all reachable Finance data |
| Confirm no Finance accounts bypass Conditional Access MFA policies | 4 | Policy exclusions create the same risk as no MFA |
| Confirm all Finance accounts are Entra ID cloud-synced | 4 | Copilot requires Entra-backed identity; on-prem-only accounts cannot be assigned a licence |

---

## Tier 2 — SHOULD Complete Before Rollout (High Risk if Skipped)

These items do not hard-block Copilot from functioning but represent elevated risk or a significantly degraded experience if deferred.

| Item | From section | Risk if deferred |
|------|-------------|-----------------|
| Assign a named data owner to each high-sensitivity library | 2b | Without ownership, remediation decisions stall and access requests have no accountable approver |
| Set access request notifications to route to the data owner | 2b | Mis-routed access requests to generic IT queues delay response and bypass business accountability |
| Enable version history on high-sensitivity libraries | 2b | Loss of audit trail before Copilot starts processing content; harder to investigate any post-rollout concern |
| Run OneDrive data access governance report and remediate broad sharing | 2c | Oversharing in personal OneDrives is a common and easily overlooked exposure vector |
| Restrict external sharing policy to existing guests or internal only | 2c | Without policy enforcement, users can re-create broad sharing links after manual revocation |
| Run Content Explorer audit for unlabelled documents | 3 | Unlabelled content is unprotected; volume and location should be known before Copilot begins summarising it |
| Configure auto-labelling policies for Finance content | 3 | Manual labelling alone will not keep pace with new documents; auto-labelling reduces ongoing exposure |
| Test that Highly Confidential content is not surfaced to unauthorised users via Copilot | 3 | Should be verified in the pilot before broad rollout — a failed test here stops the rollout |
| Confirm all Finance devices are on a supported M365 Apps build | 5 | Users on unsupported builds will have degraded or non-functional Copilot features, generating support tickets |
| Confirm new Teams client is deployed | 5 | Meeting summary and chat features are unavailable on classic Teams |
| Verify no shared or service accounts are in scope for licence assignment | 4 | Copilot on a shared account creates an unattributable prompt and response trail |
| Brief Finance management on what Copilot can access | 6 | Management awareness is a control — they need to understand the permissions risk to make informed go/no-go decisions |

---

## Tier 3 — CAN Complete During or After Rollout (Lower Risk)

These items improve adoption, governance maturity, or operational hygiene but do not introduce acute risk if completed post-launch in a controlled pilot.

| Item | From section | Notes |
|------|-------------|-------|
| Update devices on Semi-Annual Channel to Current Channel | 5 | Affected users simply cannot use Copilot until updated; no data risk, just limited availability |
| Identify and brief Finance champion users | 6 | Useful for adoption but not a safety control |
| Publish Finance-specific Copilot acceptable use guide | 6 | Should exist before broad rollout but can follow immediately after pilot launch |
| Deliver pre-launch user briefing | 6 | Ideal before launch; if piloting with a small group, acceptable to run in parallel |
| Open pilot feedback channel | 6 | Can be stood up at the same time as pilot launch |
| Schedule two-week post-launch review | 6 | By definition a post-rollout activity |
| Confirm sign-in risk Conditional Access policies are active | 4 | Best practice hardening; meaningful but not a Copilot-specific blocker if base MFA is already enforced |
| Enable access request notifications audit trail review | 2b | Ongoing governance activity; notifications should be set (Tier 2) but reviewing patterns can happen post-launch |

---

## Summary

| Tier | Item count | Gate |
|------|-----------|------|
| MUST — blocking | 14 | All must be signed off before any Copilot licence is assigned |
| SHOULD — high risk if skipped | 12 | Complete before extending beyond pilot group |
| CAN — lower risk | 8 | Complete during or immediately after pilot |
