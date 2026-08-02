# ForgeCircle Platform / Tenant / Package / Template Audit — Part 3: Prioritized Fix Plan

**Date:** 30 July 2026
**Source:** Part 1 (state) + Part 2 (gaps)
**Approach:** bottom-up fixes; DB schema + RPCs first, then UI, then verification

---

## 1. How to Use This Plan

This is a B2F-traceable, bottom-up plan. Each wave:

1. Makes the DB/schema/RPC layer correct.
2. Verifies with `db_health_check.sql`.
3. Adjusts the UI/API layer to match the canonical DB contract.
4. Verifies with `pnpm build` and a runtime smoke test.

All changes are small, reversible, and scoped to the platform/tenant/package/template surface.

---

## 2. Wave 0 — Schema and RPC Foundation (P0)

### 2.1 Add missing `packages` columns

**Goal:** Make the `packages` table match the UI and `createPackage` / `updatePackage` contracts.

```sql
ALTER TABLE public.packages
ADD COLUMN IF NOT EXISTS price_monthly_cents integer NOT NULL DEFAULT 0,
ADD COLUMN IF NOT EXISTS price_annual_cents integer NOT NULL DEFAULT 0,
ADD COLUMN IF NOT EXISTS currency text NOT NULL DEFAULT 'INR',
ADD COLUMN IF NOT EXISTS is_custom boolean NOT NULL DEFAULT false,
ADD COLUMN IF NOT EXISTS is_public boolean NOT NULL DEFAULT true,
ADD COLUMN IF NOT EXISTS is_default boolean NOT NULL DEFAULT false,
ADD COLUMN IF NOT EXISTS metadata jsonb NOT NULL DEFAULT '{}'::jsonb;
```

Then backfill the 7 existing packages from the Confluence pricing matrix:

```sql
UPDATE public.packages
SET
  price_monthly_cents = CASE
    WHEN package_key = 'alumni_connect' THEN 4900
    WHEN package_key = 'placements' THEN 9900
    WHEN package_key = 'complete_campus' THEN 19900
    WHEN package_key = 'alumni_giving' THEN 2900
    WHEN package_key = 'accreditation' THEN 1900
    WHEN package_key = 'languages' THEN 900
    ELSE 0
  END,
  price_annual_cents = CASE
    WHEN package_key = 'alumni_connect' THEN 49900
    WHEN package_key = 'placements' THEN 99900
    WHEN package_key = 'complete_campus' THEN 199900
    WHEN package_key = 'alumni_giving' THEN 29900
    WHEN package_key = 'accreditation' THEN 19900
    WHEN package_key = 'languages' THEN 9900
    ELSE 0
  END
WHERE price_monthly_cents = 0;
```

Adjust prices to the approved Confluence values. The above are placeholders.

**Verification:**

```sql
SELECT package_key, price_monthly_cents, price_annual_cents, currency
FROM public.packages ORDER BY package_key;
```

### 2.2 Create `create_package` and `update_package` RPCs

**Goal:** Make package create/update from `PackageBuilder` and `PlatformPackagesPage` work.

`create_package` signature (match `apps/web/src/utils/supabase.js`):

```sql
CREATE OR REPLACE FUNCTION public.create_package(
  p_package_key text,
  p_display_name text,
  p_package_type text DEFAULT 'base',
  p_tier_order integer DEFAULT 0,
  p_price_monthly_cents integer DEFAULT 0,
  p_price_annual_cents integer DEFAULT 0,
  p_currency text DEFAULT 'INR',
  p_description text DEFAULT NULL,
  p_is_active boolean DEFAULT true,
  p_is_custom boolean DEFAULT false,
  p_metadata jsonb DEFAULT '{}'::jsonb
)
RETURNS public.packages
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_package public.packages;
  v_tenant_id uuid := '00000000-0000-0000-0000-000000000001'::uuid;
BEGIN
  IF NOT (public.has_platform_permission('platform.packages.manage') OR public.is_super_admin()) THEN
    RAISE EXCEPTION 'Permission denied' USING ERRCODE = '42501';
  END IF;

  INSERT INTO public.packages (
    package_key, display_name, package_type, tier_order,
    price_monthly_cents, price_annual_cents, currency,
    description, is_active, is_custom, metadata, tenant_id
  ) VALUES (
    p_package_key, p_display_name, p_package_type, p_tier_order,
    p_price_monthly_cents, p_price_annual_cents, p_currency,
    p_description, p_is_active, p_is_custom, p_metadata, v_tenant_id
  )
  RETURNING * INTO v_package;

  RETURN v_package;
END;
$$;
```

`update_package` signature:

```sql
CREATE OR REPLACE FUNCTION public.update_package(
  p_package_id uuid,
  p_package_key text DEFAULT NULL,
  p_display_name text DEFAULT NULL,
  p_package_type text DEFAULT NULL,
  p_tier_order integer DEFAULT NULL,
  p_price_monthly_cents integer DEFAULT NULL,
  p_price_annual_cents integer DEFAULT NULL,
  p_currency text DEFAULT NULL,
  p_description text DEFAULT NULL,
  p_is_active boolean DEFAULT NULL,
  p_is_custom boolean DEFAULT NULL,
  p_metadata jsonb DEFAULT NULL
)
RETURNS public.packages
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_package public.packages;
BEGIN
  IF NOT (public.has_platform_permission('platform.packages.manage') OR public.is_super_admin()) THEN
    RAISE EXCEPTION 'Permission denied' USING ERRCODE = '42501';
  END IF;

  UPDATE public.packages
  SET
    package_key = COALESCE(p_package_key, package_key),
    display_name = COALESCE(p_display_name, display_name),
    package_type = COALESCE(p_package_type, package_type),
    tier_order = COALESCE(p_tier_order, tier_order),
    price_monthly_cents = COALESCE(p_price_monthly_cents, price_monthly_cents),
    price_annual_cents = COALESCE(p_price_annual_cents, price_annual_cents),
    currency = COALESCE(p_currency, currency),
    description = COALESCE(p_description, description),
    is_active = COALESCE(p_is_active, is_active),
    is_custom = COALESCE(p_is_custom, is_custom),
    metadata = COALESCE(p_metadata, metadata),
    updated_at = now()
  WHERE id = p_package_id
  RETURNING * INTO v_package;

  RETURN v_package;
END;
$$;
```

**Verification:**

```sql
SELECT p.proname
FROM pg_proc p
JOIN pg_namespace n ON p.pronamespace = n.oid
WHERE n.nspname = 'public'
  AND p.proname IN ('create_package','update_package');
```

### 2.3 Decide on package type `individual`/`legacy`

Two options:

A. **Remove from UI** (recommended for scope freeze):

```js
const TYPE_LABELS = {
  base: 'Base package',
  addon: 'Add-on',
};
```

B. **Extend the DB CHECK** if the business needs those types:

```sql
ALTER TABLE public.packages DROP CONSTRAINT packages_package_type_check;
ALTER TABLE public.packages ADD CONSTRAINT packages_package_type_check
  CHECK (package_type = ANY (ARRAY['base','addon','individual','legacy']));
```

If the Confluence docs only define 3 packages + 4 add-ons, choose A.

### 2.4 Tighten `packages_select` RLS

Current:

```sql
CREATE POLICY "packages_select" FOR SELECT
  ON public.packages
  TO anon, authenticated
  USING (is_active = true);
```

Proposed:

```sql
DROP POLICY IF EXISTS "packages_select" ON public.packages;
CREATE POLICY "packages_select" FOR SELECT
  ON public.packages
  TO anon, authenticated
  USING (
    is_active = true
    AND is_public = true
    AND is_custom = false
    AND tenant_id = '00000000-0000-0000-0000-000000000001'::uuid
  );

CREATE POLICY "packages_manage_select" FOR SELECT
  ON public.packages
  TO authenticated
  USING (
    is_active = true
    AND (
      public.has_platform_permission('platform.packages.manage')
      OR public.is_super_admin()
    )
  );
```

This requires the new `is_public` / `is_custom` columns. If a custom package must be visible to its owning tenant, add an additional tenant-scoped policy.

---

## 3. Wave 1 — Platform Operational Pages (P0/P1)

### 3.1 Implement `get_platform_dashboard_summary`

`PlatformDashboard.jsx` expects an object with stats. Implement the RPC to return counts from canonical tables:

```sql
CREATE OR REPLACE FUNCTION public.get_platform_dashboard_summary()
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_result jsonb;
BEGIN
  SELECT jsonb_build_object(
    'total_tenants', (SELECT COUNT(*) FROM public.tenants WHERE status = 'active'),
    'total_users', (SELECT COUNT(*) FROM public.profiles WHERE is_deleted = false OR is_deleted IS NULL),
    'total_memberships', (SELECT COUNT(*) FROM public.tenant_memberships WHERE is_active = true),
    'active_tenants', (SELECT COUNT(*) FROM public.tenants WHERE status = 'active'),
    'pending_tenants', (SELECT COUNT(*) FROM public.tenants WHERE status = 'pending'),
    'package_distribution', (
      SELECT jsonb_agg(jsonb_build_object(
        'package_key', p.package_key,
        'display_name', p.display_name,
        'count', COUNT(te.id)
      ))
      FROM public.packages p
      LEFT JOIN public.tenant_entitlements te
        ON te.package_id = p.id AND te.is_active = true
      WHERE p.is_active = true
      GROUP BY p.id, p.package_key, p.display_name
    )
  ) INTO v_result;

  RETURN v_result;
END;
$$;
```

Verify in `PlatformDashboard.jsx` that the returned keys match the component's `stats` usage.

### 3.2 Implement `get_tenants_list` and `get_tenant_detail`

`get_tenants_list`:

```sql
CREATE OR REPLACE FUNCTION public.get_tenants_list(
  p_query text DEFAULT NULL,
  p_limit integer DEFAULT 25,
  p_offset integer DEFAULT 0
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_total integer;
  v_items jsonb;
BEGIN
  SELECT COUNT(*) INTO v_total
  FROM public.tenants
  WHERE (
    p_query IS NULL
    OR name ILIKE '%' || p_query || '%'
    OR slug ILIKE '%' || p_query || '%'
    OR display_name ILIKE '%' || p_query || '%'
  );

  SELECT jsonb_agg(row_to_json(t))
  INTO v_items
  FROM (
    SELECT
      id,
      name,
      display_name,
      slug,
      status,
      domain,
      primary_color,
      logo_url,
      created_at,
      (SELECT COUNT(*) FROM public.tenant_memberships tm WHERE tm.tenant_id = t.id AND tm.is_active = true) AS member_count
    FROM public.tenants t
    WHERE (
      p_query IS NULL
      OR name ILIKE '%' || p_query || '%'
      OR slug ILIKE '%' || p_query || '%'
      OR display_name ILIKE '%' || p_query || '%'
    )
    ORDER BY created_at DESC
    LIMIT p_limit OFFSET p_offset
  ) t;

  RETURN jsonb_build_object('total', v_total, 'items', COALESCE(v_items, '[]'::jsonb));
END;
$$;
```

`get_tenant_detail`:

```sql
CREATE OR REPLACE FUNCTION public.get_tenant_detail(p_tenant_id uuid)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_result jsonb;
BEGIN
  SELECT jsonb_build_object(
    'tenant', row_to_json(t),
    'members', (
      SELECT jsonb_agg(jsonb_build_object(
        'id', tm.id,
        'full_name', p.full_name,
        'email', p.email,
        'tenant_role', tm.tenant_role,
        'granted_at', tm.granted_at
      ))
      FROM public.tenant_memberships tm
      JOIN public.profiles p ON p.id = tm.user_id
      WHERE tm.tenant_id = p_tenant_id AND tm.is_active = true
    ),
    'entitlements', (
      SELECT jsonb_agg(jsonb_build_object(
        'id', te.id,
        'package_id', te.package_id,
        'package_key', pkg.package_key,
        'display_name', pkg.display_name,
        'package_type', pkg.package_type,
        'is_addon', pkg.package_type = 'addon',
        'status', te.status,
        'billing_cycle', te.billing_cycle,
        'current_period_end', te.expires_at
      ))
      FROM public.tenant_entitlements te
      JOIN public.packages pkg ON pkg.id = te.package_id
      WHERE te.tenant_id = p_tenant_id
    )
  )
  INTO v_result
  FROM public.tenants t
  WHERE t.id = p_tenant_id;

  RETURN v_result;
END;
$$;
```

Match the field names expected by `TenantDetailPage.jsx` (`data.tenant`, `data.members`, `data.entitlements`, `base.display_name`, `base.billing_cycle`, `base.current_period_end`, `addons`).

### 3.3 Alternative: switch pages to `api/tenants.js` helpers

If RPCs are not preferred, modify `TenantListPage.jsx` and `TenantDetailPage.jsx` to use:

- `getTenants()`
- `getTenantMemberships()`
- `getTenantEntitlements()`

This may be faster but loses server-side pagination/search.

---

## 4. Wave 2 — Roles and Settings (P1/P2)

### 4.1 Fix `roleLabels.js` platform role list

Remove invalid roles unless the business wants to expand the enum:

```js
export const PLATFORM_ROLES = [
  'platform_owner',
  'platform_admin',
  'implementation_officer',
];
```

And in `PlatformUsersPage.jsx`:

```js
const PLATFORM_ROLES = [
  { value: 'platform_admin', label: 'Platform Admin' },
  { value: 'platform_owner', label: 'Platform Owner' },
  { value: 'implementation_officer', label: 'Implementation Officer' },
];
```

### 4.2 Add global platform settings surface

Two options:

A. **Create `platform_settings` table and a `/platform/settings` page.**

```sql
CREATE TABLE IF NOT EXISTS public.platform_settings (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  setting_key text NOT NULL UNIQUE,
  setting_value jsonb NOT NULL DEFAULT '{}'::jsonb,
  updated_by uuid REFERENCES public.profiles(id),
  updated_at timestamptz NOT NULL DEFAULT now(),
  created_at timestamptz NOT NULL DEFAULT now()
);

ALTER TABLE public.platform_settings ENABLE ROW LEVEL SECURITY;

CREATE POLICY "platform_settings_select" FOR SELECT
  ON public.platform_settings
  TO authenticated
  USING (public.has_platform_permission('platform.settings.manage') OR public.is_super_admin());

CREATE POLICY "platform_settings_write" FOR ALL
  ON public.platform_settings
  TO authenticated
  USING (public.has_platform_permission('platform.settings.manage') OR public.is_super_admin())
  WITH CHECK (public.has_platform_permission('platform.settings.manage') OR public.is_super_admin());
```

B. **Rename/re-scope existing `/admin/settings`** and add a platform tab gated by `platform.settings.manage`.

If the platform settings are few, B is lower risk.

---

## 5. Wave 3 — Templates and Self-Serve Setup (P2)

### 5.1 Apply template pack in `InstitutionSetupPage`

After the user selects a discipline and proceeds, call `apply_template_pack`:

```js
const { error: applyError } = await supabase.rpc('apply_template_pack', {
  p_tenant_id: tenant.id,
  p_discipline: selectedDiscipline,
});
if (applyError) throw applyError;
```

Place it in `handleNext` step 2 before `saveBranding`, or combine with `saveBranding`.

### 5.2 Ensure `InstitutionSetupPage` role defaults are canonical

The invite default role is `admin`:

```js
setInvites((prev) => [...prev, { email, role: 'admin' }]);
```

`admin` is a valid `tenant_role_enum` value. No change needed unless the self-serve owner should be `institute_owner`.

---

## 6. Wave 4 — Billing / Seat Pools (P2)

### 6.1 Restore `tenant_seat_pools` table and billing refresh functions

The table and trigger functions exist in archived migrations:

- `supabase/migrations_legacy_archived/20260730_190000_v5_billing_rules_seat_pool.sql`
- `supabase/migrations_legacy_archived/20260730_260000_v5_billing_seat_functions.sql`

Port the table and triggers into the active migration chain:

```sql
CREATE TABLE IF NOT EXISTS public.tenant_seat_pools (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  tenant_id uuid NOT NULL REFERENCES public.tenants(id) ON DELETE CASCADE,
  package_id uuid NOT NULL REFERENCES public.packages(id) ON DELETE CASCADE,
  seats_limit integer NOT NULL DEFAULT 0,
  seats_used integer NOT NULL DEFAULT 0,
  seats_reserved integer NOT NULL DEFAULT 0,
  status text NOT NULL DEFAULT 'active',
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE(tenant_id, package_id)
);

ALTER TABLE public.tenant_seat_pools ENABLE ROW LEVEL SECURITY;
-- Add RLS policies for tenant/platform access
```

Add triggers on `tenant_memberships` and `profiles` to keep counts in sync, or use the existing `refresh_tenant_seat_pool` function pattern from the archived migration.

### 6.2 Link `assign_tenant_package` to seat pools

After assigning a package, upsert the corresponding `tenant_seat_pools` row with the purchased seat limit.

---

## 7. Verification Gates

After every wave:

1. `supabase/scripts/db_health_check.sql` — 24/24 PASS.
2. `pnpm build` — both `apps/web` and `apps/landing` PASS.
3. `pnpm lint` — 0 errors (warnings acceptable).
4. `pnpm test` — 11 suites / 480 tests PASS.
5. `supabase gen types typescript --local --schema public` — regenerate `database.types.ts` and `supabase/types/database.types.ts`.
6. Manual smoke test in the relevant UI page.

---

## 8. Suggested Execution Order

| Order | Task | Jira Mapping |
|-------|------|--------------|
| 1 | Add `packages` columns + backfill prices | FOR-001 / FOR-018 |
| 2 | Create `create_package` / `update_package` RPCs | FOR-001 |
| 3 | Tighten `packages` RLS | FOR-004 |
| 4 | Fix package type `individual`/`legacy` | FOR-001 |
| 5 | Create `get_platform_dashboard_summary` | FOR-011 |
| 6 | Create `get_tenants_list` / `get_tenant_detail` | FOR-013 |
| 7 | Fix `roleLabels.js` / `PlatformUsersPage` platform roles | CIRCLE-998 |
| 8 | Create `platform_settings` / global settings tab | FOR-010 |
| 9 | Call `apply_template_pack` in `InstitutionSetupPage` | FOR-019 |
| 10 | Restore `tenant_seat_pools` and billing refresh | FOR-007 |

---

## 9. Rollback Notes

- All SQL changes should be written as reversible migrations (`CREATE OR REPLACE` or `DROP ... IF EXISTS / CREATE` pairs).
- Back up the current local DB before applying schema changes:
  ```bash
  supabase db dump --db-url postgresql://postgres:postgres@127.0.0.1:54322/postgres --file /tmp/forgecircle_pre_fix_backup.sql
  ```
- UI changes are additive or narrowing; they can be reverted by git checkout.
- If a migration is pushed via MCP, archive it per the locked migration workflow.

---

## 10. Files to Modify

- `supabase/migrations/YYYYMMDD_HHMMSS_packages_pricing_and_rls.sql`
- `supabase/migrations/YYYYMMDD_HHMMSS_package_rpcs.sql`
- `supabase/migrations/YYYYMMDD_HHMMSS_platform_dashboard_rpc.sql`
- `supabase/migrations/YYYYMMDD_HHMMSS_tenant_list_detail_rpcs.sql`
- `supabase/migrations/YYYYMMDD_HHMMSS_platform_settings.sql`
- `supabase/migrations/YYYYMMDD_HHMMSS_tenant_seat_pools.sql`
- `apps/web/src/utils/supabase.js` (if column contract needs updating)
- `apps/web/src/components/Admin/PackageBuilder.jsx`
- `apps/web/src/components/Platform/PlatformPackagesPage.jsx`
- `apps/web/src/components/Platform/PlatformUsersPage.jsx`
- `apps/web/src/utils/roleLabels.js`
- `apps/web/src/pages/InstitutionSetupPage.jsx`
- `apps/web/src/components/Admin/AdminSettings.js` or new `PlatformSettings` page
- `apps/web/database.types.ts`
- `supabase/types/database.types.ts`
