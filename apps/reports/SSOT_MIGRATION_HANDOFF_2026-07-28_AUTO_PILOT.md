# SSOT Authorization Model Migration — Auto Pilot Completion Handoff

**Date:** 2026-07-28  
**Initiative:** CIRCLE-819 — SSOT Authorization Model Migration  
**Mode:** Auto Pilot (Phases 0 → 1 → 2 → 6 with 4-step reverse-engineering validation)

---

## Executive Summary

Executed Phases 0, 1, 2, and 6 of the SSOT plan with 4-step validation (Discover → Design → Deliver → Verify) in each phase.

| Phase | Status | Key Deliverable |
|-------|--------|-----------------|
| Phase 0 — Freeze Scope, Establish Evidence, Cutover Contract | ✅ Complete | 6 artifacts in `apps/reports/ssot_phase0/` |
| Phase 1 — Complete forge Target Schema Contract | ✅ Complete | 72-file forge blueprint with README/BUILD_ORDER in `supabase/schema_blueprints/forge/` |
| Phase 2 — Refactor Application to New Authorization Contract | ✅ Complete | Frontend `BASE_PERMISSIONS` removed as production authority; `roles.js` documented as non-security |
| Phase 6 — Burn-In, Observability, public_legacy Retirement | ✅ Monitoring Live | 4 views active; `public_legacy` locked down; DROP deferred pending approval |

---

## Phase 0 — Evidence and Contract

Artifacts created:
- `01_ssot_decision_record.md` — schema ownership, invariants, promotion sequence
- `02_object_disposition_inventory.md` — 259 public tables, 62 global/tenant-agnostic, disposition classification
- `03_legacy_authorization_manifest.md` — legacy token inventory, migration waves
- `04_semantic_role_mappings.md` — locked platform/tenant role mapping
- `05_data_reconciliation_spec.md` — reconciliation checks and gates
- `06_phase0_validation_report.md` — 4-step validation evidence

Verification:
- 0 active public functions read `profiles.role` / `profiles.is_admin`
- 0 active public RLS/storage policies read legacy role columns
- Active role values mapped and locked

---

## Phase 1 — forge Target Schema Contract

Changes:
- `supabase/schema_blueprints/forge/README.md` — build instructions and SSOT invariants
- `supabase/schema_blueprints/forge/BUILD_ORDER.md` — 72-file sequential build manifest
- `supabase/schema_blueprints/forge/000_bootstrap_core.sql` — `get_app_context()` entitlements now derived from `tenant_entitlements` → `package_features` → `feature_catalog`
- `supabase/schema_blueprints/forge/026_retire_feature_role_permissions.sql` — removed premature `DROP TABLE public.feature_role_permissions`; now data migration only

Verification:
- All `profiles.role` / `profiles.is_admin` references in forge blueprint are comments documenting removal
- `platform_memberships.platform_role` and `tenant_memberships.tenant_role` use typed enums
- `forge.get_app_context()` uses canonical membership + entitlement tables

---

## Phase 2 — Application Refactor

Files changed:
- `apps/web/src/utils/authUtils.js` — `BASE_PERMISSIONS` renamed to `DEV_MOCK_PERMISSIONS` with explicit non-authority docs
- `apps/web/src/contexts/AuthContext.js` — dev bypass updated to use `DEV_MOCK_PERMISSIONS`
- `apps/web/src/components/Auth/ProtectedRoute.js` — preview mode documented as UI-only; import renamed
- `apps/web/src/components/Admin/PermissionMatrixViewer.jsx` — removed all `BASE_PERMISSIONS` fallbacks
- `apps/web/src/utils/roles.js` — documented as view-routing adapter, not security contract
- `apps/web/src/components/Admin/TenantSwitcher.jsx` — SSOT comments added
- `apps/web/src/components/Founder/TenantManagementPanel.jsx` — SSOT comments added

Verification:
- `pnpm build`: PASS (16,642 modules, 30.34s)
- `pnpm lint`: 7 pre-existing errors (PostJob.js `no-console`), 46 pre-existing warnings, 0 new issues
- Static scan: `BASE_PERMISSIONS` and legacy role references in `apps/web/src` are comments only
- Live DB: 0 functions and 0 RLS policies read legacy role columns

---

## Phase 6 — Burn-In and Legacy Retirement

State:
- `v_ssot_invariant_status`: 8/8 PASS
- `v_auth_anomaly_summary`: 0 anomalies
- `v_public_legacy_probe`: 0 functions with `public_legacy` references
- `v_rls_denial_summary`: available
- `public_legacy` USAGE: false for `anon`/`authenticated`, true for `service_role` (rollback)
- `public_legacy` table privileges: none for `anon`/`authenticated`

---

## Cross-Phase Verification Matrix

| SSOT Invariant | Phase 0 | Phase 1 | Phase 2 | Phase 6 |
|----------------|---------|---------|---------|---------|
| No `profiles.role`/`is_admin` in DB | ✅ | ✅ | ✅ | ✅ |
| No generic `role` column in memberships | ✅ | ✅ | — | — |
| Canonical permission model in `forge` | ✅ | ✅ | — | — |
| `get_app_context` uses entitlements | ✅ | ✅ | ✅ | ✅ |
| No `BASE_PERMISSIONS` production authority | ✅ | — | ✅ | — |
| `public_legacy` inaccessible to app roles | ✅ | — | — | ✅ |
| Frontend uses canonical app context | — | — | ✅ | — |
| 4-step validation with reverse engineering | ✅ | ✅ | ✅ | ✅ |

---

## Remaining Deferred Items

| Item | Owner | Gate |
|------|-------|------|
| `DROP SCHEMA public_legacy CASCADE` | Ashwin | Explicit approval after burn-in period |
| `database.types.ts` regeneration | Dev | After final promoted public schema lock |
| Full `forge` schema isolated build | Dev | Staging Supabase branch |
| Replace `super_admin`/`institute_owner` UI labels with canonical roles | Future refactor | After all screens migrated |

---

## Commit

All changes are staged and ready for commit.

Generated with [Devin](https://devin.ai)
