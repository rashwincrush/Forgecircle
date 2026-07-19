# FADOS Gate 1 Validation & ClaimSafety Reconciliation

**Scope:** Validate the previously implemented Gate 1 multi-tenant foundation through a four-step FADOS reverse-engineering and claim-to-evidence audit. No code changes were made in this session.

**Date:** 2026-07-18
**Project:** ForgeCircle (`PROJ-FORGECIRCLE`)
**Supabase project:** `sjksibkuxvduuuvakwqx` (Alumni-Standalone)
**Audit mode:** Discovery / claim reconciliation only

---

## 1. Scope Freeze Block

| Item | Status |
|---|---|
| Audit Gate 1 changes only | Frozen |
| Edit application code | Not in scope |
| Run migrations or deploy | Not in scope |
| Update `multi_tenant_enabled` | Not in scope (remains `false`) |
| Produce claim-safe report | In scope |

---

## 2. Executive Verdict

Gate 1's **single-tenant** behavior is verified and intact:

- `current_tenant_id()` returns the default tenant when `multi_tenant_enabled = false`.
- `is_tenant_admin()` works per-tenant.
- `db_health_check.sql` is **10/10 PASS**.
- `useFeatureFlag.js` lint/build passes.
- Cross-tenant `SELECT` isolation holds in the tested scenario.

Gate 1 is **not ready to enable `multi_tenant_enabled`**. Multiple P0/P1 gaps remain that would block signups, leak data across tenants, or deny tenant admins access to features. The next action is a hardening pass before Gate 2.

**Allowed claim:** "Gate 1 single-tenant foundation is verified and healthy; multi-tenant mode must remain disabled until the gaps in this report are fixed and re-verified."

**Forbidden claims:** "Multi-tenant is secure/ready", "Gate 1 is complete", "No cross-tenant risks", "can_access_feature honors tenant admins".

---

## 3. Step 1 — Claim-to-Evidence Audit

### 3.1 Commit message and applied log claims

| Claim | Evidence | Verdict |
|---|---|---|
| `tenant_memberships.is_default` added, NOT NULL, all rows true | `is_default` is `NO` / default `false`; 82/82 rows `true`; partial unique index exists | **Proven** |
| `current_tenant_id()` returns default tenant when `multi_tenant_enabled=false` | Direct query returns `00000000-0000-0000-0000-000000000001` | **Proven** |
| `is_tenant_admin()` true for admin membership in second tenant | Transaction test: `is_tenant_admin()` = `true` for a user with second-tenant `admin` membership | **Proven** |
| RESTRICTIVE `profiles_tenant_scope` RLS added | Policy exists with `USING` / `WITH CHECK` matching migration | **Proven** |
| `handle_new_user_tenant_membership` aligned with `profiles.tenant_id` | Live function uses `COALESCE(NEW.tenant_id, v_default_tenant)` | **Proven** |
| `db_health_check.sql` 10/10 PASS | Ran full script; all 10 checks PASS | **Proven** |
| Cross-tenant `SELECT` denied | Transaction test: user B in tenant 2 sees only 1 profile | **Proven** (SELECT path) |
| `useFeatureFlagChecker()` refactored to call `can_access_feature()` RPC | `apps/web/src/hooks/useFeatureFlag.js` calls `supabase.rpc('can_access_feature', ...)` | **Proven** |
| `useFeatureFlagChecker()` lint/build pass | `pnpm lint` in `apps/web`: 0 errors, 42 warnings | **Proven** |
| `can_access_feature` returns `true` for enabled features for real user | Direct RPC test in single-tenant: `directory_enabled` = `true` | **Proven** |
| `multi_tenant_enabled` remains `false` | `feature_flags` row `enabled = false` | **Proven** |
| `can_access_feature` combines global flag + tenant entitlement + role permission | Partial: global flag and tenant entitlement are checked; role permission is checked but uses `profiles.role`, not `tenant_memberships.role` | **Contradicted** (see P1 gap) |
| `profiles_tenant_scope` allows `tenant_id IS NULL` "during the transition" | The policy text still contains `OR tenant_id IS NULL` | **Proven** (but creates a P0 security gap) |

### 3.2 `README_ACTIVE_CHAIN.md` / REMOVED-aligned claims

| Claim | Evidence | Verdict |
|---|---|---|
| When `multi_tenant_enabled = true`, isolation is automatic | `current_tenant_id()` resolves from `tenant_memberships`; RLS uses `fc_tenant_visible` | **Conditionally proven** (mechanism exists; enforcement gaps remain) |
| Flip to `true` only after signup trigger creates default-tenant memberships | `handle_new_user_tenant_membership` creates a membership, but **new user profile INSERT fails `profiles_tenant_scope` in multi-tenant test** | **Contradicted / blocked** |
| `can_access_feature` resolution order: global flag → entitlement → role permission | Function order is correct, but the admin bypass and role check both use `profiles.role` | **Contradicted** for multi-tenant admin/tenant role |

---

## 4. Step 2 — Code-to-DB Alignment

| Migration file (archived) | Live DB object | Aligned? |
|---|---|---|
| `20260717_223517_fc_gate1_tenant_resolver_and_profiles_rls.sql` | `current_tenant_id()`, `is_tenant_admin()`, `trg_ensure_default_membership`, `trg_profiles_set_tenant_id`, `profiles_tenant_scope`, `idx_profiles_tenant_id` | Yes |
| `20260717_224000_fc_gate1_fix_default_membership_trigger.sql` | `handle_new_user_tenant_membership()` (first version) | Superseded by next migration |
| `20260717_224100_fc_gate1_fix_handle_new_user_membership.sql` | `handle_new_user_tenant_membership()` (uses `NEW.tenant_id`) | Yes |
| `20260717_224500_fc_gate1_db_health_remediation.sql` | `_migration_staging` RLS disabled; `anon` has 0 executable public functions; `multiple_permissive` = 70; `auth_rls_initplan` = 0 | Yes |

`applied_migrations_log.sql` contains the exact applied SQL for all four Gate 1 migrations. `supabase/migrations/README_ACTIVE_CHAIN.md` correctly lists them as archived. No live-vs-migration drift was found for the objects above.

---

## 5. Step 3 — Runtime Verification

### 5.1 Verified behaviors

| Test | Result | Evidence source |
|---|---|---|
| `current_tenant_id()` in single-tenant | `00000000-0000-0000-0000-000000000001` | `execute_sql` direct query |
| `is_tenant_admin()` for second-tenant admin | `true` | `execute_sql` transaction |
| `is_tenant_admin()` for second-tenant non-admin | `false` | Inferred from function definition + above test |
| `db_health_check.sql` | 10/10 PASS | Ran full `WITH checks` script |
| `can_access_feature('directory_enabled')` real user, single-tenant | `true` | `execute_sql` direct query |
| `can_access_feature('nonexistent_flag')` | `false` | `execute_sql` direct query |
| Cross-tenant `SELECT` (user B in tenant 2) | Only own profile visible (count = 1) | `execute_sql` transaction |
| `tenant_memberships.is_default` | `NOT NULL`, default `false`, 82/82 `true`, unique partial index | `information_schema` + `pg_indexes` |
| `profiles.tenant_id` backfill | 0 NULL out of 82 rows | Direct count |
| `multi_tenant_enabled` | `false` | `feature_flags` query |

### 5.2 Tool caveat

The `execute_sql` MCP connection runs as the `postgres` owner. `SET LOCAL ROLE authenticated` sets `current_user` and `auth.uid()` and applies RLS for **some** paths, but it does **not** reproduce real `authenticated` table privileges (`authenticated` lacks `SELECT` on `profiles` per `pg_catalog`, yet `SELECT` succeeds in the tool). DML RLS enforcement is also inconsistent (some `UPDATE` statements succeeded that should have been denied). Therefore:

- SELECT/isolation tests were cross-checked against policy definitions.
- DML denial tests were treated as **indicative, not definitive**, and the actual risk was derived from the policy `WITH CHECK` / `USING` expressions.

---

## 6. Step 4 — Missing Layers & Downstream Impact

### 6.1 P0 — Ship blockers (do not enable `multi_tenant_enabled`)

| # | Gap | Evidence | Why it blocks |
|---|---|---|---|
| P0-1 | **New user profile INSERT fails `profiles_tenant_scope` when `multi_tenant_enabled = true`** | `execute_sql` transaction with a brand-new user (no membership) returned `ERROR: new row violates row-level security policy "profiles_tenant_scope" for table "profiles"` | Signups break the moment `multi_tenant_enabled` is flipped. |
| P0-2 | **`profiles_tenant_scope` `WITH CHECK` allows `tenant_id IS NULL`** | `pg_policies` shows `WITH CHECK (tenant_id = current_tenant_id() OR tenant_id IS NULL)` | A user in tenant 2 can `UPDATE` their profile to `tenant_id = NULL`; `fc_tenant_visible(NULL)` treats it as the default tenant, so default-tenant users may see it. Cross-tenant leak. |
| P0-3 | **`can_access_feature` admin bypass ignores `tenant_memberships.role`** | Direct RPC test: user with `tenant_memberships.role = 'admin'` and `profiles.role = 'alumni'` got `is_tenant_admin() = true` but `can_access_feature(...) = false` | Institution/tenant admins cannot access features they should manage. |

### 6.2 P1 — High priority before production multi-tenant

| # | Gap | Evidence | Impact |
|---|---|---|---|
| P1-1 | **`can_access_feature` grants `true` when `current_tenant_id()` is NULL in multi-tenant** | Function source: `IF v_tenant_id IS NULL THEN v_result := true; v_reason := 'no_tenant_context';` | Any user without a default membership can access features in multi-tenant mode. |
| P1-2 | **`current_tenant_id()` does not check `is_active`** | Function source: `WHERE tm.user_id = auth.uid() AND tm.is_default = true` (no `is_active` filter) | A deactivated default membership still resolves a tenant. |
| P1-3 | **Data integrity: new user's profile may have `tenant_id = NULL` while membership points to default tenant** | Trigger order: `profiles_set_tenant_id` (BEFORE INSERT) runs before `handle_new_user_tenant_membership` (AFTER INSERT); `current_tenant_id()` may be NULL at insert time | `profiles.tenant_id` can drift from `tenant_memberships.tenant_id`. |
| P1-4 | **`useFeatureFlagChecker` fail-open fallback can flash routes enabled then disabled** | Hook returns `legacyEnabled(flag)` while RPC is loading; if legacy is `true` and RPC returns `false`, route renders then hides | UX flicker and possible action-before-deny race. |

### 6.3 P2 — Medium priority

| # | Gap | Evidence | Impact |
|---|---|---|---|
| P2-1 | **`useFeatureFlagChecker` caches grow without bound and queue is never cleared** | `requestedRef`, `fetchedRef`, `accessCache`, `requestQueue` are only appended, never pruned | Memory leak for apps with many flags or long-lived sessions. |
| P2-2 | **Three overlapping feature-access hooks (`useFeatureFlag`, `useCanAccessFeature`, `useFeatureAccessChecker`) with different fallback logic** | `useFeatureFlag.js` and `useFeatureAccess.js` both call `can_access_feature` and both have legacy fallbacks | Inconsistent gating behavior across the app. |
| P2-3 | **`can_access_feature` audit table `feature_access_audit` has no retention or partitioning** | Table exists; no rotation routine found | Unbounded growth. |
| P2-4 | **`can_access_feature` in single-tenant ignores `feature_role_permissions`** | Function returns `true` for catalogued features as soon as `multi_tenant_enabled = false` | Fine for single-tenant, but inconsistent with `README_ACTIVE_CHAIN.md` resolution order. |

### 6.4 P3 — Low priority / documentation

| # | Gap | Evidence |
|---|---|---|
| P3-1 | `useFeatureFlagChecker` comment "routes do not flash disabled" is inaccurate | Code returns legacy value while loading; can flash enabled → disabled. |
| P3-2 | `README_ACTIVE_CHAIN.md` `can_access_feature` resolution order omits the single-tenant bypass and global admin bypass | README vs function source mismatch. |

---

## 7. Invariant Ledger

| Invariant | Intended enforcement | Current enforcement | Gap |
|---|---|---|---|
| One default membership per user | `idx_tenant_memberships_default_per_user` + `trg_ensure_default_membership` | Same | Verified |
| `profiles.tenant_id` is never NULL after backfill | `trg_profiles_set_tenant_id` + `profiles_tenant_scope` | `WITH CHECK` still allows NULL | P0-2 |
| A user's `current_tenant_id()` equals their default `tenant_memberships.tenant_id` | `current_tenant_id()` | Verified for existing users; new-user insert path is broken | P0-1 / P1-3 |
| Tenant admin can access tenant-administrable features | `can_access_feature` | Uses `profiles.role`, not `tenant_memberships.role` | P0-3 |
| Users without tenant context cannot access multi-tenant features | `can_access_feature` | Returns `true` when `current_tenant_id()` is NULL | P1-1 |
| Cross-tenant `profiles` visibility is denied | `profiles_tenant_scope` + `fc_tenant_visible` | SELECT path verified; UPDATE/INSERT `NULL` bypass exists | P0-2 |

---

## 8. ClaimSafety Checkpoint

```text
What is proven:
  - Single-tenant behavior is preserved and verified.
  - `db_health_check.sql` is 10/10 PASS.
  - `tenant_memberships.is_default`, `current_tenant_id()`, `is_tenant_admin()`,
    `profiles_tenant_scope`, and `handle_new_user_tenant_membership` match the
    archived migrations and are present in the live DB.
  - `useFeatureFlagChecker()` correctly calls `can_access_feature()`; lint passes.

What is assumed:
  - Cross-tenant UPDATE/DELETE/INSERT denial will behave as the policy text says
    in real Supabase clients (the MCP tool does not reliably replicate
    authenticated privileges/RLS for DML).

What is unknown:
  - Exact real-world `authenticated` table grant state for `profiles` (the tool
    bypasses `SELECT` privilege checks).

What is contradicted:
  - "can_access_feature checks role permission" is only true for the global
    `profiles.role`; tenant membership admin role is not honored.
  - "Flip multi_tenant_enabled after signup trigger is ready" is contradicted by
    the new-user INSERT RLS failure in multi-tenant test.
  - "profiles_tenant_scope is secure for multi-tenant" is contradicted by the
    `tenant_id IS NULL` bypass.

What is not tested:
  - Full route-level E2E with `useFeatureFlagChecker`.
  - UI flicker/render behavior under slow RPC.

What is blocked:
  - Enabling `multi_tenant_enabled` until P0/P1 gaps are fixed.

Allowed claim:
  "Gate 1 single-tenant foundation is verified and healthy. Multi-tenant mode
   must remain disabled until the P0/P1 gaps in the FADOS report are fixed and
   re-verified."

Forbidden claim:
  - "Gate 1 is complete."
  - "Multi-tenant is secure / production-ready."
  - "can_access_feature honors tenant admins."
  - "No cross-tenant data leakage risk."

Next action:
  1. Produce a hardening plan for P0/P1 gaps.
  2. Fix P0-1 (new-user INSERT in multi-tenant), P0-2 (remove `tenant_id IS NULL`
     bypass with safe fallback), and P0-3 (tenant-admin access in can_access_feature).
  3. Re-run this four-step validation and `db_health_check.sql`.
  4. Only then consider enabling `multi_tenant_enabled` in staging.

Gate tag: [CONDITIONAL — Gate 1 single-tenant foundation verified; multi-tenant blocked by P0/P1 gaps]
```

---

## 9. Recommended Hardening Sequence

1. **Permissions / role matrix (Stage B)**
   - Decide whether `can_access_feature` admin bypass should be:
     - global `profiles.role` only, or
     - global `profiles.role` **OR** `is_tenant_admin()`.
   - Decide whether `feature_role_permissions` role should be `profiles.role` or `tenant_memberships.role` in multi-tenant.

2. **Security / RLS fixes (Stage C)**
   - Change `profiles_tenant_scope` `WITH CHECK` to `tenant_id = current_tenant_id()` (no NULL bypass).
   - Ensure `trg_profiles_set_tenant_id` sets `tenant_id` to a safe default when `current_tenant_id()` is NULL, or move membership creation before the `WITH CHECK`.
   - Add `is_active` filter to `current_tenant_id()`.
   - Fix `can_access_feature` to deny when `current_tenant_id()` is NULL in multi-tenant.

3. **Data integrity (Stage D)**
   - Add `NOT NULL` constraint on `profiles.tenant_id` (after the NULL path is closed).
   - Backfill / reconcile any existing NULL `tenant_id` rows.

4. **Frontend hardening (Stage F)**
   - Make `useFeatureFlagChecker` fail-closed while loading or expose a loading state to route consumers.
   - Clear / bound caches and request queues.

5. **E2E proof (Stage H)**
   - End-to-end signup flow in multi-tenant mode.
   - Cross-tenant SELECT/UPDATE/DELETE/INSERT denial.
   - Tenant admin feature access.

6. **Release evidence (Stage L/M)**
   - Re-run `db_health_check.sql`.
   - Capture `can_access_feature` and RLS denial evidence in staging.

---

## 10. Files Referenced

- `apps/web/src/hooks/useFeatureFlag.js`
- `apps/web/src/hooks/useFeatureAccess.js`
- `supabase/migrations_legacy_archived/20260717_223517_fc_gate1_tenant_resolver_and_profiles_rls.sql`
- `supabase/migrations_legacy_archived/20260717_224000_fc_gate1_fix_default_membership_trigger.sql`
- `supabase/migrations_legacy_archived/20260717_224100_fc_gate1_fix_handle_new_user_membership.sql`
- `supabase/migrations_legacy_archived/20260717_224500_fc_gate1_db_health_remediation.sql`
- `supabase/applied_migrations_log.sql`
- `supabase/migrations/README_ACTIVE_CHAIN.md`
- `supabase/scripts/db_health_check.sql`

---

*Generated by Devin as part of the Gate 1 FADOS validation. No source code or database schema was modified in this session.*
