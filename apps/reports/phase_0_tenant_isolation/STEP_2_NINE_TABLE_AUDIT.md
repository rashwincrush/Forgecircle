# Step 2 Audit: 9 Non-Tier 1 Tables with `tenant_id`

**Scope:** `profiles`, `tenant_memberships`, `tenant_customizations`, `tenant_entitlements`, `tenant_feature_flags`, `activity_events`, `csv_import_history`, `import_batches`, `import_batch_rows`

**Mode:** Discovery / read-only. No DDL, DML, or RLS changes applied.

**Auditor:** Devin (via ForgeCircle Supabase MCP)

**Source of truth:** `information_schema.columns`, `pg_catalog`, `pg_policies`, `pg_constraint`, `pg_indexes`, function definitions.

---

## 1. Audit Matrix

| Table | tenant_id NOT NULL | tenant_id Indexed | RLS Enabled | Force RLS | Why it has `tenant_id` (design intent) | Verdict |
|---|---|---|---|---|---|---|
| `profiles` | YES (default `000...001`) | YES | YES | NO | Each user has a default tenant; `profiles.tenant_id` anchors the default tenant for `current_tenant_id()`. | **FAIL** |
| `tenant_memberships` | YES | YES | YES | YES | Join table mapping users to tenants. | **FAIL** |
| `tenant_customizations` | YES | YES | YES | NO | Per-tenant config overrides. | **FAIL** |
| `tenant_entitlements` | YES | YES | YES | YES | Per-tenant billing/package entitlements. | **FAIL** |
| `tenant_feature_flags` | YES | YES | YES | NO | Per-tenant feature toggles. | **FAIL** |
| `activity_events` | YES (default `000...001`) | YES | YES | YES | Audit/activity log, partitioned by tenant. | **CONDITIONAL PASS** |
| `csv_import_history` | YES | YES | YES | NO | Tracks CSV imports per tenant. | **CONDITIONAL PASS** |
| `import_batches` | YES | YES | YES | NO | Import batch metadata per tenant. | **CONDITIONAL PASS** |
| `import_batch_rows` | **NO** | **NO** | YES | NO | Child rows of `import_batches`; `tenant_id` is denormalized and inherited from parent. | **FAIL** |

---

## 2. Findings by Severity

### P0 — Critical tenant write leak
**Tables:** `tenant_memberships`, `tenant_customizations`, `tenant_entitlements`, `tenant_feature_flags`

**Issue:** The write (`ALL`) policy on each of these tables uses `is_admin_or_super_admin_or_service()` with **no `tenant_id` predicate in `USING` or `WITH CHECK`**. Example from `tenant_memberships`:

```sql
CREATE POLICY tenant_memberships_write_admin ON public.tenant_memberships
  FOR ALL TO authenticated
  USING (is_admin_or_super_admin_or_service())
  WITH CHECK (is_admin_or_super_admin_or_service());
```

`is_admin_or_super_admin_or_service()` returns `true` for any user whose `profiles.role` is `admin` or `super_admin`, plus `service_role`. It is **not tenant-scoped**. Therefore any `admin` user can `SELECT/INSERT/UPDATE/DELETE` rows in **any tenant** and can set `tenant_id` to any value (because `tenant_id` is not constrained in `WITH CHECK`).

This is a cross-tenant write/escalation risk.

**Recommended fix:** Replace each global write policy with a tenant-scoped admin policy plus a platform-admin override.

```sql
-- tenant_memberships (other three tables use identical pattern)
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

Repeat for `tenant_customizations`, `tenant_entitlements`, `tenant_feature_flags`.

---

### P1 — `profiles` tenant-scope policy is PERMISSIVE, not RESTRICTIVE

**Tables:** `profiles`

**Issues:**
1. `profiles_tenant_scope` is `PERMISSIVE FOR ALL` on `TO authenticated` with `USING/WITH CHECK (tenant_id = current_tenant_id() OR is_platform_admin())`. Because it is permissive, it **unions** with all other `PERMISSIVE` `SELECT` policies. Any authenticated user in the current tenant can therefore see all non-deleted profiles, overriding the more selective directory/mentorship/placement policies (`show_in_directory`, `is_approved`, `is_hidden`, etc.).
2. For `UPDATE`, because `profiles_update_own` is also `PERMISSIVE` with `WITH CHECK ((SELECT auth.uid()) = id)`, the new row only needs to satisfy one permissive policy's `WITH CHECK`. It does **not** need to satisfy `profiles_tenant_scope.WITH_CHECK`, so a user can `UPDATE` their own `tenant_id` to any value.

**Recommended fix:** Make the tenant-scope policy RESTRICTIVE and add the missing `tenant_id` foreign key.

```sql
-- Drop the overly broad permissive tenant-scope policy
DROP POLICY IF EXISTS profiles_tenant_scope ON public.profiles;

-- Make tenant scope a RESTRICTIVE baseline for all authenticated operations
CREATE POLICY profiles_tenant_scope_restrictive ON public.profiles
  FOR ALL TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- Add FK for data integrity (run after verifying no orphan tenant_ids)
ALTER TABLE public.profiles
  ADD CONSTRAINT profiles_tenant_id_fkey
  FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);
```

With this change:
- `SELECT` still requires the row to pass the restrictive policy AND at least one permissive policy, so directory filters become meaningful again.
- `UPDATE` new rows must pass the restrictive `WITH CHECK` (which defaults to the `USING` expression for RESTRICTIVE policies), preventing `tenant_id` tampering.

---

### P1 — `import_batch_rows` tenant isolation depends on an unvalidated, nullable denormalized column

**Table:** `import_batch_rows`

**Issues:**
- `tenant_id` is nullable, not indexed, and has no foreign key to `tenants`.
- The only RLS policy is `is_admin(...) AND (tenant_id = current_tenant_id())`.
- There is **no trigger** to sync `tenant_id` from `import_batches`, and the policy does not use an `EXISTS` join to the parent table. A user with admin privileges could set `batch_id` to a batch in another tenant while setting `tenant_id` to the current tenant, creating cross-tenant data contamination.

**Recommended fix:** Enforce parent-join tenant scoping and harden the column.

```sql
-- Add missing constraints/index on the denormalized column
ALTER TABLE public.import_batch_rows ALTER COLUMN tenant_id SET NOT NULL;
CREATE INDEX idx_import_batch_rows_tenant_id ON public.import_batch_rows(tenant_id);
ALTER TABLE public.import_batch_rows
  ADD CONSTRAINT import_batch_rows_tenant_id_fkey
  FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);

-- Prefer parent-join RLS (Tier 2 pattern) over trusting the denormalized column
DROP POLICY IF EXISTS import_batch_rows_admin_all ON public.import_batch_rows;

CREATE POLICY import_batch_rows_tenant_admin_all ON public.import_batch_rows
  FOR ALL TO authenticated
  USING (
    public.is_tenant_admin()
    AND EXISTS (
      SELECT 1 FROM public.import_batches b
      WHERE b.id = batch_id
        AND b.tenant_id = public.current_tenant_id()
    )
  )
  WITH CHECK (
    public.is_tenant_admin()
    AND EXISTS (
      SELECT 1 FROM public.import_batches b
      WHERE b.id = batch_id
        AND b.tenant_id = public.current_tenant_id()
    )
  );

CREATE POLICY import_batch_rows_platform_admin_all ON public.import_batch_rows
  FOR ALL TO authenticated
  USING (public.is_platform_admin())
  WITH CHECK (public.is_platform_admin());
```

If the `tenant_id` column is kept only for query convenience, consider adding a trigger or generated column that derives it from `import_batches.tenant_id`.

---

### P2 — Admin-only import tables use global `is_admin()` instead of tenant-scoped admin

**Tables:** `csv_import_history`, `import_batches`

**Issue:** The policies use `is_admin((SELECT auth.uid() AS uid))` combined with `tenant_id = current_tenant_id()`. `is_admin()` checks `profiles.role = 'admin'/'super_admin'` globally and is not tenant-scoped. While `tenant_id` limits rows to the current tenant, an `admin` user can switch their default tenant (`current_tenant_id()`) and access import data in any tenant. This assumes `admin` is a global role, but the coexistence of `is_tenant_admin()` (per-tenant admin) elsewhere is ambiguous.

**Recommended fix:** Use `is_tenant_admin()` or `is_platform_admin()`.

```sql
-- csv_import_history
DROP POLICY IF EXISTS csv_import_history_select ON public.csv_import_history;
DROP POLICY IF EXISTS csv_import_history_insert ON public.csv_import_history;

CREATE POLICY csv_import_history_select ON public.csv_import_history
  FOR SELECT TO authenticated
  USING (
    user_id = auth.uid()
    OR (tenant_id = public.current_tenant_id() AND public.is_tenant_admin())
    OR public.is_platform_admin()
  );

CREATE POLICY csv_import_history_insert ON public.csv_import_history
  FOR INSERT TO authenticated
  WITH CHECK (
    tenant_id = public.current_tenant_id()
    AND (user_id = auth.uid() OR public.is_tenant_admin() OR public.is_platform_admin())
  );

-- import_batches
DROP POLICY IF EXISTS import_batches_admin_all ON public.import_batches;

CREATE POLICY import_batches_tenant_admin_all ON public.import_batches
  FOR ALL TO authenticated
  USING (tenant_id = public.current_tenant_id() AND public.is_tenant_admin())
  WITH CHECK (tenant_id = public.current_tenant_id() AND public.is_tenant_admin());

CREATE POLICY import_batches_platform_admin_all ON public.import_batches
  FOR ALL TO authenticated
  USING (public.is_platform_admin())
  WITH CHECK (public.is_platform_admin());

-- Add missing FKs
ALTER TABLE public.csv_import_history
  ADD CONSTRAINT csv_import_history_tenant_id_fkey
  FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);

ALTER TABLE public.import_batches
  ADD CONSTRAINT import_batches_tenant_id_fkey
  FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);
```

---

### P2 — Missing `tenant_id` foreign keys on several tables

**Tables:** `profiles`, `activity_events`, `csv_import_history`, `import_batches`, `import_batch_rows`

**Issue:** These tables store `tenant_id` but have no FK to `public.tenants(id)`. Data integrity relies on application code and RLS only. `tenant_id` is `NOT NULL` in all except `import_batch_rows`.

**Recommended fix:** Add the FKs after verifying no orphan rows, or as part of a controlled migration that cleans orphans first.

```sql
ALTER TABLE public.activity_events
  ADD CONSTRAINT activity_events_tenant_id_fkey
  FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);

ALTER TABLE public.csv_import_history
  ADD CONSTRAINT csv_import_history_tenant_id_fkey
  FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);

ALTER TABLE public.import_batches
  ADD CONSTRAINT import_batches_tenant_id_fkey
  FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);

ALTER TABLE public.profiles
  ADD CONSTRAINT profiles_tenant_id_fkey
  FOREIGN KEY (tenant_id) REFERENCES public.tenants(id);
```

---

### P3 — `activity_events` SELECT may expose audit data to all tenant users

**Table:** `activity_events`

**Issue:** `ae_select_tenant` allows `FOR SELECT TO authenticated USING (tenant_id = current_tenant_id())` with **no admin predicate**. If `activity_events` is an admin/audit log, all tenant users can see every event. If it is a public activity feed, this is intended.

**Recommended fix:** Confirm product intent. If audit-only:

```sql
DROP POLICY IF EXISTS ae_select_tenant ON public.activity_events;

CREATE POLICY ae_select_tenant_admin ON public.activity_events
  FOR SELECT TO authenticated
  USING (tenant_id = public.current_tenant_id() AND (public.is_tenant_admin() OR public.is_platform_admin()));
```

---

### P3 — `tenant_entitlements` / `tenant_feature_flags` SELECT exposes config to all authenticated users

**Tables:** `tenant_entitlements`, `tenant_feature_flags`

**Issue:** SELECT policies allow `tenant_id = current_tenant_id() OR is_tenant_admin()` for any authenticated user. If billing entitlements or internal feature flags should be hidden from end users, restrict to tenant admin / platform admin.

**Recommended fix:** If these are server-side checks only, limit SELECT to admin or create a separate service role policy.

```sql
-- Example for tenant_feature_flags
DROP POLICY IF EXISTS tenant_feature_flags_select_own_or_admin ON public.tenant_feature_flags;

CREATE POLICY tenant_feature_flags_select_tenant_admin ON public.tenant_feature_flags
  FOR SELECT TO authenticated
  USING (tenant_id = public.current_tenant_id() AND (public.is_tenant_admin() OR public.is_platform_admin()));
```

---

## 3. Table-by-Table Policy Summary

### `profiles`
- `profiles_insert_own` (INSERT, public): `WITH CHECK ((SELECT auth.uid()) = id)` — safe once `profiles_tenant_scope` is RESTRICTIVE.
- `profiles_no_deleted_for_auth` (SELECT, RESTRICTIVE): `is_deleted = false OR id = auth.uid()` AND `fc_tenant_visible(tenant_id)` — good restrictive guard.
- `profiles_select_connected_users`, `profiles_select_directory`, `profiles_select_for_mentors`, `profiles_select_own`, `profiles_select_placement_officer`, `profiles_select_public` — permissive filters intended to restrict the visible set.
- `profiles_tenant_scope` (ALL, PERMISSIVE, authenticated): `tenant_id = current_tenant_id() OR is_platform_admin()` — **root cause**: being permissive overrides the other SELECT filters and fails to enforce `WITH CHECK` on UPDATE because `profiles_update_own` provides a weaker `WITH CHECK`.
- `profiles_update_own` (UPDATE, public): `USING/WITH CHECK ((SELECT auth.uid()) = id)` — needs a RESTRICTIVE tenant check to prevent `tenant_id` tampering.

### `tenant_memberships`
- `tenant_memberships_select_own_or_admin` (SELECT, authenticated): `user_id = auth.uid() OR is_tenant_admin()` — acceptable; own memberships across all tenants plus current-tenant admin view.
- `tenant_memberships_write_admin` (ALL, authenticated): `is_admin_or_super_admin_or_service()` — **P0**: no tenant scope, no `tenant_id` check.

### `tenant_customizations` / `tenant_entitlements` / `tenant_feature_flags`
- `*_select_own_or_admin` (SELECT, authenticated): `tenant_id = current_tenant_id() OR is_tenant_admin()` — acceptable for user-visible config.
- `*_write_admin` (ALL, authenticated): `is_admin_or_super_admin_or_service()` — **P0**: no tenant scope, no `tenant_id` check.

### `activity_events`
- `ae_select_tenant` (SELECT): `tenant_id = current_tenant_id()` — too broad if audit log.
- `ae_select_platform_admin` / `ae_insert_platform_admin` / `ae_delete_platform_admin` — platform-admin only, safe.
- `ae_insert_tenant` / `ae_update_tenant_admin` / `ae_delete_tenant_admin` — tenant-scoped, safe.

### `csv_import_history`
- `csv_import_history_select` (SELECT): `(user_id = auth.uid() OR is_admin(...)) AND (tenant_id IS NULL OR tenant_id = current_tenant_id())` — `tenant_id` is `NOT NULL`, so `IS NULL` branch is dead code; `is_admin(...)` is global but scoped by `tenant_id`. Conditional.
- `csv_import_history_insert` (INSERT): similar. `tenant_id` NOT NULL makes `IS NULL` dead.

### `import_batches`
- `import_batches_admin_all` (ALL): `is_admin(...) AND tenant_id = current_tenant_id()` — global admin check, but tenant-scoped. Conditional.

### `import_batch_rows`
- `import_batch_rows_admin_all` (ALL): `is_admin(...) AND tenant_id = current_tenant_id()` — global admin, tenant-scoped, but depends on an unvalidated nullable `tenant_id` column. FAIL.

---

## 4. Additional Health Observations

The global `db_health_check.sql` baseline was also run. It returned:
- `auth_rls_initplan`: **FAIL** (14 policies) — these are on Tier 1 tables (`conversations`, `events`, `groups`, `job_applications`, `jobs`, `group_posts`, `messages`) using `auth.uid()` directly inside `with_check` expressions without a subquery wrapper. Not part of the 9-table audit, but it confirms Tier 1 RLS also needs a hygiene pass before scaling.
- `duplicate_index`: **FAIL** (2 duplicate indexes) — general maintenance, not a tenant leak.

---

## 5. Gate Decision

**STOP.** Tier 2 RLS rollout should **not** begin until the P0/P1 findings are fixed and re-audited.

**Blockers:**
1. P0 cross-tenant write on `tenant_memberships`, `tenant_customizations`, `tenant_entitlements`, `tenant_feature_flags`.
2. P1 `tenant_id` tampering / tenant-wide overexposure on `profiles`.
3. P1 `import_batch_rows` cross-tenant contamination risk via unvalidated denormalized `tenant_id`.

Once Ashwin approves the fix migration(s), the recommended sequence is:
1. Apply the P0/P1 fixes in a single migration.
2. Run `db_health_check.sql` plus a targeted 9-table policy re-audit.
3. Re-run the two-tenant test suite (`Tenant A` and `Tenant B` test data must remain).
4. Only then proceed to Tier 2 child-table `EXISTS`-join RLS.

---

## 6. Next Action Required

Wait for Ashwin approval before applying any of the recommended fixes or beginning Tier 2.
