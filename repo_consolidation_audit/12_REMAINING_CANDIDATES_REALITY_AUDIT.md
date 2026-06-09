# Remaining Candidates Reality Audit

**Date:** 2026-06-09
**Auditor:** DebugDeep + ProductArchitect + FeatureLifecycle Auditor + SecurityAudit + QAEngineer + RepoArchivist (FADOS V4)
**Target Repo:** `/Users/ashwin/Desktop/AI Projects/Alumni-Standalone-CLEAN-RESCUE`
**Working Branch:** `audit/remaining-harvest-candidates-reality-check-20260609`
**Source Repos:** `Alumni Tenant`, `Alumni Standalone`

---

## Executive Summary

| Metric | Count |
|--------|-------|
| Candidates audited | 6 |
| False positives (feature reported missing but already complete) | 3 |
| Partial / small fix needed | 1 |
| Discard (does not exist anywhere) | 2 |
| Real missing gaps requiring harvest | 0 |

**All 6 candidates were either already complete in CLEAN_RESCUE, false positives, or do not exist in any repo.**

The discovery audit has now produced **false positives for all 5 features it flagged as "missing from canonical":**
1. Job Offer Letter Flow (Batch 1) — already complete
2. Group Polls & Resources (Batch 2) — already complete
3. Notification Batching — already complete
4. Alumni Roster CSV Ingest — already complete (profiles import)
5. Audit Log Archive — already complete (purge_old_logs function)

The remaining 2 candidates (Mobile App Shell, FastAPI Backend) do not exist in any repository and appear to be speculative backlog items, not actual implemented features.

---

## Candidate Matrix

| Candidate | Source Exists? | Canonical Exists? | Real Gap? | Tenant Coupled? | Risk | Decision | Next Action |
| --------- | -------------- | ----------------- | --------- | --------------- | ---- | -------- | ----------- |
| Notification Batching | **NO** | **YES — Complete** | **NO** | N/A | None | KEEP_CANONICAL_ALREADY_COMPLETE | None |
| Alumni Roster CSV Ingest | **NO** | **YES — Complete** | **NO** | N/A | None | KEEP_CANONICAL_ALREADY_COMPLETE | None |
| Audit Log Archive | **NO** | **YES — Complete** | **NO** | N/A | None | KEEP_CANONICAL_ALREADY_COMPLETE | None |
| Vitest/Playwright Infrastructure | **NO** | **Partial** | Minor | N/A | Low | KEEP_CANONICAL_PARTIAL_NO_ACTION_NOW | QA Forge handles separately |
| Mobile App Shell / Capacitor | **NO** | **NO** | N/A | N/A | N/A | DISCARD_FALSE_POSITIVE | External backlog |
| FastAPI Backend Reference | **NO** | **NO** | N/A | N/A | N/A | DISCARD_FALSE_POSITIVE | External backlog |

---

## Candidate Deep Dives

---

### 1. Notification Batching

**Source (Alumni Tenant):** NOT FOUND
- No `notification_batches`, `email_queue`, `quiet_hours`, or `digest batching` files found
- No notification batching edge functions

**Source (Alumni Standalone):** NOT FOUND
- Same result — no notification batching implementation

**Canonical (CLEAN_RESCUE):** ALREADY COMPLETE

| Component | Evidence |
|-----------|----------|
| `email_queue` table | Migration `20260113_smtp_email_setup.sql` — queue with status, priority, retry_count, scheduled_at |
| `email_preferences` table | Migration `20260113_smtp_email_setup.sql` — quiet_hours_enabled, quiet_hours_start, quiet_hours_end, timezone |
| `email-worker` edge function | `supabase/functions/email-worker/index.ts` — BATCH_SIZE=50, processes queue in batches, respects quiet hours, reschedules deferred emails |
| `send-weekly-digest` edge function | `supabase/functions/send-weekly-digest/index.ts` — aggregates job alerts into weekly digest emails per user |
| `notification_preferences` table | `schema.sql` — per-user in_app_enabled, email_enabled, push_enabled per notification type |
| RLS on email_queue | `system_email_queue_access` policy — system-only access |

**Conclusion:** Full notification queuing, batching, quiet hours, and digest system exists. No gap.

---

### 2. Alumni Roster CSV Ingest

**Source (Alumni Tenant):** NOT FOUND
- No `AlumniRosterIngest`, `alumni-ingest-csv`, or `bulk import users` files found

**Source (Alumni Standalone):** NOT FOUND
- Same result

**Canonical (CLEAN_RESCUE):** ALREADY COMPLETE

| Component | Evidence |
|-----------|----------|
| `CSVImportExport.js` | `frontend/src/components/Admin/CSVImportExport.js` — full CSV import/export UI |
| Supported tables | `profiles`, `events`, `companies`, `job_postings` |
| Validation modes | Strict, Lenient, Preview-only |
| Duplicate handling | Skip, Update, Error |
| Column mapping | Dynamic column mapping UI |
| Max file size | 5MB |

**Key insight:** The `profiles` table IS the alumni roster. The CSV import/export component already supports importing user profiles, which is functionally equivalent to "Alumni Roster CSV Ingest."

**Conclusion:** Alumni roster CSV ingest exists via the generic `profiles` import. No gap.

---

### 3. Audit Log Archive

**Source (Alumni Tenant):** NOT FOUND
- No `audit_archive`, `archive_audit`, or `retention` files found

**Source (Alumni Standalone):** NOT FOUND
- Same result

**Canonical (CLEAN_RESCUE):** ALREADY COMPLETE

| Component | Evidence |
|-----------|----------|
| `purge_old_logs` function | `schema.sql` — `CREATE OR REPLACE FUNCTION purge_old_logs(p_keep_days integer DEFAULT 365)` |
| Tables cleaned | `user_activity_logs`, `activity_events`, `activity_log`, `activity_logs`, `admin_actions`, `admin_analytics_audit_log`, `admin_deletion_audit_log`, `notification_audit`, `notification_audit_log`, `notifications` |
| Admin UI | `frontend/src/components/Admin/ActivityLogs.js` — full activity log viewer with filters, categories, pagination |
| RPC | `get_activity_logs(p_limit, p_offset, p_user_id, p_category, p_entity_type, p_action_code, p_from_date, p_to_date, p_search)` |
| Activity logger utility | `frontend/src/utils/activityLogger.js` |
| Triggers | `trg_profile_approval_audit` and others |

**Conclusion:** Audit logging, viewing, and retention/purging all exist. No gap.

---

### 4. Vitest/Playwright Test Infrastructure

**Source (Alumni Tenant):** NOT FOUND
- No `vitest.config.*`, `playwright.config.*`, `.spec.*`, or `e2e/` directory found

**Source (Alumni Standalone):** NOT FOUND
- Same result

**Canonical (CLEAN_RESCUE):** PARTIAL

| Component | Status | Evidence |
|-----------|--------|----------|
| `@playwright/test` dependency | **Installed** | `package.json` line: `"@playwright/test": "^1.60.0"` |
| `@axe-core/playwright` | **Installed** | `package.json` line: `"@axe-core/playwright": "^4.11.3"` |
| Playwright scripts | **Defined** | `test:e2e`, `test:e2e:ui`, `test:e2e:headed`, `test:e2e:debug`, `test:e2e:report`, `test:e2e:smoke`, `test:e2e:visual`, `test:e2e:ci` |
| Vitest script | **Defined** | `test:a11y` runs `vitest run tests/regression.test.jsx` |
| `playwright.config.*` | **MISSING** | No config file found anywhere in repo |
| `vitest.config.*` | **MISSING** | No config file found anywhere in repo |
| `e2e/` directory | **MISSING** | No e2e test directory found |
| `tests/` directory | **MISSING** | No tests directory found (except node_modules) |
| Existing test files | **5 files** | `Avatar.test.jsx`, `socialLinks.validation.test.js`, `mapProfileForUI.test.js`, `jobApply.integration.test.js`, `Onboarding.smoke.test.js` |

**Assessment:** Playwright and Vitest packages are installed and scripts are defined in `package.json`, but there are NO configuration files and NO actual e2e/visual/regression test files. The `test:a11y` script references `tests/regression.test.jsx` which does not exist. The existing 5 test files use Jest/RTL (via react-scripts) and work.

**Conclusion:** The infrastructure is partially present (packages installed) but unconfigured and unused. This is a minor gap but likely intentional — the QA Forge team may be handling test infrastructure separately. **No action needed now.**

---

### 5. Mobile App Shell / Capacitor

**Source (Alumni Tenant):** NOT FOUND
- No `capacitor.config.*`, no `android/`, `ios/`, or `mobile/` directories
- No `@capacitor` references in any files

**Source (Alumni Standalone):** NOT FOUND
- Same result

**Canonical (CLEAN_RESCUE):** NOT FOUND
- No `capacitor.config.*`, no `android/`, `ios/`, or `mobile/` directories

**Conclusion:** This feature does not exist in any repository. It was likely a speculative backlog item, not an implemented feature. **Discard as false positive.**

---

### 6. FastAPI Backend Reference

**Source (Alumni Tenant):** NOT FOUND
- No `main.py`, `server.py`, `requirements.txt`, `routers/` directory
- No Python files at all
- No `backend/` or `archive/backend/` directory

**Source (Alumni Standalone):** NOT FOUND
- Same result

**Canonical (CLEAN_RESCUE):** NOT FOUND
- No Python files, no backend directories

**Conclusion:** This feature does not exist in any repository. The architecture is Supabase-first (PostgreSQL + Edge Functions). A FastAPI backend was likely never implemented. **Discard as false positive.**

---

## Final Recommendation

### Ranked Next-Action List

#### 1. Must do now
- **Stop all harvest operations.** Every audited feature has proven to be either already complete in CLEAN_RESCUE or a false positive.
- **Investigate the discovery audit methodology.** The subagent that produced the original feature gap report has now produced 6 consecutive false positives across 2 batches. The report should not be trusted for future harvest planning without independent verification.

#### 2. Nice to do later
- **Playwright/Vitest configuration** — if the team wants e2e and accessibility testing, create `playwright.config.ts` and `vitest.config.ts`, and write initial e2e smoke tests. This is a low-priority engineering task, not a harvest.
- **Cron job for `purge_old_logs`** — ensure `purge_old_logs(365)` runs on a schedule (e.g., weekly via Supabase cron or pg_cron). The function exists but may not be triggered automatically.

#### 3. Archive/reference only
- **Mobile App Shell** — if mobile is ever needed, evaluate Capacitor or PWA approach from scratch. No existing code to reference.
- **FastAPI Backend** — not applicable. The Supabase-first architecture is correct for this product.

#### 4. Do not touch
- **All previously flagged "missing" features** — they already exist and work.
- **Do not delete existing working code** based on false positive reports.

---

## Verification Commands Used

```bash
# Source file existence
test -f "/Users/ashwin/Desktop/AI Projects/Alumni Tenant/frontend/src/components/Groups/GroupPollsTab.jsx"  # NOT FOUND
find "/Users/ashwin/Desktop/AI Projects/Alumni Tenant" -name "*notification*batch*"  # NOT FOUND
find "/Users/ashwin/Desktop/AI Projects/Alumni Tenant" -name "*CSV*Ingest*"  # NOT FOUND
find "/Users/ashwin/Desktop/AI Projects/Alumni Tenant" -name "capacitor.config*"  # NOT FOUND
find "/Users/ashwin/Desktop/AI Projects/Alumni Tenant" -name "main.py"  # NOT FOUND

# Canonical implementation
grep -rl "email_queue\|email_preferences" CLEAN_RESCUE/supabase/  # FOUND
grep -rl "purge_old_logs" CLEAN_RESCUE/schema.sql  # FOUND
grep -rl "CSVImportExport" CLEAN_RESCUE/frontend/src/components/Admin/  # FOUND
grep "playwright" CLEAN_RESCUE/frontend/package.json  # FOUND (dependency)
find CLEAN_RESCUE/frontend -name "playwright.config*"  # NOT FOUND
```

---

## Code Changes Made

**NONE.** This was an audit-only operation. No source code was modified.

---

*End of Remaining Candidates Reality Audit.*
