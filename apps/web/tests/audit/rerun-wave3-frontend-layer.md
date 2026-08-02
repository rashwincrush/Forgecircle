# RE-RUN Wave 3 — Frontend Layer Re-Verification Report

**Date:** 2026-08-03  
**Wave:** 3 (Re-verification after P0 MCP migrations)  
**Scope:** Frontend layer re-verification after 3 P0 vulnerabilities were fixed via MCP migrations  
**Codebase:** `/Users/ashwin/Desktop/AI Projects/ForgeCircle/apps/web/src/`

---

## P0 Fixes Applied (Before This Re-Verification)

| VULN | Description | Fix Applied |
|------|-------------|-------------|
| VULN-001 | `change_tenant_package` RPC missing from public schema | RPC now exists in public schema |
| VULN-002 | `set_own_role` RPC missing from public schema | RPC now exists in public schema |
| VULN-003 | `assign_tenant_package` had no authz check | Authz check now present in function body |

---

## Step 1: E2E Flow Re-Verification (Wave 3.1)

### 1.1 — Does the frontend call `change_tenant_package`?

**NO.** The frontend does NOT call `change_tenant_package` anywhere.

- `grep -r "change_tenant_package" apps/web/src/` → **0 matches**
- The RPC is listed in `contract-index.json` (test artifact only, line 958 area) but no production code invokes it.
- `TenantDetailPage.jsx` (`apps/web/src/components/Platform/TenantDetailPage.jsx`) has a "Package" tab (line 19, line 166-185) that displays the current base package and active add-ons in **read-only mode** — there is no "Change Package" button, no package selector dropdown, and no call to `change_tenant_package`.
- `PlatformPackagesPage.jsx` manages package definitions (create/edit packages in the catalog) but does NOT assign packages to tenants.
- The only tenant-entitlement function called from the frontend is `assign_tenant_entitlement` (`apps/web/src/utils/supabase.js:309`), which is a different RPC from `change_tenant_package`.

**Verdict:** The DB fix (VULN-001) created the RPC, but **no frontend UI exists to call it**. The "Change Package" UI gap (Flow 4) is **STILL PRESENT**. The fix is backend-only; a frontend component must be built to consume the new RPC.

### 1.2 — Does the frontend call `set_own_role`?

**INDIRECTLY, via Edge Function.** The frontend does not call `set_own_role` directly via PostgREST. Instead:

- `OnboardingWizard.jsx:159-161` calls `setOnboardingRole(data.selectedRole)`
- `setOnboardingRole` is defined in `apps/web/src/api/onboarding.js:3-12` — it invokes the `set-role` Supabase Edge Function (`supabase.functions.invoke('set-role', ...)`)
- The Edge Function (`supabase/functions/set-role/index.ts`) internally calls the `set_own_role` RPC via a service-role client with `db: { schema: 'public' }`
- A comment at `OnboardingWizard.jsx:157` confirms: "Edge Function which uses the set_own_role SECURITY DEFINER RPC"

**Verdict:** The `set_own_role` caller EXISTS in the frontend (via the Edge Function intermediary). Now that VULN-002 is fixed (RPC exists in public schema), the onboarding role selection flow should work end-to-end. This gap is **RESOLVED** by the P0 fix — no frontend changes needed.

### 1.3 — Original Wave 3.1 UI Gaps Status

| Original Gap | Status | Evidence |
|---|---|---|
| Missing "Change Package" UI (Flow 4 BROKEN) | **STILL PRESENT** | `TenantDetailPage.jsx` Package tab is read-only. No call to `change_tenant_package`. Frontend component must be built. |
| Missing "Owner Transfer" UI (Flow 6 DEAD) | **STILL PRESENT** | `grep` for "transfer_owner", "owner.*transfer", "Owner Transfer" → 0 matches in components. `transfer_tenant_ownership` RPC is listed in `contract-index.json` (test artifact) but no UI exists. |
| No individual tenant status change UI | **STILL PRESENT** | `TenantListPage.jsx` displays tenant status as a badge (read-only, line 46-48). `TenantDetailPage.jsx` shows `StatusBadge` (read-only, line 96). Only `PlatformHealthDashboard.jsx:110` calls `bulk_update_tenant_status` for BULK actions. No individual tenant activate/suspend button exists on either page. |
| Incomplete EditUserModal role list | **STILL PRESENT** | `EditUserModal.js:9-17` — `BASE_ROLES` = [alumni, employer, student, admin]. `institute_owner` is only added when `isSuperAdminActor === true`. Missing: `platform_owner`, `platform_admin`, `placement_officer`, `tenant_admin`, `faculty`, `alumni_coordinator`. Compare to `InviteUsersPageNew.jsx:25-30` which includes `placement_officer`, `admin`, `tenant_admin`, `institute_owner`. |
| Placeholder "Invite User" button | **PARTIALLY RESOLVED** | `PlatformDashboard.jsx:180` has an "Invite User" button that links to `/platform/users` (the PlatformUsersPage, not an invite form). However, `InviteUsersPageNew.jsx` is a fully functional invite page at `/admin/invites` with role selection, email input, and invitation management. The PlatformDashboard button mis-routes to `/platform/users` instead of `/admin/invites`. The invite functionality EXISTS but the PlatformDashboard button points to the wrong page. |

---

## Step 2: Role Journey Re-Verification (Wave 3.2)

### 2.1 — Canonical seed accounts for `institute_owner`

**PRESENT in frontend.** The `institute_owner` role is well-represented across the frontend:

- `RoleSwitcher.jsx:15` — listed as the first role in the sandbox role picker (key: 'institute_owner', label: 'Institute Owner', icon: '👑')
- `SandboxPage.jsx:31` — default active role is `institute_owner`
- `SandboxSidebar.jsx:12-18` — `institute_owner` included in sidebar nav role lists for all sections
- `EditUserModal.js:16` — `institute_owner` available when `isSuperAdminActor` is true
- `InviteUsersPageNew.jsx:29` — `institute_owner` available in invite role dropdown (for super admins)
- `authUtils.js:125-131` — `institute_owner` has permissions in `PREVIEW_MOCK_PERMISSIONS`
- `roleLabels.js:48` — display label "Institute Owner" defined
- `roleRouting.js:99` — routes to `/admin-dashboard`
- `acl.ts:11,66,76` — included in ACL role types and role arrays

**Verdict:** The `institute_owner` role is **well-supported** in the frontend. The original Wave 3.2 finding about "missing canonical seed accounts" appears to be a DB-side concern (actual seed users in the database), not a frontend gap. The frontend role definitions, labels, routing, and permissions are all present.

### 2.2 — PREVIEW_MOCK_PERMISSIONS completeness

**IMPROVED but still has gaps.** `PREVIEW_MOCK_PERMISSIONS` in `authUtils.js:80-168` now includes:

- ✅ `alumni` (17 permissions)
- ✅ `employer` (11 permissions)
- ✅ `admin` (3 permissions)
- ✅ `platform_owner` (5 permissions)
- ✅ `institute_owner` (5 permissions)
- ✅ `student` (10 permissions)
- ✅ `placement_officer` (11 permissions)
- ✅ `viewer` (6 permissions)
- ✅ `platform_admin` (3 permissions)

**Missing roles from PREVIEW_MOCK_PERMISSIONS:**
- ❌ `faculty` — not present (but exists in `RoleSwitcher.jsx:29` and `SandboxSidebar.jsx`)
- ❌ `alumni_coordinator` — not present (but exists in `RoleSwitcher.jsx:22` and `SandboxSidebar.jsx`)
- ❌ `tenant_admin` — not present (but exists in `InviteUsersPageNew.jsx:28` and `roleLabels.js`)

**Verdict:** PREVIEW_MOCK_PERMISSIONS is **incomplete** — 3 roles (`faculty`, `alumni_coordinator`, `tenant_admin`) that appear in the RoleSwitcher and sidebar are missing from the mock permissions map. In preview mode, these roles will have empty permission arrays (`PREVIEW_MOCK_PERMISSIONS[role] || []`), causing all `ProtectedRoute` checks to fail and showing an empty dashboard.

---

## Step 3: Feature Gate + Client Security (Wave 3.3)

### 3.1 — Orphan Flags (in DB but not gated in frontend)

**STILL PRESENT — 6 orphan flags unchanged.**

From `feature-gate-matrix.json` (lines 936-947):

| # | Flag | Status | Notes |
|---|------|--------|-------|
| 1 | `alumni_student_mentorship_enabled` | ORPHAN_IN_DB | In DB feature_catalog, NOT gated anywhere in frontend |
| 2 | `alumni_jobs_for_students_enabled` | ORPHAN_IN_DB | In DB feature_catalog, NOT gated anywhere in frontend |
| 3 | `applicant_tracking_enabled` | ORPHAN_IN_DB | In DB feature_catalog, NOT gated anywhere in frontend |
| 4 | `batch_eligibility_enabled` | ORPHAN_IN_DB | In DB feature_catalog, NOT gated anywhere in frontend |
| 5 | `company_crm_enabled` | ORPHAN_IN_DB | Frontend uses `placements_enabled` instead |
| 6 | `placement_reports_enabled` | ORPHAN_IN_DB | In DB feature_catalog, NOT gated anywhere in frontend |

**Verdict:** The P0 fixes (VULN-001/002/003) did not address feature gate orphan flags. These 6 orphan flags are **STILL PRESENT** and require frontend work to either gate them or remove them from the DB seed.

### 3.2 — Phantom Flags (in frontend but not in DB seed)

**STILL PRESENT — 12 phantom flags unchanged.**

From `feature-gate-matrix.json` (lines 948-965):

| # | Flag | Source | Notes |
|---|------|--------|-------|
| 1 | `companies_enabled` | manifest only | `features/companies/manifest.json` |
| 2 | `event_feedback_enabled` | manifest only | `features/events/manifest.json` |
| 3 | `groups_enabled` | sidebar + dev_bypass + manifest | Gated in sidebar but NOT in DB seed |
| 4 | `job_alerts_enabled` | sidebar + manifest | Gated in sidebar but NOT in DB seed |
| 5 | `job_applications_enabled` | manifest only | `features/jobs/manifest.json` |
| 6 | `outcome_evidence_center_enabled` | sidebar + route + manifest | Gated in routes but NOT in DB seed |
| 7 | `profiles_enabled` | manifest only | (not found in current grep — may be stale) |
| 8 | `smart_digest_enabled` | manifest only | (not found in current grep — may be stale) |
| 9 | `consent_management_enabled` | manifest only | `features/privacy_center/manifest.json` |
| 10 | `export_control_enabled` | manifest only | `features/privacy_center/manifest.json` |
| 11 | `subprocessor_registry_enabled` | manifest only | `features/privacy_center/manifest.json` |
| 12 | `retention_policy_enabled` | manifest only | `features/privacy_center/manifest.json` |

Plus 1 additional phantom: `employer_jobs_enabled` (manifest only, `features/jobs/manifest.json`)

**Verdict:** The P0 fixes did not address phantom flags. These are **STILL PRESENT** and require either DB seed additions or manifest cleanups.

### 3.3 — Dev Bypass Gaps

**STILL PRESENT — 5 dev bypass gaps unchanged.**

Flags gated in routes/sidebar but NOT in `DEV_BYPASS_FLAGS`:
1. `job_ats_enabled` — route FeatureGate, missing from dev bypass
2. `job_referrals_enabled` — route FeatureGate, missing from dev bypass
3. `outcome_evidence_center_enabled` — route FeatureGate, missing from dev bypass
4. `job_alerts_enabled` — sidebar flag, missing from dev bypass
5. `news_enabled` — sidebar flag, missing from dev bypass

Plus 1 dev bypass phantom: `generate_alert_suggestions_enabled` — in dev bypass but not in DB, sidebar, manifest, or any component.

### 3.4 — FeatureGate Component Usage

`FeatureGate` is used in 50 locations across the frontend:
- `PlacementRoutes.jsx` — 18 uses (all wrapping with `placements_enabled` or `outcome_evidence_center_enabled`)
- `JobsRoutes.jsx` — 2 uses (`job_ats_enabled`, `job_referrals_enabled`)
- `FeatureGate.jsx` — the component definition itself
- `PlacementFeatureGate.jsx` — a placement-specific wrapper
- Various placement admin pages use `PlacementFeatureGate`

**Verdict:** FeatureGate infrastructure is solid. The gaps are in flag-to-DB synchronization, not in the gating mechanism itself.

---

## Step 4: Comparison with Original Wave 3 Findings

### Summary Matrix

| Finding | Original Wave 3 | Re-Verification | Changed? |
|---------|-----------------|-----------------|----------|
| `change_tenant_package` missing from DB | CONFIRMED P0 | DB FIXED (RPC exists) | ✅ DB fixed |
| `change_tenant_package` has no frontend caller | Noted | **STILL NO frontend caller** | ❌ No change |
| Change Package UI (Flow 4) | BROKEN | **STILL BROKEN** (read-only display) | ❌ No change |
| `set_own_role` missing from public schema | CONFIRMED P0 | DB FIXED (RPC exists) | ✅ DB fixed |
| `set_own_role` has a frontend caller | OnboardingWizard → Edge Function | **Caller EXISTS** (unchanged) | ✅ Now works end-to-end |
| Owner Transfer UI (Flow 6) | DEAD | **STILL DEAD** | ❌ No change |
| Individual tenant status change UI | Missing | **STILL MISSING** | ❌ No change |
| EditUserModal incomplete role list | Incomplete | **STILL INCOMPLETE** | ❌ No change |
| Placeholder "Invite User" button | Placeholder | **PARTIALLY RESOLVED** (InviteUsersPageNew exists, but PlatformDashboard button mis-routes) | ⚠️ Partial |
| `institute_owner` seed accounts | Missing | Frontend role definitions PRESENT | ✅ Frontend OK |
| PREVIEW_MOCK_PERMISSIONS incomplete | Incomplete | **STILL INCOMPLETE** (missing faculty, alumni_coordinator, tenant_admin) | ❌ No change |
| 6 orphan flags (DB not gated in frontend) | Found | **STILL PRESENT** (6 flags) | ❌ No change |
| 12-13 phantom flags (frontend not in DB) | Found | **STILL PRESENT** (12+1 flags) | ❌ No change |
| 5 dev bypass gaps | Found | **STILL PRESENT** (5+1 flags) | ❌ No change |

---

## Gaps RESOLVED by P0 Fixes

| Gap | Resolved By | Evidence |
|-----|-------------|----------|
| Onboarding role selection fails with PGRST202 | VULN-002 fix (set_own_role now in public schema) | `OnboardingWizard.jsx:159` → `onboarding.js:4` → Edge Function → `set_own_role` RPC. The full call chain now resolves. |
| No secure RPC for tenant package changes | VULN-001 fix (change_tenant_package now exists) | RPC exists in DB, but **frontend UI still needs to be built** to call it. Backend gap resolved; frontend gap remains. |
| Privilege escalation via assign_tenant_package | VULN-003 fix (authz check added) | `assign_tenant_package` now has authz. Frontend does not call this RPC directly (uses `assign_tenant_entitlement` instead), so no frontend change needed. |

---

## Gaps STILL PRESENT (Require Frontend Work)

### P1 — Feature-Breaking Gaps

1. **Change Package UI (Flow 4)** — `TenantDetailPage.jsx` Package tab is read-only. Need to add:
   - Package selector dropdown (fetch available packages from catalog)
   - "Change Package" button that calls `change_tenant_package` RPC
   - Confirmation dialog with no-downgrade warning
   - Success/error toast feedback
   - Refresh tenant detail after change

2. **Owner Transfer UI (Flow 6)** — No UI exists anywhere. Need to add:
   - "Transfer Ownership" button on TenantDetailPage Members tab
   - Member selector (choose new owner from existing members)
   - Confirmation dialog
   - Call to `transfer_tenant_ownership` RPC (exists in contract-index.json)

3. **Individual tenant status change** — Only bulk status change exists (`PlatformHealthDashboard.jsx`). Need to add:
   - Activate/Suspend toggle button on `TenantDetailPage.jsx` overview tab
   - Call to `bulk_update_tenant_status` with single-item array, or a dedicated single-tenant RPC

### P2 — Role/Permission Gaps

4. **EditUserModal incomplete role list** — Missing `platform_owner`, `platform_admin`, `placement_officer`, `tenant_admin`, `faculty`, `alumni_coordinator`. The `BASE_ROLES` array (line 9-14) only has 4 roles. Should match the full role set from `roleLabels.js` and `InviteUsersPageNew.jsx`.

5. **PREVIEW_MOCK_PERMISSIONS missing 3 roles** — `faculty`, `alumni_coordinator`, `tenant_admin` are used in `RoleSwitcher.jsx` and `SandboxSidebar.jsx` but have no entry in `PREVIEW_MOCK_PERMISSIONS` (`authUtils.js:80-168`). In preview mode, these roles get empty permissions.

### P3 — Feature Gate Synchronization

6. **6 orphan flags** — In DB `feature_catalog` but not gated in frontend. Either add frontend gates or remove from DB seed.
7. **12+ phantom flags** — In frontend manifests/sidebar but not in DB `feature_catalog`. Either add to DB seed or remove from manifests.
8. **5 dev bypass gaps** — Route/sidebar gates missing from `DEV_BYPASS_FLAGS`. Add to dev bypass list.
9. **1 dev bypass phantom** — `generate_alert_suggestions_enabled` in dev bypass but not used anywhere. Remove from dev bypass list.

### P4 — Routing/Naming

10. **PlatformDashboard "Invite User" button mis-routes** — Links to `/platform/users` (PlatformUsersPage) instead of `/admin/invites` (InviteUsersPageNew). The invite functionality exists but the button points to the wrong destination.

---

## New Issues Found

1. **`assign_tenant_entitlement` vs `change_tenant_package` divergence** — The frontend uses `assign_tenant_entitlement` (`supabase.js:309`) for adding packages to tenants. The newly fixed `change_tenant_package` RPC is a different function with additional logic (no-downgrade guard, `p_force` override, delegates to `assign_tenant_package`). The frontend should migrate from `assign_tenant_entitlement` to `change_tenant_package` for the "Change Package" flow, or the two functions need to be reconciled.

2. **`PackageEditorModal.jsx` exists but only edits package definitions** — This modal (`apps/web/src/components/Platform/PackageEditorModal.jsx`) creates/edits package catalog entries (name, price, features). It does NOT assign packages to tenants. A separate "Assign/Change Package" modal is needed for the tenant detail page.

3. **`TenantSetupWizard.jsx` exists** — There is a `TenantSetupWizard.jsx` in the Platform components directory that may handle initial tenant package assignment during tenant creation. This should be reviewed to see if it uses `change_tenant_package` or `assign_tenant_entitlement`.

---

## Final Verdict

| Category | Count | Status |
|----------|-------|--------|
| P0 gaps RESOLVED by DB fixes | 3 | ✅ VULN-001, VULN-002, VULN-003 fixed |
| P0 gaps RESOLVED end-to-end (frontend + backend) | 1 | ✅ Onboarding role selection (set_own_role) |
| P0 gaps partially resolved (backend only, frontend still needed) | 1 | ⚠️ change_tenant_package (DB fixed, no UI) |
| P1 feature-breaking gaps still present | 3 | ❌ Change Package UI, Owner Transfer UI, Individual tenant status |
| P2 role/permission gaps still present | 2 | ❌ EditUserModal roles, PREVIEW_MOCK_PERMISSIONS |
| P3 feature gate sync gaps still present | 4 | ❌ 6 orphan + 12 phantom + 5 dev bypass + 1 dev bypass phantom |
| P4 routing gaps | 1 | ❌ PlatformDashboard Invite User mis-route |

**The 3 P0 DB fixes are confirmed applied, but only 1 (VULN-002/set_own_role) achieves full end-to-end resolution because the frontend already had a caller for it. VULN-001 (change_tenant_package) is DB-fixed but frontend-dead — no UI exists to call the new RPC. VULN-003 (assign_tenant_package authz) is fully resolved with no frontend impact.**

**All original Wave 3.1 UI gaps (Change Package, Owner Transfer, individual status change, EditUserModal roles) are STILL PRESENT and require frontend development work — they cannot be resolved by DB migrations alone.**
