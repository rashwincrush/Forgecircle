# FADOS Profile Fix Queue

**Run:** `.fados/runs/2026-07-21-0538`  
**Epic:** CIRCLE-27 Profile  
**Status:** Fix phase mostly complete — E-1 local DB reset blocked by Docker not running.

Merged with A1, A2, A4, A5, and A3 findings. See `FADOS_PROFILE_TRIANGULATION.md` for cross-referenced verdict.

## DB/RLS findings from Agent A3 (ready to fix)

### P0
| # | Issue | Fix | Evidence | Status |
|---|---|---|---|---|
| P0-1 | `is_admin_like(uuid)` is not `SECURITY DEFINER` and lacks `row_security=off`. It is used in RESTRICTIVE RLS policies including `profile_field_templates_governed`. | Recreate `is_admin_like(uuid)` as `SECURITY DEFINER SET row_security=off`; revoke from `anon`/`PUBLIC`; grant to `authenticated`/`service_role`. | `FADOS_PROFILE_03_DB_RLS_AUDIT.md` §10 | done |

### P1
| # | Issue | Fix | Evidence | Status |
|---|---|---|---|---|
| P1-1 | `is_admin_or_super_admin_or_service()` is not `SECURITY DEFINER`. | Recreate as `SECURITY DEFINER SET row_security=off`; revoke from `anon`/`PUBLIC`; grant to `authenticated`/`service_role`. | `FADOS_PROFILE_03_DB_RLS_AUDIT.md` §10 | done |
| P1-2 | Duplicate FKs on `profile_approval_audit` (`admin_id`, `profile_id`) and `profiles` (`degree_code`). | Drop redundant FK constraints. | `FADOS_PROFILE_03_DB_RLS_AUDIT.md` §5.3 | done |
| P1-3 | `profiles` CHECK constraints `chk_avatar_url_length` and `profiles_role_check` are `NOT VALID`. | Validate constraints; fix or delete violating rows first if validation fails. | `FADOS_PROFILE_03_DB_RLS_AUDIT.md` §10 | done |
| P1-4 | Duplicate indexes on `resume_profiles` (`idx_resume_profiles_user_id` / `resume_profiles_user_idx`) and `mentor_availability`. | Drop duplicate indexes. | `FADOS_PROFILE_03_DB_RLS_AUDIT.md` §5.2 | done |

### P2
| # | Issue | Fix | Evidence | Status |
|---|---|---|---|---|
| P2-1 | Redundant/overlapping CHECK constraints on `profiles`. | Drop `profiles_avatar_source_check`, `profiles_approval_status_valid`, `valid_digest_preference`, `chk_email_lower_no_co`, `valid_role` while keeping canonical constraints. | `FADOS_PROFILE_03_DB_RLS_AUDIT.md` §10 | done |
| P2-2 | Redundant indexes: `profiles_id_idx` duplicates `profiles_pkey`. | Drop `profiles_id_idx` and `resume_profiles_user_idx`; `mentor_availability_mentor_id_idx` is outside profile scope but part of `duplicate_index` gate. | `FADOS_PROFILE_03_DB_RLS_AUDIT.md` §5.2 | done |
| P2-3 | `profiles` and related profile tables do not have `FORCE ROW LEVEL SECURITY`. | `ALTER TABLE ... FORCE ROW LEVEL SECURITY` for `profiles`, `profile_achievements`, `profile_degrees`, `profile_views`, `resume_profiles`, `mentee_profiles`, `profile_approval_audit`, `profile_approval_log`, `profile_bookmarks`, `profile_field_templates`. | `FADOS_PROFILE_03_DB_RLS_AUDIT.md` §10 | done |

## Recommended SQL
See `FADOS_PROFILE_03_recommended_fixes.sql`.

## Frontend / UI findings from A2, A4, A5

### P1
| # | Issue | Fix | Evidence |
|---|---|---|---|
| P1-5 | `/profile` renders two `h1` elements (`Profile Settings` and user's name). | Make user name the single `h1`; downgrade `Profile Settings` to `h2` or use `aria-labelledby`. | `FADOS_PROFILE_TRIANGULATION.md` §1 | done |

### P2
| # | Issue | Fix | Evidence |
|---|---|---|---|
| P2-4 | `PublicCompanyProfile.js` filters jobs by `status='active'`; Jobs module posts `status='published'`. | Align filter to `status='published'` or allowed enum. | `FADOS_PROFILE_05_CROSS_MODULE_AUDIT.md` §4 | done |
| P2-5 | `/profile/:id` and `/directory/:id` now both render `AlumniProfile`; `UserProfilePage.js` is dead code. | Pick canonical route; delete/repurpose `UserProfilePage.js` and its admin-only RPC. | `FADOS_PROFILE_TRIANGULATION.md` §1 | done |
| P2-6 | `ProfileResume.js` hardcodes legacy Supabase storage URL regex and `ResumeProfileSettings.jsx` labels lack `htmlFor`/`id`. | Move regex to env/shared helper; add `id`/`htmlFor` on labels/inputs. | `FADOS_PROFILE_02_FRONTEND_CODE_AUDIT.md` §3 | done |

## Environment / test findings from A1, A4, A5

| # | Issue | Fix | Evidence |
|---|---|---|---|
| E-1 | Local E2E DB missing `v_degrees`, `v_degree_department_groups`, `companies.is_public`, `companies.is_deleted`, and other columns vs remote/baseline. | `supabase db reset --local` to align local schema with `supabase/migrations`. | `FADOS_PROFILE_05_CROSS_MODULE_AUDIT.md` §4; MCP `execute_sql` confirms remote has columns/views. |
| E-2 | A1 visual test used `forgeash320@gmail.com` / `P1lotT3st!` against remote preview server (port 4173) and got `Incorrect email or password`. | Make visual audit self-seeding by creating the canonical auth user + profile in `beforeAll` if missing; test now points to local `BASE_URL` with existing env. | `test-results/visual-inconsistency-*/error-context.md` | done |
| E-3 | A4 public profile test expects `Profile Overview` text that is not rendered. | Update selector to use user name heading or `About` tab text. | `test-results/profile-profile-functional-*/error-context.md` | done |

## Verification
- DB fixes: run `supabase/scripts/db_health_check.sql` and expect 10/10 PASS.
- UI fixes: `pnpm lint` and `pnpm build` in `apps/web`.
- E2E fixes: re-run `profile-functional.spec.ts`, `profile-cross-module-smoke.spec.ts`, and `profile-visual-ux-audit.spec.ts`.
