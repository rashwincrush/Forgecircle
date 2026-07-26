# Data Reconciliation Specification — Phase 0

## Goal

Define the source-to-target validation contract for migrating ForgeCircle application data from the legacy `public` schema to the canonical `forge` schema, and ultimately to the promoted `public` schema.

## General Reconciliation Checks (per domain)

For every domain (table group), the migration must prove:

1. **Row-count parity** — source `public` count matches target `forge` count, or an approved exception exists.
2. **Primary-key coverage** — every source PK exists in target, and no unexpected target PKs exist unless pre-approved.
3. **Foreign-key integrity** — every FK in target resolves to a valid row in the target schema.
4. **Uniqueness constraint parity** — target unique constraints are satisfied and match source intent.
5. **Business-rule parity** — domain-specific aggregate checks (e.g. totals, status distributions) match.
6. **Tenant ownership** — every tenant-scoped row has a valid `tenant_id` and belongs to the correct tenant.
7. **Audit provenance** — historical records preserve original source and timestamp.

## Known Baseline Discrepancies (local DB, 2026-07-27)

| metric | public | forge | note |
|--------|--------|-------|------|
| profiles | 30 | 29 | public profile `acfa594d-bae2-464a-85fc-473d57a262d9` (`alumni.dual@forgecircle.in`, `alumni`) is missing in `forge` |
| tenant_memberships | 25 | 29 | forge has more tenant memberships than public; requires investigation |
| platform_memberships | N/A | 2 | public has no `platform_memberships` table; platform authority currently denormalized |
| tenants | ? | 2 | public `tenants` count must be reconciled |
| groups | >0 | 0 | group data lives only in `public`; `forge` group tables are empty |

## Per-Domain Reconciliation

### 1. Identity / profiles

- Source: `public.profiles`
- Target: `forge.profiles`
- Required checks:
  - `SELECT count(*) FROM public.profiles` = `SELECT count(*) FROM forge.profiles` (after backfill).
  - `SELECT id FROM public.profiles EXCEPT SELECT id FROM forge.profiles` = empty.
  - No `forge.profiles` row contains `role` or `is_admin` columns (target schema must not have them).
  - `default_tenant_id` maps to a valid `forge.tenants` row.
  - Soft-deleted profiles (`is_deleted = true`) are retained with same `lifecycle_status`.

### 2. Platform authority

- Source: `public.profiles.role` where value indicates platform authority (`super_admin` to be adjudicated).
- Target: `forge.platform_memberships`
- Required checks:
  - One `forge.platform_memberships` row per user adjudicated as platform authority.
  - `platform_role` in (`platform_owner`, `platform_admin`, `implementation_officer`).
  - `is_active` reflects current state; `revoked_at` / `revoked_by` populated for historical revocations.

### 3. Tenant authority

- Source: `public.tenant_memberships`
- Target: `forge.tenant_memberships`
- Required checks:
  - Every `public.tenant_memberships` row maps to `forge.tenant_memberships` with `tenant_role` from the semantic mapping matrix.
  - `tenant_memberships.tenant_role` values must be members of `forge.tenant_role_enum`.
  - `is_default` uniqueness per user enforced.
  - Inactive memberships remain inactive; active memberships remain active.

### 4. Tenants

- Source: `public.tenants`
- Target: `forge.tenants`
- Required checks:
  - Row-count parity.
  - Stable `id` preserved.
  - `slug` uniqueness preserved.
  - `status` values map to `forge.tenant_status_enum`.

### 5. Groups domain

- Source: `public.groups`, `public.group_members`, `public.group_posts`, `public.group_comments`, `public.group_polls`, `public.group_poll_options`, `public.group_poll_votes`, `public.group_resources`, `public.group_campaigns`, `public.campaign_contributions`
- Target: `forge.groups`, `forge.group_members`, `forge.group_posts`, `forge.group_comments`, `forge.group_polls`, `forge.group_poll_options`, `forge.group_poll_votes`, `forge.group_resources`, `forge.group_campaigns`, `forge.campaign_contributions`
- Required checks:
  - Row-count parity per table.
  - Stable `id` preserved across all group tables.
  - `tenant_id` on every root table and derived correctly on child tables.
  - FK integrity (e.g. `group_id` exists in `forge.groups`).

### 6. Messages / conversations

- Source: `public.conversations`, `public.conversation_participants`, `public.messages`
- Target: `forge.conversations`, `forge.conversation_participants`, `forge.messages` (or equivalent)
- Required checks:
  - Row-count parity.
  - Participant tenant scope preserved.
  - Message `tenant_id` or derived through conversation.

### 7. Jobs / placement

- Source: `public.jobs`, `public.job_applications`, `public.placement_drives`, etc.
- Target: `forge.jobs`, `forge.job_applications`, `forge.placement_drives`, etc.
- Required checks:
  - Row-count parity.
  - Employer/tenant linkage preserved.
  - Placement-eligibility rules preserved.

### 8. News / events

- Source: `public.news`, `public.events`, `public.event_rsvps`, etc.
- Target: `forge.news`, `forge.events`, `forge.event_rsvps`, etc.
- Required checks:
  - Row-count parity.
  - `group_id` and `tenant_id` linkages preserved.

### 9. Notifications / audit / support

- Source: `public.notifications`, `public.activity_events`, `public.admin_*_log`
- Target: `forge.notifications`, `forge.audit_events`, `forge.security_events`, `forge.support_*`
- Required checks:
  - Historical records copied or explicitly archived.
  - Provenance label applied to legacy audit rows.
  - Row-count parity for active notification delivery state.

## Exception Handling

1. **Multi-tenant users**
   - A user with multiple `public.tenant_memberships` rows must produce multiple `forge.tenant_memberships` rows.
   - Exactly one active membership may be `is_default = true`.

2. **Disabled / inactive memberships**
   - Preserve `is_active = false` and `revoked_at` where present.
   - Inactive memberships must not grant access in target RLS.

3. **Orphan records**
   - Rows whose parent row no longer exists must be quarantined in an exception table, not silently deleted.

4. **Soft-deleted profiles**
   - Retain identity and membership history; do not hard-delete.
   - `is_deleted` flag carried forward.

5. **Historical audit records**
   - Copy with `source_schema = 'public_legacy'` and `source_system = 'ForgeCircle pre-SSOT'`.
   - Do not falsify missing context (e.g. unknown actor, unknown tenant).

6. **Uninferrable tenant**
   - Rows without a resolvable tenant_id go to the migration exception queue.
   - The exception queue must be empty or explicitly approved before cutover.

## Migration Order

1. Global catalogs and enums (`tenants`, `role_catalog`, `permission_catalog`, `feature_catalog`, etc.).
2. Identity (`profiles`).
3. Platform and tenant memberships.
4. Permissions and entitlements (`role_permissions`, `tenant_entitlements`, `package_features`).
5. Domain-root tables (`groups`, `jobs`, `events`, `news`, etc.).
6. Child records (`group_posts`, `group_comments`, `event_rsvps`, etc.).
7. Messages, files, references.
8. Audit, support, history.

## Validation Queries

```sql
-- Profile count parity
SELECT 'public' AS schema, count(*) FROM public.profiles
UNION ALL
SELECT 'forge', count(*) FROM forge.profiles;

-- Missing profiles in forge
SELECT id, email, role::text, tenant_id
FROM public.profiles
WHERE id NOT IN (SELECT id FROM forge.profiles);

-- Tenant membership count parity
SELECT 'public' AS schema, count(*) FROM public.tenant_memberships
UNION ALL
SELECT 'forge', count(*) FROM forge.tenant_memberships;

-- Membership role enum compliance
SELECT tenant_role, count(*)
FROM forge.tenant_memberships
WHERE tenant_role NOT IN (SELECT unnest(enum_range(NULL::forge.tenant_role_enum)))
GROUP BY tenant_role;

-- Group data presence in public only
SELECT 'public.groups' AS tbl, count(*) FROM public.groups
UNION ALL SELECT 'forge.groups', count(*) FROM forge.groups;
```

## Exit Gate

Data migration may proceed to reconciliation only when:

- Source-to-target counts are documented and all discrepancies are in the exception queue.
- All exception queue items have an owner and a resolution path.
- The semantic role mapping matrix is approved.
- `forge` contains no `profiles.role` or `tenant_memberships.role` generic column.
