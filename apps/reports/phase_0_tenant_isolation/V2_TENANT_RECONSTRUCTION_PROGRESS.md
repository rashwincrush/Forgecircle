# V2 Tenant Reconstruction — Progress and Next Steps

**Date:** 2026-07-20  
**Scope:** Stages 7–16 (founder mapping, final migration pack, real-data rehearsal, app/storage/admin alignment, runbooks, pilot validation)  
**Status:** Stages 7, 8, 9 complete; Stage 11 partially fixed; Stages 10 and 12 blocked by schema/role mismatch; runbooks drafted.

---

## Done

### Stage 7 — Founder Mapping Decisions
- Output: `V2_FOUNDER_MAPPING_DECISIONS.md`
- Evidence gathered from `forgecircle_live` and `postgres` (V2) databases.
- Key findings:
  - Core live source tables (`events`, `jobs`, `group_posts`, `notifications`) are **missing**; only child/satellite tables remain, mostly empty.
  - V2 seed data (`tenants`, `module_catalog`, `tenant_module_entitlements`, `platform_memberships`, `tenant_memberships`) is authoritative.
  - Role mapping from legacy `admin`/`super_admin` to V2 `tenant_role_enum` / `platform_role_enum` defined.
  - Drop/archive/merge/quarantine list produced.

### Stage 8 — Final Migration SQL Pack
- All 7 numbered stubs plus `00_master.sql`, `01_quarantine_and_helpers.sql`, and `99_post_load_validation.sql` finalized in `supabase/schema_blueprints/forgecircle_v2/final_migration/`.
- Source loader verified via `postgres_fdw` against `forgecircle_live`.
- Migration pack syntax-tested and committed.

### Stage 9 — Real-Data Rehearsal
- Output: `V2_REAL_DATA_REHEARSAL_REPORT.md`
- `00_master.sql` committed successfully against a `postgres_fdw` `live` schema.
- `99_post_load_validation.sql` passed:
  - row-count parity with 0 quarantined rows;
  - `db_health_check.sql` 10/10 PASS;
  - `two_tenant_tests.sql` completed without cross-tenant leaks.
- Migration-only audit tables and `postgres_fdw` objects are dropped by `99`.

### Stage 10 — App Compatibility Audit
- Outputs: `V2_APP_COMPATIBILITY_AUDIT.md`, `V2_APP_COMPATIBILITY_AUDIT_FINDINGS.md`, `V2_APP_COMPATIBILITY_AUDIT_SCHEMA.md`
- 853+ P0 blockers identified (legacy columns, missing RPCs, role model mismatch).
- **Fixes not yet applied.** See blocker section below.

### Stage 11 — Storage Tenant Isolation Audit
- Output: `V2_STORAGE_TENANT_ISOLATION_AUDIT.md`
- Fix-mode output: `V2_STORAGE_TENANT_ISOLATION_FIX_MODE.md`
- `csv_files` RLS policies replaced with tenant-path enforcement.
- `import-processor` Edge Function path validation added and `deno check` passes.
- Remaining bucket/policy gaps documented and not yet implemented (`avatars`, `resumes`, `logos`, `group_*`, `event-images`, `news-images`, `message-attachments`, `offer-letters`, `support_attachments`).

### Stage 12 — Admin UI + Permission Alignment
- Output: `V2_ADMIN_UI_PERMISSION_ALIGNMENT.md`
- 43 admin routes and legacy `admin`/`super_admin` role string usages inventoried.
- **Fixes not yet applied.** See blocker section below.

### Stages 13–16 — Runbooks
- Drafted and committed:
  - `V2_TENANT_ONBOARDING_RUNBOOK.md`
  - `V2_SUPPORT_AUDIT_WORKFLOW.md`
  - `V2_PILOT_CUTOVER_RUNBOOK.md`
  - `V2_PILOT_LAUNCH_VALIDATION.md`

### Anti-Hallucination / Scope / Safety
- Scope freeze: `V2_TENANT_RECONSTRUCTION_STAGES_7_16_SCOPE_FREEZE.md`
- No secrets, production env values, or locked Penpot templates touched.

---

## Open Work / Blockers

| Stage | Deliverable | Status | Blocker / Next Action |
|---|---|---|---|
| 10 | `V2_APP_COMPATIBILITY_AUDIT` fixes | **Blocked** | 853+ P0 issues require product/design decisions. The biggest is the missing `get_my_profile_full` RPC and removed `profiles.role` column. |
| 11 | Remaining storage buckets + policies | **Pending** | Need design decision on signed vs public URLs, logo bucket naming (`logos` vs `company-logos`), and `offer-letters` path token. |
| 12 | Admin UI role alignment | **Blocked** | V2 `profiles` has no `role`, `is_active`, `is_approved`, `approval_status`, `alumni_verification_status`, `blocked_*`, `warned_*` columns. The app reads these everywhere. Either V2 `profiles` must re-add compatibility columns or the frontend must be refactored to use `platform_memberships`/`tenant_memberships` and new status tables. |
| 13 | `V2_TENANT_ONBOARDING_RUNBOOK.md` | Drafted | Review with founder; may need updates after Stage 12 decisions. |
| 14 | `V2_SUPPORT_AUDIT_WORKFLOW.md` | Drafted | Review after Stage 12. |
| 15 | `V2_PILOT_CUTOVER_RUNBOOK.md` | Drafted | Review after Stage 9 (done) and Stage 11 completion. |
| 16 | `V2_PILOT_LAUNCH_VALIDATION.md` | Drafted | Can be run after Stages 10–12 resolved. |

---

## Key Technical Blockers

1. **`get_my_profile_full` RPC exists in `forgecircle_live` but not in V2 `public`.**
   - `AuthContext.js`, `Profile.js`, `services/profile.js`, and `MessagingSystem.js` call it.
   - V2 `public.profiles` has a different column set; a compatibility shim or frontend refactor is needed.

2. **`public.profiles` no longer has legacy columns.**
   - Removed: `role`, `is_active`, `is_approved`, `approval_status`, `alumni_verification_status`, `blocked_at`, `blocked_reason`, `warned_until`, `warning_reason`.
   - Code references these in `AuthContext.js`, `ProtectedRoute.js`, `AdminGate.js`, `SuperAdminPanel.js`, `AdminSettings.js`, `AdminUsersPage.jsx`, `PlatformUserManagement.jsx`, and many other components.
   - This is the root cause of most Stage 10/12 P0 blockers.

3. **Legacy role strings `admin` / `super_admin` are hard-coded.**
   - `routes/AdminRoutes.jsx`, `routes/PlacementRoutes.jsx`, `ProtectedRoute.js`, `AdminGate.js`, `utils/roles.js`, `utils/authUtils.js`, and many admin components.
   - V2 roles are in `platform_role_enum` and `tenant_role_enum`.

4. **Admin RPCs referenced in code live in `live` schema, not `public`.**
   - Examples: `admin_list_profiles_for_approval`, `admin_update_profile_approval`, `admin_create_invitation`, etc.
   - These must be recreated in V2 `public` or replaced with V2 queries/RPCs.

---

## Recommended Next Actions

1. **Founder/design decision on `profiles` shape:**
   - Option A: Add legacy compatibility columns back to V2 `public.profiles` and create `get_my_profile_full`.
   - Option B: Refactor the frontend to use V2 membership/status tables and drop legacy column references.
   - This decision unblocks Stage 10 and Stage 12.

2. **Storage design decision:**
   - Decide signed-URL vs public-URL policy for avatars, group images, event/news images, logos.
   - Choose a single logo bucket name and path convention.
   - Decide `offer-letters` path token (applicant user id vs application id).

3. **Once decisions are made:**
   - Implement Stage 10 codebase fixes in order: `AuthContext.js`, `utils/roles.js`, `ProtectedRoute.js`/`AdminGate.js`, `routes/AdminRoutes.jsx`/`PlacementRoutes.jsx`, then per-page components.
   - Implement remaining Stage 11 storage buckets and policies.
   - Finalize and test pilot runbooks.
