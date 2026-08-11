# User Logon Incident Analysis: cthompson (2024-03-15)

## 1) Scope-Only Ranked Hypotheses (No Evidence Applied Yet)

Scope facts used:
- Symptom: user cthompson not able to log in
- Who: cthompson only (single-user impact)
- Since: about 08:40 this morning
- Change: none

### 1. Incorrect password entry or password mismatch
Why this fits scope facts:
- Single-user, sudden login failure with no environmental change most commonly aligns with credential mismatch at user level.
- No broader user impact reduces likelihood of platform/service outage.

Single fastest check:
- Attempt known-correct password validation for FINBRIDGE\cthompson against domain sign-in and confirm returned auth code/reason.

### 2. Account lockout triggered by repeated bad attempts
Why this fits scope facts:
- One user failing repeatedly can rapidly trigger lockout thresholds without affecting others.
- No change window is required for this failure mode.

Single fastest check:
- Check account lockout status and latest lockout event for FINBRIDGE\cthompson in Security logs/AD.

### 3. Stale saved credentials from another device/session/service
Why this fits scope facts:
- Single-user persistent failures can be caused by a background process/device continuously submitting an old password.
- This can happen without any infrastructure change.

Single fastest check:
- Identify all recent failed auth source endpoints/IPs for cthompson and look for repeated attempts from a second source.

### 4. Local workstation sign-in path issue (cached creds/credential provider/input issue)
Why this fits scope facts:
- Impact appears localized to one user and could be tied to that sign-in endpoint behavior.
- No org-wide change needed for endpoint-specific sign-in path problems.

Single fastest check:
- Test cthompson sign-in on a different trusted workstation with verified keyboard layout and clean sign-in prompt.

### 5. User account state restriction (disabled/expired/time restriction)
Why this fits scope facts:
- Single-user failures can occur from account-level policy/state, independent of system changes.
- Less likely than bad-password/lockout but still plausible from scope alone.

Single fastest check:
- Verify AD account status flags for FINBRIDGE\cthompson (enabled, password expired, logon time restrictions).

## 2) Evidence-Based Assessment Against Each Hypothesis

Evidence set:
- Host log source: DESKTOP-FB022 Security log
- Window: 08:44 to 09:12

Key evidence excerpts:
- 08:44:01 Event 4776: Audit Failure, Error 0xC000006A (wrong password), account FINBRIDGE\cthompson, source DESKTOP-FB022.
- 08:44:03 Event 4625: Bad password, logon type 2, source DESKTOP-FB022.
- 08:44:28 Event 4625: Bad password, logon type 2, source DESKTOP-FB022.
- 08:44:55 Event 4625: Bad password, logon type 2, source DESKTOP-FB022.
- 08:44:56 Event 4740: Account locked out, caller DESKTOP-FB022.
- 08:45:10 Event 4625: Failure reason account locked out, logon type 7.
- 08:45:44 Event 4771: Kerberos pre-auth failed, failure code 0x18 (wrong password), source IP 10.10.8.112.
- 08:46:01 Event 4771: Kerberos pre-auth failed, failure code 0x18, source IP 10.10.8.112.
- 08:46:33 Event 4771: Kerberos pre-auth failed, failure code 0x18, source IP 10.10.8.112.

### Hypothesis 1: Incorrect password entry or password mismatch
Judgement: Supports

Why:
- Multiple explicit wrong-password failures are recorded for the target account.

Determining evidence:
- Event 4776 at 08:44:01 with error 0xC000006A (wrong password).
- Event 4625 at 08:44:03, 08:44:28, 08:44:55 with bad password reason.
- Event 4771 at 08:45:44, 08:46:01, 08:46:33 with failure code 0x18 (wrong password).

### Hypothesis 2: Account lockout triggered by repeated bad attempts
Judgement: Supports

Why:
- The sequence directly shows repeated bad-password attempts followed by lockout and then locked-out failures.

Determining evidence:
- Event 4625 at 08:44:03, 08:44:28, 08:44:55.
- Event 4740 at 08:44:56 (account locked out).
- Event 4625 at 08:45:10 with failure reason Account locked out.

### Hypothesis 3: Stale saved credentials from another device/session/service
Judgement: Supports

Why:
- Repeated Kerberos wrong-password attempts continue from source IP 10.10.8.112, which differs from DESKTOP-FB022, indicating an additional auth source for the same account.

Determining evidence:
- Event 4771 at 08:45:44, 08:46:01, 08:46:33 from source IP 10.10.8.112.
- Contrast with Event 4776/4625 entries sourced from DESKTOP-FB022 earlier in the sequence.

### Hypothesis 4: Local workstation sign-in path issue (cached creds/credential provider/input issue)
Judgement: Neutral

Why:
- DESKTOP-FB022 is clearly involved in initial failures, but evidence does not isolate a workstation mechanism beyond wrong-password submissions.
- Additional failures from a second source reduce confidence that this is only a local endpoint issue.

Determining evidence:
- Event 4625 and 4776 failures from DESKTOP-FB022 at 08:44:01 through 08:44:55.
- Event 4771 failures from different source IP 10.10.8.112 at 08:45:44 onward.

### Hypothesis 5: User account state restriction (disabled/expired/time restriction)
Judgement: Contradicts

Why:
- Logged failures explicitly indicate wrong password and lockout conditions, not disabled account, password expired, or logon-time restriction outcomes.

Determining evidence:
- Event 4776 error 0xC000006A at 08:44:01 (wrong password).
- Event 4771 failure code 0x18 at 08:45:44, 08:46:01, 08:46:33 (wrong password).
- Event 4740 at 08:44:56 (lockout) and Event 4625 at 08:45:10 (account locked out).

## 3) Analyst Constraint
This document intentionally does not select a final winner; it records ranked hypotheses and evidence alignment for each hypothesis only.

---

## 4) Addendum: Event Detail Consolidation

Incident evidence timeline (DESKTOP-FB022 Security log, 08:44-09:12):
- 08:44:01 - Event 4776 Audit Failure, error `0xC000006A` (wrong password), account `FINBRIDGE\cthompson`, source workstation `DESKTOP-FB022`.
- 08:44:03 - Event 4625 Audit Failure, unknown username or bad password, logon type 2, source `DESKTOP-FB022`.
- 08:44:28 - Event 4625 Audit Failure, unknown username or bad password, logon type 2, source `DESKTOP-FB022`.
- 08:44:55 - Event 4625 Audit Failure, unknown username or bad password, logon type 2, source `DESKTOP-FB022`.
- 08:44:56 - Event 4740 Audit Failure, account `FINBRIDGE\cthompson` locked out, caller computer `DESKTOP-FB022`.
- 08:45:10 - Event 4625 Audit Failure, failure reason account locked out, logon type 7 (unlock attempt).
- 08:45:44 - Event 4771 Audit Failure, Kerberos pre-auth failure code `0x18` (wrong password), source IP `10.10.8.112`.
- 08:46:01 - Event 4771 Audit Failure, Kerberos pre-auth failure code `0x18`, source IP `10.10.8.112`.
- 08:46:33 - Event 4771 Audit Failure, Kerberos pre-auth failure code `0x18`, source IP `10.10.8.112`.

## 5) Addendum: Surviving Hypothesis

Surviving hypothesis after elimination:
- A bad-password lockout sequence occurred for `FINBRIDGE\cthompson`, and repeated wrong-password attempts from an additional source (`10.10.8.112`) likely sustained or re-triggered failed authentication behavior.

Why this survives the evidence set:
- Wrong-password validation failures are explicit (Events 4776 and 4771).
- Lockout event is explicit and immediate after repeated bad attempts (Event 4740).
- Continued wrong-password attempts from a second source after lockout indicate an additional credential source beyond the primary workstation.

## 6) Addendum: Detailed Resolution Steps

### 6.1 Immediate Recovery
1. Confirm current account lockout state for `FINBRIDGE\cthompson`.
2. Unlock the account in Active Directory.
3. Reset the password to a temporary strong value and force change at next sign-in.
4. Complete interactive sign-in once, then set final user password.

### 6.2 Stop Secondary Bad-Credential Source
1. Identify owner/system of source IP `10.10.8.112`.
2. Remove/update stored credentials for `FINBRIDGE\cthompson` on that source.
3. Review and remediate common credential stores:
	- Windows Credential Manager
	- Persisted mapped-drive credentials
	- Email/mobile client saved credentials
	- Scheduled tasks/services using user context
4. Recheck Security log for absence of new Event 4771 failures from `10.10.8.112`.

### 6.3 Primary Workstation Hygiene (`DESKTOP-FB022`)
1. Clear stale cached credentials for the user account.
2. Sign out all sessions and reboot the endpoint.
3. Verify correct keyboard layout and username format at logon.
4. Re-test interactive sign-in.

### 6.4 Validation and Closure Criteria
1. Confirm no new Event 4625, 4776, or 4771 failures for a monitoring window.
2. Confirm no new Event 4740 lockout events for the account.
3. Confirm successful post-remediation user logon event(s) in normal workflow.

### 6.5 Preventive Controls
1. Add lockout early-warning alert for repeated bad-password attempts followed by Event 4740.
2. Add runbook step to identify secondary source IP/device immediately for single-user lockout incidents.
3. Require user credential refresh across all signed-in devices/apps after password reset.