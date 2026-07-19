# V2 Pilot Local Verification Log

**Date:** 2026-07-20  
**Project:** PROJ-FORGECIRCLE  
**Environment:** Local Supabase (`http://127.0.0.1:54321` / `postgresql://postgres:postgres@127.0.0.1:54322/postgres`)  
**Run ID:** v2-pilot-001

---

## 1. Fixes applied

| File | Change | Reason |
|------|--------|--------|
| `scripts/seed-v2-pilot-staging.js` | Added `ws` WebSocket polyfill for Node 20 | Supabase realtime-js requires native WebSocket (Node 22+); Node 20 fails without the polyfill used by the existing E2E specs. |
| `supabase/schema_blueprints/forgecircle_v2/seed_data.sql` | Updated `auth.users` insert to include `instance_id`, `aud`, `role`, `email_confirmed_at`, empty token columns (`confirmation_token`, `recovery_token`, `email_change_token_new`, `email_change_token_current`, `reauthentication_token`, `email_change`) and `updated_at`, with `on conflict (id) do update set` | GoTrue `/admin/users` rejects rows with `NULL` string columns (`confirmation_token`, `email_change`, etc.) and filters by `instance_id`/`aud`/`role`. Without these, `listUsers()` returns 500 and the password script cannot find the canonical users. |

---

## 2. Commands run and results

### 2.1 Load V2 seed fixture

```bash
PGPASSWORD=postgres psql \
  -h 127.0.0.1 -p 54322 -U supabase_admin -d postgres \
  -v ON_ERROR_STOP=1 \
  -f supabase/schema_blueprints/forgecircle_v2/seed_data.sql
```

**Result:** `NOTICE: ForgeCircle V2 seed fixture loaded (or already present).`  
**Verification:** `tenants=2`, `profiles=14`, `auth.users` canonical rows 14.

### 2.2 Set canonical passwords

```bash
REACT_APP_SUPABASE_URL=http://127.0.0.1:54321 \
REACT_APP_SUPABASE_ANON_KEY=<local-anon-key> \
SUPABASE_SERVICE_ROLE_KEY=<local-service-role-key> \
CANONICAL_TEST_PASSWORD='P1lotT3st!' \
DOTENV_CONFIG_PATH=.env.e2e.local \
E2E_TEST_MODE=true \
RUN_ID=v2-pilot-001 \
  node -r dotenv/config scripts/seed-v2-pilot-staging.js --apply --run-id v2-pilot-001
```

**Result:** `updated=14 missing=0 failed=0`

### 2.3 API login smoke

```bash
node - <<'NODE'
const { createClient } = require('@supabase/supabase-js');
const supabase = createClient('http://127.0.0.1:54321', '<local-anon-key>');
supabase.auth.signInWithPassword({
  email: 'acme.student@forgecircle.test',
  password: 'P1lotT3st!'
}).then(({ data, error }) => {
  if (error) throw error;
  console.log(data.user.email, data.user.id);
});
NODE
```

**Result:** `login ok acme.student@forgecircle.test 00000000-0000-0000-0000-000000000009`

### 2.4 DB-level tenant isolation test

```bash
PGPASSWORD=postgres psql \
  -h 127.0.0.1 -p 54322 -U supabase_admin -d postgres \
  -v ON_ERROR_STOP=1 \
  -f supabase/schema_blueprints/forgecircle_v2/two_tenant_tests.sql
```

**Result:** Completed without error; final message `V2 two-tenant RLS test suite completed`.

### 2.5 DB health check

```bash
PGPASSWORD=postgres psql \
  -h 127.0.0.1 -p 54322 -U supabase_admin -d postgres \
  -v ON_ERROR_STOP=1 \
  -f supabase/scripts/db_health_check.sql
```

**Result:** 10/10 PASS.

| check_name | expected | actual | status |
|---|---|---|---|
| anon_executable_non_sd | 0 | 0 | PASS |
| anon_executable_sd | 0 | 0 | PASS |
| auth_rls_initplan | 0 | 0 | PASS |
| duplicate_index | 0 | 0 | PASS |
| for_all_missing_using | 0 | 0 | PASS |
| multiple_permissive | 73 | 8 | PASS |
| no_primary_key | 0 | 0 | PASS |
| placement_officer_in_is_admin_like | 1 | 1 | PASS |
| rls_enabled_no_policy | 0 | 0 | PASS |
| unindexed_fk | 0 | 0 | PASS |

---

## 3. Critical finding

The `.env.e2e.local` files in this repo currently point to `https://sjksibkuxvduuuvakwqx.supabase.co`. That project still has the **legacy** `public.tenants` schema (`name`, `domain`, no `legal_name`/`display_name`) and 87 legacy profiles. It is **not** a V2 environment.

**Do not apply `seed_data.sql` to that project.** Doing so would attempt to use V2 columns that do not exist and could corrupt live data.

For the pilot E2E, target the local Supabase (already verified) or a dedicated V2 staging branch/project with `000_bootstrap_core.sql` and the V2 module DDL applied.

---

## 4. Remaining to run

1. Update `.env.e2e.local` and `apps/web/.env.e2e.local` to the local Supabase URL/keys (or a true V2 staging project).
2. Run the 38-row E2E matrix from `V2_PILOT_E2E_RUNBOOK.md`.
3. Capture screenshots, HARs, and DB query evidence per row.
4. Fill the go/no-go checklist.

---

## 5. Playwright UI smoke

```bash
cd apps/web
CANONICAL_TEST_PASSWORD=dummy npx playwright test tests/e2e/check-login.spec.ts --grep "login page renders" --reporter=line
```

**Result:** `1 passed (17.2s)` — the Vite dev server started and the `/login` page rendered the email and password inputs.

> **Caution:** Playwright's `globalSetup` reads `.env.e2e.local` and runs `seed-local-canonical-accounts.js`. Because the repo's `.env.e2e.local` still points to the remote project, the global setup attempted to seed the remote project with the dummy password and failed only because `dummy` was too short. **Update `.env.e2e.local` to local before running the full suite.**

## 6. Rollback

If the local seed needs to be reset, use the scoped `DELETE` script in `V2_PILOT_STAGING_SEED_RUNBOOK.md` section 6. It removes only deterministic V2 seed UUIDs.
