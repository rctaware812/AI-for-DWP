# RCA: User Lockout Incident (jsmith)

## 1. Incident Overview
- Incident type: User account lockout
- User: jsmith
- Observation window: ~08:02 to 08:24 (30-minute review window)
- Primary endpoint involved: DESKTOP-FB001
- Recovery actor: FINBRIDGE\helpdesk-admin

## 2. Event ID Meaning

### Event ID 4625 (Audit Failure)
Records a failed logon attempt.
- In this incident:
  - Failure reason: Unknown username or bad password (initial failures)
  - Later failure reason: Account locked out (post-lockout)
  - Source workstation: DESKTOP-FB001
  - Logon type 2 = Interactive logon at console/local sign-in screen.
  - Logon type 7 = Unlock attempt of an already signed-in session.

### Event ID 4740 (Audit Failure)
Records that an account has been locked out by domain or local account lockout policy.
- In this incident:
  - Account: jsmith
  - Caller/source: DESKTOP-FB001

### Event ID 4722 (Audit Success)
Records that an account was enabled.
- In this incident:
  - Account enabled by FINBRIDGE\helpdesk-admin
  - Indicates helpdesk/admin intervention to restore account usability state.

### Event ID 4624 (Audit Success)
Records a successful logon.
- In this incident:
  - Account: jsmith
  - Logon type 2 = successful interactive sign-in at console.

## 3. Reconstructed Sequence (Plain English)
1. At 08:02:14, jsmith attempts an interactive sign-in from DESKTOP-FB001 and enters an invalid credential (bad password/unknown username).
2. At 08:04:22, a second interactive sign-in attempt from the same machine also fails with bad password/unknown username.
3. At 08:06:01, lockout policy threshold is reached and the account is locked (Event 4740), called from DESKTOP-FB001.
4. At 08:07:45, an unlock-type sign-in attempt (logon type 7) fails because the account is now locked.
5. At 08:22:10, helpdesk admin re-enables the account (Event 4722), restoring account usability.
6. At 08:23:44, jsmith successfully performs an interactive logon (Event 4624).

## 4. Most Likely Cause of Lockout
Most likely cause: repeated incorrect interactive credential entry on DESKTOP-FB001 triggered account lockout policy.

Evidence:
- Two consecutive 4625 failures with bad password/unknown username before lockout.
- 4740 lockout event explicitly tied to DESKTOP-FB001.
- Post-lockout 4625 shows failure reason changed to Account locked out.
- Successful logon after admin action indicates account state and/or credentials were corrected.

## 5. 5-Why Analysis

### Problem Statement
jsmith was locked out and unable to access their machine during the incident window.

### Why 1
Why was jsmith locked out?
- Because the lockout threshold was exceeded, resulting in Event 4740.

### Why 2
Why was the lockout threshold exceeded?
- Because there were repeated failed interactive sign-in attempts (4625) from DESKTOP-FB001.

### Why 3
Why were sign-in attempts failing?
- Credential entered at console was incorrect (bad password/unknown username), as logged in 4625 failure reason.

### Why 4
Why did the user continue attempts after the first failure?
- User likely retried without correcting credential error and/or without awareness of remaining lockout threshold.

### Why 5
Why was lockout only cleared after delay?
- Manual helpdesk intervention was required (4722 by FINBRIDGE\helpdesk-admin), indicating dependence on support workflow instead of self-service unlock/reset for this scenario.

## 6. Root Cause and Contributing Factors

### Root Cause
Repeated incorrect interactive credential submissions from DESKTOP-FB001 caused policy-driven account lockout.

### Contributing Factors
- Lack of immediate user feedback on proximity to lockout threshold.
- No self-service recovery used (or available) before helpdesk action.
- Possible password mismatch due to recent credential change, typo, keyboard layout issue, or stale remembered password pattern.

## 7. Impact
- User authentication unavailable from ~08:06 until ~08:22.
- User access restored with successful login at 08:23:44.

## 8. Corrective and Preventive Actions

### Immediate Corrective Actions
- Confirm user credential correctness and sign-in method at console.
- Verify account status after helpdesk action (enabled/unlocked as applicable in environment policy).
- Validate successful sign-in event (4624) and no further 4625 bursts.

### Preventive Actions
- Improve end-user guidance after first failed attempt (check username format, keyboard layout, Caps Lock, password manager autofill).
- Consider user messaging on lockout threshold policy awareness.
- Enable/strengthen self-service password reset/unlock if aligned with security policy.
- Monitor for recurring lockouts from the same endpoint/user pair and trigger proactive outreach.

## 9. Evidence Table
| Time | Event ID | Outcome | Key Detail |
|---|---|---|---|
| 08:02:14 | 4625 | Failure | Bad password/unknown username, Logon type 2, Source DESKTOP-FB001 |
| 08:04:22 | 4625 | Failure | Bad password/unknown username, Logon type 2, Source DESKTOP-FB001 |
| 08:06:01 | 4740 | Lockout | Account jsmith locked out, called from DESKTOP-FB001 |
| 08:07:45 | 4625 | Failure | Account locked out, Logon type 7 (Unlock) |
| 08:22:10 | 4722 | Success | Account enabled by FINBRIDGE\helpdesk-admin |
| 08:23:44 | 4624 | Success | Interactive logon success, Logon type 2 |

## 10. Analyst Conclusion
The incident is consistent with an interactive bad-password lockout sequence on DESKTOP-FB001, followed by administrative recovery and successful user sign-in. No evidence in provided events suggests malware or remote brute-force origin within this window; activity appears localized to the user endpoint and normal lockout controls.
