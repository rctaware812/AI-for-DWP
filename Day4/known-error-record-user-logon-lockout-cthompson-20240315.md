Symptom: The user could not log in, with repeated sign-in failures followed by lockout during the incident window. After lockout, an unlock attempt also failed.

Cause: Repeated incorrect password submissions for FINBRIDGE\cthompson triggered account lockout policy. Continued Kerberos pre-authentication failures with wrong password from source IP 10.10.8.112 occurred during the same window.

Scope: This incident affected one user account, FINBRIDGE\cthompson. Evidence was captured from DESKTOP-FB022 Security logs, with additional failed Kerberos attempts from 10.10.8.112.

Workaround: Perform account recovery to restore access, then validate user sign-in from the primary workstation. In this incident, account enablement was logged at 09:08:14 (Event 4722) and successful interactive logon at 09:09:01 (Event 4624).

Permanent fix: Apply lockout monitoring and runbook controls to detect and stop repeated bad-password sequences quickly, including secondary-source identification. Enforce credential refresh across user devices/apps after recovery to prevent repeated wrong-password submissions.

How to spot it: Look for Event 4776 with error 0xC000006A (wrong password), repeated Event 4625 bad-password failures (logon type 2), Event 4740 account lockout, and post-lockout Event 4625 with failure reason Account locked out. Also look for Event 4771 Kerberos pre-authentication failures with code 0x18 (wrong password) from additional source IPs such as 10.10.8.112.