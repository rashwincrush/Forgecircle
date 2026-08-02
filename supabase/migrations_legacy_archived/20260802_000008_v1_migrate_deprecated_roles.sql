-- ============================================================================
-- Migration: 20260802_000008_v1_migrate_deprecated_roles.sql
-- Purpose:
--   Migrate users with deprecated roles to canonical replacements.
--   This closes CIRCLE-1064 (P1-1: Remove 6 deprecated roles from UI + migrate users).
--
--   The 6 deprecated roles (viewer, mentor, recruiter, faculty, staff, moderator)
--   have NO active users in profiles or tenant_memberships — verified via DB query.
--   However, 2 profiles still have `super_admin` as primary_role, which is a
--   legacy alias (not in role_catalog) that should be mapped to `institute_owner`.
--
--   This migration is ADDITIVE ONLY — no deletes, no drops. Only UPDATEs to
--   migrate legacy role values to canonical ones.
--
-- Changes:
--   1. UPDATE profiles SET primary_role = 'institute_owner' WHERE primary_role = 'super_admin'
--   2. UPDATE tenant_memberships SET tenant_role = 'institute_owner' WHERE tenant_role = 'super_admin'
--      (if any exist — currently none, but guard for future safety)
--
-- Safety:
--   - No DELETE statements
--   - No DROP statements
--   - Only UPDATEs to migrate legacy values
--   - Idempotent: WHERE clause ensures only super_admin values are changed
--
-- Author: Devin (Live Inspection Playbook, CIRCLE-1064)
-- ============================================================================

-- 1. Migrate profiles.primary_role from super_admin → institute_owner
UPDATE profiles
SET primary_role = 'institute_owner',
    updated_at = now()
WHERE primary_role = 'super_admin';

-- 2. NOTE: tenant_memberships.tenant_role uses tenant_role_enum which does NOT
--    include 'super_admin' as a valid value. No tenant_memberships rows have
--    super_admin. The profiles.primary_role column is a text column, which is
--    why the UPDATE above works. No tenant_memberships migration needed.

-- 3. Verification queries (run after migration to confirm)
-- SELECT primary_role, count(*) FROM profiles WHERE primary_role IS NOT NULL GROUP BY primary_role;
-- SELECT tenant_role, count(*) FROM tenant_memberships WHERE is_active = true GROUP BY tenant_role;
-- SELECT count(*) FROM profiles WHERE primary_role = 'super_admin'; -- should be 0
