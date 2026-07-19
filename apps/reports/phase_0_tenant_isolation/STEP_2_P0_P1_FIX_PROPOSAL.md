# Step 2 P0/P1 Fix Migration Proposal

**Scope:** Fix only the Step 2 P0/P1 findings identified in `STEP_2_NINE_TABLE_AUDIT.md`.

**Mode:** Review-only. Do not apply. Do not call `apply_migration`. Do not change the live DB.

**Target tables:**
- P0: `tenant_memberships`, `tenant_customizations`, `tenant_entitlements`, `tenant_feature_flags`
- P1: `profiles`, `import_batch_rows`

**How to apply (after approval):**
1. Run the **Preflight** queries.
2. Copy the **Migration SQL** into `supabase/migrations/YYYYMMDD_HHMMSS_phase_2_p0_p1_tenant_id_rls_fixes.sql`.
3. Run it through the ForgeCircle Supabase MCP `apply_migration` tool, or through `psql` as a single transaction.
4. Run **Post-migration verification** and `supabase/scripts/db_health_check.sql`.
5. Re-run the two-tenant (`Tenant A` / `Tenant B`) tests.

---

## 1. Preflight Verification Queries

Run these before applying the migration. Any non-zero count in the first three blocks should abort the migration until cleaned.

### 1.1 Confirm the policies to be replaced still exist

```sql
SELECT tablename, policyname, cmd, permissive
FROM pg_policies
WHERE schemaname = 'public'
  AND tablename IN (
    'tenant_memberships',
    'tenant_customizations',
    'tenant_entitlements',
    'tenant_feature_flags',
    'profiles',
    'import_batch_rows'
  )
ORDER BY tablename, policyname;
```

### 1.2 Detect `tenant_id` values not in `public.tenants`

```sql
WITH checks AS (
  SELECT 'profiles' AS tbl, tenant_id
  FROM public.profiles WHERE tenant_id NOT IN (SELECT id FROM public.tenants)
  UNION ALL
  SELECT 'import_batch_rows', tenant_id
  FROM public.import_batch_rows WHERE tenant_id NOT IN (SELECT id FROM public.tenants)
)
SELECT tbl, COUNT(*) AS orphan_count
FROM checks
GROUP BY tbl;
```

### 1.3 Detect NULL `tenant_id` in `import_batch_rows`

```sql
SELECT COUNT(*) AS null_tenant_id_rows
FROM public.import_batch_rows
WHERE tenant_id IS NULL;
```

### 1.4 Detect `import_batch_rows` rows whose `tenant_id` disagrees with parent `import_batches.tenant_id`

```sql
SELECT COUNT(*) AS mismatched_tenant_rows
FROM public.import_batch_rows r
JOIN public.import_batches b ON b.id = r.batch_id
WHERE r.tenant_id IS DISTINCT FROM b.tenant_id;
```

### 1.5 Confirm `is_tenant_admin()`, `is_platform_admin()`, and `current_tenant_id()` are present and stable

```sql
SELECT proname, proargtypes::regtype[]
FROM pg_proc
WHERE pronamespace = 'public'::regnamespace
  AND proname IN ('is_tenant_admin', 'is_platform_admin', 'current_tenant_id');
```

---

## 2. Migration SQL

This section is the exact migration to apply. It is written to be idempotent (`DROP POLICY IF EXISTS` / `CREATE OR REPLACE FUNCTION`).

### 2.1 Helper function for `import_batch_rows` parent-join checks

```sql
CREATE OR REPLACE FUNCTION public.import_batch_belongs_to_tenant(
  p_batch_id uuid,
  p_tenant_id uuid
)
RETURNS boolean
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
SET row_security TO 'off'
AS $function$
  SELECT EXISTS (
    SELECT 1
    FROM public.import_batches b
    WHERE b.id = p_batch_id
      AND b.tenant_id = p_tenant_id
  );
$function$;
```

### 2.2 P0: `tenant_memberships`

```sql
DROP POLICY IF EXISTS tenant_memberships_write_admin ON public.tenant_memberships;

CREATE POLICY tenant_memberships_tenant_admin_all ON public.tenant_memberships
  FOR ALL TO authenticated
  USING (tenant_id = public.current_tenant_id() AND public.is_tenant_admin())
  WITH CHECK (tenant_id = public.current_tenant_id() AND public.is_tenant_admin());

CREATE POLICY tenant_memberships_platform_admin_all ON public.tenant_memberships
  FOR ALL TO authenticated
  USING (public.is_platform_admin())
  WITH CHECK (public.is_platform_admin());
```

### 2.3 P0: `tenant_customizations`

```sql
DROP POLICY IF EXISTS tenant_customizations_write_admin ON public.tenant_customizations;

CREATE POLICY tenant_customizations_tenant_admin_all ON public.tenant_customizations
  FOR ALL TO authenticated
  USING (tenant_id = public.current_tenant_id() AND public.is_tenant_admin())
  WITH CHECK (tenant_id = public.current_tenant_id() AND public.is_tenant_admin());

CREATE POLICY tenant_customizations_platform_admin_all ON public.tenant_customizations
  FOR ALL TO authenticated
  USING (public.is_platform_admin())
  WITH CHECK (public.is_platform_admin());
```

### 2.4 P0: `tenant_entitlements`

```sql
DROP POLICY IF EXISTS tenant_entitlements_write_admin ON public.tenant_entitlements;

CREATE POLICY tenant_entitlements_tenant_admin_all ON public.tenant_entitlements
  FOR ALL TO authenticated
  USING (tenant_id = public.current_tenant_id() AND public.is_tenant_admin())
  WITH CHECK (tenant_id = public.current_tenant_id() AND public.is_tenant_admin());

CREATE POLICY tenant_entitlements_platform_admin_all ON public.tenant_entitlements
  FOR ALL TO authenticated
  USING (public.is_platform_admin())
  WITH CHECK (public.is_platform_admin());
```

### 2.5 P0: `tenant_feature_flags`

```sql
DROP POLICY IF EXISTS tenant_feature_flags_write_admin ON public.tenant_feature_flags;

CREATE POLICY tenant_feature_flags_tenant_admin_all ON public.tenant_feature_flags
  FOR ALL TO authenticated
  USING (tenant_id = public.current_tenant_id() AND public.is_tenant_admin())
  WITH CHECK (tenant_id = public.current_tenant_id() AND public.is_tenant_admin());

CREATE POLICY tenant_feature_flags_platform_admin_all ON public.tenant_feature_flags
  FOR ALL TO authenticated
  USING (public.is_platform_admin())
  WITH CHECK (public.is_platform_admin());
```

### 2.6 P1: `profiles` — replace permissive tenant-scope policy with RESTRICTIVE baseline + tenant/platform admin capabilities

```sql
-- Remove the permissive ALL policy that was overriding SELECT filters
-- and failing to enforce tenant_id on UPDATE (because a weaker permissive
-- policy's WITH CHECK could bypass it).
DROP POLICY IF EXISTS profiles_tenant_scope ON public.profiles;

-- RESTRICTIVE baseline: every authenticated operation must be tenant-scoped
-- or be a platform admin. WITH CHECK defaults to the USING expression.
CREATE POLICY profiles_tenant_scope_restrictive ON public.profiles
  AS RESTRICTIVE
  FOR ALL TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- Tenant admin / platform admin insert capability
CREATE POLICY profiles_insert_admin ON public.profiles
  FOR INSERT TO authenticated
  WITH CHECK (
    (tenant_id = public.current_tenant_id() AND public.is_tenant_admin())
    OR public.is_platform_admin()
  );

-- Tenant admin / platform admin update capability
CREATE POLICY profiles_update_admin ON public.profiles
  FOR UPDATE TO authenticated
  USING (
    (tenant_id = public.current_tenant_id() AND public.is_tenant_admin())
    OR public.is_platform_admin()
  )
  WITH CHECK (
    (tenant_id = public.current_tenant_id() AND public.is_tenant_admin())
    OR public.is_platform_admin()
  );

-- Tenant admin / platform admin delete capability
CREATE POLICY profiles_delete_admin ON public.profiles
  FOR DELETE TO authenticated
  USING (
    (tenant_id = public.current_tenant_id() AND public.is_tenant_admin())
    OR public.is_platform_admin()
  );
```

### 2.7 P1: `import_batch_rows` — backfill, harden schema, and switch to parent-join RLS

```sql
-- 2.7.1 Backfill / correct the denormalized tenant_id from the parent batch
UPDATE public.import_batch_rows r
SET tenant_id = b.tenant_id
FROM public.import_batches b
WHERE r.batch_id = b.id
  AND r.tenant_id IS DISTINCT FROM b.tenant_id;

-- 2.7.2 Make tenant_id trustworthy
ALTER TABLE public.import_batch_rows
  ALTER COLUMN tenant_id SET NOT NULL;

CREATE INDEX idx_import_batch_rows_tenant_id
  ON public.import_batch_rows(tenant_id);

ALTER TABLE public.import_batch_rows
  ADD CONSTRAINT import_batch_rows_tenant_id_fkey
  FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);

-- 2.7.3 Replace the policy that trusted the denormalized column
DROP POLICY IF EXISTS import_batch_rows_admin_all ON public.import_batch_rows;

CREATE POLICY import_batch_rows_tenant_admin_all ON public.import_batch_rows
  FOR ALL TO authenticated
  USING (
    public.is_tenant_admin()
    AND tenant_id = public.current_tenant_id()
    AND public.import_batch_belongs_to_tenant(batch_id, public.current_tenant_id())
  )
  WITH CHECK (
    public.is_tenant_admin()
    AND tenant_id = public.current_tenant_id()
    AND public.import_batch_belongs_to_tenant(batch_id, public.current_tenant_id())
  );

CREATE POLICY import_batch_rows_platform_admin_all ON public.import_batch_rows
  FOR ALL TO authenticated
  USING (public.is_platform_admin())
  WITH CHECK (public.is_platform_admin());
```

---

## 3. Rollback SQL

Run this if the migration causes regressions. Note that rollback does **not** restore any `tenant_id` values that may have been changed by the backfill in `import_batch_rows`; that part is not reversible without a backup.

```sql
-- 3.1 profiles
DROP POLICY IF EXISTS profiles_tenant_scope_restrictive ON public.profiles;
DROP POLICY IF EXISTS profiles_insert_admin ON public.profiles;
DROP POLICY IF EXISTS profiles_update_admin ON public.profiles;
DROP POLICY IF EXISTS profiles_delete_admin ON public.profiles;

CREATE POLICY profiles_tenant_scope ON public.profiles
  FOR ALL TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- 3.2 tenant_* write policies
DROP POLICY IF EXISTS tenant_memberships_tenant_admin_all ON public.tenant_memberships;
DROP POLICY IF EXISTS tenant_memberships_platform_admin_all ON public.tenant_memberships;
DROP POLICY IF EXISTS tenant_customizations_tenant_admin_all ON public.tenant_customizations;
DROP POLICY IF EXISTS tenant_customizations_platform_admin_all ON public.tenant_customizations;
DROP POLICY IF EXISTS tenant_entitlements_tenant_admin_all ON public.tenant_entitlements;
DROP POLICY IF EXISTS tenant_entitlements_platform_admin_all ON public.tenant_entitlements;
DROP POLICY IF EXISTS tenant_feature_flags_tenant_admin_all ON public.tenant_feature_flags;
DROP POLICY IF EXISTS tenant_feature_flags_platform_admin_all ON public.tenant_feature_flags;

CREATE POLICY tenant_memberships_write_admin ON public.tenant_memberships
  FOR ALL TO authenticated
  USING (public.is_admin_or_super_admin_or_service())
  WITH CHECK (public.is_admin_or_super_admin_or_service());

CREATE POLICY tenant_customizations_write_admin ON public.tenant_customizations
  FOR ALL TO authenticated
  USING (public.is_admin_or_super_admin_or_service())
  WITH CHECK (public.is_admin_or_super_admin_or_service());

CREATE POLICY tenant_entitlements_write_admin ON public.tenant_entitlements
  FOR ALL TO authenticated
  USING (public.is_admin_or_super_admin_or_service())
  WITH CHECK (public.is_admin_or_super_admin_or_service());

CREATE POLICY tenant_feature_flags_write_admin ON public.tenant_feature_flags
  FOR ALL TO authenticated
  USING (public.is_admin_or_super_admin_or_service())
  WITH CHECK (public.is_admin_or_super_admin_or_service());

-- 3.3 import_batch_rows
DROP POLICY IF EXISTS import_batch_rows_tenant_admin_all ON public.import_batch_rows;
DROP POLICY IF EXISTS import_batch_rows_platform_admin_all ON public.import_batch_rows;
DROP FUNCTION IF EXISTS public.import_batch_belongs_to_tenant(uuid, uuid);

CREATE POLICY import_batch_rows_admin_all ON public.import_batch_rows
  FOR ALL TO authenticated
  USING (
    public.is_admin((SELECT auth.uid() AS uid))
    AND tenant_id = public.current_tenant_id()
  )
  WITH CHECK (
    public.is_admin((SELECT auth.uid() AS uid))
    AND tenant_id = public.current_tenant_id()
  );

-- Rollback schema hardening
ALTER TABLE public.import_batch_rows
  DROP CONSTRAINT IF EXISTS import_batch_rows_tenant_id_fkey;
DROP INDEX IF EXISTS idx_import_batch_rows_tenant_id;
ALTER TABLE public.import_batch_rows
  ALTER COLUMN tenant_id DROP NOT NULL;
```

---

## 4. Post-Migration Verification Queries

### 4.1 Confirm the new policy set is in place

```sql
SELECT tablename, policyname, cmd, permissive, qual, with_check
FROM pg_policies
WHERE schemaname = 'public'
  AND tablename IN (
    'tenant_memberships',
    'tenant_customizations',
    'tenant_entitlements',
    'tenant_feature_flags',
    'profiles',
    'import_batch_rows'
  )
ORDER BY tablename, policyname;
```

### 4.2 Confirm `import_batch_rows` schema hardening

```sql
SELECT
  c.is_nullable,
  EXISTS (
    SELECT 1 FROM pg_indexes
    WHERE schemaname = 'public'
      AND tablename = 'import_batch_rows'
      AND indexdef ILIKE '%tenant_id%'
  ) AS has_tenant_id_index,
  EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conrelid = 'public.import_batch_rows'::regclass
      AND contype = 'f'
      AND conname = 'import_batch_rows_tenant_id_fkey'
  ) AS has_tenant_id_fk
FROM information_schema.columns c
WHERE c.table_schema = 'public'
  AND c.table_name = 'import_batch_rows'
  AND c.column_name = 'tenant_id';
```

### 4.3 Confirm no `import_batch_rows` orphan `tenant_id` values

```sql
SELECT
  (SELECT COUNT(*) FROM public.import_batch_rows WHERE tenant_id IS NULL) AS null_tenant_id,
  (SELECT COUNT(*) FROM public.import_batch_rows r
     LEFT JOIN public.tenants t ON t.id = r.tenant_id
     WHERE t.id IS NULL) AS orphan_tenant_id,
  (SELECT COUNT(*) FROM public.import_batch_rows r
     JOIN public.import_batches b ON b.id = r.batch_id
     WHERE r.tenant_id IS DISTINCT FROM b.tenant_id) AS mismatched_parent_tenant_id;
```

### 4.4 Confirm `profiles` `profiles_tenant_scope` is now RESTRICTIVE

```sql
SELECT policyname, permissive
FROM pg_policies
WHERE schemaname = 'public'
  AND tablename = 'profiles'
  AND policyname = 'profiles_tenant_scope_restrictive';
```

### 4.5 Confirm the dangerous global-admin write policies are gone

```sql
SELECT policyname
FROM pg_policies
WHERE schemaname = 'public'
  AND policyname IN (
    'tenant_memberships_write_admin',
    'tenant_customizations_write_admin',
    'tenant_entitlements_write_admin',
    'tenant_feature_flags_write_admin',
    'import_batch_rows_admin_all',
    'profiles_tenant_scope'
  );
-- Expected result: 0 rows.
```

---

## 5. DB Health Check

After the migration and the verification queries above, run the repository's source-of-truth health check:

```text
Execute the contents of supabase/scripts/db_health_check.sql via the ForgeCircle Supabase MCP execute_sql tool (or via psql).
```

All checks should return `PASS` before proceeding.

Additionally, re-run the two-tenant test suite (`Tenant A` and `Tenant B`) to confirm:
- A user in `Tenant A` cannot read or write `tenant_*`, `profiles`, or `import_batch_rows` data belonging to `Tenant B`.
- A tenant admin can manage only their own tenant's rows.
- A platform admin (`super_admin`) can manage any tenant.

---

## 6. P2/P3 Findings Explicitly Deferred

This proposal does **not** address the following Step 2 findings. They should be handled in a later phase:

| Finding | Reason for deferral |
|---|---|
| `csv_import_history` / `import_batches` use global `is_admin()` instead of `is_tenant_admin()` | P2 — conditional; does not currently allow cross-tenant access because `tenant_id = current_tenant_id()` is present. |
| Missing `tenant_id` FKs on `profiles`, `activity_events`, `csv_import_history`, `import_batches` | P2/P3 — data integrity; not required to close P0/P1 tenant-leak risks. |
| `activity_events` `ae_select_tenant` exposes audit rows to all authenticated users | P3 — needs product decision on whether the feed is public or admin-only. |
| `tenant_entitlements` / `tenant_feature_flags` SELECT exposes config to all authenticated users | P3 — needs product decision on visibility. |
| `auth_rls_initplan` and `duplicate_index` failures from `db_health_check.sql` | General maintenance on Tier 1 tables and indexes, not part of the 9-table P0/P1 scope. |

---

## 7. Recommendation

**CONDITIONAL PASS** — Approve this migration proposal **subject to** the following:
1. Run the preflight queries and confirm zero orphans / mismatches.
2. Apply the migration in a controlled window.
3. Run the post-migration verification queries and `db_health_check.sql`.
4. Re-run the two-tenant test suite.

If all four checks pass, the 9-table audit can be upgraded to **PASS** and Tier 2 RLS rollout may begin. Until the migration is applied and verified, the gate remains **BLOCKED**.

Do not begin Tier 2 until this migration is applied and verified.
