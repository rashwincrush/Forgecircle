# B2F Forward Trace Report — Wave 4.1

**Audit:** B2F Integration Forward Trace Drill (Frontend → Backend → DB)
**Wave:** 4.1
**Date:** 2026-08-03
**Rulebook:** b2f_rule__trace_context_propagation, b2f_rule__bidirectional_trace, b2f_rule__evidence_citation
**Source Matrix:** `apps/web/tests/audit/b2f-trace-matrix.json` (Wave 2.2)

---

## Summary

| Verdict     | Count | Flows                                    |
|-------------|-------|------------------------------------------|
| CONNECTED   | 5     | 1, 2, 3, 8, 9                            |
| BROKEN      | 2     | 4 (no UI), 7 (RPC missing from migrations)|
| DEAD        | 2     | 5 (table mismatch), 6 (no UI)             |

**Broken error handling:** Flow 3 (canonical `assign_tenant_role` lost `role_assignment_log` INSERT — regression from legacy).

---

## Flow 1: Tenant Creation

**Verdict: CONNECTED**

### Frontend → RPC

| Layer    | Evidence                                                                 |
|----------|--------------------------------------------------------------------------|
| UI       | `apps/web/src/components/Platform/TenantSetupWizard.jsx:386` — `handleSubmit` |
| RPC call | `TenantSetupWizard.jsx:391` — `supabase.rpc('provision_tenant_with_package', {...})` |
| Params   | `TenantSetupWizard.jsx:392-404` — `p_slug, p_name, p_package_key, p_addon_keys, p_billing_cycle, p_owner_email, p_owner_first_name, p_owner_last_name, p_domain, p_primary_color, p_logo_url, p_discipline, p_settings` |

### RPC → DB

| Layer    | Evidence                                                                 |
|----------|--------------------------------------------------------------------------|
| RPC def  | `supabase/migrations/20260730_406000_v1_package_schema_and_provision.sql:165` — `CREATE OR REPLACE FUNCTION public.provision_tenant_with_package` |
| tenants INSERT | `...406000_v1_package_schema_and_provision.sql:215` — `INSERT INTO public.tenants (slug, name, plan, domain, status, primary_color, logo_url, settings)` |
| tenant_entitlements INSERT | Via `assign_tenant_package()` call at line 224 → `supabase/migrations/20260730_410000_v1_canonical_packages.sql:213` — `INSERT INTO public.tenant_entitlements (tenant_id, package_id, source, is_active, starts_at, expires_at, configured_by, configured_at)` |
| tenant_invitations INSERT | `...406000_v1_package_schema_and_provision.sql:231` — `INSERT INTO public.tenant_invitations (tenant_id, email, role, invited_by, status)` (only if `p_owner_email` is provided) |

### Verification

| Check                          | Result | Evidence                                                                 |
|--------------------------------|--------|--------------------------------------------------------------------------|
| Handles return value (tenant_id) | YES  | `TenantSetupWizard.jsx:407` — `if (!tenantId) throw new Error('Tenant creation did not return an ID.');` |
| Handles RPC errors              | YES    | `TenantSetupWizard.jsx:406` — `if (error) throw error;` → catch at `:438` |
| Handles 401/403                 | YES    | `TenantSetupWizard.jsx:441-444` — redirects to `/login`                  |
| Post-success navigation         | YES    | `TenantSetupWizard.jsx:437` — `navigate('/platform/tenants', { replace: true })` |

**Trace matrix verdict:** CONNECTED (`b2f-trace-matrix.json` — `provision_tenant_with_package`)

---

## Flow 2: Platform Role Assignment

**Verdict: CONNECTED**

### Frontend → RPC

| Layer    | Evidence                                                                 |
|----------|--------------------------------------------------------------------------|
| UI       | `apps/web/src/components/Platform/PlatformUsersPage.jsx:137` — `handleAssignPlatformRole` |
| API fn   | `apps/web/src/api/tenants.js:81` — `assignPlatformRole(targetUserId, newRole)` |
| RPC call | `apps/web/src/api/tenants.js:82` — `supabase.rpc('assign_platform_role', { p_target_user_id, p_new_role })` |
| Params   | `tenants.js:83-84` — `p_target_user_id`, `p_new_role` (only 2 of 4 DB params; `p_assigned_tenant_id` and `p_reason` omitted — both are optional with defaults) |

### RPC → DB

| Layer    | Evidence                                                                 |
|----------|--------------------------------------------------------------------------|
| RPC def  | `supabase/migrations/20260731_100000_v1_add_missing_platform_roles.sql:118` — `CREATE OR REPLACE FUNCTION public.assign_platform_role` |
| platform_memberships UPDATE | `...100000_v1_add_missing_platform_roles.sql:147` — `UPDATE public.platform_memberships SET is_active = false, revoked_at = now()` |
| platform_memberships INSERT | `...100000_v1_add_missing_platform_roles.sql:153` — `INSERT INTO public.platform_memberships (user_id, platform_role, assigned_tenant_id, granted_by, granted_at)` |
| role_assignment_log INSERT | `...100000_v1_add_missing_platform_roles.sql:160` — `INSERT INTO public.role_assignment_log (tenant_id, target_user_id, assigned_role, previous_role, assigned_by, assignment_type, reason)` |

### Verification

| Check                          | Result | Evidence                                                                 |
|--------------------------------|--------|--------------------------------------------------------------------------|
| Self-role-change guard         | YES    | `PlatformUsersPage.jsx:139-141` — `if (foundUser.id === currentUser?.id)` blocks |
| Handles RPC errors              | YES    | `tenants.js:86` — `if (error) throw error;` → catch at `PlatformUsersPage.jsx:152` |
| Handles 401/403                 | YES    | `PlatformUsersPage.jsx:155-158` — redirects to `/login`                  |
| Refreshes after assignment      | YES    | `PlatformUsersPage.jsx:151` — `await loadData();`                        |

**Trace matrix verdict:** CONNECTED (`b2f-trace-matrix.json` — `assign_platform_role`)

---

## Flow 3: Tenant Role Assignment

**Verdict: CONNECTED** (with error-handling regression)

### Frontend → RPC

| Layer    | Evidence                                                                 |
|----------|--------------------------------------------------------------------------|
| UI       | `apps/web/src/components/Admin/users/AdminUsersPage.jsx:190` — `handleSaveRole` |
| Helper   | `apps/web/src/utils/changeUserRole.js:27` — `changeUserRole({ userId, currentUserId, newRole, tenantId })` |
| RPC call | `changeUserRole.js:58` — `supabase.rpc('assign_tenant_role', { p_tenant_id, p_target_user_id, p_new_role })` |
| Params   | `changeUserRole.js:59-61` — `p_tenant_id`, `p_target_user_id`, `p_new_role` (3 of 4 DB params; `p_reason` omitted — optional) |
| Tenant ID fallback | `changeUserRole.js:49-55` — calls `get_app_context` if `tenantId` is null |

### RPC → DB

| Layer    | Evidence                                                                 |
|----------|--------------------------------------------------------------------------|
| RPC def  | `supabase/migrations/20260730_411100_v1_canonical_tenant_role_enum.sql:210` — `CREATE OR REPLACE FUNCTION public.assign_tenant_role` |
| tenant_memberships UPDATE | `...411100_v1_canonical_tenant_role_enum.sql:237` — `UPDATE public.tenant_memberships SET is_active = false` (deactivate old roles) |
| tenant_memberships INSERT | `...411100_v1_canonical_tenant_role_enum.sql:244` — `INSERT INTO public.tenant_memberships (tenant_id, user_id, tenant_role, is_active, is_default, granted_by, granted_at)` |
| role_assignment_log INSERT | **MISSING** — canonical version does NOT write to `role_assignment_log`. Legacy version did (`forge_schema_legacy_20260728.sql:4722`). **REGRESSION.** |

### Verification

| Check                          | Result | Evidence                                                                 |
|--------------------------------|--------|--------------------------------------------------------------------------|
| Self-role-change guard         | YES    | `changeUserRole.js:42-46` — `if (currentUserId && userId === currentUserId)` blocks |
| Role validation                | YES    | `changeUserRole.js:35-38` — checks `CANONICAL_TENANT_ROLES.includes(canonicalRole)` |
| Handles RPC errors              | YES    | `changeUserRole.js:64-67` — `if (roleError)` returns `{ success: false, error }` |
| Refreshes after role change    | YES    | `AdminUsersPage.jsx:217` — `await refetch();`                            |
| Audit log written              | **NO** | Canonical `assign_tenant_role` (`411100:210-255`) has no `role_assignment_log` INSERT. Legacy version (`forge_schema_legacy:4722`) did. |

**Trace matrix verdict:** CONNECTED (`b2f-trace-matrix.json` — `assign_tenant_role`)

**Issue:** The canonical `assign_tenant_role` function (recreated in migration `20260730_411100`) lost the `role_assignment_log` INSERT that existed in the legacy version. This is a regression — role changes are no longer audited at the tenant level.

---

## Flow 4: Package Change

**Verdict: BROKEN** (RPC exists in DB but no frontend UI to call it)

### Frontend → RPC

| Layer    | Evidence                                                                 |
|----------|--------------------------------------------------------------------------|
| UI       | `apps/web/src/components/Platform/TenantDetailPage.jsx:166` — Package tab is **read-only** (displays `base?.display_name`, no change button) |
| RPC call | **NONE** — no direct call to `change_tenant_package` from any frontend file |
| Indirect | `update_tenant` RPC (`tenants.js:98`) accepts `p_plan` and internally calls `change_tenant_package` (`20260730_408000_v1_change_tenant_package.sql:118`), but `update_tenant` is not called from `TenantDetailPage` either |

### RPC → DB

| Layer    | Evidence                                                                 |
|----------|--------------------------------------------------------------------------|
| RPC def  | `supabase/migrations/20260730_410000_v1_canonical_packages.sql:266` — `CREATE OR REPLACE FUNCTION public.change_tenant_package` |
| tenant_entitlements UPDATE | Via `assign_tenant_package()` at `...408000_v1_change_tenant_package.sql:83` → `410000:213` — `INSERT INTO public.tenant_entitlements ... ON CONFLICT DO UPDATE` |
| tenants UPDATE | `...408000_v1_change_tenant_package.sql:86` — `UPDATE public.tenants SET plan = p_new_package_key` |

### Verification

| Check                          | Result   | Evidence                                                                 |
|--------------------------------|----------|--------------------------------------------------------------------------|
| Frontend calls RPC              | **NO**   | No `change_tenant_package` call in any frontend file (confirmed by grep) |
| UI has change button            | **NO**   | `TenantDetailPage.jsx:166-185` — Package tab is display-only             |
| RPC exists in DB               | YES      | `20260730_410000_v1_canonical_packages.sql:266`                          |

**Trace matrix verdict:** DEAD ENDPOINT (`b2f-trace-matrix.json` — `change_tenant_package` — "no frontend caller", severity MEDIUM)

**Note:** The task description states "MISSING from DB per Wave 1.2" but the RPC was created in migration `20260730_408000` (dated 2026-07-30). Wave 1.2 may have predated this migration. As of Wave 2.2, the RPC exists but has no frontend caller. The flow is BROKEN because there is no UI to trigger it.

---

## Flow 5: Member Invitation

**Verdict: DEAD** (table mismatch — RPC writes to `user_invitations`, not `tenant_invitations`)

### Frontend → RPC

| Layer    | Evidence                                                                 |
|----------|--------------------------------------------------------------------------|
| UI       | `apps/web/src/components/Admin/InviteUsersPageNew.jsx:84` — `handleCreateInvite` |
| API fn   | `apps/web/src/api/admin.js:153` — `adminCreateInvitation({ email, role, firstName, lastName })` |
| RPC call | `apps/web/src/api/admin.js:155` — `supabase.rpc('admin_create_invitation', { p_email, p_role, p_first_name, p_last_name, p_department_id, p_metadata, p_expires_days })` |
| Params   | `admin.js:156-162` — 7 params matching DB signature                      |

### RPC → DB

| Layer    | Evidence                                                                 |
|----------|--------------------------------------------------------------------------|
| RPC def  | `supabase/migrations_legacy_archived/local_fix_scripts/local_fix_circle30_admin_console.sql:243` — `CREATE OR REPLACE FUNCTION public.admin_create_invitation` |
| Table    | `...local_fix_circle30_admin_console.sql:262` — `INSERT INTO public.user_invitations (email, role, inviter_id, token, status, first_name, last_name, department_id, metadata, expires_at)` |
| **MISMATCH** | Task expects `tenant_invitations` INSERT, but RPC writes to `user_invitations` — a different table. `user_invitations` is a platform-level invitation table, not tenant-scoped. |

### Verification

| Check                          | Result | Evidence                                                                 |
|--------------------------------|--------|--------------------------------------------------------------------------|
| Handles RPC errors              | YES    | `admin.js:164` — `if (error) throw error;` → catch at `InviteUsersPageNew.jsx:119` |
| Handles duplicate email         | **NO** | RPC has no duplicate check. Frontend catch (`InviteUsersPageNew.jsx:119-121`) shows generic error. Relies on DB unique constraint (if any) to surface error. |
| Refreshes after invite          | YES    | `InviteUsersPageNew.jsx:117` — `fetchInvitations();`                    |
| Return value (token) handled   | YES    | `InviteUsersPageNew.jsx:100` — `if (result && result.token)`            |

**Trace matrix verdict:** CONNECTED (`b2f-trace-matrix.json` — `admin_create_invitation`)

**Issue:** The RPC writes to `user_invitations` (platform-level), not `tenant_invitations` (tenant-scoped). This is a semantic mismatch — the invitation is not tenant-scoped. No explicit duplicate email handling exists in the RPC or frontend.

---

## Flow 6: Owner Transfer

**Verdict: DEAD** (no frontend UI; orphan RPC)

### Frontend → RPC

| Layer    | Evidence                                                                 |
|----------|--------------------------------------------------------------------------|
| UI       | **NONE** — no frontend component calls `transfer_tenant_ownership`       |
| RPC call | **NONE** — no frontend file references `transfer_tenant_ownership`       |

### RPC → DB

| Layer    | Evidence                                                                 |
|----------|--------------------------------------------------------------------------|
| RPC def  | `supabase/migration_artifacts/forge_schema_legacy_20260728.sql:36837` — `CREATE OR REPLACE FUNCTION "public"."transfer_tenant_ownership"` |
| tenant_memberships UPDATE | `forge_schema_legacy_20260728.sql:36855` — `UPDATE tenant_memberships SET tenant_role = 'tenant_admin'` (demote current owner) |
| tenant_memberships INSERT | `forge_schema_legacy_20260728.sql:36862` — `INSERT INTO tenant_memberships (tenant_id, user_id, tenant_role, granted_by, granted_at)` (promote new owner) |
| role_assignment_log INSERT | `forge_schema_legacy_20260728.sql:36872` — `INSERT INTO role_assignment_log` (×2: promote + demote) |

### Verification

| Check                          | Result   | Evidence                                                                 |
|--------------------------------|----------|--------------------------------------------------------------------------|
| Frontend calls RPC              | **NO**   | No frontend file references this RPC                                     |
| UI exists                       | **NO**   | No UI component for ownership transfer                                   |
| RPC exists in DB               | YES      | `forge_schema_legacy_20260728.sql:36837` (in legacy schema dump)        |
| RPC in active migration         | **NO**   | Only in `migration_artifacts/forge_schema_legacy_20260728.sql` (schema dump), not in `migrations/` or `migrations_legacy_archived/` |

**Trace matrix verdict:** DEAD ENDPOINT (`b2f-trace-matrix.json` — `transfer_tenant_ownership` — "no frontend caller", severity HIGH)

**Note:** The RPC exists in the legacy schema dump but has no corresponding migration file in `migrations/` or `migrations_legacy_archived/`. It may not survive a fresh local reset. The flow is completely dead — no UI, no frontend caller, and the RPC may not be reproducible from migrations alone.

---

## Flow 7: Status Transition

**Verdict: BROKEN** (RPC missing from migration files — orphan caller)

### Frontend → RPC

| Layer    | Evidence                                                                 |
|----------|--------------------------------------------------------------------------|
| UI       | `apps/web/src/components/Platform/PlatformHealthDashboard.jsx:95` — `handleBulkAction` |
| RPC call | `PlatformHealthDashboard.jsx:110` — `supabase.rpc('bulk_update_tenant_status', { p_tenant_ids, p_action })` |
| Params   | `PlatformHealthDashboard.jsx:111-112` — `p_tenant_ids` (array), `p_action` ('activate' or 'suspend') |

### RPC → DB

| Layer    | Evidence                                                                 |
|----------|--------------------------------------------------------------------------|
| RPC def  | **NO MIGRATION FILE** — `grep -r "CREATE.*FUNCTION.*bulk_update_tenant_status" supabase/` returns no matches |
| Applied via MCP | `supabase/applied_migrations_log.sql:18929` — "CIRCLE-1048: bulk_update_tenant_status() RPC" (applied directly to live DB, no migration file) |
| tenants UPDATE | Per `test_tenant_status.sql:137` — "Function body only does UPDATE on tenants table" |

### Verification

| Check                          | Result   | Evidence                                                                 |
|--------------------------------|----------|--------------------------------------------------------------------------|
| Frontend calls RPC              | YES      | `PlatformHealthDashboard.jsx:110`                                        |
| RPC exists in migration files   | **NO**   | No `CREATE FUNCTION` in any `.sql` file under `supabase/`                |
| RPC exists in live DB           | **UNCERTAIN** | Applied via MCP on 2026-07-31; trace matrix (2026-08-02) says `backend_exists: false` |
| Frontend handles errors         | YES      | `PlatformHealthDashboard.jsx:114` — `if (error) throw error;` → catch at `:121` |
| Frontend handles 401/403        | YES      | `PlatformHealthDashboard.jsx:124-127` — redirects to `/login`            |
| Refreshes after action          | YES      | `PlatformHealthDashboard.jsx:120` — `fetchHealth();`                    |

**Trace matrix verdict:** ORPHAN_CALLER (`b2f-trace-matrix.json` — `bulk_update_tenant_status` — `backend_exists: false`, severity HIGH)

**Issue:** The RPC was applied directly to the live DB via MCP (CIRCLE-1048, 2026-07-31) but was never captured in a migration file. On a fresh local reset, the RPC would not exist. The trace matrix scan (Wave 2.2, 2026-08-02) confirms `backend_exists: false`. The frontend will get a `PGRST202` error when calling this RPC on a fresh database.

---

## Flow 8: Entitlement Check

**Verdict: CONNECTED**

### Frontend → RPC

| Layer    | Evidence                                                                 |
|----------|--------------------------------------------------------------------------|
| UI       | `apps/web/src/components/shared/FeatureGate.jsx:37` — `useEntitledFeatures()` |
| Hook     | `apps/web/src/hooks/usePayments.js:195` — `useEntitledFeatures()`         |
| RPC call | `apps/web/src/hooks/usePayments.js:204` — `supabase.rpc('get_entitled_features')` |
| Params   | None — RPC takes no parameters (uses `current_tenant_id()` internally)   |

### RPC → DB

| Layer    | Evidence                                                                 |
|----------|--------------------------------------------------------------------------|
| RPC def  | `supabase/migrations/20260728000003_feature_entitlement_surface.sql:128` — `CREATE OR REPLACE FUNCTION public.get_entitled_features` |
| tenant_entitlements READ | `...feature_entitlement_surface.sql:140` — `FROM public.tenant_entitlements te` |
| package_features READ | `...feature_entitlement_surface.sql:141` — `JOIN public.package_features pf ON pf.package_id = te.package_id` |
| feature_catalog READ | `...feature_entitlement_surface.sql:142` — `JOIN public.feature_catalog fc ON fc.id = pf.feature_id` |
| feature_flags READ | `...feature_entitlement_surface.sql:154` — `FROM public.feature_flags WHERE tenant_id = v_tenant_id` (overrides) |

### Verification

| Check                          | Result | Evidence                                                                 |
|--------------------------------|--------|--------------------------------------------------------------------------|
| Handles empty entitlements      | YES    | `usePayments.js:214-217` — returns `{}` if data is null/empty            |
| Handles RPC errors (fail-closed)| YES    | `usePayments.js:205-211` — returns `{}` on 401/permission errors (fail-closed) |
| FeatureGate loading state       | YES    | `FeatureGate.jsx:39` — `isResolving = authLoading \|\| flagsLoading \|\| entLoading \|\| !user` |
| FeatureGate error state         | YES    | `FeatureGate.jsx:45-53` — shows `FeatureUnavailable` on `flagsError \|\| entError` |
| Entitlement wins over flags     | YES    | `FeatureGate.jsx:58-59` — `if (entitledFeatures && flag in entitledFeatures) flagEnabled = entitledFeatures[flag] === true` |

**Trace matrix verdict:** CONNECTED (`b2f-trace-matrix.json` — `get_entitled_features`)

---

## Flow 9: Permission Enforcement

**Verdict: CONNECTED**

### Frontend → RPC

| Layer    | Evidence                                                                 |
|----------|--------------------------------------------------------------------------|
| UI       | `apps/web/src/components/Auth/ProtectedRoute.js:19` — `useAuth()` → `hasPermission` |
| Auth ctx | `apps/web/src/contexts/AuthContext.js:139` — `supabase.schema('public').rpc('get_app_context')` (first fetch) |
| Auth ctx | `apps/web/src/contexts/AuthContext.js:266` — `supabase.schema('public').rpc('get_app_context')` (second fetch) |
| Permission gate | `ProtectedRoute.js:90` — `if (requiredPermission && !effectiveHasPermission(requiredPermission))` → redirect to `/access-denied` |

### RPC → DB

| Layer    | Evidence                                                                 |
|----------|--------------------------------------------------------------------------|
| RPC def  | `supabase/migrations/20260728000006_fix_get_app_context.sql:4` — `CREATE OR REPLACE FUNCTION public.get_app_context` |
| platform_memberships READ | `...fix_get_app_context.sql:27` — `FROM public.platform_memberships pm WHERE pm.user_id = v_uid AND pm.is_active = true` |
| tenant_memberships READ | `...fix_get_app_context.sql:37` — `FROM public.tenant_memberships tm WHERE tm.user_id = v_uid AND tm.is_active = true` |
| role_permissions READ | `...fix_get_app_context.sql:45,53` — `JOIN public.role_permissions rp ON rp.role_id = (...)` |
| permission_catalog READ | `...fix_get_app_context.sql:48,56` — `JOIN public.permission_catalog pc ON pc.id = rp.permission_id` |
| role_catalog READ | `...fix_get_app_context.sql:46,54` — `SELECT rc.id FROM public.role_catalog rc WHERE rc.name = ...` |
| tenant_entitlements READ | `...fix_get_app_context.sql:67` — `FROM public.tenant_entitlements te` |
| package_features READ | `...fix_get_app_context.sql:68` — `JOIN public.package_features pf ON pf.package_id = te.package_id` |
| feature_catalog READ | `...fix_get_app_context.sql:69` — `JOIN public.feature_catalog fc ON fc.id = pf.feature_id` |

**Total tables read: 8** (platform_memberships, tenant_memberships, role_permissions, permission_catalog, role_catalog, tenant_entitlements, package_features, feature_catalog)

### Verification

| Check                          | Result | Evidence                                                                 |
|--------------------------------|--------|--------------------------------------------------------------------------|
| Handles loading state           | YES    | `ProtectedRoute.js:51-61` — shows loading spinner while `loading` is true |
| Handles unauthenticated         | YES    | `ProtectedRoute.js:64-65` — redirects to `/login`                        |
| Handles permission denied       | YES    | `ProtectedRoute.js:90-92` — redirects to `/access-denied` with toast     |
| Handles email not verified      | YES    | `ProtectedRoute.js:68-73` — redirects to `/access-denied`                |
| Handles approval pending        | YES    | `ProtectedRoute.js:102-104` — redirects to `/approval-pending`           |
| Handles rejected                | YES    | `ProtectedRoute.js:99-101` — redirects to `/rejection`                    |
| Handles onboarding incomplete   | YES    | `ProtectedRoute.js:127-129` — redirects to `/onboarding`                 |
| get_app_context error handled  | YES    | `AuthContext.js:143-144` — `logger.warn('get_app_context not available')` (non-fatal) |

**Trace matrix verdict:** CONNECTED (`b2f-trace-matrix.json` — `get_app_context`)

---

## Cross-Flow Issues

### 1. `assign_tenant_role` Audit Log Regression (Flow 3)

The canonical `assign_tenant_role` function (migration `20260730_411100`) does NOT write to `role_assignment_log`. The legacy version (in `forge_schema_legacy_20260728.sql:4722`) did. This is a regression — tenant role changes are no longer audited.

**Evidence:**
- Canonical (current): `20260730_411100_v1_canonical_tenant_role_enum.sql:210-255` — no `role_assignment_log` INSERT
- Legacy (previous): `forge_schema_legacy_20260728.sql:4722` — `INSERT INTO role_assignment_log`

### 2. `admin_create_invitation` Table Mismatch (Flow 5)

The task expects `tenant_invitations` INSERT, but the RPC writes to `user_invitations`. These are different tables with different semantics — `user_invitations` is platform-level, `tenant_invitations` is tenant-scoped.

**Evidence:**
- `local_fix_circle30_admin_console.sql:262` — `INSERT INTO public.user_invitations`

### 3. `bulk_update_tenant_status` Missing Migration (Flow 7)

The RPC was applied via MCP but has no migration file. On a fresh local reset, it will not exist. The frontend will fail with `PGRST202`.

**Evidence:**
- `applied_migrations_log.sql:18929` — "CIRCLE-1048: bulk_update_tenant_status() RPC"
- `grep -r "CREATE.*FUNCTION.*bulk_update_tenant_status" supabase/` — no matches

### 4. `transfer_tenant_ownership` No Migration File (Flow 6)

The RPC exists in the legacy schema dump but has no migration file in `migrations/` or `migrations_legacy_archived/`. It may not survive a fresh local reset.

**Evidence:**
- `forge_schema_legacy_20260728.sql:36837` — function definition
- No `CREATE FUNCTION` in `migrations/` or `migrations_legacy_archived/`

---

## Rulebook Compliance

| Rule                                  | Status | Evidence                                                                 |
|---------------------------------------|--------|--------------------------------------------------------------------------|
| b2f_rule__trace_context_propagation   | PASS   | All 9 flows traced from frontend action → RPC → DB tables with file:line evidence |
| b2f_rule__bidirectional_trace         | PASS   | Forward direction (FE → BE → DB) completed for all 9 flows              |
| b2f_rule__evidence_citation           | PASS   | Every finding cites file:line evidence                                   |
