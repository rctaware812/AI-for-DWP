# Copilot Incident Handling - Floor 6

Role context: DWP Workplace Engineer

## What this actually is
This is a potential security incident signal, not a routine support ticket. The statement that Copilot surfaced a client matter a user says she has never been authorized to access indicates possible unauthorized information exposure or access-boundary failure, to confirm through audit evidence.

## What we would NOT do
- Do not close this as "AI weirdness," user misunderstanding, or non-reproducible behavior.
- Do not ask the user to keep reproducing the prompt in production, because that may increase exposure.
- Do not change permissions, indexing scope, or app configuration before evidence is preserved.
- Do not treat this as a single-user desktop issue until security triage is complete.

## Two-sentence escalation draft
"We have a potential unauthorized information exposure event: a Floor 6 paralegal reported Copilot surfaced client-matter content she states she has never been permitted to access, exact timestamp and prompt to confirm. Please initiate Security/Privacy Incident Response immediately for evidence preservation and access-audit validation, and place an urgent hold on related Copilot, Microsoft 365, and document-system audit logs while impact is assessed."

## L2 Escalation: Facts and Why It Is Not Working for Her

### Facts to pass to L2 (only known or marked to confirm)
- Report source: IT Ops Slack at 09:14.
- User report: one Floor 6 paralegal states Copilot surfaced a client matter she has never been authorized to access.
- Environment context: Floor 6 Legal users are recently migrated to Windows 11 and Intune.
- Change context: new document management app rollout occurred Friday afternoon for this floor.
- Evidence state: no pre-exported logs currently attached; timestamps, prompt text, user UPN, and device name are to confirm.

### Why it may not be working correctly for her (ranked hypotheses, to confirm)
1. Effective-permission mismatch between source system and expected legal matter ACLs.
2. Identity/group drift after migration (stale group membership, delayed token refresh, nested group issue).
3. Search/index scope includes content whose permissions were changed but not yet reflected consistently.
4. Data label/sensitivity policy mapping gap allowing retrieval path that should be blocked.
5. False-positive interpretation (same or similar matter name) remains possible, but only after audit validation.

### L2 request checklist
- Confirm exact user identity, device, local time, prompt, and returned snippet/title.
- Pull and correlate Copilot interaction logs with Microsoft 365 audit and document-system access logs.
- Validate current and historical ACL for the specific matter and all inherited groups.
- Check Entra ID group membership changes and sign-in token issuance around incident time.
- Determine if exposure is single-user or systemic across Floor 6.

### L2 escalation message (ready to forward)
"Escalating to L2/Security: Floor 6 paralegal reported Copilot returned client-matter content she states she has never had rights to view (reported at 09:14; user/prompt/timestamp/device to confirm). Please run urgent access-path validation across Copilot logs, M365 audit, and source-system ACL history, preserve all related logs, and confirm whether this is entitlement drift, indexing-permission inconsistency, or broader unauthorized exposure."