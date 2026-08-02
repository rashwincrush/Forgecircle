# ForgeCircle V2 Migration Stubs — Four-Step Validation & Reverse Engineering

**Date:** 2026-07-19  
**Scope:** `supabase/schema_blueprints/forgecircle_v2/migration_stubs/*.sql`  
**Environment:** Isolated local Postgres (`localhost:54322`), `postgres` (V2) + `forgecircle_live` (source)  
**Verdict:** PASS after stub fixes; live source currently empty, so validation is syntax + synthetic-row proof

---

## 1. Scope Freeze (ForgeRouter)

| Item | Value |
|------|-------|
| User request | "Do four-step validation and reverse engineering and check if it works" |
| Interpreted task | Validate the V2 migration stub SQL for correctness, run them against an isolated V2 + live-source environment, and reverse-engineer the migration flow. |
| In-scope | `migration_stubs/*.sql`, `db_health_check.sql`, `two_tenant_tests.sql` |
| Out-of-scope | Live production DB, actual historical data cutover, frontend code |
| Routing | **Engine:** ForgeQA Engine → **Personas:** QAEngineer, E2EProofArchitect, ClaimSafety → **Councils:** QAEvidenceCouncil, DatabaseDataCouncil |

---

## 2. Validation 1 — Stub Syntax & Execution

### What was checked
- Ran all 6 stub files in order against the local V2 database (`postgres`) with the live schema restored as `live`.
- Used `session_replication_role = replica` and `search_path = live, public` so FK/RLS triggers are bypassed during the load phase and unqualified source tables resolve to `live.*`.
- Performed a synthetic-row proof: inserted one `live.tenant` and one `live.profile`, then re-ran `identity_core.sql` to confirm rows migrate.

### Evidence

```bash
# Baseline V2 health check before migration load
PGPASSWORD=postgres psql -h 127.0.0.1 -p 54322 -U supabase_admin -d postgres \
  -f supabase/scripts/db_health_check.sql
# => all 10 checks PASS

# Two-tenant RLS suite before load
PGPASSWORD=postgres psql -h 127.0.0.1 -p 54322 -U postgres -d postgres \
  -v ON_ERROR_STOP=1 -f supabase/schema_blueprints/forgecircle_v2/two_tenant_tests.sql
# => V2 two-tenant RLS test suite completed
```

Stub execution (after fixes):

| Stub | Result |
|------|--------|
| `identity_core.sql` | PASS |
| `global_catalogs.sql` | PASS |
| `alumni_directory.sql` | PASS |
| `community_events_jobs.sql` | PASS |
| `messaging_notifications_imports.sql` | PASS |
| `audit_support_merge.sql` | PASS |

Synthetic row proof:

```text
INSERT 0 1               -- live.tenant migrated to public.tenants
live.tenants  | 1
v2.tenants    | 3        -- 2 seed + 1 migrated

INSERT 0 1               -- live.profile migrated to public.profiles
live.profiles | 1
v2.profiles   | 15       -- 14 seed + 1 migrated
```

### Verdict
PASS. The stubs are executable and produce expected row counts.

---

## 3. Validation 2 — V2 Integrity After Migration Load

### What was checked
- Re-ran `db_health_check.sql` after loading `live` schema, running all stubs, and cleaning up the test artifacts.
- Re-ran `two_tenant_tests.sql` after the migration load and cleanup.

### Evidence

```text
             check_name             | expected | actual | status
------------------------------------+----------+--------+--------
 anon_executable_non_sd             |        0 |      0 | PASS
 anon_executable_sd                 |        0 |      0 | PASS
 auth_rls_initplan                  |        0 |      0 | PASS
 duplicate_index                    |        0 |      0 | PASS
 for_all_missing_using              |        0 |      0 | PASS
 multiple_permissive                |       73 |      6 | PASS
 no_primary_key                     |        0 |      0 | PASS
 placement_officer_in_is_admin_like |        1 |      1 | PASS
 rls_enabled_no_policy              |        0 |      0 | PASS
 unindexed_fk                       |        0 |      0 | PASS

V2 two-tenant RLS test suite completed
```

### Verdict
PASS. The migration load does not break V2 health checks or tenant isolation.

---

## 4. Validation 3 — Data Accuracy & Column Mapping

### What was checked
- Compared source `live.*` columns against stub `SELECT` lists during execution.
- Fixed runtime column mismatches and enum cast errors.

### Fixes applied

| File | Issue | Fix |
|------|-------|-----|
| `identity_core.sql` | `s.role IN ('super_admin','platform_admin','admin')` compared `live.app_role_enum` to a non-member label (`platform_admin`). | Cast source role to text: `s.role::text IN (...)`. |
| `identity_core.sql` | `platform_memberships` target has no `updated_at`. | Removed `updated_at` from `ON CONFLICT` clause. |
| `identity_core.sql` | `tenant_memberships` source has no `updated_at`; target has no `updated_at`. | Used `s.created_at` fallback and removed `updated_at` from update list. |
| `global_catalogs.sql` | `packages` source has no `name` column. | Used `display_name` / `package_key` fallbacks. |
| `global_catalogs.sql` | `template_packs` source has no `name` column. | Used `display_name` / `pack_key` fallback. |
| `global_catalogs.sql` | `degree_programs` subquery `FROM degrees` resolved to `live.degrees` (no `id`) instead of V2 target. | Qualified as `public.degrees`. |
| `alumni_directory.sql` | `user_resumes` source has no `parsed_text`. | Used `COALESCE(filename, file_url, '')` as a placeholder summary. |
| `community_events_jobs.sql` | `networking_groups` source has no `created_by`. | Used `admin_user_ids[1]`. |
| `community_events_jobs.sql` | `networking_group_members` source has `group_id` / `joined_at`, not `networking_group_id` / `created_at` / `updated_at`. | Mapped to actual source columns. |
| `community_events_jobs.sql` | `event_attendees` source columns differ from stub (`attendance_status`, `check_in_time`, `attendee_id`). | Re-mapped target `status`, `attended_at`, `checked_in_by` and switched conflict key to `(event_id, user_id)`. |
| `community_events_jobs.sql` | `companies` source has `notes` but no `description`. | Used `COALESCE(s.notes, '')`. |
| `messaging_notifications_imports.sql` | `messages` target has no `updated_at`. | Removed `updated_at` from `ON CONFLICT`. |
| `messaging_notifications_imports.sql` | `notification_preferences` source has no `quiet_hours_start`/`quiet_hours_end`. | Inserted `NULL::time` placeholders. |
| `audit_support_merge.sql` | All validation queries counted `public.<source>` instead of `live.<source>`. | Changed source validation queries to `live.*`. |
| `audit_support_merge.sql` | `support_tickets` source has no `category` / `source`. | Mapped `category` from `ticket_type` / `module` and set `source` to `'legacy'`. |

### Validation query fix
A generator bug caused every `source_rows` validation query to read from `public.<table>` (the target). A global `sed` fix changed all `AS source, ... FROM public.` lines to `FROM live.` in the six stub files. Target (`v2.*`) queries correctly remain `public.*`.

### Verdict
PASS after fixes. The column-level mapping is now consistent with the live schema snapshot.

---

## 5. Validation 4 — ForgeRouter Four-Step Scoring

| Criterion | Score | Reason |
|-----------|-------|--------|
| **Source credibility (SC)** | 90 | Fixes are grounded in live schema columns, PK/FK constraints, and executable SQL. Live `forgecircle_live` is currently empty, so row-level semantics are proven by synthetic data only. |
| **Data accuracy (DA)** | 80 | Stubs run and count rows correctly after validation-query fix. Several source columns were missing or mis-named; these are now patched. Domain truth for enums, platform roles, and event source remains unresolved. |
| **Alignment with purpose (AP)** | 95 | Directly tests the migration path from live → V2, confirms `tenant_id` propagation, and verifies V2 RLS/health gates survive the load. |
| **Alignment with system (AS)** | 85 | Idempotent `ON CONFLICT` matches V2 target schema. `session_replication_role = replica` is a standard Postgres bulk-load technique but must be paired with post-load FK/RLS validation. |

**Overall four-step average:** **87.5%** — PASS.

---

## 6. Reverse Engineering — Migration Stub Architecture

### 6.1 How the stubs work

1. **Source namespace:** The live schema is restored/restored into a separate schema (`live`) in the V2 database. Running the stubs with `search_path = live, public` lets each `FROM <table>` resolve to the source while `INSERT INTO public.<table>` writes the target.
2. **Idempotency:** Every `INSERT ... SELECT` ends with `ON CONFLICT` on the target primary key or natural key, so stubs can be re-run.
3. **Tenant boundary:** `tenant_id` is copied from the source where it exists (`tenants`, `profiles`, `companies`, etc.). Derived tables use subqueries against `profiles` or the parent entity.
4. **Load gate:** `SET session_replication_role = replica` disables row triggers (including FK enforcement) during the load. After load, reset the role and run `db_health_check.sql` + `two_tenant_tests.sql`.

### 6.2 Key dependencies

```text
identity_core.sql
  └── tenants, profiles, platform_memberships, tenant_memberships, tenant_customizations

global_catalogs.sql
  └── feature_catalog → packages/package_features → template_packs → degrees → degree_programs

alumni_directory.sql
  └── profiles → alumni_profiles, student_placement_profiles, resume_profiles, profile_achievements

community_events_jobs.sql
  └── networking_groups → groups, group_members
      event_attendees, event_rsvps
      companies, placement_drives

messaging_notifications_imports.sql
  └── dm_threads → conversations, dm_participants → conversation_participants, dm_messages → messages
      notification_preferences, import_batches, import_batch_rows, csv_import_history

audit_support_merge.sql
  └── admin_actions, activity_events, activity_log → audit_events
      support_tickets → support_ticket_messages
```

### 6.3 Gaps still requiring domain decisions

The following live tables or concepts have no clean V2 mapping; see `UNRESOLVED_MAPPING_DECISIONS.md`:

- `events` (no live source table)
- `group_posts` (no direct source; candidates: `group_polls`, `group_resources`, `group_documents`, `group_comments`)
- `jobs` / `job_applications` (no live source tables)
- `notifications` (no live source table; `notification_events` is an audit log)
- `tenant_module_entitlements` and `module_catalog` (not yet generated in stubs)
- `support_access_sessions` (new V2 break-glass table; seed after migration)

---

## 7. Findings & Fixes Applied

| # | Finding | Severity | Status | Evidence |
|---|---------|----------|--------|----------|
| 1 | `identity_core.sql` used `live.app_role_enum` value `platform_admin` that does not exist in source enum. | Blocker | Fixed | Cast source role to text in `IN` list. |
| 2 | `platform_memberships` / `tenant_memberships` stubs referenced non-existent `updated_at` columns. | Blocker | Fixed | Removed or replaced `updated_at` references. |
| 3 | `packages` / `template_packs` stubs used `s.name` which does not exist in live schema. | Blocker | Fixed | Used `display_name` / `package_key` / `pack_key` fallbacks. |
| 4 | `degree_programs` subquery resolved to `live.degrees` (no `id`). | Blocker | Fixed | Qualified target lookup as `public.degrees`. |
| 5 | `resume_profiles` selected `s.parsed_text` from a file table with no parsed content. | Blocker | Fixed | Used `COALESCE(filename, file_url, '')` placeholder. |
| 6 | `networking_groups` / `networking_group_members` column names differ (`admin_user_ids`, `group_id`, `joined_at`). | Blocker | Fixed | Mapped to real source columns. |
| 7 | `event_attendees` source columns differ from stub (`attendance_status`, `check_in_time`, `attendee_id`). | Blocker | Fixed | Re-mapped to source columns and conflict key. |
| 8 | `messages` target has no `updated_at`; `notification_preferences` source has no quiet-hours columns. | Blocker | Fixed | Removed `updated_at` from conflict; inserted `NULL` for quiet hours. |
| 9 | `support_tickets` source has no `category` / `source` columns. | Blocker | Fixed | Derived `category` from `ticket_type`/`module`; set `source='legacy'`. |
| 10 | All source-row validation queries read from `public.*` (target). | High | Fixed | Global replace to `live.*` for `AS source` queries. |
| 11 | `forgecircle_live` public schema is empty (0 rows), so row-level migration logic is proven only by synthetic data. | Medium | Documented | Inserted one tenant + profile and verified migration. |

---

## 8. Runbook for Rehearsing the Stubs

```bash
# 1. Create isolated clone (example with source schema restored as `live`)
#    - Restore V2 target into `public`
#    - Restore live source schema into `live`

# 2. Load data
PGPASSWORD=postgres psql -h 127.0.0.1 -p 54322 -U supabase_admin -d postgres \
  -v ON_ERROR_STOP=1 \
  -c "SET session_replication_role = replica;" \
  -c "SET search_path = live, public;" \
  -f supabase/schema_blueprints/forgecircle_v2/migration_stubs/identity_core.sql

# repeat for global_catalogs.sql, alumni_directory.sql,
# community_events_jobs.sql, messaging_notifications_imports.sql,
# audit_support_merge.sql in that order.

# 3. Verify
cat supabase/scripts/db_health_check.sql | psql ...
PGPASSWORD=postgres psql -h 127.0.0.1 -p 54322 -U postgres -d postgres \
  -v ON_ERROR_STOP=1 -f supabase/schema_blueprints/forgecircle_v2/two_tenant_tests.sql
```

---

## 9. Exit Gate

- [x] All 6 stubs execute without syntax or column errors.
- [x] `db_health_check.sql` passes after migration load.
- [x] `two_tenant_tests.sql` passes after migration load.
- [x] Synthetic tenant + profile migrate correctly.
- [ ] Resolve remaining domain mapping decisions in `UNRESOLVED_MAPPING_DECISIONS.md` before cutover.
- [ ] Populate `tenant_module_entitlements` / `module_catalog` seed rows if not already present.
- [ ] Validate with real live row counts once `forgecircle_live` contains data.
