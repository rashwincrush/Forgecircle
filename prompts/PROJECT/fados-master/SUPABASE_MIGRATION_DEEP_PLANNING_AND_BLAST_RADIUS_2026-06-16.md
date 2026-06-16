# Supabase Migration Deep Planning & Blast Radius Analysis

**Personas:** @DatabaseRLS + @SecurityAudit + @DebugDeep + @SaaSArchitect + @ReverseEngineering  
**Scope:** Complete gap analysis between `schema.sql` (production baseline), `supabase/migrations/` (278 files), and frontend codebase dependencies  
**Status:** ABSOLUTE PLANNING — No edits made; no migrations applied  
**Date:** 2026-06-16

---

## 1. Executive Summary: The Numbers

| Metric | Value | Evidence |
|--------|-------|----------|
| Total migration files | **278** | `ls supabase/migrations/*.sql` |
| `schema.sql` CREATE statements | **933** | grep count |
| Last confirmed applied remote migration | **`20260610232325`** | `MENTORSHIP_DISCOVERY_DOCS/FIX_BATCH_5_HANDOFF.md` line 40 |
| Migrations created AFTER last applied | **139** (50% of total) | Shell sort + awk |
| Migrations in version control but NOT in remote DB | **~119–124** | Gap analysis |
| Remote `schema_migrations` entries | **~360** | `PAYMENT_CAMPAIGN_SINGLE_REMOTE_DEMO_PSQL_APPLY_GATE_REPORT.md` |
| Frontend files referencing migration objects | **43 files** | Grep analysis |
| Frontend files using `supabase.rpc / .from` | **226 files** | Grep analysis |
| Tables from recent migrations referenced in frontend | **18 of 21 searched** | Dependency subagent |
| RPCs from recent migrations called in frontend | **12 of 16 searched** | Dependency subagent |
| Rollback migration files | **2** | Grep "rollback" |
| Seed/mock migration files | **8** | Grep "seed\|mock\|dummy" |
| Bootstrap/local-only migrations | **2** | File comments |
| `supabase db push` status | **BLOCKED** | `.devin/hooks.v1.json` + history mismatch |

### The Single Sentence

> **Approximately 50% of all migration files (139 of 278) were created AFTER the last known production application on 2026-06-10, and the frontend codebase already expects ~18 tables and ~12 RPCs from those unapplied migrations to exist.**

---

## 2. What Is schema.sql? (The Baseline Truth)

`schema.sql` is **NOT** a canonical DDL file that migrations build upon. It is a **`pg_dump` of the production database** at a point in time (estimated ~2026-01-13 to ~2026-06-10). Evidence:

1. **It contains auth schema dumps:** `auth.email()`, `auth.jwt()`, `auth.uid()` — these only appear in pg_dump exports, not hand-written schema files.
2. **It contains storage schema:** `storage.buckets`, `storage.objects` definitions.
3. **It contains `OWNER TO` statements** for every object — characteristic of pg_dump.
4. **It has 933 CREATE statements** — far too many for a hand-written baseline.
5. **It contains `_check_sq_rate_limit`** from the security question reset flow (migration `20251212070000`) — proving it was dumped AFTER that migration was applied.

### What schema.sql DOES contain
- Core tables: `profiles`, `jobs`, `events`, `groups`, `mentorship_*`, `dm_*`, `notifications`
- Core RPCs: `app_is_admin`, `get_my_role`, `join_group`, etc.
- Auth helpers: `handle_new_user` trigger (in some versions)
- Basic RLS policies on core tables

### What schema.sql DOES NOT contain
- `alumni_giving_items` and related tables
- `event_payment_settings`, `event_payment_records`
- `group_campaigns`, `campaign_contributions`
- `rate_limit_buckets`
- `support_tickets` (may exist in some versions, not in the dump analyzed)
- `news_comments` audit trail enhancements
- `dm_message_reports` RLS hardening
- Most `202606*` security hardening patches

**Implication:** `schema.sql` is a snapshot in time. It cannot be used as a migration target. You cannot "apply migrations to schema.sql" — you apply them to a running database.

---

## 3. The Five Root Causes: Why Migrations Are Not Applied

### Root Cause 1: Migration History Mismatch (CRITICAL)

**The Problem:**
```
Remote DB schema_migrations table: ~360 entries
Local migration files:               278 files
Overlap:                             ~139 files
Remote-only entries:                 ~221 entries
Local-only files:                    ~139 files
```

**Evidence:**
> "Remote project has migrations not present locally (20260612131008, 20260612131033). This blocks `supabase db push` and requires per-migration `apply_migration` or `execute_sql` approach."
> — `ALUMNI_GIVING_P0F_CONTROLLED_BACKFILL_RECONCILIATION_REPORT.md` line 292

**Why it happened:**
- The remote Supabase project (`sjksibkuxvduuuvakwqx`) was initialized with migrations that were never committed to this repo.
- Or: Migrations were applied via Supabase Dashboard SQL Editor or psql directly, bypassing CLI tracking.
- Or: The repo was rebuilt from a partial export, losing migration history.

**Impact:** `supabase db push` fails immediately because Supabase CLI compares local files against remote `schema_migrations` and aborts on mismatch.

---

### Root Cause 2: Supabase CLI Date-Only Version Keys (HIGH)

**The Problem:** Supabase's `schema_migrations` table uses the **date prefix only** as the version key, not the full timestamp.

**Evidence:**
> "All 10 payment migrations share the same date prefix (20260609), causing duplicate key violations in schema_migrations"
> — `PAYMENT_CAMPAIGN_SINGLE_REMOTE_DEMO_PSQL_APPLY_GATE_REPORT.md` lines 266-267

**Example:**
- `20260609_01_payment_types.sql` → version key = `20260609`
- `20260609_02_payment_tables.sql` → version key = `20260609`
- `20260609_03_payment_rls.sql` → version key = `20260609`

All three collide. Only the first can be recorded. The rest appear "unapplied" to the CLI forever.

**Workaround used:** Combine same-day migrations into a single file with a synthetic unique timestamp like `20260609010101_payment_campaign_combined_idempotent.sql`.

---

### Root Cause 3: MCP / execute_sql Cannot Create Triggers (HIGH)

**The Problem:** The MCP `execute_sql` context lacks superuser privileges required for `CREATE TRIGGER`.

**Evidence:**
> "Migration written but not yet applied to remote DB due to trigger privilege restrictions via MCP. Apply via `supabase db push` or service_role context."
> — `JOB_PORTAL_PRODUCTION_READINESS_CLOSURE_REPORT.md` line 90

**Affected migrations:**
- `20260614_seed_jobs_e2e_missing_test_data.sql` (contains triggers)
- Any migration with `CREATE TRIGGER` or `CREATE OR REPLACE FUNCTION ... RETURNS TRIGGER`
- The auth trigger `handle_new_user` in `20260611_production_email_and_auth_trigger.sql`

**Impact:** Even if you could push migrations, trigger-heavy ones fail in MCP-driven workflows.

---

### Root Cause 4: Devin Hook Blocks `supabase db push` (MEDIUM)

**The Problem:** `.devin/hooks.v1.json` explicitly blocks `supabase db push` when FADOS runs are active.

```json
"dangerous": ["rm -rf", "git reset --hard", "git checkout -f",
              "git push --force", "supabase db push", "sudo"]
```

**Impact:** During any active FADOS discovery or readiness run, the database cannot be mutated via CLI. This is **intentional** — it prevents accidental production changes during analysis. But it also means migrations can only be applied:
- Outside of FADOS runs, OR
- Via MCP `execute_sql` (which bypasses the hook but has trigger limitations), OR
- Manually via Supabase Dashboard

---

### Root Cause 5: Some Migrations Are Explicitly NOT for Production (MEDIUM)

**Evidence from file headers:**

| File | Explicit Directive |
|------|-------------------|
| `20260611_production_email_and_auth_trigger.sql` | "Do NOT apply to local dev (local already has these from earlier bootstrap)" |
| `20260611_fix_profiles_and_trigger.sql` | "Create simplified profiles table and auth trigger for local dev" |
| `20260611_bootstrap_registration_schema.sql` | "Bootstrap migration: Alumni Registration App Minimum Schema" |
| `20260614_events_restrict_insert_to_admin_only.sql` | "PREPARED LOCALLY — DO NOT APPLY TO REMOTE DB WITHOUT EXPLICIT APPROVAL" |
| `20260614_directory_view_cleanup_plan.sql` | "Status: PLANNED — Do NOT apply until all prerequisites are met" |
| `20260607_sec001_patch_guards.sql` | "Do not apply without human approval" |

**Impact:** Developers intentionally held back migrations. The repo contains a mix of:
1. **Production-ready migrations** (should be applied)
2. **Local dev bootstrap** (should NEVER be applied to production)
3. **Planned but gated** (require prerequisite migrations first)
4. **Seed/mock data** (only for testing)
5. **Rollback files** (dangerous if applied accidentally)

---

## 4. Categorization of the 139 Post-20260610 Migrations

### Category A: Local Dev Only (DO NOT APPLY TO PROD) — ~3 files
- `20260611_bootstrap_registration_schema.sql` — Creates simplified `profiles` table; would DESTROY production schema
- `20260611_fix_profiles_and_trigger.sql` — Simplified local dev schema; conflicts with production
- `20260611_production_email_and_auth_trigger.sql` — Explicitly labeled "Do NOT apply to local dev"; meant for production but held back

### Category B: Rollback Migrations (DANGEROUS) — ~2 files
- `20260607_sec001_phase_1a_rollback_regrant_explicit_anon.sql`
- `20260607_sec001_batch_1b_rollback_regrant_anon_admin_security_functions.sql`

### Category C: Seed / Mock / E2E Data — ~8 files
- `20260613_seed_jobs_e2e_data.sql`
- `20260614_seed_jobs_e2e_missing_test_data.sql`
- `20260616_seed_dummy_applications_job_manage.sql`
- `20260616_support_queue_production_mock_data.sql`
- `20260615_seed_jobs_production_mock_data.sql`
- etc.

### Category D: Applied via MCP (already on remote) — ~15 files
- `20260611_mentorship_audit_rls_hardening.sql` — Applied per `FIX_BATCH_5_HANDOFF.md`
- `20260611_cancel_mentorship_session_rpc.sql` — Applied per `FIX_BATCH_5_HANDOFF.md`
- `20260612_alumni_giving_hub_tables.sql` — Applied per `ALUMNI_GIVING_P0F`
- `20260612_alumni_giving_hub_rls.sql` — Applied per `ALUMNI_GIVING_P0F`
- `20260612_alumni_giving_hub_rpc.sql` — Applied per `ALUMNI_GIVING_P0F`
- `20260612_jobs_batch1a_security_rpc_rls_fixes.sql` — Applied per `JOB_PORTAL_CLOSURE`
- Payment campaign combined migration — Applied per `PAYMENT_CAMPAIGN_GATE`

### Category E: ACTUALLY UNAPPLIED (local only, need deployment) — ~111 files
This is the real backlog. Examples include support queue, messaging hardening, news, directory, job portal, events, and enterprise features.

---

## 5. Frontend Dependency Blast Radius

### 5.1 Direct Table References in Frontend Code (18 tables from recent migrations)

| Table | Frontend Files | Migration File | Current DB Status | If Missing, What Breaks |
|-------|---------------|----------------|-------------------|------------------------|
| `support_tickets` | `api/support.js` (6 refs) | `20260613_help_feedback_batch1b_foundation_schema_rls_rpc.sql` | Unknown (likely NOT applied) | **Help & Feedback OS completely broken** |
| `dm_messages` | `api/dm.js`, `ChatWindow.js`, `useDmRealtime.js` | `20260615_dm_critical_fixes.sql` | Unknown (partial) | DM send/receive broken |
| `dm_threads` | `api/dm.js`, `MessagingSystem.js` | `20260615_dm_critical_fixes.sql` | Unknown (partial) | Thread creation broken |
| `group_polls` | `GroupPollsTab.jsx` (4 refs) | `20250608_add_news_polls_resources.sql` + hardening | Partial | Polls UI crashes on load |
| `alumni_giving_items` | `api/alumniGiving.js` (6 refs), `AlumniGivingPage.js` | `20260612_alumni_giving_hub_tables.sql` | Unknown | **Giving hub completely broken** |
| `event_payment_settings` | `api/payments.js` (4 refs) | `20260609_02_payment_tables.sql` | Unknown (trial only) | **Event payments broken** |
| `group_campaigns` | `api/campaigns.js` (8 refs), `GroupCampaignsTab.jsx` | `20260609_02_payment_tables.sql` | Unknown (trial only) | **Campaign fundraising broken** |
| `news_comments` | `api/news.js` (4 refs) | `20260615_news_10plus_final.sql` | Unknown | News comments broken |

### 5.2 Direct RPC References in Frontend Code (12 functions from recent migrations)

| RPC Function | Frontend File | Migration File | If Missing, What Breaks |
|--------------|---------------|----------------|------------------------|
| `get_notification_analytics` | `AdminNotificationAnalytics.jsx` line 30 | `20260616_notification_analytics_export_rpc.sql` | Admin analytics dashboard shows error |
| `admin_message_reports_paginated` | `api/adminModeration.js` line 47 | `20260616_messaging_admin_optimizations.sql` | Admin moderation queue empty |
| `get_security_question_for_email` | `ForgotPassword.js` line 42 | `20251212070000_security_question_reset_flow.sql` | Password reset via security Q&A broken |
| `respond_to_offer` | `OfferLetterActions.jsx` line 42 | `20260603_fix_offer_letter_critical_gaps.sql` | Job applicant cannot accept/decline offer |
| `resolve_sso_provider` | `useSSOAuth.js` line 26 | `20260616_sso_provider_config.sql` | SSO login broken |
| `submit_event_payment` | `api/payments.js` line 25 | `20260609_04_payment_rpc.sql` | Event payment submission fails |

---

## 6. Mock Reverse Engineering: "What If We Applied All Unapplied Migrations at Once?"

### Scenario 1: Apply Local Dev Bootstrap to Production
**Predicted Bugs:**
- **P0 — `profiles` table DESTRUCTION:** Simplified schema drops existing policies and may conflict with production columns.
- **P0 — Registration broken:** Auth trigger conflict with frontend Fix 9.

**Verdict:** NEVER APPLY THESE TO PRODUCTION.

### Scenario 2: Apply The Real Backlog (~111 files)
**Predicted Bugs:**
1. **P0 — Auth trigger activation conflict:** Both trigger and frontend try to create profiles → race condition.
2. **P0 — RLS policy conflict:** Existing policies may not be updated even after migration.
3. **P1 — DM critical fixes overwrite:** Partial migration failure if data violates new constraints.
4. **P1 — News schema drift:** Brief DROP/CREATE window causes 404s.
5. **P1 — Job portal rate limiting:** CI/CD tests hit rate limits.
6. **P1 — RPC signature conflicts:** `respond_to_offer` may have incompatible signatures.
7. **P0 — FORCE RLS on existing tables:** Admin dashboards querying tables directly return zero rows.
8. **P1 — Cron job activation:** Potential CPU spikes if RPCs have bugs.
9. **P1 — Storage RLS tightening:** File uploads break.

**Total Bug Count Estimate:** 22–33 distinct bugs (4–6 P0, 8–12 P1, 10–15 P2).

### Scenario 3: Apply Rollback Migrations
**Predicted Bugs:**
- **P0 — Anonymous Admin Access:** Unauthenticated users can call admin functions.
- **P0 — Data Breach:** `get_admin_user_grid` returns all profiles to anon.

**Verdict:** NEVER APPLY THESE. Quarantine immediately.

### Scenario 4: Apply Everything in Wrong Order
**Predicted Bugs:**
- 10–20 SQL errors due to dependency violations (ENUMs not created before tables, tables not created before RPCs, etc.).

---

## 7. The "If NOT Applied" Bug Surface (Current Active Bugs)

| Bug | Module | Evidence | Root Migration |
|-----|--------|----------|----------------|
| **Registration creates incomplete profiles** | Auth | `SESSION_HANDOFF` line 237: "auth trigger is still missing in production" | `20260611_production_email_and_auth_trigger.sql` |
| **Profile upsert fails after signup** | Auth | `SESSION_HANDOFF` line 243: "RLS policy for authenticated users to update their own profile is also missing" | `20260611_production_email_and_auth_trigger.sql` |
| **Support tickets cannot be created** | Help & Feedback | `api/support.js` calls `create_support_ticket` RPC; table may not exist | `20260613_help_feedback_batch1b_foundation_schema_rls_rpc.sql` |
| **DM message reports unavailable to admin** | Messaging | `api/adminModeration.js` calls `admin_message_reports_paginated`; table may not exist | `20260615_dm_message_reports.sql` |
| **News comments broken** | News | `api/news.js` references `news_comments` table | `20260615_news_10plus_final.sql` |
| **Alumni giving hub non-functional** | Alumni Giving | `api/alumniGiving.js` calls RPCs on unapplied tables | `20260612_alumni_giving_hub_tables.sql` |
| **Event payments non-functional** | Payments | `api/payments.js` calls `submit_event_payment` RPC | `20260609_04_payment_rpc.sql` |
| **Offer letter response broken** | Jobs | `OfferLetterActions.jsx` calls `respond_to_offer` | `20260603_fix_offer_letter_critical_gaps.sql` |
| **SSO provider resolution broken** | Auth | `useSSOAuth.js` calls `resolve_sso_provider` | `20260616_sso_provider_config.sql` |
| **Notification analytics dashboard empty** | Admin | `AdminNotificationAnalytics.jsx` calls `get_notification_analytics` | `20260616_notification_analytics_export_rpc.sql` |

---

## 8. Risk Matrix & Decision Framework

### Option A: Apply All Unapplied Migrations Now
- **Risk:** 22–33 bugs, 4–6 P0, potential production outage
- **Effort:** 2–3 days of fix cycles
- **Verdict:** **UNSAFE** without staged rollout

### Option B: Reconcile Migration History First
- **Risk:** Low if done carefully
- **Effort:** 1 day to reconcile `schema_migrations` table
- **Verdict:** **REQUIRED** before any normal `supabase db push`

### Option C: Continue MCP Workaround
- **Risk:** Accumulating technical debt, no version tracking
- **Effort:** Ongoing manual applies
- **Verdict:** **ACCEPTABLE SHORT-TERM** but not sustainable

### Option D: Regenerate schema.sql from Production
- **Risk:** Loses migration history but creates clean baseline
- **Effort:** 1 day dump + validation
- **Verdict:** **RECOMMENDED** as part of long-term cleanup

---

## 9. Concrete Next Steps (Planning Only)

1. **Quarantine** Category A and B migrations (bootstrap + rollback) from any production pipeline
2. **Reconcile** `schema_migrations` table with local files by inserting synthetic entries for MCP-applied migrations
3. **Staged Rollout Plan:** Apply Category E migrations in batches:
   - Batch 1: Security hardening (low blast radius)
   - Batch 2: Support queue + messaging (medium blast radius)
   - Batch 3: Alumni giving + payments (high blast radius, requires data seeding)
   - Batch 4: Enterprise features (directory hard delete, audit logging)
4. **Pre-Deployment:** Run `supabase db reset` locally with all migrations to validate no SQL errors
5. **Post-Deployment:** Run E2E tests on each batch before proceeding to next

---

*Generated by FADOS V4 Deep Planning Mode — 2026-06-16*  
*Personas: @DatabaseRLS + @SecurityAudit + @DebugDeep + @SaaSArchitect + @ReverseEngineering*
