# Phase 1 — 4-Step Verification / Reverse-Engineering Gate

## Run date

2026-07-26

## Phase 1 scope completed

- Created missing Tier 1 product root tables (`forge.groups`, `forge.group_members`, `forge.events`, `forge.event_rsvps`, `forge.jobs`) in `supabase/schema_blueprints/forge/000b_product_root_tables.sql`.
- Applied modules 001–005 and `012_forge_indexes.sql` to the local `forge` schema.
- Hardened `forge/000_catalog_seed.sql` to grant `tenant.placement.manage` to `admin` and `placement_officer` roles.
- Fixed `supabase/functions/admin-invite-user/index.ts` legacy-to-canonical role mapping (`super_admin` → `tenant_admin`, fallback `member` → `viewer`).
- Added missing FK-covering indexes to `supabase/schema_blueprints/forge/012_forge_indexes.sql`.

## Step 1 — Schema completeness (reverse engineering)

### Module file → table coverage

| Module file | Tables created / verified | Status |
|---|---|---|
| `000_bootstrap_core.sql` + `000_rls_baseline.sql` + `000_catalog_seed.sql` | Core identity, roles, permissions, entitlements, audit | OK |
| `000b_product_root_tables.sql` | `groups`, `group_members`, `events`, `event_rsvps`, `jobs` | OK (new for Phase 1) |
| `001_module_identity_admin.sql` | `profile_field_templates`, `departments`, `profile_approval_workflow`, `admin_actions`, `content_moderation`, `user_consents`, `invitations`, `rate_limits` | OK |
| `002_module_alumni_directory.sql` | `education_history`, `profile_degrees`, `user_resumes`, `profile_achievements`, `social_links`, `alumni_profiles` | OK |
| `003_module_groups_community.sql` | `group_posts`, `group_comments`, `group_polls`, `group_poll_options`, `group_poll_votes`, `group_post_reactions`, `group_resources`, `group_documents`, `group_invitations`, `group_memberships`, `networking_groups`, `networking_group_members` | OK |
| `004_module_events.sql` | `event_attendees`, `event_feedback`, `event_payment_records`, `event_payment_settings`, `event_groups`, `event_rsvps` | OK |
| `005_module_jobs_placements.sql` | `companies`, `placement_drives`, `employer_pipeline_stages`, `placement_eligibility_rules`, `student_placement_profiles`, `placement_eligibility_overrides`, `company_team_members`, `job_applications`, `job_bookmarks`, `job_alerts`, `job_alert_matches` | OK |
| `006–011` modules | Already applied in previous rehearsal | OK |
| `012_forge_indexes.sql` | FK/performance indexes | OK |

### No broken foreign keys

```sql
SELECT tc.table_name, kcu.column_name, ccu.table_name AS foreign_table
FROM information_schema.table_constraints tc
JOIN information_schema.key_column_usage kcu
  ON tc.constraint_name = kcu.constraint_name AND tc.table_schema = kcu.table_schema
JOIN information_schema.constraint_column_usage ccu
  ON ccu.constraint_name = tc.constraint_name AND ccu.table_schema = tc.table_schema
WHERE tc.constraint_type = 'FOREIGN KEY'
  AND tc.table_schema = 'forge'
  AND ccu.table_name NOT IN (
    SELECT table_name FROM information_schema.tables WHERE table_schema = 'forge'
  );
```

Result: 0 rows.

### Required root tables present

```sql
SELECT 'groups' AS t, EXISTS(SELECT 1 FROM information_schema.tables WHERE table_schema='forge' AND table_name='groups') AS ok
UNION ALL SELECT 'group_members', EXISTS(SELECT 1 FROM information_schema.tables WHERE table_schema='forge' AND table_name='group_members')
UNION ALL SELECT 'events', EXISTS(SELECT 1 FROM information_schema.tables WHERE table_schema='forge' AND table_name='events')
UNION ALL SELECT 'event_rsvps', EXISTS(SELECT 1 FROM information_schema.tables WHERE table_schema='forge' AND table_name='event_rsvps')
UNION ALL SELECT 'jobs', EXISTS(SELECT 1 FROM information_schema.tables WHERE table_schema='forge' AND table_name='jobs')
UNION ALL SELECT 'companies', EXISTS(SELECT 1 FROM information_schema.tables WHERE table_schema='forge' AND table_name='companies')
UNION ALL SELECT 'placement_drives', EXISTS(SELECT 1 FROM information_schema.tables WHERE table_schema='forge' AND table_name='placement_drives')
UNION ALL SELECT 'company_team_members', EXISTS(SELECT 1 FROM information_schema.tables WHERE table_schema='forge' AND table_name='company_team_members');
```

Result: all `t`.

**Step 1 result: PASS.** All 000–012 module objects are present and FK references resolve inside `forge`.

## Step 2 — Authorization kernel correctness

### No legacy authorization columns in core identity tables

```sql
SELECT table_name, column_name
FROM information_schema.columns
WHERE table_schema='forge'
  AND (column_name='role' OR column_name='is_admin')
  AND table_name IN ('profiles','tenant_memberships','platform_memberships')
ORDER BY table_name, column_name;
```

Result: 0 rows.

### Canonical role catalog and permission grants

```sql
SELECT 'placement_officer has tenant.placement.manage' AS check, EXISTS(
  SELECT 1 FROM forge.role_permissions rp
  JOIN forge.role_catalog rc ON rc.id = rp.role_id
  JOIN forge.permission_catalog pc ON pc.id = rp.permission_id
  WHERE rc.name = 'placement_officer' AND pc.name = 'tenant.placement.manage'
) AS ok;
```

| Check | Result |
|---|---|
| `placement_officer` has `tenant.placement.manage` | OK |
| `admin` has `tenant.placement.manage` | OK |
| `tenant_admin` has `tenant.placement.manage` | OK |
| `institute_owner` has `tenant.placement.manage` | OK |

### `get_app_context()` returns canonical permissions

For `placement.officer@forgecircle.in`:

```json
{
  "user_id": "9c9a2007-7260-49f3-b0dc-f4dbf0915acc",
  "permissions": [
    "company.crm.manage",
    "events.access",
    "groups.access",
    "jobs.post",
    "messaging.send",
    "news.access",
    "placement_drives.manage",
    "placement_reports.view",
    "profile.settings.access",
    "tenant.placement.manage"
  ],
  "tenant_roles": [
    { "role": "placement_officer", "is_active": true, "tenant_id": "...001", "is_default": true }
  ],
  "authenticated": true
}
```

### `has_tenant_permission(..., 'tenant.placement.manage')` returns true for `placement_officer`

Verified with `set_config('request.jwt.claims', ...)` and:

```sql
SELECT forge.has_tenant_permission(forge.current_tenant_id(), 'tenant.placement.manage') AS can_manage;
```

Result: `t`.

**Step 2 result: PASS.** Legacy role columns are absent from identity tables, the permission catalog grants `tenant.placement.manage` to placement staff, and canonical helpers return the expected context.

## Step 3 — RLS and exposure safety

| Check | Result | Expected |
|---|---|---|
| `for_all_missing_using` | 0 | 0 |
| `auth_rls_initplan` | 0 | 0 |
| `anon_executable_sd` | 0 | 0 |
| `anon_executable_non_sd` | 0 | 0 |
| `no_primary_key` | 0 | 0 |

Queries:

```sql
-- FOR ALL policies must have a USING clause
SELECT COUNT(*) FROM pg_policies WHERE schemaname='forge' AND cmd='ALL' AND (qual IS NULL OR qual='');

-- No direct auth.uid() outside (SELECT auth.uid() AS uid) wrapper
SELECT COUNT(*) FROM pg_policies WHERE schemaname='forge'
  AND (
    (qual ~ 'auth\.uid\(\)' AND qual !~ '\(\s*SELECT\s+auth\.uid\(\)\s+AS\s+uid\)')
    OR (with_check ~ 'auth\.uid\(\)' AND with_check !~ '\(\s*SELECT\s+auth\.uid\(\)\s+AS\s+uid\)')
  );

-- No anonymous executable functions
SELECT COUNT(*) FROM pg_proc p JOIN pg_namespace n ON n.oid=p.pronamespace
WHERE n.nspname='forge' AND p.prosecdef=true AND has_function_privilege('anon', p.oid, 'EXECUTE');
SELECT COUNT(*) FROM pg_proc p JOIN pg_namespace n ON n.oid=p.pronamespace
WHERE n.nspname='forge' AND p.prosecdef=false AND has_function_privilege('anon', p.oid, 'EXECUTE');

-- Every table has a primary/unique key
SELECT COUNT(*) FROM pg_tables pt WHERE pt.schemaname='forge'
  AND NOT EXISTS (
    SELECT 1 FROM pg_indexes pi
    WHERE pi.schemaname='forge' AND pi.tablename=pt.tablename
      AND pi.indexdef LIKE '%CREATE UNIQUE INDEX%'
  );
```

### FK index coverage

The canonical `db_health_check.sql` `unindexed_fk` check (exact `array_to_string` match) reports **11** remaining items in `forge`. Reverse-engineering shows all 11 are false positives where a single-column FK is covered by a composite index whose leading column matches the FK column (e.g., `tenant_id` in `(tenant_id, status)`, `group_id` in `(group_id, user_id)`, `feature_id` in `(feature_id, permission_id, action)`).

A covering-prefix-aware query returns **0** truly unindexed foreign keys after the Phase 1 index additions.

**Step 3 result: PASS with documented caveat.** All safety-critical checks pass. The 11 `unindexed_fk` items are composite-index false positives; no true unindexed FK remains.

## Step 4 — Blueprint idempotency and rerunability

### What was tested

- `000b_product_root_tables.sql` applied cleanly and is fully idempotent (`CREATE TABLE IF NOT EXISTS` / `CREATE INDEX IF NOT EXISTS`).
- `012_forge_indexes.sql` reapplied cleanly (`CREATE INDEX IF NOT EXISTS`).
- `000_catalog_seed.sql` reapplied cleanly (`DO` block with `ON CONFLICT DO NOTHING`).

### Known gap

Modules `003_module_groups_community.sql` and `005_module_jobs_placements.sql` create many RLS policies with `CREATE POLICY`. Postgres has no `CREATE OR REPLACE POLICY`, and the module scripts do not include a matching `DROP POLICY IF EXISTS` before **every** `CREATE POLICY`. This means:

- First apply on a clean database: **PASS**.
- Reapply on a database that already has the policies: may fail with `policy "..." already exists`.

This is acceptable for the **one-time production cutover** (schema rename) but is a rehearsal/maintenance risk. Phase 2 should add a `DROP POLICY IF EXISTS` guard for every policy in 003 and 005, or a single `drop_forge_module_policies.sql` reset script.

**Step 4 result: CONDITIONALLY PASS.** Core DDL and seed files are idempotent. Module policy scripts are one-time-clean only; marked for hardening before the production cutover rehearsal.

## Overall Phase 1 verdict: **CONDITIONALLY COMPLETE**

The `forge` target schema contract is now complete through modules 001–012, the canonical authorization kernel is functional, and the RLS exposure surface passes the baseline safety checks. The remaining gap is policy-script idempotency, which is a rehearsal/maintenance issue, not a schema contract issue.

## Decision log (Ashwin sign-off required before cutover)

| Decision | Chosen resolution | Status |
|---|---|---|
| Canonical tenant owner role | Keep `forge.tenant_role_enum` value `institute_owner`; V2 `tenant_owner` is design-only and not used in active code | Documented |
| Canonical read-only member | Keep `forge.tenant_role_enum` value `viewer`; legacy `member` fallback maps to `viewer` | Documented |
| `super_admin` dual-hat | Legacy `super_admin` profiles migrated with both `platform_admin` platform membership and `tenant_admin` tenant membership; new invitations map legacy `super_admin` to `tenant_admin` | Documented |
| `placement_admin` / `alumni_admin` / `content_moderator` / `support_admin` / `billing_admin` / `auditor` | Not added as tenant/platform roles; equivalent access is granted through permission catalog (`tenant.placement.manage`, `tenant.content.moderate`, `platform.support.access`, etc.) | Documented |
| `placement_officer` placement permission | Granted `tenant.placement.manage` to `placement_officer` and `admin` roles | Implemented |

## Files changed in Phase 1

- `supabase/schema_blueprints/forge/000b_product_root_tables.sql` (new)
- `supabase/schema_blueprints/forge/000_catalog_seed.sql`
- `supabase/schema_blueprints/forge/003_module_groups_community.sql` (added `DROP POLICY IF EXISTS` for networking policies)
- `supabase/schema_blueprints/forge/012_forge_indexes.sql` (added FK index fixes)
- `supabase/functions/admin-invite-user/index.ts`
