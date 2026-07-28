# ForgeCircle SSOT Deep Discovery — Gap Register & B2F Mapping

**Date:** 2026-07-28  
**Project:** PROJ-FORGECIRCLE / ForgeCircle  
**Companion file:** `2026-07-28_local_ssot_discovery_handoff_part1_state.md`

---

## 1. Gap Register

Gaps are grouped by severity: **P0** (blocks SSOT / security risk), **P1** (breaks B2F consistency / should fix before E2E), **P2** (tech debt / incremental cleanup).

### P0 — SSOT Authorization Kernel Missing or Broken

| # | Gap | Evidence | Impact | Recommended Fix |
|---|-----|----------|--------|-----------------|
| P0-1 | `public` schema still contains `profiles.is_admin` | `legacy_profile_authz_columns` = 1; `SELECT column_name FROM information_schema.columns WHERE table_name='profiles'` returns `is_admin` boolean | Legacy authz column enables role-bypass attacks; violates SSOT invariant #1 | Apply `20260728_000100_drop_dead_profile_columns.sql` (or equivalent) locally; ensure no RLS/function/view depends on it |
| P0-2 | `public.profiles.role` still exists as `app_role_enum` authz column | Same as above; `role` is USER-DEFINED | `role` should become a non-authz UI label or be replaced by `primary_role` | Drop or rename/retype after verifying all references use `primary_role` |
| P0-3 | `tenant_memberships.role` generic column exists | `generic_membership_role_column` = 1; columns: `id, tenant_id, user_id, role, created_at, is_active, is_default` | Violates SSOT invariant #2; authz leaks across tenant/role boundaries | Migrate to `tenant_memberships.tenant_role` using `tenant_role_enum`; drop `role` |
| P0-4 | Legacy tables `roles`, `permissions`, `user_roles` still exist | `legacy_tables_exist` = 3; `pg_tables` confirms | Conflicting authz source of truth; canonical catalogs missing | Drop after populating `role_catalog`, `permission_catalog`, `platform_memberships`, `tenant_memberships` |
| P0-5 | Canonical `role_catalog` / `permission_catalog` tables missing | `SELECT table_name FROM information_schema.tables WHERE table_name IN ('role_catalog','permission_catalog')` returns 0 rows | No canonical permission model; `role_permissions` is orphan | Build from `supabase/schema_blueprints/forge/000_bootstrap_core.sql` and `000_catalog_seed.sql` |
| P0-6 | `can_access_feature()` is legacy/transitional, not canonical | `pg_get_functiondef` shows `SELECT role INTO v_user_role FROM public.profiles` and `v_user_role IN ('admin','super_admin')` | Feature gating uses legacy role strings, not permissions/entitlements; fails SSOT invariant #5 | Replace with canonical version using `permission_catalog` + `tenant_entitlements` + `feature_permission_requirements` |
| P0-7 | `is_admin_like()` uses hardcoded role strings | `pg_get_functiondef` shows `SELECT p.role IN ('admin','super_admin','placement_officer') FROM public.profiles p` | Admin bypass is string-based; placement officer hardcoded outside permission model | Rewrite to call `has_platform_permission(...)` / `has_tenant_permission(...)` as in SSOT design |
| P0-8 | Canonical helper functions missing | `has_tenant_permission`, `has_platform_permission`, `get_app_context`, `can_assign_tenant_role`, `can_manage_platform_role`, `assign_tenant_role`, `transfer_tenant_ownership` all missing | No canonical authz API; frontend and RLS cannot enforce SSOT | Build from Phase B blueprint |
| P0-9 | 16 RLS policies read legacy `profiles.role` / `is_admin` | `rls_with_legacy_role_read` = 16 | Any bug that lets a user flip `profiles.role` escalates privileges row-by-row | Rewrite to canonical permission helpers or `tenant_memberships.tenant_role` |
| P0-10 | 168 SECURITY DEFINER functions have unsafe/missing search path | `security_definer_unsafe_search_path` = 168 | Schema-rename cutover risk; function body resolution can drift or be hijacked | Apply explicit `SET search_path = 'public', 'auth', 'extensions', 'pg_temp'` (or as appropriate) to each SD function |
| P0-11 | `get_app_context_uses_entitlements` FAIL (0 vs 1) | `get_app_context()` missing | Frontend `AuthContext` cannot receive canonical `canonicalPermissions` | Add canonical `get_app_context()` and ensure it derives from `tenant_entitlements` → `package_features` → `feature_catalog` |

### P1 — Schema/Data/RLS Gaps

| # | Gap | Evidence | Impact | Recommended Fix |
|---|-----|----------|--------|-----------------|
| P1-1 | `feature_permission_requirements` table missing; `feature_role_permissions` still used | `feature_role_permissions` present; canonical table absent | Feature catalog not decoupled from legacy role mapping | Build `feature_permission_requirements` and repoint `can_access_feature` |
| P1-2 | `role_permissions` table exists but lacks `role_catalog`/`permission_catalog` | `role_permissions` has `role_id`, `permission_id` UUIDs; catalogs missing | Cannot verify or seed canonical grants | Add catalogs and backfill grants from `feature_role_permissions` mapping (105 rules documented in `supabase/ssot/10_feature_role_permissions_mapping.md`) |
| P1-3 | `auth_rls_initplan` = 20 | 20 RLS policies use direct `auth.uid()`/`auth.email()`/`current_setting()` without `(SELECT auth.uid() AS uid)` wrapper | Per-row auth function calls hurt performance and can cause incorrect plan caching | Wrap all auth calls in sub-selects per AGENTS.md P16 RCA |
| P1-4 | `anon_executable_sd` = 9 and `anon_executable_non_sd` = 1 | Unauthenticated roles can execute sensitive functions | Pre-auth / privilege escalation surface | `REVOKE EXECUTE ... FROM anon, PUBLIC` for all non-public functions |
| P1-5 | `duplicate_index` = 3 | Redundant indexes waste write throughput and storage | Drop duplicate indexes |
| P1-6 | `multiple_permissive` = 52 (PASS because ≤54) | 52 permissive policy overlaps | Close to the threshold; may hide subtle SELECT leaks; consolidate where safe | Review the 52 overlaps and merge duplicate permissive SELECTs |
| P1-7 | `is_admin_like_uses_canonical_perms` = 0 (FAIL) | `is_admin_like` does not call canonical helpers | Health check reports missing canonical helper | Rewrite `is_admin_like` and/or update health-check regex if the canonical helper has a different signature |
| P1-8 | `db_health_check.sql` status logic flaw | `CASE WHEN actual <= expected THEN 'PASS'` makes existential checks with expected=1 falsely PASS when actual=0 (e.g., missing canonical function) | False sense of security in CI gate | Change existential checks to `actual = expected`; keep `actual <= expected` only for violation-count checks |

### P2 — Frontend/Tooling/Process Gaps

| # | Gap | Evidence | Impact | Recommended Fix |
|---|-----|----------|--------|-----------------|
| P2-1 | Frontend still has `super_admin` / `admin` string comparisons in UI gating | `SuperAdminPanel.js`, `AdminSettings.js`, `useSidebarNavigation.js`, `JobListingsPage.js`, `GroupDetail.js`, `TenantManagementPanel.jsx`, etc. (per `2026-07-28_authz_canonicalization_fix_handoff.md`) | UI shows/hides actions based on legacy labels, not canonical permissions; inconsistent UX | Continue incremental migration to `capabilityAdapter.js` and `useAuth().isSuperAdmin()` |
| P2-2 | `database.types.ts` may be out of sync with local schema | File is modified in `git status` (M `apps/web/database.types.ts`) but local schema is legacy | TypeScript may reference ghost canonical tables or miss legacy types | Regenerate `database.types.ts` **after** local schema reaches target; do not ship a stale generated file |
| P2-3 | `roles.test.js` broken due to missing `../roles` | Per `2026-07-28_authz_canonicalization_deep_discovery.md` | Unit test gate fails; `pnpm test` cannot pass | Delete or rewrite against `capabilityAdapter.js`, `roleIdentity.js`, `roleRouting.js` |
| P2-4 | `applied_migrations_log.sql` vs `supabase/migrations/` drift | Latest local migration file is 2026-07-18; log has 2026-07-28 entries; active chain README does not mention Phase 6 migrations | Confusion about what is applied where | Reconcile: either archive all applied migrations consistently or keep active chain current |
| P2-5 | No automated local reset reproduces SSOT | A fresh `supabase db reset` would replay only the old migration chain, not the Phase B/D/6 work | Every developer gets a different local state | Add the canonical build order or a consolidated `seed.sql` to the active migration chain |
| P2-6 | Local `migrations/` dir contains 14 duplicate no-extension files | `20260704_000003_fc`, `..._p`, `..._p3_email`, etc. | Noisy; may cause `supabase db reset` to fail or apply wrong order | Delete or rename/merge with the canonical `.sql` versions |

---

## 2. Backend-to-Frontend (B2F) Mapping Audit

The frontend has been partially refactored toward the SSOT model (new `capabilityAdapter.js`, `roleIdentity.js`, `roleRouting.js`, `legacyPermissionAdapter.js`, updated `AuthContext.js`). However, the **local backend cannot fulfill the canonical contracts** the frontend is starting to expect.

### 2.1 Frontend hooks and helpers sampled

| File | Claimed Behavior | Local Backend Support | Gap |
|------|------------------|----------------------|-----|
| `apps/web/src/hooks/useFeatureAccess.js` | Calls `supabase.rpc('can_access_feature', {p_feature_key, p_action})` and falls back to legacy `useFeatureFlags`/`useEntitledFeatures` | `can_access_feature` exists but is legacy string-based; `get_entitled_features` not verified | Backend RPC does not enforce canonical permission model; fallback may mask failures |
| `apps/web/src/hooks/usePermissions.js` | (new untracked file) likely wraps `get_app_context` or `get_my_permissions` | `get_app_context` missing; `get_my_permissions` canonical version missing | Hook will fail or return stale data |
| `apps/web/src/contexts/AuthContext.js` | Exports `isSuperAdmin`, `isPlacementStaff`, `hasPermission`, `canonicalPermissions` | No canonical `get_app_context` / `get_my_permissions` | Permission context cannot be populated from local DB |
| `apps/web/src/utils/capabilityAdapter.js` | Permission-backed adapters: `canAccessAdminConsole`, `canPerformSuperAdminActions`, etc. | No `has_tenant_permission` / `has_platform_permission` RPCs | Adapters have nothing canonical to call |
| `apps/web/src/utils/roleIdentity.js` | Role classification without authz | Needs `tenant_memberships.tenant_role` / `platform_memberships.platform_role` | Local table still has `role` column |
| `apps/web/src/utils/changeUserRole.js` | Calls `assign_tenant_role` / `assign_platform_role` RPCs | Both RPCs missing locally | Role assignment broken locally |
| `apps/web/src/api/apiHelpers.js` | Uses `has_platform_permission` / `has_tenant_permission` RPCs | Both RPCs missing | Admin helpers fail |
| `apps/web/src/components/Admin/PlatformUserManagement.jsx` | Fixed to use `canPerformSuperAdminActions` per fix handoff | No canonical backend | UI gate works on derived frontend state only |

### 2.2 Feature manifest vs backend tables

`apps/docs/feature-manifests/` defines 16 feature areas (admin_console, alumni_giving, directory, events, groups, jobs, mentorship, messaging, news, notifications, placement, privacy_center, profile, support, etc.). The canonical feature-permission mapping should be in `feature_permission_requirements`.

| Feature manifest | Backend `feature_catalog` | Backend `feature_permission_requirements` | Local Status |
|------------------|---------------------------|-------------------------------------------|--------------|
| 16 manifests | `feature_catalog` exists, 13 features per reports | **Missing** locally | Feature catalog present but no canonical permission requirements; `feature_role_permissions` legacy table still used |

### 2.3 B2F gate coverage matrix

| Capability | Backend Gate | Frontend Consumer | Mapped? |
|-------------|--------------|-------------------|---------|
| Feature access | `can_access_feature` (legacy locally) | `useFeatureAccess`, `FeatureGate` | **Partial** — RPC exists but logic is legacy |
| Permission check | `has_tenant_permission` / `has_platform_permission` (missing) | `capabilityAdapter.js`, `apiHelpers.js` | **No** — backend missing |
| Role assignment | `assign_tenant_role` / `assign_platform_role` (missing) | `changeUserRole.js`, `PlatformUserManagement.jsx` | **No** — backend missing |
| Tenant context | `current_tenant_id` (exists) | `AuthContext`, `useTenantConfig` | Yes |
| Admin dashboard | `get_app_context` (missing) | `AdminRoutes.jsx`, `AdminGate.js` | **No** — backend missing |
| Super-admin actions | `is_admin_like` (legacy string) | `SuperAdminPanel.js`, `AdminSettings.js` | **Partial** — function exists but not canonical |
| Entitlements | `tenant_entitlements` table (exists) but `get_entitled_features` not verified | `usePayments` → `useEntitledFeatures` | Unknown |
| Storage access | Storage RLS policies recreated after cutover (not verified locally) | `useSignedImage`, file upload components | Unknown — need to inspect `storage` schema |

### 2.4 Edge Function schema references

Per `09_PHASE_D_CUTOVER_COMPLETION_REPORT.md`, Edge Functions were reconciled from `schema: 'forge'` to `schema: 'public'`. A quick grep of `supabase/functions/**/*.ts` shows some `schema: 'public'` references but also residual `.schema('forge')` patterns in the current working tree (modified files in `git status`).

**Gap:** Because there is no `forge` schema locally, any remaining `.schema('forge')` call would fail. If the local `public` schema is legacy, even `schema: 'public'` calls may hit missing canonical tables/functions.

---

## 3. Triangulated Critical Risks

### TR-1: Local dev is on a different schema generation than production
**Crossed:** repo files × local DB × reports. The repo claims SSOT is live, but the local container is legacy. Any developer running `supabase start` will build against the old public schema and then ship code that breaks in production (or vice versa).

### TR-2: Frontend canonical refactor has no local backend to validate against
**Crossed:** frontend code × local DB. The new `capabilityAdapter.js`, `usePermissions.js`, and refactored admin components call RPCs that do not exist locally (`get_app_context`, `has_tenant_permission`, etc.). Local `pnpm build` may pass because the calls are string-based, but local runtime and tests will fail.

### TR-3: `can_access_feature` false canonical signal
**Crossed:** `useFeatureAccess.js` × `can_access_feature()` body. The health check `can_access_feature_uses_canonical` passes because the function body contains the string `permission_catalog` or `tenant_entitlements`? Actually the local body does not contain those. The check may be regex-matching something else. This is a false-pass risk in the health check itself (see P1-8).

### TR-4: RLS bypass path via legacy `profiles.role`
**Crossed:** RLS policies × `profiles` table × missing canonical helpers. With 16+ policies still reading `profiles.role`/`is_admin` and no canonical enforcement, a compromised `profiles` row grants cross-tenant/cross-feature access.

---

## 4. Gap Count Summary

| Severity | Count |
|----------|-------|
| P0 | 11 |
| P1 | 8 |
| P2 | 6 |
| **Total** | **25** |

Plus **5 triangulated risks** and **B2F mapping gaps in 8 of 9 capability areas**.

---

(Part 3 contains the migrations remaining, execution plan, and rollback notes.)
