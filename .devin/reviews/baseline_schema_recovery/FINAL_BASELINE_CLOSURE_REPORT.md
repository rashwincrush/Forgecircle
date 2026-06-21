# Final Baseline Closure Report

**Mode:** Final Migration Chain Closure (temporary validation only, actual repo untouched)  
**Date:** 2026-06-21  
**Source of truth:** Supabase MCP live project `sjksibkuxvduuuvakwqx`  
**Temporary validation path:** `/tmp/fados-baseline-final-validation/`

---

## 1. Temporary Validation Copy

A complete copy of the repo was created at:

```
/tmp/fados-baseline-final-validation/
```

The actual repo at `/Users/ashwin/Desktop/AI Projects/Alumni-Standalone-CLEAN-RESCUE/` was **not modified** during validation.

### Changes made inside the temporary copy only

| Change | Location | Details |
|--------|----------|---------|
| Ports reconfigured | `supabase/config.toml` | Changed to 544xx range to avoid conflicts with the existing local Supabase instance |
| Project ID changed | `supabase/config.toml` | Changed to `forgecircle-temp-validation` to avoid container name conflicts |
| Baseline replaced | `supabase/migrations/20241207_000000_baseline_schema.sql` | Replaced with regenerated complete baseline |
| Migrations archived | `supabase/migrations_legacy_temp/` | All post-baseline migrations except privacy moved here |
| Storage directory created | `supabase/storage/images/` | Created to satisfy bucket seeding during `supabase start` |

---

## 2. Regenerated Complete Baseline

### Generation command

```bash
cd "/Users/ashwin/Desktop/AI Projects/Alumni-Standalone-CLEAN-RESCUE"
supabase db dump --linked --file /tmp/fados-baseline-final-validation/generated_complete_baseline.sql --schema public --keep-comments
```

### Saved artifacts

| Artifact | Path |
|----------|------|
| Raw dump | `/tmp/fados-baseline-final-validation/generated_complete_baseline.sql` |
| Dump with extension prelude | `/tmp/fados-baseline-final-validation/generated_complete_baseline_with_extensions.sql` |
| Copy for review | `.devin/reviews/baseline_schema_recovery/final_generated_complete_baseline.sql` |

### Baseline completeness verification

| Object type | Count in regenerated baseline | Count after local reset |
|-------------|--------------------------------|-------------------------|
| `CREATE POLICY` statements | 635 | 635 active policies |
| `CREATE TRIGGER` statements | 239 | 239 active triggers |
| Public tables/views | 254 | 254 public tables/views |

**Yes, the regenerated baseline includes RLS policies and triggers.** This is the critical fix that was missing from the original baseline.

### Extension prelude added

The raw `supabase db dump --schema public` output does **not** include `CREATE EXTENSION` statements. The following extensions were prepended to the baseline because they are enabled in the live MCP project and used by schema objects:

```sql
CREATE EXTENSION IF NOT EXISTS pg_trgm WITH SCHEMA extensions;
CREATE EXTENSION IF NOT EXISTS http WITH SCHEMA extensions;
CREATE EXTENSION IF NOT EXISTS pg_net WITH SCHEMA extensions;
CREATE EXTENSION IF NOT EXISTS pg_cron WITH SCHEMA pg_catalog;
CREATE EXTENSION IF NOT EXISTS moddatetime WITH SCHEMA extensions;
CREATE EXTENSION IF NOT EXISTS pg_stat_statements WITH SCHEMA extensions;
CREATE EXTENSION IF NOT EXISTS pgjwt WITH SCHEMA extensions;
CREATE EXTENSION IF NOT EXISTS "uuid-ossp" WITH SCHEMA extensions;
```

---

## 3. Active Migration Set in Temporary Copy

```
supabase/migrations/
  20241207_000000_baseline_schema.sql          <- regenerated complete baseline
  20260623_gdpr_dpdp_privacy_foundation.sql    <- privacy migration

supabase/migrations_legacy_temp/
  <all other post-baseline migrations>
```

---

## 4. `supabase db reset` Result

### Baseline-only reset (privacy temporarily excluded)

**Result:** ✅ **PASSED**

```
Applying migration 20241207_000000_baseline_schema.sql...
WARN: no files matched pattern: supabase/seed.sql
Starting containers...
Waiting for health checks...
Creating Storage bucket: images
Started supabase local development setup.
```

### Baseline + privacy migration reset

**Result:** ❌ **BLOCKED**

```
Applying migration 20241207_000000_baseline_schema.sql...
Applying migration 20260623_gdpr_dpdp_privacy_foundation.sql...
Stopping containers...
ERROR: cannot change name of input parameter "uid" (SQLSTATE 42P13)
At statement: 36
-- ============================================================================
-- 5. RLS POLICIES
-- ============================================================================
-- Helper: is Super Admin
-- Existing is_super_admin(uid) may already be present; this ensures it exists.
CREATE OR REPLACE FUNCTION public.is_super_admin(p_user_id UUID)
RETURNS BOOLEAN
LANGUAGE sql
SECURITY DEFINER
STABLE
SET search_path = public
AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.profiles
    WHERE id = p_user_id AND role = 'super_admin'
  );
$$
```

### Exact cause

The regenerated baseline already contains:

```sql
CREATE OR REPLACE FUNCTION "public"."is_super_admin"("uid" "uuid") RETURNS boolean
```

The privacy migration tries to create:

```sql
CREATE OR REPLACE FUNCTION public.is_super_admin(p_user_id UUID) RETURNS boolean
```

PostgreSQL does **not** allow `CREATE OR REPLACE FUNCTION` to change the name of an input parameter. This is a genuine bug in the privacy migration.

---

## 5. Verification Results

### 5.1 Baseline verification (after baseline-only reset)

| Check | Query | Result |
|-------|-------|--------|
| Public tables/views | `SELECT count(*) FROM information_schema.tables WHERE table_schema = 'public'` | 254 |
| RLS policies | `SELECT count(*) FROM pg_policies WHERE schemaname = 'public'` | 635 |
| Triggers | `SELECT count(*) FROM pg_trigger ... WHERE n.nspname = 'public' AND NOT t.tgisinternal` | 239 |

### 5.2 Privacy migration reach

**Not reached.** The privacy migration fails at statement 36 due to the `is_super_admin` parameter name conflict. The privacy tables (`export_requests`, `export_audit_logs`, `privacy_consents`, etc.) and privacy RPCs (`execute_approved_export`, etc.) were **not created**.

### 5.3 Privacy P0B1 validation

**Cannot be validated** because the privacy migration did not apply. The required checks:
- `execute_approved_export` returning `EXPORT_EXECUTION_DEFERRED`
- No raw export data returned
- Privacy foundation tables exist

were not performed because the migration failed before creating these objects.

---

## 6. Frontend Validation

| Command | Result |
|---------|--------|
| `cd frontend && npm run build` | ✅ Succeeded with warnings (no errors) |
| `cd frontend && npx eslint src --ext .js,.jsx,.ts,.tsx --max-warnings 60` | ✅ 51 warnings, 0 errors (below 60 threshold) |

---

## 7. Can the Actual Repo Be Safely Updated?

**Not yet.** The temporary validation proves that the regenerated baseline is correct and complete, but the privacy migration has a parameter-name conflict that must be fixed before the chain can run end-to-end.

### Recommended actual-repo patch plan (after privacy fix)

1. **Replace the baseline file** in the actual repo:
   ```bash
   cp /tmp/fados-baseline-final-validation/generated_complete_baseline_with_extensions.sql \
      "/Users/ashwin/Desktop/AI Projects/Alumni-Standalone-CLEAN-RESCUE/supabase/migrations/20241207_000000_baseline_schema.sql"
   ```

2. **Fix the privacy migration** in the actual repo:
   - In `supabase/migrations/20260623_gdpr_dpdp_privacy_foundation.sql`, change the `is_super_admin` definition to use the existing parameter name `uid` instead of `p_user_id`, OR
   - Add `DROP FUNCTION IF EXISTS public.is_super_admin(uuid);` before the `CREATE OR REPLACE FUNCTION`.

3. **Move legacy migrations** (after confirming baseline-only + privacy reset passes):
   ```bash
   mkdir -p "/Users/ashwin/Desktop/AI Projects/Alumni-Standalone-CLEAN-RESCUE/supabase/migrations_legacy"
   mv "/Users/ashwin/Desktop/AI Projects/Alumni-Standalone-CLEAN-RESCUE/supabase/migrations"/20241208*.sql ... 20260622*.sql \
      "/Users/ashwin/Desktop/AI Projects/Alumni-Standalone-CLEAN-RESCUE/supabase/migrations_legacy/"
   ```
   Keep only `20241207_000000_baseline_schema.sql` and `20260623_gdpr_dpdp_privacy_foundation.sql` in `supabase/migrations/`.

4. **Rerun `supabase db reset`** in the actual repo and verify it reaches the privacy migration.

5. **Run privacy P0B1 validation**:
   - Confirm privacy tables exist.
   - Confirm `execute_approved_export` returns `EXPORT_EXECUTION_DEFERRED`.
   - Confirm no raw export data is returned.

---

## 8. Rollback Notes

If the patch plan is rejected:

- **Temporary copy:** Delete `/tmp/fados-baseline-final-validation/` entirely.
- **Actual repo:** The actual repo is unchanged except for the review artifacts in `.devin/reviews/baseline_schema_recovery/`.
- **Review artifacts:** `final_generated_complete_baseline.sql` and `FINAL_BASELINE_CLOSURE_REPORT.md` can be removed if desired.
- **Local Supabase:** The temporary instance runs on port `54423`; the original instance on `54322` is unaffected.

---

## 9. Deliverables Checklist

| # | Deliverable | Status | Location |
|---|-------------|--------|----------|
| 1 | Temporary validation path | ✅ | `/tmp/fados-baseline-final-validation/` |
| 2 | Generated complete baseline | ✅ | `/tmp/fados-baseline-final-validation/generated_complete_baseline.sql` and `.devin/reviews/baseline_schema_recovery/final_generated_complete_baseline.sql` |
| 3 | Regenerated baseline includes policies/triggers | ✅ | 635 policies, 239 triggers |
| 4 | Active migration set | ✅ | Baseline + privacy migration only (in temp copy) |
| 5 | `supabase db reset` result | ⚠️ | Baseline passed; privacy migration blocked |
| 6 | Privacy migration reach | ❌ | Not reached due to `is_super_admin` parameter conflict |
| 7 | RLS/policy/trigger verification | ✅ | 254 tables/views, 635 policies, 239 triggers after baseline |
| 8 | Privacy P0B1 validation | ❌ | Cannot validate until privacy migration applies |
| 9 | Build/lint result | ✅ | Build passes, lint 51 warnings / 0 errors |
| 10 | Actual repo update readiness | ❌ | Not ready until privacy migration is fixed |
| 11 | Exact patch plan | ✅ | Section 7 |
| 12 | Rollback notes | ✅ | Section 8 |
| 13 | ClaimSafety checkpoint | ✅ | Below |

---

## 10. ClaimSafety Checkpoint

| Category | Status |
|----------|--------|
| **Proven** | A complete baseline can be regenerated from the live MCP project using `supabase db dump --linked`. The regenerated baseline includes all 635 RLS policies and 239 triggers. The baseline-only `supabase db reset` succeeds in the temporary copy. Frontend build and lint pass. No changes were made to the actual repo. |
| **Assumed** | The privacy migration can be fixed by aligning the `is_super_admin` parameter name with the baseline (`uid` instead of `p_user_id`) or by dropping the existing function before re-creating it. After that fix, the baseline + privacy chain will pass. |
| **Unknown** | Whether the privacy migration has additional conflicts beyond `is_super_admin`. Whether the `execute_approved_export` RPC behaves as specified (returns `EXPORT_EXECUTION_DEFERRED`). |
| **Contradicted** | None. |
| **Not tested** | Full `supabase db reset` with baseline + privacy migration (blocked by privacy migration bug). Privacy P0B1 RPC behavior. Actual repo migration chain. |
| **Blocked** | The chain is blocked at `20260623_gdpr_dpdp_privacy_foundation.sql` by the `is_super_admin(p_user_id UUID)` vs `is_super_admin(uid UUID)` parameter name conflict. |
| **Next action** | Fix the privacy migration's `is_super_admin` parameter name conflict in the actual repo, then re-run temporary validation, then apply the patch plan. |
| **Gate tag** | `STAGE-BLOCKED` |

---

## 11. End Status

**MIGRATION_CHAIN_BLOCKED_WITH_EXACT_ERROR**
