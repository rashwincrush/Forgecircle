# ForgeCircle V2 — Two-Tenant RLS Test Suite

**Date:** 2026-07-19  
**Project:** PROJ-FORGECIRCLE  
**Mode:** Blueprint / QA only. Do **not** run against the live production database.  
**Target:** An isolated Supabase V2 branch/project after applying `000_bootstrap_core.sql`, module files `001` through `011`, and `seed_data.sql`.

## Purpose

Validate that the V2 core tenant boundary is enforced by Row-Level Security (RLS) and the helper functions (`current_tenant_id`, `is_platform_admin`, `is_platform_owner`, `is_tenant_admin`, `fc_tenant_visible`) before any domain-module expansion or production cutover.

The suite uses two tenants seeded from `seed_data.sql` with fixed, deterministic UUIDs. All tests run inside `BEGIN ... ROLLBACK` blocks so the script is read-only at commit.

## Seed data assumptions

All UUIDs and counts in `two_tenant_tests.sql` are taken from `seed_data.sql`.

| Variable | UUID |
|---|---|
| `tenant_a_id` | `00000000-0000-0000-0000-000000000001` |
| `tenant_b_id` | `00000000-0000-0000-0000-000000000002` |
| `platform_owner_id` | `00000000-0000-0000-0000-000000000003` |
| `platform_admin_id` | `00000000-0000-0000-0000-000000000004` |
| `support_requester` | `00000000-0000-0000-0000-000000000005` (Acme owner) |
| `support_approver` | `00000000-0000-0000-0000-000000000003` (platform owner) |
| `unknown_user` | `00000000-0000-0000-0000-000000000999` (no tenant membership) |
| `tenant_a_owner_id` | `00000000-0000-0000-0000-000000000005` |
| `tenant_a_admin_id` | `00000000-0000-0000-0000-000000000006` |
| `tenant_a_member_id` | `00000000-0000-0000-0000-00000000000a` |
| `tenant_b_owner_id` | `00000000-0000-0000-0000-00000000000b` |
| `tenant_b_admin_id` | `00000000-0000-0000-0000-00000000000c` |
| `tenant_b_member_id` | `00000000-0000-0000-0000-000000000010` |

Seed counts assumed by the script:

| Variable | Count |
|---|---|
| `tenant_a_group_count` | 1 |
| `tenant_b_group_count` | 1 |
| `tenant_a_group_member_count` | 2 |
| `tenant_a_profile_count` | 1 (own profile only for a non-admin member) |
| `tenant_b_profile_count` | 1 |
| `tenant_a_membership_count` | 7 |
| `tenant_b_membership_count` | 7 |
| `active_module_count` | 9 |
| `tenant_a_entitlement_count` | 9 |
| `tenant_b_entitlement_count` | 9 |
| `tenant_a_audit_count` | 2 |
| `tenant_b_audit_count` | 1 |
| `platform_audit_count` | 1 |

If the seed plan changes, update both `seed_data.sql` and `two_tenant_tests.sql`.

## How to run

```bash
psql -v ON_ERROR_STOP=1 -f supabase/schema_blueprints/forgecircle_v2/two_tenant_tests.sql <v2_connection>
```

Each test:

1. Opens `BEGIN;`
2. Sets `SET LOCAL ROLE authenticated;`
3. Sets `request.jwt.claims` to the user under test
4. Executes `SELECT count(*)` or a controlled DML attempt
5. Uses `ASSERT` or `GET DIAGNOSTICS` to compare results
6. Ends with `ROLLBACK;` so no committed changes are left behind

## 1. Positive access — Tenant A user can read Tenant A data

| # | Test | User | Expected outcome |
|---|---|---|---|
| 1.1 | Read Tenant A groups | `tenant_a_member` | `count = tenant_a_group_count` |
| 1.2 | Read own profile | `tenant_a_member` | `count = 1` for own profile row |
| 1.3 | Read Tenant A group members | `tenant_a_member` | `count = tenant_a_group_member_count` (Tier 2 parent-join RLS) |
| 1.4 | Read Tenant A tenant memberships | `tenant_a_admin` | `count = tenant_a_membership_count` |
| 1.5 | Read Tenant A audit events | `tenant_a_admin` | `scope_type='tenant'` and `tenant_id=A` count = `tenant_a_audit_count` |
| 1.6 | Read Tenant A module entitlements | `tenant_a_admin` | `count = tenant_a_entitlement_count` |
| 1.7 | Read active global module catalog | `tenant_a_member` | `count = active_module_count` (Tier 4 global catalog) |

## 2. Negative access — Tenant A user cannot read Tenant B data

| # | Test | User | Expected outcome |
|---|---|---|---|
| 2.1 | Read Tenant B groups | `tenant_a_member` | `count = 0` |
| 2.2 | Read Tenant B profiles | `tenant_a_member` | `count = 0` |
| 2.3 | Read Tenant B group members | `tenant_a_member` | `count = 0` |
| 2.4 | Read Tenant B tenant memberships | `tenant_a_admin` | `count = 0` |
| 2.5 | Read Tenant B module entitlements | `tenant_a_admin` | `count = 0` |
| 2.6 | Read Tenant B audit events | `tenant_a_admin` | `count = 0` |
| 2.7 | Read platform-scoped audit events | `tenant_a_admin` | `count = 0` |

## 3. Write isolation — Tenant A user cannot insert/update/delete into Tenant B

| # | Test | User | Expected outcome |
|---|---|---|---|
| 3.1 | `INSERT` group into Tenant B | `tenant_a_admin` | Denied (`insufficient_privilege`); Tenant B group count unchanged |
| 3.2 | `UPDATE` existing Tenant B group | `tenant_a_admin` | `row_count = 0` |
| 3.3 | `DELETE` existing Tenant B group | `tenant_a_admin` | Denied or `row_count = 0` |
| 3.4 | `INSERT` group into Tenant A without admin role | `tenant_a_member` | Denied (`insufficient_privilege`) |
| 3.5 | `UPDATE` own `profiles.tenant_id` to Tenant B | `tenant_a_member` | Denied (`insufficient_privilege` or `check_violation`) |
| 3.6 | `INSERT` Tenant B `tenant_memberships` row | `tenant_a_admin` | Denied (`insufficient_privilege`) |
| 3.7 | `INSERT` group member into a Tenant B group | `tenant_a_admin` | Denied (`insufficient_privilege`) |

## 4. Role isolation — Tenant admin cannot act as platform admin; platform admin cannot impersonate tenant owner

| # | Test | User | Expected outcome |
|---|---|---|---|
| 4.1 | `is_platform_admin()` and `is_platform_owner()` | `tenant_a_admin` | both `false`; `platform_memberships` count `0` |
| 4.2 | Create `platform_memberships` row | `tenant_a_admin` | Denied (`insufficient_privilege`) |
| 4.3 | `is_platform_owner()` | `platform_admin` | `false` |
| 4.4 | Create `platform_memberships` row | `platform_admin` | Denied (`insufficient_privilege`) |
| 4.5 | Retire Tenant A | `platform_admin` | Denied or `row_count = 0` (only `platform_owner` may approve retirement) |
| 4.6 | Read platform-scoped audit events | `tenant_a_admin` | `count = 0` |

## 5. Platform access — Platform admin can access approved support/admin surfaces

| # | Test | User | Expected outcome |
|---|---|---|---|
| 5.1 | `is_platform_admin()` | `platform_admin` | `true` |
| 5.2 | Read all `tenant_module_entitlements` | `platform_admin` | `count = A + B entitlements |
| 5.3 | Read all `tenant_memberships` | `platform_admin` | `count = A + B memberships |
| 5.4 | Read platform-scoped audit events | `platform_admin` | `count = platform_audit_count` |
| 5.5 | Platform admin cannot read tenant groups without support session | `platform_admin` | `count = 0` for total, tenant A, and tenant B groups |
| 5.5b | Platform admin with active approved support session can read tenant groups | `platform_admin` | Sees tenant A group count after creating an active `support_access_sessions` row |
| 5.5c | Module entitlement blocks tenant data when module disabled | `tenant_b_member` | `count = 0` for tenant B groups after `tenant_module_entitlements` disables `groups` for tenant B |
| 5.6 | Platform owner can read `platform_memberships` | `platform_owner` | `count >= 1` |
| 5.7 | Platform admin cannot write tenant groups | `platform_admin` | `INSERT`/`UPDATE` into `groups` denied or `row_count = 0` |

## 6. Audit — Tenant audit and platform audit are separated

| # | Test | User | Expected outcome |
|---|---|---|---|
| 6.1 | Tenant A admin tenant-audit scope | `tenant_a_admin` | `scope_type='tenant'` `tenant_id=A` count `> 0`; `tenant_id=B` and `scope_type='platform'` counts `0` |
| 6.2 | Platform admin audit scope visibility | `platform_admin` | `scope_type='platform'` count `> 0`; tenant scope counts present and distinct |
| 6.3 | No Tenant B audit leakage for Tenant A admin | `tenant_a_admin` | `tenant_id=B` count `= 0` |

## 7. Support session — Time-bound support access is approved and logged

| # | Test | User | Expected outcome |
|---|---|---|---|
| 7.1 | Reject invalid expiry constraint | `service_role` (data check) | `check_violation` when `expires_at <= starts_at` |
| 7.2 | Approved active session exists in seed | `service_role` (data check) | At least one row with `status='active'`, `approved_by IS NOT NULL`, `starts_at < now < expires_at` |
| 7.3 | Support session approval is logged | `platform_admin` | Audit event with `scope_type='support_session'` and `action_code='support_session_approved'` |
| 7.4 | Unknown authenticated user without tenant membership cannot read tenant data | `unknown_user` | `groups` and `audit_events` counts `0` |
| 7.5 | Support-session-aware tenant data access | — | Implemented in `007_module_messaging.sql` (`fc_support_can_read_messages`); not exercised in core suite |

## Known V2 core findings

1. **Support-session-aware tenant data access is now enforced in the RLS helpers.**
   `fc_tenant_visible(tenant_id)` no longer grants access to `platform_admin()`. Instead, it returns `TRUE` when the caller is an active member of the tenant or has an approved, active, non-expired `support_access_sessions` row with sufficient sensitivity. `is_platform_admin()` remains on explicit admin surfaces only (`tenant_memberships`, `tenant_module_entitlements`, `audit_events`, `support_access_sessions`).

2. **Module entitlements are enforced at RLS boundaries for root tables.**
   `fc_tenant_module_enabled(tenant_id, module_key)` is checked by each module's root policies, so a tenant with a disabled module cannot read or write that module's data through the API.

3. **`platform_memberships` is owner-only.**  
   `platform_memberships_owner_all` uses `is_platform_owner()`, not `is_platform_admin()`. This enforces that `platform_admin` cannot create or view platform memberships. The suite tests this as role isolation.

## Exit criteria

The suite passes when every `ASSERT` succeeds, every expected RLS denial is caught, and no `RAISE EXCEPTION` is thrown. There must be no cross-tenant reads, writes, role escalation, or unapproved support access.
