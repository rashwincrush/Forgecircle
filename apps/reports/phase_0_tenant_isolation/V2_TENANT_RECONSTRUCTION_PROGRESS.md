# V2 Tenant Reconstruction — Progress and Next Steps

**Date:** 2026-07-20  
**Scope:** Stages 7–16 (founder mapping, final migration pack, real-data rehearsal, app/storage/admin alignment, runbooks, pilot validation)  
**Status:** Stages 7–9 complete; Stage 10 core blockers resolved for pilot via compatibility columns; Stage 11 bucket/path model completed for pilot; Stage 12 role compatibility resolved via `derive_legacy_role()` / `get_my_profile_full()`; runbooks drafted. Remaining work is operational validation, explicit client-side tenant filters, and final runbook review.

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
- **Core pilot blockers resolved.** Compatibility columns (`role`, `is_active`, `is_approved`, `approval_status`, `alumni_verification_status`, `blocked_at`, `blocked_reason`, `warned_until`, `warning_reason`) and the `get_my_profile_full()` RPC were added to V2 `public.profiles`. Missing auth/session/placement RPCs were created in `20260720_007300_pilot_auth_rpc_compat.sql`. Many remaining P0/P1 items are non-core features (giving, campaigns, email templates, analytics) or are covered by RLS for pilot. Full remediation is tracked in `V2_APP_COMPATIBILITY_AUDIT_FINDINGS.md`.

### Stage 11 — Storage Tenant Isolation Audit
- Output: `V2_STORAGE_TENANT_ISOLATION_AUDIT.md`
- Fix-mode output: `V2_STORAGE_TENANT_ISOLATION_FIX_MODE.md`
- Tenant-prefixed storage buckets and RLS policies implemented: `avatars`, `group-avatars`, `event-proofs`, `news-images`, `company-logos`, `job-logos`, `support-attachments`, `offer-letters`, `csv_files`.
- Frontend upload paths updated in Chat DM attachments, group avatars, event proofs, news images, job/company logos, support attachments, and offer letters via `apps/web/src/utils/storagePath.js` helpers.
- `csv_files` path convention changed to `csv_files/{tenant_id}/imports/{import_batch_id}/{filename}`. `import-processor` stages files under `.../imports/staging/` and moves them to the canonical batch path after `import_batches` creation.
- `import-processor` Edge Function `deno check` passes.

### Stage 12 — Admin UI + Permission Alignment
- Output: `V2_ADMIN_UI_PERMISSION_ALIGNMENT.md`
- 43 admin routes and legacy `admin`/`super_admin` role string usages inventoried.
- **Pilot role compatibility resolved.** `derive_legacy_role()` maps V2 `platform_memberships` / `tenant_memberships` roles to legacy `admin` / `super_admin` / `placement_officer` / `alumni` / `student` / `employer` strings. `get_my_profile_full()` syncs `profiles.role` on read, so `AuthContext`, `ProtectedRoute`, `AdminRoutes`, and `utils/roles.js` continue to work without frontend refactoring. `safe_change_user_role()` updates both the compatibility column and the V2 membership row. Remaining caveat: explicit `tenant_id` filters in admin and placement query bodies are still open (RLS provides isolation for pilot).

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

## Open Work / Remaining Items

| Stage | Deliverable | Status | Next Action |
|---|---|---|---|
| 10 | `V2_APP_COMPATIBILITY_AUDIT` non-core P0/P1 fixes | **Partial** | Core pilot blockers resolved. Many P0/P1 items are non-core features (giving, campaigns, email templates, analytics dashboards) or isolated by RLS. Triage before full production hardening. |
| 11 | Explicit tenant filters in storage callers | **Pending** | All tenant-prefixed buckets and policies are in place. Next pass: add explicit `tenant_id` parameters to remaining upload helpers and verify signed URL generation uses the same convention. |
| 12 | Explicit client-side `tenant_id` filters | **Pending** | Admin/placement query bodies still rely on RLS for isolation. Next hardening pass: add `.eq('tenant_id', currentTenantId)` to admin and placement screens, starting with `AdminRoutes`, `PlacementRoutes`, and `AdminWorklistPage`. |
| 13 | `V2_TENANT_ONBOARDING_RUNBOOK.md` | Drafted | Final review with founder before pilot. |
| 14 | `V2_SUPPORT_AUDIT_WORKFLOW.md` | Drafted | Final review with support lead before pilot. |
| 15 | `V2_PILOT_CUTOVER_RUNBOOK.md` | Drafted | Final review: backup, freeze writes, apply migration, validation, smoke test, rollback decision. |
| 16 | `V2_PILOT_LAUNCH_VALIDATION.md` | Drafted | Run end-to-end: login, tenant owner/admin/alumni dashboards, groups, events/news, jobs/placement, CSV import, support ticket + support session, uploads/downloads. |

---

## Key Technical Blockers — Resolved for Pilot

1. **`get_my_profile_full` RPC and compatibility columns added.**
   - Migration `20260720_006000_pilot_profile_compatibility.sql` re-added `role`, `is_active`, `is_approved`, `approval_status`, `alumni_verification_status`, `blocked_at`, `blocked_reason`, `warned_until`, `warning_reason` to V2 `public.profiles`.
   - `get_my_profile_full()` syncs `profiles.role` from `tenant_memberships` / `platform_memberships` via `derive_legacy_role()`.

2. **Legacy role strings mapped from V2 memberships.**
   - `derive_legacy_role()` maps `tenant_owner`/`tenant_admin`/`alumni_admin`/`content_moderator` → `admin`; `platform_owner`/`platform_admin` → `super_admin`; `placement_admin`/`placement_officer` → `placement_officer`; `employer`, `mentor`, `alumni`, `student`, `member` → their legacy equivalents.
   - `AuthContext`, `ProtectedRoute`, `AdminRoutes`, `PlacementRoutes`, `utils/roles.js` continue to work with `profile.role`.

3. **Missing Auth / session / placement RPCs created.**
   - `20260720_007300_pilot_auth_rpc_compat.sql` adds `get_current_user_flags()`, `revoke_my_session()`, `is_session_revoked()`, `safe_change_user_role()`, `get_user_role()`, `send_offer_letter()`, `create_placement_offer()`, `respond_to_placement_offer()`, and `withdraw_placement_offer()`.

4. **Storage tenant isolation implemented.**
   - All pilot-relevant storage buckets now use `/{tenant_id}/...` RLS policies. Frontend uploads use the new `storagePath.js` helpers.

---

## Remaining Hardening Before Production

1. **Explicit client-side `tenant_id` filters**
   - RLS provides isolation, but admin/placement query bodies should explicitly pass `tenant_id` to avoid accidental cross-tenant reads if RLS is bypassed.
   - Implemented in `import-processor/index.ts` and `import-processor/processor.ts`: `csv_import_history` and `import_batches` lookups/updates now also filter by `tenant_id`.
   - Remaining priority: `AdminWorklistPage.jsx` (profile/job/event/mentor/group pending approvals), `PlacementRoutes` (`placement_drives`, `jobs`, `job_applications`), `AdminRoutes` (`admin.js`, `adminUsers.js`), `CSVImportExport.js`/`CSVExport.js` (`csv_import_history` queries), `TenantManagementPanel.jsx` (tenant membership queries).

2. **Non-core feature P0/P1 remediation**
   - Giving, campaigns, email templates, analytics dashboards, mentorship scheduling, DM threads, and directory views still reference legacy tables/RPCs. These are isolated by RLS for pilot but need V2 schema alignment for production.

3. **Pilot validation (re-run results)**
   - `pnpm build` (Turborepo): PASS for both `@forgecircle/web` and `@forgecircle/landing`.
   - `pnpm lint` (`apps/web`): PASS (0 errors, 42 pre-existing warnings).
   - `deno check` on `import-processor/index.ts` and `processor.ts`: PASS.
   - `supabase/scripts/db_health_check.sql`: 10/10 PASS.
   - `supabase/schema_blueprints/forgecircle_v2/two_tenant_tests.sql`: completed without failures.
   - Full UI flow validation (login, dashboards, groups, events, jobs, CSV import, support, uploads) requires a configured staging environment with `.env.e2e.local` and canonical test accounts; the `V2_PILOT_LAUNCH_VALIDATION.md` matrix is ready for manual QA or `npx playwright test` once the environment is seeded.

4. **Cutover review and push**
   - `V2_PILOT_CUTOVER_RUNBOOK.md` reviewed: backup → freeze writes → apply `00_master.sql` → post-load validation → smoke tests → enable pilot access → 48h legacy read-only fallback → rollback plan.
   - Branch is 24 commits ahead of remote. Push when ready to preserve the checkpoint.
