# SSOT Decision Record — Phase 0

## Decision

ForgeCircle will adopt a **clean-schema → validated cutover → public-schema promotion** strategy.

- **Build schema:** `forge`
- **Final active application schema:** `public`
- **Rollback artifact:** `public_legacy` (read-only, not exposed, no application access)

## Scope

This strategy applies only to **ForgeCircle-owned application data and authorization**. Supabase-managed infrastructure schemas are explicitly excluded and remain untouched:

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

## Goal

`forge` will contain the complete ForgeCircle domain model and the only authoritative identity, membership, permission, entitlement, RLS, RPC, and audit logic. After staged data migration and full proof in an isolated environment, `forge` will be promoted to `public` through an atomic schema rename. The former `public` schema will become `public_legacy`, be held read-only and inaccessible to application roles, and dropped only after an explicit burn-in approval.

## Current State

- Group-related frontend queries have been migrated from `public` to `forge` (previous thread, commit `d38df66d`).
- The V2 blueprint under `supabase/schema_blueprints/forgecircle_v2/` is a design-only foundation and is not directly deployable because it still uses `public`-qualified objects, includes pilot compatibility role fields (e.g. `profiles.role`), and does not yet cover the complete live application contract.
- The live `public` schema currently has 222 tables, 978 functions, and 221 RLS-enabled tables (as of 2026-07-27) and still holds all group data.
- No data backfill from `public` to `forge` has been performed.
- The application still derives some authorization from `profile.role` / `isAdmin` helpers.

## Constraints

1. Identity (`profiles`) must remain separate from authorization (no `profiles.role`, `profiles.is_admin`, or `profiles.persona` used for authorization).
2. Platform authority (`platform_memberships.platform_role`) and tenant authority (`tenant_memberships.tenant_role`) must be separate and explicit.
3. A single canonical permission model (`role_catalog`, `permission_catalog`, `role_permissions`, `feature_catalog`, `feature_permission_requirements`, `tenant_entitlements`, `packages`, `package_features`) is the only authorization source.
4. Every tenant-owned root table must have `tenant_id` as `NOT NULL` with an indexed FK to `tenants`.
5. Only canonical authorization helpers may be used by RLS, RPCs, Edge Functions, and server-side admin paths.
6. Every authorization-relevant action must be auditable with immutable records.
7. After promotion, legacy access must be technically impossible: zero active objects, policies, functions, Edge Functions, or frontend paths may read `profiles.role`, `profiles.is_admin`, or `tenant_memberships.role`.

## Approval

- Route produced by `forge-router` from Founder OS DB V1 schema.
- Approved for Auto Pilot execution by Ashwin on 2026-07-27.
