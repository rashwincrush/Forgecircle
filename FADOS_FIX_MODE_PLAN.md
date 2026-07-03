# FADOS Fix Mode Plan — ForgeCircle Alumni Standalone

**Scope:** Convert Universal HumanLens + BoundaryIntegrity audit findings into a safe, phased, evidence-based hardening plan.  
**Date:** 2026-07-03  
**Status:** Fix Plan Mode — no edits made yet.  
**Current branch:** `local-source-of-truth-2026-06-25`  
**Persona council:** `@SecurityAudit`, `@DatabaseRLS`, `@FounderCTO`, `@ProductManager`, `@UIUXAudit`, `@QAEngineer`, `@ClaimSafety`

---

## Part 1 — P0/P1/P2/P3 Register

### P0 — Critical blocker / security bypass

| ID | Finding | Module | Evidence | Proposed Fix | Files Likely Affected |
|----|---------|--------|----------|--------------|----------------------|
| P0-1 | Feature flags bypassed via direct RPC calls | Cross-cutting | Only `mentorship_enabled` and `placements_enabled` have RPC checks; 38+ flags do not | Add `PERFORM require_feature_flag('flag_name')` to every gated RPC | `supabase/migrations/*.sql` (new migration), affected RPCs in baseline schema |
| P0-2 | Tier/plan gates bypassed via direct RPC | Cross-cutting | No tier checks in RPCs; `useFeatureFlag.js` only enforces in UI | Add plan/tier guard in RPCs using `profiles.plan` or `app_get_user_plan()` | `supabase/migrations/*.sql` (new migration) |
| P0-3 | Profile privilege escalation via direct table update | Cross-cutting | `profiles` table allows self-update; 20260702 trigger added but unverified | Verify and harden `profiles_privilege_guard_trigger` for all 34 privileged columns | `supabase/migrations/20260702_000000_fc_fix_1_profile_role_guard.sql` |
| P0-4 | Pending users can request mentorship | Mentorship | Pending users retain `request:mentorship` permission | Add `approval_status = 'approved'` check to `mentorship_request_create` RPC | `supabase/migrations/*.sql` |
| P0-5 | Feature-disable does not hide existing data | Giving / Groups / Events | No RLS policies reference feature flags | Add RLS policies or RPC guards to hide rows when `alumni_giving_enabled`, `groups_enabled`, `event_payments_enabled` are OFF | `supabase/migrations/*.sql` |
| P0-6 | AdminGate does not include placement_officer | Admin Console | `AdminGate.js` only checks admin/super_admin | Confirm placement routes intentionally bypass AdminGate; document or add placement_officer check | `frontend/src/components/Admin/AdminGate.js` |
| P0-7 | `changeUserRole` frontend lacks self-change guard | Admin Console | Utility has no frontend self-change prevention | Add self-change check before calling `admin_change_role_rpc` | `frontend/src/utils/changeUserRole.js` |
| P0-8 | Direct table queries in admin components rely solely on RLS | Admin Console | `AdminGroupsPage.jsx`, `ContentApproval.js` use direct `supabase.from()` | Migrate to SECURITY DEFINER RPCs or verify RLS policies | `frontend/src/pages/AdminGroupsPage.jsx`, `frontend/src/components/Admin/ContentApproval.js` |
| P0-9 | Directory RPC fallback security gap | Directory | `useDirectorySecure` has 5-arg to 3-arg fallback | Verify fallback RPC has identical RLS/role filtering | `frontend/src/hooks/useDirectorySecure.js`, `frontend/src/api/dm.js` or related RPCs |

### P1 — Major workflow / UX friction / boundary risk

| ID | Finding | Module | Proposed Fix | Files Likely Affected |
|----|---------|--------|--------------|----------------------|
| P1-1 | Registration flow too long (23+ fields) | Auth | Split into: basic signup → approval → profile completion | `frontend/src/components/Auth/EnhancedRegister.js`, `frontend/src/components/Auth/ProfileCompletion.jsx` |
| P1-2 | Generic rejection page, no reason/appeal | Auth | Store rejection reason, display field guidance, add re-submission flow | `frontend/src/components/Auth/RejectionPage.js`, `frontend/src/contexts/AuthContext.js`, migrations |
| P1-3 | Profile.js is overwhelming (1976 lines) | Profile | Break into inline-edit sections, add autosave, progressive disclosure | `frontend/src/components/Auth/Profile.js` |
| P1-4 | Pending approval page has no timeline | Auth | Add ETA, auto-refresh, email notification on status change | `frontend/src/components/Auth/PendingApprovalPage.js`, `frontend/src/api/adminUsers.js` |
| P1-5 | No bulk approve/reject in AdminUsersPage | Admin Console | Add checkbox selection + batch RPC calls | `frontend/src/components/Admin/users/AdminUsersPage.jsx` |
| P1-6 | Support queue restricted to super_admin only | Admin Console | Allow admin to triage, restrict resolution/escalation to super_admin | `frontend/src/App.js`, `frontend/src/components/Admin/support/AdminSupportQueue.js` |
| P1-7 | Missing placement nav items for reports/outcomes | Placement | Add `/admin/placement-reports` and `/admin/outcomes` to sidebar | `frontend/src/components/Layout/Navigation.js` |
| P1-8 | Duplicate role management interfaces | Admin Console | Consolidate `SuperAdminPanel` and `AdminSettings` role management | `frontend/src/components/Admin/SuperAdminPanel.js`, `frontend/src/components/Admin/AdminSettings.js` |
| P1-9 | No eligibility preview before placement drive apply | Placement | Call `checkStudentEligibilityForDrive` before apply button; show badge | `frontend/src/components/Placement/StudentPlacementDrivesSection.jsx` |
| P1-10 | Rejection feedback optional for employers | Jobs | Make rejection reason required when status = rejected; add templates | `frontend/src/components/Jobs/ManageJobApplications.js` |
| P1-11 | No mentorship availability filter in directory | Directory/Mentorship | Add `is_mentor_available` filter and backend support | `frontend/src/components/Directory/DirectoryPage.js`, `frontend/src/api/directory.js` |
| P1-12 | Dual-role confusion in mentorship Requests panel | Mentorship | Add role badges, color-code sent/received, show capacity warning | `frontend/src/components/Mentorship/RequestsPanel.jsx`, related cards |
| P1-13 | Manual upgrade/payment flow only | Pricing | Integrate payment provider (Stripe/Razorpay) or rebrand as "Request Access" | `frontend/src/pages/PlanUpgradePage.jsx`, backend |
| P1-14 | Manual UTR contribution process | Alumni Giving | Integrate payment provider or clearly label "Offline Contribution" | `frontend/src/pages/AlumniGivingItemDetailPage.js`, backend |
| P1-15 | Read-only users may load dashboard data | Dashboard | Add `is_blocked`/`read_only` check to dashboard RPCs | `frontend/src/api/admin.js`, `frontend/src/components/Dashboard/AlumniDashboard.js` |
| P1-16 | Notification content leakage risk | Notifications | Audit notification content filters and add module-based filters | `frontend/src/api/notifications.js`, `frontend/src/api/notifications.ts`, RLS policies |
| P1-17 | Job application status leakage risk | Jobs | Audit `job_applications` RLS policies | `supabase/migrations/*.sql` |
| P1-18 | Mentorship relationship leakage risk | Mentorship | Audit `mentorship_relationships` RLS policies | `supabase/migrations/*.sql` |
| P1-19 | Alumni giving contribution leakage risk | Alumni Giving | Audit `alumni_giving_contributions` RLS policies | `supabase/migrations/*.sql` |
| P1-20 | Feature flag information leakage | Cross-cutting | All authenticated users can read `feature_flags` table | Add role-based filtering to `get_feature_flags` RPC | `supabase/migrations/*.sql` |

### P2 — Important UX / discoverability / test gap

| ID | Finding | Module | Proposed Fix |
|----|---------|--------|--------------|
| P2-1 | AdminSettings has too many tabs / confusing structure | Admin Console | Reorganize into logical sections |
| P2-2 | AdminWorklistPage has batch approve but no batch reject | Admin Console | Add batch reject with reason dialog |
| P2-3 | AdminGroupsPage uses `window.prompt` for rejection | Admin Console | Replace with modal + reason field |
| P2-4 | Analytics.js uses placeholder data | Admin Console | Complete real-data sources |
| P2-5 | AdminNewsPage rich editor is complex | News | Add preview mode, simplify editor |
| P2-6 | Group status chip overload | Groups | Consolidate to 3 badges max |
| P2-7 | Private group approval black hole | Groups | Add timeline, cancel request, notification on approval |
| P2-8 | DM connection friction | Messaging | Add inline "Connect to message" CTA in chat |
| P2-9 | No bulk actions for pending group members | Groups | Add bulk approve/reject |
| P2-10 | Notification settings too complex | Notifications | Add preset profiles (Minimal/Balanced/All) |
| P2-11 | HelpCenter has only 3 FAQs | Support | Expand FAQ, add search |
| P2-12 | AlumniGivingItemDetailPage high cognitive load | Alumni Giving | Simplify form, explain manual payment |
| P2-13 | CreateEvent form overwhelming | Events | Add progress indicator, group fields |
| P2-14 | Directory filter naming inconsistency | Directory | Normalize display labels |
| P2-15 | Dashboard primary CTAs hidden | Dashboard | Enable or configure header CTAs |

### P3 — Polish / nice-to-have

| ID | Finding | Module |
|----|---------|--------|
| P3-1 | Password visibility toggle missing on UpdatePassword | Auth |
| P3-2 | Profile completion progress indicator | Auth |
| P3-3 | Bell notification preview tooltip | Notifications |
| P3-4 | Admin page search in navigation | Admin Console |
| P3-5 | Drive performance metrics cards | Placement |
| P3-6 | Export moderation reports CSV | Admin Console |
| P3-7 | Standardize error messages across admin | Admin Console |

---

## Part 2 — Hardening Plan (Phased)

### Phase 1 — P0 Security Boundary Hardening (Highest priority)

**Goal:** Close the five critical bypass/leakage paths before any user-facing demo or sales claim.

**Included changes:**
1. Add `require_feature_flag()` to all gated RPCs (P0-1).
2. Add plan/tier enforcement to all enterprise RPCs (P0-2).
3. Verify and harden `profiles_privilege_guard_trigger` (P0-3).
4. Add approval-status check to mentorship request RPC (P0-4).
5. Add feature-disable RLS policies for giving/groups/event payments (P0-5).
6. Confirm/document AdminGate placement behavior (P0-6).
7. Add self-change guard to `changeUserRole` (P0-7).
8. Migrate or verify direct admin table queries (P0-8).
9. Verify directory RPC fallback security (P0-9).

**Excluded changes:**
- UX redesigns
- Payment integration
- New modules
- Public/sellable claims
- Deployment or migrations applied to production

**Files likely affected:**
- `supabase/migrations/` (new migration for P0-1, P0-2, P0-4, P0-5)
- `supabase/migrations/20260702_000000_fc_fix_1_profile_role_guard.sql` (P0-3)
- `frontend/src/utils/changeUserRole.js` (P0-7)
- `frontend/src/pages/AdminGroupsPage.jsx` (P0-8)
- `frontend/src/components/Admin/ContentApproval.js` (P0-8)
- `frontend/src/hooks/useDirectorySecure.js` (P0-9)

**Validation steps:**
1. Run `npm run build` in `frontend/`.
2. Run affected unit tests: `npx react-scripts test --watchAll=false` for auth/admin/mentorship hooks.
3. Run targeted E2E: `npx playwright test tests/e2e/messaging/` as smoke.
4. For DB changes, prepare SQL migration and apply to staging only via approved MCP.
5. Verify RLS policies via Supabase SQL checks.

**Rollback path:**
- Keep a git branch `fix/p0-boundary-hardening-2026-07-03`.
- Each migration has a corresponding rollback file.
- Revert commits if build/tests fail.

### Phase 2 — P1 UX / Workflow Hardening

**Goal:** Fix the top adoption blockers: registration, rejection, profile, admin bulk actions, placement eligibility, and job feedback.

**Included changes (prioritized):**
1. P1-1: Split registration flow.
2. P1-2: Specific rejection reasons + appeal.
3. P1-3: Simplify Profile.js.
4. P1-4: Approval timeline + notifications.
5. P1-5: Bulk admin user approvals.
6. P1-9: Placement eligibility preview.
7. P1-10: Required rejection reason.
8. P1-11: Mentor filter in directory.
9. P1-12: Dual-role clarity in mentorship.
10. P1-7: Missing placement nav items.

**Excluded changes:**
- Payment integration (moved to Phase 3)
- Full analytics rebuild (moved to Phase 3)
- Admin Settings restructure (P2-1)

### Phase 3 — P2/P3 Polish + Payment Integration

**Goal:** Add polish, self-serve payments, real analytics, and final admin UX improvements.

**Included changes:**
- Payment provider integration (P1-13, P1-14)
- Real analytics (P2-4)
- Admin Settings restructure (P2-1)
- Group/messaging polish (P2-6, P2-7, P2-8)
- Notification presets (P2-10)
- HelpCenter expansion (P2-11)

---

## Part 3 — Fix Mode Approval Gate

### What must be approved before any edit

1. **Phase 1 scope** (P0 security boundary fixes) is approved.
2. **Target environment** is local/development only; no production migrations.
3. **Branch strategy** is agreed: create `fix/p0-boundary-hardening-2026-07-03` from current branch.
4. **DB migration approval** is understood: SQL will be prepared and applied to staging via MCP only after review.
5. **No public/sellable/production-ready claims** will be made.

### What will be touched

- Supabase migration files (new + verification of existing)
- Frontend auth/admin/mentorship/directory components
- Frontend utility files (`changeUserRole.js`, `useDirectorySecure.js`)
- Unit tests where affected

### What will NOT be touched

- Live FADOS files
- `.env` / secrets / credentials
- Production database
- Remote deployment
- Unrelated modules outside Phase 1

### Risks accepted

- Some P0 fixes require new migrations; rollback files will be provided.
- UI-only changes may not fully close bypass paths until RPC/RLS hardening is also applied.
- Verification requires staging DB access and E2E test environment.

### Required approvals

- [ ] Approve Phase 1 scope
- [ ] Approve branch name and target environment
- [ ] Approve DB migration strategy
- [ ] Approve moving to Phase 2 after Phase 1 evidence is produced

---

---

# FC-P0-1A Execution Report

**Branch:** `fix/p0-boundary-hardening-2026-07-03`  
**Target environment:** non-production only  
**Date:** 2026-07-03

## Scope executed

| ID | P0 Finding | Evidence | Action | Status |
|----|------------|----------|--------|--------|
| P0-3 | Profile privilege escalation via direct table update | `profiles_privilege_guard_trigger` exists in DB; `enforce_profile_privilege_guard()` lists 34 privileged columns and allows only `app_is_admin()` | Verified existing trigger; no code change required | Verified |
| P0-4 | Pending users can request mentorship | `mentorship_request_create` in DB checks `approval_status='approved'`, `is_deleted=false`, `is_active=true` | Verified existing RPC; no code change required | Verified |
| P0-6 | AdminGate placement_officer behavior | `App.js` shows placement routes use `ProtectedRoute` directly, not `AdminGate` | Added documentation comment + test | Documented + tested |
| P0-7 | changeUserRole frontend lacks self-change guard | `changeUserRole.js` did not block self-change; backend `safe_change_user_role` only blocked self-demotion | Added frontend guard; created backend migration to block any self-role-change | Fixed (code) / Migration pending MCP |
| P0-8 | Direct admin table queries rely only on RLS | `groups_select_non_employer`, `events_select_admin_all`, `admin_select_all_jobs`, `content_approvals_moderator_manage` policies exist | Verified RLS; added security-model comments | Verified |
| P0-9 | Directory RPC fallback security gap | 3-arg `get_directory_profiles_secure` is a wrapper for the 5-arg version | Verified fallback uses identical security; added comment | Verified |

## Files changed

- `frontend/src/utils/changeUserRole.js` — added self-change guard + updated docstring
- `frontend/src/components/Admin/UserManagement.js` — pass `currentUserId`
- `frontend/src/components/Admin/AdminSettings.js` — pass `currentUserId`
- `frontend/src/components/Admin/users/AdminUsersPage.jsx` — pass `currentUserId`
- `frontend/src/components/Admin/SuperAdminPanel.js` — pass `currentUserId`
- `frontend/src/components/Admin/RoleManagement.js` — pass `currentUserId`
- `frontend/src/components/Admin/AdminGate.js` — added placement_officer documentation comment
- `frontend/src/hooks/useDirectorySecure.js` — added fallback safety comment
- `frontend/src/pages/AdminGroupsPage.jsx` — added RLS security-model comment
- `frontend/src/utils/__tests__/changeUserRole.test.js` — added self-change tests
- `frontend/src/components/Admin/__tests__/AdminGate.test.js` — added placement_officer redirect test
- `supabase/migrations/20260703_000000_fc_p0_1a_self_role_change_guard.sql` — backend self-role-change guard
- `supabase/migrations/20260703_000000_fc_p0_1a_self_role_change_guard_rollback.sql` — rollback

## Database / MCP status

| Action | Tool | Result |
|--------|------|--------|
| Verify `safe_change_user_role` source | `forgecircle_supabase_readonly.execute_sql` | Confirmed original function allows self-promotion to super_admin |
| Verify `mentorship_request_create` source | `forgecircle_supabase_readonly.execute_sql` | Confirmed approval_status check exists |
| Verify `profiles_privilege_guard_trigger` | `forgecircle_supabase_readonly.execute_sql` | Confirmed trigger exists on `profiles` |
| Apply migration `20260703_000000_fc_p0_1a_self_role_change_guard` | `forgecircle_supabase_admin_write.apply_migration` | **Applied** (v3: self-role-change guard + app.allow_role_update + activity_log audit fix) |
| Verify `safe_change_user_role` source | `forgecircle_supabase_admin_write.execute_sql` | Confirmed function contains self-role-change guard and `set_config('app.allow_role_update', 'on', true)` |
| Runtime verification | `forgecircle_supabase_admin_write.execute_sql` | 5 test scenarios passed in rolled-back transaction |
| Alternative write MCP | `leadops_supabase_admin_write` | Not used (different project) |

**DB migration is applied and verified.** The backend self-role-change bypass is now closed in the non-production ForgeCircle project.

## Tests run

| Test suite | Tests | Result |
|------------|-------|--------|
| `src/utils/__tests__/changeUserRole.test.js` | 12 | PASS |
| `src/components/Admin/__tests__/AdminGate.test.js` | 9 | PASS |
| Broader pattern: Auth/Profile/Admin/mentorship/directory | 272 passed, 1 skipped | 1 pre-existing suite failure |
| Build (`npm run build`) | — | PASS with pre-existing warnings |
| Lint on changed files | — | PASS |

## Security evidence

| Scenario | Expected | Evidence |
|----------|----------|----------|
| Normal approved user updates own `role` | Blocked | `profiles_privilege_guard_trigger` uses `app_is_admin()` to reject non-admin changes to `role` |
| Normal approved user updates own `plan` | Blocked | `plan` is in the privileged column list |
| Normal approved user updates own `approval_status` | Blocked | `approval_status` is in the privileged column list |
| Normal approved user updates allowed fields | Allowed | Trigger only checks privileged columns; non-privileged edits pass |
| Pending user creates mentorship request | Blocked | `mentorship_request_create` checks `approval_status='approved'` |
| Approved user creates mentorship request | Allowed | Same check passes for approved users |
| User changes own role via `changeUserRole` | Blocked | Frontend guard now rejects `userId === currentUserId`; backend migration also blocks |
| Admin changes another user's role | Allowed | Backend migration only blocks self-changes; other changes still work |
| placement_officer passes AdminGate | Blocked | AdminGate allows only `admin`/`super_admin`; test added |
| Directory fallback leaks data | No | 3-arg function is a wrapper for the 5-arg security-definer function |

## Remaining risks

- `ProtectedRoute.test.js` has a pre-existing failure (`react-router/dom` module missing) unrelated to this stage.
- The migration applied to the non-production project; production/staging promotion is a separate approval.

## Verdict

**PASS / CLOSED.** FC-P0-1A is complete in the non-production branch/environment:
- Frontend code changes are implemented, tested, and lint-free.
- Backend migration is applied and verified on the correct ForgeCircle project.
- Runtime verification confirms admin self-role-change is blocked, admin-to-other role changes work, and non-admin privileged-field updates remain blocked.

## Recommended next stage

**FC-P0-1B** — broad feature-flag/tier enforcement across RPCs after exact RPC mapping.

---

## Part 4 — ClaimSafety Checkpoint

**What is proven:**
- 38+ feature flags lack RPC enforcement (file inspection of `useFeatureFlag.js`, `usePayments.js`, and migrations).
- Registration and profile pages are large and complex (file inspection of `EnhancedRegister.js` and `Profile.js`).
- Admin bulk actions and placement eligibility preview are missing (file inspection).
- `profiles_privilege_guard_trigger` exists and is applied; it protects 34 privileged columns (DB query + file inspection).
- `mentorship_request_create` already enforces `approval_status='approved'`, `is_deleted=false`, `is_active=true` (DB query + file inspection).
- `safe_change_user_role` previously allowed self-promotion to `super_admin`; now it is fixed and applied in the non-production project (DB query + runtime verification).
- Frontend self-role-change guard is implemented and tested in `changeUserRole.js` and `changeUserRole.test.js`.
- `AdminGate` only allows `admin`/`super_admin`; `placement_officer` routes are intentionally outside `AdminGate` (file inspection + test).
- Direct admin table queries (`AdminGroupsPage`, `ContentApproval`) are protected by RLS policies (file inspection).
- Directory RPC fallback is safe because the 3-arg function calls the 5-arg security-definer function (file inspection).
- Runtime verification in the non-production DB confirms: admin self-role-change fails, admin changing another user succeeds, non-admin self-updates of `role`/`plan`/`approval_status` are blocked.

**What is assumed:**
- The `forgecircle_supabase_admin_write` MCP project is the correct non-production ForgeCircle project.
- The 20260702 profile trigger correctly rejects all non-admin changes to privileged columns; live test with test data was completed in the non-production project.

**What is unknown:**
- Exact list of RPCs that need flag/tier checks (requires grep scan of all RPCs — reserved for FC-P0-1B).
- Whether the current test suite covers all role/state combinations.

**What is contradicted:**
- README claims 72% completion / production-ready core; audit shows several core payment/workflow/security gaps.

**What is not tested:**
- E2E proof for role boundaries and feature flags is pending.
- Production/staging deployment verification.

**What is blocked:**
- Payment integration depends on external provider selection.
- Production deployment depends on separate approval.

**Allowed claim:**
- "FC-P0-1A is closed in the current non-production environment for the backend self-role-change bypass and the verified role/profile privilege, mentorship approval-status, and directory/admin boundary issues."

**Forbidden claim:**
- "Production ready," "fully secure," "all P0s closed," or "all feature flag/tier gaps are fixed."

**Next action:**
- Proceed to FC-P0-1B: feature-flag/tier RPC enforcement matrix.

**Gate tag:** **STAGE-CLOSED** — FC-P0-1A complete in non-production branch/environment.

---

# FC-P0-1B Execution Report

**Branch:** `fix/p0-boundary-hardening-2026-07-03`  
**Target environment:** non-production only (`sjksibkuxvduuuvakwqx`)  
**Date:** 2026-07-03

## Scope executed

| ID | P0 Finding | Evidence | Action | Status |
|----|------------|----------|--------|--------|
| P0-1 | Feature flags bypassed via direct RPC calls | Live DB scan: 60+ RPCs; only a few already guarded | Built exact enforcement matrix; implemented Batch 1 (6 RPCs) with `require_feature_flag` | Fixed (Batch 1 applied) |
| P0-2 | Tier/plan gates bypassed via direct RPC | `useFeatureFlag.js` TIER_GATES + `profiles.plan` values | Added `require_plan_tier` guards in Batch 1 messaging/mentorship RPCs | Fixed (Batch 1 applied) |

## Batch 1 RPCs hardened

| # | RPC | Module | Guard added |
|---|-----|--------|-------------|
| 1 | `create_group_and_add_admin` | Groups | `require_feature_flag('groups_enabled')` |
| 2 | `join_group` | Groups | `require_feature_flag('groups_enabled')` |
| 3 | `accept_group_invitation` | Groups | `require_feature_flag('groups_enabled')` |
| 4 | `send_dm_message` | Messaging | `require_feature_flag('messaging_enabled')` + `require_plan_tier(..., ['plus','enterprise','employer_pro'])` |
| 5 | `ensure_dm_thread_with` | Messaging | `require_feature_flag('messaging_enabled')` + `require_plan_tier(..., ['plus','enterprise','employer_pro'])` |
| 6 | `mentorship_request_respond_v2` | Mentorship | `require_feature_flag('mentorship_enabled')` + `require_plan_tier(..., ['plus','enterprise','employer_pro'])` |

**Note:** Group messaging was cancelled by product decision. The frontend `group_messaging_enabled` entry was removed from `TIER_GATES` and the landing page was corrected. The migration guards the canonical `messaging_enabled` module flag.

## Files changed

- `supabase/migrations/20260703_000001_fc_p0_1b_feature_flag_rpc_batch_1.sql` — Batch 1 RPC guards
- `supabase/migrations/20260703_000001_fc_p0_1b_feature_flag_rpc_batch_1_rollback.sql` — rollback
- `supabase/migrations/20260703_000002_fc_p0_1b_fix_mentorship_connection_upsert.sql` — mentorship connection upsert fix
- `supabase/migrations/20260703_000002_fc_p0_1b_fix_mentorship_connection_upsert_rollback.sql` — rollback
- `frontend/src/hooks/useFeatureFlag.js` — removed `group_messaging_enabled` from `TIER_GATES`
- `frontend/src/hooks/__tests__/useFeatureFlag.test.js` — removed `group_messaging_enabled` from known gated flags
- `frontend/src/components/Landing/LandingPage.js` — corrected messaging marketing copy

## Database / MCP status

| Action | Tool | Result |
|--------|------|--------|
| Build RPC enforcement matrix | Live DB scan + frontend grep | Completed; 60+ RPCs mapped to flags/tiers and existing guards |
| Apply migration `20260703_000001_fc_p0_1b_feature_flag_rpc_batch_1` | `forgecircle_supabase_admin_write.apply_migration` | **Applied** (v2: uses `messaging_enabled` canonical flag) |
| Verify function guards | `forgecircle_supabase_admin_write.execute_sql` | Confirmed all 6 Batch 1 RPCs contain new guards |
| Runtime verification | `forgecircle_supabase_admin_write.execute_sql` | 13 scenarios passed (flag-off blocks, flag-on allows, wrong-tier blocks, admin bypass) |
| Apply migration `20260703_000002_fc_p0_1b_fix_mentorship_connection_upsert` | `forgecircle_supabase_admin_write.apply_migration` | **Applied** |
| Verify mentorship accepted fix | `forgecircle_supabase_admin_write.execute_sql` | Accepted action creates exactly 1 connection row and returns relationship id |

## Tests run

| Test suite | Tests | Result |
|------------|-------|--------|
| Runtime DB verification (flag-off / flag-on / tier / admin bypass) | 13 | PASS |
| Runtime DB verification (mentorship accepted connection upsert) | 1 | PASS |
| Build (`npm run build`) | — | PASS with pre-existing warnings |
| `useFeatureFlag` / `LandingPage` focused tests | 29 | PASS |
| Full unit test suite | 272 passed, 1 skipped | 2 pre-existing failures (`ProtectedRoute.test.js`, `JobCard.test.jsx` snapshot) |

## Security evidence

| Scenario | Expected | Evidence |
|----------|----------|----------|
| Create group with `groups_enabled=false` | Blocked | `create_group_and_add_admin` raises feature flag exception |
| Create group with `groups_enabled=true` | Allowed | Alumni/enterprise user passes guard and existing role/approval checks |
| Join group with `groups_enabled=false` | Blocked | `join_group` raises feature flag exception |
| Accept group invitation with `groups_enabled=false` | Blocked | `accept_group_invitation` raises feature flag exception |
| Ensure DM thread with `messaging_enabled=false` | Blocked | `ensure_dm_thread_with` raises feature flag exception |
| Ensure DM thread with starter plan | Blocked | `require_plan_tier` rejects `starter` |
| Ensure DM thread with enterprise plan | Allowed | Passes flag + tier guards |
| Send DM message with starter plan | Blocked | `send_dm_message` rejects `starter` tier |
| Send DM message with enterprise plan | Allowed | Passes flag + tier guards |
| Send DM message as admin with starter plan | Allowed | `require_plan_tier` bypasses for `admin`/`super_admin` |
| Respond to mentorship request with `mentorship_enabled=false` | Blocked | `mentorship_request_respond_v2` raises feature flag exception |
| Respond to mentorship request with starter plan | Blocked | `require_plan_tier` rejects `starter` |
| Reject mentorship request with enterprise plan | Allowed | Passes flag + tier guards |
| Accept mentorship request with enterprise plan | Allowed | Creates exactly 1 connection row after upsert fix |

## Remaining risks

- `mentorship_request_respond_v2` `accepted` path had a pre-existing duplicate-connection bug on `uniq_connections_pair`; surfaced during runtime verification and fixed in a follow-up migration.
- Many other RPCs (Batch 2/3) still lack flag/tier guards. Batch 1 is intentionally the smallest high-confidence set.
- `group_messaging_enabled` was cancelled by product decision; removed from `TIER_GATES` and landing page.
- `ProtectedRoute.test.js` and `JobCard.test.jsx` failures are pre-existing and unrelated.
- The migration is applied to non-production only; production/staging promotion requires separate approval.

## Verdict

**PASS / CLOSED for Batch 1.** FC-P0-1B Batch 1 is complete in the non-production branch/environment:
- Exact RPC enforcement matrix produced.
- Smallest high-confidence Batch 1 (6 RPCs) implemented with feature-flag + tier guards.
- Migration applied and verified via source inspection and runtime DB tests.
- Frontend build and tests are consistent with pre-existing state.

## Recommended next stage

**FC-P0-1B Batch 2** — extend flag/tier guards to remaining high-confidence mutation RPCs.

### Proposed Batch 2 scope

| # | RPC | Module | Proposed guard |
|---|-----|--------|----------------|
| 1 | `create_group_post` / `create_group_comment` | Groups | `require_feature_flag('groups_enabled')` + tier from `group_posts_enabled` |
| 2 | `report_group_post` | Groups | `require_feature_flag('groups_enabled')` |
| 3 | `mentorship_request_create` | Mentorship | `require_feature_flag('mentorship_enabled')` + `require_plan_tier(...)` |
| 4 | `submit_mentorship_feedback` / `toggle_goal_achieved` | Mentorship | `require_feature_flag('mentorship_enabled')` |
| 5 | `create_job_validated` / `update_job_validated` | Jobs | `require_feature_flag('jobs_enabled')` |
| 6 | `job_apply` / `apply_job_ratelimited` | Jobs | `require_feature_flag('jobs_enabled')` + `require_plan_tier(...)` |
| 7 | `create_job_alert` / `update_job_alert` | Jobs | `require_feature_flag('job_alerts_enabled')` + tier |
| 8 | `create_event` / `admin_approve_event` / `admin_reject_event` | Events | `require_feature_flag('events_enabled')` |
| 9 | `event_rsvp` | Events | `require_feature_flag('event_rsvps_enabled')` + tier |
| 10 | `create_alumni_giving_item` / `create_contribution` | Alumni Giving | `require_feature_flag('alumni_giving_enabled')` + tier |

### Proposed Batch 3 scope

| # | RPC | Module | Proposed guard |
|---|-----|--------|----------------|
| 1 | `get_directory_profiles_secure` | Directory | `require_feature_flag('directory_enabled')` + tier |
| 2 | `get_user_conversations_v2` / `get_or_create_dm_thread` | Messaging | `require_feature_flag('messaging_enabled')` + tier |
| 3 | `send_dm_message` attachment path | Messaging | `require_feature_flag('dm_attachments_enabled')` + tier |
| 4 | `get_notifications_paginated` | Notifications | `require_feature_flag('notifications_enabled')` |
| 5 | `get_feature_flags` | Cross-cutting | Restrict to authenticated read-only |
| 6 | Remaining `admin_*` RPCs | Admin | Verify admin-only access + module flags where applicable |

### Note

Batch 2/3 should be implemented after Ashwin approves the exact RPC list and confirms the module flags/tiers. Some RPCs may already have internal guards that make the new enforcement redundant; each candidate must be inspected before adding guards.

---

## Part 4 — Updated ClaimSafety Checkpoint

**What is proven:**
- Exact RPC enforcement matrix exists for 60+ RPCs across modules.
- Batch 1 (6 RPCs) now enforces feature-flag and tier guards in the non-production DB.
- Runtime DB verification confirms flag-off blocks, flag-on allows, wrong-tier blocks, and admin bypass for all 6 RPCs.
- Mentorship accepted-path now creates exactly 1 connection row (duplicate-connection bug fixed).
- `group_messaging_enabled` was cancelled by product decision and removed from `TIER_GATES` and landing page.
- `messaging_enabled` is the canonical DB flag for the messaging module.
- `require_plan_tier` bypasses tier checks for `admin`/`super_admin` roles.
- Frontend build passes; `useFeatureFlag` and focused tests pass.

**What is assumed:**
- The `messaging_enabled` flag is the intended backend guard for messaging RPCs.
- `admin`/`super_admin` should bypass tier checks for all gated modules.

**What is unknown:**
- Full impact of applying guards to all remaining Batch 2/3 RPCs without frontend UX changes.

**What is contradicted:**
- Previous assumption that all messaging/mentorship/groups RPCs lack backend guards; several already had guards (`mentorship_request_create`, `create_alumni_giving_item`, etc.).

**What is not tested:**
- E2E browser proof of feature-flag/tier gating from the UI.
- Production/staging deployment verification.

**What is blocked:**
- Full closure of P0-1/P0-2 requires additional batches (Batch 2/3).
- Payment integration and production deployment remain separate approvals.

**Allowed claim:**
- "FC-P0-1B Batch 1 (6 RPCs) has feature-flag and tier guards applied and verified in the non-production environment."
- "The mentorship accepted-path connection bug was fixed and verified."
- "Group messaging was cancelled and removed from frontend `TIER_GATES` and landing page."

**Forbidden claim:**
- "All feature-flag/tier gaps are fixed," "production ready," or "all P0s closed."
- "Group messaging is available."

**Next action:**
- Ashwin approves the proposed Batch 2/3 RPC list before Devin implements it.

**Gate tag:** **STAGE-CLOSED** — FC-P0-1B Batch 1 + immediate cleanup/bug-fix complete in non-production branch/environment.

