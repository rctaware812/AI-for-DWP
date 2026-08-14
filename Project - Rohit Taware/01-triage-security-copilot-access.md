# Triage Summary 01

Rank: 1 of 3
Urgency: Critical
Impact: Critical

Summary: Reported possible exposure of a client matter to a paralegal who states she never had access; treat as a potential security incident, to confirm.

Impact detail: Potential confidentiality and access-control breach affecting legal matter data; highest legal and regulatory risk, full scope to confirm.

Known facts:
- At 09:14, IT Ops reported one paralegal said Copilot surfaced a client matter she believes she never had access to.
- Floor 6 (Legal) had a new document management app rollout on Friday afternoon.
- No logs or pre-built exports are currently provided.

Missing info to gather:
- User identity, device name, exact timestamp, and prompt used, to confirm.
- Exact content shown (title/snippet/metadata/full text) and where it appeared, to confirm.
- Current and historical permissions for that matter in source systems (DMS/M365/SharePoint), to confirm.
- Whether similar reports exist from other Floor 6 users, to confirm.
- Relevant audit logs (Copilot interaction logs, M365 audit, DMS access logs), to confirm.

Likely category: Security incident - suspected unauthorized information disclosure (to confirm after evidence review).

First diagnostic step: Preserve evidence and initiate security triage immediately by recording user/device/time/prompt and requesting audit-log retention hold; why: volatile evidence may be lost and this stream has highest business risk.
