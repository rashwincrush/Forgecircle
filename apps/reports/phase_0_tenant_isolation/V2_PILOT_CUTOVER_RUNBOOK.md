# V2 Pilot Cutover Runbook

**Date:** 2026-07-20  
**Scope:** Exact process for cutting over 1–2 pilot institutions to ForgeCircle V2  
**Audience:** Platform owner, platform admin, implementation admin, DBA, pilot tenant owners  
**Final review status:** Pre-cutover checklist items 1–8 validated against local Supabase; full UI smoke tests require staging environment with seeded pilot tenants and canonical accounts.  

---

## Pre-Cutover Checklist (T-7 days)

| # | Item | Owner | Evidence |
|---|------|-------|----------|
| 1 | Confirm pilot tenants: slug, legal name, primary domain, modules to enable, owner email | Implementation admin | `tenants` rows with `status = 'implementation'` |
| 2 | Back up `postgres` V2 DB and `forgecircle_live` source DB | DBA | pg_dump custom-format backups |
| 3 | Validate V2 blueprints load in a fresh environment | DBA/Platform admin | `db_health_check.sql` PASS on fresh reset |
| 4 | Validate final migration pack syntax in a rollback transaction | DBA/Platform admin | No errors against minimal `live` schema |
| 5 | Confirm `csv_files`, `avatars`, `resumes` storage buckets and policies are in place | Platform admin | `storage.buckets` + `storage.policies` |
| 6 | Confirm all Edge Functions (`import-processor`, auth, notifications) are deployed and type-checked | Platform admin | `deno check` pass, deployed functions list |
| 7 | Confirm web app build and lint pass | Frontend lead | `pnpm build` PASS; `pnpm lint` PASS (0 errors, 42 pre-existing warnings) |
| 8 | Confirm two-tenant RLS test suite passes | DBA | `two_tenant_tests.sql` PASS; `db_health_check.sql` 10/10 PASS |

---

## T-48h: Freeze Writes on Legacy Environment

1. Announce maintenance window to all non-pilot users.
2. Place legacy app in read-only mode for pilot data.
3. Stop background jobs (notifications, digest generation, imports) for pilot tenants.

---

## T-24h: Final Data Export / Snapshot

1. Take a final logical backup of `forgecircle_live`.
2. Copy the backup into the isolated migration environment as the `live` schema in `postgres`.
3. Do not use `sed` to rename schema; use a validated loader (e.g., `pg_restore --schema=...` or `dblink`/`postgres_fdw` with proper extension setup).

---

## T-0: Execute Cutover

### Step 1: Stop All Writes

- Disable login for pilot tenant users in legacy system.
- Stop Edge Functions and background workers that mutate legacy data.

### Step 2: Backup V2 Target DB

```bash
PGPASSWORD=postgres pg_dump -h 127.0.0.1 -p 54322 -U supabase_admin -Fc -f /backups/postgres_pre_cutover_$(date +%Y%m%d_%H%M%S).dump postgres
```

### Step 3: Load Final Migration Pack

```bash
PGPASSWORD=postgres psql -h 127.0.0.1 -p 54322 -U supabase_admin -d postgres -v ON_ERROR_STOP=1 -f /path/to/supabase/schema_blueprints/forgecircle_v2/final_migration/00_master.sql
```

The master runs:
1. `01_quarantine_and_helpers.sql`
2. `02_identity_core.sql`
3. `03_global_catalogs.sql`
4. `04_alumni_directory.sql`
5. `05_community_events_jobs.sql`
6. `06_messaging_notifications_imports.sql`
7. `07_audit_support_merge.sql`
8. `99_post_load_validation.sql`

### Step 4: Run Post-Load Validation

The `99_post_load_validation.sql` file executes:
- Row-count parity check against `public.migration_row_counts` and `public.migration_failed_rows`
- `db_health_check.sql`
- `two_tenant_tests.sql`
- Orphan quarantine check

If any check fails, the migration aborts with a raised exception. Roll back to the pre-cutover backup.

### Step 5: Verification Smoke Tests

Run the following in the V2 app and DB:

| Test | Command / Query | Expected |
|------|-----------------|----------|
| Pilot tenant A login | UI / `supabase.auth.signInWithPassword` | Success |
| Tenant A cannot see tenant B data | `SELECT COUNT(*) FROM public.profiles WHERE tenant_id = <tenant_b>` as tenant A user | 0 |
| Tenant owner/admin roles work | `SELECT role FROM public.tenant_memberships WHERE tenant_id = <tenant_a>` | `tenant_owner`, `tenant_admin` present |
| Module entitlements | `SELECT module_key FROM public.tenant_module_entitlements WHERE tenant_id = <tenant_a> AND is_enabled = true` | Expected modules enabled |
| Alumni import | Run `import-processor` dry-run + real import for tenant A | Success, rows in `import_batches` and `profiles` |
| Job/company listing | UI query against `public.jobs` and `public.companies` | Returns data for tenant A only |
| Support ticket | Create ticket as tenant admin, view as support admin | Cross-view works, internal messages hidden |
| Audit events | `SELECT COUNT(*) FROM public.audit_events WHERE tenant_id = <tenant_a>` | > 0 |

### Step 6: Enable Pilot Access

- Switch DNS / app config to V2 for pilot domains.
- Send go-live communication to pilot owners.
- Keep legacy system in read-only for 48 hours as a fallback.

---

## Rollback Plan

### Trigger Conditions

- `99_post_load_validation.sql` fails.
- Smoke tests fail for any pilot tenant.
- Data loss or cross-tenant leakage detected.

### Rollback Steps

1. Stop V2 writes for pilot tenants.
2. Restore `postgres` from the pre-cutover backup:

```bash
pg_restore -h 127.0.0.1 -p 54322 -U supabase_admin -d postgres --clean --create /backups/postgres_pre_cutover_*.dump
```

3. Re-enable legacy app read/write.
4. Notify pilot tenants of rollback and maintenance window extension.
5. Post-incident review: root cause, fix, re-cutover date.

---

## Post-Cutover (T+48h)

| # | Action | Owner |
|---|--------|-------|
| 1 | Monitor `public.audit_events` for errors or anomalous access | Platform admin |
| 2 | Verify `public.migration_failed_rows` is empty or accounted for | DBA |
| 3 | Confirm no orphan rows in child tables | DBA |
| 4 | Re-enable background jobs | Platform admin |
| 5 | Schedule decommission of legacy read-only environment | Platform owner |

---

## Contacts and Escalation

| Role | Responsibility | Escalation |
|------|----------------|------------|
| Platform owner | Go/no-go decision | — |
| Implementation admin | Migration execution | Platform owner |
| DBA | Backups, restores, DB health | Platform admin |
| Pilot tenant owner | Tenant-side validation | Implementation admin |
| Support admin | User-facing issues | Implementation admin |
