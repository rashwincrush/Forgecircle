# Forge Schema Target Blueprint

**Status:** Executable target schema contract for ForgeCircle SSOT  
**Build schema:** `forge`  
**Final active schema:** `public` (after atomic promotion)  
**Excluded schemas:** `auth`, `storage`, `realtime`, `cron`, `vault`, `extensions`, `net`, `graphql`, `graphql_public`, `supabase_functions`, `supabase_migrations`

---

## Purpose

This directory contains the complete, canonical ForgeCircle application schema in the `forge.` namespace. It is the source of truth for the target state before the atomic `ALTER SCHEMA forge RENAME TO public` promotion.

---

## Build Instructions

Run the files in the order defined in `BUILD_ORDER.md` against a clean isolated environment:

```bash
# Example: apply to a fresh staging Supabase branch
for f in $(cat BUILD_ORDER.md | grep '^\d' | awk '{print $1}'); do
  psql "$STAGING_URL" -f "$f"
done
```

After build, validate with `supabase/scripts/db_health_check.sql` (target schema = `forge`) and the Phase 3 test matrix.

---

## SSOT Invariants Enforced

1. **Identity is distinct from authorization** — `forge.profiles` has no `role`, `is_admin`, or `persona` authorization columns.
2. **Platform and tenant authority are separate** — `forge.platform_memberships.platform_role` and `forge.tenant_memberships.tenant_role` are distinct typed columns.
3. **One canonical permission model** — `role_catalog` → `permission_catalog` → `role_permissions` → `feature_catalog` → `feature_permission_requirements` → `tenant_entitlements` → `package_features`.
4. **Every tenant root has `tenant_id` NOT NULL** — enforced at table creation with FK + index.
5. **Only canonical authorization helpers decide access** — `get_app_context()`, `has_platform_permission()`, `has_tenant_permission()`, `can_access_feature()`, `can_assign_tenant_role()`, `can_manage_platform_role()`.
6. **Every authorization action is auditable** — `forge.audit_events` immutable audit trail.
7. **SECURITY DEFINER functions use hardened search path** — `SET search_path = forge, pg_temp` (or `forge, auth, extensions, pg_temp` where needed).

---

## Key Corrections from V2 Blueprint

- All `public.` schema qualifications replaced with `forge.`.
- `profiles.role`, `profiles.is_admin`, `profiles.persona` REMOVED.
- `platform_memberships.role` → `platform_memberships.platform_role`.
- `tenant_memberships.role` → `tenant_memberships.tenant_role`.
- Legacy `feature_role_permissions` transformed into canonical `feature_permission_requirements`.
- `get_app_context()` entitlements now derived from `tenant_entitlements` → `package_features` → `feature_catalog`.
