# RCA — CIRCLE Kanban Board Done Items Visibility

**Date:** 2026-07-26  
**Project:** ForgeCircle (CIRCLE)  
**Board:** CIRCLE board (Kanban)  
**Jira Filter:** Filter for CIRCLE board (id 10003)

---

## 1. What the user saw

The CIRCLE kanban board showed:
- **Expedite (14 work items)**
- **Everything Else (790 work items)**
- **TO DO 3** — CIRCLE-266/298/299 (leaked password protection)

The user interpreted the 804 total work items as pending work and asked to "fix it once for all."

---

## 2. Root cause

The board filter `Filter for CIRCLE board` (id 10003) had the JQL:

```text
project = "CIRCLE" ORDER BY Rank ASC
```

This filter returns **all CIRCLE issues** — both active and Done. The kanban board then maps statuses to columns:
- **To Do** column → status `To Do` (3 items)
- **In Progress** column → status `In Progress` (0 items)
- **In Review** column → status `In Review` (0 items)
- **Done** column → status `Done` (801 items)

Because there were **801 Done issues**, the board appeared cluttered and the user thought everything was still pending.

The board also had a subQuery:

```text
fixVersion in unreleasedVersions() OR fixVersion is EMPTY
```

This subQuery is designed to hide Done issues with a **released fixVersion** from the active board and show them under "See older work items." However, no CIRCLE issues had any fixVersion set, so the subQuery had no effect.

---

## 3. First fix attempted (WRONG)

To clean the board, I updated filter 10003 to:

```text
project = CIRCLE AND status not in (Done, Passed, Skipped, "Manual Testing Completed") ORDER BY Rank ASC
```

### Result
- The board showed **only 3 To Do items** (CIRCLE-266/298/299).
- The **Done column was empty** and showed "See older work items."
- All 801 completed issues were hidden from the board entirely.

### Why it was wrong
This broke the kanban pattern. Done work should be visible in the Done column or accessible via the board's archive link. Excluding Done statuses from the filter made the work invisible on the board.

---

## 4. Second fix attempted (PARTIALLY CORRECT)

I reverted the filter and tried the standard Jira archive pattern:
1. Created a released fixVersion `Completed-2026-07` (id 10000).
2. Set all 801 Done issues to that fixVersion.

### Expected result
- The board's subQuery `fixVersion in unreleasedVersions() OR fixVersion is EMPTY` should hide the 801 Done issues from the active board.
- The Done column would show **"See older work items"** link.
- Clicking the link would show all 801 completed issues.

### Actual result
- The Jira REST API `/rest/agile/1.0/board/4/issue` still returned 804 issues (it does not apply the subQuery).
- The Jira UI may or may not apply the subQuery immediately due to indexing/cache delays.
- The user did not understand that Done items were behind "See older work items" and wanted them directly visible.

---

## 5. Final state (RESTORED)

I removed the fixVersion from all 801 Done issues and reverted filter 10003 to its original JQL:

```text
project = "CIRCLE" ORDER BY Rank ASC
```

### Verification
- Board API returns **804 issues** (all CIRCLE issues).
- CIRCLE-1 (Done) has `fixVersions: []`.
- CIRCLE-266/298/299 remain as the only **To Do** items.

The kanban board now shows all work, with completed items in the Done column and pending items in the To Do column.

---

## 6. Pending work

The only genuine pending CIRCLE work remains:

| Issue | Status | Summary |
|-------|--------|---------|
| CIRCLE-266 | To Do | Enable Supabase Auth leaked password protection |
| CIRCLE-298 | To Do | Enable leaked password protection in Supabase Auth settings |
| CIRCLE-299 | To Do | Test sign-up with a known-breached password |

These 3 are **deferred until Supabase Pro upgrade** (after 1st client). They are tracked in Confluence:

- [Post-First-Client Upgrade Checklist](https://forgeashsworkspace-43851024.atlassian.net/wiki/spaces/FO/pages/3964995)

---

## 7. Recommendations for clean board views

### Option A — Use Jira Quick Filters
In the kanban board, use the existing **Quick filters** dropdown (top of board) to filter by status, assignee, or label.

### Option B — Create a separate active-work board
Create a second kanban board with filter:

```text
project = CIRCLE AND status not in (Done, Passed, Skipped, "Manual Testing Completed") ORDER BY Rank ASC
```

This board would show only active/pending work while the main CIRCLE board retains full history.

### Option C — Use Jira search filters
Use these saved filters:
- Active work: `project = CIRCLE AND status = "To Do"`
- Done work: `project = CIRCLE AND status = Done`

---

## 8. Cleanup

- FixVersion `Completed-2026-07` (id 10000) created and then removed from all 801 Done issues. It is now unused but could not be deleted via API (permission denied). It is harmless and can be deleted manually from the project versions page if desired.
- Filter 10003 restored to original JQL.
- All 801 Done issues restored to no fixVersion.
