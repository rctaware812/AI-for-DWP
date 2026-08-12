# DWP Phased Intune Deployment Plan: FinBridge Connect v3.1

Author: DWP Engineer  
Date: 2026-08-12  
Rollout deadline (3 weeks): 2026-09-02  
App: FinBridge Connect v3.1 (.intunewin, already in Intune catalog)  
Previous stable version: FinBridge Connect v3.0 (available for rollback)

---

## 1. RING STRUCTURE

### Ring design overview

1. Ring 1 (Pilot)
   - Size: 300 devices/users (3.0% of fleet)
   - Duration: 48 hours minimum active monitoring, plus 24 hours trend confirmation (total 72 hours)
   - Include:
     - IT endpoint engineering and service desk devices (primary)
     - 30 Finance power users for business workflow validation
     - 30 devices from known at-risk 4 GB RAM population
   - Purpose:
     - Validate install/uninstall behavior, detection accuracy, return code behavior, and baseline user experience before larger blast radius
     - Confirm registry detection reliability: HKLM\SOFTWARE\FinBridge\Connect\Version = 3.1
   - Intune assignment group type:
     - Microsoft Entra ID Security Group (device-based), manually curated for strict membership control
     - Assignment type: Required for FinBridge v3.1

2. Ring 2 (Early)
   - Size: 2,200 devices/users total
   - Duration: Day 4 to Day 7 (4 calendar days)
   - Include:
     - Finance full population remaining after pilot checks: 470 users
     - Additional cross-business early adopters: 1,730
     - Cap at-risk 4 GB RAM devices in this ring to max 5% of Ring 2 membership, with dedicated monitoring tag
   - Purpose:
     - Meet Finance end-of-week-1 requirement while still maintaining controlled expansion
     - Validate behavior across broader hardware and network patterns
   - Intune assignment group type:
     - Microsoft Entra ID Security Groups (department and device cohorts)
     - Assignment type: Required for FinBridge v3.1
     - Exclusion group: FinBridge-AtRisk-4GB-Isolation (used if trigger thresholds are met)

3. Ring 3 (Broad)
   - Size: Remaining 7,500 devices/users
   - Duration: Week 2 and Week 3 (Day 8 to Day 21)
   - Include:
     - All remaining eligible Win11 endpoints after Ring 2 success gate
     - At-risk 4 GB devices only if their subgroup performance remains within threshold
   - Purpose:
     - Complete estate rollout to 10,000 endpoints by 2026-09-02 deadline
     - Maintain rollback readiness while scaling
   - Intune assignment group type:
     - Microsoft Entra ID dynamic device groups (for operational scale)
     - Assignment type: Required for FinBridge v3.1

### Group naming convention (recommended)

1. APP-FinBridge-v31-Ring1-Pilot-Req
2. APP-FinBridge-v31-Ring2-Early-Req
3. APP-FinBridge-v31-Ring3-Broad-Req
4. APP-FinBridge-v31-AtRisk-4GB
5. APP-FinBridge-v30-Rollback-Req

---

## 2. ADVANCE CRITERIA

### Ring 1 to Ring 2 advance gate

Evaluate only after minimum monitoring period is complete.

1. Install success rate
   - Minimum to advance: >= 97.0%
   - Source: Intune App install status report for Ring 1 group
   - Time-bound: measured over final 24-hour window of Ring 1 monitoring

2. Error rate (Failed status)
   - Maximum to advance: <= 2.0%
   - Source: Intune Device install status (Failed)
   - Time-bound: cumulative over full 72-hour Ring 1 window

3. User-reported issue rate
   - Maximum to advance: <= 2.0 tickets per 100 users per 24 hours
   - Source: Service desk queue tagged FinBridge-v3.1
   - Time-bound: last 24 hours of Ring 1

4. Monitoring period
   - Minimum required before evaluation: 72 hours total (48 hours live + 24 hours trend confirmation)

### Ring 2 to Ring 3 advance gate

1. Install success rate
   - Minimum to advance: >= 98.0%
   - Source: Intune App install status for Ring 2 group
   - Time-bound: sustained for 48 consecutive hours

2. Error rate (Failed status)
   - Maximum to advance: <= 1.5%
   - Source: Intune Device install status (Failed)
   - Time-bound: sustained for 48 consecutive hours

3. User-reported issue rate
   - Maximum to advance: <= 1.5 tickets per 100 users per 24 hours
   - Source: Service desk queue tagged FinBridge-v3.1
   - Time-bound: sustained for 48 consecutive hours

4. Monitoring period
   - Minimum required before evaluation: 96 hours from Ring 2 start

### Hold condition (pause without full rollback)

1. Hold trigger
   - If any single region or subnet cohort in active ring shows Failed > 4.0% for 12 consecutive hours while global failure remains below rollback threshold.

2. Hold action
   - Pause further group expansion for 24 hours.
   - Keep existing installed population unchanged.
   - Isolate affected subgroup by moving impacted devices into temporary exclusion group.

3. Specific example
   - Ring 2 global failure is 1.2% (acceptable), but APAC VPN-dependent cohort reaches 5.1% Failed for 12 hours.
   - Result: hold Ring 3 start, isolate APAC cohort, troubleshoot packaging/network dependency, then resume if corrected.

---

## 3. ROLLBACK TRIGGERS

### Trigger A: Install failure rate automatic halt

1. Trigger condition
   - Failed >= 5.0% in any active ring over a rolling 6-hour window.

2. Required response
   - Automatic deployment halt (no further ring expansion).

3. Decision owner and window
   - Owner: DWP Endpoint Duty Manager with Change Manager concurrence.
   - Decision window: 60 minutes from trigger detection.

4. Exact Intune action
   - Remove Required assignment of FinBridge v3.1 from all not-yet-started ring groups.
   - Keep current ring frozen (no new group adds).
   - Add Required assignment of FinBridge v3.0 to the impacted ring group(s):
     - APP-FinBridge-v30-Rollback-Req includes affected devices/users.

### Trigger B: Application crash rate rollback consideration

1. Trigger condition
   - Crash-related tickets (app closes, hangs, or unresponsive) >= 3.0 per 100 active users in 24 hours, or >= 2 confirmed crash incidents from monitored endpoints per 50 devices in same 24-hour period.

2. Required response
   - Enter rollback consideration state and stop ring advancement.

3. Decision owner and window
   - Owner: Problem Manager + App Owner + Endpoint Engineering Lead.
   - Decision window: 4 hours from threshold breach.

4. Exact Intune action if rollback approved
   - Remove FinBridge v3.1 Required assignment from impacted ring(s).
   - Assign FinBridge v3.0 as Required to same impacted ring group(s).
   - Add FinBridge v3.1 Uninstall assignment only for cohorts with confirmed severe crash loop.

### Trigger C: Business-critical failure immediate rollback

1. Trigger condition
   - Any confirmed inability for Finance users to complete month-end payment approval workflow in FinBridge after deployment, with reproducible impact in production.

2. Required response
   - Immediate rollback regardless of percentage impacted.

3. Decision owner and window
   - Owner: Incident Commander (Major Incident), Finance Service Owner, Endpoint Duty Manager.
   - Decision window: 30 minutes from confirmation.

4. Exact Intune action
   - Immediately remove FinBridge v3.1 Required assignments from Finance and active ring groups.
   - Assign FinBridge v3.0 as Required to Finance group and any already-impacted ring groups.
   - Track FinBridge v3.1 uninstall only where operationally required to restore workflow.

### Trigger D: 4 GB RAM at-risk device failure ring isolation

1. Trigger condition
   - Failed >= 8.0% within the APP-FinBridge-v31-AtRisk-4GB subgroup over 24 hours.

2. Required response
   - Isolate at-risk hardware cohort from ongoing rollout.

3. Decision owner and window
   - Owner: Endpoint Engineering Lead.
   - Decision window: 2 hours.

4. Exact Intune action
   - Move all 4 GB devices to exclusion group: APP-FinBridge-v31-AtRisk-4GB.
   - Remove v3.1 Required assignment for that subgroup.
   - Assign FinBridge v3.0 as Required to isolated subgroup if business continuity requires immediate downgrade.
   - Continue rollout for non-4 GB cohorts only if other thresholds remain healthy.

---

## 4. FINANCE DEADLINE RESOLUTION

### Option A — Compress pilot timeline so Finance enters Ring 2 by end of week 1

1. Structure
   - Ring 1 pilot compressed to minimum safe duration of 72 hours total.
   - Ring 2 starts Day 4, includes full Finance population by Day 7.

2. Minimum safe pilot duration
   - 48 hours active monitoring plus 24 hours trend confirmation.

3. Risk introduced
   - Lower chance to detect slower-burn issues (for example issues surfacing after multi-day usage cycles).

4. Compensating control
   - Add enhanced telemetry review every 4 hours during first 72 hours of Ring 2.
   - Keep immediate rollback-to-v3.0 pre-approved for Finance group.

### Option B — Separate Finance Ring 0 before main pilot

1. Structure
   - Ring 0: 500 Finance users first.
   - Ring 1 pilot and later rings run afterward.

2. Advance conditions for Ring 0
   - Install success >= 97.5% over first 24 hours.
   - Failed <= 2.0% over first 24 hours.
   - Finance critical workflow success confirmed by Finance service owner.

3. Ring 0 rollback plan
   - If Finance critical workflow fails once and is reproducible, immediate rollback to v3.0 for Finance group within 30 minutes.

4. Risk profile
   - Highest business-risk approach because priority business users absorb first-wave technical uncertainty.

### Recommendation (single clear choice)

Recommend Option A.

Justification:
1. It satisfies the Finance end-of-week-1 requirement while preserving a true pilot safety gate before broad Finance exposure.
2. It reduces business risk compared with Ring 0-first deployment to critical users.
3. It still fits the 3-week estate deadline by starting Ring 3 in Week 2.
4. It keeps rollback control strong because v3.0 is already in catalog and assignment swaps are predefined.

Execution decision:
1. Approve compressed Ring 1 (72 hours).
2. Start Ring 2 on Day 4 with Finance included.
3. Enforce advance and rollback thresholds exactly as defined above.
