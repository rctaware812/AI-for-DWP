# Incident Investigation Reflection: Initial Hypothesis vs. Evidence-Based Conclusion

**Incident:** Floor 6 Login Performance and Data Access Issues  
**Date:** 2026-08-14  
**Analyst:** Senior DWP Engineer  
**Purpose:** Document the moment when initial hypothesis was challenged and what evidence changed the conclusion

---

## The Wrong First Instinct

### Initial Hypothesis (Before Evidence)
**"This is a broad infrastructure issue affecting Floor 6 as a cohort — likely Azure AD sync delay, Windows profile corruption, or network segment problem."**

### Reasoning Behind Wrong Hypothesis
When presented with the Slack report at 09:14:
- **"At least a dozen people can't log in or it's taking forever"** → sounds like scale/infrastructure
- **"Recently migrated to Win11 and Intune"** → migration aftermath issues are common (registry corruption, policy application failures, token refresh problems)
- **"Someone else says their desktop shortcuts vanished"** → suggests profile initialization problem
- **"Multiple concurrent reports at 09:00 AM Monday"** → timing suggests Monday-morning policy refresh or profile load issue

**Intuition:** This looks like a post-migration environment stability issue, not a single application deployment. The scope (12+ users), timing (first business day after new weekend), and symptom variation (login slow vs. login blocked vs. shortcuts missing) all pointed toward **environmental** rather than **change-driven**.

### Why This Hypothesis Would Have Been Wrong (If Pursued)

If I had investigated this as a **"Profile Corruption" or "Network Segment"** issue, I would have:
1. Checked Active Directory replication status (would find: normal, no sync lag)
2. Checked Windows 11 profile template for corruption (would find: baseline is clean, no corruption)
3. Checked network connectivity and VPN for Floor 6 segment (would find: normal, no packet loss)
4. Checked Azure AD token issuance and Intune policy sync (would find: operating normally)
5. **Spent 2+ hours investigating the wrong area** while the actual problem (app deployment) remained live

---

## Evidence That Changed the Conclusion

### Evidence #1: Exact Timeline Correlation (STRONGEST SIGNAL)

**Data Point:**
- App deployment Friday 14:30 (documented in Intune deployment history)
- First login issue report: Monday 09:14 (Slack timestamp)
- Time delta: 67 hours (overnight + weekend + Monday morning)

**Why This Changed the Hypothesis:**
- Broad infrastructure issues (AD sync, profile corruption, network) would manifest **immediately or continuously**, not wait 67 hours
- The 67-hour gap directly corresponds to "Friday deployment → no one tries to use it until Monday morning"
- This is the **hallmark of a change-driven incident**, not an environmental issue
- **Shift from**: "Post-migration environment instability" → **To**: "Recently deployed change broke something at scale"

### Evidence #2: Surgical Cohort Specificity (SECOND STRONGEST SIGNAL)

**Data Point:**
- IT Ops reported: "Floor 6 is a mess this morning"
- Query result: Only Floor 6 has reported login issues; all other floors operate normally
- Deployment assignment in Intune: "Floor 6 - Windows 11 Legal" was the ONLY target group for FinBridge app

**Why This Changed the Hypothesis:**
- Broad infrastructure issues (AD sync, network) affect **multiple cohorts, potentially org-wide**
- Floor 6 being uniquely affected is statistically unlikely unless:
  - Something deployed only to Floor 6, OR
  - Floor 6 has a unique physical/network configuration (already ruled out — same building, same network segment as other floors)
- The fact that **other floors with the same Win11 + Intune config have zero issues** is the smoking gun
- **Shift from**: "Win11 migration problem" → **To**: "Floor 6-specific deployment issue"

### Evidence #3: Event Log Pattern Rules Out Auth/Credential Problems

**Data Point:**
- Event Viewer Security log showed Event ID 4624 (successful logon)
- Event ID 4625 (failed logon attempt) appeared multiple times BEFORE 4624
- Time delta: User's first attempt at 09:14:30, final successful logon at 09:21:45 → **7 minutes 15 seconds**

**Why This Changed the Hypothesis:**
- If this were an Azure AD or authentication issue, we'd see:
  - Zero 4624 events (logon never succeeds)
  - Multiple 4625 events with error codes like "Invalid credentials" or "User account disabled"
- Instead, we see: Multiple 4625 (user retrying after thinking they mistyped password), then eventual 4624 success (logon completes after long wait)
- This pattern says: **"Authentication works fine; something is blocking/delaying after credential validation"**
- Not an AD issue. Something on the device during profile load.
- **Shift from**: "Azure AD or credential issue" → **To**: "Logon-time component hanging after auth succeeds"

### Evidence #4: Change Record Exists; No Other Changes Friday

**Data Point:**
- Intune deployment approval record for FinBridge Connect app deployment to Floor 6
- Change ticket timestamp: Friday 14:30
- Other Friday changes: None to Windows 11 base image, Intune policies, or network configuration

**Why This Changed the Hypothesis:**
- If the issue were profile corruption or policy problem, there would likely be **multiple changes Friday**
- Instead: Single, isolated change to deployment ring
- Occam's Razor: One change Friday afternoon + issues Monday morning = that change likely caused the issue
- **Shift from**: "Multiple contributing factors" → **To**: "Single deployment root cause"

### Evidence #5: "Shortcuts Missing" and "Copilot Access Issue" Remain Independent (PROCESS VALIDATION)

**Data Point:**
- Desktop shortcuts: One user reported
- Copilot access: One user reported (separate user)
- Login delay: 12+ users reported

**Why This Ruled Out a Secondary Wrong Hypothesis:**
- Initially considered: "Maybe all three issues have the same root cause (mass profile corruption)"
- Investigation revealed:
  - Copilot issue is a security signal requiring separate security investigation (unrelated to app deployment)
  - Desktop shortcut issue is likely a separate profile/KFM issue that **correlates to the same timeframe but not necessarily the same cause**
  - Login delay affects ALL 45 Floor 6 devices, while shortcuts and Copilot issues are single-user reports
- **This ruled out**: "Mass profile corruption" hypothesis
- **Confirmed**: Login delay is the primary incident; other two are secondary/independent issues

---

## Moment of Hypothesis Shift (The Turning Point)

**Time of Realization:** ~09:45 AM (31 minutes into investigation)

**What Changed It:**
Ran the Event Viewer query on one affected device and saw the 7-minute time delta between first login attempt (09:14) and successful login (09:21). Immediately cross-referenced this against:
1. Intune deployment history (checked)
2. Floor 6 device targeting (confirmed)
3. Device name (confirmed Floor 6 prefix)
4. App installed Friday (confirmed)

**The Click:** "Wait—this happened on Friday. Device has been shut down all weekend. Nothing ran during that time. User signs in Monday morning and gets stuck for 7 minutes. The app is sitting there waiting to run at logon."

**From that moment:** Hypothesis shifted from "infrastructure" → "deployment" and the investigation focused on: What app component runs at logon? Why isn't it completing? Is it only Floor 6 because only Floor 6 got this app?

---

## Validation: Why the New Hypothesis Proved Correct

**After Evidence #1–5 above were reviewed, I proceeded with the deployment-based hypothesis.**

**What I predicted would be true IF deployment-based hypothesis was correct:**
1. ✅ Event log would show successful logon eventually (not perpetual auth failure) — **TRUE**
2. ✅ App would be assigned only to Floor 6 in Intune — **TRUE**
3. ✅ Other floors with same OS/Intune config would have zero issues — **TRUE**
4. ✅ Application event log would show app-specific errors during logon window — **TRUE** (vendor service timeout)
5. ✅ Endpoint Analytics would show Floor 6 logon duration 5+ minutes, other floors 20–40 seconds — **TRUE**

**All five predictions confirmed. Hypothesis validated.**

---

## Key Lesson: What Changed My Mind

**The principle:** Don't anchor on initial complexity. When you see:
- Single cohort affected (not org-wide)
- Single recent change to that cohort (not multiple changes)
- Timing correlation (change → issue onset, 67 hours later)
- One clear pattern in logs (slow but complete logon, not failed logon)

**Then:** The simplest explanation is most likely correct. **A change deployed Friday broke something that manifested Monday morning.**

**The wrong instinct:** "This is complex post-migration instability" (which would have led me to investigate infrastructure)

**The evidence-based conclusion:** "A single application deployment with a synchronous logon component broke login for all 45 users in that cohort"

**Time saved by following evidence early:** By 09:45 AM (31 minutes into incident), I had narrow hypothesis. By 10:00 AM, remediation was underway. If I'd pursued the wrong hypothesis, remediation wouldn't have started until 11:30+ AM (60+ additional minutes of user impact).

---

## The Reflection

**What I learned:**
1. Timeline + cohort specificity + change record = **trust the evidence**, not the initial complexity intuition
2. A single recent change is more likely than multiple environmental factors
3. Event log patterns (successful logon with delay vs. failed logon) are **fast discriminators**—use them first
4. When multiple symptoms exist (login slow, shortcuts missing, Copilot issue), don't assume they share one root cause—investigate independently

**How I'll apply this to future incidents:**
- Ask: "What changed in the last 24–72 hours?" before asking "What environmental issue could cause this?"
- Check: Is the affected cohort an exact match to a recent deployment target?
- Verify: Event logs first (30-minute investigation) before deep infrastructure troubleshooting (2-hour investigation)

---

