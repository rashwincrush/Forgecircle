# Fix Mode Scope Freeze — `platform_admin`

**Routed by:** `forge-router`  
**Selected personas:** `BackendEngineer` (DB/RLS/authz), `FrontendEngineer` (React/routing)  
**Date:** 2026-08-01  
**Action mode:** `repair`  

---

## SCOPE FREEZE BLOCK

| Field | Value |
|-------|-------|
| User request | “force router and fix all these issues right now” — fix the `platform_admin` role P0/P1/P2 gaps identified in the reverse FSRD. |
| Interpreted task | Implement the fix queue for `platform_admin` authz, routing, and UI gating. |
| Approved objective | Restore the `platform_admin` role so that a pure `platform_admin` user can log in, reach `/platform`, navigate all platform sub-routes, and only see/do what `role_permissions` allows. |
| In-scope fixes | `get_my_permissions` canonicalization for `platform_admin`; `tenant_entitlements` RLS; `can_access_feature` admin bypass; `AdminRoutes.jsx` `AdminGate` removal; `Login.js` canonical redirect; `/admin/support` permission; `capabilityAdapter.js` `SUPER_ADMIN_PERMISSIONS` / `sidebarNav.js` `Access Control`; `roleIdentity.js` `isSuperAdmin`; `roles.test.js` updates. |
| Out-of-scope | New feature design, `platform_owner` permission changes beyond what falls out of canonical `get_my_permissions`, unrelated 404 RPC / `public_legacy` PostgREST config, UI redesign. |
| Allowed actions | `apply_migration` to remote Supabase; edit frontend source; run tests/build; create rollback notes. |
| Forbidden actions | Delete/migrate unrelated data, touch secrets/credentials, push to git without explicit approval. |
| Risk level | 4 (critical: production authz changes) |
| Touches production | true (remote Supabase migrations) |
| Touches secrets | false |
| Required confirmation | User explicitly ordered “fix all these issues right now” — proceeding. |

---

## Rollback plan

1. Function changes: the original `get_my_permissions` definition is embedded in `FADOS_REVERSE_FSRD_PLATFORM_ADMIN_02_implementation_trace.md` and in `pg_dump`/`pg_restore` fallback; re-create from those if needed.
2. RLS changes: old policies are logged in `pg_policies` and can be `ALTER POLICY` or `DROP/CREATE` to revert.
3. Frontend changes: git diff can revert; each edit is a small string replacement.
4. Test account: `platform-admin-pure@forgecircle.test` was created for verification; it can be disabled or deleted if required.
