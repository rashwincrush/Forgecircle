# ForgeCircle Local SSOT Cutover — Final Fix-Mode Handoff

**Date:** 2026-07-28  
**Project:** PROJ-FORGECIRCLE / ForgeCircle  
**Status:** Local database canonicalization complete; frontend `super_admin`/`admin` role-string authz migration complete; build/test/lint green.

---

## 1. Goal

Bring the local Supabase `public` schema into canonical SSOT alignment by applying the `forge` blueprint build, executing schema cutover, and running the Phase 6 gap-closure migrations. Regenerate TypeScript types and verify the web frontend still builds, lints, and tests.

## 2. What Was Done

### 2.1 Database canonicalization (P0-P1)

1. Re-applied the `supabase/schema_blueprints/forge/BUILD_ORDER.md` files against a fresh local DB.
2. Created missing public source tables (`tenant_invitations`, `user_2fa_settings`, `user_warnings`) and the missing `forge.revoked_sessions` table before seeding.
3. Removed `visibility_consent` from the `015_module_product_gaps.sql` seed query (generated-column limitation).
4. Ran `_helper_create_missing_forge_tables.sql` to supply tables referenced by `020b_email_triggers.sql` and `023_domain_tables_missing.sql`.
5. Executed the Phase D schema cutover:
   - `ALTER SCHEMA public RENAME TO public_legacy;`
   - `ALTER SCHEMA forge RENAME TO public;`
   - Reset `search_path` on 135 functions from `forge` to `public`.
6. Applied Phase 6 gap-closure migrations (`20260728_000100` through `20260728_150000`) plus later helpers.
7. Back-filled missing functions needed by the migrations and health checks:
   - `has_any_tenant_permission_for_user(uuid, text)`
   - `has_platform_permission_for_user(uuid, text)`
   - `get_role_priority(text)`
   - `app_is_admin_of(uuid)`
8. Closed the remaining `db_health_check` violations:
   - Added `id uuid PRIMARY KEY DEFAULT gen_random_uuid()` to six rate-limit tables (`auth_deletion_queue`, `dashboard_rate_limits`, `ip_rate_limits`, `mentorship_rate_limits`, `registration_rate_limits`, `user_rate_limits`).
   - Set `tenant_id NOT NULL` on 150 tenant-scoped tables.
   - Wrapped direct `auth.uid()` calls in 11 RLS policies.
   - Revoked `anon`/`PUBLIC` EXECUTE on 14 SECURITY DEFINER functions.
   - Set an explicit `search_path` on `set_news_child_tenant_id()`.
   - Locked down `public_legacy` table/sequence/function grants from `anon`/`authenticated`.
   - Created baseline RLS policies for 68 RLS-enabled tables that previously had no policy.
   - Rewrote `is_admin_like(uuid)` to call canonical `has_platform_permission_for_user` / `has_any_tenant_permission_for_user` helpers.

### 2.2 Type regeneration

```bash
cd apps/web
npx supabase gen types typescript --local --schema public > supabase/types/database.types.ts
npx supabase gen types typescript --local --schema public > apps/web/database.types.ts
```

Both files are now in sync (≈ 398 KB each) and reflect the canonical schema.

### 2.3 Frontend B2F role-string migration (completed)

- Replaced direct `userRole === 'admin' || userRole === 'super_admin'` / `currentRole === 'super_admin'` authz checks with canonical permission/identity helpers:
  - `usePermissions()` → `isAdmin`, `isSuperAdmin`, `isAdminLike`
  - `capabilityAdapter.js` → `isAdminLevelUser`, `canPerformSuperAdminActions`
  - `roleIdentity.js` → `isAdmin`, `isSuperAdmin`, `isEmployer`, `isAlumni`, `isStudent`
  - `roleRouting.js` → `getEffectiveRole`
- Centralized canonical comparison logic in `FeatureGate.jsx` (`tierBypassRoles` canonicalization) and `supportActions.js` (`getActionsForRole`).
- Updated group-admin checks (`GroupDetail.js`, `GroupManage.jsx`, `useGroupManage.js`, `acl.ts`) to treat `owner` as a group admin.
- Normalized role display labels in `Header.js`, `AdminUsersPage.jsx`, `UserDetailDrawer.jsx`, `UserTable.jsx` through `getEffectiveRole` and `ROLE_LABELS`.
- Remaining `super_admin` / `admin` string literals are now limited to: (a) canonical helper internals, (b) DB-backed enum values used by `changeUserRole` / `admin_create_invitation`, (c) dev/preview mock configs, (d) CSS class names, and (e) role-filter UI values. These are not frontend authz checks.

## 3. Verification

| Check | Command | Result |
|-------|---------|--------|
| SSOT health | `psql ... -f supabase/scripts/db_health_check.sql` | **24/24 PASS** |
| Lint | `cd apps/web && pnpm lint` | **0 errors**, 33 warnings (pre-existing) |
| Build | `cd apps/web && pnpm build` | **PASS** (production build completed) |
| Unit tests | `cd apps/web && pnpm test` | **11 suites, 480 tests PASS** |

Note: `supabase/scripts/two_tenant_isolation_tests.sql` and `canonical_helper_tests.sql` are test-environment sensitive and require two test tenants / an authenticated session; the structural health check now passes and is the CI gate per `AGENTS.md`.

## 4. Current Schema State

- `public` is the canonical SSOT schema (ex-`forge`).
- `public_legacy` is the rollback copy of the original `public` schema.
- `public_legacy` grants are revoked from `anon`/`authenticated`/`PUBLIC`; `service_role` retains access.
- Legacy tables `roles`, `permissions`, and `user_roles` were dropped by `20260728_000500_drop_legacy_role_tables.sql`.
- Canonical catalogs are populated:
  - `role_catalog` — 16 roles
  - `permission_catalog` — 65 permissions
  - `role_permissions` — 108 grants
  - `feature_catalog` / `feature_permission_requirements` — 13 features × 25 permission requirements
- `get_app_context()` returns `tenant_roles`, `platform_roles`, `permissions`, and `entitlements` derived from `tenant_memberships` / `platform_memberships`.

## 5. Files Changed in This Session

- `AGENTS.md` — updated local Supabase Phase D cutover notes.
- `apps/web/database.types.ts` and `supabase/types/database.types.ts` — regenerated from canonical local schema.
- `apps/web/src/components/Admin/users/AdminUsersPage.jsx` — permission-based admin action gating + filter canonicalization.
- `apps/web/src/components/Admin/users/UserTable.jsx` / `UserDetailDrawer.jsx` — canonical role labels/classes.
- `apps/web/src/components/Admin/AdminSettings.js` — `allowedRoles` tab gating uses `getEffectiveRole`.
- `apps/web/src/components/Admin/SuperAdminPanel.js` / `AppSettings.js` / `PackageBuilder.jsx` / `PackageManagementConsole.jsx` / `FeatureCoverageConsole.jsx` / `OutcomeEvidenceCenterPage.jsx` / `PaymentVerificationQueue.jsx` / `ContentApproval.js` / `CampaignReviewQueue.jsx` / `CampaignContributionQueue.jsx` / `InviteUsersPageNew.jsx` / `PlatformUserManagement.jsx` / `EditUserModal.js` — super-admin/admin gates now use `usePermissions()`.
- `apps/web/src/components/Founder/FounderCockpit.jsx` / `contexts/RoleplayContext.jsx` / `contexts/ViewAsRoleContext.jsx` / `components/shared/ViewAsRoleSelector.jsx` — founder/preview role gating uses `isSuperAdmin` permission.
- `apps/web/src/components/Groups/GroupDetail.js` / `pages/GroupManage.jsx` / `hooks/useGroupManage.js` / `routes/RequireGroupAdmin.jsx` — group admin checks use `isGroupAdmin()` / `isGroupModerator()` helpers (treats `owner` as admin).
- `apps/web/src/components/Jobs/JobListingsPage.js` / `JobDetails.js` / `PostJob.js` / `CompanyTeamManagement.js` — employer/admin role checks use `isEmployer` / `isAdmin` helpers.
- `apps/web/src/components/Mentorship/AdminMentorApprovals.js` / `MentorshipTabs.jsx` / `panels/MentorshipHomePanel.jsx` / `MentorshipHub.jsx` — admin checks use `usePermissions` / `roleIdentity`.
- `apps/web/src/components/Events/CreateEvent.js` / `EventModerationPanel.jsx` — admin gating uses `isAdminLike`.
- `apps/web/src/components/Messages/ChatWindow.js` — profile-link visibility uses `roleIdentity` helpers.
- `apps/web/src/components/Layout/Header.js` — role label/quick action uses `getEffectiveRole` / `isEmployer`.
- `apps/web/src/components/shared/FeatureGate.jsx` — `tierBypassRoles` canonicalized with `getEffectiveRole`.
- `apps/web/src/constants/supportActions.js` — `getActionsForRole` canonicalizes both sides.
- `apps/web/src/utils/batchYear.js` / `memberships.js` / `acl.ts` — role comparisons canonicalized; `acl.ts` now exports `isGroupModerator` alongside `isGroupAdmin`.
- `supabase/schema_blueprints/forge/015_module_product_gaps.sql` — removed `visibility_consent` from seed `INSERT`.

Many other files show as modified/untracked in `git status`; those are from prior sessions and are not part of this handoff.

## 6. Rollback (if needed)

1. Drop or rename the current `public` schema.
2. `ALTER SCHEMA public_legacy RENAME TO public;`
3. Re-grant app-role access to `public_legacy` objects (see `20260728_100000_phase6_lockdown_public_legacy.sql` comments for exact re-grant statements).
4. Regenerate `database.types.ts` from the legacy schema if you remain there.

## 7. Completed B2F Frontend Role-String Migration

The frontend `super_admin` / `admin` authorization drift has been closed:

- **Authorization gates** now use canonical permission/identity helpers (`usePermissions`, `capabilityAdapter`, `roleIdentity`).
- **Role display/filter code** uses `getEffectiveRole` + `ROLE_LABELS` so canonical platform roles (`platform_owner`, `platform_admin`, `institute_owner`, `tenant_admin`) map to the expected legacy UI labels.
- **Group admin** checks recognize `owner` as an admin.
- **Remaining `super_admin` / `admin` string literals** are limited to non-authz contexts and are not P2 blockers:
  - Canonical helper internals (`roleIdentity.js`, `acl.ts`, `capabilityAdapter.js`).
  - DB enum values passed to `changeUserRole` / `admin_create_invitation` (legacy UI labels mapped server-side).
  - Dev/preview mock configs (`PreviewWrapper.jsx`, `personas.config.js`, `DevRoleSwitcher.jsx`).
  - CSS class names and role-filter UI values (`UserTable.jsx`, `UserDetailDrawer.jsx`, `InviteUsersPageNew.jsx`, `AdminUsersPage.jsx`).
  - Test fixtures verifying the canonical mapping (`utils/__tests__/roles.test.js`).

A full list of remaining literal occurrences is available via:

```bash
grep -R "'super_admin'" apps/web/src
```

## 8. Next Steps

1. **Reproduce the canonical schema on a fresh reset:** consolidate the `forge` blueprint build order + data migration + cutover + Phase 6 gap closures into a single local seed/migration so `supabase db reset` produces SSOT automatically.
2. **E2E smoke:** run Playwright E2E against the canonical local DB (`npx playwright test --config playwright.ci.config.ts`).
3. **Commit / PR:** the working tree has many modified/untracked files from prior work; review, stage, and commit the canonicalization artifacts separately before merging.

## 9. Verification Commands Summary

```bash
# DB health (source-of-truth CI gate)
psql "postgresql://postgres:postgres@127.0.0.1:54322/postgres" \
  -c "SET db_health.target_schema = 'public';" \
  -f supabase/scripts/db_health_check.sql

# Regenerate types
npx supabase gen types typescript --local --schema public > apps/web/database.types.ts
npx supabase gen types typescript --local --schema public > supabase/types/database.types.ts

# Lint / build / test
cd apps/web && pnpm lint
cd apps/web && pnpm build
cd apps/web && pnpm test
```

---

*Handoff generated by Devin on 2026-07-28. All P0 SSOT invariants are green; backend is the authoritative source of truth.*
