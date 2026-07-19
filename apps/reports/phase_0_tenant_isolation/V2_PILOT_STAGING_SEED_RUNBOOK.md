# V2 Pilot Staging Seed Runbook

**Date:** 2026-07-20  
**Project:** PROJ-FORGECIRCLE  
**Scope:** Prepare the staging environment for the V2 pilot E2E matrix.  
**Companion files:** `V2_PILOT_E2E_RUNBOOK.md`, `V2_PILOT_GO_NOGO_CHECKLIST.md`, `supabase/schema_blueprints/forgecircle_v2/seed_data.sql`, `supabase/schema_blueprints/forgecircle_v2/SEED_DATA_PLAN.md`

---

## 1. What this runbook does

This runbook provides:

1. The exact environment variables needed in `.env.e2e.local`.
2. The canonical V2 pilot tenants and accounts already defined in `seed_data.sql`.
3. The commands to load the seed fixture and set auth passwords.
4. The sample CSV files for the import flow.

The canonical seed data itself already lives in the repo:

- `supabase/schema_blueprints/forgecircle_v2/seed_data.sql` — deterministic SQL fixture
- `supabase/schema_blueprints/forgecircle_v2/SEED_DATA_PLAN.md` — human-readable mapping
- `supabase/schema_blueprints/forgecircle_v2/two_tenant_tests.sql` — DB-level isolation tests

This runbook wires those fixtures to Playwright E2E.

---

## 2. Environment files

`.env.e2e.local` is gitignored, so the templates below must be copied manually into:

- Repository root: `.env.e2e.local`
- `apps/web/.env.e2e.local` (loaded by `apps/web/playwright.config.ts`)

`approval-flow.spec.ts` reads `SUPABASE_SERVICE_ROLE_KEY` from the root file, and Playwright reads `CANONICAL_TEST_PASSWORD` from `apps/web/.env.e2e.local`. Both files should contain the same credentials.

### 2.1 Root `.env.e2e.local` template

```dotenv
# ForgeCircle V2 Pilot Staging E2E Environment
# Fill in real credentials for your target environment.

# --- Supabase API connection (used by web app and Playwright tests) ---
REACT_APP_SUPABASE_URL=http://127.0.0.1:54321
REACT_APP_SUPABASE_ANON_KEY=<your-anon-key>

# --- Service role key (used by seed/cleanup scripts and test verification) ---
# NEVER commit this key. It bypasses RLS.
SUPABASE_SERVICE_ROLE_KEY=<your-service-role-key>
E2E_SUPABASE_SERVICE_ROLE_KEY=<your-service-role-key>

# --- Direct Postgres connection (optional — for psql seed/health checks) ---
SUPABASE_DB_URL=postgresql://postgres:<password>@127.0.0.1:54322/postgres

# --- Canonical test password used for all V2 pilot accounts ---
CANONICAL_TEST_PASSWORD=<set-a-strong-test-password>
E2E_DEFAULT_PASSWORD=<set-a-strong-test-password>

# --- Base URL for E2E runs ---
# Leave empty to use the local Vite dev server (http://localhost:3000).
# Set to a staging URL to run against a deployed build.
PRODUCTION_E2E_BASE_URL=

# --- Canonical V2 pilot tenants ---
V2_TENANT_A_SLUG=tenant-a
V2_TENANT_A_NAME=Acme College
V2_TENANT_A_DOMAIN=acme.forgecircle.test
V2_TENANT_B_SLUG=tenant-b
V2_TENANT_B_NAME=Beta Institute
V2_TENANT_B_DOMAIN=beta.forgecircle.test

# --- Canonical V2 pilot accounts ---
V2_PLATFORM_OWNER_EMAIL=platform.owner@forgecircle.test
V2_PLATFORM_ADMIN_EMAIL=platform.admin@forgecircle.test
V2_TENANT_A_OWNER_EMAIL=acme.owner@forgecircle.test
V2_TENANT_A_ADMIN_EMAIL=acme.admin@forgecircle.test
V2_TENANT_A_PLACEMENT_EMAIL=acme.placement@forgecircle.test
V2_TENANT_A_ALUMNI_EMAIL=acme.alumni@forgecircle.test
V2_TENANT_A_STUDENT_EMAIL=acme.student@forgecircle.test
V2_TENANT_B_OWNER_EMAIL=beta.owner@forgecircle.test
V2_TENANT_B_ADMIN_EMAIL=beta.admin@forgecircle.test
V2_TENANT_B_PLACEMENT_EMAIL=beta.placement@forgecircle.test
V2_TENANT_B_ALUMNI_EMAIL=beta.alumni@forgecircle.test
V2_TENANT_B_STUDENT_EMAIL=beta.student@forgecircle.test
```

> **Local Supabase values:** Run `supabase status --output env` to get `API_URL`, `ANON_KEY`, `SERVICE_ROLE_KEY`, and `DB_URL`. For the pilot, `CANONICAL_TEST_PASSWORD` can be any strong value you choose; it is set on all 14 canonical accounts by `scripts/seed-v2-pilot-staging.js`.

> **Important:** The `.env.e2e.local` currently in this repo points to the live/legacy project (`sjksibkuxvduuuvakwqx.supabase.co`), whose `public.tenants` table still has the legacy schema (`name`/`domain` instead of `legal_name`/`display_name`). The V2 pilot must target a local Supabase or a dedicated V2 staging branch/project with the V2 bootstrap applied.

### 2.2 `apps/web/.env.e2e.local` template

```dotenv
# ForgeCircle V2 Pilot Staging E2E — Playwright / Web config
# Keep in sync with the root .env.e2e.local.

REACT_APP_SUPABASE_URL=http://127.0.0.1:54321
REACT_APP_SUPABASE_ANON_KEY=<your-anon-key>

SUPABASE_SERVICE_ROLE_KEY=<your-service-role-key>
E2E_SUPABASE_SERVICE_ROLE_KEY=<your-service-role-key>

CANONICAL_TEST_PASSWORD=<set-a-strong-test-password>

# Leave empty for local Vite dev server (http://localhost:3000).
PRODUCTION_E2E_BASE_URL=
```

> Playwright loads this file in `apps/web/playwright.config.ts` with `override: false`, so you can also set these values as shell environment variables if you prefer.

---

## 3. Canonical V2 pilot tenants and accounts

These are the values seeded by `seed_data.sql`. All passwords are set to the same `CANONICAL_TEST_PASSWORD` by `scripts/seed-v2-pilot-staging.js`.

### 3.1 Tenants

| Slug | Legal name | Domain | Modules |
|------|-----------|--------|---------|
| `tenant-a` | Acme College | `acme.forgecircle.test` | All nine enabled |
| `tenant-b` | Beta Institute | `beta.forgecircle.test` | `alumni_directory`, `groups`, `events`, `jobs`, `notifications`, `audit_support` enabled; `mentorship`, `messaging`, `imports` disabled |

### 3.2 Platform-side accounts

| Persona | Email | UUID suffix | Role |
|---------|-------|-------------|------|
| Platform owner | `platform.owner@forgecircle.test` | `...000003` | `platform_owner` |
| Platform admin | `platform.admin@forgecircle.test` | `...000004` | `platform_admin` |

### 3.3 Tenant-side accounts

| Persona | Email | Default tenant | Tenant A role | Tenant B role |
|---------|-------|----------------|---------------|---------------|
| Acme owner | `acme.owner@forgecircle.test` | tenant-a | `tenant_owner` | `member` |
| Acme admin | `acme.admin@forgecircle.test` | tenant-a | `tenant_admin` | — |
| Acme placement | `acme.placement@forgecircle.test` | tenant-a | `placement_admin` | — |
| Acme alumni | `acme.alumni@forgecircle.test` | tenant-a | `alumni` | — |
| Acme student | `acme.student@forgecircle.test` | tenant-a | `student` | — |
| Acme member | `acme.member@forgecircle.test` | tenant-a | `member` | — |
| Beta owner | `beta.owner@forgecircle.test` | tenant-b | — | `tenant_owner` |
| Beta admin | `beta.admin@forgecircle.test` | tenant-b | `alumni` | `tenant_admin` |
| Beta placement | `beta.placement@forgecircle.test` | tenant-b | — | `placement_admin` |
| Beta alumni | `beta.alumni@forgecircle.test` | tenant-b | — | `alumni` |
| Beta student | `beta.student@forgecircle.test` | tenant-b | — | `student` |
| Beta member | `beta.member@forgecircle.test` | tenant-b | — | `member` |

Cross-tenant design:

- `acme.owner` is also a `member` of `tenant-b`.
- `beta.admin` is also an `alumni` of `tenant-a`.

---

## 4. Load the seed fixture and set passwords

### 4.1 Load `seed_data.sql`

Local:

```bash
PGPASSWORD=postgres psql \
  -h 127.0.0.1 -p 54322 -U supabase_admin -d postgres \
  -v ON_ERROR_STOP=1 \
  -f supabase/schema_blueprints/forgecircle_v2/seed_data.sql
```

Staging (via direct Postgres connection string):

```bash
# Load SUPABASE_DB_URL from .env.e2e.local into the shell.
# This requires the file to be filled (no placeholders).
set -a
source .env.e2e.local
set +a

psql "$SUPABASE_DB_URL" -v ON_ERROR_STOP=1 -f supabase/schema_blueprints/forgecircle_v2/seed_data.sql
```

> **Target DB must match `REACT_APP_SUPABASE_URL`:** The `seed_data.sql` fixture and the password script must run against the same database. If you load it locally but `.env.e2e.local` points to a remote Supabase project, the password script will report `missing=14` because the canonical `auth.users` rows do not exist there.

> **GoTrue compatibility:** `seed_data.sql` now inserts `auth.users` rows with the `instance_id`, `aud`, `role`, `email_confirmed_at`, and empty token columns (`confirmation_token`, `recovery_token`, `email_change_token_*`, `reauthentication_token`, `email_change`) that GoTrue's `/admin/users` endpoint expects. If you previously loaded an older version of the fixture, re-run this file and the `on conflict (id) do update set ...` clause will backfill those columns.

> **Claim-safety:** This fixture is for isolated V2 environments only. Do not apply to the live production database.

### 4.2 Set canonical account passwords

```bash
cd /Users/ashwin/Desktop/AI\ Projects/ForgeCircle
DOTENV_CONFIG_PATH=.env.e2e.local \
  E2E_TEST_MODE=true \
  RUN_ID=v2-pilot-001 \
  node -r dotenv/config scripts/seed-v2-pilot-staging.js --apply --run-id v2-pilot-001
```

The script is dry-run by default. Without `--apply` it prints a dry-run message and exits.

**Node 20 note:** The script includes the `ws` WebSocket polyfill used by the existing E2E specs, so it runs on Node 20. The Supabase SDK deprecation warning is harmless.

**Interpreting the output:**
- `updated=14` — success. All canonical auth users now have `CANONICAL_TEST_PASSWORD`.
- `missing=14` — the `auth.users` rows for the canonical UUIDs were not found. This usually means `seed_data.sql` has not been loaded into the database that `REACT_APP_SUPABASE_URL` points to. Re-run `seed_data.sql` against the same DB and try again.
- `Fatal error: list users failed` (or `AuthRetryableFetchError: {}`) — GoTrue is rejecting the `auth.users` rows because a nullable string column it expects is `NULL`. Re-run the updated `seed_data.sql` to backfill `instance_id`, `aud`, `role`, `email_confirmed_at`, and the token/change columns.

### 4.3 Verify the seed

```bash
psql "$SUPABASE_DB_URL" -c "SELECT slug, legal_name, status FROM public.tenants;"
psql "$SUPABASE_DB_URL" -c "SELECT id, email, tenant_id, full_name FROM public.profiles ORDER BY email;"
psql "$SUPABASE_DB_URL" -c "SELECT tenant_id, module_key, is_enabled FROM public.tenant_module_entitlements ORDER BY tenant_id, module_key;"
```

Expected:

- 2 active tenants.
- 14 profiles (2 platform + 12 tenant-side).
- `tenant-a` has 9 enabled modules; `tenant-b` has 6 enabled.

---

## 5. Sample CSV import fixtures

Three sample CSVs are committed under `apps/web/tests/e2e/fixtures/v2-pilot/`:

| File | Purpose | Expected behavior |
|------|---------|-------------------|
| `acme-alumni-import-valid.csv` | Valid alumni import for tenant-a | Two rows import as profiles; `import_batches.status` becomes `completed` |
| `acme-alumni-import-errors.csv` | Invalid alumni import | One row missing email, one row with non-numeric `graduation_year`; should quarantine to `import_batch_rows` with `status = 'error'` |
| `beta-jobs-import.csv` | Valid jobs import for tenant-b | Two rows import as `jobs`; path/storage scoped to `tenant-b` |

### 5.1 Column notes

- Alumni CSV headers: `full_name,email,graduation_year,department,role`
- Jobs CSV headers: `title,company,location,description`
- The UI import mapper can map these to the target table fields.

---

## 6. Rollback

If the seed needs to be reset:

```bash
psql "$SUPABASE_DB_URL" -v ON_ERROR_STOP=1 <<'SQL'
DELETE FROM public.audit_events WHERE request_id LIKE 'seed-%';
DELETE FROM public.import_batch_rows WHERE id LIKE '00000000-0000-0000-0000-00000000005%';
DELETE FROM public.import_batches WHERE id IN ('00000000-0000-0000-0000-000000000054'::uuid, '00000000-0000-0000-0000-000000000055'::uuid);
DELETE FROM public.group_members WHERE id LIKE '00000000-0000-0000-0000-00000000003%';
DELETE FROM public.groups WHERE id LIKE '00000000-0000-0000-0000-00000000003%';
DELETE FROM public.event_rsvps WHERE id LIKE '00000000-0000-0000-0000-00000000004%';
DELETE FROM public.events WHERE id LIKE '00000000-0000-0000-0000-00000000004%';
DELETE FROM public.jobs WHERE id LIKE '00000000-0000-0000-0000-00000000004%';
DELETE FROM public.alumni_profiles WHERE id LIKE '00000000-0000-0000-0000-00000000004%';
DELETE FROM public.tenant_memberships WHERE id LIKE '00000000-0000-0000-0000-00000000002%';
DELETE FROM public.tenant_module_entitlements WHERE id LIKE '00000000-0000-0000-0000-00000000001%';
DELETE FROM public.platform_memberships WHERE id LIKE '00000000-0000-0000-0000-00000000005%';
DELETE FROM public.profiles WHERE id LIKE '00000000-0000-0000-0000-00000000000%';
DELETE FROM public.tenants WHERE id IN ('00000000-0000-0000-0000-000000000001'::uuid, '00000000-0000-0000-0000-000000000002'::uuid);
DELETE FROM auth.users WHERE id LIKE '00000000-0000-0000-0000-00000000000%';
SQL
```

This removes only the deterministic V2 seed UUIDs.
