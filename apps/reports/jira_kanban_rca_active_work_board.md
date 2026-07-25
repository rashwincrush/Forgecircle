# RCA + Fix — CIRCLE Kanban Board "Expedite" / "Everything Else" Confusion

**Date:** 2026-07-26  
**Project:** ForgeCircle (CIRCLE)  
**Personas invoked:** ForgeRCA, ProblemManager (IT/ITIL RCA), ProjectManager, UIUXAudit, VisualHierarchyAuditor, AuditOrchestrator, WorkflowRealityChecker  
**Method:** 5 Whys + Fishbone + ITIL Problem Management

---

## 1. Observed problem

The CIRCLE kanban board displays:

- **Expedite (14 work items)**
- **Everything Else (790 work items)**
- **TO DO 3** — CIRCLE-266/298/299

The user interpreted these 804 work items as pending/active work.

---

## 2. Root Cause Analysis

### 2.1 5 Whys

1. **Why does the board show 804 work items?**  
   The board filter returns every issue in project CIRCLE.

2. **Why does the filter return every issue?**  
   The board filter JQL is `project = "CIRCLE" ORDER BY Rank ASC` — it has no status filter.

3. **Why was the filter built without a status filter?**  
   The original CIRCLE board was designed as the single source of truth for all CIRCLE work, not as an active-work-only board.

4. **Why do completed issues still appear in the active board view?**  
   There is no release/fixVersion archiving process; Done issues are never removed from the active kanban.

5. **Why is there no archiving process?**  
   The project has not yet established a release/version cadence (no shipped releases, no sprints, no fixVersion workflow).

### 2.2 Fishbone categories

| Category | Cause | Evidence |
|----------|-------|----------|
| **Tool / Config** | Board filter has no status filter | Filter 10003 JQL: `project = "CIRCLE" ORDER BY Rank ASC` |
| **Tool / Config** | Swimlanes grouped by Priority | 14 issues with priority `Highest` → Expedite; 790 with other priorities → Everything Else |
| **Process** | No fixVersion / release archiving | Zero fixVersions existed before 2026-07-26 |
| **People / UX** | Swimlane counts read as pending work | User reported "14 pending in expedite, 790 in everything else" |
| **Data** | All issues unassigned, in one project | 804 issues all in CIRCLE, all unassigned |
| **Data** | 99.6% of issues are Done | 801 Done + 3 To Do = 804 total |

### 2.3 Key finding

**The 804 items are NOT pending work.**  
- 801 are `Done`
- 3 are `To Do` (deferred Supabase Pro feature)

The "Expedite" swimlane is simply the 14 issues with **priority = Highest**.  
The "Everything Else" swimlane is the remaining 790 issues (mostly High/Medium/Low priority).  
Status and priority are independent in Jira, so a Done issue with Highest priority still appears under "Expedite."

---

## 3. Fix applied

### 3.1 Restored full-history board

- **Board 4: CIRCLE board** — kept unchanged as the full-history board.
  - Filter: `project = "CIRCLE" ORDER BY Rank ASC`
  - Shows all 804 CIRCLE issues, including Done items.
  - Done column visible for completed work.

### 3.2 Created active-work board

- **Board 10: CIRCLE Active Work** — new kanban board.
  - Filter: `CIRCLE Active Work Filter` (id 10008)
  - JQL: `project = CIRCLE AND status not in (Done, Passed, Skipped, "Manual Testing Completed") ORDER BY Rank ASC`
  - Shows only active/pending work.
  - Shared with the CIRCLE project.

### 3.3 Verification

| Board | Total issues | Status breakdown |
|-------|--------------|------------------|
| CIRCLE board (full history) | 804 | 801 Done + 3 To Do |
| CIRCLE Active Work | 3 | 3 To Do |

---

## 4. Remaining genuine pending work

| Issue | Status | Summary |
|-------|--------|---------|
| CIRCLE-266 | To Do | Enable Supabase Auth leaked password protection |
| CIRCLE-298 | To Do | Enable leaked password protection in Supabase Auth settings |
| CIRCLE-299 | To Do | Test sign-up with a known-breached password |

These 3 are deferred until Supabase Pro upgrade (after 1st client). Tracked in Confluence: [Post-First-Client Upgrade Checklist](https://forgeashsworkspace-43851024.atlassian.net/wiki/spaces/FO/pages/3964995).

---

## 5. How to use the two boards

### For daily work — use CIRCLE Active Work
- Go to **CIRCLE Active Work** board.
- Shows only what needs attention: 3 To Do items.
- No 800+ Done items cluttering the view.

### For full history — use CIRCLE board
- Go to **CIRCLE board**.
- Shows all 804 CIRCLE issues.
- Done column contains 801 completed items.
- Swimlanes (Expedite / Everything Else) still appear because they are configured by priority.

### If you want to remove Expedite/Everything Else swimlanes
This requires manually editing the original CIRCLE board in Jira:
1. Go to **CIRCLE board → Board → Configure board**.
2. Click **Swimlanes**.
3. Change **Base swimlanes on** from **Priority** to **None**.
4. The board will then show a single swimlane with columns only.

API does not expose swimlane configuration, so this step must be done in the Jira UI.

---

## 6. Recommendations for future process hygiene

1. **Use CIRCLE Active Work for standups and daily tracking.**
2. **Use CIRCLE board for retrospectives, release notes, and historical lookup.**
3. **When you ship a release, set fixVersion on Done issues and release it.** This will let the main board hide completed work under "See older work items" while keeping it accessible.
4. **Consider changing swimlanes to "Epics" or "None"** on the main board if the Priority-based Expedite/Everything Else split is no longer meaningful.
