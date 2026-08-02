# FADOS Hardening Plan — P2 Feature Development

## P1 — Bug Fix (this session)

| ID | Issue | Fix | Files | Risk |
|---|---|---|---|---|
| P1-1 | `TenantDetailPage.jsx` uses wrong RPC parameter name | Change `p_new_owner_id` → `p_new_owner_user_id` | `apps/web/src/components/Platform/TenantDetailPage.jsx` line 132 | Low — 1 line fix |

## P2 — Feature Development (this session)

| ID | Feature | Action | Files | Risk |
|---|---|---|---|---|
| P2-1 | Owner Transfer UI for institute owners | Add Transfer Ownership section to InstitutionAdminPage | `apps/web/src/pages/InstitutionAdminPage.jsx` | Medium — new UI section |
| P2-2 | Package Change UI for tenant admins | Add "Package & Billing" tab to AdminSettings + new TenantPackageSettings component | `apps/web/src/components/Admin/AdminSettings.js`, new `apps/web/src/components/Admin/TenantPackageSettings.jsx` | Medium — new component + tab |

## P3 — Tests (this session)

| ID | Test | Action |
|---|---|---|
| P3-1 | E2E test for ownership transfer | Add inspector spec verifying transfer flow |
| P3-2 | E2E test for package change | Add inspector spec verifying package change flow |

## Fix Queue (Ordered)

### Batch 1: P1 Bug Fix
1. Fix `p_new_owner_id` → `p_new_owner_user_id` in TenantDetailPage.jsx

### Batch 2: P2 Features
2. Add Owner Transfer UI to InstitutionAdminPage.jsx
3. Add Package & Billing tab to AdminSettings + TenantPackageSettings.jsx

### Batch 3: P3 Tests
4. Add E2E inspector specs for both features

### Batch 4: Verification
5. Run lint + build + tests
6. Write evidence packet
