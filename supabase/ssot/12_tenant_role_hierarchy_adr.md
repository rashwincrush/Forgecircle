# Architecture Decision: Tenant Role Hierarchy

**Status:** APPROVED — Option 2 selected by Ashwin on 2026-07-26
**Date:** 2026-07-26
**Raised by:** Ashwin's Phase 0B audit (item 6)
**Decided by:** Ashwin (founder)

## Decision

**Option 2: `institute_owner > tenant_admin > admin`**

```
institute_owner
    ↓
tenant_admin
    ↓
admin
```

This is the canonical SSOT tenant role hierarchy for ForgeCircle.

## Why Option 2

### Why not Option 1 (`institute_owner > super_admin > admin`)

`super_admin` is the legacy label causing platform-versus-tenant ambiguity throughout the system. The migration is already rewriting frontend guards, RLS helpers, Edge Functions, RPCs, role mappings, and feature permissions. Keeping that label buys little compatibility and perpetuates the exact naming confusion this migration is intended to remove.

### Why not Option 3 (`institute_owner > tenant_admin`)

The live feature permission matrix distinguishes `admin` from `super_admin`, so collapsing them discards a real least-privilege boundary without evidence that the distinction is unnecessary. It would also turn every current limited admin into a broad tenant administrator.

### Why Option 2 preserves security meaning

```
institute_owner
  - institutional ownership and governance
  - ownership transfer
  - assign/revoke tenant_admin
  - owner-only tenant lifecycle decisions
  - explicit authority over tenant-wide configuration
  - no automatic platform authority

tenant_admin
  - renamed from legacy tenant super_admin
  - broad operational authority inside one tenant
  - manages users, programs, placement, content, operational settings
  - cannot transfer ownership
  - cannot grant institute_owner
  - cannot obtain platform permissions through tenant membership

admin
  - delegated/limited tenant administration
  - permission set explicitly smaller than tenant_admin
  - cannot assign tenant_admin or institute_owner
  - no platform authority
```

Platform authority remains entirely independent:

```
platform_owner
platform_admin
implementation_officer
```

A user may hold both a platform role and tenant role, but neither role scope implies the other.

## Approved role migrations (target-only)

| Current authority source | Target SSOT authority |
|---|---|
| `tenant_memberships.tenant_role = 'super_admin'` | `tenant_memberships.tenant_role = 'tenant_admin'` |
| `tenant_memberships.tenant_role = 'admin'` | `tenant_memberships.tenant_role = 'admin'` |
| `tenant_memberships.tenant_role = 'institute_owner'` | `tenant_memberships.tenant_role = 'institute_owner'` |
| Legacy `profiles.role = 'super_admin'` | Never migrate as authority; use approved membership/ownership mapping only |
| `role_catalog` tenant `super_admin` entry | Rename/recreate as `tenant_admin` |
| Legacy feature grant for `super_admin` | Grant to `tenant_admin` |
| Legacy feature grant for `admin` | Grant to `admin` |
| `platform_owner` / `platform_admin` | Remain platform memberships only |

## Permission-model rules

**Do not make hierarchy comparisons the authorization model.**

The target must use explicit permissions:

```sql
has_tenant_permission(tenant_id, permission_key)
has_platform_permission(permission_key)
```

Example permission keys:

```
tenant.owner.transfer
tenant.owner.assign
tenant.members.manage
tenant.members.assign_admin
tenant.members.assign_tenant_admin
tenant.placement.manage
tenant.settings.manage
tenant.content.moderate
platform.tenants.manage
platform.packages.manage
platform.entitlements.manage
platform.support.access
```

### Owner constraints defined explicitly

```
institute_owner:
  may grant/revoke tenant_admin
  may transfer tenant ownership
  may manage tenant governance

tenant_admin:
  may manage operations
  may assign lower tenant roles permitted by policy
  may not grant institute_owner
  may not transfer ownership

admin:
  receives only explicitly granted operational permissions
  may not assign tenant_admin or institute_owner
```

This avoids recreating the existing problem under new names.

## Role-assignment policy matrix

| Assignor | May assign | May NOT assign |
|---|---|---|
| `institute_owner` | `tenant_admin`, `admin`, and lower tenant roles | — |
| `tenant_admin` | `admin` and approved lower tenant roles | `institute_owner`, `tenant_admin` |
| `admin` | Only explicitly permitted lower tenant roles | `institute_owner`, `tenant_admin` |
| No tenant role | — | Any tenant role |
| Platform membership alone | — | Tenant ownership or any tenant role |

## Phase B authorization-contract migration order

Phase B must begin with the authorization kernel, NOT with copying 217 "migrate as-is" tables or 695 "M-ASIS" functions. All domain modules must depend on the authorization kernel rather than bring legacy role logic into `forgecircle_ssot`.

1. Target enums and canonical role catalog
2. Canonical permission catalog and role-permission matrix
3. Explicit feature-permission requirements
4. Target platform and tenant membership tables
5. Canonical permission helper contract (`has_tenant_permission`, `has_platform_permission`)
6. Role-assignment hierarchy and audit rules
7. Two-tenant plus role-assignment test fixtures

## Important correction to replacement inventories

The corrected manifests recommend replacements such as `is_admin_like(auth.uid())` for many target functions and policies. **This is acceptable only as a temporary classification label, not as the final SSOT authorization contract.**

`is_admin_like()` is still role-bundling logic. In the target schema, Phase B must convert each privileged action to the narrowest permission check:

```sql
-- TARGET (correct):
has_tenant_permission(current_tenant_id(), 'placement.manage')

-- NOT (incorrect for target):
is_admin_like(auth.uid())
```

Use platform checks only for truly platform-scoped actions:

```sql
-- TARGET (correct):
has_platform_permission('platform.smtp.configure')

-- NOT (incorrect for target):
is_admin_like(auth.uid())
```

Role helpers (`is_admin_like`, `is_super_admin`, `fc_is_*`) are retained only as transitional source-schema analysis tools, never as the target SSOT authorization boundary.
