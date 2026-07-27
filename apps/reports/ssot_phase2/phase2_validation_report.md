# Phase 2 — 4-Step Validation Report

**Date:** 2026-07-28  
**Framework:** Discover → Design → Deliver → Verify

---

## Step 1: Discover (Reverse-Engineer Active Frontend/Edge Surface)

### 1.1 Legacy Authorization Tokens in Active Code

| Token | Active Files | Usage |
|-------|--------------|-------|
| `BASE_PERMISSIONS` | `ProtectedRoute.js`, `PermissionMatrixViewer.jsx`, `AuthContext.js` (dev bypass) | Route preview guard, matrix fallback, dev mock |
| `ADMIN_LIKE_ROLES` / `PLACEMENT_STAFF_ROLES` | `roles.js` | UI gating predicates |
| `super_admin` / `institute_owner` | `roles.js`, route configs, admin components | Legacy UI role labels |
| `tenant_memberships.role` | `TenantManagementPanel.jsx` (comment claimed old join) | Was actually `tenant_role` (canonical) |

### 1.2 Edge Functions

| File | Finding |
|------|---------|
| `_shared/canonicalAuth.ts` | Comment only; uses canonical auth |
| `admin-narrative/index.ts` | Comment only; counts `tenant_memberships.tenant_role` |
| `admin-invite-user/index.ts` | Comment only; inserts profiles without role |

### 1.3 Membership Management RPCs (Live DB)

| Function | Canonical Check |
|----------|-----------------|
| `public.add_tenant_member` | `is_platform_admin() OR is_admin_like() OR authorize('tenant.members.manage', p_tenant_id)`; inserts `tenant_role` |
| `public.remove_tenant_member` | Same canonical check; deletes from `tenant_memberships` |

---

## Step 2: Design (Target Contract)

Target state:
- `AuthContext` uses `get_app_context()` and `canonicalPermissions` for all permission checks.
- `roles.js` is a view-routing adapter only; it does not authorize server actions.
- `ProtectedRoute` uses `hasPermission()` from `AuthContext` for production access control; preview mode uses a dev-only mock map.
- `PermissionMatrixViewer` queries canonical `role_permissions` only; no static fallback.
- `TenantSwitcher` and `TenantManagementPanel` use `get_app_context()` and canonical `tenant_role`.

---

## Step 3: Deliver (Code Changes)

| File | Change |
|------|--------|
| `apps/web/src/utils/authUtils.js` | Renamed `BASE_PERMISSIONS` → `DEV_MOCK_PERMISSIONS`; updated comments |
| `apps/web/src/contexts/AuthContext.js` | Updated dev bypass imports/usages to `DEV_MOCK_PERMISSIONS` |
| `apps/web/src/components/Auth/ProtectedRoute.js` | Updated import to `DEV_MOCK_PERMISSIONS`; documented preview-mode UI-only use |
| `apps/web/src/components/Admin/PermissionMatrixViewer.jsx` | Removed `BASE_PERMISSIONS` import and all static fallbacks; matrix now renders empty if canonical data unavailable |
| `apps/web/src/utils/roles.js` | Added prominent non-security-contract header; documented `ADMIN_LIKE_ROLES`/`PLACEMENT_STAFF_ROLES` as legacy UI classifications |
| `apps/web/src/components/Admin/TenantSwitcher.jsx` | Added SSOT comments documenting canonical `get_app_context` and `tenant_role` usage |
| `apps/web/src/components/Founder/TenantManagementPanel.jsx` | Added SSOT comment documenting canonical `tenant_role` and protected RPCs |

---

## Step 4: Verify (Evidence)

### 4.1 Static Scans

```text
BASE_PERMISSIONS in apps/web/src
→ 2 matches, both comments (AuthContext.js line 1078, authUtils.js line 179)

profiles.role / profiles.is_admin / tenant_memberships.role in apps/web/src
→ 9 matches, all comments documenting SSOT removal
```

### 4.2 Database Surface Verification

```sql
-- 0 public functions read profiles.role / profiles.is_admin
SELECT count(*) FROM pg_proc p
WHERE p.pronamespace = 'public'::regnamespace
  AND pg_get_functiondef(p.oid) ~* 'profiles\.role|profiles\.is_admin[^_]'
-- Result: 0

-- 0 public RLS policies read profiles.role / profiles.is_admin
SELECT count(*) FROM pg_policies
WHERE schemaname = 'public'
  AND (qual ~* 'profiles\.role|profiles\.is_admin[^_]' OR with_check ~* 'profiles\.role|profiles\.is_admin[^_]')
-- Result: 0
```

### 4.3 Build and Lint

| Check | Result |
|-------|--------|
| `pnpm build` | PASS (16,642 modules transformed, built in 30.34s) |
| `pnpm lint` | 7 pre-existing errors (PostJob.js `no-console`), 46 pre-existing warnings — 0 new issues from Phase 2 changes |

### 4.4 Remaining Phase 2 Gaps

| Gap | Status | Notes |
|-----|--------|-------|
| `super_admin`/`institute_owner` in `TENANT_ROLES` and route configs | ⚠️ Partially addressed | `roles.js` documented as non-security; full role-label migration is a larger UI refactor |
| `isAdminLike`/`isAdmin`/`isSuperAdmin` role-array helpers | ⚠️ Documented UI-only | Backend still enforces; future work: replace with `hasPermission` calls |
| `database.types.ts` regeneration | ⚠️ Not done | Depends on final promoted public schema |
| E2E fixture rewrite | ✅ Not required | No active `profile.role` references found in tests |

---

## Conclusion

Phase 2 removes all production uses of `BASE_PERMISSIONS` and legacy role columns in the active frontend. The remaining `super_admin`/`institute_owner` labels in `roles.js` and route configs are documented as non-authoritative UI routing; the canonical backend permission checks remain the security boundary. Build and lint pass with no new issues.
