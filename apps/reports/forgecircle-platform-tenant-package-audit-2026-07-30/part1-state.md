# ForgeCircle Platform / Tenant / Package / Template Audit — Part 1: Current State

**Date:** 30 July 2026
**Scope:** templates, tenants, packages, onboarding, platform dashboard, platform settings, package builder, platform users
**Method:** manual discovery after parallel subagent rate-limit; DB queries, code inspection, build run
**Verification:** `db_health_check.sql` 24/24 PASS (after `SET db_health.target_schema = 'public';`); `pnpm build` PASS for `apps/web` and `apps/landing`

---

## 1. Executive Summary

The platform/tenant/package surface is **partially built and partially wired**.

- Foundation is canonical and healthy: roles, RLS, package/entitlement tables, and tenant-provisioning RPCs are in place.
- The UI routes and components for the requested features exist and the production build succeeds.
- Several backend RPCs and `packages` table columns that the UI expects are **missing**, which means runtime failures for package builder, platform dashboard, tenant list/detail, and package editing.

This report covers the proven in-place state. Part 2 lists the gaps, and Part 3 is the prioritized fix plan.

---

## 2. DB Health Baseline

`supabase/scripts/db_health_check.sql` was run against the local public schema:

```text
24/24 checks PASS
```

Key checks that are green:

- `auth_rls_initplan` = 0
- `rls_enabled_no_policy` = 0
- `for_all_missing_using` = 0
- `is_admin_like_uses_canonical_perms` = 1
- `legacy_profile_authz_columns` = 0
- `generic_membership_role_column` = 0
- `get_app_context_uses_entitlements` = 1
- `can_access_feature_uses_canonical` = 1
- `legacy_role_functions_exist` = 0

This means the RLS, auth, and canonical entitlement pipeline are structurally sound.

---

## 3. Canonical Roles and Memberships

### 3.1 `tenant_role_enum`

```sql
SELECT n.nspname, t.typname, array_agg(e.enumlabel ORDER BY e.enumsortorder)
FROM pg_type t
JOIN pg_enum e ON t.oid = e.enumtypid
JOIN pg_namespace n ON t.typnamespace = n.oid
WHERE t.typname = 'tenant_role_enum'
GROUP BY n.nspname, t.typname;
```

Result:

```text
public | tenant_role_enum | {institute_owner,tenant_admin,admin,placement_officer,student,alumni,employer}
```

The `tenant_memberships` table enforces this with a CHECK constraint and a unique index on `(tenant_id, user_id, tenant_role)`.

### 3.2 `platform_role_enum`

```text
public | platform_role_enum | {platform_owner,platform_admin,implementation_officer}
```

### 3.3 Frontend role labels

`apps/web/src/utils/roleLabels.js` maps the 7 tenant roles correctly.

`TENANT_ROLE_OPTIONS` in `PlatformUsersPage.jsx` uses `TENANT_ROLES` from `roleLabels.js`, so tenant role assignment is canonical.

---

## 4. Packages and Feature Catalog

### 4.1 `packages` table

```sql
SELECT id, package_key, display_name, package_type, tier_order, is_active
FROM packages ORDER BY package_key;
```

```text
id                  | package_key    | display_name    | package_type | tier_order | is_active
--------------------|----------------|-----------------|--------------|------------|------------
bfe039f4-...        | accreditation  | Accreditation   | addon        | 2          | t
7286af06-...        | alumni_connect | Alumni Connect  | base         | 10         | t
d31ea66b-...        | alumni_giving  | Alumni Giving   | addon        | 1          | t
d529ce92-...        | complete_campus| Complete Campus | base         | 30         | t
5e200a12-...        | default        | Default         | base         | 100        | t
00bfe637-...        | languages      | Languages       | addon        | 3          | t
db2b8dbf-...        | placements     | Placements      | base         | 20         | t
```

### 4.2 `feature_catalog` count

```text
feature_catalog_count = 40
```

### 4.3 `package_features` mapping counts

```text
package_key    | feature_count
---------------|---------------
alumni_giving  | 4
default        | 39
accreditation  | 6
alumni_connect | 23
placements     | 29
languages      | 1
complete_campus| 40
```

The 7 packages match the Confluence 3 packages + 4 add-ons structure. Feature mapping is populated.

### 4.4 Package entitlement functions

The following functions exist and are used by tenant provisioning:

- `assign_tenant_package`
- `provision_tenant_with_package`
- `assign_tenant_entitlement`
- `can_access_feature`
- `get_app_context`
- `get_entitled_features` (referenced by `getEntitledFeatures` in `apps/web/src/utils/supabase.js`)

`assign_tenant_package` correctly enforces:

- `monthly` / `annual` billing cycle
- base package only
- Complete Campus auto-bundles all active add-ons
- Alumni Giving only with Alumni Connect or Complete Campus
- Accreditation only with Placements or Complete Campus

---

## 5. Template System

### 5.1 Tables

- `template_packs` — 6 rows
- `tenant_template_packs` — 4 rows
- `template_pack_items`
- `module_templates`
- `profile_field_templates`
- `tenant_module_overrides`
- `tenant_profile_fields`

### 5.2 `apply_template_pack` function

`public.apply_template_pack(p_tenant_id uuid, p_discipline text)` is implemented and does the following:

1. Picks the published pack for the discipline, falling back to `generic`.
2. Records the applied pack in `tenant_template_packs`.
3. Clears previous tenant module overrides and profile fields.
4. Copies module templates into `tenant_module_overrides`.
5. Copies profile field templates into `tenant_profile_fields`.
6. Persists `settings.discipline` on the tenant.

### 5.3 Template application is wired into tenant provisioning

`provision_tenant_with_package` calls:

```sql
PERFORM public.assign_tenant_package(...);
PERFORM public.apply_template_pack(v_tenant_id, p_discipline);
```

So new tenants created through the wizard get their package, entitlements, and discipline template applied atomically.

### 5.4 Template service

`apps/web/src/services/templateService.js` queries the template tables:

- `getPublishedTemplatePacks()` → `template_packs`
- `getProfileFieldTemplates(discipline)` → `profile_field_templates`
- `getModuleTemplates(discipline)` → `module_templates`
- `getDisciplines()` → `disciplines`

### 5.5 Institution setup page

`apps/web/src/pages/InstitutionSetupPage.jsx` is a 3-step self-serve flow:

1. Choose discipline template
2. Brand the portal (name, domain, colors, logo)
3. Invite team members

It calls `update_institution_branding` and `create_tenant_invitation` RPCs, both of which exist.

---

## 6. Tenant Setup Wizard

### 6.1 Route and UI

`apps/web/src/components/Platform/TenantSetupWizard.jsx` is a 4-step wizard:

1. Institution details
2. Package selection (base + add-ons)
3. Owner invite
4. Review and create

Route is in `apps/web/src/routes/AdminRoutes.jsx`:

```jsx
<Route path="/platform/tenants/new" element={...<TenantSetupWizard />...} />
```

### 6.2 Backend call

The wizard calls `supabase.rpc('provision_tenant_with_package', {...})`. That RPC exists, creates the tenant, assigns the package and add-ons, applies the template pack, and creates the owner invitation.

---

## 7. Platform Users / Tenants UI

### 7.1 Components and routes

- `PlatformUsersPage.jsx` — `/platform/users`
- `TenantListPage.jsx` — `/platform/tenants`
- `TenantDetailPage.jsx` — `/platform/tenants/:id`

All three are registered in `AdminRoutes.jsx`.

### 7.2 Platform users page

`PlatformUsersPage` uses `getAdminUsers` and `searchAdminUserByEmail` from `apps/web/src/api/admin.js`, which query the `profiles_with_roles` view. It also uses:

- `getTenants` (table query)
- `getTenantMembershipsForUserIds` (table query)
- `assignPlatformRole` (RPC `assign_platform_role`, exists)
- `addTenantMember` (RPC `add_tenant_member`, exists)
- `removeTenantMember` (RPC `remove_tenant_member`, exists)

So the user-management actions are backed by real functions.

---

## 8. Package Builder and Platform Packages UI

### 8.1 Components and routes

- `PackageBuilder.jsx` — `/admin/package-builder`
- `PlatformPackagesPage.jsx` — `/platform/packages`
- `PackageEditorModal.jsx` (used by PlatformPackagesPage)

Both are present and build.

### 8.2 Feature catalog loading

Both pages call `getFeatureCatalog()` from `apps/web/src/utils/supabase.js`, which selects from `feature_catalog` with nested `feature_dependencies` and `feature_role_permissions`. This query is valid and the data is present.

---

## 9. Build Verification

`pnpm build` from the repo root:

```text
@forgecircle/web:build     ✓ built in 40.63s
@forgecircle/landing:build ✓ Compiled / generated successfully
Tasks: 2 successful, 2 total
```

The only warning is a Vite chunking warning for `SupportTicketForm.js` (not in scope).

---

## 10. What Is Genuinely In Place

| Capability | Evidence | Status |
|---|---|---|
| Canonical 7 tenant roles | `tenant_role_enum` + `tenant_memberships` CHECK | In place |
| Canonical 3 platform roles | `platform_role_enum` | In place |
| 7 packages + 40 feature catalog | `packages`, `feature_catalog`, `package_features` | In place |
| Package entitlement logic | `assign_tenant_package`, `can_access_feature` | In place |
| Tenant provisioning wizard | `TenantSetupWizard.jsx` + `provision_tenant_with_package` | In place |
| Template pack engine | `apply_template_pack` + tables | In place |
| Platform users page actions | `assign_platform_role`, `add_tenant_member`, `remove_tenant_member` | In place |
| RLS / auth health | `db_health_check.sql` 24/24 PASS | In place |
| Production build | `pnpm build` PASS | In place |

---

## 11. Files Referenced

- `apps/web/src/components/Platform/PlatformDashboard.jsx`
- `apps/web/src/components/Platform/PlatformPackagesPage.jsx`
- `apps/web/src/components/Platform/TenantSetupWizard.jsx`
- `apps/web/src/components/Platform/TenantListPage.jsx`
- `apps/web/src/components/Platform/TenantDetailPage.jsx`
- `apps/web/src/components/Platform/PlatformUsersPage.jsx`
- `apps/web/src/components/Admin/PackageBuilder.jsx`
- `apps/web/src/components/Admin/AdminSettings.js`
- `apps/web/src/services/templateService.js`
- `apps/web/src/pages/InstitutionSetupPage.jsx`
- `apps/web/src/utils/roleLabels.js`
- `apps/web/src/utils/supabase.js`
- `apps/web/src/api/tenants.js`
- `apps/web/src/api/admin.js`
- `apps/web/src/routes/AdminRoutes.jsx`
- `supabase/scripts/db_health_check.sql`
