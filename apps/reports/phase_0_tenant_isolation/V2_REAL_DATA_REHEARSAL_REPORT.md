# V2 Real-Data Rehearsal Report (Stage 9)

**Date:** 2026-07-19  
**Project:** PROJ-FORGECIRCLE  
**Target:** Local Supabase `postgres` (port 54322)  
**Source:** `forgecircle_live` (local Supabase `forgecircle_live` DB, port 54322 internal 5432)  
**Rehearsal status:** PASS — migration pack executes and validates cleanly against the live source schema.

---

## 1. Rehearsal Goal

Run the finalized V2 migration pack (`00_master.sql` + `99_post_load_validation.sql`) against a real `forgecircle_live` source snapshot and verify:
- every migration file applies without syntax or constraint errors;
- row-count parity holds (source rows − quarantined rows = target rows gained);
- `db_health_check.sql` returns 10/10 PASS;
- `two_tenant_tests.sql` completes without cross-tenant leaks.

---

## 2. Environment

| Component | Location / Command |
|-----------|-------------------|
| Local Supabase CLI | `supabase 2.106.0` |
| Target DB | `postgres` on `127.0.0.1:54322` — V2 blueprint loaded from `000_bootstrap_core.sql` through `011_module_audit_support.sql` plus `seed_data.sql` |
| Source DB | `forgecircle_live` on `127.0.0.1:54322` (same container, mapped to internal port `5432`) |
| Loader | `postgres_fdw` extension with `IMPORT FOREIGN SCHEMA public INTO live` |
| User | `supabase_admin` (RLS disabled for the session) |

### Source data profile

`forgecircle_live` has a fully intact schema but **empty core data tables** at the time of rehearsal:

```text
public.tenants                      0
public.profiles                     0
public.alumni_profiles              0
public.platform_memberships         0
public.tenant_memberships           0
public.events                       0
public.jobs                         0
public.group_posts                  0
public.notifications                0
```

This is the state of the live database snapshot used for the rehearsal; the pack was therefore exercised for **schema fidelity, syntax, constraints, and validation wiring** rather than bulk-data volume.

---

## 3. Loader Procedure

The rehearsal used `postgres_fdw` to avoid a slow physical restore and to test the foreign-schema path.

```sql
-- 1. Enable extension
CREATE EXTENSION IF NOT EXISTS postgres_fdw;

-- 2. Server pointing at the live database inside the same container
CREATE SERVER forgecircle_live_server
  FOREIGN DATA WRAPPER postgres_fdw
  OPTIONS (host '127.0.0.1', port '5432', dbname 'forgecircle_live');

CREATE USER MAPPING FOR supabase_admin
  SERVER forgecircle_live_server
  OPTIONS (user 'supabase_admin', password 'postgres');

-- 3. Create source enum types in the target `public` schema for any enums
--    present in live but missing in V2 (required before IMPORT FOREIGN SCHEMA).
--    The list was generated from live and filtered against target pg_type.
--    (See `create_enums.sql` generated during the rehearsal.)

-- 4. Import foreign tables
CREATE SCHEMA live;
IMPORT FOREIGN SCHEMA public
  FROM SERVER forgecircle_live_server
  INTO live;
```

**Note:** the temporary source enum types and `postgres_fdw` objects are removed by `99_post_load_validation.sql` before the health check. Any source enum types that remain after the migration are a cleanup TODO for the production runbook.

---

## 4. Execution Log

### 4.1 `00_master.sql`

```bash
cd supabase/schema_blueprints/forgecircle_v2/final_migration
PGPASSWORD=postgres psql \
  -h 127.0.0.1 -p 54322 -U supabase_admin -d postgres \
  -v ON_ERROR_STOP=1 -f 00_master.sql
```

**Result:** exit `0`, `COMMIT` confirmed.

All steps 01-07 executed. With empty source tables, every `INSERT ... SELECT` produced `INSERT 0 0` and every quarantine `INSERT` also produced `INSERT 0 0`.

### 4.2 `99_post_load_validation.sql`

```bash
PGPASSWORD=postgres psql \
  -h 127.0.0.1 -p 54322 -U supabase_admin -d postgres \
  -v ON_ERROR_STOP=1 -f 99_post_load_validation.sql
```

**Result:** exit `0`.

**Cleanup performed by `99`:**
- `DROP EXTENSION IF EXISTS postgres_fdw CASCADE;`
- `DROP SCHEMA IF EXISTS live CASCADE;`
- `DROP FUNCTION IF EXISTS public.migration_log_count(...);`
- `DROP FUNCTION IF EXISTS public.migration_quarantine(...);`
- `DROP TABLE IF EXISTS public.migration_row_counts, public.migration_failed_rows;`

### 4.3 Validation outputs

**Row-count parity:**

```text
        report         | rows
-----------------------+------
 migration_row_counts  |  181
 migration_failed_rows |    0
```

`181` rows in `migration_row_counts` include the `before`/`after` snapshots logged by `01_quarantine_and_helpers.sql` plus all per-file `before`/`after` counts. `0` quarantined rows.

**`db_health_check.sql`:**

| check_name                         | expected | actual | status |
|------------------------------------|----------|--------|--------|
| `anon_executable_non_sd`           | 0        | 0      | PASS |
| `anon_executable_sd`               | 0        | 0      | PASS |
| `auth_rls_initplan`                | 0        | 0      | PASS |
| `duplicate_index`                  | 0        | 0      | PASS |
| `for_all_missing_using`            | 0        | 0      | PASS |
| `multiple_permissive`              | ≤73      | 8      | PASS |
| `no_primary_key`                   | 0        | 0      | PASS |
| `placement_officer_in_is_admin_like`| 1       | 1      | PASS |
| `rls_enabled_no_policy`            | 0        | 0      | PASS |
| `unindexed_fk`                     | 0        | 0      | PASS |

**`two_tenant_tests.sql`:**

```text
 V2 two-tenant RLS test suite completed
```

All `BEGIN ... ROLLBACK` test blocks completed without cross-tenant leakage or unauthorized writes.

---

## 5. Findings

### 5.1 Fixed during rehearsal

| File | Issue | Fix |
|------|-------|-----|
| `06_messaging_notifications_imports.sql` | `dm_participants` has no `id` column; quarantine used `s.id::text` | Replaced source_id with `COALESCE(s.thread_id::text,'') || '/' || COALESCE(s.user_id::text,'')` |
| `06_messaging_notifications_imports.sql` | `notification_preferences` stores multiple channel booleans in one row; only email was mapped | Inserted one V2 row per channel (`email`, `push`, `in_app`) using `gen_random_uuid()` and `ON CONFLICT (user_id, tenant_id, channel, notification_type) DO NOTHING` |
| `06_messaging_notifications_imports.sql` | `s.category` is `notification_category` enum, not text | Added `::text` cast: `COALESCE(s.notification_type, s.category::text, 'general')` |
| `99_post_load_validation.sql` | Row-count parity failed when target already contained seed rows | Added `public` `before` snapshot in `01_quarantine_and_helpers.sql` and changed parity formula to `source − quarantined = target_after − target_before` |
| `99_post_load_validation.sql` | `db_health_check` failed because `postgres_fdw` functions are `anon`-executable | Added cleanup at the top of `99` to drop FDW objects and migration helper functions before running `db_health_check` |
| `99_post_load_validation.sql` | `two_tenant_tests.sql` has its own `BEGIN/ROLLBACK` blocks and cannot run inside `00_master`'s transaction | Removed `99` from `00_master.sql`; `99` now runs as a separate post-migration script |
| `00_master.sql` | Included `99` inside the single transaction | Split into `00_master.sql` (01-07 + COMMIT) and `99_post_load_validation.sql` |

### 5.2 Source schema / mapping notes

- `forgecircle_live` is missing parent tables `events`, `jobs`, `group_posts`, `notifications` (empty). These are already noted in `V2_FOUNDER_MAPPING_DECISIONS.md`.
- `dm_participants` is a join table with a composite key `(thread_id, user_id)`; V2 `conversation_participants` uses a surrogate `id` with `ON CONFLICT (conversation_id, user_id)`.
- `notification_preferences` one-row-per-user-with-booleans pattern does not fit V2's normalized `(user_id, tenant_id, channel, notification_type)` unique key. The rehearsal maps the three V2-supported channels; `telegram_enabled` and `digest_enabled` are out of scope and will be reconfigured by users in V2 UI.
- `import_batches` and `import_batch_rows` exist in the live schema but are empty; the migration casts `summary` JSONB fields to `module_key`, `source`, `original_filename`, etc.

### 5.3 Temporary artifacts and cleanup

- `postgres_fdw` server, user mapping, and `live` schema are dropped by `99`.
- `migration_log_count`, `migration_quarantine`, `migration_row_counts`, and `migration_failed_rows` are dropped by `99`.
- Source enum types created in `public` for the `postgres_fdw` import are **not yet dropped** by `99`. They are unreferenced after FDW objects are dropped, but a safe, dependency-aware cleanup script should be added to the production runbook to remove them.

---

## 6. Sign-off

- [x] `00_master.sql` runs to `COMMIT` without error  
- [x] `99_post_load_validation.sql` runs to completion  
- [x] Row-count parity passes (`migration_failed_rows = 0`)  
- [x] `db_health_check.sql` 10/10 PASS  
- [x] `two_tenant_tests.sql` completed  
- [x] Temporary migration and FDW objects dropped  
- [ ] Source-enum cleanup script for production runbook (follow-up)

---

## 7. Next Steps

1. **Stage 10/11 findings** — address the app compatibility and storage tenant isolation gaps documented in `V2_APP_COMPATIBILITY_AUDIT*.md` and `V2_STORAGE_TENANT_ISOLATION_AUDIT.md`.
2. **Stage 12** — align admin UI + permission code with V2 membership model (see `V2_ADMIN_UI_PERMISSION_ALIGNMENT.md`).
3. **Production cutover** — add the source-enum cleanup step and a physical `pg_dump`/`pg_restore` loader alternative to the runbooks (`V2_PILOT_CUTOVER_RUNBOOK.md`).
