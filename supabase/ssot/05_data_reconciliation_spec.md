# Data Reconciliation Specification

**Status:** Draft — Phase 0A
**Purpose:** Define the checks that must pass before, during, and after data migration from `public` to `forgecircle_ssot`. No cutover without these passing.

## 1. Pre-migration baseline (capture from live `public`)

For every table being migrated, capture:

| Metric | Query | Purpose |
|---|---|---|
| Row count | `SELECT COUNT(*) FROM public.{table}` | Baseline for post-migration verification |
| Primary key coverage | `SELECT COUNT(*) - COUNT(pk) FROM public.{table}` | Must be 0 (no NULL PKs) |
| Unique constraint violations | Per unique index check | Must be 0 |
| FK orphan count | Per FK relationship | Must be 0 (or recorded as exception) |
| `tenant_id` NULL count (tenant tables) | `SELECT COUNT(*) FROM public.{table} WHERE tenant_id IS NULL` | Must be 0 for tenant-owned roots |
| `created_at` NULL count | `SELECT COUNT(*) FROM public.{table} WHERE created_at IS NULL` | Audit completeness |
| `updated_at` NULL count | `SELECT COUNT(*) FROM public.{table} WHERE updated_at IS NULL AND created_at < now() - interval '1 day'` | Audit completeness |

## 2. Authorization-specific reconciliation

### 2.1 `profiles` table
| Check | Expected | Action if fails |
|---|---|---|
| Every `profiles.id` has a matching `auth.users.id` | 0 orphans | Record exception |
| `profiles.role` values are all in `app_role_enum` | 0 invalid | Record exception |
| `profiles.role` vs `tenant_memberships.tenant_role` match (per reconciliation table) | 25 known mismatches (25 rows, 25 unique users, 1 tenant) | Resolve per `03_split_brain_reconciliation.md`. Do NOT update `profiles.role` — resolve `tenant_role` only. |
| `profiles.is_admin` is consistent with `profiles.role IN ('admin','super_admin')` | 0 inconsistencies | Fix data |
| `profiles.tenant_id` is NOT NULL for tenant-scoped users | 0 NULLs (except platform-only users) | Record exception |

### 2.2 `platform_memberships` table
| Check | Expected | Action if fails |
|---|---|---|
| Every `user_id` exists in `profiles` | 0 orphans | Fix data |
| `platform_role` is in `platform_role_enum` | 0 invalid | Record exception |
| `is_active = true` count | 22 (verified) | Baseline |
| No duplicate `(user_id, platform_role)` with `is_active = true` | 0 duplicates | Fix data |

### 2.3 `tenant_memberships` table
| Check | Expected | Action if fails |
|---|---|---|
| Every `user_id` exists in `profiles` | 0 orphans | Fix data |
| Every `tenant_id` exists in `tenants` | 0 orphans | Fix data |
| `tenant_role` is in `tenant_role_enum` | 0 invalid | Record exception |
| `role` (text) is in allowed set | 0 invalid | Record exception |
| `role` (text) vs `tenant_role` (enum) consistency | Known mismatches | Resolve per reconciliation |
| No duplicate `(user_id, tenant_id)` with `is_active = true` | 0 duplicates | Fix data |
| `is_default = true` count per user | Exactly 1 per user | Fix data |

### 2.4 `role_catalog` / `permission_catalog` / `role_permissions`
| Check | Expected | Action if fails |
|---|---|---|
| `role_catalog` row count | 16 (verified) | Baseline |
| `permission_catalog` row count | 43 (verified) | Baseline |
| `role_permissions` row count | 53 (verified) | Baseline |
| Every `role_permissions.role_id` exists in `role_catalog` | 0 orphans | Fix data |
| Every `role_permissions.permission_id` exists in `permission_catalog` | 0 orphans | Fix data |

## 3. Post-migration verification (in `forgecircle_ssot` before promotion)

For every migrated table:

| Check | Query | Expected |
|---|---|---|
| Row count matches baseline | `SELECT COUNT(*) FROM forgecircle_ssot.{table}` | Equals pre-migration count |
| PK coverage | Same as pre-migration | 0 NULL PKs |
| FK integrity | `ALTER TABLE ... CONSTRAINT ... NOT VALID` then validate | All valid |
| Unique constraints | Same as pre-migration | 0 violations |
| `tenant_id` NOT NULL (tenant tables) | Same as pre-migration | 0 NULLs |
| RLS enabled | `SELECT relrowsecurity FROM pg_class WHERE relname = '{table}'` | true |
| RLS policies present | `SELECT COUNT(*) FROM pg_policies WHERE schemaname='forgecircle_ssot' AND tablename='{table}'` | > 0 |
| No legacy auth in policies | `SELECT COUNT(*) FROM pg_policies WHERE schemaname='forgecircle_ssot' AND (qual ~ 'profiles\.role' OR with_check ~ 'profiles\.role')` | 0 |

## 4. Two-tenant isolation test (in `forgecircle_ssot`)

After data migration, run the V2 blueprint's `two_tenant_tests.sql` adapted for `forgecircle_ssot`:

1. Create test users in tenant A and tenant B
2. As tenant A user, attempt to read tenant B data → must fail
3. As tenant B user, attempt to read tenant A data → must fail
4. As platform_owner, attempt to read tenant A data without support_access_session → must fail
5. As platform_owner with active support_access_session, read tenant A data → must succeed (audited)
6. As tenant admin, assign roles within tenant → must succeed
7. As tenant admin, assign platform roles → must fail
8. As platform_owner, assign platform roles → must succeed
9. As tenant user with no entitlement, access gated feature → must fail
10. As tenant user with entitlement, access gated feature → must succeed

## 5. Cutover-day reconciliation (post-promotion)

| Check | Expected |
|---|---|
| All 7 zero-count gates pass | 0/0/0/0/0/0/0 |
| Total row count across all tables matches pre-migration | Match |
| Realtime publication has 14 members | 14 |
| Cron jobs are active and referencing correct schema | 26 active |
| Storage policies have 0 `profiles.role` references | 0 |
| Application can login as all 5 role types | All succeed |
| No cross-tenant data leaks in smoke test | 0 leaks |

## 6. Migration exception register

Any check that fails must be recorded in the migration exception register with:
- Table name
- Check that failed
- Row count affected
- Sample row IDs
- Adjudication decision (fix data / accept as exception / block migration)
- Ashwin sign-off for accepted exceptions
