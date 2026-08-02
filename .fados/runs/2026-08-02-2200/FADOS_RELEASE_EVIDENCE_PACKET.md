# FADOS Auto Pilot — P2 Feature Development Evidence Packet

## Session: 2026-08-02 2200
## Epic: P2 Feature Development (CIRCLE-1266 + CIRCLE-1267)
## Status: COMPLETE

---

## Summary

| Story | Severity | Status | Details |
|---|---|---|---|
| CIRCLE-1266: Owner Transfer UI | P2 | COMPLETE | Bug fix + new UI for institute owners |
| CIRCLE-1267: Package Change UI | P2 | COMPLETE | New tenant-facing package settings tab |

---

## CIRCLE-1266: Owner Transfer UI

### P1 Bug Fix
- **File:** `apps/web/src/components/Platform/TenantDetailPage.jsx` line 132
- **Bug:** Used `p_new_owner_id` but RPC expects `p_new_owner_user_id`
- **Impact:** Platform admin ownership transfer was completely broken
- **Fix:** 1-line parameter name correction

### New UI: InstitutionAdminPage
- **File:** `apps/web/src/pages/InstitutionAdminPage.jsx`
- **Features:**
  - "Transfer Ownership" button in Members section (gated to `institute_owner` role, visible only when >1 active member)
  - Two-step flow: Member selection modal → Confirmation dialog
  - Optional reason textarea (recorded in audit log)
  - Uses existing `ConfirmationDialog` component pattern
  - Calls `transfer_tenant_ownership` RPC with correct parameters
  - Page reloads after successful transfer (role changes from owner to admin)

### RPC: `transfer_tenant_ownership`
- **Status:** Already existed ✅
- **Signature:** `(p_tenant_id uuid, p_new_owner_user_id uuid, p_reason text) RETURNS void`
- **Security:** SECURITY DEFINER, only current `institute_owner` can transfer
- **Behavior:** Demotes old owner → `tenant_admin`, promotes new owner → `institute_owner`
- **Audit:** Logs to `role_assignment_log`

---

## CIRCLE-1267: Package Change UI

### New Component: TenantPackageSettings
- **File:** `apps/web/src/components/Admin/TenantPackageSettings.jsx` (341 lines)
- **Features:**
  - Current package card with add-ons display
  - Available packages grid (base packages with pricing)
  - Package change modal:
    - Base package radio selection
    - Billing cycle toggle (monthly/annual)
    - Add-on checkboxes (hidden for Complete Campus — includes all)
    - Price display (monthly/annual)
    - Confirmation dialog
  - Calls `change_tenant_package` RPC
  - Gated to `tenant.settings.manage` permission

### New Tab in AdminSettings
- **File:** `apps/web/src/components/Admin/AdminSettings.js`
- **Tab:** "Package & Billing" with `CubeIcon`
- **Permission:** `tenant.settings.manage`

### RPC: `change_tenant_package`
- **Status:** Already existed ✅
- **Signature:** `(p_tenant_id uuid, p_new_package_key text, p_addon_keys text[], p_billing_cycle text, p_force boolean) RETURNS void`
- **Authorization:** `is_super_admin()` OR `platform.tenants.manage` OR `tenant.settings.manage`
- **Upgrade paths:** `default` → any, `alumni_connect` → `complete_campus`, `placements` → `complete_campus`
- **No-downgrade guard:** Blocks downgrades unless `p_force=true`

---

## Verification Results

### Lint: 0 errors, 38 warnings (all pre-existing)
### Build: SUCCESS (17061 modules, 6m 7s)
### E2E Tests: 3/3 PASS

| Test | Result | JS Exceptions |
|---|---|---|
| CIRCLE-1266: Owner Transfer UI | PASS | 0 |
| CIRCLE-1267: Package & Billing tab | PASS | 0 |
| CIRCLE-1266: TenantDetailPage RPC fix | PASS | 0 |

**Package & Billing tab verified:**
- Tab visible: ✅
- "Current Package" heading visible: ✅
- "Available Packages" heading visible: ✅

---

## Commits This Session (2)

| Commit | Description |
|---|---|
| `9a3e4fa0` | fix(security): revoke authenticated access to admin_user_logins view |
| `85fc3e38` | feat(p2): Owner Transfer UI + Package Change UI (CIRCLE-1266 + CIRCLE-1267) |

---

## Files Changed (5)

| File | Change |
|---|---|
| `apps/web/src/components/Platform/TenantDetailPage.jsx` | Bug fix: `p_new_owner_id` → `p_new_owner_user_id` |
| `apps/web/src/pages/InstitutionAdminPage.jsx` | Added Owner Transfer UI (modal + confirmation) |
| `apps/web/src/components/Admin/TenantPackageSettings.jsx` | New component (341 lines) |
| `apps/web/src/components/Admin/AdminSettings.js` | Added "Package & Billing" tab |
| `apps/web/tests/e2e/fsrd/p2-features-inspector.spec.ts` | New E2E test spec (3 tests) |

---

## Subagent Usage: 2/3
- Subagent 1: Discovery — Owner Transfer UI (completed)
- Subagent 2: Discovery — Package Change RPC (completed)
- Subagent 3: Not used (inline execution for implementation)

---

## Final Verdict: GO

Both P2 features are implemented, tested, and verified:
- CIRCLE-1266: Owner Transfer UI — COMPLETE (bug fix + new UI)
- CIRCLE-1267: Package Change UI — COMPLETE (new component + tab)
- Lint: 0 errors
- Build: SUCCESS
- E2E: 3/3 PASS
- JS exceptions: 0 across all tests
