# AVD Incident Analysis and Hypothesis

## Incident Context
- Incident: Black screen post-login in AVD
- Reported by: Finance users
- Affected pool: `POOL-FIN-01`
- Unaffected pool: `POOL-FIN-02`
- First observed: ~07:00
- Recent change: Overnight image update at 02:00 applied to `POOL-FIN-01` only

## Scope Facts Used
- Symptom: black screen post-login; clears after ~30 seconds for some users, persists for others.
- Who: ~40% of users in `POOL-FIN-01` affected.
- Control group: `POOL-FIN-02` completely unaffected.
- Timing: issue begins the morning after the overnight image update.

## Key Inference From Timing and Control Group
The strongest discriminator is that `POOL-FIN-02` was not updated and is unaffected. This heavily weights causes that are directly tied to the update boundary in `POOL-FIN-01`.

## Ranked Hypotheses (Most Probable First)

### 1) Updated image regression in `POOL-FIN-01` hosts
Why this fits:
- Directly matches the change boundary: only the updated pool has the issue.
- Start time after the update window strongly suggests update-coupled regression.

Fastest check:
- Route one affected user to a pre-update image host (or rollback canary). If black screen disappears, this hypothesis is strongly supported.

### 2) Post-update host subset inconsistency within `POOL-FIN-01`
Why this fits:
- ~40% impact suggests a subset of session hosts are problematic while others remain functional.
- Consistent with uneven rollout state or host-specific post-update drift.

Fastest check:
- Correlate incidents by host name. If black-screen sessions cluster on specific hosts, confirm host-subset fault.

### 3) Shell/startup path regression introduced by the new image
Why this fits:
- Symptom occurs post-login with variable duration, consistent with delayed or failed shell initialization.
- Some users recover after ~30s; others do not, matching partial startup-path failure.

Fastest check:
- On an affected host, compare auth success time to shell launch event timing. Large delay/missing shell launch supports this.

### 4) FSLogix/profile attach behavior changed by updated image
Why this fits:
- Profile attach delays or retries can present as post-login black screen.
- Mixed outcomes (temporary vs persistent black screen) are consistent with retry/timeout patterns.

Fastest check:
- Review FSLogix logs for one impacted user at incident time for attach retries/timeouts/access contention.

### 5) Update-induced resource storm on FIN hosts during morning sign-in
Why this fits:
- Morning onset after overnight changes can indicate first-use contention (CPU/disk/service initialization).
- Variable user experience aligns with host load variance.

Fastest check:
- During active repro, validate CPU, disk queue, and sign-in duration on affected hosts for sustained contention.

## Ranking Rationale
- Highest rank is assigned to causes that are both:
  1. tightly coupled to the 02:00 update event, and
  2. isolated to `POOL-FIN-01` while `POOL-FIN-02` remains healthy.
- Causes requiring platform-wide or non-update explanations are deprioritized due to the clear unaffected control group.

## Analyst Position
- No single root cause is committed yet.
- Current output is a weighted hypothesis set based strictly on provided scope facts and timing/control-group logic.

---

## Addendum: Event Evidence Assessment (2024-03-15 07:00-07:30)

### Evidence Inputs
- Affected host: `SHFIN-01-A` (`POOL-FIN-01`)
- Comparison host: `SHFIN-02-A` (`POOL-FIN-02`, pre-update image `10.0.22621.2861-build-20240313`)

### Key Event Sequence Observed on `SHFIN-01-A`
- 07:02:10 - Event 21 (`TerminalServices-LocalSessionManager`): Session logon succeeded (`FINBRIDGE\\mlopez`).
- 07:02:14 - Event 1 (`Kernel-General`): Boot time `02:03:11` (restart after overnight image update).
- 07:02:16 - Event 1000 (`Application Error`): `dwm.exe` crash, faulting module `igdumd64.dll`, exception `0xc0000005`.
- 07:02:17 - Event 40 (`TerminalServices-LocalSessionManager`): Session disconnected.
- 07:02:18 - Event 9009 (`Desktop Window Manager`): DWM exited with code `0x40010004`.
- 07:02:44 - Event 21: Session logon succeeded (reconnect).
- 07:02:46 - Event 1000: Repeat `dwm.exe` / `igdumd64.dll` crash.
- 07:02:47 - Event 40: Session disconnected.
- 07:03:01 - Event 9009: DWM exited.
- 07:03:10 - Event 21: Session logon succeeded (second reconnect).
- 07:08:22 - Event 21: Session logon succeeded (`FINBRIDGE\\akapoor`).
- 07:08:24 - Event 1000: Repeat `dwm.exe` / `igdumd64.dll` crash.

### Comparison Observed on `SHFIN-02-A` (Unaffected Pool)
- 07:01:44 - Event 21: Session logon succeeded.
- 07:01:46 - Event 9011 (`Desktop Window Manager`): DWM started successfully.
- No Application Error Event 1000 entries in the same window.

## Addendum: Hypothesis-by-Hypothesis Judgement Against Evidence

### 1) Updated image regression in `POOL-FIN-01` hosts
Judgement: **Supports**

Why:
- Event 1 at 07:02:14 confirms post-update host restart state.
- Repeated Event 1000 crashes on updated pool host and clean DWM start on pre-update comparison host align with update-boundary failure.

Determining event references:
- `SHFIN-01-A`: Event 1 at 07:02:14; Event 1000 at 07:02:16, 07:02:46, 07:08:24.
- `SHFIN-02-A`: Event 9011 at 07:01:46; no Event 1000 in window.

### 2) Post-update host subset inconsistency within `POOL-FIN-01`
Judgement: **Neutral (leans supports)**

Why:
- One affected host is clearly faulty, but no additional `POOL-FIN-01` host evidence is present in this extract to prove clustering across a subset.

Determining event references:
- `SHFIN-01-A`: Event 1000 at 07:02:16, 07:02:46, 07:08:24.
- Missing same-window data from other `POOL-FIN-01` hosts keeps this as neutral.

### 3) Shell/startup path regression introduced by the new image
Judgement: **Supports**

Why:
- Successful session logon (Event 21) is followed within seconds by DWM crash (Event 1000) and disconnect (Event 40), matching post-logon desktop composition failure.

Determining event references:
- Event 21 at 07:02:10 -> Event 1000 at 07:02:16 -> Event 40 at 07:02:17 -> Event 9009 at 07:02:18.
- Repeat sequence at 07:02:44/07:02:46/07:02:47 and 07:08:22/07:08:24.

### 4) FSLogix/profile attach behavior changed by updated image
Judgement: **Contradicts (for provided log slice)**

Why:
- The evidence points to graphics compositor/process failure (`dwm.exe` + `igdumd64.dll`) rather than profile attach/retry signatures.

Determining event references:
- Event 1000 (`dwm.exe`, `igdumd64.dll`, `0xc0000005`) at 07:02:16, 07:02:46, 07:08:24.
- Event 9009 DWM exits at 07:02:18 and 07:03:01.
- No FSLogix events included in this 07:00-07:30 extract.

### 5) Update-induced resource storm on FIN hosts during morning sign-in
Judgement: **Neutral to Contradicts**

Why:
- No direct resource telemetry (CPU, disk queue, memory pressure) is shown; repeated identical crash signature indicates deterministic fault path over generalized load contention.

Determining event references:
- Repeated identical Event 1000 signatures at 07:02:16, 07:02:46, 07:08:24.
- No performance counter or resource exhaustion events in supplied evidence.

## Addendum: Surviving Hypothesis
Based on the elimination above, the surviving hypothesis is:

**Updated `POOL-FIN-01` image regression, specifically a post-update graphics stack failure where `dwm.exe` crashes in `igdumd64.dll`, producing black-screen/disconnect-reconnect behavior.**

## Addendum: Detailed Resolution Steps

### 1) Immediate Containment
1. Set affected `POOL-FIN-01` hosts to drain mode to stop new user impact.
2. Keep minimal hosts online for controlled validation only.
3. Redirect users to known healthy capacity where available.

### 2) Service Restoration (Fast Path)
1. Reimage/replace affected `POOL-FIN-01` hosts with last known-good pre-update image.
2. Prioritize hosts showing the repeating pattern: Event 21 -> Event 1000 (`dwm.exe`/`igdumd64.dll`) -> Event 40 -> Event 9009.
3. Return rolled-back hosts to service in phases.

### 3) Image Remediation
1. In staging image, remove or replace the Intel graphics component version associated with crashes (`igdumd64.dll` path).
2. Apply validated stable graphics driver for the AVD VM profile.
3. Rebuild the gold image and complete standard image sealing workflow.
4. Verify provisioning process does not re-inject the bad driver version.

### 4) Canary Validation Before Broad Rollout
1. Deploy remediated image to a small canary subset of `POOL-FIN-01`.
2. Execute repeated logon/reconnect tests across multiple users.
3. Pass criteria:
  - No Event 1000 for `dwm.exe` in incident scenario.
  - No Event 9009 DWM exits.
  - No immediate Event 40 disconnect after Event 21 logon.
  - Desktop renders without prolonged black screen.

### 5) Controlled Production Rollout
1. Roll out in batches across `POOL-FIN-01`.
2. Keep prior image as rollback target during each batch.
3. Monitor session stability and targeted event signatures in real time.

### 6) Hardening and Prevention
1. Add image promotion gate to fail release if DWM crash signature appears in soak testing.
2. Pin approved graphics driver versions in image policy.
3. Preserve staggered update waves with an unaffected control pool for comparison.
4. Add alerting for sequence: Event 21 -> Event 1000 (`dwm.exe` + `igdumd64.dll`) -> Event 40.

### 7) Communications
1. Publish service desk advisory with symptom, impacted pool, workaround status, and ETA.
2. Update stakeholders after containment, canary pass, and full rollout completion.