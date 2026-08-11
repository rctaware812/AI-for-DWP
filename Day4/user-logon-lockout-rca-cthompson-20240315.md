# RCA: User Logon Failure Incident (cthompson)

## 1. Incident Overview
- Incident type: Single-user logon failure and account lockout
- Affected user: FINBRIDGE\cthompson
- Primary endpoint: DESKTOP-FB022
- Incident start (observed): about 08:40
- Resolution confirmed: 09:09
- Final status: Resolved, successful logon verified, no further issues reported

## 2. Executive Summary
On 2024-03-15, user FINBRIDGE\cthompson was unable to log in. Security logs show repeated wrong-password attempts from DESKTOP-FB022, followed by account lockout, and continued wrong-password Kerberos pre-auth attempts from a second source IP (10.10.8.112). Corrective actions were applied, including account recovery by helpdesk and credential-path remediation. The account was re-enabled at 09:08:14 and successful interactive logon was recorded at 09:09:01 from DESKTOP-FB022.

## 3. Scope and Impact
- Scope: One user only (FINBRIDGE\cthompson)
- Affected systems: User authentication path for account FINBRIDGE\cthompson
- Business impact: User access interruption until account recovery and successful re-authentication
- Broader impact: No evidence of multi-user or platform-wide outage in provided evidence

## 4. Supporting Evidence

### 4.1 Failure Window Evidence (DESKTOP-FB022 Security Log, 08:44-09:12)
- 08:44:01  Event 4776 Audit Failure
  - Domain credential validation failed
  - Account: FINBRIDGE\cthompson
  - Error code: 0xC000006A (wrong password)
  - Source workstation: DESKTOP-FB022

- 08:44:03  Event 4625 Audit Failure
  - Failure reason: Unknown username or bad password
  - Logon type: 2 (Interactive)
  - Source: DESKTOP-FB022

- 08:44:28  Event 4625 Audit Failure
  - Failure reason: Unknown username or bad password
  - Logon type: 2 (Interactive)
  - Source: DESKTOP-FB022

- 08:44:55  Event 4625 Audit Failure
  - Failure reason: Unknown username or bad password
  - Logon type: 2 (Interactive)
  - Source: DESKTOP-FB022

- 08:44:56  Event 4740 Audit Failure
  - Account locked out
  - Account: FINBRIDGE\cthompson
  - Caller computer: DESKTOP-FB022

- 08:45:10  Event 4625 Audit Failure
  - Failure reason: Account locked out
  - Logon type: 7 (Unlock attempt)
  - Source: DESKTOP-FB022

- 08:45:44  Event 4771 Audit Failure
  - Kerberos pre-authentication failed
  - Account: FINBRIDGE\cthompson
  - Failure code: 0x18 (wrong password)
  - Source IP: 10.10.8.112

- 08:46:01  Event 4771 Audit Failure
  - Kerberos pre-authentication failed
  - Account: FINBRIDGE\cthompson
  - Failure code: 0x18 (wrong password)
  - Source IP: 10.10.8.112

- 08:46:33  Event 4771 Audit Failure
  - Kerberos pre-authentication failed
  - Account: FINBRIDGE\cthompson
  - Failure code: 0x18 (wrong password)
  - Source IP: 10.10.8.112

### 4.2 Recovery Verification Evidence
- 09:08:14  Event 4722 Audit Success
  - A user account was enabled
  - Account: FINBRIDGE\cthompson
  - Done by: FINBRIDGE\helpdesk-admin

- 09:09:01  Event 4624 Audit Success
  - Successful logon
  - Account: FINBRIDGE\cthompson
  - Logon type: 2 (Interactive)
  - Source: DESKTOP-FB022

## 5. Reconstructed Timeline (Local Time)
1. About 08:40: User reports inability to log in.
2. 08:44:01: Wrong-password validation failure recorded (Event 4776, 0xC000006A).
3. 08:44:03 to 08:44:55: Repeated interactive bad-password failures (Event 4625 x3).
4. 08:44:56: Account lockout triggered (Event 4740).
5. 08:45:10: Post-lockout unlock attempt fails (Event 4625, logon type 7).
6. 08:45:44 to 08:46:33: Additional wrong-password Kerberos attempts continue from different source IP 10.10.8.112 (Event 4771 x3).
7. 09:08:14: Account re-enabled by helpdesk-admin (Event 4722).
8. 09:09:01: Successful interactive user logon from DESKTOP-FB022 (Event 4624).
9. After 09:09: User verified working; no further issues reported.

## 6. Root Cause Statement
The incident was caused by repeated incorrect password submissions for FINBRIDGE\cthompson, which triggered account lockout policy (Event 4740). Continued wrong-password attempts from a second source (10.10.8.112) indicate an additional credential source contributing to sustained authentication failures during the incident window.

## 7. 5-Why Analysis

Problem statement:
FINBRIDGE\cthompson could not log in during the morning incident window.

Why 1: Why could the user not log in?
- The account became locked and authentication attempts failed.

Why 2: Why did the account become locked?
- Multiple bad-password interactive attempts were submitted from DESKTOP-FB022.

Why 3: Why were there repeated bad-password submissions?
- The credentials being used did not match the account password at that time.

Why 4: Why did failures continue after lockout?
- Additional Kerberos pre-authentication attempts with wrong password continued from source IP 10.10.8.112.

Why 5: Why did one user remain impacted until intervention?
- Account recovery and credential-source cleanup required operational helpdesk action before successful sign-in resumed.

## 8. Resolution Actions
- Applied account recovery action by helpdesk (account enabled at 09:08:14).
- Restored user authentication path, followed by successful interactive sign-in at 09:09:01.
- Verified user could log in and that no continued issue was reported.

## 9. Preventive Actions
1. Add lockout early-warning alert for pattern: repeated Event 4625/4776 wrong-password failures followed by Event 4740.
2. Add runbook step to immediately identify and isolate secondary failure sources (for example additional source IPs in Event 4771).
3. Require credential refresh across user devices/apps after password reset or lockout recovery.
4. Capture and review source workstation plus source IP correlation in single-user lockout incidents.

## 10. Validation and Closure
- Technical validation:
  - Event 4722 at 09:08:14 confirms account recovery action.
  - Event 4624 at 09:09:01 confirms successful interactive user logon.
- User validation:
  - User access confirmed working.
  - No further issue reports after restoration.

## 11. Analyst Conclusion
This was a user-specific credential lockout incident, not a platform outage. Event evidence supports a bad-password-to-lockout sequence with additional wrong-password attempts from a secondary source during the same window. Corrective action restored service by 09:09 and stability was confirmed by successful logon and user verification.