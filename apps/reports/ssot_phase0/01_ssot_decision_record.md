# SSOT Decision Record — ForgeCircle Authorization Model

**Date:** 2026-07-28  
**Initiative:** CIRCLE-819 — SSOT Authorization Model Migration  
**Decision Owner:** Ashwin (ForgeCircle)  
**Status:** APPROVED for execution

---

## 1. Decision Summary

ForgeCircle will adopt a clean-schema → validated cutover → public-schema promotion strategy.

- **Active build schema:** `forge`
- **Final active application schema:** `public` (after atomic promotion)
- **Temporary frozen rollback schema:** `public_legacy` (read-only, no application access)
- **Scope boundary:** ForgeCircle-owned application data and authorization only

Supabase-managed infrastructure schemas are explicitly excluded from SSOT ownership:
- `auth`
- `storage`
- `realtime`
- `cron`
- `vault`
- `extensions`
- `net`
- `graphql` / `graphql_public`
- `supabase_functions`
- `supabase_migrations`

---

## 2. Rationale

The current application has direct frontend calls to `profiles`, `tenant_memberships`, and many RPCs. AuthContext fetches `get_my_profile_full` and treats profile data as session authority, while the tenant switcher has started using `get_app_context`. Without a clean schema contract, a schema swap merely moves inconsistency from `public` to `forge`.

The clean-schema approach lets us:
1. Build the target model in isolation (`forge`).
2. Validate it with deterministic two-tenant fixtures.
3. Perform an atomic rename to `public`.
4. Retain `public_legacy` as a frozen rollback artifact.

---

## 3. Non-Negotiable SSOT Invariants

| # | Invariant | Enforced By |
|---|-----------|-------------|
| 1 | Identity is distinct from authorization | `profiles` stores identity/lifecycle only; no `profiles.role`, `profiles.is_admin`, or `profiles.persona` used for authorization |
| 2 | Platform and tenant authority are separate | `platform_memberships.platform_role` and `tenant_memberships.tenant_role` are distinct, with no generic `role` column |
| 3 | One canonical permission model | `role_catalog` → `permission_catalog` → `role_permissions` → `feature_catalog` → `feature_permission_requirements` → `tenant_entitlements` → `package_features` |
| 4 | Every tenant-owned root has `tenant_id` NOT NULL | Explicit, indexed FK to `tenants`; exceptions recorded in disposition map and tested |
| 5 | Only canonical authorization helpers decide access | `get_app_context()`, `has_platform_permission()`, `has_tenant_permission()`, `can_access_feature()`, `can_assign_tenant_role()`, `can_manage_platform_role()` |
| 6 | Every authorization-relevant action is auditable | Immutable canonical audit records for grants, revocations, tenant switches, support access, entitlement changes, catalog changes, privileged admin actions |
| 7 | Legacy access is technically impossible after promotion | 0 active `public` objects contain `profiles.role` / `tenant_memberships.role`; 0 RLS/protected functions use direct legacy role checks; 0 frontend reads `profile.role`; 0 client route bypasses backend/RLS |

---

## 4. Promotion Sequence

```sql
BEGIN;
-- Enter write freeze (maintenance mode)
-- Migrate final data delta
ALTER SCHEMA public RENAME TO public_legacy;
ALTER SCHEMA forge RENAME TO public;
-- Validate grants, default privileges, search paths
-- Reload PostgREST schema cache
COMMIT;
```

`public_legacy` remains read-only and unexposed during burn-in, then is dropped only after explicit approval.

---

## 5. Exceptions and Deferrals

| Item | Decision |
|------|----------|
| `feature_role_permissions` | To be retired via `026_retire_feature_role_permissions.sql`; data migrates to `feature_permission_requirements` |
| `persona` field | May remain as non-security UX/profile classification only |
| Unknown role values | Must land in migration exception queue; no default to privileged role |
| Cross-schema FK to `auth.users` | Retained; `auth` is managed by Supabase and excluded from SSOT |

---

## 6. Approval

This decision record is the authoritative cutover contract. Any deviation from the invariants above requires an amended decision record.

Signed off: 2026-07-28
