# Phase B: Authorization Kernel — Build Record

**Status:** COMPLETE
**Built:** 2026-07-26
**Schema:** `forgecircle_ssot` (target SSOT, secured — only `service_role` has USAGE by default; `authenticated` granted USAGE + SELECT on reference tables + EXECUTE on helpers)
**ADR:** Option 2 (`institute_owner` > `tenant_admin` > `admin`)

## Purpose

The authorization kernel is the foundational layer of the target SSOT schema. All domain modules (tables, functions, RLS policies, Edge Functions) will depend on this kernel rather than bring legacy role logic into `forgecircle_ssot`.

Per the founder directive: Phase B begins with the authorization-contract migration package, NOT with copying 217 "migrate as-is" tables or 695 "M-ASIS" functions.

## What was built (7 steps + RLS)

### Step 1: Target enums and canonical role catalog

**Enums created (3):**
- `forgecircle_ssot.tenant_role_enum` — 13 values: `institute_owner`, `tenant_admin`, `admin`, `moderator`, `staff`, `placement_officer`, `faculty`, `student`, `alumni`, `employer`, `recruiter`, `mentor`, `viewer`
  - **`super_admin` is RETIRED** — replaced by `tenant_admin` per ADR Option 2
- `forgecircle_ssot.platform_role_enum` — 3 values: `platform_owner`, `platform_admin`, `implementation_officer`
- `forgecircle_ssot.tenant_status_enum` — 4 values: `active`, `suspended`, `terminated`, `pending_onboarding`

**Tables created:**
- `forgecircle_ssot.role_catalog` — 16 roles (3 platform + 13 tenant), with `priority` for hierarchy enforcement

**Verification:**
- 16 roles total
- `super_admin` count: 0 (retired)
- `tenant_admin` count: 1 (replaces super_admin)

### Step 2: Canonical permission catalog and role-permission matrix

**Tables created:**
- `forgecircle_ssot.permission_catalog` — 65 permissions (11 platform + 54 tenant)
- `forgecircle_ssot.role_permissions` — 108 role-permission grants

**Key design decisions:**
- `tenant_admin` (22 permissions) and `admin` (17 permissions) are **distinct roles** — NOT collapsed per ADR Option 2
- `institute_owner` has 8 governance permissions (ownership transfer, role assignment, settings management)
- `platform_owner` has all 11 platform permissions; `platform_admin` has 10 (excludes `platform.roleplay.swap`)
- `implementation_officer` has 2 platform permissions (tenant management + support)

**Permission naming convention:**
- Tenant-level: `<domain>.<action>` (e.g., `events.create`, `jobs.post`)
- Platform-level: `platform.<domain>.<action>` (e.g., `platform.tenants.manage`, `platform.smtp.configure`)
- Tenant governance: `tenant.<action>` (e.g., `tenant.owner.transfer`, `tenant.members.manage`)

### Step 3: Explicit feature-permission requirements

**Table created:**
- `forgecircle_ssot.feature_permission_requirements` — 25 requirements across 13 features

This replaces `feature_role_permissions` as the canonical feature→permission mapping. Each feature_key maps to the canonical permissions it requires, decoupling features from specific roles.

### Step 4: Target platform and tenant membership tables

**Tables created:**
- `forgecircle_ssot.tenants` — tenant master table with `tenant_status_enum`
- `forgecircle_ssot.platform_memberships` — platform role assignments (global, not tenant-scoped)
- `forgecircle_ssot.tenant_memberships` — tenant role assignments

**Per Decision 5:** `tenant_memberships` has **NO `role` column** — only `tenant_role` (using the new enum with `tenant_admin`).

**Indexes created (7):**
- Partial unique indexes: `idx_platform_memberships_user_role_unique`, `idx_tenant_memberships_tenant_user_unique`
- Performance indexes on `user_id`, `tenant_id`, `platform_role`, `tenant_role` (all partial — `WHERE is_active = true`)

**RLS enabled** on all 3 tables from day one.

### Step 5: Canonical permission helper contract

**Functions created (7):**
- `forgecircle_ssot.current_tenant_id()` — returns current tenant context from session setting
- `forgecircle_ssot.has_tenant_permission(p_tenant_id, p_permission_name)` — canonical tenant-level authorization check
- `forgecircle_ssot.has_platform_permission(p_permission_name)` — canonical platform-level authorization check
- `forgecircle_ssot.is_service_role()` — checks if current request is from service_role (bypasses checks)
- `forgecircle_ssot.has_any_tenant_permission(p_permission_name)` — checks if user has permission on ANY tenant
- `forgecircle_ssot.get_user_tenant_role(p_tenant_id)` — returns user's role on a specific tenant
- `forgecircle_ssot.get_user_platform_role()` — returns user's highest platform role

**Per ADR:** These are explicit permission checks, NOT role-bundling helpers. The legacy `is_admin_like()`, `is_super_admin()`, `fc_is_*` helpers are transitional only and must NOT be used in the target SSOT.

### Step 6: Role-assignment hierarchy and audit rules

**Table created:**
- `forgecircle_ssot.role_assignment_log` — audit log for all role assignments, revocations, and transfers

**Functions created (4):**
- `forgecircle_ssot.get_role_priority(p_role_name)` — returns priority for hierarchy enforcement
- `forgecircle_ssot.assign_tenant_role(p_tenant_id, p_target_user_id, p_new_role, p_reason)` — enforces hierarchy:
  - Assignor must have higher authority (lower priority number) than the role being assigned
  - Only `institute_owner` can assign `tenant_admin`
  - Only `institute_owner` can assign `institute_owner` (use `transfer_tenant_ownership` instead)
- `forgecircle_ssot.revoke_tenant_role(p_tenant_id, p_target_user_id, p_reason)` — enforces hierarchy:
  - Cannot revoke someone with higher or equal authority
  - Only `institute_owner` can revoke `institute_owner`
- `forgecircle_ssot.transfer_tenant_ownership(p_tenant_id, p_new_owner_user_id, p_reason)` — transfers ownership:
  - Only current `institute_owner` can transfer
  - Demotes current owner to `tenant_admin`, promotes new owner to `institute_owner`
  - Logs both changes in audit log

### Step 7: Two-tenant plus role-assignment test fixtures

**Test data seeded:**
- 2 tenants: `alumni-network` (enterprise), `test-tenant-b` (starter)
- 2 platform memberships: both confirmed founders as `platform_owner`
- 4 tenant memberships: both founders as `institute_owner` on BOTH tenants
- 2 placement officers in test-tenant-b (per founder decision)

**Verification results:**
- Tenants: 2
- Platform memberships: 2
- Tenant memberships: 6
- Institute owners: 4 (2 founders × 2 tenants)
- Placement officers: 2
- `tenant_admin` count: 0 (none assigned yet — correct)
- `super_admin` count: N/A (value not in enum — by design)

### Step 7b: RLS policies for SSOT authorization tables

**22 RLS policies created across 8 tables:**

| Table | Policies | Design |
|---|---|---|
| `tenants` | 4 (SELECT, INSERT, UPDATE, DELETE) | Users see tenants they're members of; platform admins manage all |
| `platform_memberships` | 4 (SELECT, INSERT, UPDATE, DELETE) | Users see own memberships; platform admins manage all |
| `tenant_memberships` | 4 (SELECT, INSERT, UPDATE, DELETE) | Users see own memberships; managers see all in tenant; direct INSERT/UPDATE/DELETE **denied** (must use `assign_tenant_role()` / `revoke_tenant_role()`) |
| `role_assignment_log` | 2 (SELECT, INSERT) | Users see own history; managers see all in tenant; direct INSERT denied (only via assignment functions) |
| `role_catalog` | 2 (SELECT, write-deny) | Readable by all authenticated; writable only by service_role |
| `permission_catalog` | 2 (SELECT, write-deny) | Readable by all authenticated; writable only by service_role |
| `role_permissions` | 2 (SELECT, write-deny) | Readable by all authenticated; writable only by service_role |
| `feature_permission_requirements` | 2 (SELECT, write-deny) | Readable by all authenticated; writable only by service_role |

**Security design:**
- Direct writes to `tenant_memberships` are **denied** via RLS — all role assignments MUST go through `assign_tenant_role()` which enforces the hierarchy
- Direct writes to `role_assignment_log` are **denied** — audit entries only created by the assignment functions
- Reference tables (`role_catalog`, `permission_catalog`, `role_permissions`, `feature_permission_requirements`) are read-only for authenticated users — only service_role can modify (bypasses RLS)

## Permission matrix verification

All 6 permission matrix tests passed:

| Test | Expected | Actual |
|---|---|---|
| `institute_owner` has `tenant.owner.transfer` | true | ✅ true |
| `tenant_admin` has `tenant.owner.transfer` | false | ✅ false |
| `admin` has `tenant.members.assign_tenant_admin` | false | ✅ false |
| `platform_owner` has `platform.smtp.configure` | true | ✅ true |
| `tenant_admin` has `events.create` | true | ✅ true |
| `admin` has `events.create` | true | ✅ true |

## Final SSOT schema inventory

| Object type | Count |
|---|---|
| Enums | 3 |
| Tables | 8 |
| Functions | 12 |
| RLS policies | 22 |
| RLS-enabled tables | 8 |
| Role catalog entries | 16 |
| Permission catalog entries | 65 |
| Role-permission grants | 108 |
| Feature-permission requirements | 25 |
| Test tenants | 2 |
| Test platform memberships | 2 |
| Test tenant memberships | 6 |

## Migrations applied

1. `ssot_step1_enums_and_role_catalog`
2. `ssot_step2_permission_catalog_and_role_permissions`
3. `ssot_step3_feature_permission_requirements`
4. `ssot_step4_tenants_and_membership_tables`
5. `ssot_step5_permission_helper_contract`
6. `ssot_step6_role_assignment_hierarchy_and_audit`
7. `ssot_step7_test_fixtures_and_verification`
8. `ssot_step7b_rls_policies_for_authorization_tables`

## What's next (Phase B continuation)

The authorization kernel is complete. The next phase of Phase B is building the domain modules:

1. **Domain table DDL:** 217 tables migrate as-is, 31 merge, 4 archive, 5 drop
2. **Domain function DDL:** 190 functions need rewriting (using `has_tenant_permission()` / `has_platform_permission()`), 867 migrate as-is
3. **Domain RLS policy DDL:** 63 policies need rewriting (using canonical helpers), 935 migrate as-is
4. **Storage policy DDL:** 1 policy needs rewriting
5. **Auth trigger DDL:** 1 function rebuild + trigger rebind
6. **Edge Function rewrites:** 16 Edge Functions need auth logic updates

All domain modules will reference the authorization kernel via `forgecircle_ssot.has_tenant_permission()` and `forgecircle_ssot.has_platform_permission()` — NOT via legacy role-bundling helpers.
