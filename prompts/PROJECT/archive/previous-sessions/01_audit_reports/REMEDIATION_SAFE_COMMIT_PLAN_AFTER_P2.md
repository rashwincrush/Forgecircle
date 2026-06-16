# REMEDIATION_SAFE_COMMIT_PLAN_AFTER_P2

**Plan Date:** 2026-06-07  
**Branch:** audit/existing-feature-db-gap-fixes-2025-06-07  
**Commit:** 1c577bd

---

## COMMIT GROUPS

### Group 1: Crash Recovery Documents
**Files:**
- `REMEDIATION_CRASH_RECOVERY_AFTER_P2.md`
- `REMEDIATION_DB_REPO_MIGRATION_RECONCILIATION.md`
- `REMEDIATION_FINAL_SECURITY_SNAPSHOT_AFTER_P2.md`
- `REMEDIATION_FINAL_PERFORMANCE_SNAPSHOT_AFTER_P2.md`
- `REMEDIATION_FINAL_BUILD_TEST_SNAPSHOT_AFTER_P2.md`
- `REMEDIATION_MASTER_INDEX_AFTER_P2.md`
- `REMEDIATION_P3_BACKLOG_AFTER_P2.md`

**Commit message:** `docs: add P2 crash recovery and post-certification snapshots`

### Group 2: Audit Documents (if not committed)
**Files:**
- `AUDIT_*.md` (8 audit files)
- `REMEDIATION_*.md` (P0/P1/P2 remediation files)

**Commit message:** `docs: add audit and remediation reports for P0/P1/P2 certification`

### Group 3: P0/P1/P2 Migrations
**Files:**
- `supabase/migrations/20260607_*.sql`

**Commit message:** `db: add P0/P1/P2 security and performance remediation migrations`

### Group 4: Test Infrastructure
**Files:**
- `frontend/tests/e2e/*.spec.ts`
- `frontend/tests/utils/consoleCapture.ts`

**Commit message:** `test: add E2E certification tests and console capture utility`

### Group 5: Frontend Fixes
**Files:**
- `frontend/src/App.js`
- `frontend/src/components/Auth/ProtectedRoute.js`
- `frontend/src/components/Jobs/JobPostingForm.js`
- `frontend/src/components/Admin/UserApprovalDashboard.js`
- `frontend/src/components/Messages/ConnectionManager.js`
- `frontend/src/components/shared/ConnectionCTA.jsx`
- `frontend/tests/fixtures/auth.ts`
- `frontend/playwright.config.ts`

**Commit message:** `fix: apply P0 access control and P2 test selector fixes`

---

## PRE-COMMIT CHECKS

| Check | Command | Expected |
|-------|---------|----------|
| Git diff stat | `git diff --stat` | Shows changed files |
| Git status short | `git status --short` | Lists all changes |
| Build passes | `npm run build` | Exit code 0 |
| No secrets in diff | Manual review | No credentials exposed |

---

## COMMIT EXECUTION STATUS

| Group | Status | Commit Hash |
|-------|--------|-------------|
| Group 1: Crash recovery docs | 🔄 Ready to commit | — |
| Group 2: Audit documents | 🔄 Ready to commit | — |
| Group 3: Migrations | 🔄 Ready to commit | — |
| Group 4: Test infrastructure | 🔄 Ready to commit | — |
| Group 5: Frontend fixes | 🔄 Ready to commit | — |

**Next Action:** Execute commits in order, then create certified tag.
