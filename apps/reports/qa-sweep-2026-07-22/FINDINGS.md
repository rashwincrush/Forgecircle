# Full Reverse-Engineering QA Sweep — Findings

**Started:** 2026-07-22
**Scope:** Manual role-based walkthrough of all 16 modules, local Supabase stack (not remote
project `sjksibkuxvduuuvakwqx`), Discovery Mode only — no fixes applied in this pass.
**Methodology:** see `/Users/ashwin/.claude/plans/glimmering-leaping-nebula.md`
**Environment:** local Supabase (`127.0.0.1:54321`/`:54322`), `apps/web` dev server on
`localhost:3000`, canonical test accounts from `apps/web/tests/e2e/_canonical-accounts.ts`
(passwords reset locally via GoTrue admin API for this session only — local instance only,
not remote).

## Summary

_(filled in at close-out — counts by severity, which "Done" Jira epics had live gaps, suggested
fix order)_

## Severity scale

- **P0** — security/data-integrity: privilege escalation, RLS bypass, wrong user's data exposed,
  action succeeds when it should be blocked.
- **P1** — broken core workflow: user cannot complete the module's primary purpose.
- **P2** — degraded/incomplete: works but wrong data, bad UX, missing feedback, inconsistent state.
- **P3** — cosmetic/polish.

## Environment note

Local `feature_flags` table was seeded with only 10/15+ referenced keys (Batch 1 discovery).
Added missing rows locally (`groups_enabled`, `news_enabled`, `support_assistant_enabled`,
`privacy_center_enabled`, `outcome_evidence_center_enabled` — all `enabled=true`) so these
modules could actually be exercised instead of always hitting the "Feature Unavailable"
fallback. This is a local test-environment fix only, not a product change.

## Findings log

| # | Module | Role | Flow | Expected | Actual | Severity | Evidence |
|---|--------|------|------|----------|--------|----------|----------|
| 1 | profile | super_admin | Edit Profile → fill Location only (leave Company/Position blank, marked required) → Save Changes | Either save succeeds (fields shouldn't be mandatory for a super_admin/non-alumni profile), or a visible validation error explains why it didn't save | Save silently no-ops: browser refocuses empty "Company" field, no error text/toast shown anywhere, no `PATCH`/`POST` request fires to `/rest/v1/profiles` at all, DB `profiles.location`/`updated_at` unchanged | P2 | Confirmed via network tab (only GETs to `profiles?select=avatar_url`, no write call) and `psql`: `updated_at` still `2026-07-21 22:11:10` after clicking Save |
| 2 | profile | super_admin | Requiring "Company"/"Position" as mandatory fields to save *any* profile edit | Required fields should be role-appropriate (e.g. not mandatory for super_admin/admin/student profiles) | Company/Position appear hard-required (HTML5 `required`) regardless of role, blocking unrelated edits (e.g. just adding a location) for accounts with no employer | P3 | Same repro as #1 — browser native validation focused the empty required field |
| 3 | profile (accessibility) | super_admin | Open Edit Profile form | Form inputs have accessible labels | Browser console repeatedly logs axe-style a11y violations: "Element does not have an implicit (wrapped) <label>" for multiple form fields | P3 | `read_console_messages` on `/profile` edit view, 2+ occurrences |
| 4 | admin_console | student | Navigate directly to `/admin/users` via URL | Redirected away / access denied | Correctly redirected to student dashboard — **RBAC working as intended, not a bug** (logged for completeness) | — | N/A (control check, passed) |
| 7 | groups | alumni (root cause is role-independent — confirmed in routing code, affects all roles) | Navigate to `/groups` (list view) via direct URL, sidebar "Communities" nav, and the in-page "Back to All Groups" link — all three paths tried | Groups list loads, showing the 6 existing local groups | **Groups module is completely broken for browsing, for every role.** Every path shows "Unable to load this group / Failed to load this group. Please try again." **Root cause, confirmed in source:** `apps/web/src/routes/GroupsRoutes.jsx` has `<Route path="/groups" element={<Navigate to="/groups/all" replace />} />`, but `apps/web/src/pages/GroupsPage.js`'s nested `<Routes>` has no special case for the literal segment `all` — its only routes are `path="/"` → `GroupsList`, `path="new"` → `CreateGroup`, and `path=":id"` → `GroupDetail` (lines 21-49). So `/groups/all` matches `:id` with `id="all"`, mounts `GroupDetail`, which calls `fetchGroupDetails("all")` → RPC `get_group_details_secure({p_group_id: "all"})` → Postgres rejects: `{"code":"22P02","message":"invalid input syntax for type uuid: \"all\""}`. The intended "browse all groups" landing page (`GroupsList`, reachable only via the exact path `/groups/` with no further segment) is now unreachable through normal navigation. | P0 | `GroupsRoutes.jsx` redirect + `GroupsPage.js:21-49` route table (no `all` case) + live network response body for `POST /rest/v1/rpc/get_group_details_secure`; reproduced 3 ways (direct URL, sidebar nav, in-page "Back to All Groups" link) |
| 6 | directory | placement_officer | Navigate directly to `/directory` (also: no "Alumni Directory" link in placement_officer's sidebar at all) | placement_officer is documented elsewhere (`agent1_modules_features_dashboards.md`) as having manifest-granted Directory access; should be able to view it, or if intentionally excluded, the route guard and manifest should agree | Blocked with toast "...alumni, admin, super_admin. Your role (placement_officer) does not have access." and force-redirected to `/placement-dashboard`. Confirms a previously-documented gap is still live/unfixed as of this session, despite Jira epic CIRCLE-17 (Directory) showing "Done" | P1 | Screenshots + route guard toast text, reproduced twice on `/directory` |
| 5 | privacy_center | student | Visit `/privacy-center` (feature flag row absent locally — fails closed correctly, not a bug on its own) | Clean "not enabled" fallback message | Fallback view has **three separate stray-digit typos baked into the JSX source**, all in the same 4-line block: a literal `4` renders as visible text before the icon; `font-bol5` (should be `font-bold`) — Tailwind class doesn't exist so heading silently isn't bold; `The5Privacy Center` (should be `The Privacy Center`) | P2 | `apps/web/src/pages/PrivacyCenter.jsx:150,152,153`. Live-rendered text confirmed via `get_page_text`: "4 / Privacy Center / The5Privacy Center is not currently enabled...". Repo-wide grep for the same typo pattern found no other occurrences — appears isolated to this file. |
