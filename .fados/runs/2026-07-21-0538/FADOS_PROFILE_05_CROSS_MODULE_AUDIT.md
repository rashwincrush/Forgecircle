# FADOS_PROFILE_05 — Profile Cross-Module Integration Audit

**Project:** ForgeCircle (`/Users/ashwin/Desktop/AI Projects/ForgeCircle`)  
**Task:** Agent A5 — Profile Cross-Module Integration Smoke for CIRCLE-27  
**Run date:** 2026-07-21  
**Spec:** `apps/web/tests/e2e/profile/profile-cross-module-smoke.spec.ts`  
**Report:** `.fados/runs/2026-07-21-0538/FADOS_PROFILE_05_CROSS_MODULE_AUDIT.md`

---

## 1. Command Run

```bash
cd /Users/ashwin/Desktop/AI\ Projects/ForgeCircle
npx playwright test -c apps/web/playwright.config.ts \
  apps/web/tests/e2e/profile/profile-cross-module-smoke.spec.ts --reporter=line
```

**Result:** `5 passed, 1 skipped`

---

## 2. Cross-Module Scenarios Tested

| # | Scenario | Actor | Route(s) | Evidence / Assertion |
|---|----------|-------|----------|----------------------|
| 1 | **Profile → Directory name consistency** | `acme.alumni@forgecircle.test` | `/profile` then `/directory/:id` | Captured name from `/profile` (`h1.text-2xl`) and verified the same name renders on `/directory/:id` (`h1.text-2xl`). |
| 2 | **Profile changes propagate to Directory** | `acme.alumni@forgecircle.test` + service-role update | `/directory/:id` | Updated `company_name` / `current_job_title` via `adminClient`, then confirmed the new values appear in the Directory headline. |
| 3 | **Employer company profile loads** | Any active `employer` profile (seed: `forgeash83@gmail.com`) | `/company` | Company name rendered in `h1` with no fatal error. |
| 4 | **Public company profile** (skipped — schema mismatch) | N/A | `/companies/:id` | Blocked by missing `is_public` / `is_deleted` columns (see §4 P0 gap). |
| 5 | **Mentorship profile usage** | `acme.alumni@forgecircle.test` | `/mentorship` (+ `/mentorship/mentor/:id` when mentor exists) | Page(s) load without fatal errors; MentorProfile consumes profile data. |
| 6 | **Messages profile context** | `acme.alumni@forgecircle.test` | `/messages` | Page loads without fatal errors and does not redirect to `/login`. |

---

## 3. Code-Reviewed Cross-Module Links (not all exercised)

- `ProfileRoutes.jsx:38` — `/companies/:id` → `PublicCompanyProfile`
- `ProfileRoutes.jsx:41` — `/company` → `EmployerCompanyProfile`
- `ProfileRoutes.jsx:44` — `/profile/:id` → `AlumniProfile` (same component used by `/directory/:id`)
- `AlumniRoutes.jsx:45` — `/directory/:id` → `AlumniProfile`
- `JobsRoutes.jsx:82-89` — `/jobs/:jobId/applicants/:id` reuses `AlumniProfile` with `jobId` param and `get_applicant_profile_for_job` RPC
- `components/Jobs/JobListingsPage.js:289` and `JobListingsPage.js:688` — job cards link to `/companies/${job.company_id}`
- `components/Mentorship/MentorProfile.js` — loads mentor + profile data by `mentorId`
- `components/Messages/Messages.js` — messages list is gated by `message:users` and rendered in auth context

---

## 4. Integration Gaps

### P0 — Profile edit UI cannot save because degree/department catalog views are missing

**Finding:** On `/profile`, clicking **Edit Profile** shows "Couldn't load degree data. Please retry." and the Degree/Department selects are disabled. Saving is therefore impossible for non-admin/non-employer roles because `Profile.js:789-792` enforces valid degree/department.

**Files & lines:**
- `apps/web/src/hooks/useAcademicsCatalog.ts:20-21` — queries `v_degrees` and `v_degree_department_groups`
- `apps/web/src/components/academics/DegreeSelect.tsx:17, 28` — surfaces the load error
- `apps/web/src/components/Auth/Profile.js:789-792` — validation blocks save when degree/department are invalid
- `apps/web/src/components/Auth/Profile.js:826-828` — maps `position`/`company` to `current_job_title`/`company_name`

**Verification:** Direct service-role query confirms the views do not exist:

```
error: Could not find the table 'public.v_degrees' in the schema cache
```

**Impact:** Alumni cannot update their own profiles through the UI; profile-to-directory propagation is only reachable via direct DB/API writes.

**Recommended fix:**
1. Recreate or migrate `v_degrees` and `v_degree_department_groups` views (or replace the hook with RPC/table queries).
2. Add a fallback in `Profile.js` so that catalog-loading failures do not block the entire save flow when degree/department are not user-editable.
3. Add a dedicated E2E step that clicks **Save Changes** once the catalog loads.

---

### P0 — `/companies/:id` is broken for all viewers because `companies.is_public` / `is_deleted` are missing

**Finding:** `PublicCompanyProfile.js` and the `companies_select_public` RLS policy both reference `companies.is_public` and `companies.is_deleted`, but the live `companies` table only contains `id, tenant_id, name, website, description, logo_url, status, is_featured, created_by, created_at, updated_at`.

**Files & lines:**
- `apps/web/src/components/Companies/PublicCompanyProfile.js:40-47` — checks `companyData.is_deleted`, `companyData.is_public`
- `supabase/migrations/20241207_000000_baseline_schema.sql:59205` — `companies_select_public` RLS policy references `is_deleted` and `is_public`

**Verification:**
- Service-role query: `companies` table keys are `id, tenant_id, name, website, description, logo_url, status, is_featured, created_by, created_at, updated_at`.
- Admin E2E attempt to `/companies/:id` rendered `Failed to load company profile`.

**Impact:** Any cross-module link from Jobs (`/companies/${job.company_id}`) leads to a broken page. Public company discovery is non-functional.

**Recommended fix:**
1. Add `is_public boolean NOT NULL DEFAULT false` and `is_deleted boolean NOT NULL DEFAULT false` to `public.companies` (or migrate the code to use `status`).
2. Update the RLS policy and `PublicCompanyProfile.js` to use consistent column names.
3. Re-enable the spec test after the fix.

---

### P1 — Profile page has duplicate/ambiguous `h1` headings

**Finding:** `/profile` renders two `h1` elements: "Profile Settings" (`Profile.js:1163`) and the user's name (`Profile.js:1237`). The first `h1` is not the user's name, so naive selectors capture the wrong text.

**Files & lines:**
- `apps/web/src/components/Auth/Profile.js:1163` — `<h1 className="text-3xl ...">Profile Settings</h1>`
- `apps/web/src/components/Auth/Profile.js:1237` — `<h1 className="text-2xl ...">{formData.first_name} {formData.last_name}</h1>`

**Impact:** E2E tests and accessibility/SEO tools can easily target the wrong heading; the page has two top-level headings with no programmatic relationship.

**Recommended fix:** Make the user's name the single `h1`; downgrade "Profile Settings" to `h2` or add `aria-labelledby` / `role="group"` to disambiguate.

---

### P2 — `/profile/:id` and `/directory/:id` now share `AlumniProfile`, but `UserProfilePage` is dead code

**Finding:** As of this run, `ProfileRoutes.jsx:44` routes `/profile/:id` to the same `AlumniProfile` component used by `/directory/:id` (uncommitted diff in `ProfileRoutes.jsx`). `pages/UserProfilePage.js:54-55` still calls `get_profile_by_id_admin` but is no longer referenced by any route.

**Files & lines:**
- `apps/web/src/routes/ProfileRoutes.jsx:44` — `<Route path="/profile/:id" ...><AlumniProfile /></Route>`
- `apps/web/src/routes/AlumniRoutes.jsx:45` — `<Route path="/directory/:id" ...><AlumniProfile /></Route>`
- `apps/web/src/pages/UserProfilePage.js:54-55` — `supabase.rpc('get_profile_by_id_admin', { p_user_id: userId })` (dead code)

**Impact:** Two public URLs (`/profile/:id` and `/directory/:id`) render the same view, which can split analytics/SEO. The orphaned `UserProfilePage` is a maintenance risk.

**Recommended fix:**
1. Pick a single canonical profile-detail route and redirect the other to it.
2. Delete or repurpose `UserProfilePage.js` so the admin-only RPC is not left in the codebase as dead code.

---

### P2 — `PublicCompanyProfile` uses inconsistent job status filter

**Finding:** `PublicCompanyProfile.js:56` fetches jobs with `.eq('status', 'active')`, while the Jobs module posts jobs with `status='published'` and `JobListingsPage` filters for published listings.

**Files & lines:**
- `apps/web/src/components/Companies/PublicCompanyProfile.js:56` — `.eq('status', 'active')`
- `apps/web/tests/e2e/jobs-cross-module-smoke.spec.ts:53` — seeded jobs use `status: 'published'`
- `apps/web/src/components/Jobs/JobListingsPage.js` — filters published jobs

**Impact:** Company profile pages may not list any jobs even when the company has published postings.

**Recommended fix:** Align `PublicCompanyProfile` with the Jobs module's `status` enum (likely `'published'` or add `'active'` to the allowed values).

---

### P2 — `AlumniProfile` in Jobs context has limited test coverage

**Finding:** `JobsRoutes.jsx:82-89` mounts `AlumniProfile` for `/jobs/:jobId/applicants/:id` and switches to `get_applicant_profile_for_job` when `jobId` is present. This path was not exercised in this smoke run.

**Files & lines:**
- `apps/web/src/routes/JobsRoutes.jsx:82-89`
- `apps/web/src/components/Directory/AlumniProfile.js:83-99` — `get_applicant_profile_for_job` branch

**Impact:** A regression in the applicant-profile view would not be caught by the current smoke matrix.

**Recommended fix:** Add a dedicated E2E scenario that creates a job, applies as an alumni, and then opens `/jobs/:jobId/applicants/:id` as an employer.

---

## 5. Test Artifacts

- Playwright spec: `apps/web/tests/e2e/profile/profile-cross-module-smoke.spec.ts`
- Latest run: `apps/web/test-results/.last-run.json` → `status: passed`, `failedTests: []`
- Earlier iterations produced failure screenshots under `apps/web/test-results/`; those were cleaned by subsequent Playwright runs.

---

## 6. Summary & Recommended Next Steps

1. **Re-run after fixing `v_degrees` / `v_degree_department_groups`:** restore the ability for alumni to save their profiles through the UI, then re-enable a true UI-edit-to-directory propagation test.
2. **Fix `companies` schema drift:** add `is_public` / `is_deleted` (or align code + RLS with `status`), then remove the `test.skip` in the public company profile test.
3. **Deduplicate `/profile/:id` and `/directory/:id`:** pick a single canonical profile-detail route and redirect the other; remove or repurpose dead `UserProfilePage.js`.
4. **Add applicant-profile cross-module coverage:** test `/jobs/:jobId/applicants/:id` to close the Jobs/Directory profile gap.

**Agent scope note:** This agent wrote only the test spec (`apps/web/tests/e2e/profile/profile-cross-module-smoke.spec.ts`) and this audit report. No source modules were edited by this agent. The working tree contained pre-existing uncommitted changes in `ProfileRoutes.jsx`, `UserProfilePage.js`, and several `Profile/*` components; findings reflect the repository state at test time. No commits or pushes were made and no secrets were touched.
