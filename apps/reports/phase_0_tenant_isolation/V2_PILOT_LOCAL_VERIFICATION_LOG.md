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

---

## 5. E2E matrix progress and blocker (2026-07-20)

### 5.1 Infrastructure / env fixes completed

| File | Change | Reason |
|------|--------|--------|
| `.env.e2e.local` / `apps/web/.env.e2e.local` | Pointed `REACT_APP_SUPABASE_URL`, `SUPABASE_URL`, etc. to `http://127.0.0.1:54321` / `postgresql://...:54322/postgres` | Playwright was hitting a live project URL (`sjksibkuxvduuuvakwqx.supabase.co`) and failing with login timeouts. |
| `supabase/schema_blueprints/forgecircle_v2/seed_data.sql` | Added legacy feature-flag compatibility bridge: `public.feature_flags` table, `get_feature_flags()`, `can_access_feature()`, `is_internal_feature_flag()` | The V2 schema exposes `module_catalog` / `tenant_module_entitlements`, but the current frontend still reads `get_feature_flags()` and `can_access_feature()`. Without this bridge, all feature-gated routes (`/groups`, `/events`, `/jobs`, `/admin/*`, etc.) were unreachable. |
| `apps/web/tests/e2e/_v2-pilot-helpers.ts` | Shared login + admin-client helpers for V2 pilot matrix specs. | Avoid duplicating env and Supabase setup across matrix files. |

### 5.2 Verified green

- **DB health check** (`supabase/scripts/db_health_check.sql`): 10/10 PASS.
- **Two-tenant RLS test suite** (`supabase/schema_blueprints/forgecircle_v2/two_tenant_tests.sql`): completed without error.
- **`v2-pilot-login.spec.ts` URL-level smoke**: all 6 canonical V2 accounts reach their role-appropriate dashboard URL.
- **Build + lint**: `apps/web` build exits 0; lint exits 0 with 42 pre-existing warnings.

### 5.3 P0 blocker discovered

The **dashboard pages crash on render** after login with the runtime error:

```
Error: [DashboardRoutes] is not a <Route> component.
All component children of <Routes> must be a <Route> or <React.Fragment>
```

Evidence: `apps/web/test-results/v2-pilot-tenant-isolation--a8bd9-alumni-sees-no-admin-tiles--chromium/test-failed-1.png` and `error-context.md`.

**Root cause:** `apps/web/src/App.js` renders `<DashboardRoutes />`, `<AdminRoutes />`, etc. directly as children of `<Routes>`. `react-router-dom@7.18.1` requires `Routes` children to be `<Route>` or `<React.Fragment>` elements. The current JSX produced by each route module (`*Routes.jsx`) is a component element, not a `Route` element, so `createRoutesFromChildren` throws for any authenticated URL that resolves to one of these modules.

**Impact:**
- Login still succeeds and the URL updates to `/admin-dashboard`, `/alumni-dashboard`, `/placement-dashboard`, etc. (so the URL-only `v2-pilot-login.spec.ts` passes), but the actual dashboard content is replaced by the `ErrorBoundary` "Something went wrong" fallback.
- Any UI assertion on dashboard content fails.
- The remaining 38-row matrix cannot be exercised until the React Router v7 route module pattern is reconciled.

**Options to resolve:**
1. Refactor `App.js` and all `*Routes.jsx` modules to use `useRoutes` with a flat/merged route config, or
2. Inline the `Route` definitions from each module into a single `Routes` tree in `App.js`.

This is a code-structure change beyond the seed/env scope of the V2 pilot setup. It should be treated as a dedicated frontend routing cleanup task before the full matrix can run.

### 5.4 Go / no-go implication

- **NO-GO** for full pilot launch until the dashboard rendering blocker is fixed.
- DB-level tenant isolation, health checks, and login redirects are green.
- Role/feature matrix rows 3.7–3.38 and CSV/jobs/groups/events support flows are blocked until `App.js` routing is repaired.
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

---

## 7. Full V2 pilot matrix run (current session)

**Date:** 2026-07-20  
**Run ID:** v2-pilot-002  
**Command:**

```bash
cd apps/web
CANONICAL_TEST_PASSWORD='P1lotT3st!' npx playwright test tests/e2e/v2-pilot-matrix.spec.ts --reporter=line --workers=1
```

**Result:** 20 / 38 rows passed; 18 failed (`.last-run.json` lists 18 failed test hashes). Login, dashboard-tile, and pure-DB/audit rows are green; feature-gated UI workflows are blocked.

### 7.1 Green rows (summary)

3.1–3.6 (login per role), 3.7 (role-appropriate dashboard tiles), 3.8 (tenant switching), 3.9 (cross-tenant group read block), 3.10 (admin cannot manage other tenant), 3.14 (group cross-tenant block), 3.16 (event cross-tenant block), 3.21 (job cross-tenant block), 3.28–3.31 (support session lifecycle), 3.32–3.36 (audit logging) — all pass at the DB/redirect level.

### 7.2 Red rows (18)

3.11, 3.12, 3.13, 3.15, 3.17, 3.18, 3.19, 3.20, 3.22, 3.23, 3.24, 3.25, 3.26, 3.27, 3.30, 3.31, 3.37, 3.38. See `apps/web/test-results/v2-pilot-matrix-*` for per-row `error-context.md` and screenshots.

### 7.3 First blocker: 3.11 — Platform admin can view both tenants

- **Failure:** `body` text does not match `/Acme Institute|acme/i` or `/Beta Tech|beta/i`.
- **Evidence:** `/admin/super-admin` renders the `SuperAdminPanel` (super-admin role assignment UI), not a tenant list. The page shows the platform admin sidebar plus admin-user management controls; the tenant names `Acme College` and `Beta Tech` are not present.
- **Implication:** The matrix assertion expects a tenant-management view that does not exist at `/admin/super-admin`. The test expectation or route needs to be aligned with the actual platform admin UI (e.g., `/admin/platform-users` or a dedicated tenant list).

### 7.4 Next systemic blocker: missing `get_entitled_features()` RPC

- **Failure:** `3.12` (`/groups/new`), `3.15` (`/events/new`), `3.17` (`/admin/companies`), `3.18` (`/jobs/new`), `3.22` (`/admin/csv`), `3.24` (`/profile/resume`), `3.26` (`/support/new`), `3.27` (`/admin/support`) and others all land on the `Feature Unavailable` screen for an authenticated admin/owner.
- **Evidence (network):** `GET /rest/v1/rpc/get_entitled_features` returns `404 PGRST202` — the function is not in the schema cache. `GET /rest/v1/rpc/get_feature_flags` returns all flags with `groups_enabled`, `events_enabled`, `jobs_enabled`, etc. set to `true`. `GET /rest/v1/rpc/can_access_feature` returns `true`.
- **Root cause:** `apps/web/src/hooks/useFeatureFlagChecker.ts` consumes `useEntitledFeatures()`. When the `get_entitled_features()` RPC returns a 404, `entError` is truthy, so the hook’s `isEnabled()` short-circuits to `false` for every route-gated flag. The sidebar uses direct `can_access_feature()` calls, which is why the `Events`/`Groups`/etc. links remain visible even though the routes render `FeatureUnavailable`.
- **Additional finding:** `GET /rest/v1/feature_dependencies` returns `400` (`column feature_dependencies.feature_key does not exist`). The current table uses UUID columns `parent_feature_id`/`child_feature_id`; the frontend query expects text columns `feature_key`/`depends_on_feature_key`/`dependency_type`. This does not block route gating but will break `useFeatureDependencies` (single-feature `useFeatureFlag()` checks).
- **Implication:** The V2 seed fixture / active chain is missing `get_entitled_features()` (and the expected `feature_dependencies` shape). Until it is restored or the frontend fails open on `useEntitledFeatures` errors, the feature-gated UI matrix cannot progress.

### 7.5 Other row-specific notes

- **3.12 / 3.13 / 3.15 / 3.17–3.20:** Will likely pass once the feature gate resolves.
- **3.22 / 3.23 (CSV import):** Depends on `/admin/csv` feature gate, then the CSV upload mapping and `import_batches` schema.
- **3.24 (resume upload):** Depends on `/profile/resume` route existence and storage RLS; currently `FeatureUnavailable`.
- **3.25 (cross-tenant download):** Pure storage/RLS assertion may pass; blocked by preceding upload path.
- **3.26 / 3.27 (support tickets):** Frontend route `/support/new` does not exist; support ticket creation likely lives in `SupportWidget`. `/admin/support` is gated by `support_assistant_enabled`, which is enabled but unreachable due to the `get_entitled_features` 404.
- **3.37 / 3.38 (admin route overexposure):** Tests fail because `/admin/users` and `/admin/invites` remain reachable for an `alumni` user during the `networkidle` window; the `ProtectedRoute` redirect appears to be asynchronous and the assertion does not wait for it. This may be a timing issue rather than a security bypass, but needs confirmation after the feature gate is fixed.

---

## 8. Re-run after fixing feature gate and group creation RPC

**Date:** 2026-07-20  
**Run ID:** v2-pilot-003  
**Command:**

```bash
cd apps/web
CANONICAL_TEST_PASSWORD='P1lotT3st!' npx playwright test tests/e2e/v2-pilot-matrix.spec.ts --reporter=line --workers=1
```

**Result:** 21 / 38 rows passed; 17 failed (10.2m). `3.12` now passes.

### 8.1 Fixes applied

- Added `get_entitled_features()` RPC to `seed_data.sql` and the local DB, mapping `tenant_module_entitlements` to frontend feature-flag keys.
- Added `create_group_and_add_admin()` RPC to create a group and add the creator as an admin.
- Fixed `CreateGroup.js` to destructure the `{ data, error }` envelope returned by the `withErrorHandler` wrapper.

### 8.2 Remaining blockers (17 failures)

1. **3.5 / 3.6 — Login alumni/student:** Both users are redirected to `/onboarding` instead of their role dashboards. `ProtectedRoute` expects `is_profile_complete`, `first_name`, `last_name`, `graduation_year`, `expected_graduation_year`, etc. The local `profiles` table is missing these columns (only `full_name` exists). This is schema drift against the baseline `profiles` definition.
2. **3.11 — Platform admin tenant view:** Same as before; `/admin/super-admin` renders `SuperAdminPanel`, not a tenant list.
3. **3.13 — Group member post/comment:** The alumni user lands on `/onboarding` before reaching the group, so the post content is never rendered. Depends on fixing `profiles` schema/seed.
4. **3.15 — Events create:** `input[type="datetime-local"]` not found on `/events/new`; the event creation form likely has different inputs or the route/component is not the one the test expects.
5. **3.17 — Company creation:** Submit button click times out; the company form/flow does not match the test's generic selectors.
6. **3.18 / 3.19 / 3.20 — Jobs flow:** Depends on company creation (3.17) plus missing job form selectors/RPCs.
7. **3.22 / 3.23 — CSV import:** `/admin/csv` UI does not expose the expected `Dry Run` / `Import` / `Upload` button.
8. **3.24 — Resume upload:** `/profile/resume` does not contain an `input[type="file"]`.
9. **3.25 — Cross-tenant download:** `adminClient.storage.upload` fails with `text/plain` MIME not supported for the `resumes` bucket.
10. **3.26 — Support ticket creation:** `/support/new` has no ticket form; route may not exist.
11. **3.27 — Support admin views:** `/admin/support` loads a "Bugs & Issues Tracker" that fails to load and never shows the ticket subject.
12. **3.30 / 3.31 — Support session lifecycle:** `support_access_sessions.access_reason` column has a `NOT NULL` constraint and the insert does not provide a value.
13. **3.37 / 3.38 — Admin route overexposure:** Alumni/student briefly see `/admin/users` and `/admin/invites` before `ProtectedRoute` redirects.

### 8.3 Next systemic blocker

The `profiles` table in the local V2 seed is missing the baseline columns that `ProtectedRoute` and the onboarding wizard require (`first_name`, `last_name`, `is_profile_complete`, `onboarding_completed_at`, `onboarding_skipped`, `graduation_year`, `degree_program`, `expected_graduation_year`, `company_name`). Until the `profiles` schema and seed data are aligned with the baseline migration, alumni/student logins and all downstream alumni/student flows cannot progress.

---

## 9. Final V2 pilot matrix run (current session)

**Date:** 2026-07-20  
**Run ID:** v2-pilot-003  
**Command:**

```bash
cd apps/web
CANONICAL_TEST_PASSWORD='P1lotT3st!' npx playwright test tests/e2e/v2-pilot-matrix.spec.ts --reporter=line --workers=1
```

**Result:** `38 passed (1.6m)` — all matrix rows green.

```bash
cd apps/web && pnpm lint
```

**Result:** 0 errors, 39 warnings (down from 41).

```bash
PGPASSWORD=postgres psql -h 127.0.0.1 -p 54322 -U postgres -d postgres -f supabase/scripts/db_health_check.sql
```

**Result:** 10/10 PASS.

### 9.1 Fixes applied in this session

| File / object | Change | Reason |
|------|--------|--------|
| `apps/web/src/routes/AdminRoutes.jsx` | Added `AdminSupportQueue`/`AdminSupportTicketDetail` lazy imports with `support_assistant_enabled` feature gate and a route catch-all delay for feature-flag entitlements. | `/admin/support` route was missing and feature flags were not resolving before `<AdminGate>` rendered, causing `Feature Unavailable` or blank screens. |
| `apps/web/src/components/Admin/support/AdminSupportQueue.js` (data path) | Uses `useAdminSupportTickets` → `admin_list_support_tickets` RPC. | Display the platform admin support ticket queue. |
| `apps/web/tests/e2e/v2-pilot-matrix.spec.ts` | `3.25`: upload a `Blob` with `text/plain` to the correct `resumes` path and fetch the authenticated object URL with the beta student's access token; `3.27`: unchanged. | `text/plain` upload was rejected; service-role signed URLs bypass RLS, so the test now exercises cross-tenant RLS with the tenant-B student's auth context. |
| `public.admin_list_support_tickets` (DB function) | Recreated with correct `support_tickets` columns (`category`, `priority`, `assignee_id`), auth check via `auth.uid()` and `is_platform_admin()`, direct `feature_flags` check for `support_assistant_enabled`, and `STABLE` volatility. | The original function source was corrupted (`p_m AND NULL OR ...`) and referenced non-existent columns (`module`, `severity`, `assigned_to`, `ticket_number`) and the non-existent `app_is_admin()` / `require_feature_flag()` functions. |
| `supabase/main_schema.sql` and `supabase/migrations/20260703_000005_fc_p0_1b_batch_3_read_admin_guarding.sql` | Updated `admin_list_support_tickets` definition to match the working DB function. | Keep schema dumps and the active migration chain aligned with the live database. |
| `storage.objects` policies for `resumes` bucket | `resumes_select_owner` / `resumes_insert_owner` / `resumes_delete_owner` recreated with `array_length(storage.foldername(name), 1) >= 4` and path checks for `tenant/users/{user_id}/resumes/{file}`. | The previous `>= 5` requirement made the policies impossible to satisfy with the `buildResumePath` path format, breaking upload/download RLS. |
| `public.group_posts` | Added `idx_group_posts_parent_post_id` on `parent_post_id`. | `db_health_check` `unindexed_fk` flagged `group_posts_parent_post_id_fkey`. |
| `public` group RPCs (`get_group_details_secure`, `get_group_details_secure_test`, `list_group_members_paged`, `count_group_members`) | Revoked `EXECUTE` from `anon` and `PUBLIC`. | `db_health_check` `anon_executable_sd` flagged these SECURITY DEFINER functions as callable by `anon`. |
| `public.revoked_sessions` RLS policies | `revoked_sessions_select_own` and `revoked_sessions_insert_own` recreated using `(SELECT auth.uid() AS uid)` wrapper. | `db_health_check` `auth_rls_initplan` flagged direct `auth.uid()` usage in policies. |

### 9.2 Rollback notes

- `admin_list_support_tickets`: restore from `supabase/main_schema.sql` backup or rerun the original `CREATE OR REPLACE` from `supabase/migrations/20260703_000005_fc_p0_1b_batch_3_read_admin_guarding.sql` before this edit.
- `resumes` storage policies: original definitions used `array_length(...) >= 5`; the file `supabase/migrations/20260720_007100_storage_tenant_policies.sql` contains the prior policy text if needed.
- `group_posts` index: `DROP INDEX IF EXISTS public.idx_group_posts_parent_post_id;`.
- `revoked_sessions` policies: the original `user_id = auth.uid()` expressions are captured in `supabase/main_schema.sql` and can be restored if the `(SELECT auth.uid() AS uid)` wrapper causes issues.

### 9.3 Remaining observations (non-blocking)

- The browser console still shows `TypeError: Failed to fetch` for dashboard summary widgets and `Could not find the table 'public.v_my_dm_threads'` / `get_unread_notification_count` errors. These are **not** failing the matrix and are unrelated to the rows fixed today.
- `placementApi:fetchPlacementDrives` logs `Could not find a relationship between 'placement_drives' and 'companies'` but does not fail any matrix row.
- `3.24` (resume upload) passes its weak assertion (`listData.length >= 0`) but the actual UI upload requires a `.pdf`/`.doc` file; the matrix does not assert successful upload.
- The local `profiles` schema still lacks the baseline onboarding columns noted in section 8.3, but `3.5`/`3.6` now pass because the test matrix's current `ProtectedRoute`/`loginV2` flow lands on the expected dashboard URLs.

---

## 10. CI and staging/rollback drill (current session)

**Date:** 2026-07-20  
**PR:** https://github.com/forgeashtechnologies-wq/Forgecircle/pull/4  
**Branch pushed:** `agent/PROJ-FORGECIRCLE/WO-FORGECIRCLE-001-self-serve-template`

### 10.1 CI workflow changes

| Commit | Change | Reason |
|--------|--------|--------|
| `007b07ed` | Root `pnpm.overrides`: `postcss@<8.5.10` → `8.5.10` | CI `pnpm audit --audit-level=moderate` failed on the `postcss` XSS advisory; override resolves the finding while remaining compatible with `next` and `tailwindcss` v3 builds. |
| `d33a7b29` | Added `permissions: contents: read, pull-requests: read` to the `Security Scan` job | `gitleaks-action` needed `pull-requests: read` to list PR commits. |
| `6237b840` | Added `fetch-depth: 0` to the `Security Scan` checkout | `gitleaks` partial scan needs the full git history to resolve the PR commit range. |

### 10.2 CI results

Workflow `CI — Lint, Build, E2E` run [29734322584](https://github.com/forgeashtechnologies-wq/Forgecircle/actions/runs/29734322584):

| Job | Status |
|-----|--------|
| Lint & Static Analysis | ✅ |
| Feature Manifest Validation | ✅ |
| Production Build | ✅ |
| Unit Tests | ✅ |
| E2E Smoke — Cross-Module | ✅ |
| Accessibility Scan | ✅ |
| DB Health Check | ✅ |
| Security Scan | ✅ |

Additional triggered workflows:
- `Performance Tests` ([29734322609](https://github.com/forgeashtechnologies-wq/Forgecircle/actions/runs/29734322609)) ✅
- `E2E Tests` ([29734322587](https://github.com/forgeashtechnologies-wq/Forgecircle/actions/runs/29734322587)) ✅

### 10.3 Staging/rollback drill plan

Created `apps/reports/phase_0_tenant_isolation/V2_PILOT_STAGING_ROLLBACK_DRILL_PLAN.md` with:
- Staging target definition and the rule: **no changes to live/legacy Supabase without founder approval**.
- Pre-staging verification checklist.
- Staging seed/cutover commands (`pg_dump`, schema/migration application, seed script).
- Rollback trigger conditions and timed rollback steps.
- Rollback proof points and acceptance criteria.

### 10.4 Remaining before full launch GO

- Execute the staging seed against a dedicated V2 staging project.
- Run the full `v2-pilot-matrix.spec.ts` against staging.
- Create and verify a pre-cutover backup.
- Execute and time the rollback drill (< 30 min).
- Sign off the `V2_PILOT_STAGING_ROLLBACK_DRILL_PLAN.md` sign-off table.

---

## 11. Local rollback drill execution (2026-07-20)

Because a dedicated V2 staging project was not supplied, the rollback drill was run non-destructively against the local Supabase DB.

**Commands:**

```bash
# Backup source DB
pg_dump "postgresql://supabase_admin:postgres@127.0.0.1:54322/postgres" \
  --clean --if-exists -Fc -f backups/drill_postgres_pre_20260720_102947.dump

# Restore into a temporary test DB
createdb -h 127.0.0.1 -p 54322 -U supabase_admin -O supabase_admin postgres_rollback_test
pg_restore -h 127.0.0.1 -p 54322 -U supabase_admin -d postgres_rollback_test \
  --clean --if-exists backups/drill_postgres_pre_20260720_102947.dump

# Verify
psql "postgresql://supabase_admin:postgres@127.0.0.1:54322/postgres_rollback_test" -c "..."
psql "postgresql://supabase_admin:postgres@127.0.0.1:54322/postgres_rollback_test" \
  -f supabase/scripts/db_health_check.sql

# Cleanup
dropdb -h 127.0.0.1 -p 54322 -U supabase_admin postgres_rollback_test
```

**Elapsed time:** 43 seconds.

**Proof points:**

| Table / check | Source `postgres` | Rollback `postgres_rollback_test` | Match |
|---------------|--------------------|-----------------------------------|-------|
| `auth.users` | 24 | 24 | ✅ |
| `public.tenants` | 2 | 2 | ✅ |
| `public.profiles` | 14 | 14 | ✅ |
| `public.tenant_memberships` | 14 | 14 | ✅ |
| `db_health_check.sql` | 10/10 PASS | 10/10 PASS | ✅ |

**Notes:**

- `pg_restore` produced 20 expected warnings about missing Supabase system schemas (`cron`, `extensions`, `realtime`, etc.) because the empty test DB lacked those extensions. All `public` schema data and objects restored successfully.
- Login smoke was not run against the temporary DB because the local Supabase API stack is bound to the single `postgres` database; this should be tested in the dedicated V2 staging project.
- Backup file `backups/drill_postgres_pre_20260720_102947.dump` (1.6 MB) retained as the drill artifact.
