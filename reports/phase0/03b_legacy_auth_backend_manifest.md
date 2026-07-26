# Phase 0.3b — Backend Legacy Authorization Reference Manifest

*Source: subagent scan of /Users/ashwin/Desktop/AI Projects/ForgeCircle/supabase, generated 2026-07-26*

Based on a comprehensive scan of the Supabase backend, here is the structured analysis of legacy authorization references.

## Executive Summary: P0 Items

**P0 - Critical Access Control Issues (must be eliminated before SSOT cutover):**

1. **`is_admin_like()` function** - 29 direct usages in RLS policies and RPCs in `main_schema.sql`. This function reads `profiles.role` directly and is the primary legacy auth bottleneck.
2. **`is_super_admin()` function** - Directly checks `profiles.role = 'super_admin'`. Used by `fc_is_super_admin()` wrapper and multiple RPCs.
3. **`app_is_admin_of()` function** - Has fallback logic that reads `profiles.role` when `user_roles` is empty (lines 4539-4546 in main_schema.sql).
4. **`is_tenant_admin()` function** - Checks `tenant_memberships.role IN ('admin', 'super_admin')` (line 24931 in main_schema.sql).
5. **`fc_is_admin()` / `fc_is_super_admin()` wrappers** - 57 usages across main_schema.sql, all delegating to legacy functions.
6. **RLS policies with hardcoded role arrays** - 15+ policies using `profiles.role = ANY(ARRAY['admin', 'super_admin'])` pattern.
7. **`feature_role_permissions` table** - Used as secondary authority in `can_access_feature()` RPC (lines 2009-2029 in applied_migrations_log.sql). Should be replaced with canonical `feature_permission_requirements`.

## Complete Legacy Authorization Reference Catalog

| File Path | Line Range | Reference Type | Context | Classification | Severity | Recommended Replacement |
|-----------|------------|----------------|---------|----------------|----------|------------------------|
| **main_schema.sql** | 24285-24315 | `is_admin_like()` function definition | `SELECT p.role IN ('admin', 'super_admin', 'placement_officer') FROM profiles` | RPC/FUNCTION | P0 | Retire - replace with `has_tenant_permission()` or `has_platform_permission()` |
| **main_schema.sql** | 24890-24917 | `is_super_admin()` function definition | `WHERE p.role = 'super_admin'` | RPC/FUNCTION | P0 | Retire - replace with `has_platform_permission('platform.roleplay.swap')` |
| **main_schema.sql** | 24920-24940 | `is_tenant_admin()` function definition | `tm.role IN ('admin', 'super_admin')` | RPC/FUNCTION | P0 | Rewrite to use `tenant_memberships.tenant_role` or canonical permission check |
| **main_schema.sql** | 4514-4559 | `app_is_admin_of()` function | Fallback: `select p.role::text into v_profile_role` and `result := coalesce(v_profile_role, '') IN ('admin', 'super_admin')` | RPC/FUNCTION | P0 | Remove fallback - use only `user_roles` table, or retire entirely |
| **main_schema.sql** | 14406-14425 | `fc_is_admin()` function definition | Wraps `app_is_admin_of()` | RPC/FUNCTION | P0 | Retire wrapper, replace call sites with canonical permission checks |
| **main_schema.sql** | 14440-14459 | `fc_is_super_admin()` function definition | Wraps `is_super_admin()` | RPC/FUNCTION | P0 | Retire wrapper, replace call sites with `has_platform_permission()` |
| **main_schema.sql** | 14470-14493 | `fc_is_placement_admin()` function | `fc_is_admin() OR fc_is_super_admin() OR fc_is_placement_officer()` | RPC/FUNCTION | P0 | Rewrite to `has_tenant_permission('placement.manage')` |
| **main_schema.sql** | 3789-3791 | `is_admin_like()` usage in RPC | `if not public.is_admin_like() then raise exception` | RPC/FUNCTION | P0 | Replace with `has_tenant_permission()` |
| **main_schema.sql** | 6372-6374 | `is_admin_like()` usage in RPC | `IF p_user_id IS DISTINCT FROM auth.uid() AND NOT public.is_admin_like(auth.uid())` | RPC/FUNCTION | P0 | Replace with ownership check + canonical permission |
| **main_schema.sql** | 15456-15458 | `is_admin_like()` usage in RPC | `IF v_profile_id IS DISTINCT FROM auth.uid() AND NOT public.is_admin_like(auth.uid())` | RPC/FUNCTION | P0 | Replace with ownership check + canonical permission |
| **main_schema.sql** | 15976-15978 | `is_admin_like()` usage in RPC | `IF v_profile_id IS DISTINCT FROM auth.uid() AND NOT public.is_admin_like(auth.uid())` | RPC/FUNCTION | P0 | Replace with ownership check + canonical permission |
| **main_schema.sql** | 17283-17285 | `is_admin_like()` usage in RPC | `IF v_profile_id IS DISTINCT FROM auth.uid() AND NOT public.is_admin_like(auth.uid())` | RPC/FUNCTION | P0 | Replace with ownership check + canonical permission |
| **main_schema.sql** | 18440-18442 | `is_admin_like()` usage in RPC | `IF v_profile_id IS DISTINCT FROM auth.uid() AND NOT public.is_admin_like(auth.uid())` | RPC/FUNCTION | P0 | Replace with ownership check + canonical permission |
| **main_schema.sql** | 21826-21828 | `is_admin_like()` usage in RPC | `IF v_profile_id IS DISTINCT FROM auth.uid() AND NOT public.is_admin_like(auth.uid())` | RPC/FUNCTION | P0 | Replace with ownership check + canonical permission |
| **main_schema.sql** | 31276-31278 | `is_admin_like()` usage in RPC | `IF v_profile_id IS DISTINCT FROM auth.uid() AND NOT public.is_admin_like(auth.uid())` | RPC/FUNCTION | P0 | Replace with ownership check + canonical permission |
| **main_schema.sql** | 58235-58237 | RLS policy `event_attendees_select_for_my_events_or_admin` | `USING (public.is_admin_like((SELECT auth.uid() AS uid)) OR EXISTS...)` | RLS | P0 | Rewrite to `has_tenant_permission('events.manage')` |
| **main_schema.sql** | 58248-58250 | RLS policy `event_feedback_select_for_my_events_or_admin` | `USING (public.is_admin_like((SELECT auth.uid() AS uid)) OR EXISTS...)` | RLS | P0 | Rewrite to `has_tenant_permission('events.manage')` |
| **main_schema.sql** | 58278-58280 | RLS policy `event_rsvps_select_for_my_events_or_admin` | `USING (public.is_admin_like((SELECT auth.uid() AS uid)) OR EXISTS...)` | RLS | P0 | Rewrite to `has_tenant_permission('events.manage')` |
| **main_schema.sql** | 58371-58372 | RLS policy `feature_catalog_select_admin` | `USING (public.is_admin_like((SELECT auth.uid() AS uid)))` | RLS | P0 | Rewrite to `has_platform_permission('platform.features.manage')` |
| **main_schema.sql** | 58382-58383 | RLS policy `feature_dependencies_select_admin` | `USING (public.is_admin_like((SELECT auth.uid() AS uid)))` | RLS | P0 | Rewrite to `has_platform_permission('platform.features.manage')` |
| **main_schema.sql** | 58400-58401 | RLS policy `feature_role_permissions_select_admin` | `USING (public.is_admin_like((SELECT auth.uid() AS uid)))` | RLS | P0 | Retire table with policy, or rewrite to canonical permission |
| **main_schema.sql** | 59213-59214 | RLS policy `module_templates_governed` | `USING (((status = 'published' AND is_active = true) OR public.is_admin_like((SELECT auth.uid() AS uid))))` | RLS | P0 | Rewrite to `has_platform_permission('platform.templates.manage')` |
| **main_schema.sql** | 59519-59520 | RLS policy `packages_select_all` | `USING ((is_active = true) OR public.is_admin_like((SELECT auth.uid() AS uid)))` | RLS | P0 | Rewrite to `has_platform_permission('platform.packages.manage')` |
| **main_schema.sql** | 59679-59680 | RLS policy `profile_field_templates_governed` | `USING (((status = 'published' AND is_active = true) OR public.is_admin_like((SELECT auth.uid() AS uid))))` | RLS | P0 | Rewrite to `has_platform_permission('platform.templates.manage')` |
| **main_schema.sql** | 3194-3197 | `fc_is_admin()` usage in RPC | `where coalesce(is_rejected,false)=false and coalesce(is_approved,false)=false and fc_is_admin()` | RPC/FUNCTION | P0 | Replace with `has_tenant_permission('content.moderate')` |
| **main_schema.sql** | 3212-3230 | `fc_is_admin()` usage in RPC | Multiple `fc_is_admin()` checks in `admin_pending_items()` | RPC/FUNCTION | P0 | Replace with canonical permission checks per content type |
| **main_schema.sql** | 7052-7053 | `fc_is_admin()` usage in RPC | `OR public.fc_is_admin() OR public.fc_is_super_admin() OR public.is_site_admin()` | RPC/FUNCTION | P0 | Replace with `has_tenant_permission('jobs.manage')` |
| **main_schema.sql** | 10264-10265 | `fc_is_admin()` usage in RPC | `v_is_admin := fc_is_admin()` | RPC/FUNCTION | P0 | Replace with `has_tenant_permission('jobs.post')` |
| **main_schema.sql** | 23621-23622 | `fc_is_admin()` usage in trigger | `IF NOT public.fc_is_admin() THEN` | TRIGGER | P0 | Replace with `has_tenant_permission('jobs.approve')` |
| **main_schema.sql** | 24278-24279 | `fc_is_admin()` usage in function | `select public.is_user_admin(p_user_id) or public.fc_is_admin()` | RPC/FUNCTION | P0 | Retire wrapper |
| **main_schema.sql** | 32448-32450 | `fc_is_admin()` usage in RPC | `IF NOT (public.fc_is_admin() OR public.fc_is_super_admin())` | RPC/FUNCTION | P0 | Replace with `has_platform_permission('platform.notifications.manage')` |
| **main_schema.sql** | 38766-38767 | `fc_is_admin()` usage in RPC | `v_is_admin := fc_is_admin()` | RPC/FUNCTION | P0 | Replace with ownership check + `has_tenant_permission('jobs.manage')` |
| **applied_migrations_log.sql** | 2009-2029 | `feature_role_permissions` table usage in `can_access_feature()` | `FROM public.feature_role_permissions WHERE feature_key = p_feature_key` | RPC/FUNCTION | P0 | Replace with `feature_permission_requirements` canonical table |
| **applied_migrations_log.sql** | 1426-1427 | `tenant_memberships.role` in `is_tenant_admin()` | `tm.role IN ('admin', 'super_admin')` | RPC/FUNCTION | P0 | Rewrite to use `tenant_role` column |
| **applied_migrations_log.sql** | 1829-1830 | `tenant_memberships.role` in `is_tenant_admin()` | `tm.role IN ('admin', 'super_admin')` | RPC/FUNCTION | P0 | Rewrite to use `tenant_role` column |
| **applied_migrations_log.sql** | 2763-2764 | `tenant_memberships.role` in RPC | `role IN ('admin', 'super_admin')` | RPC/FUNCTION | P0 | Rewrite to use `tenant_role` column |
| **applied_migrations_log.sql** | 2839-2840 | `tenant_memberships.role` in RPC | `role IN ('admin', 'super_admin')` | RPC/FUNCTION | P0 | Rewrite to use `tenant_role` column |
| **applied_migrations_log.sql** | 4754-4755 | `profiles.role` in `app_is_admin_of()` | `result := coalesce(v_profile_role, '') IN ('admin', 'super_admin')` | RPC/FUNCTION | P0 | Remove fallback logic |
| **applied_migrations_log.sql** | 4805-4806 | `tenant_memberships.role` in `is_tenant_admin()` | `tm.role IN ('admin', 'super_admin')` | RPC/FUNCTION | P0 | Rewrite to use `tenant_role` column |
| **applied_migrations_log.sql** | 6182-6184 | Hardcoded role array in RPC | `IF v_role NOT IN ('admin','super_admin')` | RPC/FUNCTION | P0 | Replace with canonical permission check |
| **applied_migrations_log.sql** | 6252-6254 | Hardcoded role array in trigger | `IF v_role IN ('admin', 'super_admin', 'placement_officer')` | TRIGGER | P0 | Replace with canonical permission check |
| **applied_migrations_log.sql** | 6587-6589 | `profiles.role` in function | `(p.role IN ('admin', 'super_admin', 'placement_officer')) OR COALESCE(p.is_admin, false)` | RPC/FUNCTION | P0 | Replace with canonical permission check |
| **applied_migrations_log.sql** | 6629-6630 | `profiles.role` in function | `RETURN coalesce(v_role, '') IN ('admin', 'super_admin')` | RPC/FUNCTION | P0 | Replace with canonical permission check |
| **applied_migrations_log.sql** | 7217-7218 | `profiles.role` in function | `AND role IN ('admin','super_admin')` | RPC/FUNCTION | P0 | Replace with canonical permission check |
| **applied_migrations_log.sql** | 10709-10710 | `profiles.role` in RPC | `IF v_target_role = 'admin' AND NOT v_is_platform_admin` | RPC/FUNCTION | P0 | Replace with `can_assign_tenant_role()` |
| **applied_migrations_log.sql** | 1695-1696 | Hardcoded role array in RLS | `p.role = ANY (ARRAY['admin'::app_role_enum, 'super_admin'::app_role_enum])` | RLS | P0 | Rewrite to canonical permission check |
| **applied_migrations_log.sql** | 1750-1751 | Hardcoded role array in RLS | `p.role = ANY (ARRAY['admin'::app_role_enum, 'super_admin'::app_role_enum])` | RLS | P0 | Rewrite to canonical permission check |
| **applied_migrations_log.sql** | 1765-1766 | Hardcoded role array in RLS | `p.role = ANY (ARRAY['admin'::app_role_enum, 'super_admin'::app_role_enum])` | RLS | P0 | Rewrite to canonical permission check |
| **applied_migrations_log.sql** | 5254-5255 | Hardcoded role array in RLS | `profiles.role = ANY (ARRAY['admin', 'super_admin', 'placement_officer'])` | RLS | P0 | Rewrite to canonical permission check |
| **applied_migrations_log.sql** | 5272-5273 | Hardcoded role array in RLS | `profiles.role = ANY (ARRAY['admin', 'super_admin', 'placement_officer'])` | RLS | P0 | Rewrite to canonical permission check |
| **applied_migrations_log.sql** | 2709-2710 | `tenant_memberships.role` write | `role = 'admin'` in INSERT/UPDATE | MIGRATION | P1 | Rewrite to use `tenant_role` column |
| **applied_migrations_log.sql** | 15095-15096 | `tenant_memberships.role` write | `role = 'admin'` in INSERT/UPDATE | MIGRATION | P1 | Rewrite to use `tenant_role` column |
| **migrations/20241207_000000_baseline_schema.sql** | 4014-4018 | `profiles.role` in `admin_soft_delete_user()` | `IF v_old.role = 'super_admin'` | RPC/FUNCTION | P0 | Replace with canonical permission check |
| **migrations/20241207_000000_baseline_schema.sql** | 4576-4579 | `profiles.role` in `admin_update_user_role()` | `SELECT p.role INTO v_caller_role FROM profiles` | RPC/FUNCTION | P0 | Replace with canonical permission check |
| **migrations/20241207_000000_baseline_schema.sql** | 4661-4666 | `profiles.role` in `app_is_admin_of()` | Fallback to `profiles.role` | RPC/FUNCTION | P0 | Remove fallback logic |
| **migrations/20241207_000000_baseline_schema.sql** | 10511-10514 | `profiles.role` in `get_user_role()` | Direct query from `profiles.role` | RPC/FUNCTION | P0 | Replace with membership table query |
| **migrations/20241207_000000_baseline_schema.sql** | 11980-11983 | `profiles.role` in RPC | Direct check of `profiles.role` | RPC/FUNCTION | P0 | Replace with membership table query |
| **migrations/20241207_000000_baseline_schema.sql** | 13395-13396 | Hardcoded role array in RPC | `profiles.role IN ('admin', 'super_admin')` | RPC/FUNCTION | P0 | Replace with canonical permission check |
| **migrations/20241207_000000_baseline_schema.sql** | 13537-13540 | `profiles.role` in RPC | Explicit admin check against `profiles.role` enum | RPC/FUNCTION | P0 | Replace with canonical permission check |
| **migrations/20241207_000000_baseline_schema.sql** | 16240-16241 | Hardcoded role array in RPC | `profiles.role IN ('admin', 'super_admin')` | RPC/FUNCTION | P0 | Replace with canonical permission check |
| **migrations/20241207_000000_baseline_schema.sql** | 16550-16551 | Hardcoded role array in RPC | `profiles.role IN ('admin', 'super_admin')` | RPC/FUNCTION | P0 | Replace with canonical permission check |
| **migrations/20241207_000000_baseline_schema.sql** | 16770-16771 | Hardcoded role array in RPC | `profiles.role IN ('admin', 'super_admin', 'employer')` | RPC/FUNCTION | P0 | Replace with canonical permission check |
| **migrations/20260720_006000_pilot_profile_compatibility.sql** | 27-28 | `profiles.role` column comment | PILOT COMPATIBILITY comment | MIGRATION | P2 | Remove column entirely in SSOT cutover |
| **migrations/20260720_006000_pilot_profile_compatibility.sql** | 109-122 | `sync_profile_role()` function | Syncs `profiles.role` from memberships | MIGRATION | P2 | Retire function in SSOT cutover |
| **migrations/20260720_006000_pilot_profile_compatibility.sql** | 124-127 | `trg_sync_profile_role()` trigger | Keeps `profiles.role` in sync | MIGRATION | P2 | Retire trigger in SSOT cutover |
| **migrations/20260720_007300_pilot_auth_rpc_compat.sql** | 104-106 | `safe_change_user_role()` comment | Updates `profiles.role` | MIGRATION | P2 | Retire function in SSOT cutover |
| **migrations/20260707_000004_fc_p1_get_user_role_no_silent_fallback.sql** | 5-7 | `profiles.role` comment | Notes `profiles.role` is NOT NULL | MIGRATION | P2 | Design doc comment only |
| **migrations/20260712170000_p0_admin_function_email_templates_rls_fix.sql** | 20-26 | `is_admin_like()` comment | Frontend/backend alignment note | MIGRATION | P2 | Design doc comment only |
| **functions/set-role/index.ts** | 20-21 | `ALLOWED_ROLES` array | `const ALLOWED_ROLES = new Set(["alumni", "student", "employer"])` | EDGE_FUNCTION | P1 | Keep - self-service role selection (non-admin) |
| **functions/admin-invite-user/index.ts** | 37-44 | `ALLOWED_ROLES` array | Includes admin, super_admin, placement_officer | EDGE_FUNCTION | P1 | Keep - invite validation (already migrated to canonical auth) |
| **functions/admin-invite-user/index.ts** | 196 | `profiles.role` comment | Comment stating no `profiles.role` in insert | EDGE_FUNCTION | P2 | Design doc comment only (already migrated) |
| **functions/_shared/canonicalAuth.ts** | 2-3 | `profiles.role` comment | Comment about replacing with `forge.get_app_context()` | EDGE_FUNCTION | P2 | Design doc comment only |
| **functions/security-alert/index.ts** | 120-123 | `role_permissions` table | Canonical permission lookup | EDGE_FUNCTION | P1 | Keep - already using canonical model correctly |
| **functions/founder-roleplay-swap/index.ts** | 87-92 | Canonical auth check | `hasPermission(ctx, PERMISSIONS.platform.roleplaySwap)` | EDGE_FUNCTION | P1 | Keep - already migrated to canonical auth |
| **functions/configure-smtp/index.ts** | 53-58 | Canonical auth check | `hasAnyPermission(ctx, [PERMISSIONS.tenant.settings, PERMISSIONS.platform.tenants])` | EDGE_FUNCTION | P1 | Keep - already migrated to canonical auth |
| **functions/send-resend-email/index.ts** | 68-74 | Canonical auth check | `hasAnyPermission(ctx, [PERMISSIONS.platform.emailSend, PERMISSIONS.tenant.messaging])` | EDGE_FUNCTION | P1 | Keep - already migrated to canonical auth |
| **functions/send-whatsapp-notification/index.ts** | 108-117 | Canonical auth check | `hasPermission(ctx, PERMISSIONS.tenant.messaging)` | EDGE_FUNCTION | P1 | Keep - already migrated to canonical auth |
| **schema_blueprints/forge/README.md** | 14, 25, 31 | `profiles.role` references | Design docs stating column is removed | DESIGN_DOC | P2 | Design doc only (target schema correct) |
| **schema_blueprints/forge/README.md** | 16, 85 | `tenant_memberships.role` references | Design docs stating column renamed to `tenant_role` | DESIGN_DOC | P2 | Design doc only (target schema correct) |
| **schema_blueprints/forge/000_bootstrap_core.sql** | 11-13, 190-193 | `profiles.role` references | Comments stating column removed | DESIGN_DOC | P2 | Design doc doc only (target schema correct) |
| **schema_blueprints/forge/010_module_global_catalogs.sql** | 90-97 | `feature_role_permissions` indexes | Indexes on `feature_role_permissions` table | DESIGN_DOC | P2 | Design doc - table should be retired per ADR |
| **schema_blueprints/forge/000_catalog_seed.sql** | 8, 19, 27, 117-118 | `role_permissions` references | Canonical permission model seed data | DESIGN_DOC | P2 | Keep - canonical model (correct usage) |
| **ssot/00_DECISION_RECORD.md** | 34, 42, 48, 119, 161 | Legacy role references | Decision record documenting removal | DESIGN_DOC | P2 | Design doc only (correct decisions documented) |
| **ssot/08_rls_policy_disposition_inventory.md** | 20, 34, 51 | Legacy role references | RLS policy inventory marking REWRITE-DIRECT | DESIGN_DOC | P2 | Design doc only (inventory correct) |
| **ssot/13_edge_function_reconciliation.md** | 20-28 | Edge function auth patterns | Inventory of 16 functions requiring rewrite | DESIGN_DOC | P2 | Design doc only (inventory correct) |
| **ssot/14_phase_b_authorization_kernel.md** | 77, 82, 205-206 | Legacy helper references | Documentation of transitional wrappers | DESIGN_DOC | P2 | Design doc only (correct documentation) |

## Notes on Nonexistent Tables

- **`feature_entitlements`**: No references found in the codebase. This table does not exist in the current schema.
- **`BASE_PERMISSIONS`**: No references found. This constant/table does not exist.

## Key Findings

1. **Edge Functions**: Most critical Edge Functions have already been migrated to canonical auth (`admin-invite-user`, `founder-roleplay-swap`, `configure-smtp`, `security-alert`, `send-resend-email`, `send-whatsapp-notification`). The reconciliation document in `ssot/13_edge_function_reconciliation.md` may be outdated.

2. **Main Schema**: `main_schema.sql` contains the bulk of legacy references (29 `is_admin_like` usages, 57 `fc_is_*` usages, multiple hardcoded role arrays in RLS policies).

3. **Pilot Compatibility**: The migrations `20260720_006000_pilot_profile_compatibility.sql` and `20260720_007300_pilot_auth_rpc_compat.sql` introduce compatibility wrappers and sync triggers that must be retired during SSOT cutover.

4. **feature_role_permissions**: This table is still present in `main_schema.sql` and used by `can_access_feature()`. Per the forge blueprint ADR, it should be replaced with the canonical `feature_permission_requirements` table.

5. **tenant_memberships.role**: The generic `role` column is still used in `is_tenant_admin()` and several RPCs. Per the forge blueprint, this should be renamed to `tenant_role` and all references updated.
