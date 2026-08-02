# FADOS Discovery Report — P2 Feature Development

## Target
- CIRCLE-1266: Owner Transfer UI
- CIRCLE-1267: Package Change RPC + UI

## CIRCLE-1266: Owner Transfer UI

### RPC Status: EXISTS ✅
- `transfer_tenant_ownership(p_tenant_id uuid, p_new_owner_user_id uuid, p_reason text)`
- SECURITY DEFINER, safe search_path
- Only current `institute_owner` can transfer (enforced in body)
- Demotes old owner → `tenant_admin`, promotes new owner → `institute_owner`
- Logs to `role_assignment_log`

### Frontend Status: PARTIAL (has bug) ⚠️
- **Existing:** `TenantDetailPage.jsx` (platform admin, lines 54-552)
  - Two-step flow: Selection modal → Confirmation dialog
  - **CRITICAL BUG:** Line 132 uses `p_new_owner_id` but RPC expects `p_new_owner_user_id`
- **Missing:** `InstitutionAdminPage.jsx` (institute owner self-service)
  - Currently shows members + invitations but no ownership transfer

### Permission
- `tenant.owner.transfer` exists in `permission_catalog`
- Only `institute_owner` role can transfer (enforced in RPC body)

### Recommended Approach
1. Fix bug in `TenantDetailPage.jsx` (1-line fix)
2. Add Transfer Ownership UI to `InstitutionAdminPage.jsx`
3. Use `ConfirmationDialog` component (existing pattern)
4. Two-step flow: Select member → Confirm with reason

---

## CIRCLE-1267: Package Change RPC + UI

### RPC Status: EXISTS ✅
- `change_tenant_package(p_tenant_id uuid, p_new_package_key text, p_addon_keys text[], p_billing_cycle text, p_force boolean)`
- Authorization: `is_super_admin()` OR `platform.tenants.manage` OR `tenant.settings.manage`
- Upgrade path restrictions (Confluence v5):
  - `default` → any base
  - `alumni_connect` → `complete_campus` only
  - `placements` → `complete_campus` only
  - `complete_campus` → no upgrades
- No-downgrade guard (unless `p_force=true`)

### Data Model: COMPLETE ✅
- `packages` table (base + addon types, pricing, tier_order)
- `package_features` junction table
- `tenant_entitlements` table
- Canonical packages: `alumni_connect`, `placements`, `complete_campus`, `default`
- Add-ons: `alumni_giving`, `accreditation`, `languages`

### Frontend Status: PARTIAL ⚠️
- **Existing:** `TenantDetailPage.jsx` (platform admin, lines 64-717)
  - Package change modal with base selection, add-on toggles, billing cycle
  - Calls `change_tenant_package` RPC correctly
- **Missing:** Tenant-facing UI (for tenant admins to self-service)
  - `AdminSettings.jsx` has tabs: Users, Content, News, Email, Mentors, System, Security, App Settings
  - NO "Package & Billing" tab

### Recommended Approach
1. Add "Package & Billing" tab to `AdminSettings.jsx`
2. Create `TenantPackageSettings.jsx` component
3. Fetch current entitlements + available packages
4. Reuse package selection modal pattern from `TenantDetailPage`
5. Call `change_tenant_package` RPC with current tenant ID

---

## Gap Matrix

| Component | CIRCLE-1266 | CIRCLE-1267 |
|---|---|---|
| RPC | ✅ Exists | ✅ Exists |
| Data Model | ✅ Complete | ✅ Complete |
| Platform Admin UI | ⚠️ Bug (wrong param) | ✅ Exists |
| Tenant-facing UI | ❌ Missing | ❌ Missing |
| Permission | ✅ `tenant.owner.transfer` | ✅ `tenant.settings.manage` |
| Tests | ❌ None | ❌ None |

## Risk Assessment
- **P0:** None
- **P1:** Bug in `TenantDetailPage.jsx` (ownership transfer is broken for platform admins)
- **P2:** Missing tenant-facing UI for both features
- **P3:** No E2E tests for either feature
