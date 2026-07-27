# Phase 0 — 4-Step Validation Report

**Date:** 2026-07-28  
**Framework:** Discover → Design → Deliver → Verify

---

## Step 1: Discover (Reverse-Engineer Current State)

### 1.1 Database Object Survey

| Metric | Value | Source |
|--------|-------|--------|
| `public` RLS policies | 1,022 | `pg_policies` |
| `storage` RLS policies | 73 | `pg_policies` |
| Active `platform_role` values | `platform_owner` (11), `platform_admin` (11) | `platform_memberships` |
| Active `tenant_role` values | `tenant_admin` (11), `admin` (10), `placement_officer` (10), `student` (8), `alumni` (11), `employer` (18), `viewer` (18) | `tenant_memberships` |
| Tables without `tenant_id` | 62 (global/catalog/infrastructure) | `pg_attribute` scan |
| Tables with nullable `tenant_id` | `data_protection_officers`, `failed_login_attempts` | `pg_attribute` scan |

### 1.2 Legacy Authorization Reference Scan

| Token | Active Code Matches | Historical/Archeived Matches |
|-------|---------------------|------------------------------|
| `profiles.role` / `profile.role` | 0 active auth decisions | Present in `migrations_legacy*`, `migrations_legacy_archived*`, `schema_backups` |
| `profiles.is_admin` / `profile.is_admin` | 0 active auth decisions | Present in archives/backups |
| `tenant_memberships.role` | 0 (column is `tenant_role`) | Present in archives |
| `BASE_PERMISSIONS` | 7 active files (`ProtectedRoute.js`, `PermissionMatrixViewer.jsx`, `authUtils.js`, `AuthContext.js`) | — |
| `ADMIN_LIKE_ROLES` / `PLACEMENT_STAFF_ROLES` | `roles.js`, many route files | — |
| `super_admin` | `roles.js`, `SuperAdminPanel.js`, `AdminSettings.js`, route configs | — |

---

## Step 2: Design (Target Contract)

Artifacts produced:
- `01_ssot_decision_record.md` — schema ownership, invariants, promotion sequence
- `02_object_disposition_inventory.md` — disposition classification, tenant_id analysis
- `03_legacy_authorization_manifest.md` — legacy token inventory, migration waves
- `04_semantic_role_mappings.md` — locked platform/tenant role mapping
- `05_data_reconciliation_spec.md` — reconciliation checks and gates

Target state confirms:
- `forge` as build schema, `public` as active after promotion, `public_legacy` as frozen rollback.
- No `profiles.role` / `profiles.is_admin` used for authorization.
- `platform_memberships.platform_role` and `tenant_memberships.tenant_role` as sole authority.
- Canonical permission model via `role_catalog`, `permission_catalog`, `role_permissions`, `feature_catalog`, `feature_permission_requirements`, `tenant_entitlements`, `package_features`.

---

## Step 3: Deliver (Produce Phase 0 Artifacts)

All 5 Phase 0 contract artifacts have been written to `apps/reports/ssot_phase0/`.

---

## Step 4: Verify (Evidence-Based Validation)

### 4.1 Active DB Surface Verification

```sql
-- No active public functions read profiles.role / profiles.is_admin
SELECT count(*) FROM pg_proc p
WHERE p.pronamespace = 'public'::regnamespace
  AND p.prokind = 'f'
  AND pg_get_functiondef(p.oid) ~* 'profiles\.role|profiles\.is_admin[^_]';
-- Result: 0

-- No active public RLS policies read profiles.role / profiles.is_admin
SELECT count(*) FROM pg_policies
WHERE schemaname = 'public'
  AND (qual ~* 'profiles\.role|profiles\.is_admin[^_]' OR with_check ~* 'profiles\.role|profiles\.is_admin[^_]');
-- Result: 0

-- No active storage policies read profiles.role / profiles.is_admin
SELECT count(*) FROM pg_policies
WHERE schemaname = 'storage'
  AND (qual ~* 'profiles\.role|profiles\.is_admin[^_]' OR with_check ~* 'profiles\.role|profiles\.is_admin[^_]');
-- Result: 0
```

### 4.2 Column Verification

```sql
SELECT count(*) FROM information_schema.columns
WHERE table_schema = 'public' AND table_name = 'profiles'
  AND column_name IN ('role', 'is_admin');
-- Result: 0
```

### 4.3 Gap Summary

| Gap | Status |
|-----|--------|
| DB layer legacy role authority | ✅ Closed |
| Frontend `BASE_PERMISSIONS` as route authority | ⚠️ Open — Phase 2 |
| Frontend role-array predicates (`roles.js`) | ⚠️ Open — Phase 2 |
| `forge` blueprint pilot compatibility fields | ⚠️ Open — Phase 1 |
| `database.types.ts` regeneration | ⚠️ Open — Phase 2 |

---

## Conclusion

Phase 0 contract artifacts are complete and verified against live DB state. The active database surface is clean of legacy role authority. Remaining gaps are in the frontend and the `forge` blueprint compatibility fields, which are scheduled for Phase 1 and Phase 2.
