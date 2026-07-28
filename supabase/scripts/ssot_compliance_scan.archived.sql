-- SSOT Compliance Scan
-- Run this against public to detect deviations from SSOT invariants.
-- Must return zero FAILures before claiming SSOT completion.

-- Helper CTE: tables that contain tenant_id are candidate tenant roots unless
-- they are explicitly classified as global/catalog/lifecycle (no tenant scope).
-- Add exceptions here as the disposition inventory matures.
WITH tenant_id_exception_tables AS (
  SELECT unnest(ARRAY[
    'data_protection_officers',
    'failed_login_attempts',
    'import_batch_rows',
    'onboarding_sessions',
    'parental_consents',
    'platform_permission_bundles',
    'role_assignment_log',
    'security_events',
    'super_admin_role_changes'
  ]) AS table_name
),

checks AS (
  -- 1. No legacy authorization columns on profiles
  SELECT 'legacy_profile_columns' AS check_name,
         COUNT(*) AS violations
  FROM information_schema.columns
  WHERE table_schema IN ('public','forge')
    AND table_name = 'profiles'
    AND column_name IN ('role','is_admin')

  UNION ALL

  -- 2. No generic 'role' column in membership tables (must be platform_role / tenant_role)
  SELECT 'generic_membership_role_column' AS check_name,
         COUNT(*) AS violations
  FROM information_schema.columns
  WHERE table_schema IN ('public','forge')
    AND table_name IN ('platform_memberships','tenant_memberships')
    AND column_name = 'role'

  UNION ALL

  -- 3. No public/forge functions reference legacy role columns
  SELECT 'functions_with_legacy_role_read' AS check_name,
         COUNT(*) AS violations
  FROM pg_proc p
  JOIN pg_namespace n ON n.oid = p.pronamespace
  WHERE n.nspname IN ('public','forge')
    AND p.prokind = 'f'
    AND pg_get_functiondef(p.oid) ~* 'profiles\.role|profiles\.is_admin[^_]|tenant_memberships\.role\b'

  UNION ALL

  -- 4. No RLS policies read legacy role columns
  SELECT 'rls_with_legacy_role_read' AS check_name,
         COUNT(*) AS violations
  FROM pg_policies
  WHERE schemaname IN ('public','forge')
    AND (qual ~* 'profiles\.role|profiles\.is_admin[^_]|tenant_memberships\.role\b'
         OR with_check ~* 'profiles\.role|profiles\.is_admin[^_]|tenant_memberships\.role\b')

  UNION ALL

  -- 5. No storage policies read legacy role columns
  SELECT 'storage_policy_with_legacy_role_read' AS check_name,
         COUNT(*) AS violations
  FROM pg_policies
  WHERE schemaname = 'storage'
    AND (qual ~* 'profiles\.role|profiles\.is_admin[^_]|tenant_memberships\.role\b'
         OR with_check ~* 'profiles\.role|profiles\.is_admin[^_]|tenant_memberships\.role\b')

  UNION ALL

  -- 6. SECURITY DEFINER functions in public/forge use safe explicit search path
  -- Acceptable: public/auth/extensions/pg_temp, public/pg_temp, empty, forge/..., pg_catalog-only
  SELECT 'security_definer_unsafe_search_path' AS check_name,
         COUNT(*) AS violations
  FROM pg_proc p
  JOIN pg_namespace n ON n.oid = p.pronamespace
  WHERE n.nspname IN ('public','forge')
    AND p.prosecdef = true
    AND p.prokind = 'f'
    AND NOT (
      pg_get_functiondef(p.oid) ~* 'SET\s+search_path\s+(TO|IS|=)\s*''(public|forge)''\s*,?\s*''auth''\s*,?\s*''extensions''\s*,?\s*''pg_temp'''
      OR pg_get_functiondef(p.oid) ~* 'SET\s+search_path\s+(TO|IS|=)\s*''(public|forge)''\s*,?\s*''pg_temp'''
      OR pg_get_functiondef(p.oid) ~* 'SET\s+search_path\s+(TO|IS|=)\s*''pg_catalog'''
      OR pg_get_functiondef(p.oid) ~* 'SET\s+search_path\s+(TO|IS|=)\s*''''' -- empty search_path
    )

  UNION ALL

  -- 7. Every RLS-enabled table has at least one policy
  SELECT 'rls_enabled_no_policy' AS check_name,
         COUNT(*) AS violations
  FROM pg_class c
  JOIN pg_namespace n ON n.oid = c.relnamespace
  WHERE n.nspname = 'public'
    AND c.relkind = 'r'
    AND c.relrowsecurity = true
    AND NOT EXISTS (
      SELECT 1 FROM pg_policies p
      WHERE p.schemaname = n.nspname AND p.tablename = c.relname
    )

  UNION ALL

  -- 8. Every tenant-scoped root table has tenant_id NOT NULL
  -- Excludes tables classified as global/catalog/lifecycle (see disposition inventory).
  SELECT 'tenant_root_nullable_tenant_id' AS check_name,
         COUNT(*) AS violations
  FROM pg_class c
  JOIN pg_namespace n ON n.oid = c.relnamespace
  JOIN pg_attribute a ON a.attrelid = c.oid
  WHERE n.nspname = 'public'
    AND c.relkind = 'r'
    AND a.attname = 'tenant_id'
    AND a.attnum > 0
    AND NOT a.attnotnull
    AND NOT EXISTS (
      SELECT 1 FROM tenant_id_exception_tables e WHERE e.table_name = c.relname
    )

  UNION ALL

  -- 9. No anon execute on functions (except event triggers)
  SELECT 'anon_executable_function' AS check_name,
         COUNT(*) AS violations
  FROM pg_proc p
  JOIN pg_namespace n ON n.oid = p.pronamespace
  WHERE n.nspname = 'public'
    AND p.prokind = 'f'
    AND has_function_privilege('anon', p.oid, 'execute')
    AND p.prorettype <> 'event_trigger'::regtype

  UNION ALL

  -- 10. public_legacy inaccessible to application roles
  SELECT 'public_legacy_app_accessible' AS check_name,
         COUNT(*) AS violations
  FROM information_schema.table_privileges
  WHERE table_schema = 'public_legacy'
    AND grantee IN ('anon','authenticated')

  UNION ALL

  -- 11. get_app_context uses tenant_entitlements/package_features/feature_catalog
  SELECT 'get_app_context_uses_entitlements' AS check_name,
         CASE
           WHEN EXISTS (
             SELECT 1 FROM pg_proc p
             JOIN pg_namespace n ON n.oid = p.pronamespace
             WHERE n.nspname = 'public' AND p.proname = 'get_app_context'
               AND pg_get_functiondef(p.oid) ~* 'tenant_entitlements.*package_features.*feature_catalog'
           ) THEN 0
           ELSE 1
         END AS violations

  UNION ALL

  -- 12. can_access_feature uses canonical membership/entitlement tables
  SELECT 'can_access_feature_uses_canonical' AS check_name,
         CASE
           WHEN EXISTS (
             SELECT 1 FROM pg_proc p
             JOIN pg_namespace n ON n.oid = p.pronamespace
             WHERE n.nspname = 'public' AND p.proname = 'can_access_feature'
               AND pg_get_functiondef(p.oid) ~* 'tenant_memberships|platform_memberships|tenant_entitlements|package_features'
           ) THEN 0
           ELSE 1
         END AS violations

  UNION ALL

  -- 13. No legacy role functions remain in public/forge
  SELECT 'legacy_role_functions_exist' AS check_name,
         COUNT(*) AS violations
  FROM pg_proc p
  JOIN pg_namespace n ON n.oid = p.pronamespace
  WHERE n.nspname IN ('public','forge')
    AND p.prokind = 'f'
    AND p.proname IN ('derive_legacy_role','sync_profile_role','admin_set_user_role_legacy','set_user_role_legacy')
)
SELECT check_name, violations,
       CASE WHEN violations = 0 THEN 'PASS' ELSE 'FAIL' END AS status
FROM checks
ORDER BY check_name;
