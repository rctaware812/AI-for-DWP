Symptom: Users in the Finance AVD pool experienced a black screen immediately after logon. For some users it cleared after about 30 seconds; for others it persisted and sessions disconnected/reconnected.

Cause: The verified root cause was an overnight image update regression on POOL-FIN-01 that triggered post-logon Desktop Window Manager failures. Specifically, dwm.exe faulted in igdumd64.dll with exception 0xc0000005.

Scope: The incident affected about 40% of Finance users on POOL-FIN-01 starting around 07:00 on 2024-03-15. POOL-FIN-02 (IT), which was not included in the 02:00 update wave, was unaffected.

Workaround: Remove user exposure to affected POOL-FIN-01 hosts by draining/removing those hosts from new sessions. Restore user access through known-good host state/path and validate successful logon behavior.

Permanent fix: Remediate the image to remove the crash path and deploy a stable graphics component baseline for the pool, then roll out in controlled phases. Enforce image promotion gating for post-logon DWM crash signatures and keep canary rollout with an unchanged control pool.

How to spot it: On affected hosts, look for Event 21 (session logon succeeded) followed within seconds by Event 1000 (Application Error: dwm.exe faulting module igdumd64.dll, exception 0xc0000005), then Event 40 (session disconnected) and Event 9009 (Desktop Window Manager exited with code 0x40010004). In unaffected comparison hosts, Event 9011 shows DWM started successfully with no matching Event 1000 in the window.