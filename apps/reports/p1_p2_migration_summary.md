# P1 + P2 Migration Summary — authorize() RPC + Derived View

**Date:** 2026-07-25
**Epics:** CIRCLE-577 (P1) + CIRCLE-578 (P2)
**Status:** COMPLETE

## P1: Canonical authorize() Resolver (CIRCLE-577)

### Functions Created (5)

| Function | Purpose | Security |
|----------|---------|----------|
| authorize(text, uuid, uuid) | Canonical authorization resolver | SECURITY DEFINER, anon revoked |
| get_my_permissions(uuid) | Returns effective permission set | SECURITY DEFINER, anon revoked |
| is_platform_owner(uuid) | Checks platform_memberships for platform_owner | SECURITY DEFINER, anon revoked |
| is_implementation_officer(uuid) | Checks platform_memberships for implementation_officer | SECURITY DEFINER, anon revoked |
| is_institute_owner(uuid, uuid) | Checks tenant_memberships for institute_owner | SECURITY DEFINER, anon revoked |

### authorize() Resolution Order

1. **service_role** → true (via JWT claims)
2. **platform_owner** → true (all permissions)
3. **platform_admin** → true (platform-level, no tenant context needed)
4. **tenant super_admin** → true (within their tenant)
5. **tenant institute_owner** → true (within their tenant)
6. **role_permissions** → check if tenant_role has requested permission
7. **feature_role_permissions** → check feature-specific grants
8. **Default** → DENY (false)

### is_admin_like() Deprecated

- COMMENT added marking it as DEPRECATED
- Not dropped yet — will be dropped after all callers migrated in P3

## P2: Derived View + Enum Freeze (CIRCLE-578)

### View Created

**v_effective_role** — joins platform_memberships + tenant_memberships to compute effective_role:
- platform_owner → 'platform_owner'
- platform_admin → 'platform_admin'
- implementation_officer → 'implementation_officer'
- institute_owner → 'institute_owner'
- super_admin → 'super_admin'
- other tenant_role → tenant_role
- fallback → profiles.role (legacy)

### Trigger Created

**enforce_role_readonly()** — prevents non-service_role updates to profiles.role:
- service_role can still update (for migrations)
- All other roles get exception: "profiles.role is read-only"

### Backfill Results

| Membership Type | Count | Source |
|----------------|-------|--------|
| platform_owner | 11 | profiles.role = super_admin (P0) |
| platform_admin | 11 | profiles.role = admin (P2) |
| tenant memberships | 87 | Existing memberships (P0) |
| Profiles without membership | 4 | Test profiles without auth.users entries |

### Enum Frozen

**app_role_enum** — COMMENT added: "FROZEN. Do not add new values. platform_owner, platform_admin, institute_owner are handled via platform_memberships and tenant_memberships."

## Jira Issues Completed (37)

- CIRCLE-577 (P1 Epic) + 18 sub-tasks (619-640)
- CIRCLE-578 (P2 Epic) + 15 sub-tasks (641-655)
- CIRCLE-635-638 (P1 caller migration — deferred to P3)

## Health Check Results

| Check | Value | Status |
|-------|-------|--------|
| anon_executable_sd | 0 | PASS |
| anon_executable_non_sd | 0 | PASS |
| for_all_missing_using | 0 | PASS |
| auth_rls_initplan | 286 | Pre-existing (P3 will fix) |

## Next Steps

- **P3 (CIRCLE-579):** RLS Tier Rollout — migrate 506 legacy auth policies + 159 RPC functions to authorize()
- **P4 (CIRCLE-580):** Permission Catalog & Role Catalog — seed from BASE_PERMISSIONS
- **P5 (CIRCLE-581):** Package & Entitlement Refactor
- **P6 (CIRCLE-582):** Frontend Integration
- **P7 (CIRCLE-583):** Multi-Tenant Flag Flip
