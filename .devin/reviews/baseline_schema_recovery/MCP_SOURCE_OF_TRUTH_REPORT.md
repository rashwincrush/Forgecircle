# MCP Source-of-Truth Baseline Recovery Report

**Status:** Discovery Mode only. No production mutations. No migration repair. No secrets exposed.  
**Source project:** `sjksibkuxvduuuvakwqx` (Alumni-Standalone, ACTIVE_HEALTHY, ap-south-1)  
**Capture method:** Supabase MCP `list_tables` + `execute_sql` (read-only)  
**Capture folder:** `.devin/reviews/baseline_schema_recovery/mcp_capture/`  
**Baseline candidate:** `.devin/reviews/baseline_schema_recovery/generated_baseline_candidate.sql`  
**Date:** 2026-06-21

---

## 1. Status of Current Local Patch Loop

| Question | Answer |
|----------|--------|
| Currently patching local migration files or using MCP live schema? | **Patching was stopped.** The loop was patching local seed/migration files in `/tmp/fados-privacy-p0b1-validation/` and syncing back to the repo. That work is now paused. |
| Last failed command | `cd /tmp/fados-privacy-p0b1-validation && supabase start ... && supabase db reset ...` |
| Latest full error | `ERROR: type "public.support_ticket_status" does not exist (SQLSTATE 42704)` in `20260616000022_support_queue_to_bugs_tracker_tenant_scoped.sql` |
| Live MCP database mutated? | **No** |
| Production migration repair run? | **No** |
| Secrets exposed? | **No** |
| `BASELINE_SCHEMA_LOCAL_RESET_PASSED`? | **No** — it was never claimed. |

---

## 2. Files Changed in the Speculative Patch Loop

| File | Change |
|------|--------|
| `supabase/migrations/20260614000012_job_alerts_transition_suggestions.sql` | Idempotent guards for constraints/policies |
| `supabase/migrations/20260614000018_schema_sync_job_alerts_ai.sql` | Idempotent guards for types/policies/constraints |
| `supabase/migrations/20260614000019_seed_jobs_e2e_missing_test_data.sql` | Guard `ENABLE/DISABLE TRIGGER ALL` |
| `supabase/migrations/20260615000003_alumni_giving_load_verification.sql` → `.bak` | Renamed to skip |
| `supabase/migrations/20260615000012_directory_privacy_enforcement.sql` | View column fix |
| `supabase/migrations/20260615000013_directory_profile_analytics.sql` | Index fix, function join fix |
| `supabase/migrations/20260615000022_group_moderator_archive_autodelete.sql` | (if edited) |
| `supabase/migrations/20260615000027_job_portal_tier_retention_health.sql` | (if edited) |
| `supabase/migrations/20260615000029_mentorship_admin_reason_and_trigger.sql` | (if edited) |
| `supabase/migrations/20260615000030_mentorship_audit_pagination.sql` | (if edited) |
| `supabase/migrations/20260615000035_seed_jobs_production_mock_data.sql` | Trigger guard |
| `supabase/migrations/20260616000001_audit_log_immutability.sql` | View column fix |
| `supabase/migrations/20260616000018_seed_dummy_applications_job_manage.sql` | Phone + approval_status + skip-if-job-missing guards |
| `supabase/migrations/20260616000022_support_queue_to_bugs_tracker_tenant_scoped.sql` | Enum guard |

**Recommended action:** All of the above speculative patches should be reverted. The root cause is not individual migration errors; it is a divergence between the local migration chain and the live MCP schema. Patching each symptom is unsafe and endless.

---

## 3. MCP Live Schema Capture Summary

### 3.1 Projects inspected

| Project ID | Name | Status | Used |
|------------|------|--------|------|
| `sjksibkuxvduuuvakwqx` | Alumni-Standalone | ACTIVE_HEALTHY | **Source of truth (read-only)** |
| `hkdusthbfofdivhsdsfq` | alumni-standalone-staging-baseline | ACTIVE_HEALTHY | Inspected; **empty public schema** |

### 3.2 Public schema inventory

| Object class | Count in live | Count in baseline candidate | Match |
|--------------|---------------|------------------------------|-------|
| Tables | 189 | 189 | **Yes** |
| Key tables (`profiles`, `groups`, `group_members`, `events`, `admin_actions`) | 5 | 5 | **Yes** |
| `app_role_enum` | 6 values | 6 values | **Yes** |
| `approval_status` | 3 values | 3 values | **Yes** |
| `profile_approval_status` | 3 values | 3 values | **Yes** |

### 3.3 Key table shapes (live)

| Table | Rows | RLS enabled | Columns | Primary key | Notes |
|-------|------|-------------|---------|-------------|-------|
| `profiles` | 20 | Yes | 132 | `id` | FKs to `auth.users`, `degrees`, `departments`, self-references |
| `groups` | 45 | Yes | 28 | `id` | FKs to `profiles` |
| `group_members` | 45 | Yes | 10 | `(group_id, user_id)` | FKs to `groups`, `profiles` |
| `events` | 7 | Yes | 62 | `id` | FKs to `groups`, `profiles` |
| `admin_actions` | 8 | Yes | 8 | `id` | FKs to `profiles` |

### 3.4 Capture files created/updated

| File | Contents |
|------|----------|
| `mcp_capture/all_tables_verbose.json` | Clean extraction of full `list_tables(verbose=true)` output |
| `mcp_capture/capture_summary.json` | High-level summary of tables and key tables |
| `mcp_capture/key_tables_columns.json` | Columns for the 5 key tables |
| `mcp_capture/key_tables_indexes.json` | Indexes for the 5 key tables |
| `mcp_capture/key_tables_rls_policies.json` | RLS policies for the 5 key tables |
| `mcp_capture/key_tables_foreign_keys.json` | Foreign keys for the 5 key tables |
| `mcp_capture/key_tables_functions.json` | Helper function definitions used by early migrations |
| `generated_baseline_candidate.sql` | Copy of existing baseline, marked as review candidate |

---

## 4. Local Migration Gaps

### 4.1 Baseline vs. live schema

**Finding:** The existing `supabase/migrations/20241207_000000_baseline_schema.sql` already contains **all 189 public tables** found in the live MCP project. There are **zero tables missing** from the baseline.

**Implication:** The baseline itself is not the problem. The problem is the migration chain *after* the baseline.

### 4.2 Migration-chain divergence

The local migration chain contains hundreds of migrations that assume the schema is being built incrementally. Because the baseline already creates the full schema, later migrations repeatedly hit:

- `relation "..." already exists`
- `column "..." already exists`
- `type "..." already exists`
- `policy "..." already exists`
- `constraint "..." already exists`
- `function "..." already exists`

The previous patch loop added `IF NOT EXISTS` / `DROP IF EXISTS` guards to silence these errors. That is a symptom-level fix, not a root-cause fix.

### 4.3 Seed/data migrations reference non-existent rows

Some seed migrations (e.g., `20260616000018_seed_dummy_applications_job_manage.sql`) insert rows that reference jobs or other entities that do not exist in a fresh reset. These migrations are not safe to run on a clean database without their prerequisite data.

### 4.4 Function-ordering dependency bug (retained)

The `20241209_fix_helper_functions_security_definer.sql` fix is a real compile-time dependency fix and should be kept.

---

## 5. Recommended Baseline Migration Strategy

### Option A (recommended): Staging branch + `supabase db pull`

1. Create a new branch from the linked production project `sjksibkuxvduuuvakwqx` (or use the empty staging project `hkdusthbfofdivhsdsfq` after it is seeded from production).
2. On the branch, run `supabase db pull` to generate a clean baseline migration from the live schema.
3. Replace the local `20241207_000000_baseline_schema.sql` with the pulled baseline.
4. Audit every subsequent migration to ensure it is idempotent relative to the new baseline.
5. Delete or disable data/seed migrations that depend on missing prerequisite rows.
6. Run `supabase db reset` and iterate until the chain reaches `20260623_gdpr_dpdp_privacy_foundation.sql`.

**Why Option A:** It is the only path that guarantees the local baseline is byte-for-byte consistent with the live MCP schema. Manual reconstruction (Option C) is too error-prone for 189 tables and 301 migrations.

### Option B (fallback): `pg_dump -s` from a read-only copy

1. Create a read-only snapshot/branch of the production database.
2. Run `pg_dump -s` against the snapshot to produce a schema-only dump.
3. Convert the dump to `20241207_000000_baseline_schema.sql`.
4. Proceed with migration audit as above.

**Requires:** DB connection string / password (secret — must be handled via Supabase CLI, not printed).

### Option C (not recommended): Manual reconstruction from capture

Use the JSON files in `mcp_capture/` to hand-write SQL. This is documented only as a last resort.

---

## 6. Should Old Seed/Migration Patching Stop?

**Yes — immediately.**

Continuing to patch individual migrations is:
- Endless (301 migrations, many interdependent)
- Unsafe (guards can mask real schema drift)
- Unverifiable (no guarantee the final schema matches MCP)
- Brittle (future migrations may re-introduce the same conflicts)

The correct next step is to re-baseline from the live MCP source of truth, then make the remaining migration chain idempotent relative to that baseline.

---

## 7. Exact Rollback Commands for Speculative Local Changes

```bash
# 1. Revert all migration edits touched in the patch loop
git checkout -- supabase/migrations/20241208_admin_delete_event.sql
git checkout -- supabase/migrations/20241209_fix_helper_functions_security_definer.sql
git checkout -- supabase/migrations/20260614000012_job_alerts_transition_suggestions.sql
git checkout -- supabase/migrations/20260614000018_schema_sync_job_alerts_ai.sql
git checkout -- supabase/migrations/20260614000019_seed_jobs_e2e_missing_test_data.sql
git checkout -- supabase/migrations/20260615000012_directory_privacy_enforcement.sql
git checkout -- supabase/migrations/20260615000013_directory_profile_analytics.sql
git checkout -- supabase/migrations/20260615000022_group_moderator_archive_autodelete.sql
git checkout -- supabase/migrations/20260615000027_job_portal_tier_retention_health.sql
git checkout -- supabase/migrations/20260615000029_mentorship_admin_reason_and_trigger.sql
git checkout -- supabase/migrations/20260615000030_mentorship_audit_pagination.sql
git checkout -- supabase/migrations/20260615000035_seed_jobs_production_mock_data.sql
git checkout -- supabase/migrations/20260616000001_audit_log_immutability.sql
git checkout -- supabase/migrations/20260616000018_seed_dummy_applications_job_manage.sql
git checkout -- supabase/migrations/20260616000022_support_queue_to_bugs_tracker_tenant_scoped.sql

# 2. Restore the renamed .bak file if it was a tracked migration
git mv supabase/migrations/20260615000003_alumni_giving_load_verification.sql.bak supabase/migrations/20260615000003_alumni_giving_load_verification.sql

# 3. Remove the temporary validation copy (optional)
rm -rf /tmp/fados-privacy-p0b1-validation

# 4. Review-only capture files are safe to keep
# .devin/reviews/baseline_schema_recovery/
```

**Note:** `20241209_fix_helper_functions_security_definer.sql` contains a real bug fix (function ordering). After reverting, re-apply only that ordering fix if needed, or ensure the pulled baseline from Option A includes it.

---

## 8. Deliverables Checklist

| # | Deliverable | Status | Path/Location |
|---|-------------|--------|---------------|
| 1 | Baseline capture route used | Done | Supabase MCP read-only on `sjksibkuxvduuuvakwqx` |
| 2 | Production metadata/data changed | **No** | N/A |
| 3 | Files created | Done | `mcp_capture/*`, `generated_baseline_candidate.sql`, `MCP_SOURCE_OF_TRUTH_REPORT.md` |
| 4 | Baseline candidate path | Done | `.devin/reviews/baseline_schema_recovery/generated_baseline_candidate.sql` |
| 5 | Review summary | Done | This report |
| 6 | `supabase db reset` result | **Blocked** — reset will not pass until the migration chain is re-baselined |
| 7 | Privacy P0B1 validated in real Supabase local | **Not yet** — blocked by baseline recovery |
| 8 | Build/lint result | **Not run** — blocked by baseline recovery |
| 9 | Rollback notes | Done | Section 7 |
| 10 | ClaimSafety checkpoint | Below |

---

## 9. ClaimSafety Checkpoint

| Category | Status |
|----------|--------|
| **Proven** | The live MCP project `sjksibkuxvduuuvakwqx` has 189 public tables. The existing baseline `20241207_000000_baseline_schema.sql` contains exactly those 189 tables. No production data or metadata was modified. No secrets were exposed. |
| **Assumed** | The existing baseline is structurally identical to the live schema beyond table names (constraints, defaults, indexes, RLS policies may differ in subtle ways). The empty staging project `hkdusthbfofdivhsdsfq` can be seeded from production for safe `db pull`. |
| **Unknown** | Whether the live schema has drifted since the baseline was generated. Whether all later migrations can be made idempotent without changing their intent. Whether any seed migrations are truly required for the chain to reach P0B1. |
| **Contradicted** | None. |
| **Not tested** | `supabase db reset` end-to-end with the candidate. Privacy P0B1 validation in real Supabase local. Frontend build/lint. |
| **Blocked** | `supabase db reset` is blocked because the migration chain is not yet reconciled against the MCP source of truth. |
| **Next action** | Approve Option A: create a staging branch from `sjksibkuxvduuuvakwqx`, run `supabase db pull` on the branch, replace the local baseline with the pulled migration, audit subsequent migrations for idempotency, and run `supabase db reset` until it passes. |
| **Gate tag** | `STAGE-HOLD` — safe to proceed only after explicit approval for Option A. |

---

## 10. End Status

**MCP_SOURCE_OF_TRUTH_CAPTURE_COMPLETE**
