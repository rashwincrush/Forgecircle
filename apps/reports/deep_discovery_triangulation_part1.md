# ForgeCircle Deep Database Discovery — Triangulation Report (Part 1 of 3)
## Cross-Dimension Synthesis of Findings

**Date:** 2026-07-25
**Method:** Live DB queries (ForgeCircle Supabase MCP) + static codebase analysis (4 parallel subagents)
**Dimensions audited:** Schema, RLS, RPC/Auth, Roles/Modules
**Total live queries executed:** 40+
**Total subagent reports:** 4

---

## EXECUTIVE SUMMARY

The Confluence multi-tenant architecture plan (`forgecircle_unified_architecture_plan_v3.md`) is **massively stale**. The database has progressed far beyond what the plan assumes. The plan was written assuming a greenfield multi-tenant rollout; the reality is that **773 migrations** have already implemented most of P0-P7 work. The system is already in multi-tenant mode (`multi_tenant_enabled = true`), RLS is fully rolled out (246/246 tables, 960 policies), and `tenant_id` is present on ~190 of 246 tables.

However, there are **critical gaps** remaining: 8 missing Confluence plan tables, a **broken `create_institution()` function** (inserts into non-existent `status` column), a **privilege escalation vulnerability** in `is_admin_or_super_admin_or_service()` (returns true when JWT is missing), and the new role architecture (`platform_owner`, `implementation_officer`, `institute_owner`) is not yet in the live DB.

The 93 delta Jira issues (CIRCLE-722 to CIRCLE-814) need significant re-scoping: many are already done, some are partially done, and a few new critical issues need to be added.

---

## CROSS-DIMENSION FINDINGS

### Finding 1: Multi-Tenant Mode is ALREADY ENABLED (Contradicts Plan)

| Dimension | Evidence |
|-----------|----------|
| D3 (RPC) | `feature_flags.multi_tenant_enabled = true` |
| D3 (RPC) | `current_tenant_id()` checks this flag and returns real tenant_id when enabled |
| D3 (RPC) | `can_access_feature()` has full multi-tenant entitlement logic |
| D2 (RLS) | 485 policies use `current_tenant_id()`, 491 use `tenant_id` directly |
| D1 (Schema) | ~190 of 246 tables have `tenant_id` column |
| D1 (Schema) | 193 tenant_id indexes exist |
| D1 (Data) | 2 tenants exist (default + test-tenant-b), 87 tenant_memberships |

**Confluence plan assumption:** Multi-tenant mode is a FUTURE state (P7d).
**Reality:** Multi-tenant mode is the CURRENT state. The plan's P0-P7 phases are largely complete.

**Impact on Jira issues:** Any issue that assumes "enable multi_tenant_enabled" or "roll out tenant_id" is ALREADY DONE. These issues should be marked as completed or re-scoped to "verify and harden."

---

### Finding 2: RLS is FULLY ROLLED OUT (Contradicts Plan)

| Dimension | Evidence |
|-----------|----------|
| D2 (RLS) | 246/246 tables have RLS enabled |
| D2 (RLS) | 960 total policies |
| D2 (RLS) | 0 tables without RLS, 0 tables with RLS but no policies |
| D2 (Health) | `rls_enabled_no_policy: 0 PASS` |
| D2 (Health) | `for_all_missing_using: 0 PASS` |
| D2 (Health) | `auth_rls_initplan: 0 PASS` |
| D2 (Health) | `multiple_permissive: 54 PASS` (within expected threshold) |

**Confluence plan assumption:** RLS rollout is incomplete and needs to be done.
**Reality:** RLS is fully rolled out and passes all 10 health checks.

**Impact on Jira issues:** Any issue that assumes "enable RLS on table X" should be verified — most are already done. The remaining work is hardening (overlapping policies, privilege escalation fixes).

---

### Finding 3: `create_institution()` is BROKEN (New Critical Bug)

| Dimension | Evidence |
|-----------|----------|
| D3 (RPC) | Function inserts `status='active'` into `tenants` table |
| D1 (Schema) | `tenants` table has NO `status` column (verified via information_schema) |
| D3 (RPC) | Function is `SECURITY DEFINER`, callable by `authenticated` |

**Root cause:** The `create_institution()` function was written to insert a `status` column that doesn't exist on the `tenants` table. The tenants table uses `is_active` (boolean) instead. Any call to `create_institution()` will throw `column "status" of relation "tenants" does not exist`.

**Confluence plan assumption:** `create_institution()` works and needs hardening (rate limiting, approval flow).
**Reality:** The function is BROKEN and cannot create institutions at all.

**Impact:** Self-serve institution creation is completely non-functional. This is a P0 bug that must be fixed before any of the onboarding/institution issues can be addressed.

**Required fix:** Either (a) add `status` column to tenants table (aligning with Confluence plan's `tenant_status` enum), or (b) fix `create_institution()` to use `is_active = true` instead of `status = 'active'`. Option (a) is preferred as it aligns with the target architecture.

---

### Finding 4: Privilege Escalation in `is_admin_or_super_admin_or_service()` (New P0 Security)

| Dimension | Evidence |
|-----------|----------|
| D3 (RPC) | Function returns `true` when `request.jwt.claims` is NOT set |
| D2 (RLS) | Used in `tenant_memberships_write_admin` (FOR ALL policy) |
| D2 (RLS) | Used in `tenant_entitlements_write_admin` (FOR ALL policy) |
| D2 (RLS) | Used in `tenants_write_admin` (FOR ALL policy) |

**Root cause:** The function checks `has_jwt := current_setting('request.jwt.claims', true) IS NOT NULL`. If JWT claims are not set (e.g., direct DB access, certain edge function contexts, or anon requests that bypass JWT), it returns `true` — granting FULL ADMIN ACCESS to tenants, tenant_memberships, and tenant_entitlements.

**Impact:** Any code path that executes SQL without JWT claims (service role bypass, edge functions, cron jobs, direct psql) gets unrestricted admin access to tenant management tables. This is a privilege escalation vulnerability.

**Required fix:** The function should default to `false` when JWT is missing, not `true`. The current logic appears to be a workaround for service_role access, but it's overly permissive.

---

### Finding 5: `can_access_feature()` is NOT Enforced at RLS Level

| Dimension | Evidence |
|-----------|----------|
| D3 (RPC) | `can_access_feature()` exists and is comprehensive (admin bypass, feature flag, entitlement, role permission) |
| D2 (RLS) | `can_access_feature` used in **0** RLS policies |
| D3 (Data) | `feature_access_audit` table has **0 rows** (function never called in production?) |

**Root cause:** The entitlement checking function `can_access_feature()` exists and has full logic for multi-tenant feature gating, but it's not referenced in ANY RLS policy. This means:
- Feature entitlements are NOT enforced at the database level
- A user with a valid tenant membership can access all tables regardless of their tenant's package
- The function may only be called from frontend code (if at all)

**Confluence plan assumption:** Feature entitlements are enforced via `can_access_feature()` in RLS.
**Reality:** The function exists but is not wired into RLS policies. Entitlement enforcement is either missing or done only at the frontend level (easily bypassed).

**Impact:** Any issue related to "enforce entitlements" or "gate features by package" is NOT DONE at the database level, despite the function existing.

**Required fix:** Add `can_access_feature('feature_key')` checks to RLS policies on feature-gated tables, OR ensure the frontend consistently calls `can_access_feature()` before rendering feature UI.

---

### Finding 6: Feature Catalog Sync is INCOMPLETE

| Dimension | Evidence |
|-----------|----------|
| D1 (Data) | `feature_catalog` has 30 entries (18 ready + 12 planned language packs) |
| D4 (Modules) | 16 frontend modules have `manifest.json` files |
| D4 (Modules) | Only 1 of 16 modules (`companies_enabled`) is synced to DB catalog |
| D1 (Data) | `feature_dependencies` has 41 rows (all "recommends", 0 "requires") |
| D1 (Data) | `feature_role_permissions` has 105 rows across 6 roles |

**Root cause:** The feature catalog sync mechanism (manifest.json → feature_catalog DB table) has only been run for 1 module. The remaining 15 modules have manifests but no DB catalog entries. This means:
- `can_access_feature()` can't properly gate features that aren't cataloged
- The `uncatalogued_global_enabled` fallback in `can_access_feature()` means uncatalogued features are ALLOWED by default (security risk)

**Impact:** Feature gating is incomplete. Uncatalogued features bypass the entitlement check entirely.

**Required fix:** Run the feature catalog sync script for all 16 modules. Add a CI check that verifies all manifests are synced.

---

### Finding 7: Default Tenant Has 3 Base Packages (Data Integrity Issue)

| Dimension | Evidence |
|-----------|----------|
| D1 (Data) | `tenant_entitlements` for default tenant: starter (active), growth (active), enterprise (active) + 4 language add-ons |
| D3 (RPC) | `assign_tenant_entitlement()` doesn't enforce "one base package per tenant" |
| D1 (Data) | `test-tenant-b` has only starter (correct) |

**Root cause:** The `assign_tenant_entitlement()` function checks for duplicate entitlements per package, but doesn't enforce that a tenant can only have ONE base package (non-addon). The default tenant has 3 base packages active simultaneously, which is logically inconsistent.

**Impact:** `get_entitled_features()` will return the UNION of all 3 packages' features, meaning the default tenant gets ALL features. This masks entitlement bugs during testing.

**Required fix:** Add a constraint in `assign_tenant_entitlement()` that deactivates existing base packages when a new base package is assigned. Clean up the default tenant's duplicate entitlements.

---

### Finding 8: Template Packs are ALL PUBLISHED (Contradicts Plan)

| Dimension | Evidence |
|-----------|----------|
| D1 (Data) | 6 template_packs: engineering, generic, law, management, marine, medical — ALL `status='published'`, `is_active=true` |
| D1 (Data) | module_templates: generic=6, engineering=2, management=1, medical=1, law=0, marine=0 |

**Confluence plan assumption:** Only generic pack is published; the other 5 return zero module templates.
**Reality:** All 6 packs are published, but module_templates are thin (generic has 6, others have 0-2).

**Impact:** The plan's "publish 5 discipline packs" issues are ALREADY DONE (packs are published). The remaining work is populating module_templates for each discipline.

---

### Finding 9: Legacy Role Columns Still Exist on profiles (Partial P3 Migration)

| Dimension | Evidence |
|-----------|----------|
| D1 (Schema) | `profiles` has: `role` (app_role_enum), `is_mentor`, `is_employer`, `is_admin`, `primary_role`, `account_type` |
| D4 (Roles) | Frontend `roles.js` uses only `role` enum (6 values) |
| D4 (Roles) | `app_role_enum` has 7 values including `_deprecated_mentor` |
| D1 (Data) | 87 profiles: alumni=23, student=17, employer=14, super_admin=11, admin=11, placement_officer=11 |

**Confluence plan assumption:** P3 migrates from legacy role columns to capability model.
**Reality:** The capability columns (`is_mentor`, `is_employer`, `is_admin`, `primary_role`, `account_type`) coexist with the `role` enum. The migration is PARTIAL — both systems are in use. The `_deprecated_mentor` enum value still exists but is not used.

**Impact:** Role checks are inconsistent — some code checks `role`, some checks `is_mentor`/`is_employer`. This creates ambiguity and potential security gaps.

**Required fix:** Complete the P3 migration by removing legacy columns or documenting that they're derived from `role`.

---

### Finding 10: New Role Architecture is NOT in Live DB

| Dimension | Evidence |
|-----------|----------|
| D4 (Roles) | `platform_owner`, `implementation_officer`, `institute_owner` NOT in `app_role_enum` |
| D4 (Roles) | These roles exist only in V2 blueprint (`supabase/schema_blueprints/forgecircle_v2/`) |
| D3 (RPC) | `is_platform_owner()`, `is_implementation_officer()`, `is_institute_owner()` functions DO NOT EXIST |
| D3 (RPC) | `is_platform_admin()` EXISTS but checks `current_role_text() = 'super_admin'` (not platform_owner) |
| D1 (Schema) | `platform_memberships` table DOES NOT EXIST |
| D1 (Schema) | `tenant_memberships.role` uses text (7 values: member, alumni, student, employer, admin, super_admin, placement_officer) — NOT the planned `tenant_role` enum |

**Confluence plan assumption:** New roles (platform_owner, implementation_officer, institute_owner) are implemented.
**Reality:** These roles exist only in the V2 blueprint, not in the live DB. The current system uses the legacy `app_role_enum` + `tenant_memberships.role` (text).

**Impact:** All Jira issues related to "implement platform_owner role" or "create implementation_officer role" are NOT DONE. These are genuine remaining work items.

---

### Finding 11: 8 Missing Confluence Plan Tables

| Table | Status | Impact |
|-------|--------|--------|
| `platform_memberships` | MISSING | Platform-level role assignment can't work |
| `platform_permission_bundles` | MISSING | Platform permission grouping not available |
| `support_access_sessions` | MISSING | Support staff can't get scoped tenant access |
| `employer_tenant_links` | MISSING | Employers can't be linked to multiple tenants |
| `permission_catalog` | MISSING | No centralized permission registry |
| `role_catalog` | MISSING | No centralized role registry |
| `tenant_seat_pools` | MISSING | Seat counting/max_users enforcement not available |
| `user_module_restrictions` | MISSING | Module-level restrictions can't be applied |
| `pending_institution_requests` | MISSING | No approval queue for self-serve institutions |
| `onboarding_sessions` | MISSING | No structured onboarding session tracking (profiles has onboarding columns but no sessions table) |

**Confluence plan assumption:** These tables need to be created.
**Reality:** Confirmed — none of these tables exist in the live DB. These are genuine remaining work items.

**Note:** `feature_access_audit` and `user_sessions` DO exist (not on the plan's list but related).

---

### Finding 12: Missing Enum Types

| Enum | Status | Current Alternative |
|------|--------|---------------------|
| `tenant_status` | MISSING | `tenants.is_active` (boolean) |
| `tenant_role` | MISSING | `tenant_memberships.role` (text) |
| `entitlement_status` | MISSING | `tenant_entitlements.status` (text, values: 'active') |
| `package_tier` | MISSING | `packages.tier_order` (integer) |
| `onboarding_status` | MISSING | `profiles.onboarding_completed_at` + `onboarding_skipped` |
| `institution_status` | MISSING | N/A (institutions use tenants table) |
| `seat_type` | MISSING | N/A (no seat pools) |
| `permission_action` | MISSING | `feature_role_permissions.permission_key` (text) |
| `feature_readiness` | MISSING | `feature_catalog.readiness_status` (text, values: 'ready', 'planned') |

**Confluence plan assumption:** These enums need to be created.
**Reality:** Confirmed — none of these enums exist. The system uses text/boolean alternatives. These are genuine remaining work items, but some may be optional (text columns work, just lack DB-level constraint enforcement).

---

### Finding 13: 622 SECURITY DEFINER Functions Callable by Authenticated

| Dimension | Evidence |
|-----------|----------|
| D3 (RPC) | 869 total SECURITY DEFINER functions |
| D2 (Advisor) | 622 SD functions callable by `authenticated` role via REST API |
| D2 (Health) | `anon_executable_sd: 0 PASS` (anon can't call them) |
| D2 (Health) | `anon_executable_non_sd: 0 PASS` |

**Root cause:** The `authenticated` role has EXECUTE permission on 622 SECURITY DEFINER functions. While anon access is properly revoked, any authenticated user can call these functions. Many of these functions have internal authorization checks (e.g., `require_super_admin()`), but not all do.

**Impact:** This is a large attack surface. Each of the 622 functions needs to be reviewed to ensure it has proper internal authorization checks. The `create_institution()` function is an example of one that DOESN'T have proper checks (any authenticated user can call it, though it's currently broken).

**Required fix:** Audit all 622 SD functions for internal authorization checks. Revoke `authenticated` EXECUTE on functions that should only be callable by specific roles.

---

### Finding 14: `tenants_select_own_or_default` Hardcoded Default Tenant Access

| Dimension | Evidence |
|-----------|----------|
| D2 (RLS) | Policy: `(id = current_tenant_id()) OR (id = '00000000-0000-0000-0000-000000000001'::uuid) OR is_tenant_admin()` |
| D1 (Data) | Default tenant ID: `00000000-0000-0000-0000-000000000001` |

**Root cause:** The RLS policy on `tenants` allows ANY authenticated user to SELECT the default tenant (`00000000-0000-0000-0000-000000000001`), regardless of their actual tenant membership. This is a hardcoded fallback for backwards compatibility with the single-tenant era.

**Impact:** Any user from any tenant can see the default tenant's details (name, slug, plan, settings). This is a minor information disclosure, not a critical vulnerability, but it violates strict tenant isolation.

**Required fix:** Remove the hardcoded default tenant ID from the policy, or make it conditional on `multi_tenant_enabled = false`.

---

### Finding 15: `fc_tenant_visible()` Has NULL Fallback to Default Tenant

| Dimension | Evidence |
|-----------|----------|
| D3 (RPC) | `fc_tenant_visible(p_tenant_id)`: `COALESCE(p_tenant_id, '00000000-0000-0000-0000-000000000001'::uuid) = current_tenant_id()` |
| D2 (RLS) | Used in 8+ profiles SELECT policies |

**Root cause:** When `p_tenant_id` is NULL, the function falls back to the default tenant ID. This means rows with `tenant_id = NULL` are treated as belonging to the default tenant, and are visible to users whose `current_tenant_id()` matches the default.

**Impact:** Rows with NULL tenant_id (if any exist) are visible to default tenant users. This is a data isolation risk if NULL tenant_id rows exist in tenant-scoped tables.

**Required fix:** Ensure all tenant-scoped tables have `tenant_id NOT NULL` constraints. Remove the COALESCE fallback or make it conditional.

---

## HEALTH CHECK STATUS

All 10 checks from `supabase/scripts/db_health_check.sql` PASS:

| Check | Expected | Actual | Status |
|-------|----------|--------|--------|
| auth_rls_initplan | 0 | 0 | PASS |
| multiple_permissive | 54 | 54 | PASS |
| no_primary_key | 0 | 0 | PASS |
| unindexed_fk | 0 | 0 | PASS |
| duplicate_index | 0 | 0 | PASS |
| anon_executable_sd | 0 | 0 | PASS |
| anon_executable_non_sd | 0 | 0 | PASS |
| rls_enabled_no_policy | 0 | 0 | PASS |
| for_all_missing_using | 0 | 0 | PASS |
| placement_officer_in_is_admin_like | 1 | 1 | PASS |

**Note:** The health check script does NOT cover the new findings (create_institution bug, is_admin_or_super_admin_or_service privilege escalation, can_access_feature not in RLS, feature_catalog sync gaps). These should be added to the health check script.

---

## SECURITY ADVISOR SUMMARY

| Category | Count | Severity |
|----------|-------|----------|
| authenticated_security_definer_function_executable | 622 | WARN |
| unused_index | 270 | INFO |
| multiple_permissive_policies | 163 | INFO |
| no_primary_key | 2 | INFO (archive schema) |
| function_search_path_mutable | 1 | WARN |
| rls_policy_always_true | 1 | WARN (security_events INSERT) |
| auth_leaked_password_protection | 1 | WARN |

**Note:** The 622 SD function warnings and 163 multiple permissive policies are the most significant. The health check script's `multiple_permissive: 54` is a more precise count (it filters by cmd and permissive flag), while the advisor's 163 is a broader count.

---

*End of Part 1. See Part 2 for the Transition Map (current state → target state).*
