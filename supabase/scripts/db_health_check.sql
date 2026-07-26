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
-- LAST UPDATED: 2026-07-15
-- =============================================================================

WITH checks AS (
  -- 1. auth_rls_initplan: RLS policies using direct auth.uid()/auth.email()/current_setting() (init plan per-row)
  SELECT
    'auth_rls_initplan' AS check_name,
    0 AS expected,
    COUNT(*)::int AS actual
  FROM pg_policies
  WHERE schemaname = current_setting('db_health.target_schema', true)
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
  --    Expected: 54 (legitimate own+admin+public SELECT patterns; consolidating
  --    further risks breaking access control. Updated from 73 to 53 on
  --    2026-07-23 after security hardening reduced duplicate permissive policies
  --    by dropping/recreating mentorship_audit_log, security_events, and
  --    failed_login_attempts admin SELECT policies with optimized auth.uid() wrappers.)
  SELECT
    'multiple_permissive' AS check_name,
    54 AS expected,
    COUNT(*)::int AS actual
  FROM (
    SELECT tablename, cmd
    FROM pg_policies
    WHERE schemaname = current_setting('db_health.target_schema', true)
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
  WHERE pt.schemaname = current_setting('db_health.target_schema', true)
    AND NOT EXISTS (
      SELECT 1 FROM pg_indexes pi
      WHERE pi.schemaname = current_setting('db_health.target_schema', true)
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
    AND c.connamespace = current_setting('db_health.target_schema', true)::regnamespace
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
    WHERE n.nspname = current_setting('db_health.target_schema', true)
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
  SELECT
    'anon_executable_sd' AS check_name,
    0 AS expected,
    COUNT(*)::int AS actual
  FROM pg_proc p
  JOIN pg_namespace n ON n.oid = p.pronamespace
  WHERE n.nspname IN (current_setting('db_health.target_schema', true), 'graphql_public', 'graphql')
    AND p.prosecdef = true
    AND has_function_privilege('anon', p.oid, 'EXECUTE') = true
    AND p.proowner NOT IN (
      'supabase_admin'::regrole,
      'supabase_auth_admin'::regrole,
      'supabase_storage_admin'::regrole
    )

  UNION ALL

  -- 6b. anon_executable_non_sd: non-SECURITY DEFINER functions executable by anon
  --    These run as the caller (anon). If underlying tables/views have anon
  --    grants, they expose data. Triggers excluded (not directly callable).
  --    Root cause (P22): check #6 only covered SD functions, leaving 160 non-SD
  --    functions anon-executable including drop_all_policies() and purge_old_logs().
  SELECT
    'anon_executable_non_sd' AS check_name,
    0 AS expected,
    COUNT(*)::int AS actual
  FROM pg_proc p
  JOIN pg_namespace n ON n.oid = p.pronamespace
  WHERE n.nspname = current_setting('db_health.target_schema', true)
    AND p.prosecdef = false
    AND p.prokind = 'f'
    AND has_function_privilege('anon', p.oid, 'EXECUTE') = true

  UNION ALL

  -- 7. rls_enabled_no_policy: tables with RLS enabled but zero policies
  --    These tables silently block ALL access (no policy = deny all)
  SELECT
    'rls_enabled_no_policy' AS check_name,
    0 AS expected,
    COUNT(*)::int AS actual
  FROM pg_tables t
  WHERE t.schemaname = current_setting('db_health.target_schema', true)
    AND t.rowsecurity = true
    AND NOT EXISTS (
      SELECT 1 FROM pg_policies p
      WHERE p.schemaname = current_setting('db_health.target_schema', true)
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
  WHERE schemaname = current_setting('db_health.target_schema', true)
    AND cmd = 'ALL'
    AND (qual IS NULL OR qual = '')
    AND with_check IS NOT NULL AND with_check != ''
    AND NOT roles::text[] @> ARRAY['service_role']::text[]

  UNION ALL

  -- 9. placement_officer_excluded_from_is_admin_like:
  --    is_admin_like(uuid) must include 'placement_officer' in its role check.
  --    8 RLS policies depend on this function. If placement_officer is missing,
  --    they cannot read events, event_attendees, event_feedback, event_rsvps,
  --    feature_catalog, feature_dependencies, feature_role_permissions, packages.
  --    Root cause: P0 fix from 2026-07-14 — function was admin/super_admin only.
  SELECT
    'placement_officer_in_is_admin_like' AS check_name,
    1 AS expected,
    CASE
      WHEN pg_get_functiondef((current_setting('db_health.target_schema', true) || '.is_admin_like(uuid)')::regprocedure) ~* 'placement_officer'
      THEN 1 ELSE 0
    END AS actual
)
SELECT
  check_name,
  expected,
  actual,
  CASE WHEN actual <= expected THEN 'PASS' ELSE 'FAIL' END AS status
FROM checks
ORDER BY check_name;
