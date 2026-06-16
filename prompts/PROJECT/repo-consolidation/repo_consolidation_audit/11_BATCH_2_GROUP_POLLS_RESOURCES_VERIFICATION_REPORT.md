# Batch 2 — Group Polls & Resources Verification Report

**Date:** 2026-06-09
**Auditor:** DebugDeep + ProductArchitect + FeatureLifecycle Auditor + SecurityAudit + QAEngineer (FADOS V4)
**Target Repo:** `/Users/ashwin/Desktop/AI Projects/Alumni-Standalone-CLEAN-RESCUE`
**Working Branch:** `harvest/group-polls-resources-verification-20260609`
**Source Repo:** `Alumni Tenant` (inspected only)

---

## Phase A — Branch Safety

| Check | Result |
|-------|--------|
| Repo path | `/Users/ashwin/Desktop/AI Projects/Alumni-Standalone-CLEAN-RESCUE` |
| Current branch | `harvest/group-polls-resources-verification-20260609` |
| Parent branch | `harvest/job-offer-letter-flow-20260609` |
| Working tree | Clean (one untracked Batch 1 report) |
| Latest commit | `0f02597 feat(jobs): remove orphaned broken offer letter components` |

---

## Phase B — Source File Existence Check (Alumni Tenant)

| File | Expected Path | Status |
|------|---------------|--------|
| `GroupPollsTab.jsx` | `frontend/src/components/Groups/GroupPollsTab.jsx` | **NOT FOUND** |
| `GroupResourcesTab.jsx` | `frontend/src/components/Groups/GroupResourcesTab.jsx` | **NOT FOUND** |
| `GroupDetail.js` | `frontend/src/components/Groups/GroupDetail.js` | **NOT FOUND** |
| `GroupManage.jsx` | `frontend/src/pages/GroupManage.jsx` | **NOT FOUND** |

**Additional searches in Alumni Tenant:**
- `frontend/src/components/Groups/` directory: **Does not exist**
- Any `*Poll*` or `*Resource*` files in `frontend/src/`: **None found**
- Any `*Group*` pages in `frontend/src/pages/`: **None found**

**Conclusion:** The source files reported in the Phase 2 audit as existing in Alumni Tenant **do not exist**. This is a second consecutive false positive from the discovery subagent.

---

## Phase C — Canonical Implementation Inspection (CLEAN_RESCUE)

### UI Components

| Component | Status | Wired? | Quality |
|-----------|--------|--------|---------|
| `GroupPollsTab.jsx` | **EXISTS** | Yes, imported in `GroupDetail.js` lines 53, rendered line 1845 | Full-featured: create, vote, view results, close, delete, progress bars, date formatting, empty states, loading skeletons |
| `GroupResourcesTab.jsx` | **EXISTS** | Yes, imported in `GroupDetail.js` line 54, rendered line 1855 | Full-featured: create, pin/unpin, download, delete, type icons, file sizes, uploader names, empty states, loading skeletons |
| `GroupDetail.js` | **EXISTS** | Yes, hosts both tabs with proper ARIA tab navigation (lines 1482-1497, 1843-1856) | Complete tab switching with `activeTab` state, keyboard accessible |

### Sub-components (inline in tabs)

| Component | Location | Features |
|-----------|----------|----------|
| `CreatePollForm` | `GroupPollsTab.jsx` line 236 | Question, description, options, multiple choice, end date |
| `CreateResourceForm` | `GroupResourcesTab.jsx` line 225 | Title, description, type selector, URL, file upload |

### Database

| Table | Status | RLS | Indexes |
|-------|--------|-----|---------|
| `group_polls` | **EXISTS** migration + schema | **ENABLED** | `idx_group_polls_group`, `idx_group_polls_status` |
| `group_poll_options` | **EXISTS** migration + schema | **ENABLED** | `idx_poll_options_poll` |
| `group_poll_votes` | **EXISTS** migration + schema | **ENABLED** | `idx_poll_votes_poll`, `idx_poll_votes_voter`, `idx_poll_votes_option` |
| `group_resources` | **EXISTS** migration + schema | **ENABLED** | `idx_group_resources_group`, `idx_group_resources_pinned`, `idx_group_resources_type` |

### RLS Policies (Verified)

**Group Polls:**
- `group_polls_select` — visible to group members OR admin
- `group_polls_insert` — insertable by group members (created_by = auth.uid())
- `group_polls_update` — updatable by creator OR group admin OR platform admin
- `group_polls_delete` — deletable by creator OR group admin OR platform admin

**Poll Options:**
- `poll_options_select` — visible to group members
- `poll_options_insert` — insertable by poll creator

**Poll Votes:**
- `poll_votes_insert` — insertable by group members, one per poll (UNIQUE constraint)
- `poll_votes_select` — visible to group members

**Group Resources:**
- `group_resources_select` — visible to group members OR admin
- `group_resources_insert` — insertable by group members (uploaded_by = auth.uid())
- `group_resources_update` — updatable by uploader OR group admin OR platform admin
- `group_resources_delete` — deletable by uploader OR group admin OR platform admin

### Answers to Phase C Questions

| # | Question | Answer | Evidence |
|---|----------|--------|----------|
| 1 | Does CLEAN_RESCUE already have group polls UI? | **YES** | `GroupPollsTab.jsx` fully implemented with create/vote/close/delete |
| 2 | Does CLEAN_RESCUE already have group resources UI? | **YES** | `GroupResourcesTab.jsx` fully implemented with create/pin/download/delete |
| 3 | Are DB tables present? | **YES** | All 4 tables in migration `20250608_add_news_polls_resources.sql` |
| 4 | Are RLS policies present? | **YES** | 12 policies covering select/insert/update/delete across all tables |
| 5 | Are polls/resources wired into GroupDetail? | **YES** | Imported lines 53-54, tab buttons lines 1482-1497, rendered lines 1843-1856 |
| 6 | Are any components orphaned or broken? | **NO** | Both tabs are fully wired, functional, and use proper Supabase patterns |
| 7 | What is the missing piece? | **NOTHING** | Feature is complete end-to-end |

---

## Phase D — Decision Matrix

| Item | Source Exists? | Canonical Exists? | Gap Real? | Risk | Decision |
|------|----------------|-------------------|-----------|------|----------|
| GroupPollsTab.jsx | **NO** | **YES** | **NO** | None | KEEP_CANONICAL |
| GroupResourcesTab.jsx | **NO** | **YES** | **NO** | None | KEEP_CANONICAL |
| group_polls table | N/A | **YES** | **NO** | None | KEEP_CANONICAL |
| group_poll_options table | N/A | **YES** | **NO** | None | KEEP_CANONICAL |
| group_poll_votes table | N/A | **YES** | **NO** | None | KEEP_CANONICAL |
| group_resources table | N/A | **YES** | **NO** | None | KEEP_CANONICAL |
| RLS policies | N/A | **YES** | **NO** | None | KEEP_CANONICAL |
| Indexes | N/A | **YES** | **NO** | None | KEEP_CANONICAL |
| GroupDetail wiring | N/A | **YES** | **NO** | None | KEEP_CANONICAL |

---

## Phase E — Action Taken

**No code changes were made.**

The feature gap was proven **false**. The canonical repo already has a complete, secure, and functional implementation of Group Polls & Resources. No files were copied from Alumni Tenant (source files don't exist there anyway), no files were modified, and no files were deleted.

---

## Security Verification

| Check | Command | Result |
|-------|---------|--------|
| Tenant refs in Groups/ | `grep -rn "institution_id\|tenant_id\|TenantRouteGuard..."` | **PASS** — No tenant refs |
| Service role in Groups/ | `grep -rn "service_role\|SERVICE_ROLE_KEY"` | **PASS** — No service role key |
| Direct DB updates | Components use `supabase.from(...)` | **ACCEPTABLE** — Matches existing CLEAN_RESCUE patterns (no RPC wrapper for this feature) |

---

## Build/Test Result

**No changes were made, so no build/test delta.** The repo remains at the state verified in Batch 1:
- Build: PASS (pre-existing ESLint warnings only)
- Tests: PASS (3 passed, 2 skipped, 25 tests total)

---

## Unresolved Issues

1. **Second consecutive discovery audit false positive.** The Phase 2 subagent reported Group Polls & Resources as existing in Alumni Tenant and "missing or weaker" in CLEAN_RESCUE. In reality:
   - Source files do not exist in Alumni Tenant
   - CLEAN_RESCUE has a complete, properly implemented version

2. **Root cause:** The subagent may have inferred features from migration file names or DB table names rather than inspecting actual source files.

3. **Recommendation for future audits:** Before declaring a feature "missing," verify:
   - Source file existence with `test -f` or `ls`
   - Canonical implementation with `grep -rl` and direct file reads
   - Do not rely solely on subagent reports for feature existence claims

---

## Recommendation

**No harvest needed for Group Polls & Resources.**

**For Batch 3 and beyond:** Apply the same verification-first discipline. Before planning any harvest:
1. Verify source file existence with shell commands
2. Verify canonical state with direct file inspection
3. Only proceed if BOTH conditions are true:
   - Source file exists in Alumni Tenant
   - Canonical implementation is genuinely missing or weaker

**Remaining candidates to verify:**
- Notification Batching
- Alumni Roster CSV Ingest
- Audit Log Archive
- Vitest/Playwright Test Infrastructure
- Mobile App Shell (Capacitor)
- FastAPI Backend Reference

---

*End of Batch 2. No files modified.*
