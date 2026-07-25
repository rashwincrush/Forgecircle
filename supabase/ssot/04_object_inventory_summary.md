# Complete Object Inventory — Summary

**Generated:** 2026-07-26 (live DB verification)
**Purpose:** Track 2 of Phase 0A — automated inventory of all `public` schema objects. This is the summary; the full per-object disposition will be completed in Phase 0B.

## Object counts (verified live)

| Object type | Count | Notes |
|---|---|---|
| Tables | **257** | 4 wide tables (>50 cols): `avatar_oauth_backup` (111), `events` (64), `jobs` (63), `job_applications` (41) |
| Views | **63** | |
| Functions | **1,057** | 886 SECURITY DEFINER; 895 with `search_path = public, pg_temp` |
| Enums | **39** | 4 role-related: `app_role_enum`, `platform_role_enum`, `tenant_role_enum`, `group_member_role_enum` |
| Sequences | **6** | |
| Indexes | **1,150** | |
| Constraints | **2,463** | |
| RLS policies | **998** | 0 tables without policies; 5 tables with >10 policies |
| Triggers | **347** | 0 with legacy auth references |
| **Total objects** | **6,380** | |

## Table distribution

| Metric | Count |
|---|---|
| Total tables | 257 |
| Wide tables (>50 columns) | 4 |
| Tables with no RLS policies | 0 |
| Tables with >10 RLS policies | 5 |
| Tables with >1,000 rows | 6 |
| Tables empty or unknown row count | 168 |

## Authorization surface

| Category | Count |
|---|---|
| Functions with any legacy auth reference | 183 |
| Functions reading `profiles.role` directly | 8 |
| Functions referencing `super_admin` | 178 |
| Functions referencing `placement_officer` | 31 |
| RLS policies with direct legacy role check | 17 |
| RLS policies using `is_admin_like()` (V2) | 15 |
| RLS policies using `is_platform_admin()` (V2) | 453 |
| RLS policies using `is_tenant_admin()` (V2) | 7 |
| Storage policies with legacy role check | 1 |

## External dependencies

| Category | Count |
|---|---|
| Supabase Realtime publication members | 14 tables |
| Cron jobs (total) | 26 (all active) |
| Cron jobs referencing `public.*` functions | 20 |
| Cron jobs calling Edge Functions via HTTP | 6 |
| Storage buckets | 18 |
| Storage policies (total) | 73 |
| Storage policies with `profiles.role` reference | 1 |
| Auth triggers | 1 |
| Auth triggers calling `public.*` functions (unqualified) | 1 |
| Edge Functions (in repo) | 31 |

## Role/permission/feature/entitlement tables (authorization-bearing)

| Table | Rows | Purpose |
|---|---|---|
| `profiles` | ~100 | Identity + legacy `role` + `is_admin` + `persona` + `tenant_id` |
| `platform_memberships` | 22 | Platform role assignments |
| `tenant_memberships` | 87 | Tenant role assignments (dual column: `role` text + `tenant_role` enum). **25 active mismatched rows** vs `profiles.role` across 25 unique users in 1 tenant. |
| `role_catalog` | 16 | Canonical role definitions |
| `permission_catalog` | 43 | Canonical permission definitions |
| `role_permissions` | 53 | Role-to-permission grants |
| `permissions` | (exists) | Permission master list (used by `get_my_permissions`) |
| `roles` | (exists) | Role master list (used by `get_my_permissions`) |
| `feature_catalog` | (exists) | Feature definitions |
| `feature_dependencies` | (exists) | Feature dependency graph |
| `feature_role_permissions` | (exists) | Feature-specific role matrix (must fold into canonical model) |
| `packages` | (exists) | Sellable packages |
| `package_features` | (exists) | Package-to-feature mappings |
| `tenant_entitlements` | (exists) | Tenant package assignments |
| `tenants` | (exists) | Tenant master |
| `tenant_seat_pools` | (exists) | Tenant seat management |
| `tenant_feature_flags` | (exists) | Per-tenant feature flags |
| `tenant_customizations` | (exists) | Per-tenant customizations |
| `feature_flags` | 2 rows | Legacy feature flags |
| `feature_access_audit` | (exists) | Feature access audit log |

## Dead/legacy tables (candidates for retirement)

| Table | Rows | Evidence |
|---|---|---|
| `group_memberships` | 0 | Dead scaffolding — `group_members` (243 rows) is the active table |
| `feature_flags` | 2 | Legacy — superseded by `feature_catalog` + `tenant_feature_flags` |
| `avatar_oauth_backup` | 0 | 111 columns, 0 rows — likely abandoned |
| `admin_notifications` | 0 | 0 rows — may be superseded by `notifications` |
| `data_validation_runs` | 0 | 0 rows |
| `alumni_giving_audit_events` | 0 | 0 rows |
| `alumni_giving_contributions` | 0 | 0 rows |

## Next steps (Phase 0B)

The full per-object disposition inventory (all 6,380 objects classified as migrate/merge/archive/drop/compatibility-view/managed-externally) will be generated as a SQL-driven automated process, with manual review of:
1. All 183 functions with legacy auth references
2. All 17 RLS policies with direct legacy role checks
3. All 257 tables (tenant_id presence, RLS policy pattern, function dependencies)
4. All 63 views (definition dependencies, legacy auth references)
5. All 39 enums (which to keep, which to retire, which to merge)
