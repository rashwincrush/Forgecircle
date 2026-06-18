# P5 Commit Gate — Scope Lock
**Date:** 2026-06-18
**Branch:** fados-role-workflow-closure-2026-06-17
**Base Commit:** c6c57f71d90c0ee1e2973d568cd3a249ad037de9

---

## 1. File Classification (P1–P4 Work)

### P4 Files (This Session)

| File | Type | Status | Safe to Commit |
|------|------|--------|---------------|
| `supabase/migrations/20260618_fix_process_notification_digests.sql` | DB migration | Untracked | ✅ Yes — function-only fix, no secrets |
| `supabase/migrations/20260618_remove_telegram_placeholder_cron.sql` | DB migration | Untracked | ✅ Yes — cron removal, no secrets |
| `frontend/tests/e2e/notification-runtime-proof.spec.ts` | Test code | Untracked | ✅ Yes — test file, no secrets |
| `P4_DIGEST_BUG_DISCOVERY_REPORT.md` | Report | Untracked | ✅ Yes — documentation |
| `P4_DIGEST_BUGFIX_REPORT.md` | Report | Untracked | ✅ Yes — documentation |
| `P4_TELEGRAM_FALLBACK_DISCOVERY_REPORT.md` | Report | Untracked | ✅ Yes — documentation |
| `P4_TELEGRAM_FALLBACK_FIX_REPORT.md` | Report | Untracked | ✅ Yes — documentation |
| `P4_NOTIFICATION_BUGFIX_SCOPE_LOCK.md` | Report | Untracked | ✅ Yes — documentation |
| `P4_NOTIFICATION_RUNTIME_BUGFIX_FINAL_REPORT.md` | Report | Untracked | ✅ Yes — documentation |
| `P4_FINAL_CLAIMSAFETY_VERDICT.md` | Report | Untracked | ✅ Yes — documentation |

### P3 Files (Prior Session — Already Tracked, Modified)

| File | Type | Status | Safe to Commit |
|------|------|--------|---------------|
| `frontend/.eslintrc.json` | Config | Modified | ✅ Yes — lint rule changes |
| `frontend/src/App.css` | Product CSS | Modified | ✅ Yes — ocean-600 contrast fix |
| `frontend/tailwind.config.js` | Config | Modified | ✅ Yes — color token fix |
| `frontend/src/api/notifications.js` | Product code | Modified | ✅ Yes — type allowlist |
| `frontend/src/components/Auth/Profile.js` | Product code | Modified | ✅ Yes — avatar alt text |
| `frontend/src/components/Directory/ChipBar.jsx` | Product code | Modified | ✅ Yes — aria label fix |
| `frontend/src/components/Jobs/ApplicationTracking.js` | Product code | Modified | ✅ Yes — lint fix |
| `frontend/src/components/Jobs/JobApplicationStatus.js` | Product code | Modified | ✅ Yes — alt text fix |
| `frontend/src/components/Jobs/ManageJobApplications.js` | Product code | Modified | ✅ Yes — img alt fix |
| `frontend/src/components/common/Transitions.jsx` | Product code | Modified | ✅ Yes — eslint disable |
| `frontend/src/components/ui/Drawer.jsx` | Product code | Modified | ✅ Yes — eslint disable |
| `frontend/src/contexts/AuthContext.js` | Product code | Modified | ✅ Yes — unused var removal |
| `frontend/src/hooks/useConnections.js` | Product code | Modified | ✅ Yes — unused var removal |
| `frontend/src/pages/PlanUpgradePage.jsx` | Product code | Modified | ✅ Yes — unused var removal |
| `frontend/src/services/jobService.js` | Product code | Modified | ✅ Yes — unused var removal |
| `frontend/src/utils/apiClient.js` | Product code | Modified | ✅ Yes — unused var removal |
| `frontend/src/utils/blockedUserError.js` | Product code | Modified | ✅ Yes — unused var removal |
| `frontend/src/utils/jobErrors.js` | Product code | Modified | ✅ Yes — unused var removal |
| `frontend/src/utils/jobMapping.js` | Product code | Modified | ✅ Yes — unused var removal |
| `frontend/src/utils/sanitize.js` | Product code | Modified | ✅ Yes — unused var removal |
| `frontend/tests/e2e/notification-overhaul.spec.ts` | Test code | Modified | ✅ Yes — test fixes |
| `frontend/tests/e2e/profile-settings-workflows.spec.ts` | Test code | Modified | ✅ Yes — test fixes |
| `P3_A11Y_CONTRAST_CLOSURE_REPORT.md` | Report | Untracked | ✅ Yes — documentation |
| `P3_A11Y_LINT_NOTIFICATION_SCOPE_LOCK.md` | Report | Untracked | ✅ Yes — documentation |
| `P3_FINAL_CLAIMSAFETY_VERDICT.md` | Report | Untracked | ✅ Yes — documentation |
| `P3_LINT_CLEANUP_REPORT.md` | Report | Untracked | ✅ Yes — documentation |
| `P3_NOTIFICATION_RUNTIME_PROOF_REPORT.md` | Report | Untracked | ✅ Yes — documentation |

### P1–P2 Files (Prior Sessions — Already Tracked, Modified)

Many test files, product files, and reports from earlier phases. All are safe to commit (no secrets detected in prior scans).

### Unsafe / Do Not Commit

| File | Reason |
|------|--------|
| `frontend/.env.e2e.local` | Gitignored env file (already tracked, but contains credentials) |
| `frontend/node_modules/` | Gitignored |
| `frontend/build/` | Gitignored build output |
| `frontend/test-results/` | Gitignored Playwright traces |
| `frontend/playwright-report/` | Gitignored Playwright reports |
| Any file with `password`, `token`, `secret`, `key` in name | To be verified in Phase 3 |

---

## 2. Scope Boundaries

### In Scope for Commit
- All DB migrations (safe, no secrets)
- All test files (safe, no secrets)
- All report/documentation files (safe, no secrets)
- All product code changes (lint fixes, a11y fixes, notification fixes)
- All config changes (eslint, tailwind)

### Out of Scope
- `.env` files (gitignored)
- Build artifacts (gitignored)
- Playwright traces/screenshots in test-results (gitignored)
- node_modules (gitignored)

---

*Scope locked. Proceeding to Phase 1 — Migration Safety Audit.*
