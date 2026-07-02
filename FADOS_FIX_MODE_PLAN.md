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
| Apply migration `20260703_000000_fc_p0_1a_self_role_change_guard` | `forgecircle_supabase_readonly.apply_migration` | **Blocked — server is read-only** |
| Alternative write MCP | `leadops_supabase_admin_write` | Different project (jmzoadcvxvettpdcfttg); not ForgeCircle |

**DB migration is prepared but NOT applied.** It must be applied to the correct non-production ForgeCircle project via the appropriate write MCP or Supabase dashboard before the backend fix is live.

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

- The SQL migration is **not applied** yet. Until it is, a regular admin could still self-promote to super_admin via `safe_change_user_role`.
- The `forgecircle_supabase_readonly` MCP server is read-only; a write MCP server for the correct project is needed for future DB changes.
- `ProtectedRoute.test.js` has a pre-existing failure (`react-router/dom` module missing) unrelated to this stage.

## Verdict

**PASS with blocker.** All frontend code changes are implemented, tested, and lint-free. The backend migration is prepared and reviewed, but it cannot be applied because the available ForgeCircle MCP server is read-only. Once the migration is applied to the correct non-production project, the P0-7 risk is fully closed.

## Recommended next stage

1. **Immediate:** Apply `supabase/migrations/20260703_000000_fc_p0_1a_self_role_change_guard.sql` to the non-production ForgeCircle project via the correct write MCP.
2. **Then:** Run FC-P0-1B — broad feature-flag/tier enforcement across RPCs (after exact RPC mapping).

---

## Part 4 — ClaimSafety Checkpoint

**What is proven:**
- 38+ feature flags lack RPC enforcement (file inspection of `useFeatureFlag.js`, `usePayments.js`, and migrations).
- Registration and profile pages are large and complex (file inspection of `EnhancedRegister.js` and `Profile.js`).
- Admin bulk actions and placement eligibility preview are missing (file inspection).
- `profiles_privilege_guard_trigger` exists and is applied; it protects 34 privileged columns (DB query + file inspection).
- `mentorship_request_create` already enforces `approval_status='approved'`, `is_deleted=false`, `is_active=true` (DB query + file inspection).
- `safe_change_user_role` in the database currently allows self-promotion to `super_admin` (DB query). A migration is prepared to close this.
- Frontend self-role-change guard is implemented and tested in `changeUserRole.js` and `changeUserRole.test.js`.
- `AdminGate` only allows `admin`/`super_admin`; `placement_officer` routes are intentionally outside `AdminGate` (file inspection + test).
- Direct admin table queries (`AdminGroupsPage`, `ContentApproval`) are protected by RLS policies (file inspection).
- Directory RPC fallback is safe because the 3-arg function calls the 5-arg security-definer function (file inspection).

**What is assumed:**
- The `forgecircle_supabase_readonly` MCP project is the correct ForgeCircle project; a write-capable MCP for the same project exists but is not currently exposed.
- The 20260702 profile trigger correctly rejects all non-admin changes to privileged columns; live test with test data was blocked by read-only MCP.

**What is unknown:**
- Exact list of RPCs that need flag/tier checks (requires grep scan of all RPCs — reserved for FC-P0-1B).
- Whether the current test suite covers all role/state combinations.
- Which MCP server or dashboard should be used to apply the prepared migration to the correct non-production project.

**What is contradicted:**
- README claims 72% completion / production-ready core; audit shows several core payment/workflow/security gaps.

**What is not tested:**
- Live DB test of `profiles_privilege_guard_trigger` with a test user (blocked by read-only MCP).
- Live DB test of `safe_change_user_role` after migration (blocked by read-only MCP).
- E2E proof for role boundaries and feature flags is pending.

**What is blocked:**
- DB migration application is blocked until the correct write MCP/server is identified for the ForgeCircle project.
- Payment integration depends on external provider selection.
- Production deployment depends on separate approval.

**Allowed claim:**
- "FC-P0-1A closes the verified role/profile privilege, mentorship approval-status, self-role-change, and directory/admin boundary issues in the current non-production branch/environment — with the caveat that the backend self-role-change migration is prepared but not yet applied via MCP."

**Forbidden claim:**
- "Production ready," "fully secure," "all P0s closed without applying the migration," or "all feature flag/tier gaps are fixed."

**Next action:**
- Apply `supabase/migrations/20260703_000000_fc_p0_1a_self_role_change_guard.sql` to the correct non-production ForgeCircle project via the appropriate write MCP or Supabase dashboard.

**Gate tag:** **STAGE-EVIDENCE** — FC-P0-1A code complete; DB migration pending MCP.

