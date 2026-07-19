# ForgeCircle V2 Migration Strategy

**Mode:** Strategy only. Do not execute against production.

## Recommended path

The safest path is not to replace the live database immediately. Use V2 as a clean target and continue hardening the live DB in gates.

## Phase A — Current live DB stabilization

1. Fix Step 2 P0/P1 findings:
   - `tenant_memberships`
   - `tenant_customizations`
   - `tenant_entitlements`
   - `tenant_feature_flags`
   - `profiles`
   - `import_batch_rows`
2. Re-run the nine-table audit.
3. Run DB health check.
4. Run Gate 2 two-tenant authenticated tests.

Exit gate: no P0/P1 tenant-boundary findings.

## Phase B — Isolated V2 branch/project

1. Create a new Supabase branch or separate project.
2. Apply `000_bootstrap_core.sql`.
3. Apply module DDL in order:
   - `001_module_identity_admin.sql`
   - `002_module_alumni_directory.sql`
   - `003_module_groups_community.sql`
   - `004_module_events.sql`
   - `005_module_jobs_placements.sql`
   - `006_module_mentorship.sql`
   - `007_module_messaging.sql`
   - `008_module_notifications.sql`
   - `009_module_imports.sql`
   - `010_module_global_catalogs.sql`
   - `011_module_audit_support.sql`
4. Apply `012_v2_indexes.sql` (foreign-key index backfill).
5. Apply `seed_data.sql` (two tenants).
6. Run `two_tenant_tests.sql`.
7. Run `supabase/scripts/db_health_check.sql`.

**Local validation note:** if testing in a stock Postgres container rather than a Supabase branch, the `authenticated` and `service_role` defaults differ and a stock `auth.users` table may be missing Supabase-managed columns. Apply the local role/grant and `auth.users` column caveats from `README.md` before running the RLS tests.

Exit gate: two-tenant isolation proven in isolated environment, platform staff cannot read or write tenant data without an approved `support_access_sessions` row, module-disabled tenants are blocked, and all health checks pass.

## Phase C — Mapping from current DB to V2

Use `TABLE_DISPOSITION_MAP.md` (and `part1`/`part2`/`part3`) to map all 222 live `public` tables:

- **migrate** — keep as a canonical V2 table with the same or normalized name.
- **merge** — fold rows into a canonical V2 table (e.g. activity logs into `audit_events`).
- **archive** — retain historical data but off the active V2 read/write path.
- **drop** — clearly duplicate, mock, or unused tables.
- **compatibility view** — short-term view over V2 tables for old app paths (e.g. `user_roles`).

| Current concept | V2 target |
|---|---|
| `profiles.role` platform behavior | `platform_memberships` |
| tenant admins in `profiles.role` | `tenant_memberships` |
| `activity_events` / `activity_log` / `activity_logs` | `audit_events` |
| global module/package flags | `module_catalog` + `tenant_module_entitlements` |
| support/impersonation | `support_access_sessions` + `audit_events` |
| Tier 1 roots | direct `tenant_id` |
| Tier 2 child tables | parent-join RLS |
| Tier 3 user tables | `profiles.tenant_id` derivation |

Exit gate: every current live table has a V2 disposition (migrate, merge, archive, drop, or compatibility view) and the disposition map is reviewed.

## Phase D — Data migration rehearsal

1. Export schema-only and anonymized sample data.
2. Backfill V2 tenant and role tables.
3. Validate counts.
4. Validate orphan checks.
5. Validate two-tenant access.
6. Validate app flows against V2.

Exit gate: migration rehearsal passes without cross-tenant leaks.

## Phase E — Production cutover decision

Only after successful isolated rehearsal:

1. Freeze writes.
2. Final backup.
3. Migrate data.
4. Run health checks.
5. Run tenant isolation tests.
6. Enable application against V2.
7. Keep rollback window.

## Immediate recommendation

Do not start Phase B until Step 2 P0/P1 findings are fixed in the current live DB. Those findings are architecture boundary risks and must not be carried forward into V2.

## Forbidden shortcuts

- Do not copy all existing RLS policies into V2 unchanged.
- Do not keep global `admin` / `super_admin` as tenant authority.
- Do not use permissive tenant-scope policies as the only tenant boundary.
- Do not trust denormalized `tenant_id` on child tables without parent consistency.
- Do not enable `multi_tenant_enabled` until Gate 2 passes.
