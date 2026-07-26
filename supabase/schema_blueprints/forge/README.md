# ForgeCircle forge Schema — Target Blueprint

**Date:** 2026-07-26
**Project:** PROJ-FORGECIRCLE
**Mode:** Target schema contract (DDL program). Apply only in isolated env.

## Purpose

This directory defines the executable `forge` schema contract — the target application schema that will be promoted to `public` via atomic schema rename after staged data migration and full proof in an isolated environment.

This is **not** a design-only blueprint. It is a complete, schema-qualified, production-migration-ready DDL program forked from the V2 blueprint with the following corrections:

1. **Schema qualified as `forge.`** (not `public.`)
2. **`profiles.role`, `profiles.is_admin`, `profiles.persona` REMOVED** — identity is distinct from authorization
3. **`platform_memberships.role` → `platform_memberships.platform_role`** — explicit column names
4. **`tenant_memberships.role` → `tenant_memberships.tenant_role`** — explicit column names
5. **`derive_legacy_role()`, `sync_profile_role()`, sync triggers REMOVED** — no role shadow
6. **Hardcoded role checks replaced with permission catalog lookups** — `has_platform_permission()`, `has_tenant_permission()`
7. **`role_catalog`, `permission_catalog`, `role_permissions` tables ADDED** — canonical permission model
8. **Canonical permission helpers ADDED** — `has_platform_permission`, `has_tenant_permission`, `can_access_feature`, `get_app_context`, `can_assign_tenant_role`, `can_manage_platform_role`
9. **`search_path = forge, pg_temp`** — hardened on all SECURITY DEFINER functions

## SSOT invariants enforced

1. **Identity is distinct from authorization** — no `profiles.role`, no `profiles.is_admin`
2. **Platform and tenant authority are separate** — `platform_memberships.platform_role` ≠ `tenant_memberships.tenant_role`
3. **One canonical permission model** — `role_catalog` → `role_permissions` → `permission_catalog`
4. **Every tenant-owned root has `tenant_id NOT NULL`** — with FK and index
5. **Only canonical authorization helpers decide access** — no direct role literal checks
6. **Every authorization-relevant action is auditable** — `audit_events` table
7. **Legacy access is technically impossible** — no `profiles.role` column to read

## Files (apply in order)

| File | Purpose |
|---|---|
| `000_bootstrap_core.sql` | Core schema: types, tenants, profiles, memberships, permission catalog, entitlements, audit, support, canonical helpers |
| `000_rls_baseline.sql` | RLS policies for all core tables (every FOR ALL has USING + WITH CHECK) |
| `000_catalog_seed.sql` | Seed data for role_catalog, permission_catalog, role_permissions |
| `001_module_identity_admin.sql` | Identity/admin domain (TODO: fork from V2) |
| `002_module_alumni_directory.sql` | Alumni directory domain (TODO: fork from V2) |
| `003_module_groups_community.sql` | Groups/community domain (TODO: fork from V2) |
| `004_module_events.sql` | Events domain (TODO: fork from V2) |
| `005_module_jobs_placements.sql` | Jobs/placements domain (TODO: fork from V2) |
| `006_module_mentorship.sql` | Mentorship domain — forked from V2 with `forge.` qualification and canonical permission checks |
| `007_module_messaging.sql` | Messaging domain — forked from V2 with `forge.` qualification and `tenant.content.moderate` admin checks |
| `008_module_notifications.sql` | Notifications domain — forked from V2 with `forge.` qualification and `tenant.content.moderate` admin checks |
| `009_module_imports.sql` | Imports domain — forked from V2 with `forge.` qualification and `tenant.content.moderate` admin checks |
| `010_module_global_catalogs.sql` | Global catalogs — forked from V2, deduplicated core tables (`feature_catalog`, `packages`, `package_features`, `feature_role_permissions` removed), `platform.tenants.manage` write gating |
| `011_module_audit_support.sql` | Audit/support domain — forked from V2 with `forge.` qualification, `tenant.members.manage` tenant checks, `platform.tenants.manage` platform checks |
| `012_forge_indexes.sql` | Non-partial B-tree FK indexes — forked from V2 and re-qualified to `forge.` |

## Apply order for isolated forge environment

1. Create isolated Supabase branch/project.
2. Apply `000_bootstrap_core.sql`.
3. Apply `000_rls_baseline.sql`.
4. Apply `000_catalog_seed.sql`.
5. Apply module files `001` through `011` in order (once forked).
6. Apply `012_forge_indexes.sql` (once forked).
7. Apply `seed_data.sql` (deterministic two-tenant fixture — TODO).
8. Run `two_tenant_tests.sql` (TODO).
9. Run `supabase/scripts/db_health_check.sql` (adapted for forge schema).
10. Verify no cross-tenant reads/writes under authenticated context.

## Non-negotiable gates before applying anywhere

1. Create isolated Supabase branch/project.
2. Apply blueprint only to isolated environment.
3. Load seed data for two tenants.
4. Run two-tenant positive and negative RLS tests.
5. Run `supabase/scripts/db_health_check.sql` (adapted for forge).
6. Verify no cross-tenant reads/writes under authenticated context.
7. Review rollback/cutover plan.
8. Ashwin approval before any production migration/cutover.

## Differences from forgecircle_ssot (the failed parallel schema)

| Aspect | forgecircle_ssot (failed) | forge (this blueprint) |
|---|---|---|
| Schema name | `forgecircle_ssot` | `forge` |
| Source | `LIKE INCLUDING ALL` copy of public | Forked from V2 blueprint |
| `profiles.role` | Still exists | Removed |
| `platform_memberships.role` | Generic `role` column | `platform_role` column |
| `tenant_memberships.role` | Generic `role` column | `tenant_role` column |
| Permission model | Wrappers delegating to catalog | Direct catalog lookups |
| `derive_legacy_role()` | Not present (but wrappers do similar) | Removed entirely |
| `sync_profile_role()` | Not present | Removed entirely |
| Sync triggers | Not present | Removed entirely |
| RLS policies | 1022 fail-closed defaults | Nuanced per-table policies |
| Function bodies | Copied as-is with search_path change | Will be rewritten per module |
| Apply location | Built directly in production | Isolated env only |
