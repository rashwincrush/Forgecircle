-- Migration: archive_deprecated_roles
-- Applied: 2026-08-06 16:00:00 via Supabase MCP apply_migration
-- Purpose: Move 6 deprecated roles (moderator, staff, faculty, recruiter, mentor, viewer)
--          from role_catalog to role_catalog_archive so they never appear in any list.
-- Verified: 6 rows in archive, 13 rows remaining in role_catalog (all is_deprecated=false)

-- Step 1: Create role_catalog_archive table
CREATE TABLE IF NOT EXISTS role_catalog_archive (
  id uuid PRIMARY KEY,
  name text NOT NULL,
  display_name text,
  description text,
  layer text NOT NULL DEFAULT 'tenant',
  priority integer NOT NULL DEFAULT 200,
  is_deprecated boolean NOT NULL DEFAULT true,
  deprecated_at timestamptz NOT NULL DEFAULT now(),
  deprecated_by text NOT NULL DEFAULT 'system',
  archived_at timestamptz NOT NULL DEFAULT now()
);

-- Step 2: Move 6 deprecated roles into archive
INSERT INTO role_catalog_archive (id, name, display_name, description, layer, priority, is_deprecated, deprecated_at, deprecated_by)
SELECT id, name, display_name, description, layer, priority, is_deprecated, now(), 'ashwin'
FROM role_catalog
WHERE is_deprecated = true;

-- Step 3: Delete deprecated roles from role_catalog
DELETE FROM role_catalog WHERE is_deprecated = true;

-- Step 4: Add RLS to archive table (admin-only)
ALTER TABLE role_catalog_archive ENABLE ROW LEVEL SECURITY;
CREATE POLICY role_catalog_archive_admin_only ON role_catalog_archive
  FOR ALL USING (is_platform_admin() OR is_admin_like())
  WITH CHECK (is_platform_admin());

-- Step 5: Grant access
GRANT SELECT ON role_catalog_archive TO authenticated;
