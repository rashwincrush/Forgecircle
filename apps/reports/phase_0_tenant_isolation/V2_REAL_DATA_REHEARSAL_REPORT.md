# V2 Real-Data Rehearsal Report (Stage 9)

**Date:** 2026-07-20  
**Project:** PROJ-FORGECIRCLE  
**Target:** Local Supabase `postgres` (127.0.0.1:54322)  
**Source:** `forgecircle_live` (127.0.0.1:54322 / internal container port 5432)  
**Rehearsal status:** Core migration pack (01, 02, 04-07) executes cleanly in a rollback transaction; `00_master.sql` and `99_post_load_validation.sql` need corrections before they can be used end-to-end.

---

## 1. Rehearsal Goal

Run the finalized V2 migration pack against a real `forgecircle_live` source snapshot and verify:

- every migration file applies without syntax, column, or constraint errors;
- row counts and quarantine rows are recorded correctly;
- `db_health_check.sql` returns PASS for all checks;
- `two_tenant_tests.sql` completes without cross-tenant leaks;
- the target `postgres` DB is not mutated by the rehearsal.

All work was performed against the local Supabase instance only; no production or remote systems were touched.

---

## 2. Environment

| Component | Value |
|-----------|-------|
| Host / port | `127.0.0.1:54322` |
| Target DB | `postgres` — V2 blueprint loaded from `000_bootstrap_core.sql` through `011_module_audit_support.sql` plus `seed_data.sql` |
| Source DB | `forgecircle_live` (same Postgres cluster; the FDW connection inside the container uses internal port `5432`) |
| User | `supabase_admin` (RLS bypassed for migration session) |
| Source schema method | `postgres_fdw` via `CREATE SERVER` + `IMPORT FOREIGN SCHEMA public INTO live` |

### 2.1 Source data profile

`forgecircle_live` has an intact schema but **empty data** in every table that is mapped by the final migration pack. The only data-bearing objects are two views (`event_stats` with 1 synthetic NULL row, `v_job_error_codes` with 10 static rows), which are not consumed by the migration stubs.

Relevant source row counts:

| Migration group | Source table | Rows |
|-----------------|--------------|------|
| **identity_core** | `tenants` | 0 |
| | `profiles` | 0 |
| | `tenant_memberships` | 0 |
| | `tenant_customizations` | 0 |
| **alumni_directory** | `profiles` | 0 |
| | `student_placement_profiles` | 0 |
| | `user_resumes` | 0 |
| | `profile_achievements` | 0 |
| **community_events_jobs** | `networking_groups` | 0 |
| | `networking_group_members` | 0 |
| | `event_attendees` | 0 |
| | `event_rsvps` | 0 |
| | `companies` | 0 |
| | `placement_drives` | 0 |
| **messaging_notifications_imports** | `dm_threads` | 0 |
| | `dm_participants` | 0 |
| | `dm_messages` | 0 |
| | `notification_preferences` | 0 |
| | `import_batches` | 0 |
| | `import_batch_rows` | 0 |
| | `csv_import_history` | 0 |
| **audit_support_merge** | `admin_actions` | 0 |
| | `activity_events` | 0 |
| | `activity_log` | 0 |
| | `support_tickets` | 0 |
| | `support_ticket_messages` | 0 |
| **global_catalogs** (stub only) | `feature_catalog` | 0 |
| | `packages` | 0 |
| | `package_features` | 0 |
| | `template_packs` | 0 |
| | `degrees` | 0 |
| | `degree_programs` | 0 |

Parent tables `events`, `jobs`, `group_posts`, and `notifications` do not exist in `forgecircle_live`, matching the `V2_FOUNDER_MAPPING_DECISIONS.md` notes.

---

## 3. Rehearsal Method

1. Established the source snapshot as a foreign schema inside `postgres`:

```sql
CREATE EXTENSION IF NOT EXISTS postgres_fdw;
CREATE SERVER forgecircle_live_server2
  FOREIGN DATA WRAPPER postgres_fdw
  OPTIONS (host '127.0.0.1', port '5432', dbname 'forgecircle_live');
CREATE USER MAPPING FOR CURRENT_USER SERVER forgecircle_live_server2
  OPTIONS (user 'supabase_admin', password 'postgres');
CREATE SCHEMA live;
IMPORT FOREIGN SCHEMA public FROM SERVER forgecircle_live_server2 INTO live;
```

2. Ran the migration files inside `BEGIN ... ROLLBACK` transactions, one wrapper per file, so the target `public` schema was never committed.
3. Captured `public.migration_failed_rows` and `public.migration_row_counts` before the `ROLLBACK`.
4. Ran `db_health_check.sql` and `two_tenant_tests.sql` separately against the unchanged `postgres` V2 schema.
5. Dropped the `live` schema, `postgres_fdw` server, user mapping, extension, and temporary `fc_live_clone` database. The `postgres` target was verified to have the same row counts as before the rehearsal.

---

## 4. Per-Migration-File Results

All core files ran with `INSERT 0 0` for every migration `INSERT ... SELECT` and quarantine `INSERT`. Target "after" counts show existing V2 seed rows only; no source rows were migrated because the source is empty.

| File | Source rows | Inserted rows | Quarantined rows | Errors |
|------|-------------|---------------|------------------|--------|
| `01_quarantine_and_helpers.sql` | n/a | n/a | 0 | None |
| `02_identity_core.sql` | tenants 0, profiles 0, tenant_memberships 0, tenant_customizations 0 | 0 | 0 | None |
| `04_alumni_directory.sql` | profiles 0, student_placement_profiles 0, user_resumes 0, profile_achievements 0 | 0 | 0 | None |
| `05_community_events_jobs.sql` | networking_groups 0, networking_group_members 0, event_attendees 0, event_rsvps 0, companies 0, placement_drives 0 | 0 | 0 | None |
| `06_messaging_notifications_imports.sql` | dm_threads 0, dm_participants 0, dm_messages 0, notification_preferences 0, import_batches 0, import_batch_rows 0, csv_import_history 0 | 0 | 0 | None |
| `07_audit_support_merge.sql` | admin_actions 0, activity_events 0, activity_log 0, support_tickets 0, support_ticket_messages 0 | 0 | 0 | None |
| `03_global_catalogs.sql` (final pack) | n/a | n/a | n/a | **Missing file** — `00_master.sql` references it at line 19-20 |
| `99_post_load_validation.sql` | n/a | n/a | n/a | **Incompatible inside rollback tx** — drops source schema and then `two_tenant_tests` fails with `invalid input syntax for type uuid: ""` at `two_tenant_tests.sql:142` |

### 4.1 Target "after" counts observed in rollback runs (seed data, unchanged)

| Migration file | Target table | After count |
|----------------|--------------|-------------|
| `02_identity_core.sql` | `public.tenants` | 2 |
| | `public.profiles` | 14 |
| | `public.platform_memberships` | 2 |
| | `public.tenant_memberships` | 14 |
| | `public.tenant_customizations` | 0 |
| `04_alumni_directory.sql` | `public.alumni_profiles` | 3 |
| | `public.student_placement_profiles` | 0 |
| | `public.user_resumes` | 0 |
| | `public.resume_profiles` | 0 |
| | `public.profile_achievements` | 0 |
| `05_community_events_jobs.sql` | `public.groups` | 2 |
| | `public.group_members` | 4 |
| | `public.event_attendees` | 0 |
| | `public.event_rsvps` | 2 |
| | `public.companies` | 0 |
| | `public.placement_drives` | 0 |
| `06_messaging_notifications_imports.sql` | `public.conversations` | 2 |
| | `public.conversation_participants` | 4 |
| | `public.messages` | 2 |
| | `public.notification_preferences` | 0 |
| | `public.import_batches` | 3 |
| | `public.import_batch_rows` | 3 |
| | `public.csv_import_history` | 0 |
| `07_audit_support_merge.sql` | `public.audit_events` | 5 |
| | `public.support_tickets` | 0 |
| | `public.support_ticket_messages` | 0 |

---

## 5. Validation Results

### 5.1 `db_health_check.sql`

All checks PASS.

| check_name | expected | actual | status |
|------------|----------|--------|--------|
| `anon_executable_non_sd` | 0 | 0 | PASS |
| `anon_executable_sd` | 0 | 0 | PASS |
| `auth_rls_initplan` | 0 | 0 | PASS |
| `duplicate_index` | 0 | 0 | PASS |
| `for_all_missing_using` | 0 | 0 | PASS |
| `multiple_permissive` | ≤73 | 8 | PASS |
| `no_primary_key` | 0 | 0 | PASS |
| `placement_officer_in_is_admin_like` | 1 | 1 | PASS |
| `rls_enabled_no_policy` | 0 | 0 | PASS |
| `unindexed_fk` | 0 | 0 | PASS |

### 5.2 `two_tenant_tests.sql`

Run separately from the migration pack: exit code `0`. Final output:

```text
 V2 two-tenant RLS test suite completed
```

---

## 6. Issues and Blockers

1. **`00_master.sql` cannot run as-is** (`00_master.sql:19-20`)
   - It `\ir 03_global_catalogs.sql`, which does not exist in `supabase/schema_blueprints/forgecircle_v2/final_migration/`.
   - The corresponding stub is at `supabase/schema_blueprints/forgecircle_v2/migration_stubs/global_catalogs.sql`, but it is not integrated into the final pack.

2. **`99_post_load_validation.sql` is not safe inside a migration transaction** (`99_post_load_validation.sql:56-62`)
   - It drops `postgres_fdw`, the `live` source schema, and migration helper objects, then runs `db_health_check.sql` and `two_tenant_tests.sql`.
   - Inside a `BEGIN ... ROLLBACK` transaction it drops the source schema mid-flight and then `two_tenant_tests.sql:142` fails with `invalid input syntax for type uuid: ""`.
   - It must be run as a separate post-commit/post-cleanup step.

3. **`global_catalogs.sql` stub is not production-ready** (`migration_stubs/global_catalogs.sql`)
   - It lacks `SET search_path = live, public;`, so `FROM feature_catalog` resolves to the target `public.feature_catalog`, which does not have `display_name`.
   - A quick rollback run produced:
     ```text
     ERROR:  column s.display_name does not exist
     LINE 14:   COALESCE(NULLIF(TRIM(s.display_name),''), s.feature_key)::...
     ```

4. **Row-count parity in `99_post_load_validation.sql` is fragile for a seeded target** (`99_post_load_validation.sql:11-51`)
   - The parity formula `(v_source - v_quarantined) = (v_target - v_target_before)` expects a target "before" snapshot. The migration files do not record target `before` counts, and the V2 target already contains seed rows. The check will therefore fail unless the target is empty before migration.

5. **`04_alumni_directory.sql` row-count logging has a duplicate / missing entry** (`04_alumni_directory.sql:164`)
   - It logs `public.user_resumes` instead of `public.resume_profiles` for the `resume_profiles` migration, and it re-logs `live.user_resumes` as "before" for both `user_resumes` and `resume_profiles`, inflating `migration_row_counts`.

6. **Source DB is empty for all migration-relevant tables**
   - The rehearsal validates SQL mapping and constraints only. A populated `forgecircle_live` dump must be rehearsed again before cutover.

---

## 7. Recommended Fixes Before Cutover

1. Add `03_global_catalogs.sql` to `final_migration/` and ensure it starts with `SET search_path = live, public;`, or remove its `\ir` from `00_master.sql` and document that global catalogs are migrated separately.
2. Split `99_post_load_validation.sql` into:
   - a row-count parity check that runs before cleanup (and can be included inside the migration transaction), and
   - a post-cleanup script that drops FDW/helper objects and then runs `db_health_check.sql` + `two_tenant_tests.sql`.
3. Fix `04_alumni_directory.sql` to log `public.resume_profiles` after count instead of `public.user_resumes`, and avoid duplicate `live.user_resumes` before counts.
4. Either log target `before` counts before migration or adjust the `99` parity check to compare `source - quarantined` to `target_after` when the target is empty.
5. Re-run this rehearsal with a non-empty `forgecircle_live` snapshot to validate data casting, quarantine logic, and row-count parity under real volume.

---

## 8. Rollback Notes

- Every migration `INSERT` and `UPDATE` was executed inside a `BEGIN ... ROLLBACK` transaction; the target `postgres` `public` schema was not mutated.
- After the rehearsal the following were removed from `postgres`:
  - `live` foreign-data schema
  - `forgecircle_live_server2` foreign server and user mapping
  - `postgres_fdw` extension
  - `public.migration_failed_rows`, `public.migration_row_counts`, `public.migration_log_count()`, `public.migration_quarantine()`
- The temporary clone database `fc_live_clone` was dropped.
- `forgecircle_live` was only read (via FDW); no DDL or DML was run against it.
- Verified unchanged target baseline for key tables:
  - `public.tenants` = 2
  - `public.profiles` = 14
  - `public.groups` = 2
  - `public.events` = 2
  - `public.audit_events` = 5

---

## 9. Executive Summary

- **Core migration pack (01, 02, 04, 05, 06, 07) executes cleanly** against the empty `forgecircle_live` source snapshot.
- **0 source rows migrated, 0 quarantined rows, 0 errors** in the core data migration.
- **`db_health_check.sql` and `two_tenant_tests.sql` both pass** when run against the unchanged V2 target.
- **Full end-to-end pack (`00_master.sql` + `99_post_load_validation.sql`) is not yet runnable**: `03_global_catalogs.sql` is missing, and `99` must be split into a validation step and a cleanup step.
- No production data or secrets were touched; all changes were rolled back or explicitly dropped.
