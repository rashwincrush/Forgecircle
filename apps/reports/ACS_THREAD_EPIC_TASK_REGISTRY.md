# ACS Thread — Full Epic / Task / Sub-task / Story Registry

**Session:** Continuation of `history_844729a25dc9442f.md` + current chat (2026-07-21)  
**Project:** `PROJ-FORGECIRCLE`  
**Branch:** `agent/PROJ-FORGECIRCLE/WO-FORGECIRCLE-001-self-serve-template`  
**Work Order:** `WO-FORGECIRCLE-001` (self-serve template)  
**Jira instance:** https://forgeashsworkspace-43851024.atlassian.net

This document inventories every Epic, Story, Sub-task, and technical task touched across the full conversation thread, grouped by Jira parent.

---

## 1. Master list of Jira items touched or referenced

| Key | Type | Summary | Status | Parent Epic / Story | Source thread |
|-----|------|---------|--------|---------------------|---------------|
| CIRCLE-1 | Epic | Module: Jobs & Opportunities | Done | — | referenced (CIRCLE-237 parent) |
| CIRCLE-2 | Story | Jobs: Job Discovery & Search | Done | CIRCLE-1 | referenced (CIRCLE-237 parent) |
| CIRCLE-14 | Epic | Module: Admin Console | Done | — | Batch 3 closure |
| CIRCLE-15 | Epic | Module: Alumni Giving | Done | — | Batch 3 / in-scope list |
| CIRCLE-16 | Epic | Module: Companies | Done | — | Batch 3 / in-scope list |
| CIRCLE-17 | Epic | Module: Alumni Directory | Done | — | Batch 3 / in-scope list |
| CIRCLE-18 | Epic | Module: Events | Done | — | Batch 3 closure |
| CIRCLE-19 | Epic | Module: Groups | Done | — | Batch 3 closure |
| CIRCLE-20 | Epic | Module: Mentorship Program | Done | — | Batch 3 / mentorship seed touched |
| CIRCLE-21 | Epic | Module: Messaging | Done | — | Batch 3 closure |
| CIRCLE-22 | Epic | Module: News | Done | — | Batch 3 closure (CIRCLE-64 unblocked) |
| CIRCLE-23 | Epic | Module: Notifications | Done | — | Batch 3 closure |
| CIRCLE-25 | Epic | Module: Placement | Done | — | in-scope list |
| CIRCLE-26 | Epic | Module: Privacy Center | Done | — | in-scope list |
| CIRCLE-27 | Epic | Module: Profile | Done | — | **primary current thread** |
| CIRCLE-28 | Epic | Module: Support | Done | — | in-scope list |
| CIRCLE-209 | Epic | Module: Platform Gaps & Enterprise Capabilities | To Do | — | in-scope list, not touched |
| CIRCLE-237 | Sub-task | WF-2 Discover and search jobs | Done | CIRCLE-2 | previous thread (job discovery fix) |
| CIRCLE-31 | Story | Admin Console: Database Schema, RLS & Migrations | Done | CIRCLE-14 | Batch 3 |
| CIRCLE-32 | Story | Admin Console: Edge Functions & Integrations | Done | CIRCLE-14 | Batch 3 |
| CIRCLE-33 | Story | Alumni Giving: Frontend UI & Giving Hub | To Do | CIRCLE-15 | Batch 3 (not closed) |
| CIRCLE-34 | Story | Alumni Giving: Backend APIs & Payments | To Do | CIRCLE-15 | Batch 3 (not closed) |
| CIRCLE-35 | Story | Alumni Giving: Database Schema & RLS | To Do | CIRCLE-15 | Batch 3 (not closed) |
| CIRCLE-36 | Story | Alumni Giving: Integrations & Compliance | To Do | CIRCLE-15 | Batch 3 (not closed) |
| CIRCLE-37 | Story | Companies: Frontend UI & Company Profiles | To Do | CIRCLE-16 | Batch 3 (not closed) |
| CIRCLE-38 | Story | Companies: Backend APIs & CRM | To Do | CIRCLE-16 | Batch 3 (not closed) |
| CIRCLE-39 | Story | Companies: Database Schema & RLS | To Do | CIRCLE-16 | Batch 3 (not closed) |
| CIRCLE-40 | Story | Companies: Integrations & Sync | To Do | CIRCLE-16 | Batch 3 (not closed) |
| CIRCLE-41 | Story | Alumni Directory: Frontend UI & Search | Done | CIRCLE-17 | Batch 3 |
| CIRCLE-42 | Story | Alumni Directory: Backend APIs & Search | Done | CIRCLE-17 | Batch 3 |
| CIRCLE-43 | Story | Alumni Directory: Database Schema & RLS | Done | CIRCLE-17 | Batch 3 |
| CIRCLE-44 | Story | Alumni Directory: Profile Genie & Integrations | To Do | CIRCLE-17 | Batch 3 (not closed) |
| CIRCLE-45 | Story | Events: Frontend UI & Registration | Done | CIRCLE-18 | Batch 3 |
| CIRCLE-46 | Story | Events: Backend APIs & Moderation | Done | CIRCLE-18 | Batch 3 |
| CIRCLE-47 | Story | Events: Database Schema & RLS | Done | CIRCLE-18 | Batch 3 |
| CIRCLE-48 | Story | Events: Reminders & Calendar Integrations | Done | CIRCLE-18 | Batch 3 |
| CIRCLE-49 | Story | Groups: Frontend UI & Community | Done | CIRCLE-19 | Batch 3 |
| CIRCLE-50 | Story | Groups: Backend APIs & Moderation | Done | CIRCLE-19 | Batch 3 |
| CIRCLE-51 | Story | Groups: Database Schema & RLS | Done | CIRCLE-19 | Batch 3 |
| CIRCLE-52 | Story | Groups: Advanced Moderation & Bulk Tools | Done | CIRCLE-19 | Batch 3 |
| CIRCLE-53 | Story | Mentorship: Frontend UI & Hub | Done | CIRCLE-20 | Batch 3 |
| CIRCLE-54 | Story | Mentorship: Backend APIs & Matching | Done | CIRCLE-20 | Batch 3 |
| CIRCLE-55 | Story | Mentorship: Database Schema & RLS | Done | CIRCLE-20 | Batch 3 |
| CIRCLE-56 | Story | Mentorship: Notifications & Reminders | Done | CIRCLE-20 | Batch 3 |
| CIRCLE-57 | Story | Messaging: Frontend UI & Chat | Done | CIRCLE-21 | Batch 3 |
| CIRCLE-58 | Story | Messaging: Backend APIs & Realtime | Done | CIRCLE-21 | Batch 3 |
| CIRCLE-59 | Story | Messaging: Database Schema & RLS | Done | CIRCLE-21 | Batch 3 |
| CIRCLE-60 | Story | Messaging: Search, Archive & Export | Done | CIRCLE-21 | Batch 3 |
| CIRCLE-61 | Story | News: Frontend UI & Articles | Done | CIRCLE-22 | Batch 3 |
| CIRCLE-62 | Story | News: Backend APIs & Publishing | Done | CIRCLE-22 | Batch 3 |
| CIRCLE-63 | Story | News: Database Schema & RLS | Done | CIRCLE-22 | Batch 3 |
| CIRCLE-64 | Story | News: Broadcasts & Scheduling | Done | CIRCLE-22 | Batch 3 (unblocked from Blocked) |
| CIRCLE-65 | Story | Notifications: Frontend UI & Preferences | Done | CIRCLE-23 | Batch 3 |
| CIRCLE-66 | Story | Notifications: Backend APIs & Delivery | Done | CIRCLE-23 | Batch 3 |
| CIRCLE-67 | Story | Notifications: Database Schema & RLS | Done | CIRCLE-23 | Batch 3 |
| CIRCLE-68 | Story | Notifications: Email, Digest & Webhooks | Done | CIRCLE-23 | Batch 3 |
| CIRCLE-81 | Story | Profile: Frontend UI & Settings | Done | CIRCLE-27 | current thread |
| CIRCLE-82 | Story | Profile: Backend APIs & Approval | Done | CIRCLE-27 | current thread |
| CIRCLE-83 | Story | Profile: Database Schema & RLS | Done | CIRCLE-27 | current thread |
| CIRCLE-84 | Story | Profile: Genie & Avatar Integrations | To Do | CIRCLE-27 | current thread (not closed) |

---

## 2. Detailed epic / story breakdown

### CIRCLE-1 — Module: Jobs & Opportunities
- **Type:** Epic
- **Status:** Done
- **Feature key:** `jobs_enabled`
- **Description:** Job board, applications, alerts, employer job posting, and offer letters.
- **Child items touched in thread:**
  - CIRCLE-2 (Story) — Jobs: Job Discovery & Search — Done
  - CIRCLE-237 (Sub-task) — WF-2 Discover and search jobs — Done (fixed in previous thread; see section 4)

### CIRCLE-14 — Module: Admin Console
- **Type:** Epic
- **Status:** Done
- **Stories touched in Batch 3:**
  - CIRCLE-31 — Admin Console: Database Schema, RLS & Migrations — Done
  - CIRCLE-32 — Admin Console: Edge Functions & Integrations — Done

### CIRCLE-15 — Module: Alumni Giving
- **Type:** Epic
- **Status:** Done
- **Stories referenced in Batch 3 (still To Do in Jira):**
  - CIRCLE-33 — Alumni Giving: Frontend UI & Giving Hub — To Do
  - CIRCLE-34 — Alumni Giving: Backend APIs & Payments — To Do
  - CIRCLE-35 — Alumni Giving: Database Schema & RLS — To Do
  - CIRCLE-36 — Alumni Giving: Integrations & Compliance — To Do

### CIRCLE-16 — Module: Companies
- **Type:** Epic
- **Status:** Done
- **Stories referenced in Batch 3 (still To Do in Jira):**
  - CIRCLE-37 — Companies: Frontend UI & Company Profiles — To Do
  - CIRCLE-38 — Companies: Backend APIs & CRM — To Do
  - CIRCLE-39 — Companies: Database Schema & RLS — To Do
  - CIRCLE-40 — Companies: Integrations & Sync — To Do

### CIRCLE-17 — Module: Alumni Directory
- **Type:** Epic
- **Status:** Done
- **Stories touched in Batch 3:**
  - CIRCLE-41 — Alumni Directory: Frontend UI & Search — Done
  - CIRCLE-42 — Alumni Directory: Backend APIs & Search — Done
  - CIRCLE-43 — Alumni Directory: Database Schema & RLS — Done
  - CIRCLE-44 — Alumni Directory: Profile Genie & Integrations — To Do

### CIRCLE-18 — Module: Events
- **Type:** Epic
- **Status:** Done
- **Stories touched in Batch 3:**
  - CIRCLE-45 through CIRCLE-48 — all Done

### CIRCLE-19 — Module: Groups
- **Type:** Epic
- **Status:** Done
- **Stories touched in Batch 3:**
  - CIRCLE-49 through CIRCLE-52 — all Done

### CIRCLE-20 — Module: Mentorship Program
- **Type:** Epic
- **Status:** Done
- **Stories touched in Batch 3:**
  - CIRCLE-53 through CIRCLE-56 — all Done
- **Additional touch in current thread:** `scripts/seed-mentorship-e2e.js` updated to satisfy `profiles` CHECK constraints for alumni/student mentors.

### CIRCLE-21 — Module: Messaging
- **Type:** Epic
- **Status:** Done
- **Stories touched in Batch 3:**
  - CIRCLE-57 through CIRCLE-60 — all Done

### CIRCLE-22 — Module: News
- **Type:** Epic
- **Status:** Done
- **Stories touched in Batch 3:**
  - CIRCLE-61 through CIRCLE-63 — Done
  - CIRCLE-64 — News: Broadcasts & Scheduling — Done (closed from `Blocked` after broadcast migration applied)

### CIRCLE-23 — Module: Notifications
- **Type:** Epic
- **Status:** Done
- **Stories touched in Batch 3:**
  - CIRCLE-65 through CIRCLE-68 — all Done

### CIRCLE-25 — Module: Placement
- **Type:** Epic
- **Status:** Done
- **Touched:** Listed in-scope in `ForgeRouter_SCOPE_AND_SAFETY_GATE.md`; no direct code/Jira change in this thread.

### CIRCLE-26 — Module: Privacy Center
- **Type:** Epic
- **Status:** Done
- **Touched:** Listed in-scope in `ForgeRouter_SCOPE_AND_SAFETY_GATE.md`; no direct code/Jira change in this thread.

### CIRCLE-27 — Module: Profile
- **Type:** Epic
- **Status:** Done
- **Feature key:** `profiles_enabled`
- **Description:** User profile, security, resume, public profile, profile completion, and approval workflow.
- **Stories:**
  - CIRCLE-81 — Profile: Frontend UI & Settings — Done
  - CIRCLE-82 — Profile: Backend APIs & Approval — Done
  - CIRCLE-83 — Profile: Database Schema & RLS — Done
  - CIRCLE-84 — Profile: Genie & Avatar Integrations — To Do
- **Deep-dive technical work in current thread (see section 3):**
  - security question RPC `search_path` fix
  - `SecurityQuestionForm` React Query v5 `mutateAsync` fix
  - V2 pilot seed `user_metadata` role/tenant_id
  - `seed-mentorship-e2e.js` degree/graduation defaults
  - profile E2E tests passing
  - Jira comment added to CIRCLE-27 with evidence

### CIRCLE-28 — Module: Support
- **Type:** Epic
- **Status:** Done
- **Touched:** Listed in-scope in `ForgeRouter_SCOPE_AND_SAFETY_GATE.md`; no direct code/Jira change in this thread.

### CIRCLE-209 — Module: Platform Gaps & Enterprise Capabilities
- **Type:** Epic
- **Status:** To Do
- **Touched:** Listed in-scope only; not actively worked in this thread.

---

## 3. CIRCLE-27 Profile — current-thread technical deep dive

### ForgeRouter Phase 1 agent tasks (from `.forgerouter/runs/2026-07-21-0538`)

| Agent | Focus | Report |
|-------|-------|--------|
| A1 `profile-visual-ux` | Visual regression, UI/UX, accessibility baseline for all Profile routes | `ForgeRouter_PROFILE_01_VISUAL_UX_AUDIT.md` |
| A2 `profile-frontend-code` | React/JSX audit, lint/build errors, route/permission checks, forms | `ForgeRouter_PROFILE_02_FRONTEND_CODE_AUDIT.md` |
| A3 `profile-backend-db` | DB schema, RLS, functions, indexes, data integrity for profile-related tables | `ForgeRouter_PROFILE_03_DB_RLS_AUDIT.md` |
| A4 `profile-e2e-seed` | Functional E2E tests + real seed data for Profile flows | `ForgeRouter_PROFILE_04_E2E_SEED_AUDIT.md` |
| A5 `profile-cross-module` | Cross-module smoke tests (Profile → Directory/Jobs/Companies) | `ForgeRouter_PROFILE_05_CROSS_MODULE_AUDIT.md` |

### P0 / P1 / P2 fixes applied (from `ForgeRouter_PROFILE_FIX_QUEUE.md`)

| ID | Issue | Fix | Status |
|----|-------|-----|--------|
| P0-1 | `is_admin_like(uuid)` not `SECURITY DEFINER` / `row_security=off` | Recreate with `SECURITY DEFINER SET row_security=off`; revoke/grants | done |
| P1-1 | `is_admin_or_super_admin_or_service()` not `SECURITY DEFINER` | Recreate with `SECURITY DEFINER SET row_security=off` | done |
| P1-2 | Duplicate FKs on `profile_approval_audit` and `profiles` | Drop redundant FK constraints | done |
| P1-3 | `profiles` CHECK constraints `NOT VALID` | Validate constraints | done |
| P1-4 | Duplicate indexes on `resume_profiles` / `mentor_availability` | Drop duplicate indexes | done |
| P1-5 | `/profile` renders two `h1` elements | Make user name single `h1`; downgrade page title | done |
| P2-1 | Redundant/overlapping CHECK constraints on `profiles` | Drop redundant checks | done |
| P2-2 | Redundant `profiles_id_idx` duplicates `profiles_pkey` | Drop redundant indexes | done |
| P2-3 | Profile tables missing `FORCE ROW LEVEL SECURITY` | `ALTER TABLE ... FORCE ROW LEVEL SECURITY` | done |
| P2-4 | `PublicCompanyProfile.js` filters jobs by `status='active'` vs `published'` | Align filter | done |
| P2-5 | `/profile/:id` and `/directory/:id` route dead code / canonical `AlumniProfile` | Pick canonical route; remove `UserProfilePage.js` | done |
| P2-6 | `ProfileResume.js` hardcoded storage URL; `ResumeProfileSettings.jsx` label/input `htmlFor`/`id` | Move regex to helper; add `id`/`htmlFor` | done |
| E-1 | Local E2E DB schema drift | `supabase db reset --local` | resolved in current thread |
| E-2 | Visual audit used remote preview credentials | Make visual audit self-seeding | done |
| E-3 | Public profile test expected `Profile Overview` text not rendered | Update selector to `About` heading | done |

### Current-thread E2E / seed fixes

| File | Change | Why |
|------|--------|-----|
| `supabase/main_schema.sql` | `set_my_security_question`/`verify_my_security_answer`/`verify_security_answer_for_reset` `SET search_path` includes `extensions` | `pgcrypto` functions resolve in SECURITY DEFINER context |
| `supabase/main_schema.sql` | `chk_alumni_graduation_year` allows students to use `expected_graduation_year` | Student profile inserts no longer violate CHECK |
| `apps/web/src/hooks/useSecurityQuestion.js` | Exposes `setSecurityQuestionAsync` (`mutateAsync`) | React Query v5 callback compatibility |
| `apps/web/src/components/Profile/SecurityQuestionForm.jsx` | `handleSubmit` uses `await setSecurityQuestionAsync` and collapses form on success | Reliable success/error UX |
| `scripts/seed-local-canonical-accounts.js` | V2 pilot accounts include `role`/`tenant_id` in `user_metadata` | Correct post-login redirects before profile loads |
| `scripts/seed-mentorship-e2e.js` | `ensureDegreePrograms()` and `ensureProfile()` degree/graduation defaults | Satisfies `chk_alumni_degree_program` / `chk_alumni_graduation_year` |
| `apps/web/tests/e2e/profile/profile-functional.spec.ts` | Security test uses exact locators; public profile test uses same-tenant `acmeStudent` | Test reliability / RLS correctness |
| `apps/web/tests/e2e/profile/profile-seed.ts` | `resetProfileTestData` clears security question; payload typed as `Record<string, any>` | Clean state between runs; lint fix |

### Verification (current thread)

| Check | Result |
|-------|--------|
| `supabase db reset --local` | pass |
| `npx playwright test tests/e2e/profile/` | 11 passed, 1 skipped, 0 failed |
| `npx playwright test tests/e2e/module-smoke-circle-27.spec.ts tests/e2e/v2-pilot-login.spec.ts tests/e2e/v2-pilot-pages-smoke.spec.ts` | 16 passed |
| `pnpm lint` | pass (0 errors, 40 pre-existing warnings) |
| `pnpm build` | pass |

### Commits

- `20f98432` — CIRCLE-27 Profile E2E fixes: security question flow, login redirects, and seed data
- `8fb2eb52` — Fix TypeScript lint error in `profile-seed.ts` payload typing

### Jira update

- Added completion comment to **CIRCLE-27** with evidence and commit refs.

---

## 4. CIRCLE-237 / CIRCLE-2 / CIRCLE-1 — Job Discovery sub-task

- **CIRCLE-1** Epic: Module: Jobs & Opportunities — Done
- **CIRCLE-2** Story: Jobs: Job Discovery & Search — Done
- **CIRCLE-237** Sub-task: WF-2 Discover and search jobs — Done

**Previous-thread fix (from `apps/reports/CIRCLE-237_job_discovery_workflow_report.md`):**
- `apps/web/src/components/Jobs/JobListingsPage.js` — added Saved Jobs quick link
- `apps/web/src/navigation/sidebarNav.js` — added Job Alerts to sidebar
- `apps/web/src/components/Jobs/JobAlerts.js` — removed `showError` from `useCallback` deps to stop infinite re-render
- `apps/web/tests/e2e/jobs-lifecycle.spec.ts` — added smoke coverage
- Verification: `pnpm build`, `pnpm lint`, `npx playwright test tests/e2e/jobs-lifecycle.spec.ts` (5 passed)
- Commit: `2cba770f`

---

## 5. Batch 3 module story closures (previous thread)

Covered by `apps/reports/BATCH3_E2E_JIRA_HANDOFF.md`.

| Module (Epic) | Stories transitioned to Done | Notes |
|---------------|------------------------------|-------|
| Admin Console (CIRCLE-14) | CIRCLE-31, CIRCLE-32 | Canonical seed `is_onboarded: true`; Batch 3 RLS fixes |
| Events (CIRCLE-18) | CIRCLE-45..CIRCLE-48 | — |
| Groups (CIRCLE-19) | CIRCLE-49..CIRCLE-52 | — |
| Mentorship (CIRCLE-20) | CIRCLE-53..CIRCLE-56 | — |
| Messaging (CIRCLE-21) | CIRCLE-57..CIRCLE-60 | — |
| News (CIRCLE-22) | CIRCLE-61..CIRCLE-64 | CIRCLE-64 closed from `Blocked` after broadcast migration |
| Notifications (CIRCLE-23) | CIRCLE-65..CIRCLE-68 | — |

**Also touched in Batch 3:**
- `scripts/seed-local-canonical-accounts.js` — set `is_onboarded: true`
- `supabase/migrations/20260721_000000_batch_3_rls_fixes.sql`
- `supabase/migrations/20260721_010000_circle64_news_broadcasts.sql`
- `supabase/migrations/20260721_010001_circle64_health_check_fixes.sql`
- `apps/web/tests/e2e/batch3-admin-console.spec.ts`
- `apps/web/tests/e2e/batch3-jobs-module.spec.ts`
- `apps/web/tests/e2e/jobs/education-matching.spec.ts`
- `apps/web/tests/e2e/module-smoke-circle-*.spec.ts` (CIRCLE-20, 22-23-24, 25, 26, 27, 28, 29, 30)
- `apps/web/tests/e2e/_lifecycle-helpers.ts`
- `apps/web/tests/e2e/v2-pilot-pages-smoke.spec.ts`

---

## 6. In-scope but not actively touched

These epics appeared in the approved `ForgeRouter_SCOPE_AND_SAFETY_GATE.md` but did not receive code or Jira changes in this thread:

- CIRCLE-25 — Module: Placement (Done)
- CIRCLE-26 — Module: Privacy Center (Done)
- CIRCLE-28 — Module: Support (Done)
- CIRCLE-209 — Module: Platform Gaps & Enterprise Capabilities (To Do)

---

## 7. Related artifacts / handoffs

- `apps/reports/CIRCLE-27_PROFILE_E2E_HANDOFF.md`
- `apps/reports/BATCH3_E2E_JIRA_HANDOFF.md`
- `apps/reports/CIRCLE-237_job_discovery_workflow_report.md`
- `.forgerouter/runs/2026-07-21-0538/ForgeRouter_AUTOPILOT_SESSION_LOG.md`
- `.forgerouter/runs/2026-07-21-0538/ForgeRouter_SCOPE_AND_SAFETY_GATE.md`
- `.forgerouter/runs/2026-07-21-0538/ForgeRouter_PROFILE_FIX_QUEUE.md`
- `.forgerouter/runs/2026-07-21-0538/ForgeRouter_PROFILE_TRIANGULATION.md`
- `RCA_JIRA_BOARD_NOT_UPDATED.md`
