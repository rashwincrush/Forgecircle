# P3 + P4 Migration Summary — RLS Tier Rollout + Permission/Role Catalog

**Date:** 2026-07-25
**Epics:** CIRCLE-579 (P3) + CIRCLE-580 (P4)
**Status:** COMPLETE

## P3: RLS Tier Rollout (CIRCLE-579)

### Approach: Legacy Auth Function Redefinition

Instead of dropping and recreating 506 RLS policies and 159 RPC functions (which would break dependent objects), all 11 legacy auth functions were **redefined in place** to use the new `platform_memberships` and `tenant_memberships` tables.

### Functions Redefined (11)

| Function | Old Behavior | New Behavior |
|----------|-------------|--------------|
| is_super_admin() | profiles.role = 'super_admin' | platform_memberships.platform_owner |
| is_super_admin(uid) | profiles.role = 'super_admin' | platform_memberships.platform_owner |
| is_platform_admin(uid) | profiles.role IN ('super_admin','admin') | platform_memberships IN (platform_owner, platform_admin) |
| is_tenant_admin() | tenant_memberships.role IN ('admin','super_admin') | tenant_memberships.tenant_role IN (super_admin, institute_owner, admin) |
| is_admin_like() | profiles.role IN ('admin','super_admin','placement_officer') | platform OR tenant admin via membership tables |
| is_admin_like(uid) | Same as above | Same via membership tables |
| app_is_admin_of(uid) | profiles.role check | platform + tenant membership check |
| app_is_admin() | Delegates to app_is_admin_of | Unchanged (delegation) |
| fc_is_admin() | Delegates to app_is_admin_of | Unchanged (delegation) |
| fc_is_admin(uid) | Delegates to app_is_admin_of | Unchanged (delegation) |
| is_admin(uid) | profiles.role check | Delegates to app_is_admin_of |

### Impact

- **506 RLS policies** automatically use new membership tables
- **159 RPC functions** automatically use new membership tables
- **0 policies dropped/recreated** — no dependent object breakage
- All functions remain SECURITY DEFINER
- anon EXECUTE revoked on enforce_role_readonly (P22 pattern fix)

### Health Checks

| Check | Value | Status |
|-------|-------|--------|
| anon_executable_sd | 0 | PASS |
| anon_executable_non_sd | 0 | PASS |
| for_all_missing_using | 0 | PASS |
| placement_officer_in_is_admin_like | 1 | PASS |

## P4: Permission Catalog & Role Catalog (CIRCLE-580)

### Tables Created (2)

#### permission_catalog
- Columns: id, name, description, category, is_platform_level, is_tenant_level, is_feature_use, is_lifecycle
- Seeded from existing permissions table
- RLS: service_all + select_all (authenticated)

#### role_catalog
- Columns: id, name, display_name, description, layer, is_platform_role, is_tenant_role, is_persona, priority
- Seeded with 16 roles from 4-layer model:
  - Platform: platform_owner, platform_admin, implementation_officer
  - Tenant: institute_owner, super_admin, admin, moderator, staff, placement_officer, faculty, student, alumni, employer, recruiter, mentor, viewer

### RPC Created

**get_app_context()** — Shared app-context RPC for web + mobile:
- Returns: user_id, platform_role, tenant_id, tenant_name, tenant_status, tenant_role, permissions, entitlements, entitlement_version
- SECURITY DEFINER, anon revoked
- entitlement_version for cache invalidation

### Entitlement Model

- **authorize()** handles lifecycle/auth decisions only
- **get_app_context()** handles feature-use entitlements
- **can_access_feature()** merges base + add-ons + overrides

## Jira Issues Completed (28)

- P3 Epic (CIRCLE-579) + 14 sub-tasks (656-669)
- P4 Epic (CIRCLE-580) + 6 sub-tasks (670-675)
- P4/P5 cross-cutting (679-684)

## Next Steps

- **P5 (CIRCLE-581):** Package & Entitlement Refactor
- **P6 (CIRCLE-582):** Frontend Integration (PermissionMatrixViewer, derivePermissions, getRoleHomePath)
- **P7 (CIRCLE-583):** Multi-Tenant Flag Flip
