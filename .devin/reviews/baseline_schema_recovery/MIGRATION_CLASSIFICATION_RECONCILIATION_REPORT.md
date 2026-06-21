# Migration Classification Reconciliation Report

**Mode:** Migration Classification Reconciliation (Discovery only, no moves/deletes)  
**Date:** 2026-06-21  
**Source of truth:** Supabase MCP live project `sjksibkuxvduuuvakwqx`  
**Baseline:** `supabase/migrations/20241207_000000_baseline_schema.sql`

---

## 1. Contradiction Resolution

### 1.1 The contradiction

The previous Migration Chain Strategy Report stated both:
- "Category C count is 26 genuinely new post-baseline migrations."
- "`20260623_gdpr_dpdp_privacy_foundation.sql` is the only confirmed post-baseline migration."

### 1.2 Root cause: the baseline is incomplete for RLS policies and triggers

A corrected object extraction from the baseline shows:

| Object type | Count in baseline |
|-------------|-------------------|
| Tables | 189 |
| Views | 65 |
| Types | 33 |
| Functions | 798 |
| Indexes | 597 |
| **Policies** | **0** |
| **Triggers** | **0** |

The baseline was generated from the live MCP schema, but it **does not include `CREATE POLICY` or `CREATE TRIGGER` statements**. It only enables RLS on tables (`ALTER TABLE ... FORCE ROW LEVEL SECURITY`). The live MCP project has hundreds of RLS policies and dozens of triggers, captured via MCP `execute_sql` on `pg_policies` and `pg_trigger`.

### 1.3 Resolution

- **The 26 Category C migrations are genuine relative to the incomplete baseline** because they create policies, triggers, and other objects that the baseline does not contain.
- **`20260623_gdpr_dpdp_privacy_foundation.sql` is the only migration that creates genuinely new tables** not present in the live MCP schema (and therefore not in the baseline).
- **The other 25 Category C migrations are needed because they add RLS policies, triggers, functions, and views** that are missing from the baseline.
- **Conclusion:** The contradiction is resolved by recognizing that the baseline is a structural snapshot missing RLS policies and triggers. A clean local reset requires either (a) regenerating the baseline to include policies/triggers, or (b) keeping all policy/trigger migrations.

---

## 2. Full Category C Migration Table

The corrected classification (`migration_classification_corrected.json`) contains 76 Category C migrations when views and non-schema objects are included. The 26 original Category C migrations are listed below with the new objects they create relative to the baseline.

| # | Filename | New objects | Decision | Notes |
|---|----------|-------------|----------|-------|
| 1 | `20241209000004_groups_clean_slate_rls.sql` | 3 policies | KEEP_ACTIVE | RLS policies missing from baseline |
| 2 | `20250115_fix_companies_rls_security.sql` | 8 policies | KEEP_ACTIVE | RLS policies missing from baseline |
| 3 | `20251215000009_volunteer_opt_in_support.sql` | 1 index | KEEP_ACTIVE | Functional index |
| 4 | `20251216000002_profiles_select_connected_users.sql` | 1 policy | KEEP_ACTIVE | RLS policy missing from baseline |
| 5 | `20260503000003_groq_applicant_rankings.sql` | 1 table, 3 functions, 3 indexes, 4 policies, 1 alter | ARCHIVE_LEGACY | Table was later dropped; historical migration |
| 6 | `20260503000004_setup_event_reminders_cron.sql` | 1 function | KEEP_ACTIVE | Cron helper function |
| 7 | `20260603000009_fix_email_queue_rls_security.sql` | 1 policy | KEEP_ACTIVE | RLS policy missing from baseline |
| 8 | `20260609000002_03_payment_rls.sql` | 15 policies | KEEP_ACTIVE | Payment RLS policies missing from baseline |
| 9 | `20260610232325_harden_group_polls_resources_rls.sql` | 6 policies | KEEP_ACTIVE | RLS policies missing from baseline |
| 10 | `20260612000000_alumni_giving_hub_rls.sql` | 10 policies | KEEP_ACTIVE | RLS policies missing from baseline |
| 11 | `20260614000006_correct_ai_usage_logs_schema.sql` | 1 index | KEEP_ACTIVE | Functional index |
| 12 | `20260614000010_events_restrict_insert_to_admin_only.sql` | 1 policy | KEEP_ACTIVE | RLS policy missing from baseline |
| 13 | `20260614000011_harden_group_polls_resources_update_delete_rls.sql` | 4 policies | KEEP_ACTIVE | RLS policies missing from baseline |
| 14 | `20260614000016_news_enterprise_read_tracking.sql` | 5 policies | KEEP_ACTIVE | RLS policies missing from baseline |
| 15 | `20260615000000_alumni_giving_analytics_export.sql` | 1 function | KEEP_ACTIVE | RPC function |
| 16 | `20260615000002_alumni_giving_leaderboard.sql` | 1 function | KEEP_ACTIVE | RPC function |
| 17 | `20260615000004_alumni_giving_recurring_schedules.sql` | 1 table, 4 functions, 4 indexes, 2 policies, 1 alter | KEEP_ACTIVE | New feature table + policies |
| 18 | `20260615000005_alumni_giving_white_label.sql` | 1 table, 2 functions, 2 policies, 1 alter | KEEP_ACTIVE | New feature table + policies |
| 19 | `20260615000017_dm_message_retention.sql` | 1 function, 1 index | KEEP_ACTIVE | Cleanup RPC + index |
| 20 | `20260615000031_mentorship_bulk_admin_ops.sql` | 1 function | KEEP_ACTIVE | RPC function |
| 21 | `20260615000032_mentorship_gdpr_export_rpc.sql` | 1 function | KEEP_ACTIVE | RPC function |
| 22 | `20260616000004_feature_flags_plan_aware_rpc.sql` | 1 function | KEEP_ACTIVE | RPC function |
| 23 | `20260616000007_groups_atomic_operations_and_pagination.sql` | 4 functions | KEEP_ACTIVE | RPC functions |
| 24 | `20260616000017_security_headers_rpc.sql` | 1 function | KEEP_ACTIVE | RPC function |
| 25 | `20260620_phase1_placement_ui_rls.sql` | 3 policies | KEEP_ACTIVE | RLS policies missing from baseline |
| 26 | `20260623_gdpr_dpdp_privacy_foundation.sql` | 9 tables, 15 functions, 7 indexes, 21 policies, 1 trigger, 9 alters | KEEP_ACTIVE | **Only migration adding genuinely new tables not in live MCP** |

### 2.1 Important note on `20260503000003_groq_applicant_rankings.sql`

This migration creates a table `groq_applicant_rankings` that does **not** exist in the current baseline. It is followed by `20260525000001_drop_applicant_rankings.sql` which drops it. Therefore, for a clean reset that targets the current live MCP schema, this migration should be **archived** as historical noise.

---

## 3. Sample-Check Results for Category B and E

### 3.1 Category B sample (10 files)

All 10 sampled B migrations were found to be **KEEP_ACTIVE**. The "partial overlap" classification came from the fact that they also create tables/functions/indexes already in the baseline, but they add **new RLS policies and triggers** that are missing from the baseline.

| Filename | New policies | New triggers | Other new objects | Decision |
|----------|--------------|--------------|-------------------|----------|
| `20250424000000_fix_admin_impersonation.sql` | 3 | 0 | — | KEEP_ACTIVE |
| `20250424000003_fix_offer_letter_backend.sql` | 4 | 0 | — | KEEP_ACTIVE |
| `20250424000004_fix_user_data_export_gdpr.sql` | 2 | 0 | — | KEEP_ACTIVE |
| `20250608_add_news_polls_resources.sql` | 22 | 0 | — | KEEP_ACTIVE |
| `20250611000000_add_group_news.sql` | 4 | 0 | — | KEEP_ACTIVE |
| `20251211190000_index_fk_hardening.sql` | 0 | 0 | 3 indexes | KEEP_ACTIVE |
| `20251212000000_spec_af_implementation.sql` | 8 | 3 | 2 indexes | KEEP_ACTIVE |
| `20251212070000_security_question_reset_flow.sql` | 2 | 0 | 1 index | KEEP_ACTIVE |
| `20251215000008_prevent_student_mentors.sql` | 2 | 1 | — | KEEP_ACTIVE |
| `20260113000000_sendgrid_email_setup.sql` | 2 | 4 | 8 functions, 3 indexes | KEEP_ACTIVE |

### 3.2 Category E sample (10 files)

Category E was the "unclassifiable" bucket. After correcting view/cron extraction, the sample split into:

| Filename | Finding | Decision |
|----------|---------|----------|
| `20241209000005_harden_notification_preferences_rls.sql` | No extractable objects (likely empty or comment-only) | NEEDS_MANUAL_REVIEW |
| `20241209000006_harden_notifications_rls.sql` | No extractable objects | NEEDS_MANUAL_REVIEW |
| `20250429_pg_cron_job_alerts_and_digest.sql` | Schedules `cron.schedule` jobs; contains placeholder URLs/secrets | KEEP_ACTIVE but sanitize secrets |
| `20251211193000_sd_readonly_cleanup_candidates.sql` | No extractable objects | NEEDS_MANUAL_REVIEW |
| `20251211193500_sd_admin_cleanup_candidates.sql` | No extractable objects | NEEDS_MANUAL_REVIEW |
| `20251214000000_align_v_jobs_feed_inr_view.sql` | Recreates view `v_jobs_feed_inr` — already in baseline | ARCHIVE_LEGACY |
| `20260525000001_drop_applicant_rankings.sql` | Drops table `groq_applicant_rankings` — historical | ARCHIVE_LEGACY |
| `20260603000013_fix_permissive_rls_policies.sql` | No extractable objects | NEEDS_MANUAL_REVIEW |
| `20260603000027_restrict_public_read_policies.sql` | 5 new policies | KEEP_ACTIVE |
| `20260604_create_ai_feature_tables.sql` | 4 ALTER TABLE statements (adds columns) | KEEP_ACTIVE |

### 3.3 Classifier reliability assessment

- **Reliable for:** Tables, types, functions, indexes, policies, triggers (when present and formatted conventionally).
- **Unreliable for:** Views (fixed in corrected run), cron jobs, GRANT-only migrations, `DO` blocks, migrations that only rename/drop objects, and migrations with non-standard formatting.
- **Recommendation:** The corrected classification is sufficient for strategy, but manual review is needed for the small `E` bucket and any migration containing `DROP` or `cron.schedule`.

---

## 4. Corrected Classification Summary

After including views and handling omitted schema prefixes:

| Category | Count | Meaning |
|----------|-------|---------|
| A | 80 | Fully redundant with baseline |
| B | 92 | Partial overlap, but adds missing policies/triggers/functions |
| C | 76 | Genuinely new relative to baseline |
| D | 31 | Seed/demo/test/data-only |
| E | 9 | Unknown / needs manual review |

| Decision | Count |
|----------|-------|
| KEEP_ACTIVE | 220 |
| ARCHIVE_LEGACY | 4 |
| NEEDS_MANUAL_REVIEW | 64 |

**Key takeaway:** Because the baseline is missing policies and triggers, approximately **220 of the 288 post-baseline migrations are needed** for a correct local schema. Archiving all but the privacy migration would produce a locally insecure schema (no RLS policies, no triggers).

---

## 5. Final Recommendation

### 5.1 Do not archive the post-baseline migrations yet

The previous recommendation to archive all 20241208–20260622 migrations was **unsafe** because the baseline is incomplete. Archiving them would remove RLS policies and triggers.

### 5.2 Safest strategy: Option C (temporary validation) + regenerate baseline

**Recommended approach:**

1. **Option C first:** Create a temporary copy of the repo in `/tmp/` (or a separate branch). Keep the current repo unchanged.
2. In the temporary copy, **regenerate the baseline** from the live MCP project using `supabase db pull` on a staging branch or a fresh `pg_dump` that explicitly includes policies and triggers.
3. Replace the temporary `20241207_000000_baseline_schema.sql` with the regenerated, complete baseline.
4. In the temporary copy, keep only:
   - The regenerated baseline
   - `20260623_gdpr_dpdp_privacy_foundation.sql`
5. Run `supabase db reset` in the temporary copy.
6. If it passes, then and only then apply the same baseline replacement to the actual repo (Option B or A).

### 5.3 Why not Option B with the current baseline?

Option B (clean folder with current baseline + only new migrations) would fail because the current baseline lacks RLS policies and triggers. The app would build, but the local database would be insecure and many features would break.

### 5.4 Why not Option A directly in the actual repo?

Option A (archive + move files) is irreversible if done in the actual repo. The temporary copy (Option C) lets us validate the complete baseline before touching the main repo.

---

## 6. Is `20260623` the Only True Post-Baseline Migration?

**Answer: Yes, but only after the baseline is regenerated to include all policies and triggers.**

Relative to the current incomplete baseline, there are **76 Category C migrations** that are needed. Relative to a complete baseline that includes all live MCP policies and triggers, **`20260623_gdpr_dpdp_privacy_foundation.sql` is the only migration that adds new schema not already present in the live MCP database**.

Therefore, the safest path is to regenerate the baseline, after which the minimal active migration set is:
- `20241207_000000_baseline_schema.sql` (regenerated from live MCP)
- `20260623_gdpr_dpdp_privacy_foundation.sql`

---

## 7. Safe Checks Performed

| Check | Result |
|-------|--------|
| `git status --short` | 1,112 lines of pre-existing changes; no new changes from this reconciliation step. Speculative patch-loop files remain removed. |
| `cd frontend && npm run build` | ✅ Succeeded with warnings (no errors). |
| `cd frontend && npx eslint src --ext .js,.jsx,.ts,.tsx --max-warnings 60` | ✅ 51 warnings, 0 errors (below 60 threshold). |

---

## 8. Safest Next Prompt for Local Reset Validation

> **"Approve Option C: create a temporary copy of the repo in `/tmp/` (or a separate branch), regenerate `20241207_000000_baseline_schema.sql` from the live MCP project using `supabase db pull` or `pg_dump` to include all RLS policies and triggers, then keep only the regenerated baseline + `20260623_gdpr_dpdp_privacy_foundation.sql` and run `supabase db reset`. Do not move or archive any files in the actual repo until the temporary validation passes."**

---

## 9. ClaimSafety Checkpoint

| Category | Status |
|----------|--------|
| **Proven** | The current baseline contains 189 tables, 65 views, 798 functions, 597 indexes, but **0 RLS policies and 0 triggers**. The live MCP has many policies and triggers. The 26 Category C migrations (and many B/E migrations) are needed because they create those missing policies/triggers. Frontend build and lint pass. |
| **Assumed** | A regenerated baseline from the live MCP would include all policies and triggers, making `20260623` the only required post-baseline migration. |
| **Unknown** | Whether the regenerated baseline can be produced cleanly via `supabase db pull` (migration history divergence may block it). Whether the 64 NEEDS_MANUAL_REVIEW migrations contain any critical fixes. |
| **Contradicted** | Previous claim that post-baseline migrations could be broadly archived. The baseline is incomplete, so broad archiving is unsafe. |
| **Not tested** | `supabase db reset` with a regenerated baseline + privacy only. |
| **Blocked** | `supabase db reset` is blocked until the baseline is regenerated. |
| **Next action** | Approve Option C temporary validation with baseline regeneration. |
| **Gate tag** | `STAGE-HOLD` |

---

## 10. End Status

**MIGRATION_CLASSIFICATION_RECONCILED**
