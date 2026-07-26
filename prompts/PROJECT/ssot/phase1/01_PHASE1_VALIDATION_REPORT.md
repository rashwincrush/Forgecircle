# Phase 1 — Forge Target Schema Contract Validation Report

**Date:** 2026-07-27  
**Branch:** `agent/PROJ-FORGECIRCLE/WO-FORGECIRCLE-001-self-serve-template`  
**Schema target:** `forge`  

## Objectives

Complete the `forge` target schema contract by:
1. Applying all `supabase/schema_blueprints/forge/` blueprint files idempotently.
2. Creating missing domain tables from the public disposition inventory.
3. Removing direct `is_admin` / `profiles.role` checks in favor of canonical helpers.
4. Passing the `supabase/scripts/db_health_check.sql` CI gate for the `forge` schema.

## Actions Completed

| File | Change |
|------|--------|
| `forge/000_rls_baseline.sql` | Drop existing forge policies before recreating so the target contract can be re-applied safely. |
| `forge/010_module_global_catalogs.sql` | Removed stale `feature_role_permissions` index section; canonical entitlements live in `000_bootstrap_core`. |
| `forge/017_module_smtp.sql` | Replaced `auth.uid()::text` with `(select auth.uid() as uid)` to satisfy `auth_rls_initplan` check. |
| `forge/020d_email_preferences_rls.sql` | Added missing `email_preferences` table/RLS policies so `forge` passes `rls_enabled_no_policy`. |
| `forge/021w_groups_core_lifecycle_forge.sql` | Replaced direct `gm.role = 'admin'` checks in `list_groups_for_current_user` / `list_groups_for_current_user_paged` with canonical `forge.is_group_admin()`. |
| `forge/023_domain_tables_missing.sql` | Created 29 forge target-schema tables from the public disposition inventory, with PKs, FKs, RLS, grants, and `tenant_id` where required. |
| `forge/024_domain_tables_missing_indexes.sql` | Idempotent index coverage for the 29 new tables so every FK and unique constraint is indexed. |

## 4-Step Validation

### 1. Completeness

- **Forge tables:** 182 (up from 153 at start of Phase 1)
- **Public tables missing in forge by name:** 60
- **Still requiring a target table:** 1 — `feature_role_permissions`
  - Disposition inventory lists `feature_role_permissions` → `feature_role_permissions`, but the canonical V2 entitlement mapping table `forge.feature_permission_requirements` already exists. This public table should be retired/merged into the canonical table during data migration.
- `roles` and `user_roles` map to `tenant_memberships` / `platform_memberships`, both of which exist in `forge`.

**Tenant_id NOT NULL gaps:** The following 10 existing `forge` audit/log/ops tables still have a nullable `tenant_id` and will require backfill before the NOT NULL invariant can be enforced:
`admin_analytics_audit_log`, `ai_usage_logs`, `audit_events`, `mentorship_requests`, `notification_preferences`, `rate_limits`, `security_events`, `storage_backup_log`, `storage_backup_summaries`, `whatsapp_webhook_log`.

### 2. Consistency

- No `public.` schema qualification found in `forge` function definitions.
- No `profiles.role` references found in `forge` function definitions.
- Direct `gm.role = 'admin'` checks in `list_groups_for_current_user` / `_paged` have been replaced with `forge.is_group_admin()`.
- Remaining `is_admin` string occurrences in `forge` functions are either the canonical `is_admin_like(uuid)` helper or the `is_admin` output column alias in `list_groups_*` / `is_admin_only_posts` column references in `set_group_admin_only_posts`.

### 3. Database Verification

`supabase/scripts/db_health_check.sql` run with `db_health.target_schema = 'forge'`:

| check_name | expected | actual | status |
|------------|----------|--------|--------|
| `anon_executable_non_sd` | 0 | 0 | PASS |
| `anon_executable_sd` | 0 | 0 | PASS |
| `auth_rls_initplan` | 0 | 0 | PASS |
| `duplicate_index` | 0 | 0 | PASS |
| `for_all_missing_using` | 0 | 0 | PASS |
| `multiple_permissive` | ≤54 | 6 | PASS |
| `no_primary_key` | 0 | 0 | PASS |
| `placement_officer_in_is_admin_like` | 1 | 1 | PASS |
| `rls_enabled_no_policy` | 0 | 0 | PASS |
| `unindexed_fk` | 0 | 0 | PASS |

**Result: 10/10 PASS**

### 4. Handoff

- All new/modified blueprint files are committed.
- The `forge` schema is now the authoritative target contract for Phase 2 data migration.
- Remaining Phase 2 concerns:
  1. Backfill `tenant_id` on the 10 nullable audit/log tables and enforce `NOT NULL`.
  2. Retire/merge `public.feature_role_permissions` into `forge.feature_permission_requirements`.
  3. Validate `forge` against live application queries and Supabase generated client types.
  4. Run frontend build and E2E smoke tests (`pnpm build`, `npx playwright test`).

## Files Modified / Added

- `supabase/schema_blueprints/forge/000_rls_baseline.sql`
- `supabase/schema_blueprints/forge/010_module_global_catalogs.sql`
- `supabase/schema_blueprints/forge/017_module_smtp.sql`
- `supabase/schema_blueprints/forge/020d_email_preferences_rls.sql`
- `supabase/schema_blueprints/forge/021w_groups_core_lifecycle_forge.sql`
- `supabase/schema_blueprints/forge/023_domain_tables_missing.sql`
- `supabase/schema_blueprints/forge/024_domain_tables_missing_indexes.sql`
- `prompts/PROJECT/ssot/phase1/01_PHASE1_VALIDATION_REPORT.md`
