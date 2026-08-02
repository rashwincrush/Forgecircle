# ForgeCircle Platform / Tenant / Package / Template Audit — Part 2: Gaps and Risks

**Date:** 30 July 2026
**Scope:** same as Part 1

---

## 1. Summary of Gaps

| # | Gap | Severity | Why |
|---|-----|----------|-----|
| G1 | `packages` table missing `price_monthly_cents`, `price_annual_cents`, `currency`, `is_custom`, `metadata` | P0 | UI and `getTenantEntitlements` / `createPackage` / `updatePackage` reference these columns. Package prices are not persisted. |
| G2 | `create_package` and `update_package` RPCs do not exist | P0 | `PackageBuilder` and `PlatformPackagesPage` save actions call missing RPCs. Users cannot create or edit packages. |
| G3 | `packages.package_type` CHECK only allows `base`/`addon`; UI allows `individual`/`legacy` | P1 | `PackageBuilder` `TYPE_LABELS` and `TYPE_COLORS` include `individual` and `legacy`, but the DB check constraint rejects them. |
| G4 | `get_platform_dashboard_summary` RPC missing | P0 | `PlatformDashboard.jsx` calls this RPC. The platform dashboard will fail to load. |
| G5 | `get_tenants_list` and `get_tenant_detail` RPCs missing | P0 | `TenantListPage.jsx` and `TenantDetailPage.jsx` call these RPCs. The tenant list and detail pages will fail. |
| G6 | No `platform_settings` table or global platform settings page | P1 | `platform.settings.manage` permission exists, but there is no `platform_settings` table. `/admin/settings` is tenant-level admin settings (`AdminSettings.js`). |
| G7 | `roleLabels.js` lists 2 invalid platform roles (`customer_success_manager`, `account_manager`) | P1 | `platform_role_enum` only has 3 values. `PlatformUsersPage` will pass invalid values to `assign_platform_role` for those options. |
| G8 | `InstitutionSetupPage` selects a discipline but does not call `apply_template_pack` | P2 | For self-serve institution setup, the discipline template is only stored in `tenant.settings.discipline`. Module/field overrides are not applied. |
| G9 | `packages` `SELECT` RLS policy exposes all active packages to `anon` | P2 | `packages_select` uses `USING (is_active = true)` for `anon, authenticated`. It does not restrict by `tenant_id` or `is_public` (which does not exist). Tenant-specific or draft packages could leak. |
| G10 | `tenant_seat_pools` table missing | P2 | Referenced in `getTenantSeatPools()` and archived billing migrations. Seat enforcement is not available. |

---

## 2. Gap G1 — `packages` Table Missing Pricing and Custom Columns

### Evidence

`\d public.packages`:

```text
Column       | Type
-------------|--------------------------
id           | uuid
package_key  | text
display_name | text
description  | text
is_active    | boolean
created_at   | timestamp with time zone
tenant_id    | uuid
package_type | text
tier_order   | integer
```

The `packages` table does **not** contain:

- `price_monthly_cents`
- `price_annual_cents`
- `currency`
- `is_custom`
- `is_public`
- `is_default`
- `metadata`

### Frontend references

`apps/web/src/utils/supabase.js` `getTenantEntitlements`:

```js
packages (
  package_key,
  display_name,
  description,
  tier_order,
  price_monthly_cents,
  price_annual_cents,
  is_custom,
  metadata
)
```

`apps/web/src/components/Admin/PackageBuilder.jsx`:

```js
const EMPTY_FORM = {
  package_key: '',
  display_name: '',
  description: '',
  tier_order: 1,
  price_monthly_cents: 4900,
  price_annual_cents: 49000,
  currency: 'INR',
  is_active: true,
  is_custom: false,
};
```

`apps/web/src/components/Platform/TenantSetupWizard.jsx`:

```js
{form.billingCycle === 'monthly'
  ? formatCurrency(pkg.price_monthly_cents, pkg.currency)
  : formatCurrency(pkg.price_annual_cents, pkg.currency)}
```

### Impact

- Package cards in `PlatformPackagesPage` show `0` / `Free` for all prices.
- Tenant setup wizard shows `Free` for every package, regardless of actual pricing.
- `getTenantEntitlements` will fail or return `null` for the nested price/custom/metadata fields.

---

## 3. Gap G2 — Missing `create_package` and `update_package` RPCs

### Evidence

Function existence check:

```sql
SELECT p.proname
FROM pg_proc p
JOIN pg_namespace n ON p.pronamespace = n.oid
WHERE n.nspname = 'public'
  AND p.proname IN ('create_package','update_package','get_packages','get_tenants_list','get_tenant_detail','get_platform_dashboard_summary')
ORDER BY 1;
```

Result:

```text
 proname
---------
(0 rows)
```

None of these functions exist.

### Frontend calls

`apps/web/src/utils/supabase.js`:

```js
export async function createPackage(pkg) {
  const { data, error } = await supabase.rpc('create_package', {
    p_package_key: pkg.package_key,
    p_display_name: pkg.display_name,
    ...
    p_price_monthly_cents: pkg.price_monthly_cents ?? 0,
    p_price_annual_cents: pkg.price_annual_cents ?? 0,
    ...
  });
}

export async function updatePackage(packageId, pkg) {
  const { data, error } = await supabase.rpc('update_package', {
    p_package_id: packageId,
    ...
    p_price_monthly_cents: pkg.price_monthly_cents,
    ...
  });
}
```

### Impact

- `PackageBuilder` save fails with `Could not create package.`
- `PlatformPackagesPage` edit/save fails with `Could not save package.`
- No package can be created or modified through the UI.

---

## 4. Gap G3 — Package Type Mismatch

### Evidence

`\d public.packages` CHECK constraint:

```text
"packages_package_type_check" CHECK (package_type = ANY (ARRAY['base'::text, 'addon'::text]))
```

`apps/web/src/components/Admin/PackageBuilder.jsx`:

```js
const TYPE_LABELS = {
  base: 'Base package',
  addon: 'Add-on',
  individual: 'Individual',
  legacy: 'Legacy',
};
```

The package type `<select>` will send `individual` or `legacy` if chosen, but the table check constraint will reject them.

---

## 5. Gap G4 — Platform Dashboard Missing `get_platform_dashboard_summary`

### Evidence

`apps/web/src/api/dashboard.js`:

```js
export async function getPlatformDashboardSummary() {
  const { data, error } = await supabase.rpc('get_platform_dashboard_summary');
  if (error) throw error;
  return data;
}
```

`apps/web/src/components/Platform/PlatformDashboard.jsx`:

```js
const data = await Promise.race([
  getPlatformDashboardSummary(),
  new Promise((_, reject) => setTimeout(() => reject(new Error('timeout')), 10000)),
]);
```

The RPC does not exist. The dashboard will hit the 10-second timeout and show `Failed to load platform dashboard.`

---

## 6. Gap G5 — Tenant List / Detail Missing RPCs

### Evidence

`apps/web/src/components/Platform/TenantListPage.jsx`:

```js
const { data, error } = await supabase.rpc('get_tenants_list', {
  p_query: query || null,
  p_limit: LIMIT,
  p_offset: offset,
});
```

`apps/web/src/components/Platform/TenantDetailPage.jsx`:

```js
const { data: detail, error: rpcError } = await supabase.rpc('get_tenant_detail', { p_tenant_id: id });
```

Both RPCs are missing.

### Workaround available

`apps/web/src/api/tenants.js` already has table-based helpers:

- `getTenants()`
- `getTenantMemberships()`
- `getTenantEntitlements()`

These could replace the missing RPCs, but the page components are not using them.

---

## 7. Gap G6 — No Global Platform Settings

### Evidence

```sql
SELECT table_name
FROM information_schema.tables
WHERE table_schema = 'public'
  AND table_name IN ('platform_settings','platform_roles');
```

Result:

```text
 table_name
-------------
(0 rows)
```

`apps/web/src/components/Admin/AdminSettings.js` is a tenant-level settings panel. It is gated by `tenant.settings.manage` and contains tabs for:

- System administration
- Reports / CSV export
- Data validation tools
- Content approval
- Security check
- Health dashboard
- App settings
- Super admin panel

There is no global `platform_settings` table, no `platform.tenants.manage` settings page, and no global platform configuration surface.

---

## 8. Gap G7 — Invalid Platform Roles in UI

### Evidence

`apps/web/src/utils/roleLabels.js`:

```js
export const PLATFORM_ROLES = [
  'platform_owner',
  'platform_admin',
  'implementation_officer',
  'customer_success_manager',
  'account_manager',
];
```

`apps/web/src/components/Platform/PlatformUsersPage.jsx`:

```js
const PLATFORM_ROLES = [
  { value: 'platform_admin', label: 'Platform Admin' },
  { value: 'platform_owner', label: 'Platform Owner' },
  { value: 'implementation_officer', label: 'Implementation Officer' },
  { value: 'customer_success_manager', label: 'Customer Success Manager' },
  { value: 'account_manager', label: 'Account Manager' },
];
```

But `platform_role_enum` is:

```text
{platform_owner, platform_admin, implementation_officer}
```

`public.assign_platform_role` parameter type is `platform_role_enum`. Selecting `customer_success_manager` or `account_manager` will fail at the RPC boundary.

---

## 8. Gap G8 — Self-Serve Institution Setup Does Not Apply Template Pack

### Evidence

`apps/web/src/pages/InstitutionSetupPage.jsx` step 1 lets the user choose a discipline and preview module/profile fields, but `handleNext` only calls:

```js
await saveBranding();  // RPC update_institution_branding
await sendInvites();   // RPC create_tenant_invitation
```

It never calls `supabase.rpc('apply_template_pack', ...)` or `applyTemplatePack`.

The tenant may have already received a template from `provision_tenant_with_package` if it was created by a platform admin. But for self-serve signups, if the institution later changes its discipline in setup, the module/field overrides are not updated.

### Impact

- Self-serve institutions may see the wrong profile fields and module configuration.
- Changing discipline in setup is cosmetic only.

---

## 9. Gap G9 — `packages` RLS Leaks Active Packages to `anon`

### Evidence

`\d public.packages` policies:

```text
POLICY "packages_platform_write"
  TO authenticated
  USING (has_platform_permission('platform.packages.manage'::text))
  WITH CHECK (has_platform_permission('platform.packages.manage'::text))

POLICY "packages_select" FOR SELECT
  TO anon, authenticated
  USING ((is_active = true))
```

There is no `is_public` column, and the SELECT policy does not restrict by `tenant_id`. Any anonymous or authenticated user can see every active package, including any tenant-specific or future draft package (if `is_active` is true).

### Impact

- Pricing, internal package keys, and tenant-specific packages can leak.
- The policy also does not restrict to `package_type = 'base'` or published packs.

---

## 10. Gap G10 — `tenant_seat_pools` Table Missing

### Evidence

```sql
SELECT table_name
FROM information_schema.tables
WHERE table_schema = 'public' AND table_name = 'tenant_seat_pools';
```

Result:

```text
 table_name
-------------
(0 rows)
```

`apps/web/src/utils/supabase.js`:

```js
export async function getTenantSeatPools() {
  const { data, error } = await supabase
    .from('tenant_seat_pools')
    .select(`...`);
}
```

The table is referenced in archived billing migrations and the frontend, but it is not in the current public schema. Per-student/per-seat billing enforcement is not possible.

---

## 11. Risk Register

| Risk | Likelihood | Impact | Mitigation |
|---|---|---|---|
| Package builder cannot save | High | High | Add `create_package` / `update_package` RPCs and `packages` columns |
| Platform dashboard broken | High | High | Implement `get_platform_dashboard_summary` or switch to table queries |
| Tenant list/detail broken | High | High | Implement RPCs or switch to `api/tenants.js` helpers |
| Platform role assignment fails for 2 options | Medium | Medium | Remove invalid options or extend `platform_role_enum` |
| Package data leaks | Medium | Medium | Tighten `packages_select` RLS and add `is_public` column |
| Self-serve template drift | Medium | Medium | Call `apply_template_pack` in `InstitutionSetupPage` |
| No seat pool enforcement | Medium | Medium | Restore/create `tenant_seat_pools` and billing triggers |

---

## 12. Files Referenced

- `apps/web/src/utils/supabase.js`
- `apps/web/src/components/Admin/PackageBuilder.jsx`
- `apps/web/src/components/Platform/PlatformPackagesPage.jsx`
- `apps/web/src/components/Platform/TenantSetupWizard.jsx`
- `apps/web/src/components/Platform/PlatformDashboard.jsx`
- `apps/web/src/components/Platform/TenantListPage.jsx`
- `apps/web/src/components/Platform/TenantDetailPage.jsx`
- `apps/web/src/components/Platform/PlatformUsersPage.jsx`
- `apps/web/src/components/Admin/AdminSettings.js`
- `apps/web/src/utils/roleLabels.js`
- `apps/web/src/pages/InstitutionSetupPage.jsx`
- `apps/web/src/api/tenants.js`
- `apps/web/src/api/admin.js`
- `apps/web/src/api/dashboard.js`
