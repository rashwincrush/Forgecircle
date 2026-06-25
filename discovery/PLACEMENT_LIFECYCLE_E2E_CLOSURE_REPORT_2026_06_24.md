# Placement Lifecycle E2E Closure Report

**Date:** 2026-06-24
**Branch:** `fix-placement-lifecycle-e2e-closure-2026-06-24`
**Scope:** Make the placement lifecycle E2E spec (`placement-lifecycle-closure.spec.ts`) pass end-to-end, covering: PO creates company/drive/job/eligibility, student applies, PO reviews/shortlists/interviews/records feedback/creates offer, student accepts offer.

## Status

| Gate | Result |
|------|--------|
| E2E `placement-lifecycle-closure.spec.ts` | 4/4 passed |
| Lint (`npx eslint src --ext .js,.jsx --max-warnings 60`) | 0 errors, 51 pre-existing warnings |
| Build (`npm run build`) | Success with warnings |
| Supabase migrations (`supabase db reset`) | Applied cleanly |
| Canonical account seed | Success |

## What Was Failing

1. Student application state not visible reliably.
2. Interview feedback expected `Offered` but P0F2 RPC sets `interview_completed` for `offer` outcome.
3. PO could not create a placement offer: `create_placement_offer` RPC hit an RLS violation because it was not `SECURITY DEFINER`.
4. Created offer did not appear in the PO offers table: `placement_officer` lacked a SELECT policy on `offer_letters` for `offer_source='placement_admin'` rows.
5. Student could not accept the offer: `OfferLetterActions` called the wrong RPC (`respond_to_offer`) with the wrong parameter (`p_application_id` instead of `p_offer_id`).
6. PO dashboard summary and withdraw offer returned `400 Admin access required` because they used the old inline `admin`/`super_admin` check that excluded `placement_officer`.

## Root Causes & Fixes

1. Added `SECURITY DEFINER` and `fc_is_placement_admin()` to `create_placement_offer`, `respond_to_placement_offer`, and `withdraw_placement_offer` in the P0F2 expansion migration.
2. Added a new migration `20260625000000_p0f3_offer_letters_placement_officer_read_policy.sql` granting `placement_officer` SELECT on `offer_letters` where `offer_source='placement_admin'`.
3. Updated `OfferLetterActions.jsx` to accept an `offerId` prop and use `respond_to_placement_offer` for placement offers; updated `JobApplicationStatus.js` and `ApplicationTracking.js` to pass the offer ID.
4. Updated the E2E spec to assert `Interview Completed` after feedback, click the `Yes, Accept` confirmation modal, and wait for the offers table to reload.
5. Updated `get_placement_drive_summary` and `withdraw_placement_offer` to use `fc_is_placement_admin()` so the PO role can use them.

## Files Changed

- `supabase/migrations/20260624_213000_p0f2_placement_feature_flag_enforcement_expansion.sql`
- `supabase/migrations/20260625000000_p0f3_offer_letters_placement_officer_read_policy.sql`
- `frontend/src/components/Jobs/OfferLetterActions.jsx`
- `frontend/src/components/Jobs/JobApplicationStatus.js`
- `frontend/src/components/Jobs/ApplicationTracking.js`
- `frontend/tests/e2e/placement-lifecycle-closure.spec.ts`
- `scripts/seed-local-canonical-accounts.js`

## Validation

```bash
supabase db reset
E2E_SUPABASE_SERVICE_ROLE_KEY=[REDACTED_SERVICE_ROLE_KEY] E2E_TEST_MODE=true node scripts/seed-local-canonical-accounts.js --apply --run-id placement-lifecycle-2026-06-24
npx playwright test --config=playwright.placement-smoke.config.ts tests/e2e/placement-lifecycle-closure.spec.ts
# => 4 passed

npx eslint src --ext .js,.jsx --max-warnings 60
# => 0 errors

npm run build
# => success
```

## Known Issues / Follow-Up

- `get_placement_drive_summary` filters by `placement_stage` values (`shortlisted`, `offer`, `hired`) that do not match the current `placement_status` enum, so dashboard summary numbers may be inaccurate. The E2E test does not assert these numbers.
- Employer placement-drive participation UI is explicitly out of scope for this closure.

## Rollback

- Revert the SQL changes by deleting the new migration and rolling back the P0F2 migration to its previous version.
- Revert the frontend changes in `OfferLetterActions.jsx`, `JobApplicationStatus.js`, `ApplicationTracking.js`, and the E2E spec.

## Negative Permission Checks

Added `frontend/tests/e2e/placement-permission-negative.spec.ts` with 6 passing checks:

- `placement_officer` cannot access 10 unrelated admin routes.
- `student` cannot access 3 placement admin routes.
- `employer` cannot access 3 placement admin routes.
- Anonymous user is blocked from all placement admin and student placement routes.
- `student` and `alumni` can access the 2 intended student placement routes (`/placement/profile`, `/placement/status`).

The canonical employer account (`forgeash83@gmail.com`) was added to the local seed script so the employer negative test has a consistent identity.

## Out-of-Scope: Employer Drive Participation UI

- Employer generic job posting and applicant workflow may exist elsewhere in the app.
- **Employer placement-drive participation UI is not implemented in this closure.**
- Placement drive creation, job linking, and eligibility remain Placement Officer / Admin controlled.
- Do not claim employer drive participation is complete.

## Final Allowed Verdict

`PLACEMENT_LIFECYCLE_E2E_PASSED_WITH_LIMITATIONS`
