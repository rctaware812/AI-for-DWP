# Microsoft 365 Copilot — Support Ticket Triage
**Date:** 2026-08-13  
**Triaged by:** DWP Engineer

---

## Ticket 1 — Finance lead: Copilot won't summarise Q3 board pack in SharePoint

> "It's right there, I can see it myself."

**Likely cause (ranked):**
1. Sensitivity label restriction — board packs are a prime candidate for Highly Confidential labelling with encryption; Copilot cannot process encrypted content unless the label's rights management grants it extraction rights for the signed-in user
2. Permissions/access boundary — the file may be visible in the SharePoint UI via a sharing link or cached view, but the user's underlying permission grants read-only without the IRM extraction right Copilot requires
3. Data indexing lag — if the file was recently uploaded or moved, it may not yet be in the Microsoft 365 search index that Copilot queries

**Fastest check:** Open the file in SharePoint and inspect the sensitivity label applied. If labelled Highly Confidential, check whether the label's encryption policy grants the user's role the Extract/Copy usage right in the Purview label configuration.

**Is this actually a Copilot bug?** No — "I can see it" does not mean Copilot can process it. Label-based encryption restricts AI extraction independently of read visibility in the browser.

---

## Ticket 2 — New hire (started yesterday): Copilot in Outlook seems to know nothing about recent emails

**Likely cause (ranked):**
1. Data indexing lag — Microsoft 365 indexes mailbox content after account provisioning; new accounts typically require 24–72 hours before Copilot has a usable index of emails and calendar data
2. Licence/client prerequisite issue — Copilot add-on may not yet have been assigned to the new hire's account as part of the onboarding provisioning sequence

**Fastest check:** Confirm the Copilot add-on licence is assigned to the account (`Microsoft 365 admin centre > Users > Active users`). If the licence is present, this is almost certainly indexing lag — advise the user to retry in 24–48 hours.

**Is this actually a Copilot bug?** No — new account indexing lag is expected and documented behaviour, not a fault.

---

## Ticket 3 — HR manager: Got "I don't have access to that content" for a salary review spreadsheet

**Likely cause (ranked):**
1. Sensitivity label restriction — salary review files are high-sensitivity; if labelled and encrypted with scoped rights, Copilot will return an access denial even if the file is technically readable by the user in Excel
2. Permissions/access boundary — the file may reside in a library where the HR manager has read access but not the broader rights (e.g., Full Control or a custom role) that some label configurations require for AI extraction

**Fastest check:** Check the sensitivity label on the spreadsheet. If encrypted, verify in Purview that the HR manager's account or role is included in the label's protection policy with appropriate usage rights.

**Is this actually a Copilot bug?** No — "I don't have access to that content" is a deliberate Copilot response when label encryption prevents content extraction. This is the system working as designed.

---

## Ticket 4 — Sales rep: Copilot in Teams can't find a client contract shared via a guest link from another org

**Likely cause (ranked):**
1. Guest/external sharing limitation — Copilot only indexes content within the user's own Microsoft 365 tenant. Files shared via a guest link from an external organisation's tenant are not indexed in the user's tenant and are invisible to Copilot regardless of Teams access
2. Permissions/access boundary — even if the file was copied into the tenant, guest-shared content may sit outside the user's standard OneDrive/SharePoint index scope

**Fastest check:** Confirm whether the contract lives in the external organisation's tenant or has been copied into the internal tenant. If it is external, this is a by-design limitation — Copilot cannot reach cross-tenant content via guest links.

**Is this actually a Copilot bug?** No — cross-tenant content inaccessibility is a documented architectural boundary, not a fault.

---

## Ticket 5 — IT admin: Copilot stopped working for the whole Finance team this morning, was fine yesterday

**Likely cause (ranked):**
1. Licence/client prerequisite issue — a bulk licence change, a licence assignment policy update, or an Intune/admin action overnight may have revoked or altered the Copilot add-on assignment for the Finance group
2. Genuine Copilot fault — a tenant-level or service-level incident is possible given the sudden, simultaneous, group-wide failure; this warrants checking the Microsoft 365 service health dashboard

**Fastest check:** Check the Microsoft 365 admin centre Service Health dashboard for any active Copilot or Microsoft 365 incidents. In parallel, verify that Copilot add-on licences are still assigned to the Finance group — a group-based licence assignment failure would produce exactly this pattern.

**Is this actually a Copilot bug?** Unclear — group-wide simultaneous failure is the one pattern that genuinely elevates a service fault to the differential. Check service health before concluding, but investigate licence assignment first as it is faster to confirm.

---

## Ticket 6 — Manager: Copilot found and summarised a file I don't remember opening, from a folder I forgot I had access to

**Likely cause (ranked):**
1. Permissions/access boundary — this is not a fault; it is Copilot correctly surfacing content the user has permission to access. The manager has forgotten they hold access to the folder, likely via an inherited or group-based permission that was never revoked

**Fastest check:** Open the file directly in SharePoint and confirm the manager can access it without Copilot. If yes, raise a permissions review for that folder — this is evidence of the oversharing problem the readiness checklist flagged.

**Is this actually a Copilot bug?** No — Copilot behaved correctly. This ticket is a permissions governance finding, not a support issue. It should be routed to the permissions audit workstream.

---

## Ticket 7 — Analyst: Copilot gives generic answers, doesn't use internal SharePoint content

**Likely cause (ranked):**
1. Data indexing lag — if the analyst's account is relatively new, or if the SharePoint sites are newly created or recently migrated, content may not yet be fully indexed
2. Permissions/access boundary — if the analyst does not have access to the relevant SharePoint sites, Copilot has nothing to retrieve; generic answers are the expected result when no indexed internal content is reachable
3. Licence/client prerequisite issue — if the Copilot add-on was recently assigned, the grounding index may not be fully populated yet

**Fastest check:** Ask the analyst to perform a standard Microsoft 365 search (`search.microsoft.com` or SharePoint search) for a specific internal document they expect Copilot to know about. If search returns nothing, the issue is indexing or permissions, not Copilot itself.

**Is this actually a Copilot bug?** No — generic responses when no indexed content is reachable are expected behaviour. Confirm search works before escalating.

---

## Ticket 8 — Executive assistant: Copilot in Outlook can't see a shared mailbox calendar managed on behalf of director

**Likely cause (ranked):**
1. Permissions/access boundary — Copilot in Outlook currently has limited or no support for delegate/shared mailbox access; it operates in the context of the signed-in user's own mailbox and may not traverse delegate permissions to surface another user's calendar
2. Licence/client prerequisite issue — the director may not have a Copilot licence assigned; Copilot grounding for calendar data is scoped to licensed users' own mailboxes

**Fastest check:** Confirm whether the director's mailbox has a Copilot licence assigned. Then test whether Copilot can reference the assistant's own calendar to establish if the feature works at all for this account — if it does, the limitation is delegate/shared mailbox scope, which is a known boundary.

**Is this actually a Copilot bug?** No — shared mailbox and delegate calendar access is a documented current limitation of Copilot in Outlook, not a fault.

---

## Triage Summary

| Ticket | Primary cause | Copilot bug? |
|--------|--------------|-------------|
| 1 — Board pack summary | Sensitivity label restriction | No |
| 2 — New hire no email context | Data indexing lag | No |
| 3 — Salary spreadsheet denied | Sensitivity label restriction | No |
| 4 — External guest link contract | Guest/external sharing limitation | No |
| 5 — Team-wide outage | Licence issue / possible service fault | Unclear |
| 6 — Unexpected file surfaced | Permissions/access boundary (oversharing) | No |
| 7 — Generic answers only | Data indexing lag / permissions | No |
| 8 — Shared mailbox calendar | Permissions/access boundary (delegate scope) | No |
