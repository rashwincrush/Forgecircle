# Active Migration Chain

**Date:** 2026-07-28  
**Source-of-truth DB:** local canonical public schema (`supabase/migrations/20260728_*`)

## Active Migration Files

### Validated chain
These migrations are validated and may run against a fresh local database.

| Order | File | Status | Purpose |
|-------|------|--------|---------|
| 1 | `20260728000000_canonical_public_baseline_pre.sql` | Active | Canonical public schema baseline — tables, functions, RLS policies, grants |
| 2 | `20260728000001_canonical_public_baseline_post.sql` | Active | Post-baseline cleanup and data fix scripts |
| 3 | `20260728_000002_drop_get_my_permissions_overload.sql` | Active | Remove overloaded `get_my_permissions(uuid)` so PostgREST can call the no-arg RPC used by the frontend |
| 4 | `20260728000003_feature_entitlement_surface.sql` | Active | Make `can_access_feature` frontend-callable, add `get_feature_flags()` and `get_entitled_features()` RPCs |
| 5 | `20260728000004_profile_canonical_columns.sql` | Active | Add profile columns the frontend expects (`approval_status`, `is_approved`, `department`, `role`, `is_mentor`, etc.) |
| 6 | `20260728000005_priority_module_rpc_surface.sql` | Active | Priority module RPCs: directory, notifications, news, admin dashboard metrics |
| 7 | `20260728000006_fix_get_app_context.sql` | Active | Fix `get_app_context` entitlements join (`package_features` uses `feature_id`, not `feature_key`) |
| 8 | `20260728000007_profile_functional_rpc_surface.sql` | Active | Security question, resume profile columns, public directory profile RPC for `profile-functional.spec.ts` |
| 9 | `20260728000008_profile_student_id.sql` | Active | Add `student_id` column to `profiles` for student completion form |

`supabase/seed.sql` seeds the permission/role catalogs, default tenant, and default feature package/entitlements required for a fresh local reset.

### Historical chain (archived)
The previous production migration chain has been superseded by the canonical baseline above. Older migration files are archived in `supabase/migrations_legacy_archived/` per the locked migration workflow.

| Order | File | Status | Purpose |
|-------|------|--------|---------|
| 1 | `20241207_000000_baseline_schema.sql` | Active | Baseline schema capture from production |
| 2 | `20260622090026_p0b2_export_hardening.sql` | Active | Export hardening — denial audit log + rate limiting |
| 3 | `20260623_gdpr_dpdp_privacy_foundation.sql` | Active | GDPR/DPDP privacy foundation |
| 4 | `20260710_000002_fc_p05_tenant_rls_foundation.sql` | Archived | Tenant RLS foundation — `current_tenant_id()` helper + scoped policies for tenants/memberships/feature_flags |
| 5 | `20260710_000003_fc_p2_package_entitlements.sql` | Archived | Package & Entitlement System — packages, package_features, tenant_entitlements tables + get_entitled_features() RPC |
| 6 | `20260713_000001_fc_p3_tenant_customizations.sql` | Archived | Level 1 Tenant Customizations — config-only branding, nav labels, dashboard layout, email/report templates |
| 7 | `20260713_000002_fc_p4_unified_feature_access.sql` | Archived | Unified Feature Access — can_access_feature(feature_key, action) RPC + feature_access_audit log |
| 8 | `20260713_000003_fc_p6_can_access_feature_fallback.sql` | Archived | Phase 6 Runtime Enforcement — safe fallback when no role permissions exist |
| 9 | `20260714_000001_p0_placement_officer_is_admin_like_fix.sql` | Archived | P0: Add placement_officer to is_admin_like(uuid) — fixes 8 RLS policies blocking placement officer access to events, feature_catalog, packages |
| 10 | `20260714_000002_p1_placement_staff_consolidation.sql` | Archived | P1: Update notify_admin() for placement-scoped alerts, create save_employer_pipeline_stages() RPC, fix get_placement_drive_summary() to use placement_status |
| 11 | `20260714_000003_p2_drop_dead_placement_stage_column.sql` | Archived | P2: Drop dead placement_stage column (depends on P1 fixing get_placement_drive_summary first) |
| 12 | `20260717_223517_fc_gate1_tenant_resolver_and_profiles_rls.sql` | Archived | Gate 1: tenant_memberships.is_default, current_tenant_id()/is_tenant_admin() rewrite, profiles tenant_id backfill + trigger + RESTRICTIVE RLS policy |
| 13 | `20260717_224000_fc_gate1_fix_default_membership_trigger.sql` | Archived | Gate 1 follow-up: make handle_new_user_tenant_membership create a default-tenant membership only for new users with is_default=true |
| 14 | `20260717_224100_fc_gate1_fix_handle_new_user_membership.sql` | Archived | Gate 1 follow-up: align handle_new_user_tenant_membership with profiles.tenant_id instead of always using the default tenant |
| 15 | `20260717_224500_fc_gate1_db_health_remediation.sql` | Archived | Gate 1 remediation: disable RLS on _migration_staging, revoke anon executable routines, fix auth_rls_initplan policies, merge duplicate permissive policies |
| 16 | `20260718_002017_fc_gate1_p0_hardening.sql` | Archived | Gate 1 P0 hardening: close tenant_id NULL RLS bypass, new-user INSERT fallback, tenant-aware can_access_feature role, is_active filtering, profiles.tenant_id NOT NULL |
| 17 | `20260718_002100_fc_grant_profiles_select.sql` | Archived | Grant SELECT on public.profiles to authenticated so the restrictive tenant-scope RLS policy can return rows |
| 18 | `20260718_011000_fc_gate2_template_registry.sql` | Archived | Gate 2 foundation: governed template registry (`profile_field_templates`, `module_templates`, `template_packs`, `template_pack_items`) + seed 6 discipline packs |
| 19 | `20260718_011100_fc_gate2_template_registry_rls_fix.sql` | Archived | Fix template registry RLS policies to use `(SELECT auth.uid() AS uid)` wrapper and satisfy db_health_check |
| 20 | `20260718_012000_fc_gate2_self_serve_institution_rpcs.sql` | Archived | Self-serve institution RPCs: create_institution, update_institution_branding, create_tenant_invitation + tenant_invitations table |
| 21 | `20260718_012100_fc_gate2_self_serve_rpcs_security_fix.sql` | Archived | Revoke PUBLIC/anon EXECUTE on new SD RPCs and add missing tenant_invitations.invited_by FK index |

## Gate 2 Verification (updated 2026-07-18)

- `supabase/scripts/db_health_check.sql`: **10/10 PASS**
- Template registry tables created with primary keys, indexes, RLS, and grants
- 6 discipline packs seeded: generic (published), engineering, medical, law, management, marine (draft)
- 25 profile field templates and 10 module templates inserted
- 35 template pack item linkages verified

## Gate 1 Verification (updated 2026-07-18)

- `supabase/scripts/db_health_check.sql`: **10/10 PASS**
- Cross-tenant SELECT denial confirmed via `execute_sql`
- New user profile INSERT succeeds in multi-tenant mode and creates a default-tenant membership
- `authenticated` role can SELECT from `profiles` (RLS policy now filters rows correctly)
- Tenant admin with `profiles.role = 'alumni'` and `tenant_memberships.role = 'admin'` passes `can_access_feature`
- `can_access_feature` denies catalogued features when `current_tenant_id()` is NULL in multi-tenant mode
- `current_tenant_id()` and `is_tenant_admin()` filter on `tenant_memberships.is_active = true`
- `profiles.tenant_id` is `NOT NULL` (no NULL-tenant leak path)
- `useFeatureFlagChecker()` refactored to call `can_access_feature()` RPC; frontend lint/build pass
- `multi_tenant_enabled` remains `false` in production; default tenant fallback preserved

## Phase 0.5 Safety Notes

**Multi-tenant foundation:** Phase 0.5 creates the tenant RLS infrastructure but does NOT require multi-tenant mode to be enabled. Behavior:
- When `multi_tenant_enabled = false` (default): `current_tenant_id()` returns the default tenant ID (`00000000-0000-0000-0000-000000000001`), so all existing single-tenant code continues to work
- When `multi_tenant_enabled = true`: `current_tenant_id()` resolves the user's tenant from `tenant_memberships`, enabling per-tenant isolation
- Single-tenant mode is preserved; when multi_tenant_enabled flips to true, isolation is automatic
- **Current state (2026-07-13):** `multi_tenant_enabled` is `false` in production. It was briefly `true` but was flipped back because Founder Cockpit test personas and new signups don't have `tenant_memberships` rows. Flip to `true` only after a signup trigger creates default-tenant memberships for all new users.

## Phase 2 Entitlement System

**Tables added:** `packages`, `package_features`, `tenant_entitlements`.
- `packages` — sellable package definitions (Starter, Growth, Enterprise, Plus, Employer Pro)
- `package_features` — maps packages to `feature_catalog` entries
- `tenant_entitlements` — maps tenants to active packages + billing state

**RPC:** `get_entitled_features()` returns the merged feature map for the current tenant's active entitlements, layered with `tenant_feature_flags` overrides.

**RLS:**
- `packages`: all authenticated users can read active packages; admins/service can write
- `package_features`: all authenticated users can read; admins/service can write
- `tenant_entitlements`: tenant members can read own tenant's entitlements; admins/service can write

**Seed data live:** 5 packages, 3 active entitlements, package features linked to the 3 POC manifest features.

## Phase 3 Tenant Customizations

**Table:** `tenant_customizations`

**Customization types (config-only, no code changes per tenant):**
- `branding` — primary/secondary colors, logo URL, favicon
- `nav_labels` — rename sidebar navigation items
- `dashboard_layout` — reorder/hide dashboard widgets
- `email_template` — subject/body overrides
- `report_template` — header/footer/branding overrides

**RPC:** `get_tenant_customization(p_type, p_key, p_default)` returns the value for the current tenant, or p_default if not found.

**RLS:** tenant members can read their own customizations; admins can read all; admin/service can write.

**Seed data live:** default tenant has `primary_color = #0D9488` and `sidebar_background = #111b2e` brand tokens.

## Phase 4 Unified Feature Access

**Function:** `can_access_feature(feature_key text, action text DEFAULT 'view')`

**Resolution order:**
1. User must be authenticated and have a profile role.
2. `admin` / `super_admin` bypass all checks (always true).
3. Global `feature_flags` entry must be enabled.
4. If feature_key exists in `feature_catalog`:
   - Current tenant must have an active entitlement that includes the feature.
   - User's role must have the requested permission in `feature_role_permissions`.
5. If feature_key is NOT in `feature_catalog` (legacy flag): global flag is the only gate.

**Audit:** `feature_access_audit` table logs decisions. Read by admins; written by service role / function.

**Migration target:** Replaces scattered `TIER_GATES`, `useJobTierAccess`, and ad-hoc sidebar filtering with one audited SQL function. Frontend hook to follow in a later pass.

**Tenant_id scope decision:** Phase 0.5 adds tenant isolation to `tenants`, `tenant_memberships`, and `tenant_feature_flags` tables only. As of this phase:
- Tables with `tenant_id`: `tenants`, `tenant_memberships`, `tenant_feature_flags`, `tenant_entitlements` (Phase 2), `tenant_customizations` (Phase 3)
- Tables with nullable `tenant_id` (not yet RLS-scoped): `notifications`, `admin_notifications`, `notification_preferences`
- ~183 other tables: do NOT have `tenant_id`
- **Later phases will add `tenant_id` and RLS policies to other tables as needed for multi-tenant expansion.** For now, tenant infrastructure is isolated to these core tables.

### Proposed / pending staging review
These files are present in the directory for review and diffing, but they are **not yet approved** as part of the active chain. They must be reviewed and applied against a confirmed staging/test database before being considered validated.

| File | Purpose |
|------|---------|
| `20260709_000000_fc_p2_missing_indexes.sql` | Add missing indexes on profiles.role, profiles.approval_status, profiles.is_active, jobs.status (safe, idempotent) |
| `20260624_210100_p0e1_storage_bucket_rls_active_chain.sql` | Storage bucket + RLS closure (awaiting staging confirmation) |
| `20260624_210200_p0e3_feature_flag_backend_enforcement.sql` | Alumni Giving backend feature-flag enforcement (awaiting staging confirmation) |
| `20260624_212800_p0f2_remaining_feature_flag_enforcement_proposal.sql` | Mentorship + placement offer creation feature-flag enforcement (awaiting staging confirmation) |
| `20260624_213000_p0f2_placement_feature_flag_enforcement_expansion.sql` | **Expanded placement feature-flag enforcement for all 10 placement RPCs** (awaiting staging confirmation) |
| `20260624_213000_p0f2_placement_feature_flag_enforcement_rollback.sql` | Rollback artifact for the expansion migration (recreates baseline versions) |

> **Filename sort order:** `20241207_000000...` → `20260622090026...` → `20260623...` → `20260624...`. The active chain is intentionally ordered this way.
>
> To run a local reset **without** the proposed migrations, temporarily move them out of `supabase/migrations/` or use a targeted `psql` script.

## Why Old Migrations Were Archived

- Hundreds of legacy migrations were previously applied to production (`sjksibkuxvduuuvakwqx`) or superseded by the baseline schema capture.
- Keeping them in `supabase/migrations/` caused confusion about which files were actually pending versus already applied.
- To prevent accidental re-application, all legacy and superseded migrations were moved to `supabase/migrations_legacy_archived/`.

## Local Reset / Fresh Database

A local reset should use **only** the validated migrations (currently 8: baseline, export hardening, GDPR/DPDP, Phase 0.5 tenant RLS, Phase 2 package entitlements, Phase 3 tenant customizations, Phase 4 unified feature access, and Phase 6 can_access_feature fallback). Do not replay the legacy archive without a documented review. If the proposed migrations are present in the directory, `supabase db reset` will attempt to run them; either move them aside for a pure validated reset or explicitly approve them for staging first.

```bash
# Verify all files in the directory (proposed files will be visible)
find supabase/migrations -maxdepth 1 -name "*.sql" -type f | sort

# Local reset using only the validated chain (move proposed files aside first)
mkdir -p supabase/migrations_proposed
mv supabase/migrations/20260624_*.sql supabase/migrations_proposed/
supabase db reset

# Restore proposed files after review
mv supabase/migrations_proposed/20260624_*.sql supabase/migrations/
```

## Important Rules

- Do **not** replay legacy migrations from `supabase/migrations_legacy_archived/` without review.
- Do **not** move additional migration files into this directory unless they are approved as part of the active chain.
- The production database remains the source of truth; migrations are applied only when verified against it.

## Gate 3 Importer Fix (added 2026-07-20)

| Order | File | Status | Purpose |
|-------|------|--------|---------|
| 22 | `20260720_003000_fc039_040_p0_batch_fix.sql` | Active | FC-039/040 P0 batch fix: creates `csv_files` bucket and immutability guard function. |
| 23 | `20260720_154000_gate3_importer_fix.sql` | Active | Gate 3 CSV importer P0-P1 schema fix: corrected `csv_files` storage policies, `csv_import_history` tenant/batch columns and CHECK constraints, `import_batches` / `import_batch_rows` tables, RLS, admin-only `get_table_columns`, target table `tenant_id` columns, and immutability trigger. |

> **Ordering note:** `20260720_003000_fc039_040_p0_batch_fix.sql` runs first (it creates the `csv_files` bucket and the `public.prevent_audit_modification()` guard). `20260720_154000_gate3_importer_fix.sql` runs after it and replaces the `csv_files` policies with versions that use the existing `public.is_admin(uuid)` overload, and relaxes `csv_import_history` immutability to `BEFORE DELETE` only so the import processor can update `status`, `batch_id`, and `validation_summary`.
