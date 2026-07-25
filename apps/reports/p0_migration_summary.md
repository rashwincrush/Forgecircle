# P0 Migration Summary — Platform & Tenant Membership Schema

**Date:** 2026-07-25
**Epic:** CIRCLE-576 (P0)
**Status:** COMPLETE

## Overview

P0 creates the platform-level membership infrastructure for the 4-layer decoupled role architecture. This is the foundation that separates platform administration from tenant-level roles.

## Tables Created (4 new)

### 1. platform_memberships (CIRCLE-587-592)
- **Purpose:** Layer 2 — Platform-level memberships (platform_owner, platform_admin, implementation_officer)
- **Columns:** id, user_id (FK profiles), platform_role (enum), assigned_tenant_id, is_active, granted_by, granted_at, revoked_at, notes, created_at, updated_at
- **RLS:** 4 policies (service_all, owner_all, select_own, admin_select)
- **Seeded:** 11 platform_owner memberships from existing super_admin users
- **Trigger:** trg_platform_memberships_updated_at

### 2. platform_permission_bundles (CIRCLE-593-597)
- **Purpose:** Time-bound platform permission bundles (support, billing, auditor)
- **Columns:** id, user_id, bundle_type (enum), tenant_id, is_active, valid_from, valid_until, granted_by, notes, created_at, updated_at
- **RLS:** 4 policies (service_all, owner_all, admin_select, select_own)
- **Function:** expire_permission_bundles() — auto-expires bundles when valid_until passes

### 3. support_access_sessions (CIRCLE-598-601)
- **Purpose:** Time-boxed break-glass support access sessions
- **Columns:** id, user_id, tenant_id, bundle_id, reason, started_at, expires_at, ended_at, approved_by, is_active, created_at, updated_at
- **RLS:** 4 policies (service_all, owner_all, select_own, tenant_admin_select)
- **Function:** expire_support_sessions() — auto-ends sessions when expires_at passes

### 4. employer_tenant_links (CIRCLE-609-613)
- **Purpose:** Cross-tenant employer identity links
- **Columns:** id, employer_user_id, tenant_id, company_id, is_active, linked_by, linked_at, unlinked_at, notes, created_at, updated_at
- **RLS:** 5 policies (service_all, platform_owner_all, tenant_owner_all, select_own, tenant_select)
- **Seeded:** Existing employer profiles auto-linked to their tenants

## Enum Types Created (3 new)

| Enum | Values | Used By |
|------|--------|---------|
| platform_role_enum | platform_owner, platform_admin, implementation_officer | platform_memberships |
| bundle_type_enum | support, billing, auditor | platform_permission_bundles |
| tenant_role_enum | institute_owner, super_admin, admin, moderator, staff, placement_officer, faculty, student, alumni, employer, recruiter, mentor, viewer | tenant_memberships |
| tenant_status_enum | discovery, implementation, active, suspended, churned, migrated | tenants.status |

## Tables Extended (2)

### tenant_memberships (CIRCLE-602-608)
- Added `tenant_role` column (tenant_role_enum)
- Added `module_scope` column (jsonb, default `["all"]`)
- Backfilled 87 existing memberships from `role` text to `tenant_role` enum
- Old `role` text column kept as DEPRECATED (will be dropped in P2)

### tenants (CIRCLE-614-615)
- Added `status` column (tenant_status_enum, default 'active')

## Functions Created (2)

| Function | Purpose |
|----------|---------|
| expire_permission_bundles() | Auto-expire platform_permission_bundles when valid_until passes |
| expire_support_sessions() | Auto-end support_access_sessions when expires_at passes |

## Jira Issues Completed (25)

- CIRCLE-576 (P0 Epic)
- CIRCLE-587-592 (platform_memberships)
- CIRCLE-593-597 (platform_permission_bundles)
- CIRCLE-598-601 (support_access_sessions)
- CIRCLE-602-608 (tenant_memberships extension)
- CIRCLE-609-613 (employer_tenant_links)
- CIRCLE-614-615 (tenants.status)

## Next Steps

- **P1 (CIRCLE-577):** Create canonical authorize() resolver to replace is_admin_like() and other legacy auth functions
- **P2 (CIRCLE-578):** Migrate profiles.role to derived view, drop deprecated role text column
- **P3 (CIRCLE-579):** RLS Tier Rollout — enforce 4-tier isolation using the new schema
