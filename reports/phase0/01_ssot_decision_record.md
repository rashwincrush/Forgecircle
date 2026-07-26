# ForgeCircle SSOT Schema Decision Record

## Version

- Date: 2026-07-26
- Project: PROJ-FORGECIRCLE
- Branch: `agent/PROJ-FORGECIRCLE/WO-FORGECIRCLE-001-self-serve-template`
- Decision owner: Ashwin (ForgeCircle)
- Author: Devin migration rehearsal

## Decision

ForgeCircle will adopt a **clean-schema → validated cutover → public-schema promotion** strategy.

| Phase | Active application schema | Purpose | Lifetime |
|---|---|---|---|
| Build / rehearsal | `forge` | Contains the complete, canonical ForgeCircle model. The only place new DDL, RLS, RPCs, and data migration are proven. | Until production cutover |
| Production (post cutover) | `public` | The single active, application-owned ForgeCircle schema. All apps and Edge Functions reference it unqualified. | Indefinite |
| Rollback (post cutover) | `public_legacy` | Frozen, read-only copy of the pre-cutover `public` schema. Not exposed to API roles, not writable, used only for emergency rollback. | Burn-in period, then retired with explicit approval |

Supabase-managed infrastructure schemas are **excluded** from the SSOT move. They remain under Supabase control:

- `auth`
- `storage`
- `realtime`
- `cron`
- `vault`
- `extensions`
- `net`
- `graphql_public`
- `supabase_functions`
- `supabase_migrations`

## Non-negotiable invariants

1. **Identity is distinct from authorization**
   - `forge.profiles` / `public.profiles` stores identity, lifecycle, and the user's default tenant preference.
   - It must **not** contain `role`, `is_admin`, `persona`, or any other authorization-bearing global role field.

2. **Platform and tenant authority are separate**
   - `platform_memberships(user_id, platform_role, is_active, ...)`
   - `tenant_memberships(user_id, tenant_id, tenant_role, is_active, is_default, ...)`
   - No generic `role` column in either table.

3. **One canonical permission model**
   - `role_catalog`, `permission_catalog`, `role_permissions`, `feature_catalog`, `feature_permission_requirements`, `packages`, `package_features`, `tenant_entitlements`.
   - Access decision chain: `current actor + active tenant → active memberships → role catalog → permission grants → tenant entitlement + feature requirement → allow/deny`.

4. **Every tenant-owned root has `tenant_id` NOT NULL**
   - All tenant-scoped domain roots have an explicit, indexed foreign key to `tenants`.
   - Child tables may derive scope through a verified parent relationship only where direct `tenant_id` would be redundant; each exception is recorded in the disposition inventory.

5. **Only canonical authorization helpers decide access**
   - `get_app_context()`
   - `get_my_permissions()`
   - `has_tenant_permission(tenant_id, permission_key)`
   - `has_platform_permission(permission_key)`
   - `can_access_feature(tenant_id, feature_key, action)`
   - `can_manage_platform_role(target_role)`
   - `can_assign_tenant_role(tenant_id, target_role)`
   - No direct reads of `profiles.role`, `profiles.is_admin`, or `tenant_memberships.role`.

6. **Every authorization-relevant action is auditable**
   - Role grants/revocations, tenant selection changes, support access, entitlement changes, permission catalog changes, and privileged admin actions create canonical immutable audit records in the audit subsystem.

7. **Legacy access is technically impossible after promotion**
   The SSOT milestone is reached only when all of the following are true:
   - 0 active `public` objects contain `profiles.role`
   - 0 active `public` objects contain `tenant_memberships.role`
   - 0 RLS policies contain a direct legacy role check
   - 0 active protected function contains a direct legacy role check
   - 0 Edge Function authorizes through `profile.role` or `is_admin`
   - 0 frontend access decision reads `profile.role`
   - 0 client route grant can bypass backend/RLS permission enforcement

## Cutover contract

The production `forge → public` promotion is an explicit, gated operation. It may not be executed until all Phase 0–4 evidence is collected and Ashwin approves the cutover package.

### Required evidence checklist (pre-cutover)

- [ ] Complete object disposition inventory signed off.
- [ ] Legacy authorization reference manifest empty of P0 auth-bearing references.
- [ ] Canonical role/permission mapping matrix approved.
- [ ] Data reconciliation specification signed off, with all exceptions adjudicated or in queue.
- [ ] `forge` schema contains all active ForgeCircle product modules (001–012 complete).
- [ ] Application frontend and Edge Functions pass canonical context/permission checks with no legacy role fallbacks.
- [ ] Staging/isolated environment runs entirely on `forge` without reading `public` for authorization.
- [ ] Data migration from production-compatible snapshot reconciles counts, keys, FKs, and tenant distribution.
- [ ] `db_health_check.sql` passes against `forge` (or approved exceptions documented).
- [ ] Expanded two-tenant role × permission × feature matrix tests pass.
- [ ] Cutover SQL (`cutover.sql`) and rollback SQL (`rollback.sql`) rehearsed against a production clone with measured durations.
- [ ] Application cutover release is deployed and healthy **before** the schema rename.

### Cutover sequence (contract, not execution script)

1. **Preflight**: all evidence checklist items confirmed.
2. **Write freeze**: ForgeCircle app placed in read-only maintenance mode; background writers, imports, scheduled mutations, and admin mutations disabled.
3. **Final delta migration**: reconcile records changed since last staged migration.
4. **Schema promotion** in a single transaction:
   ```sql
   ALTER SCHEMA public RENAME TO public_legacy;
   ALTER SCHEMA forge RENAME TO public;
   ```
5. **Grants/revokes**: `public_legacy` made inaccessible to app/API roles; new `public` receives correct grants; function search paths set to `public, pg_temp`.
6. **Reload metadata**: PostgREST schema cache reloaded; realtime, auth triggers, and Edge Functions verified.
7. **Smoke tests**: signup, login, session refresh, `get_app_context`, tenant switch, permitted/denied action matrix, tenant isolation, entitlement denial, critical Edge Functions, storage, realtime.

### public_legacy retirement contract

`public_legacy` is a rollback artifact, not a shadow source. It is:
- read-only,
- not exposed through API configuration,
- not accessible to `anon` or `authenticated` roles,
- not in application search paths,
- monitored for unexpected access attempts.

It may be dropped only after the burn-in period completes, no access attempts are detected, rollback restore from backup is proven, all migration exceptions are closed, all legacy auth references are removed, and Ashwin explicitly approves permanent retirement.

## Current known deviations

- `schema_blueprints/forgecircle_v2/` is a design-only, public-qualified, pilot-compatibility blueprint. It must **not** be applied to production or confused with the active `forge` build. The active build is `schema_blueprints/forge/`.
- `AuthContext.js` still contains a legacy fallback to `profile.role` and `profile.is_admin`. This violates invariant #5 and must be removed before SSOT is claimed.
- `supabase/functions/import-processor/validators.ts` still lists legacy CSV columns `is_admin` and `role` for data import. The import processor must map these to canonical membership records or reject them.
- Modules 001–005 in `schema_blueprints/forge/` are incomplete: base tables such as `forge.groups`, `forge.events`, `forge.group_members` are referenced but not created.
- The `db_health_check.sql` baseline still reports `public`-schema `anon_executable_non_sd` and `auth_rls_initplan` failures. These are legacy-schema issues and must be resolved or explicitly excluded before cutover.
