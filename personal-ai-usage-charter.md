# DWP Engineer Public AI Usage Charter

## Purpose
This document sets a personal guideline for using public AI assistants while working on desktop/endpoint engineering for the Department for Work and Pensions (DWP).

## 1. Appropriate DWP Tasks for Public LLM Help
Use public AI assistants for:
- Clarifying general desktop engineering concepts, tools, and endpoint automation best practices.
- Finding public documentation patterns for Windows endpoint management, PowerShell, YAML, JSON, and scripting.
- Researching common troubleshooting approaches for device configuration, patching, monitoring, and general endpoint support.
- Drafting non-sensitive documentation, checklists, or process outlines from generic knowledge.
- Learning broadly applicable techniques for scripting, task automation, and systems administration.

> Only ask public AI for questions that can be answered with public or generic knowledge, not DWP-specific confidential details.

## 2. Tasks That Are Not Appropriate
Do not use public AI assistants for:
- Any request containing DWP confidential data, internal business processes, or proprietary architecture.
- Troubleshooting using actual incident details, ticket IDs, asset names, or internal network topology.
- Designing or changing security controls, access policies, or endpoint protections that rely on DWP-specific rules.
- Sharing internal scripts, configurations, or operations that expose DWP systems.
- Sending DWP source code, protected logs, or any information classified as sensitive or restricted.

## 3. Data-Handling Rule for End-User PII and Credentials
Treat all PII and credentials as prohibited content for public AI:
- Never paste or describe end-user names, case numbers, employee IDs, email addresses, phone numbers, or similar identifiers.
- Never include passwords, API tokens, access keys, certificate details, system account credentials, or internal hostnames.
- If a prompt depends on sensitive details, stop and reformulate it using anonymized, generic examples only.

> If you cannot ask the question without revealing sensitive or internal context, do not use the public assistant.

## 4. Personal “Generate Then Verify” Rule
When using AI to draft scripts, commands, or system changes:
- Treat generated output as a first draft only.
- Review every line carefully for correctness, security, and policy compliance.
- Validate syntax, logic, and side effects in a safe test environment before deployment.
- Confirm no sensitive data or DWP-specific artifacts were introduced.
- Only apply changes after manual verification and, when required, peer review.

## Practical Principles
- Use public AI for generic learning and drafts, not as a final authority.
- Keep prompts high-level and abstract, without internal DWP context.
- Always verify against DWP policy and endpoint security standards.
- If unsure, consult a DWP colleague or security team instead of relying on public AI.
