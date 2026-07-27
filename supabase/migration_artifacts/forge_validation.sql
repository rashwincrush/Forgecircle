-- forge validation checks
-- Run this after forge_schema.sql and forge_data_migration.sql against the forge schema.
-- All checks must return PASS before cutover.

WITH checks AS (
  -- 1. No legacy authorization columns on profiles in forge
  SELECT 'legacy_profile_columns' AS check_name,
         COUNT(*) AS violations
  FROM information_schema.columns
  WHERE table_schema = 'forge'
    AND table_name = 'profiles'
    AND column_name IN ('role','is_admin')

  UNION ALL

  -- 2. No generic 'role' column in membership tables
  SELECT 'generic_membership_role_column' AS check_name,
         COUNT(*) AS violations
  FROM information_schema.columns
  WHERE table_schema = 'forge'
    AND table_name IN ('platform_memberships','tenant_memberships')
    AND column_name = 'role'

  UNION ALL

  -- 3. No functions reference legacy role columns
  SELECT 'functions_with_legacy_role_read' AS check_name,
         COUNT(*) AS violations
  FROM pg_proc p
  JOIN pg_namespace n ON n.oid = p.pronamespace
  WHERE n.nspname = 'forge'
    AND p.prokind = 'f'
    AND pg_get_functiondef(p.oid) ~* 'profiles\.role|profiles\.is_admin[^_]|tenant_memberships\.role\b'

  UNION ALL

  -- 4. No RLS policies read legacy role columns
  SELECT 'rls_with_legacy_role_read' AS check_name,
         COUNT(*) AS violations
  FROM pg_policies
  WHERE schemaname = 'forge'
    AND (qual ~* 'profiles\.role|profiles\.is_admin[^_]|tenant_memberships\.role\b'
         OR with_check ~* 'profiles\.role|profiles\.is_admin[^_]|tenant_memberships\.role\b')

  UNION ALL

  -- 5. SECURITY DEFINER functions use hardened search path
  SELECT 'security_definer_unsafe_search_path' AS check_name,
         COUNT(*) AS violations
  FROM pg_proc p
  JOIN pg_namespace n ON n.oid = p.pronamespace
  WHERE n.nspname = 'forge'
    AND p.prosecdef = true
    AND p.prokind = 'f'
    AND NOT (
      pg_get_functiondef(p.oid) ~* 'SET\s+search_path\s+(TO|IS|=)\s*''forge''\s*,?\s*''auth''\s*,?\s*''extensions''\s*,?\s*''pg_temp'''
      OR pg_get_functiondef(p.oid) ~* 'SET\s+search_path\s+(TO|IS|=)\s*''forge''\s*,?\s*''pg_temp'''
      OR pg_get_functiondef(p.oid) ~* 'SET\s+search_path\s+(TO|IS|=)\s*''pg_catalog'''
      OR pg_get_functiondef(p.oid) ~* 'SET\s+search_path\s+(TO|IS|=)\s*''''' 
    )

  UNION ALL

  -- 6. Every RLS-enabled forge table has policy coverage
  SELECT 'rls_enabled_no_policy' AS check_name,
         COUNT(*) AS violations
  FROM pg_class c
  JOIN pg_namespace n ON n.oid = c.relnamespace
  WHERE n.nspname = 'forge'
    AND c.relkind = 'r'
    AND c.relrowsecurity = true
    AND NOT EXISTS (
      SELECT 1 FROM pg_policies p
      WHERE p.schemaname = n.nspname AND p.tablename = c.relname
    )

  UNION ALL

  -- 7. Tenant roots have tenant_id NOT NULL in forge
  SELECT 'tenant_root_nullable_tenant_id' AS check_name,
         COUNT(*) AS violations
  FROM pg_class c
  JOIN pg_namespace n ON n.oid = c.relnamespace
  JOIN pg_attribute a ON a.attrelid = c.oid
  WHERE n.nspname = 'forge'
    AND c.relkind = 'r'
    AND a.attname = 'tenant_id'
    AND a.attnum > 0
    AND NOT a.attnotnull

  UNION ALL

  -- 8. Source/target row counts match (or exceptions approved)
  SELECT 'source_target_row_count_mismatch' AS check_name,
         COUNT(*) AS violations
  FROM (
    SELECT 'profiles' AS tbl, (SELECT COUNT(*) FROM public_legacy.profiles) AS src, (SELECT COUNT(*) FROM forge.profiles) AS tgt
    UNION ALL
    SELECT 'tenants', (SELECT COUNT(*) FROM public_legacy.tenants), (SELECT COUNT(*) FROM forge.tenants)
    UNION ALL
    SELECT 'platform_memberships', (SELECT COUNT(*) FROM public_legacy.platform_memberships), (SELECT COUNT(*) FROM forge.platform_memberships)
    UNION ALL
    SELECT 'tenant_memberships', (SELECT COUNT(*) FROM public_legacy.tenant_memberships), (SELECT COUNT(*) FROM forge.tenant_memberships)
    UNION ALL
    SELECT 'role_catalog', (SELECT COUNT(*) FROM public_legacy.role_catalog), (SELECT COUNT(*) FROM forge.role_catalog)
    UNION ALL
    SELECT 'permission_catalog', (SELECT COUNT(*) FROM public_legacy.permission_catalog), (SELECT COUNT(*) FROM forge.permission_catalog)
    UNION ALL
    SELECT 'role_permissions', (SELECT COUNT(*) FROM public_legacy.role_permissions), (SELECT COUNT(*) FROM forge.role_permissions)
  ) x
  WHERE src <> tgt
)
SELECT check_name, violations,
       CASE WHEN violations = 0 THEN 'PASS' ELSE 'FAIL' END AS status
FROM checks
ORDER BY check_name;
