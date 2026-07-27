# Legacy Authorization Reference Manifest — ForgeCircle SSOT

**Date:** 2026-07-28  
**Scope:** SQL migrations, frontend source, Edge Functions, scripts, tests

---

## 1. Manifest Rules

Every reference to legacy authorization tokens must be classified:

| Token | Definition |
|-------|------------|
| `profiles.role` / `profile.role` | Global authorization role on `profiles` table |
| `profiles.is_admin` / `profile.is_admin` | Global admin flag on `profiles` table |
| `tenant_memberships.role` | Generic role column in memberships (should be `tenant_role`) |
| `BASE_PERMISSIONS` | Frontend static permission map used as authority |
| `ADMIN_LIKE_ROLES` / `PLACEMENT_STAFF_ROLES` | Frontend role-array predicates |
| `super_admin` / `is_super_admin` | Legacy global admin role label |

---

## 2. Active Source References (Not Yet Retired)

### 2.1 Frontend `apps/web/src`

| File | Line | Reference | Status | Replacement |
|------|------|-----------|--------|-------------|
| `src/lib/profileFields.js` | 4 | `profiles.role` / `is_admin` in blocklist | Defense-in-depth | Keep; update comment |
| `src/contexts/AuthContext.js` | 136, 263, 955, 957 | Comments only | ✅ Clean | N/A |
| `src/contexts/AuthContext.js` | 684, 726 | `BASE_PERMISSIONS[nextRole]` for dev mock | ⚠️ Dev-only | Replace with RPC-based mock |
| `src/utils/authUtils.js` | 78, 180 | `BASE_PERMISSIONS` export and docs | ⚠️ Used by ProtectedRoute/PermissionMatrix | Remove as authority |
| `src/components/Admin/PermissionMatrixViewer.jsx` | 3, 82, 84, 93, 123 | `BASE_PERMISSIONS` fallback | ❌ Active fallback | Query `role_permissions` only |
| `src/components/Auth/ProtectedRoute.js` | 7, 22, 86, 88, 94, 107, 114 | `BASE_PERMISSIONS[previewRole]` for route guard | ❌ Active auth decision | Use `appContext`/`get_my_permissions` |
| `src/utils/roles.js` | 31, 80, 83 | `super_admin` in TENANT_ROLES, `ADMIN_LIKE_ROLES`, `PLACEMENT_STAFF_ROLES` | ❌ Role-array predicates | Replace with permission helpers |
| `src/components/Onboarding/OnboardingWizard.jsx` | 111, 134 | Comments | ✅ Clean | N/A |
| `src/api/privacy.js` | 10 | Comment | ✅ Clean | N/A |
| `src/components/Founder/TenantManagementPanel.jsx` | 349 | Direct `tenant_memberships` read with `tenant_role` | ⚠️ Uses canonical field but direct table read | Use protected RPC |

### 2.2 Edge Functions `supabase/functions`

| File | Line | Reference | Status |
|------|------|-----------|--------|
| `_shared/canonicalAuth.ts` | 2 | Comment | ✅ Clean |
| `admin-narrative/index.ts` | 145 | Comment | ✅ Clean |
| `admin-invite-user/index.ts` | 198 | Comment | ✅ Clean |

### 2.3 Migrations / Archives

Legacy migrations in `supabase/migrations_legacy*`, `supabase/migrations_legacy_archived*`, and `archive/` contain historical references. These are **frozen historical evidence** and must not be edited; they are excluded from the active SSOT surface.

### 2.4 Blueprint Files `supabase/schema_blueprints/forge/`

| File | Lines | Reference | Action |
|------|-------|-----------|--------|
| `000_bootstrap_core.sql` | 11, 13, 21, 190, 689 | `profiles.role` | Remove pilot compatibility |
| `001_module_identity_admin.sql` | 21 | `profiles.role` | Remove pilot compatibility |
| `016e_set_own_role.sql` | 4 | `profiles.role` | Replace with `tenant_role` |

### 2.5 Scripts / Tests / Seeds

| File | Line | Reference | Status |
|------|------|-----------|--------|
| `apps/web/scripts/seed-founder-test-accounts.ts` | 169 | Comment | ✅ Clean |
| `tests_archive/...` | 68 | Archived test | Not active |
| `supabase/scripts/seed_pilot_tenants.sql` | 86 | Seed script | Review for migration |

---

## 3. Retirement Status Summary

| Legacy Token | Active Code? | Historical Code? | Required Action |
|--------------|--------------|------------------|-----------------|
| `profiles.role` used for auth | ❌ No | ✅ In archives | Keep archives frozen |
| `profiles.is_admin` used for auth | ❌ No | ✅ In archives | Keep archives frozen |
| `tenant_memberships.role` | ❌ No; column is `tenant_role` | ✅ In archives | Keep archives frozen |
| `BASE_PERMISSIONS` as authority | ⚠️ Yes (`ProtectedRoute.js`, `PermissionMatrixViewer.jsx`) | ✅ In `authUtils.js` | Phase 2 fix |
| `ADMIN_LIKE_ROLES` / `PLACEMENT_STAFF_ROLES` | ⚠️ Yes (`roles.js`) | ✅ In many route files | Phase 2 fix |
| `super_admin` label | ⚠️ Yes (`roles.js`, route configs) | ✅ Many references | Phase 2 fix |

---

## 4. Migration Waves

| Wave | Target | Owner |
|------|--------|-------|
| Wave 1 | DB functions/policies (completed 2026-07-28) | Devin |
| Wave 2 | `ProtectedRoute.js`, `roles.js`, `AuthContext.js` dev bypass | Phase 2 |
| Wave 3 | `PermissionMatrixViewer.jsx`, `TenantManagementPanel.jsx`, membership RPCs | Phase 2 |
| Wave 4 | Clean `forge` blueprint legacy role refs (`000_bootstrap_core.sql`, etc.) | Phase 1 |
| Wave 5 | Regenerate `database.types.ts`, rewrite E2E fixtures | Phase 2 |

---

## 5. Verification Queries

```sql
-- Active public functions with legacy role read
SELECT p.proname
FROM pg_proc p
WHERE p.pronamespace = 'public'::regnamespace
  AND p.prokind = 'f'
  AND pg_get_functiondef(p.oid) ~* 'profiles\.role|profiles\.is_admin[^_]';

-- Active RLS policies with legacy role read
SELECT policyname, tablename, schemaname
FROM pg_policies
WHERE schemaname = 'public'
  AND (qual ~* 'profiles\.role|profiles\.is_admin[^_]' OR with_check ~* 'profiles\.role|profiles\.is_admin[^_]');
```

Both queries return 0 rows as of 2026-07-28.
