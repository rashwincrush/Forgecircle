-- ============================================================================
-- Migration: 20260802_000001_v1_add_platform_support_role.sql
-- Purpose:
--   Add platform_support as the 6th canonical platform role (13th canonical
--   role overall). This role is for support agents who need tenant view-as
--   (impersonation) access to reproduce issues — but must NEVER download,
--   upload, export, or import any data.
--
--   This migration is ADDITIVE ONLY. It does not modify or delete any
--   existing role, permission, or enum value.
--
-- Changes:
--   1. ALTER TYPE platform_role_enum ADD VALUE 'platform_support'
--   2. INSERT INTO role_catalog — platform_support role definition
--   3. INSERT INTO permission_catalog — platform.impersonation.start
--      (platform.support.access already exists)
--   4. INSERT INTO role_permissions — grant platform_support:
--      - platform.support.access
--      - platform.impersonation.start
--
-- Safety:
--   - No DELETE statements
--   - No DROP statements
--   - No ALTER on existing enum values
--   - Idempotent: uses IF NOT EXISTS / ON CONFLICT guards
--
-- Author: Devin (forge-router routed, FounderCTO persona)
-- ============================================================================

-- 1. Add platform_support to the platform_role_enum
-- ALTER TYPE ... ADD VALUE is safe and additive.
-- Note: ADD VALUE cannot run inside a transaction block in older PG.
-- Supabase handles this via apply_migration.
ALTER TYPE platform_role_enum ADD VALUE IF NOT EXISTS 'platform_support';

-- 2. Insert platform_support into role_catalog
-- Using ON CONFLICT to make this idempotent.
-- The name column has a unique constraint.
INSERT INTO role_catalog (id, name, display_name, description, layer, is_platform_role, is_tenant_role, is_persona, priority, is_deprecated)
SELECT
  gen_random_uuid(),
  'platform_support',
  'Platform Support',
  'Support agents who reproduce tenant issues via consent-based view-as. No data upload/download/export/import. Read-only tenant access with real-time revocation.',
  'platform',
  true,
  false,
  false,
  36,
  false
WHERE NOT EXISTS (
  SELECT 1 FROM role_catalog WHERE name = 'platform_support'
);

-- 3. Insert platform.impersonation.start into permission_catalog
-- platform.support.access already exists (id: b364462a-3efd-4757-ad01-20fd238e841a)
INSERT INTO permission_catalog (id, name, description, category, is_platform_level, is_tenant_level, is_feature_use, is_lifecycle)
SELECT
  gen_random_uuid(),
  'platform.impersonation.start',
  'Start a consent-based tenant view-as (impersonation) session',
  'platform',
  true,
  false,
  false,
  false
WHERE NOT EXISTS (
  SELECT 1 FROM permission_catalog WHERE name = 'platform.impersonation.start'
);

-- 4. Grant permissions to platform_support role
-- platform.support.access
INSERT INTO role_permissions (role_id, permission_id)
SELECT rc.id, pc.id
FROM role_catalog rc, permission_catalog pc
WHERE rc.name = 'platform_support'
  AND pc.name = 'platform.support.access'
  AND NOT EXISTS (
    SELECT 1 FROM role_permissions rp
    WHERE rp.role_id = rc.id AND rp.permission_id = pc.id
  );

-- platform.impersonation.start
INSERT INTO role_permissions (role_id, permission_id)
SELECT rc.id, pc.id
FROM role_catalog rc, permission_catalog pc
WHERE rc.name = 'platform_support'
  AND pc.name = 'platform.impersonation.start'
  AND NOT EXISTS (
    SELECT 1 FROM role_permissions rp
    WHERE rp.role_id = rc.id AND rp.permission_id = pc.id
  );

-- Verification queries (run after migration to confirm)
-- SELECT * FROM role_catalog WHERE name = 'platform_support';
-- SELECT rc.name, pc.name FROM role_permissions rp JOIN role_catalog rc ON rp.role_id = rc.id JOIN permission_catalog pc ON rp.permission_id = pc.id WHERE rc.name = 'platform_support';
-- SELECT t.typname, e.enumlabel FROM pg_type t JOIN pg_enum e ON t.oid = e.enumtypid WHERE t.typname = 'platform_role_enum' ORDER BY e.enumsortorder;
