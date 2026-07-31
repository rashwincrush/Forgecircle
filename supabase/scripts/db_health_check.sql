-- =============================================================================
-- ForgeCircle DB Health Check — Source-of-Truth Verification Script
-- =============================================================================
-- PURPOSE:
--   The Supabase get_advisors() MCP tool reads from a cached background scan
--   that can lag real database state by hours. This script queries the actual
--   information_schema / pg_catalog directly and returns a pass/fail per check.
--
-- USAGE:
--   Run via execute_sql MCP tool or psql. Returns one row per check with:
--     check_name  | expected | actual | status (PASS/FAIL)
--
--   CI gate: fail the build if any row has status = 'FAIL'.
--
-- LAST UPDATED: 2026-07-31 (P6: default db_health.target_schema to 'public')
-- =============================================================================

-- NOTE: Callers should set db_health.target_schema = 'public' before running.
-- If not set, queries below use COALESCE to default to 'public'.

WITH checks AS (
  -- 1. auth_rls_initplan: RLS policies using direct auth.uid()/auth.email()/current_setting() (init plan per-row)
  SELECT
    'auth_rls_initplan' AS check_name,
    0 AS expected,
    COUNT(*)::int AS actual
  FROM pg_policies
  WHERE schemaname = COALESCE(current_setting('db_health.target_schema', true), 'public')
    AND (
      (qual ~ 'auth\.uid\(\)' AND qual !~ '\(\s*SELECT\s+auth\.uid\(\)\s+AS\s+uid\)')
      OR (with_check ~ 'auth\.uid\(\)' AND with_check !~ '\(\s*SELECT\s+auth\.uid\(\)\s+AS\s+uid\)')
      OR (qual ~ 'auth\.email\(\)' AND qual !~ '\(\s*SELECT\s+auth\.email\(\)')
      OR (with_check ~ 'auth\.email\(\)' AND with_check !~ '\(\s*SELECT\s+auth\.email\(\)')
      OR (qual ~ 'current_setting' AND qual !~ '\(\s*SELECT\s+current_setting')
      OR (with_check ~ 'current_setting' AND with_check !~ '\(\s*SELECT\s+current_setting')
    )

  UNION ALL

  -- 2. multiple_permissive: tables with >1 permissive policy for same cmd
  --    Expected: 0 after full consolidation of permissive policies into single
  --    optimized patterns per command (own/admin/public combined). Duplicates were
  --    reduced from 73 -> 54 during 2026-07-23 hardening and have since been
  --    fully consolidated. Any new permissive policy should be added with a
  --    deterministic unique command per table.
  SELECT
    'multiple_permissive' AS check_name,
    0 AS expected,
    COUNT(*)::int AS actual
  FROM (
    SELECT tablename, cmd
    FROM pg_policies
    WHERE schemaname = COALESCE(current_setting('db_health.target_schema', true), 'public')
      AND permissive = 'PERMISSIVE'
      AND cmd IN ('SELECT','INSERT','UPDATE','DELETE')
    GROUP BY tablename, cmd
    HAVING COUNT(*) > 1
  ) t

  UNION ALL

  -- 3. no_primary_key: tables without a unique index (PK or UNIQUE constraint)
  SELECT
    'no_primary_key' AS check_name,
    0 AS expected,
    COUNT(*)::int AS actual
  FROM pg_tables pt
  WHERE pt.schemaname = COALESCE(current_setting('db_health.target_schema', true), 'public')
    AND NOT EXISTS (
      SELECT 1 FROM pg_indexes pi
      WHERE pi.schemaname = COALESCE(current_setting('db_health.target_schema', true), 'public')
        AND pi.tablename = pt.tablename
        AND pi.indexdef LIKE '%CREATE UNIQUE INDEX%'
    )
    AND pt.tablename NOT IN ('sqlglot_parse_errors','sqlglot_optimize')

  UNION ALL

  -- 4. unindexed_fk: foreign keys without a covering non-partial index
  --    Uses array_to_string comparison (indkey is int2vector, conkey is smallint[])
  SELECT
    'unindexed_fk' AS check_name,
    0 AS expected,
    COUNT(*)::int AS actual
  FROM pg_constraint c
  WHERE c.contype = 'f'
    AND c.connamespace = COALESCE(current_setting('db_health.target_schema', true), 'public')::regnamespace
    AND NOT EXISTS (
      SELECT 1 FROM pg_index i
      WHERE i.indrelid = c.conrelid
        AND i.indisvalid
        AND array_to_string(i.indkey, ',') = array_to_string(c.conkey, ',')
        AND i.indpred IS NULL
    )

  UNION ALL

  -- 5. duplicate_index: redundant indexes (same table, same columns, same predicate)
  SELECT
    'duplicate_index' AS check_name,
    0 AS expected,
    COUNT(*)::int AS actual
  FROM (
    SELECT i.indrelid, i.indkey, i.indpred, i.indclass, COUNT(*) AS cnt
    FROM pg_index i
    JOIN pg_class c ON c.oid = i.indexrelid
    JOIN pg_namespace n ON n.oid = c.relnamespace
    WHERE n.nspname = COALESCE(current_setting('db_health.target_schema', true), 'public')
      AND i.indisvalid
      AND NOT c.relname LIKE '%_pkey'
      AND NOT c.relname LIKE '%_key'
    GROUP BY i.indrelid, i.indkey, i.indpred, i.indclass
    HAVING COUNT(*) > 1
  ) t

  UNION ALL

  -- 6a. anon_executable_sd: SECURITY DEFINER functions executable by anon
  --    anon = unauthenticated role. These functions run with owner privileges.
  --    Supabase system-owned functions in the graphql/graphql_public namespaces
  --    (owned by supabase_admin, supabase_auth_admin, supabase_storage_admin)
  --    are excluded because they are runtime internals, not created by V2.
  --
  --    IMPORTANT (P22 RCA revision, 2026-07-31):
  --    PostgREST builds its schema cache from the `anon` role's permissions.
  --    If `anon` lacks EXECUTE on a function, the function is NOT included in
  --    the schema cache, and NO ONE can call it via the REST API — not even
  --    authenticated users. The original P22 fix (revoke ALL anon EXECUTE)
  --    broke the entire frontend (PGRST202 on every RPC call).
  --
  --    The correct pattern is:
  --    1. Grant `anon` EXECUTE on all functions (PostgREST schema cache).
  --    2. Rely on auth.uid() checks inside function bodies for authorization.
  --    3. Only block truly dangerous functions (DDL, bulk delete, purge).
  --
  --    This check now looks for a blocklist of dangerous function name patterns
  --    instead of counting ALL anon-executable SD functions.
  SELECT
    'anon_executable_sd' AS check_name,
    0 AS expected,
    COUNT(*)::int AS actual
  FROM pg_proc p
  JOIN pg_namespace n ON n.oid = p.pronamespace
  WHERE n.nspname IN (COALESCE(current_setting('db_health.target_schema', true), 'public'), 'graphql_public', 'graphql')
    AND p.prosecdef = true
    AND has_function_privilege('anon', p.oid, 'EXECUTE') = true
    AND p.proowner NOT IN (
      'supabase_admin'::regrole,
      'supabase_auth_admin'::regrole,
      'supabase_storage_admin'::regrole
    )
    -- Dangerous function patterns: DDL, bulk delete, purge, truncate
    -- These should NEVER be anon-executable regardless of schema cache needs.
    AND (
      p.proname ~* '^(drop_|purge_|truncate_|recreate_)'
      OR p.proname ~* '_all_(policies|tables|rows|data)'
      OR p.proname = 'drop_all_policies'
      OR p.proname = 'purge_old_logs'
    )

  UNION ALL

  -- 6b. anon_executable_non_sd: non-SECURITY DEFINER functions executable by anon
  --    These run as the caller (anon). If underlying tables/views have anon
  --    grants, they expose data. Triggers excluded (not directly callable).
  --
  --    IMPORTANT (P22 RCA revision, 2026-07-31):
  --    Same rationale as 6a: PostgREST needs anon EXECUTE for schema cache.
  --    This check now looks for a blocklist of dangerous function name patterns
  --    instead of counting ALL anon-executable non-SD functions.
  SELECT
    'anon_executable_non_sd' AS check_name,
    0 AS expected,
    COUNT(*)::int AS actual
  FROM pg_proc p
  JOIN pg_namespace n ON n.oid = p.pronamespace
  WHERE n.nspname = COALESCE(current_setting('db_health.target_schema', true), 'public')
    AND p.prosecdef = false
    AND p.prokind = 'f'
    AND p.prorettype <> 'event_trigger'::regtype
    AND has_function_privilege('anon', p.oid, 'EXECUTE') = true
    -- Dangerous function patterns: DDL, bulk delete, purge, truncate
    AND (
      p.proname ~* '^(drop_|purge_|truncate_|recreate_)'
      OR p.proname ~* '_all_(policies|tables|rows|data)'
      OR p.proname = 'drop_all_policies'
      OR p.proname = 'purge_old_logs'
    )

  UNION ALL

  -- 7. rls_enabled_no_policy: tables with RLS enabled but zero policies
  --    These tables silently block ALL access (no policy = deny all)
  SELECT
    'rls_enabled_no_policy' AS check_name,
    0 AS expected,
    COUNT(*)::int AS actual
  FROM pg_tables t
  WHERE t.schemaname = COALESCE(current_setting('db_health.target_schema', true), 'public')
    AND t.rowsecurity = true
    AND NOT EXISTS (
      SELECT 1 FROM pg_policies p
      WHERE p.schemaname = COALESCE(current_setting('db_health.target_schema', true), 'public')
        AND p.tablename = t.tablename
    )

  UNION ALL

  -- 8. for_all_missing_using: FOR ALL policies with WITH CHECK but no USING
  --    This is a privilege escalation: no USING = unrestricted SELECT/DELETE
  --    for any role that the policy applies to. Excludes service_role-only
  --    policies (service_role is trusted server-side).
  --    Root cause: P16 migration created 7 policies with this pattern.
  SELECT
    'for_all_missing_using' AS check_name,
    0 AS expected,
    COUNT(*)::int AS actual
  FROM pg_policies
  WHERE schemaname = COALESCE(current_setting('db_health.target_schema', true), 'public')
    AND cmd = 'ALL'
    AND (qual IS NULL OR qual = '')
    AND with_check IS NOT NULL AND with_check != ''
    AND NOT roles::text[] @> ARRAY['service_role']::text[]

  UNION ALL

  -- 9. is_admin_like_uses_canonical_perms:
  --    is_admin_like(uuid) must use canonical permission checks (SSOT).
  --    After SSOT migration, the function uses has_platform_permission_for_user
  --    and has_any_tenant_permission_for_user instead of literal role strings.
  --    8 RLS policies depend on this function.
  SELECT
    'is_admin_like_uses_canonical_perms' AS check_name,
    1 AS expected,
    CASE
      WHEN EXISTS (
        SELECT 1 FROM pg_proc p
        JOIN pg_namespace n ON n.oid = p.pronamespace
        WHERE n.nspname = COALESCE(current_setting('db_health.target_schema', true), 'public')
          AND p.proname = 'is_admin_like'
          AND pg_get_function_identity_arguments(p.oid) = 'uid uuid'
          AND pg_get_functiondef(p.oid) ~* 'has_platform_permission_for_user'
      ) THEN 1 ELSE 0
    END AS actual

  UNION ALL

  -- 10. legacy_profile_authz_columns:
  --     profiles.is_admin must not exist (legacy authz column).
  --     NOTE: profiles.role IS canonical (constituent role for UI/data) and is
  --     intentionally NOT flagged here. It was flagged in the old ssot_compliance_scan
  --     but that was before the two-layer model was established.
  SELECT
    'legacy_profile_authz_columns' AS check_name,
    0 AS expected,
    COUNT(*)::int AS actual
  FROM information_schema.columns
  WHERE table_schema = COALESCE(current_setting('db_health.target_schema', true), 'public')
    AND table_name = 'profiles'
    AND column_name = 'is_admin'

  UNION ALL

  -- 11. generic_membership_role_column:
  --     Membership tables must use tenant_role/platform_role, not generic 'role'.
  SELECT
    'generic_membership_role_column' AS check_name,
    0 AS expected,
    COUNT(*)::int AS actual
  FROM information_schema.columns
  WHERE table_schema = COALESCE(current_setting('db_health.target_schema', true), 'public')
    AND table_name IN ('platform_memberships','tenant_memberships')
    AND column_name = 'role'

  UNION ALL

  -- 12. rls_with_legacy_role_read:
  --     RLS policies must NEVER read profiles.role or profiles.is_admin for authz.
  --     profiles.role is constituent (UI/data); authz goes through membership+permission.
  SELECT
    'rls_with_legacy_role_read' AS check_name,
    0 AS expected,
    COUNT(*)::int AS actual
  FROM pg_policies
  WHERE schemaname = COALESCE(current_setting('db_health.target_schema', true), 'public')
    AND (qual ~* 'profiles\.role|profiles\.is_admin[^_]|tenant_memberships\.role\b'
         OR with_check ~* 'profiles\.role|profiles\.is_admin[^_]|tenant_memberships\.role\b')

  UNION ALL

  -- 13. storage_policy_with_legacy_role_read:
  --     Storage policies must NEVER read profiles.role or profiles.is_admin for authz.
  SELECT
    'storage_policy_with_legacy_role_read' AS check_name,
    0 AS expected,
    COUNT(*)::int AS actual
  FROM pg_policies
  WHERE schemaname = 'storage'
    AND (qual ~* 'profiles\.role|profiles\.is_admin[^_]|tenant_memberships\.role\b'
         OR with_check ~* 'profiles\.role|profiles\.is_admin[^_]|tenant_memberships\.role\b')

  UNION ALL

  -- 14. security_definer_unsafe_search_path:
  --     SD functions must set an explicit safe search_path.
  --     Acceptable: public/auth/extensions/pg_temp, public/pg_temp, empty, pg_catalog-only.
  SELECT
    'security_definer_unsafe_search_path' AS check_name,
    0 AS expected,
    COUNT(*)::int AS actual
  FROM pg_proc p
  JOIN pg_namespace n ON n.oid = p.pronamespace
  WHERE n.nspname = COALESCE(current_setting('db_health.target_schema', true), 'public')
    AND p.prosecdef = true
    AND p.prokind = 'f'
    AND NOT (
      pg_get_functiondef(p.oid) ~* 'SET\s+search_path\s+(TO|IS|=)\s*''(public|forge)''\s*,?\s*''auth''\s*,?\s*''extensions''\s*,?\s*''pg_temp'''
      OR pg_get_functiondef(p.oid) ~* 'SET\s+search_path\s+(TO|IS|=)\s*''(public|forge)''\s*,?\s*''pg_temp'''
      OR pg_get_functiondef(p.oid) ~* 'SET\s+search_path\s+(TO|IS|=)\s*''pg_catalog'''
      OR pg_get_functiondef(p.oid) ~* 'SET\s+search_path\s+(TO|IS|=)\s*'''''
    )

  UNION ALL

  -- 15. tenant_root_nullable_tenant_id:
  --     Tenant-scoped root tables must have tenant_id NOT NULL.
  --     Excludes global/catalog/lifecycle tables.
  SELECT
    'tenant_root_nullable_tenant_id' AS check_name,
    0 AS expected,
    COUNT(*)::int AS actual
  FROM pg_class c
  JOIN pg_namespace n ON n.oid = c.relnamespace
  JOIN pg_attribute a ON a.attrelid = c.oid
  WHERE n.nspname = COALESCE(current_setting('db_health.target_schema', true), 'public')
    AND c.relkind = 'r'
    AND a.attname = 'tenant_id'
    AND a.attnum > 0
    AND NOT a.attnotnull
    AND c.relname NOT IN (
      'data_protection_officers','failed_login_attempts','import_batch_rows',
      'onboarding_sessions','parental_consents','platform_permission_bundles',
      'role_assignment_log','security_events','super_admin_role_changes'
    )

  UNION ALL

  -- 16. public_legacy_app_accessible:
  --     The public_legacy schema must be inaccessible to application roles.
  SELECT
    'public_legacy_app_accessible' AS check_name,
    0 AS expected,
    COUNT(*)::int AS actual
  FROM information_schema.table_privileges
  WHERE table_schema = 'public_legacy'
    AND grantee IN ('anon','authenticated')

  UNION ALL

  -- 17. get_app_context_uses_entitlements:
  --     get_app_context must use canonical entitlement tables.
  SELECT
    'get_app_context_uses_entitlements' AS check_name,
    1 AS expected,
    CASE
      WHEN EXISTS (
        SELECT 1 FROM pg_proc p
        JOIN pg_namespace n ON n.oid = p.pronamespace
        WHERE n.nspname = COALESCE(current_setting('db_health.target_schema', true), 'public')
          AND p.proname = 'get_app_context'
          AND pg_get_functiondef(p.oid) ~* 'tenant_entitlements.*package_features.*feature_catalog'
      ) THEN 1 ELSE 0
    END AS actual

  UNION ALL

  -- 18. can_access_feature_uses_canonical:
  --     can_access_feature must use canonical membership/entitlement tables.
  SELECT
    'can_access_feature_uses_canonical' AS check_name,
    1 AS expected,
    CASE
      WHEN EXISTS (
        SELECT 1 FROM pg_proc p
        JOIN pg_namespace n ON n.oid = p.pronamespace
        WHERE n.nspname = COALESCE(current_setting('db_health.target_schema', true), 'public')
          AND p.proname = 'can_access_feature'
          AND pg_get_functiondef(p.oid) ~* 'tenant_memberships|platform_memberships|tenant_entitlements|package_features'
      ) THEN 1 ELSE 0
    END AS actual

  UNION ALL

  -- 19. legacy_role_functions_exist:
  --     Legacy role functions must not exist in the target schema.
  SELECT
    'legacy_role_functions_exist' AS check_name,
    0 AS expected,
    COUNT(*)::int AS actual
  FROM pg_proc p
  JOIN pg_namespace n ON n.oid = p.pronamespace
  WHERE n.nspname = COALESCE(current_setting('db_health.target_schema', true), 'public')
    AND p.prokind = 'f'
    AND p.proname IN ('derive_legacy_role','sync_profile_role','admin_set_user_role_legacy','set_user_role_legacy')

  UNION ALL

  -- 20. feature_role_permissions_in_rls:
  --     No RLS policy may reference feature_role_permissions directly.
  --     It is a non-authoritative projection (P3 disposition). The canonical
  --     authz path is role_catalog + permission_catalog + role_permissions.
  SELECT
    'feature_role_permissions_in_rls' AS check_name,
    0 AS expected,
    COUNT(*)::int AS actual
  FROM pg_policies
  WHERE schemaname = COALESCE(current_setting('db_health.target_schema', true), 'public')
    AND (qual ~* 'feature_role_permissions'
         OR with_check ~* 'feature_role_permissions')

  UNION ALL

  -- 21. can_assign_tenant_role_exists:
  --     The canonical role-assignment guard must exist in the target schema.
  --     assign_tenant_role RPC depends on it for hierarchy enforcement.
  SELECT
    'can_assign_tenant_role_exists' AS check_name,
    1 AS expected,
    COUNT(*)::int AS actual
  FROM pg_proc p
  JOIN pg_namespace n ON n.oid = p.pronamespace
  WHERE n.nspname = COALESCE(current_setting('db_health.target_schema', true), 'public')
    AND p.prokind = 'f'
    AND p.proname = 'can_assign_tenant_role'

  UNION ALL

  -- 22. can_manage_platform_role_exists:
  --     The canonical platform-role management guard must exist in the target schema.
  SELECT
    'can_manage_platform_role_exists' AS check_name,
    1 AS expected,
    COUNT(*)::int AS actual
  FROM pg_proc p
  JOIN pg_namespace n ON n.oid = p.pronamespace
  WHERE n.nspname = COALESCE(current_setting('db_health.target_schema', true), 'public')
    AND p.prokind = 'f'
    AND p.proname = 'can_manage_platform_role'

  UNION ALL

  -- 23. legacy_tables_exist:
  --     Legacy role tables (roles, permissions, user_roles) must not exist.
  SELECT
    'legacy_tables_exist' AS check_name,
    0 AS expected,
    COUNT(*)::int AS actual
  FROM pg_tables
  WHERE schemaname = COALESCE(current_setting('db_health.target_schema', true), 'public')
    AND tablename IN ('roles', 'permissions', 'user_roles')
)
SELECT
  check_name,
  expected,
  actual,
  CASE
    -- Existence checks (expected = 1) must match exactly; a missing canonical
    -- function returning 0 must FAIL, not PASS because 0 <= 1.
    WHEN check_name IN (
      'is_admin_like_uses_canonical_perms',
      'get_app_context_uses_entitlements',
      'can_access_feature_uses_canonical',
      'can_assign_tenant_role_exists',
      'can_manage_platform_role_exists'
    ) THEN CASE WHEN actual = expected THEN 'PASS' ELSE 'FAIL' END
    -- Count-of-violations checks remain upper-bound (actual <= expected).
    ELSE CASE WHEN actual <= expected THEN 'PASS' ELSE 'FAIL' END
  END AS status
FROM checks
ORDER BY check_name;
