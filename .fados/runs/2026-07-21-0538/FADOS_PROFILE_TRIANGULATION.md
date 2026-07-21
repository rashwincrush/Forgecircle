# FADOS Profile Triangulation — CIRCLE-27

**Run:** `.fados/runs/2026-07-21-0538`  
**Engine:** ForgeQA Engine  
**Personas:** TriangulationSynthesizer (synthesis) → BackendEngineer + DatabaseRLS (data layer) + FrontendEngineer (UI)  
**Inputs:** A1 visual/UX, A2 frontend code, A3 DB/RLS, A4 functional E2E, A5 cross-module  
**Status:** Triangulation complete; fix queue updated.

---

## 1. Cross-Referenced Findings

| Theme | A2 (Code) | A3 (DB/RLS) | A4 (Functional) | A5 (Cross-Module) | Triangulated Insight | Priority |
|---|---|---|---|---|---|---|
| **Profile edit save** | `Profile.js` enforces degree/department validity | `v_degrees` / `v_degree_department_groups` are present on the remote DB (verified by MCP `execute_sql`) | Edit test expects success or `Please fill:` message | Auth tests fail to load degree catalog because local E2E DB is missing the views | **Local E2E schema drift, not a production regression.** The frontend validation is correct; the local dev DB is behind. | P0 (env) |
| **Public company profile `/companies/:id`** | `PublicCompanyProfile.js` checks `is_public` / `is_deleted` | `companies.is_public` and `companies.is_deleted` columns exist on remote (verified by MCP `execute_sql`) | — | `/companies/:id` test skipped due to missing local columns | **Local E2E schema drift, not production.** Remote schema has the columns; code and RLS align with remote. | P0 (env) |
| **Admin-like RLS helper** | `UserProfilePage` guard added | `is_admin_like(uuid)` lacks `SECURITY DEFINER` + `row_security=off` (used by `profile_field_templates_governed`) | — | — | **Real P0 DB security gap.** Function evaluates under caller privileges; can yield wrong admin decisions in restrictive policies. | P0 (fix) |
| **Profile approval log RLS** | — | `is_admin_or_super_admin_or_service()` lacks `SECURITY DEFINER` | — | — | **Real P1 DB security gap.** `profile_approval_log` ALL policy depends on caller visibility of `profiles`. | P1 (fix) |
| **Duplicate schema objects** | — | Duplicate FKs on `profile_approval_audit` / `profiles`; duplicate indexes; `NOT VALID` constraints; redundant CHECKs | — | — | **P1/P2 cleanup.** No functional bug today, but wasted space, planner noise, and CI gate failures. | P1/P2 (fix) |
| **Two `h1` headings on `/profile`** | `Profile.js` has `Profile Settings` + user name headings | — | — | Cross-module test grabbed wrong `h1` for name propagation | **Real P1 a11y/selector issue.** Page has two top-level headings without programmatic relationship. | P1 (fix) |
| **`/profile/:id` vs `/directory/:id` duplication** | Route switched to `AlumniProfile`; `UserProfilePage` now orphaned | — | Public profile test loaded user but expects `Profile Overview` text not present | A5 notes two URLs render same view | **P2 architectural debt.** Canonical route should be chosen; `UserProfilePage` dead code. | P2 (fix) |
| **Company job status filter** | `PublicCompanyProfile.js` filters `status='active'` | — | — | Jobs module uses `status='published'` | **P2 functional mismatch.** Company pages may hide published jobs. | P2 (fix) |
| **Visual/UX login failures** | — | — | Auth tests fail with `Incorrect email or password` for `forgeash320@gmail.com` | — | **A1/A4 env/config issue, not product bug.** `forgeash320@gmail.com` + `P1lotT3st!` is the local E2E account; tests were run against the remote preview server on port 4173, which uses the remote DB password `Ashwin@12345` and does not contain that local account. | P1 (env/test) |
| **Functional selector mismatch** | — | — | Public profile test expects `Profile Overview` but UI shows `About` tab | — | **Test artifact, not product bug.** Selector should be updated or page should expose an equivalent heading. | P2 (test) |
| **Resume preferences timeout** | `ProfileResume.js` hardcodes legacy storage URL; `ResumeProfileSettings.jsx` labels lack `htmlFor`/`id` | `resume_profiles` may be missing columns in local E2E DB (drift) | Test times out waiting for `Portfolio Link` label | — | **Likely local drift + minor a11y gaps.** Needs re-run after local DB reset. | P2 (env + UI) |

---

## 2. Verdict: Product vs Environment vs Test

| Category | Count | Items |
|---|---|---|
| **Product fixes needed** | 5 | P0 `is_admin_like(uuid)` security definer; P1 `is_admin_or_super_admin_or_service()` security definer; P1 duplicate `h1` on `/profile`; P2 `PublicCompanyProfile` job status filter; P2 canonical `/profile/:id` + dead `UserProfilePage` |
| **Environment fixes needed** | 2 | Local E2E DB missing `v_degrees` / `v_degree_department_groups` / `companies.is_public` / `companies.is_deleted` and other drift; run `supabase db reset --local` |
| **Test/spec fixes needed** | 2 | A1 visual auth tests need correct `BASE_URL` + password for target DB; A4 public profile test selector should match rendered UI (`About` or heading) |
| **P1/P2 cleanup** | 6+ | Duplicate FKs/indexes/constraints, `FORCE RLS`, label/input associations, `key={index}`, dead code |

---

## 3. Recommended Fix Order

1. **P0 DB:** Apply `is_admin_like(uuid)` `SECURITY DEFINER` fix (remote). Verify with `db_health_check.sql`.
2. **P1 DB:** Apply `is_admin_or_super_admin_or_service()` `SECURITY DEFINER` fix (remote).
3. **P1 UI:** Make user name the single `h1` on `/profile`; downgrade `Profile Settings` to `h2`.
4. **P2 UI:** Align `PublicCompanyProfile.js` job status filter with Jobs module (`published`).
5. **P2 Route:** Decide canonical public profile route and remove/repurpose `UserProfilePage.js`.
6. **Environment:** `supabase db reset --local` to resolve local E2E drift and unblock A1/A4 re-runs.
7. **Tests:** Update A1/A4 specs to use correct env and selectors; re-run for clean baselines.
8. **Cleanup:** Apply duplicate FK/index/constraint cleanup in a separate migration.
