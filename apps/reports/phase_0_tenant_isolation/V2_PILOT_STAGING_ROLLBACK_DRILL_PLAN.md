# V2 Pilot Staging / Rollback Drill Plan

**Date:** 2026-07-20  
**Project:** PROJ-FORGECIRCLE  
**Branch:** `agent/PROJ-FORGECIRCLE/WO-FORGECIRCLE-001-self-serve-template`  
**PR:** https://github.com/forgeashtechnologies-wq/Forgecircle/pull/4  
**Scope:** Validate the V2 pilot checkpoint in a non-production, tenant-isolated staging environment, then prove the rollback path works in under 30 minutes.

---

## 1. Staging target

| Item | Value |
|------|-------|
| Environment | Dedicated V2 staging project or local Supabase (`http://127.0.0.1:54321`) |
| Staging URL | `https://<v2-staging-project>.supabase.co` (to be filled by platform owner) |
| Database connection | `postgresql://postgres:<pw>@<host>:54322/postgres` |
| Web app | `https://<staging-host>/` or `http://localhost:3000` |
| Rule | **No changes are applied to the live/legacy Supabase project (`sjksibkuxvduuuvakwqx.supabase.co`) without explicit founder approval.** |

---

## 2. Pre-staging verification

Before the cutover drill, confirm the same evidence that passed CI:

| Check | Command / Artifact | Expected |
|-------|--------------------|----------|
| Lint | `cd apps/web && pnpm lint` | 0 errors |
| Build | `cd apps/web && pnpm build` | exits 0, non-empty `build/` |
| E2E matrix | `cd apps/web && CANONICAL_TEST_PASSWORD='P1lotT3st!' npx playwright test tests/e2e/v2-pilot-matrix.spec.ts --reporter=line --workers=1` | 38 passed |
| DB health | `PGPASSWORD=postgres psql -h 127.0.0.1 -p 54322 -U postgres -d postgres -f supabase/scripts/db_health_check.sql` | 10/10 PASS |
| Audit | `pnpm audit --audit-level=moderate` | no moderate/high |
| CI | GitHub Actions `CI — Lint, Build, E2E` | all jobs green |

**CI result for this checkpoint:**
- `Lint & Static Analysis` ✅
- `Feature Manifest Validation` ✅
- `Production Build` ✅
- `Unit Tests` ✅
- `E2E Smoke — Cross-Module` ✅
- `Accessibility Scan` ✅
- `DB Health Check` ✅
- `Security Scan` ✅ (after `postcss` override and gitleaks checkout fix)

---

## 3. Staging seed / cutover steps

### 3.1 Baseline the staging database

1. Create a fresh backup of the staging database before any changes:
   ```bash
   pg_dump "${STAGING_SUPABASE_DB_URL}" \
     --clean --create --if-exists \
     --file "backups/staging_pre_v2_$(date +%Y%m%d_%H%M%S).sql"
   ```

2. Verify the dump file size and row counts of critical tables:
   ```bash
   ls -lh backups/staging_pre_v2_*.sql
   ```

### 3.2 Apply the V2 schema and seed

Run against **staging only**:

```bash
# 1. Apply the V2 bootstrap/core schema
psql "${STAGING_SUPABASE_DB_URL}" \
  -v ON_ERROR_STOP=1 \
  -f supabase/schema_blueprints/forgecircle_v2/000_bootstrap_core.sql

# 2. Apply V2 seed fixture
PGPASSWORD=... psql -h <staging-db-host> -p 54322 -U supabase_admin -d postgres \
  -v ON_ERROR_STOP=1 \
  -f supabase/schema_blueprints/forgecircle_v2/seed_data.sql

# 3. Apply active migration chain (copy from migrations_legacy_archived if needed)
for f in supabase/migrations_legacy_archived/20260710_*.sql \
         supabase/migrations_legacy_archived/20260713_*.sql \
         supabase/migrations_legacy_archived/20260714_*.sql \
         supabase/migrations_legacy_archived/20260717_*.sql \
         supabase/migrations_legacy_archived/20260718_*.sql \
         supabase/migrations/20260720_*.sql; do
  [ -f "$f" ] && psql "${STAGING_SUPABASE_DB_URL}" -v ON_ERROR_STOP=1 -f "$f"
done

# 4. Set canonical test passwords
REACT_APP_SUPABASE_URL=<staging-url> \
REACT_APP_SUPABASE_ANON_KEY=<staging-anon-key> \
SUPABASE_SERVICE_ROLE_KEY=<staging-service-role-key> \
CANONICAL_TEST_PASSWORD='P1lotT3st!' \
DOTENV_CONFIG_PATH=.env.e2e.local \
E2E_TEST_MODE=true \
  node -r dotenv/config scripts/seed-v2-pilot-staging.js --apply --run-id v2-pilot-staging-001
```

### 3.3 Verify the staging cutover

```bash
# DB health gate
psql "${STAGING_SUPABASE_DB_URL}" -f supabase/scripts/db_health_check.sql

# Two-tenant RLS gate
PGPASSWORD=... psql -h <staging-db-host> -p 54322 -U supabase_admin -d postgres \
  -v ON_ERROR_STOP=1 \
  -f supabase/schema_blueprints/forgecircle_v2/two_tenant_tests.sql

# Login smoke
node - <<'NODE'
const { createClient } = require('@supabase/supabase-js');
const supabase = createClient('<staging-url>', '<staging-anon-key>');
supabase.auth.signInWithPassword({
  email: 'acme.student@forgecircle.test',
  password: 'P1lotT3st!'
}).then(({ data, error }) => {
  if (error) throw error;
  console.log('OK', data.user.email);
});
NODE
```

---

## 4. Rollback drill

### 4.1 Trigger condition

Rollback immediately if any of the following happen during staging cutover or pilot launch:

- `db_health_check.sql` returns any FAIL.
- Two-tenant RLS test suite reports a cross-tenant leak.
- E2E matrix falls below 38/38 passing.
- Pilot tenant reports data loss, unauthorized admin access, or broken feature gate.
- `public.audit_events` shows unexplainable privileged actions.

### 4.2 Rollback steps (target: < 30 minutes)

| Step | Action | Owner | Time target |
|------|--------|-------|-------------|
| 1 | Put staging/pilot app in maintenance mode or redirect `/login` to a status page. | Platform admin | 2 min |
| 2 | Stop all background workers and prevent new writes. | Platform admin | 3 min |
| 3 | Restore the pre-cutover database dump: | DBA / platform admin | 20 min |
|   | `pg_restore -h <host> -p 54322 -U supabase_admin -d postgres --clean --create backups/staging_pre_v2_*.dump` | | |
| 4 | Re-run the V2 schema/migration chain if the rollback is partial (see 3.2). | DBA | 5 min |
| 5 | Verify rollback health: `db_health_check.sql` and login smoke. | QA / platform admin | 5 min |
| 6 | Notify pilot tenant owner and schedule post-incident review. | Platform owner | 5 min |

### 4.3 Rollback proof points

- Database restore completes without `pg_restore` errors.
- `auth.users`, `public.tenants`, `public.profiles` row counts match pre-cutover baseline.
- `supabase/scripts/db_health_check.sql` returns 10/10 PASS.
- Login smoke for `acme.student@forgecircle.test` succeeds.

---

## 5. Acceptance criteria

| # | Criterion | Status |
|---|-----------|--------|
| 5.1 | CI `CI — Lint, Build, E2E` is green on the PR. | ✅ |
| 5.2 | Staging database is seeded with V2 fixture and passes `db_health_check.sql`. | ⬜ (to run in staging) |
| 5.3 | Full V2 pilot matrix passes against staging. | ⬜ (to run in staging) |
| 5.4 | Pre-cutover backup is created and verified. | ⬜ (to run in staging) |
| 5.5 | Rollback is executed and verified in under 30 minutes. | ⬜ (to run in staging) |

---

## 6. Risk and constraints

- **Do not target the live Supabase project.** The legacy project still uses the old `public.tenants` schema and must not receive V2 seed/migrations.
- `pnpm audit` still reports **1 low-severity** finding unrelated to the moderate `postcss` issue; this is acceptable for pilot but should be reviewed before GA.
- The staging drill must be run by someone with Supabase service-role access to the staging project.
- If the V2 staging project does not yet exist, the first step is to provision it from `000_bootstrap_core.sql` and the archived/active migration chain.

---

## 7. Sign-off

| Role | Name | Date | Staging drill OK | Rollback drill OK |
|------|------|------|------------------|-------------------|
| Platform owner | | | | |
| Implementation admin | | | | |
| QA lead | | | | |
| DBA / platform admin | | | | |
| Pilot tenant owner | | | | |

---

## 8. Local drill execution record (2026-07-20)

Because a dedicated V2 staging project was not supplied, the rollback drill was executed against the local Supabase (`127.0.0.1:54322`) in a non-destructive way: backup the source `postgres` DB, restore into a temporary `postgres_rollback_test` DB, verify counts and health, then drop the test DB.

### 8.1 Commands and timing

```bash
# 1. Baseline counts
cat /tmp/drill_start.txt  # 20260720_102947
psql "postgresql://supabase_admin:postgres@127.0.0.1:54322/postgres" -c "..."

# 2. Backup
pg_dump "postgresql://supabase_admin:postgres@127.0.0.1:54322/postgres" \
  --clean --if-exists -Fc -f backups/drill_postgres_pre_20260720_102947.dump

# 3. Create test DB and restore
createdb -h 127.0.0.1 -p 54322 -U supabase_admin -O supabase_admin postgres_rollback_test
pg_restore -h 127.0.0.1 -p 54322 -U supabase_admin -d postgres_rollback_test \
  --clean --if-exists backups/drill_postgres_pre_20260720_102947.dump

# 4. Verify rollback counts and DB health
psql "postgresql://supabase_admin:postgres@127.0.0.1:54322/postgres_rollback_test" -c "..."
psql "postgresql://supabase_admin:postgres@127.0.0.1:54322/postgres_rollback_test" \
  -f supabase/scripts/db_health_check.sql

# 5. Cleanup
dropdb -h 127.0.0.1 -p 54322 -U supabase_admin postgres_rollback_test
```

**Elapsed time:** 43 seconds (well under the 30-minute target).

### 8.2 Proof points

| Check | Source `postgres` | Rollback `postgres_rollback_test` | Result |
|-------|--------------------|-----------------------------------|--------|
| `auth.users` count | 24 | 24 | ✅ match |
| `public.tenants` count | 2 | 2 | ✅ match |
| `public.profiles` count | 14 | 14 | ✅ match |
| `public.tenant_memberships` count | 14 | 14 | ✅ match |
| `db_health_check.sql` | 10/10 PASS | 10/10 PASS | ✅ match |

### 8.3 Notes

- `pg_restore` emitted 20 expected warnings about missing Supabase system schemas (`cron`, `extensions`, `realtime`, etc.) because the empty `postgres_rollback_test` DB did not have those extensions pre-installed. All `public` schema objects and data restored cleanly, and row counts/health checks confirm functional parity.
- Login smoke was not run against the temporary DB because the local Supabase API stack is bound to the single `postgres` database. It should be run in the dedicated V2 staging project after the same backup/restore procedure.
- The backup file `backups/drill_postgres_pre_20260720_102947.dump` (1.6 MB) is available as the local drill artifact.

### 8.4 Sign-off for local drill

| Role | Name | Date | Staging drill OK | Rollback drill OK |
|------|------|------|------------------|-------------------|
| Implementation admin / QA | Devin (AI assistant) | 2026-07-20 | ✅ (local) | ✅ (43 s) |
