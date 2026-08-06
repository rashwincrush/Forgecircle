# Alumni Directory & Profiles — Risk Handoff & Fix Queue

**Audit date:** 2026-08-08  
**Companion:** `part1_logic_flow_map.md` and `part2_workflow_reality_gaps.md`.

---

## How to use this handoff

1. Start with **P0 items** before any other work. They are security or data-integrity blockers.
2. For each item, the "Suggested fix" is a starting point; a fix-mode engineer must write a failing test first, then patch, then verify against `supabase/scripts/db_health_check.sql` and the relevant E2E suites.
3. All database changes must follow the locked migration workflow (`supabase/migrations/YYYYMMDD_HHMMSS_name.sql` → `apply_migration` → `execute_sql` verification → archive → append to `supabase/applied_migrations_log.sql` → commit).
4. Do not claim production-ready until each fix is verified end-to-end.

---

## P0 — Blockers

### P0-1. Harden `get_directory_public_profile_by_id`

| Field | Value |
|---|---|
| Risk | Any authenticated user can read any profile, cross-tenant and regardless of approval/privacy. |
| Evidence | `pg_get_functiondef` of `get_directory_public_profile_by_id`; `apps/web/src/components/Directory/AlumniProfile.js:85-97` calls it for non-job context. |
| Suggested fix | Rewrite to use `directory_profiles_public` (or `alumni_directory_public`) with `WHERE id = p_profile_id AND tenant_id = current_tenant_id()`. Return the view row as JSON, or return an empty/error if the row is not visible. Add a tenant-scoped `SELECT` RLS policy on `profiles` as defense in depth. |
| Verification | `execute_sql` repro: call as tenantA user with a tenantB profile UUID → expect error. Call with unapproved/hidden profile in same tenant → expect error. |
| Rollback | Keep the old function under a `_legacy` name during transition. |

### P0-2. Fix `update_connection_status` accept/decline path

| Field | Value |
|---|---|
| Risk | Recipients cannot accept/decline connection requests because the `WHERE` clause uses `addressee_id`, which is never populated. |
| Evidence | `pg_get_functiondef` of `request_connection` and `update_connection_status`; `information_schema.columns` for `connections.addressee_id`. |
| Suggested fix | Option A: change `addressee_id` to `recipient_id` in `update_connection_status`. Option B: set `addressee_id = p_recipient` in all `request_connection*` inserts and add a one-time backfill. Prefer Option A. Also enforce that only the recipient can accept/decline and only the requester can cancel. |
| Verification | E2E: user A sends request; user B accepts; assert `status = accepted` and DM thread exists. |
| Rollback | Restore previous function body. |

### P0-3. Set `security_invoker = true` on directory views

| Field | Value |
|---|---|
| Risk | `directory_profiles_base`, `directory_profiles_public`, `alumni_directory_public`, `v_directory_connection_states`, and `v_profile_degrees_education` execute as the view owner and bypass RLS. `authenticated` has full DML grants. |
| Evidence | `pg_get_viewdef`, `pg_class.reloptions`, `information_schema.table_privileges` for the views. |
| Suggested fix | `ALTER VIEW ... SET (security_invoker = true)` for each view. Restrict `authenticated` grants to `SELECT` only (revoke `INSERT/UPDATE/DELETE/TRUNCATE/REFERENCES/TRIGGER`). Harden `directory_profiles_base` to match `directory_profiles_public` filters plus an admin branch if it must remain admin-only. |
| Verification | `execute_sql` repro: as non-admin, query `directory_profiles_base` and confirm only approved/public profiles are returned. Check `db_health_check.sql` still passes. |
| Rollback | `ALTER VIEW ... SET (security_invoker = false)`; re-grant. |

### P0-4. Harden `request_connection`

| Field | Value |
|---|---|
| Risk | Unapproved, blocked, hidden, and employer profiles can be targeted; caller's own approval/blocked status is not checked. |
| Evidence | `pg_get_functiondef` of `request_connection`; `ConnectionCTA.jsx:38-190` frontend gating. |
| Suggested fix | Add checks: caller must be active/approved/not-blocked; recipient must be active/approved/not-deleted/not-hidden/`show_in_directory = true`/not employer (or explicitly allow employer only through `request_connection_for_job`); both must be in the same tenant; must respect `profile_visibility`/`is_private`. |
| Verification | Unit/E2E: unapproved user sends request → expect 401/403; request to hidden profile → expect 403; alumni-to-employer request → expect 403. |
| Rollback | Restore previous function. |

---

## P1 — High

### P1-1. Move directory filters server-side or fix pagination

| Field | Value |
|---|---|
| Risk | Client-side filters produce inaccurate counts and broken pagination. |
| Evidence | `apps/web/src/components/Directory/DirectoryPage.jsx:529-536`; `DirectoryFilterPanel.jsx:22-52`. |
| Suggested fix | Extend `get_directory_profiles_secure` with `p_batch_years`, `p_locations`, `p_departments`, `p_degrees`, `p_mentors_only`, `p_connection_state`. If that is too large, at minimum recalculate `totalCount` and `hasNextPage` client-side after filtering and drop the `total_count` window function from the filtered call. |
| Verification | E2E: apply filters, click page 2, assert results are correct and pagination reflects filtered count. |
| Rollback | Revert to current client-side filter commit. |

### P1-2. Apply restrictive RLS policies on `profiles` and `connections`

| Field | Value |
|---|---|
| Risk | Any active tenant member can read all profiles/connections in the tenant. |
| Evidence | `pg_policies` for `profiles` and `connections`. |
| Suggested fix | Deploy the policies in `applied_migrations_log.sql`: `profiles_select_directory` (own + approved + visible + not employer + tenant-visible) and `connections_select` (`requester_id = auth.uid() OR recipient_id = auth.uid()`). Preserve an admin override. |
| Verification | Re-run `supabase/scripts/db_health_check.sql`; E2E directory/connection flows. |
| Rollback | Drop new policies, restore current permissive ones. |

### P1-3. Resolve employer directory UX

| Field | Value |
|---|---|
| Risk | Employers see an empty directory with no clear path to candidate discovery. |
| Evidence | `AlumniRoutes.jsx:33-42`; `get_directory_profiles_secure`; `DirectoryPage.jsx:538-545`. |
| Suggested fix | Either (a) wrap `/directory` in `EmployerRestrictedRoute` and redirect to `/jobs` with an explanatory toast, or (b) build an employer-specific candidate directory (`/employer/candidates`) with filters by skills, experience, graduation year, and job-applicant status. |
| Verification | E2E: employer logs in, clicks Directory → expected redirect or candidate view. |
| Rollback | Revert route change. |

### P1-4. Unify mentor discovery

| Field | Value |
|---|---|
| Risk | Directory and mentorship hub show different mentor sets. |
| Evidence | `PenpotDirectoryCard.jsx:101`; `FindMentorsPanel.jsx`; `mentors` vs `mentor_profiles` tables. |
| Suggested fix | Make the "Mentors only" directory filter use the same source as the mentorship hub (approved mentors with available capacity). Add a database constraint/trigger to keep `profiles.is_mentor`, `mentors.mentor_status`, and `mentor_profiles` in sync. |
| Verification | E2E: same mentor appears in both directory filter and mentorship hub for a given tenant. |
| Rollback | Revert filter source. |

### P1-5. Create directory profile moderation queue

| Field | Value |
|---|---|
| Risk | Inappropriate or fake profile content has no dedicated moderation workflow. |
| Evidence | No `Admin/Directory` component found; `ContentApproval.js` covers jobs/events/groups only. |
| Suggested fix | Add `components/Admin/directory/DirectoryModerationQueue.jsx`; route `/admin/directory/moderation`; RPC `admin_list_profiles_for_approval` / `admin_update_profile_approval`. Include actions: approve, reject with reason, hide from directory, report review. |
| Verification | E2E: admin sees pending/hidden profiles, approves one, it appears in directory. |
| Rollback | Remove route and component. |

### P1-6. Standardize `get_directory_public_profile_by_id` return shape

| Field | Value |
|---|---|
| Risk | Profile page makes multiple round trips and may render empty sections. |
| Evidence | `AlumniProfile.js:76-111`; `get_directory_public_profile_by_id` returns only headline/bio/location. |
| Suggested fix | Return the same row shape as `get_directory_profiles_secure` (or `directory_profiles_public`) plus a nested `education` and `experience` JSON, or document why `AlumniProfile` needs separate calls. |
| Verification | E2E: profile page loads all sections in one or two calls. |
| Rollback | Restore old RPC signature. |

---

## P2 — Medium

### P2-1. Unify connection request UX

- Add the NET-01 context modal to `ActionRow.jsx` or replace `ActionRow` usage with `ConnectionCTA`.

### P2-2. Standardize connection status labels

- Either change `cancelPending` to set `'cancelled'` or update UI copy to "Remove" to match the `'removed'` status.

### P2-3. Remove legacy role references

- Refactor `DirectoryPage.jsx` role helpers to use `tenant_memberships.tenant_role` or `get_app_context()` roles.
- Replace `get_user_role()` / `app_is_admin()` in `get_directory_profiles_secure` with canonical permission checks (`has_tenant_permission`, `is_admin_like`).

### P2-4. Complete profile tab navigation

- Verify `ProfileTabNav.jsx` scroll-spy and tab highlighting against all sections.

### P2-5. Improve Android directory parity

- Add filters, connection state, and mentorship CTA to `ForgeCircle-Android/feature/directory/DirectoryScreen.kt`.

---

## Verification Checklist (before handoff to production)

- [ ] `supabase/scripts/db_health_check.sql` passes (especially `rls_with_legacy_role_read`, `auth_rls_initplan`, `for_all_missing_using`, `security_definer_unsafe_search_path`).
- [ ] `apps/web` lint passes: `cd apps/web && pnpm lint`.
- [ ] `apps/web` build passes: `cd apps/web && pnpm build`.
- [ ] E2E directory smoke: `npx playwright test tests/e2e/directory/` (if directory tests exist) or the messaging/connection E2E suite.
- [ ] E2E connection flow: send → receive → accept → view contact.
- [ ] Penetration repro for P0-1, P0-3, and P0-4 is blocked.
- [ ] `pg_policies` and `pg_class.reloptions` re-checked after migration.

---

## Rollback notes

All changes should be applied as discrete Supabase migrations. Keep rollback files in `supabase/migrations/`. If any P0 fix causes E2E or production regression, the fastest recovery is to restore the previous function/view/policy version and point the frontend at the stable data path.

---

## Artifacts produced by this audit

- `apps/reports/alumni_directory_audit_2026-08-08/part1_logic_flow_map.md`
- `apps/reports/alumni_directory_audit_2026-08-08/part2_workflow_reality_gaps.md`
- `apps/reports/alumni_directory_audit_2026-08-08/part3_risk_handoff.md`
