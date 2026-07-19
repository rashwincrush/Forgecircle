# V2 Final Migration Pack

**Date:** 2026-07-19  
**Path:** `supabase/schema_blueprints/forgecircle_v2/final_migration/`  
**Scope:** Deterministic, auditable SQL migration from `forgecircle_live` snapshot into ForgeCircle V2.

---

## Files

| # | File | Purpose | Status |
|---|------|---------|--------|
| 00 | `00_master.sql` | Sets `search_path`, runs the ordered pack in one transaction | Final |
| 01 | `01_quarantine_and_helpers.sql` | Creates `migration_failed_rows`, `migration_row_counts`, helper functions | Final |
| 02 | `02_identity_core.sql` | Tenants, profiles, platform/tenant memberships, customizations | Final |
| 03 | `03_global_catalogs.sql` | Feature catalog, packages, package features, tenant entitlements | Final |
| 04 | `04_alumni_directory.sql` | Profiles, education, companies, placement/mentor/mentee records | Final |
| 05 | `05_community_events_jobs.sql` | Groups, events, jobs, companies, placement drives | Final |
| 06 | `06_messaging_notifications_imports.sql` | Conversations, messages, notification prefs, imports | Final |
| 07 | `07_audit_support_merge.sql` | Audit events, support tickets, support messages | Final |
| 99 | `99_post_load_validation.sql` | Row-count parity, `db_health_check`, `two_tenant_tests` | Final |

---

## Conventions

- **Source schema:** `live` — a snapshot of `forgecircle_live` loaded into the same `postgres` database before the migration.
- **Target schema:** `public` — the V2 blueprint.
- **Execution role:** `service_role` or a role with RLS disabled.
- **Every migration file:**
  - Sets `SET search_path = live, public;`
  - Logs `before` row counts for each source table
  - Logs `after` row counts for each target table
  - Uses `WHERE EXISTS` guards against `public.tenants` / `public.profiles` / target parent tables
  - Sends excluded rows to `public.migration_failed_rows`
  - Includes a rollback note comment

---

## How to Run

### Pre-requisites

1. A fresh or backup-restore copy of `postgres` with V2 schema.
2. The `live` schema loaded with the `forgecircle_live` snapshot. Do **not** use a global `sed` rename; use one of:
   - `pg_dump --schema-only` + `pg_restore --schema=...` into a new `live` schema, or
   - `postgres_fdw` with `CREATE SCHEMA live; IMPORT FOREIGN SCHEMA public FROM SERVER forgecircle_live_server INTO live;` (temporary source enum types may need to be created in `public` for the import to succeed; see `V2_REAL_DATA_REHEARSAL_REPORT.md` for the exact procedure), or
   - a purpose-built loader script that correctly renames schema references.
3. Run as `service_role` or with RLS disabled.
4. Seed data (e.g. `seed_data.sql`) may be loaded after `00_master.sql` and before/after `99_post_load_validation.sql` as required by QA.

### Execution

```bash
PGPASSWORD=postgres psql \
  -h 127.0.0.1 \
  -p 54322 \
  -U supabase_admin \
  -d postgres \
  -v ON_ERROR_STOP=1 \
  -f /path/to/supabase/schema_blueprints/forgecircle_v2/final_migration/00_master.sql

PGPASSWORD=postgres psql \
  -h 127.0.0.1 \
  -p 54322 \
  -U supabase_admin \
  -d postgres \
  -v ON_ERROR_STOP=1 \
  -f /path/to/supabase/schema_blueprints/forgecircle_v2/final_migration/99_post_load_validation.sql
```

- `00_master.sql` wraps steps 01-07 in `BEGIN ... COMMIT`.
- `99_post_load_validation.sql` runs after the migration commits; it drops temporary FDW objects, runs `db_health_check.sql`, `two_tenant_tests.sql`, and row-count parity, then drops the migration-only audit tables.

### Rollback

If `00_master.sql` raises an exception, the transaction rolls back automatically.

To roll back after `00_master.sql` has committed:
1. Restore the pre-migration backup.
2. Or manually truncate the target tables populated by the pack and re-run.

---

## Validation

- `db_health_check.sql` — checks RLS, indexes, primary keys, anon grants, etc.
- `two_tenant_tests.sql` — checks cross-tenant isolation.
- `migration_row_counts` — before/after parity per table.
- `migration_failed_rows` — quarantined rows with reason and payload.

A successful cutover requires:
- Zero unaccounted row-count delta (`source - target - quarantined = 0`)
- `db_health_check` PASS
- `two_tenant_tests` PASS
- Any non-zero `migration_failed_rows` must be reviewed and accepted before activation.

---

## Known Decisions and Caveats

- `live.events`, `live.jobs`, `live.group_posts`, and `live.notifications` are empty; child rows for these are quarantined unless a parent is found in `public`.
- `notification_preferences` is only migrated for the `email` channel; other channels default to disabled and are set through the V2 UI.
- Legacy `admin` / `super_admin` role strings are mapped to V2 `tenant_role_enum` and `platform_role_enum` explicitly.
- Dropped columns with no V2 target are either discarded or archived into `metadata`/`before_data`/`after_data` JSONB fields as noted per file.

---

## Related Reports

- `V2_FOUNDER_MAPPING_DECISIONS.md` — mapping decisions for Stage 7
- `V2_TENANT_RECONSTRUCTION_PROGRESS.md` — overall progress and next steps
- `V2_TENANT_ONBOARDING_RUNBOOK.md` — how to onboard a new tenant after migration
- `V2_SUPPORT_AUDIT_WORKFLOW.md` — support access, audit logging
- `V2_PILOT_CUTOVER_RUNBOOK.md` — pilot cutover steps
- `V2_PILOT_LAUNCH_VALIDATION.md` — validation matrix for pilot launch
