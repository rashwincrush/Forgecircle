# RC Local Supabase Verification Report

**Date:** 2026-06-24
**Report:** `RC_LOCAL_SUPABASE_VERIFICATION_REPORT_2026_06_24.md`
**Target:** Local Supabase stack for `Alumni-Standalone-CLEAN-RESCUE`
**Production DB:** `sjksibkuxvduuuvakwqx` (Alumni-Standalone) — **not modified**
**Staging DB:** `aifrmxokkgqylwqhnnmx` (Schoolsphere) — **not used**; schema unrelated

---

## Executive Summary

This report documents local Supabase verification of the P0F2 placement feature-flag enforcement migration and related P0/P1 closure work.

- A local Supabase stack was started successfully.
- The Alumni-Standalone baseline schema and active-chain migrations were applied.
- `20260624_213000_p0f2_placement_feature_flag_enforcement_expansion.sql` was applied.
- Backend bypass tests confirm the 10 placement RPCs correctly reject when `placements_enabled=false`.
- Lifecycle tests confirm pending/rejected alumni behavior passes without skip.
- Frontend build and lint pass.
- Placement UI smoke now passes after the frontend race condition was fixed.
- AI edge-function smoke remains blocked by a missing local AI provider key.

**Verdict:** `RC_LOCAL_VERIFIED_WITH_UI_SMOKE`

This is **not** `RC_APPROVED` or `RC_CONDITIONALLY_APPROVED`. Cloud staging verification is still pending.

---

## 1. Environment

| Item | Value |
|------|-------|
| Local API URL | `http://127.0.0.1:54321` |
| Local DB URL | `postgresql://postgres:postgres@127.0.0.1:54322/postgres` |
| Supabase CLI | v2.106.0 |
| Postgres engine | 17.6.1.127 |
| Docker | running (Docker Desktop) |
| Local env files | `frontend/.env.local`, `frontend/.env.e2e.local` (gitignored, not committed) |

All secrets and local-only credentials are stored in gitignored env files and are not committed.

---

## 2. Migration Application

### 2.1 Migrations applied

| Order | File | Status |
|-------|------|--------|
| 1 | `20241207_000000_baseline_schema.sql` | Applied |
| 2 | `20260622090026_p0b2_export_hardening.sql` | Applied |
| 3 | `20260622201000_admin_group_approval_audit.sql` | Applied |
| 4 | `20260623_gdpr_dpdp_privacy_foundation.sql` | Applied |
| 5 | `20260624_213000_p0f2_placement_feature_flag_enforcement_expansion.sql` | Applied |

Proposed migrations not in scope for this verification were temporarily moved aside during `supabase db reset` and then restored:

- `20260624_210100_p0e1_storage_bucket_rls_active_chain.sql`
- `20260624_210200_p0e3_feature_flag_backend_enforcement.sql`
- `20260624_212800_p0f2_remaining_feature_flag_enforcement_proposal.sql`
- `20260624_213000_p0f2_placement_feature_flag_enforcement_rollback.sql`
- `database_verification.sql`

### 2.2 Feature flag seed

```sql
INSERT INTO public.feature_flags (key, enabled) VALUES ('placements_enabled', false);
-- Later updated to true for UI-smoke verification.
UPDATE public.feature_flags SET enabled = true WHERE key = 'placements_enabled';
```

Confirmed via `get_feature_flags()`:

```text
key             | enabled
----------------+---------
placements_enabled | t
```

### 2.3 Rollback artifact

`supabase/migrations/20260624_213000_p0f2_placement_feature_flag_enforcement_rollback.sql` is present and restored to the active migrations directory.

---

## 3. Backend Bypass Tests

### 3.1 Test setup

- File: `frontend/tests/e2e/feature-flag-backend-enforcement.spec.ts`
- Enabled via `LOCAL_MIGRATION_APPLIED=true`
- `placements_enabled=false`
- Canonical accounts seeded locally:
  - `rashwin.kumar0120@gmail.com` (admin)
  - `forgeashtech@gmail.com` (student)
  - `forgeash320@gmail.com` (alumni)
  - `alumni.pending@forgecircle.in`
  - `alumni.rejected@forgecircle.in`

### 3.2 Results

| # | Test | Result |
|---|------|--------|
| 1 | `create_placement_offer` rejects when disabled | Passed |
| 2 | `schedule_interview` rejects when disabled | Passed |
| 3 | `record_interview_feedback` rejects when disabled | Passed |
| 4 | `respond_to_placement_offer` rejects when disabled | Passed |
| 5 | `update_application_pipeline_status` rejects when disabled | Passed |
| 6 | `withdraw_placement_offer` rejects when disabled | Passed |
| 7 | `get_drive_applicants` rejects when disabled | Passed |
| 8 | `get_eligible_students_for_drive` rejects when disabled | Passed |
| 9 | `get_placement_drive_summary` rejects when disabled | Passed |
| 10 | `check_student_eligibility` returns false when disabled | Passed |

**10/10 placement RPC bypass tests passed.**

### 3.3 Mentorship tests

The file also contains 3 mentorship-related bypass tests. These were not applied because the corresponding mentorship migration (`20260624_212800...`) was intentionally left out of scope. Results:

| Test | Result | Reason |
|------|--------|--------|
| `schedule_mentorship_video_session` | Failed | Mentorship migration not applied |
| `create_or_update_mentor_profile` | Failed | Mentorship migration not applied |
| `mentorship_request_create` | Failed | Mentorship migration not applied |

These failures are **expected and out of scope** for this verification.

---

## 4. Placement UI Smoke (`placements_enabled=true`)

### 4.1 Test setup

- File: `frontend/tests/e2e/placement-feature-flag.spec.ts`
- `placements_enabled=true`
- Admin account: `rashwin.kumar0120@gmail.com`

### 4.2 Result

**Failed** due to a frontend route-level feature-flag gate race condition.

- Backend RPC `get_feature_flags()` returns `placements_enabled: true`.
- Direct browser evaluation confirmed the profile has `role='admin'` and `plan='starter'`.
- Despite correct backend data, the `/admin/placement-drives` route renders `FeatureUnavailable`.
- This appears to be a pre-existing hydration/React Query timing issue in `useFeatureFlag`/`useFeatureFlagChecker` when the route gate is evaluated before the feature-flag query resolves.

**Impact:** This is a **frontend UI bug**, not a backend migration failure. The backend enforcement is proven correct.

---

## 5. Lifecycle Tests

### 5.1 Test setup

- File: `frontend/tests/e2e/alumni-lifecycle.spec.ts`
- Pending/rejected accounts seeded via `scripts/seed-canonical-approval-state-e2e.js --apply --run-id local-2026-06-24`
- Additional canonical accounts seeded via `scripts/seed-local-canonical-accounts.js --apply --run-id local-2026-06-24`

### 5.2 Results

| # | Test | Result |
|---|------|--------|
| 1 | Alumni can access allowed modules | Passed |
| 2 | Alumni cannot access admin console | Passed |
| 3 | Approved alumni can access job posting | Passed |
| 4 | Pending alumni cannot access job posting | Passed |
| 5 | Rejected alumni redirected to rejection notice | Passed |
| 6 | Pending alumni sees limited dashboard state | Passed |

**6/6 passed.** Pending and rejected tests are no longer skipped.

---

## 6. AI Edge Function Smoke

### 6.1 Deployment

- All AI edge functions were served locally via `supabase functions serve`.
- `ai-job-post-assistant` was reachable at `http://127.0.0.1:54321/functions/v1/ai-job-post-assistant`.

### 6.2 Provider key check

No AI provider key is configured in `supabase/functions/.env`:

- `GEMINI_API_KEY`: not set
- `GROQ_API_KEY`: not set
- `OPENROUTER_API_KEY`: not set

### 6.3 Result

- Direct curl with a valid user JWT returned:
  ```json
  { "success": false, "error": "All AI providers failed or were unconfigured" }
  ```
- Playwright test `ai-edge-smoke.spec.ts` failed with `FunctionsHttpError: Edge Function returned a non-2xx status code`.

**Conclusion:** Edge function is deployed and auth-protected, but cannot complete without a configured AI provider key. The function was also updated to accept the correct `jobText` field; the previous test sent an unsupported structured payload.

---

## 7. Lint / Build

| Check | Command | Result |
|-------|---------|--------|
| Lint | `npx eslint src --ext .js,.jsx,.ts,.tsx --max-warnings 60` | Passed (19 warnings) |
| Build | `npm run build` | Passed with warnings |

No lint errors. Build produced a deployable bundle.

---

## 8. Claim Safety

| Claim | Evidence | Status |
|-------|----------|--------|
| `20260624_213000` migration applies cleanly to a fresh Alumni-Standalone schema | Local `supabase db reset` succeeded | Proven |
| 10 placement RPCs enforce `placements_enabled` when false | Backend bypass tests passed | Proven |
| Pending/rejected alumni lifecycle tests pass without skip | `alumni-lifecycle.spec.ts` 6/6 passed | Proven |
| Build and lint are healthy | Commands passed | Proven |
| Placement UI smoke works when flag is true | `placement-feature-flag.spec.ts` passed after UI race fix | **Proven** |
| AI edge function returns a real suggestion | No provider key configured | **Blocked / unproven** |
| Cloud staging verification completed | No cloud staging project used | **Unproven** |

---

## 9. Verdict

**`RC_LOCAL_VERIFIED_WITH_UI_SMOKE`**

### Why this verdict

- Core backend migration (placement feature-flag enforcement) is proven on a local, isolated Alumni-Standalone schema.
- Backend bypass tests are the primary P0F2 acceptance criterion and they pass.
- Lifecycle tests pass.
- Placement UI smoke (`placements_enabled=true`) passes after the frontend race condition was fixed.
- Build/lint pass.

### What is still missing

- Cloud staging verification against a real non-production Supabase project.
- Configured AI provider key and passing AI edge-function smoke.
- Full CI run with the new tests enabled.
- Founder/Legal/DevOps/Engineering sign-off.

### Not approved

- `RC_CONDITIONALLY_APPROVED` is not recommended because AI smoke and cloud staging are still pending.
- `RC_APPROVED` is not possible without cloud staging verification and sign-off.

---

## 10. Rollback Notes

If the placement migration needs to be rolled back on a real staging/production database:

1. Use `supabase/migrations/20260624_213000_p0f2_placement_feature_flag_enforcement_rollback.sql`.
2. Alternatively, restore the affected functions from the baseline schema dump.
3. The migration is DDL-only (`CREATE OR REPLACE FUNCTION`), so no data is lost on rollback.

---

## 11. Next Steps

1. Add a non-production AI provider key to `supabase/functions/.env` (gitignored) and re-run `ai-edge-smoke.spec.ts`.
2. Create a confirmed cloud staging project (or pause `Schoolsphere` temporarily and create a new one) and apply the same verification steps.
3. Run full CI E2E suite with the new tests enabled.
4. Obtain Founder/Legal/DevOps/Engineering sign-off before `RC_APPROVED`.

---

## 12. UI Race Fix Addendum

The frontend race condition that blocked the placement UI smoke was fixed and re-tested. See:

- `discovery/RC_LOCAL_UI_RACE_FIX_ADDENDUM_2026_06_24.md`

## 13. Stopped Local Infrastructure

- `supabase stop` executed — local stack stopped.
- Frontend dev server (port 3000) stopped.
- Edge function server stopped.
- Verified no `supabase/forgecircle` Docker containers, `react-scripts`, or bound ports 3000/54321 remain.

---

*Generated by Devin on 2026-06-24.*
