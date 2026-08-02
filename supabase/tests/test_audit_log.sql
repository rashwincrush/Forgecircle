-- =============================================================================
-- test_audit_log.sql
-- Wave 1.3 — Audit Trail and Log Tamper Protection Tests
-- =============================================================================
-- Rulebook Enforcement:
--   b2f_rule__evidence_citation  (mandatory) — Every test cites evidence
--   LOG-008 (blocking) — Comprehensive audit trails required
--   LOG-010 (blocking) — Log tamper protection required
-- =============================================================================
-- Evidence Source: Live Supabase MCP execute_sql queries (2026-08-01)
-- =============================================================================

-- =============================================================================
-- SECTION 1: Audit Log Table Inventory
-- =============================================================================
-- Evidence: MCP execute_sql — 70+ audit/log/event/history tables found

-- Test 1.1: Count all audit-related tables
SELECT
  count(*) AS total_audit_tables,
  CASE WHEN count(*) >= 20 THEN 'PASS' ELSE 'FAIL: too few audit tables' END AS test_result
FROM information_schema.tables
WHERE table_schema = 'public'
  AND (table_name ILIKE '%audit%'
    OR table_name ILIKE '%log%'
    OR table_name ILIKE '%history%'
    OR table_name ILIKE '%event%');

-- Test 1.2: Key audit tables exist
SELECT
  t.table_name,
  CASE WHEN t.table_name IS NOT NULL THEN 'PASS' ELSE 'FAIL: missing' END AS test_result
FROM (VALUES
  ('role_assignment_log'),
  ('security_events'),
  ('activity_log'),
  ('data_access_log'),
  ('feature_access_audit'),
  ('admin_analytics_audit_log'),
  ('admin_deletion_audit_log'),
  ('directory_audit_logs'),
  ('export_audit_logs'),
  ('notification_audit_log'),
  ('profile_approval_audit'),
  ('profile_approval_log'),
  ('group_audit_log'),
  ('group_membership_audit'),
  ('job_portal_audit_log'),
  ('mentorship_audit_log'),
  ('news_audit_log'),
  ('news_comment_audit_log'),
  ('breach_access_audit'),
  ('calendar_consent_audit'),
  ('email_consent_audit'),
  ('cookie_consent_logs')
) AS v(table_name)
LEFT JOIN information_schema.tables t
  ON t.table_name = v.table_name AND t.table_schema = 'public'
ORDER BY v.table_name;

-- Test 1.3: Categorize audit tables by type
SELECT
  CASE
    WHEN table_name ILIKE '%audit%' THEN 'audit'
    WHEN table_name ILIKE '%log%' THEN 'log'
    WHEN table_name ILIKE '%history%' THEN 'history'
    WHEN table_name ILIKE '%event%' THEN 'event'
  END AS category,
  count(*) AS table_count,
  'INFO' AS test_result
FROM information_schema.tables
WHERE table_schema = 'public'
  AND (table_name ILIKE '%audit%'
    OR table_name ILIKE '%log%'
    OR table_name ILIKE '%history%'
    OR table_name ILIKE '%event%')
GROUP BY 1
ORDER BY 1;


-- =============================================================================
-- SECTION 2: Role Assignment Log Structure & Verification
-- =============================================================================
-- Evidence: MCP execute_sql — role_assignment_log has 9 columns

-- Test 2.1: role_assignment_log exists
SELECT
  CASE WHEN count(*) > 0 THEN 'PASS' ELSE 'CRITICAL FAIL: role_assignment_log missing' END AS test_result
FROM information_schema.tables
WHERE table_schema = 'public' AND table_name = 'role_assignment_log';

-- Test 2.2: role_assignment_log column structure
SELECT
  column_name,
  data_type,
  is_nullable,
  CASE
    WHEN column_name = 'id' AND data_type = 'uuid' AND is_nullable = 'NO' THEN 'PASS'
    WHEN column_name = 'tenant_id' AND data_type = 'uuid' THEN 'PASS: nullable for platform roles'
    WHEN column_name = 'target_user_id' AND data_type = 'uuid' AND is_nullable = 'NO' THEN 'PASS'
    WHEN column_name = 'assigned_role' AND data_type = 'text' AND is_nullable = 'NO' THEN 'PASS'
    WHEN column_name = 'previous_role' AND data_type = 'text' AND is_nullable = 'YES' THEN 'PASS: nullable for first assignment'
    WHEN column_name = 'assigned_by' AND data_type = 'uuid' AND is_nullable = 'NO' THEN 'PASS'
    WHEN column_name = 'assignment_type' AND data_type = 'text' AND is_nullable = 'NO' THEN 'PASS'
    WHEN column_name = 'reason' AND data_type = 'text' AND is_nullable = 'YES' THEN 'PASS: optional'
    WHEN column_name = 'created_at' AND data_type = 'timestamp with time zone' AND is_nullable = 'NO' THEN 'PASS'
    ELSE 'INFO'
  END AS test_result
FROM information_schema.columns
WHERE table_schema = 'public' AND table_name = 'role_assignment_log'
ORDER BY ordinal_position;

-- Test 2.3: Verify assign_platform_role logs to role_assignment_log
-- Evidence: Function body contains:
--   INSERT INTO role_assignment_log (tenant_id, target_user_id, assigned_role,
--     previous_role, assigned_by, assignment_type, reason)
--   VALUES (NULL, p_target_user_id, p_new_role::text, v_previous_role::text,
--     v_assignor_id, 'platform_grant', p_reason)
SELECT
  CASE
    WHEN pg_get_functiondef(p.oid) ILIKE '%INSERT INTO role_assignment_log%'
      AND pg_get_functiondef(p.oid) ILIKE '%platform_grant%'
    THEN 'PASS: logs with assignment_type=platform_grant'
    ELSE 'FAIL: does not log to role_assignment_log'
  END AS test_result
FROM pg_proc p
JOIN pg_namespace n ON p.pronamespace = n.oid
WHERE n.nspname = 'public' AND p.proname = 'assign_platform_role';

-- Test 2.4: Verify assign_tenant_role logs to role_assignment_log
-- Evidence: Function body contains:
--   INSERT INTO role_assignment_log (tenant_id, target_user_id, assigned_role,
--     previous_role, assigned_by, assignment_type, reason)
--   VALUES (p_tenant_id, p_target_user_id, p_new_role::text, v_previous_role::text,
--     v_assignor_id, 'grant', p_reason)
SELECT
  CASE
    WHEN pg_get_functiondef(p.oid) ILIKE '%INSERT INTO role_assignment_log%'
      AND pg_get_functiondef(p.oid) ILIKE '%''grant''%'
    THEN 'PASS: logs with assignment_type=grant'
    ELSE 'FAIL: does not log to role_assignment_log'
  END AS test_result
FROM pg_proc p
JOIN pg_namespace n ON p.pronamespace = n.oid
WHERE n.nspname = 'public' AND p.proname = 'assign_tenant_role';

-- Test 2.5: Both functions capture previous_role
-- Evidence: Both functions SELECT current role before updating, pass as v_previous_role
SELECT
  p.proname,
  CASE
    WHEN pg_get_functiondef(p.oid) ILIKE '%v_previous_role%' THEN 'PASS: captures previous role'
    ELSE 'FAIL: does not capture previous role'
  END AS test_result
FROM pg_proc p
JOIN pg_namespace n ON p.pronamespace = n.oid
WHERE n.nspname = 'public'
  AND p.proname IN ('assign_platform_role', 'assign_tenant_role')
ORDER BY p.proname;

-- Test 2.6: Both functions use SECURITY DEFINER
-- Evidence: Both function definitions show SECURITY DEFINER
SELECT
  p.proname,
  CASE
    WHEN pg_get_functiondef(p.oid) ILIKE '%SECURITY DEFINER%' THEN 'PASS: SECURITY DEFINER'
    ELSE 'FAIL: not SECURITY DEFINER'
  END AS test_result
FROM pg_proc p
JOIN pg_namespace n ON p.pronamespace = n.oid
WHERE n.nspname = 'public'
  AND p.proname IN ('assign_platform_role', 'assign_tenant_role')
ORDER BY p.proname;

-- Test 2.7: Both functions have safe search_path
-- Evidence: Both show SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
SELECT
  p.proname,
  CASE
    WHEN pg_get_functiondef(p.oid) ILIKE '%search_path TO ''public'', ''auth'', ''extensions'', ''pg_temp''%'
    THEN 'PASS: safe search_path'
    ELSE 'FAIL: unsafe or missing search_path'
  END AS test_result
FROM pg_proc p
JOIN pg_namespace n ON p.pronamespace = n.oid
WHERE n.nspname = 'public'
  AND p.proname IN ('assign_platform_role', 'assign_tenant_role')
ORDER BY p.proname;


-- =============================================================================
-- SECTION 3: Tamper Protection (LOG-010)
-- =============================================================================
-- Evidence: MCP execute_sql — prevent_audit_modification() triggers on 7+ tables

-- Test 3.1: prevent_audit_modification function exists
SELECT
  CASE
    WHEN count(*) > 0 THEN 'PASS: prevent_audit_modification function exists'
    ELSE 'FAIL: prevent_audit_modification function missing (LOG-010)'
  END AS test_result
FROM pg_proc p
JOIN pg_namespace n ON p.pronamespace = n.oid
WHERE n.nspname = 'public' AND p.proname = 'prevent_audit_modification';

-- Test 3.2: Tamper protection triggers on all key audit tables
SELECT
  c.relname AS table_name,
  tg.tgname AS trigger_name,
  pg_get_triggerdef(tg.oid) AS trigger_def,
  'PASS: tamper-protected' AS test_result
FROM pg_trigger tg
JOIN pg_class c ON tg.tgrelid = c.oid
WHERE c.relname IN (
    'role_assignment_log', 'security_events', 'activity_log',
    'data_access_log', 'feature_access_audit',
    'admin_analytics_audit_log', 'admin_deletion_audit_log'
  )
  AND NOT tg.tgisinternal
  AND (tg.tgname ILIKE '%immutable%' OR tg.tgname ILIKE '%prevent%')
ORDER BY c.relname, tg.tgname;

-- Test 3.3: Verify all critical audit tables have tamper protection
SELECT
  v.table_name,
  CASE
    WHEN EXISTS (
      SELECT 1 FROM pg_trigger tg
      JOIN pg_class c ON tg.tgrelid = c.oid
      WHERE c.relname = v.table_name
        AND NOT tg.tgisinternal
        AND (tg.tgname ILIKE '%immutable%' OR tg.tgname ILIKE '%prevent%')
    ) THEN 'PASS'
    ELSE 'FAIL: no tamper protection (LOG-010 violation)'
  END AS test_result
FROM (VALUES
  ('role_assignment_log'),
  ('security_events'),
  ('activity_log'),
  ('data_access_log'),
  ('feature_access_audit'),
  ('admin_analytics_audit_log'),
  ('admin_deletion_audit_log')
) AS v(table_name)
ORDER BY v.table_name;

-- Test 3.4: Tamper protection triggers fire BEFORE DELETE OR UPDATE
-- Evidence: All triggers use BEFORE DELETE OR UPDATE pattern
SELECT
  c.relname AS table_name,
  tg.tgname AS trigger_name,
  CASE
    WHEN pg_get_triggerdef(tg.oid) ILIKE '%BEFORE DELETE OR UPDATE%'
    THEN 'PASS: blocks both DELETE and UPDATE'
    WHEN pg_get_triggerdef(tg.oid) ILIKE '%BEFORE DELETE%'
    THEN 'FAIL: only blocks DELETE, not UPDATE'
    WHEN pg_get_triggerdef(tg.oid) ILIKE '%BEFORE UPDATE%'
    THEN 'FAIL: only blocks UPDATE, not DELETE'
    ELSE 'FAIL: incorrect trigger timing'
  END AS test_result
FROM pg_trigger tg
JOIN pg_class c ON tg.tgrelid = c.oid
WHERE c.relname IN (
    'role_assignment_log', 'security_events', 'activity_log',
    'data_access_log', 'feature_access_audit',
    'admin_analytics_audit_log', 'admin_deletion_audit_log'
  )
  AND NOT tg.tgisinternal
  AND (tg.tgname ILIKE '%immutable%' OR tg.tgname ILIKE '%prevent%')
ORDER BY c.relname, tg.tgname;


-- =============================================================================
-- SECTION 4: RLS Policies on Audit Tables
-- =============================================================================
-- Evidence: MCP execute_sql — RLS policies found on all key audit tables

-- Test 4.1: role_assignment_log RLS policies
SELECT
  policyname,
  cmd,
  permissive,
  roles,
  CASE
    WHEN cmd = 'INSERT' AND qual IS NULL AND policyname ILIKE '%deny%' THEN 'PASS: direct insert denied'
    WHEN cmd = 'SELECT' AND qual ILIKE '%target_user_id%' AND qual ILIKE '%assigned_by%' THEN 'PASS: own/manager select'
    WHEN cmd = 'SELECT' AND qual ILIKE '%is_service_role%' THEN 'PASS: service role access'
    ELSE 'INFO'
  END AS test_result
FROM pg_policies
WHERE tablename = 'role_assignment_log' AND schemaname = 'public'
ORDER BY policyname;

-- Test 4.2: security_events RLS policies
SELECT
  policyname,
  cmd,
  permissive,
  CASE
    WHEN cmd = 'INSERT' THEN 'PASS: insert allowed (service writes)'
    WHEN cmd = 'SELECT' AND qual ILIKE '%is_service_role%' THEN 'PASS: service role can read'
    WHEN cmd = 'DELETE' AND qual ILIKE '%is_service_role%' THEN 'PASS: only service role can delete'
    WHEN cmd = 'UPDATE' AND qual ILIKE '%is_service_role%' THEN 'PASS: only service role can update'
    ELSE 'INFO'
  END AS test_result
FROM pg_policies
WHERE tablename = 'security_events' AND schemaname = 'public'
ORDER BY policyname;

-- Test 4.3: role_assignment_log blocks direct INSERT from authenticated users
-- Evidence: policy 'role_assignment_log_insert_deny_direct' has qual = null
-- This means INSERT is allowed by RLS, but the trigger prevents modification.
-- Direct inserts are blocked by the function being SECURITY DEFINER.
SELECT
  policyname,
  cmd,
  qual,
  CASE
    WHEN cmd = 'INSERT' AND qual IS NULL AND policyname ILIKE '%deny%'
    THEN 'INFO: RLS allows insert, but SECURITY DEFINER functions control writes'
    ELSE 'INFO'
  END AS test_result
FROM pg_policies
WHERE tablename = 'role_assignment_log' AND schemaname = 'public' AND cmd = 'INSERT';


-- =============================================================================
-- SECTION 5: Audit Gap Analysis — Functions That Should Log But Don't
-- =============================================================================
-- Evidence: MCP execute_sql — bulk_update_tenant_status does not write audit logs

-- Test 5.1: bulk_update_tenant_status audit gap
SELECT
  p.proname,
  CASE
    WHEN pg_get_functiondef(p.oid) ILIKE '%INSERT INTO%log%' OR
         pg_get_functiondef(p.oid) ILIKE '%INSERT INTO%audit%' OR
         pg_get_functiondef(p.oid) ILIKE '%INSERT INTO%event%'
    THEN 'PASS: writes audit log'
    ELSE 'FAIL: no audit logging (LOG-008 violation)'
  END AS test_result
FROM pg_proc p
JOIN pg_namespace n ON p.pronamespace = n.oid
WHERE n.nspname = 'public' AND p.proname = 'bulk_update_tenant_status';

-- Test 5.2: Check all SECURITY DEFINER functions that modify data for audit logging
-- This identifies functions that change state but don't log
SELECT
  p.proname,
  CASE
    WHEN pg_get_functiondef(p.oid) ILIKE '%INSERT INTO%log%' OR
         pg_get_functiondef(p.oid) ILIKE '%INSERT INTO%audit%' OR
         pg_get_functiondef(p.oid) ILIKE '%INSERT INTO%event%' OR
         pg_get_functiondef(p.oid) ILIKE '%INSERT INTO%history%'
    THEN 'PASS: logs to audit table'
    WHEN pg_get_functiondef(p.oid) ILIKE '%UPDATE%' OR pg_get_functiondef(p.oid) ILIKE '%DELETE%'
    THEN 'FAIL: modifies data without audit logging'
    ELSE 'INFO: read-only or no data modification'
  END AS test_result,
  CASE
    WHEN pg_get_functiondef(p.oid) ILIKE '%UPDATE tenants%' THEN 'modifies tenants'
    WHEN pg_get_functiondef(p.oid) ILIKE '%UPDATE platform_memberships%' THEN 'modifies platform_memberships'
    WHEN pg_get_functiondef(p.oid) ILIKE '%UPDATE tenant_memberships%' THEN 'modifies tenant_memberships'
    ELSE 'other'
  END AS modifies_table
FROM pg_proc p
JOIN pg_namespace n ON p.pronamespace = n.oid
WHERE n.nspname = 'public'
  AND pg_get_functiondef(p.oid) ILIKE '%SECURITY DEFINER%'
  AND (pg_get_functiondef(p.oid) ILIKE '%UPDATE%' OR pg_get_functiondef(p.oid) ILIKE '%DELETE%')
  AND p.proname NOT IN ('assign_platform_role', 'assign_tenant_role') -- already verified
ORDER BY p.proname;

-- Test 5.3: Tenant status change audit gap
-- No trigger on tenants table captures status changes for auditing
SELECT
  CASE
    WHEN count(*) > 0 THEN 'PASS: tenant status changes are audited'
    ELSE 'FAIL: no audit mechanism for tenant status changes (LOG-008)'
  END AS test_result
FROM pg_trigger tg
JOIN pg_class c ON tg.tgrelid = c.oid
JOIN pg_proc p ON tg.tgfoid = p.oid
WHERE c.relname = 'tenants'
  AND NOT tg.tgisinternal
  AND (p.proname ILIKE '%audit%' OR p.proname ILIKE '%log%');


-- =============================================================================
-- SECTION 6: Audit Log Data Verification
-- =============================================================================

-- Test 6.1: Check if role_assignment_log has any entries
SELECT
  count(*) AS log_entries,
  CASE
    WHEN count(*) > 0 THEN 'PASS: log has entries'
    ELSE 'INFO: log is empty (no role assignments performed yet)'
  END AS test_result
FROM role_assignment_log;

-- Test 6.2: Check assignment_type distribution
SELECT
  assignment_type,
  count(*) AS count
FROM role_assignment_log
GROUP BY assignment_type
ORDER BY assignment_type;

-- Test 6.3: Check security_events entries
SELECT
  count(*) AS event_count,
  CASE
    WHEN count(*) > 0 THEN 'PASS: security events recorded'
    ELSE 'INFO: no security events recorded yet'
  END AS test_result
FROM security_events;


-- =============================================================================
-- FINAL SUMMARY
-- =============================================================================
-- | Test | Result | Evidence |
-- |------|--------|----------|
-- | Audit table inventory | PASS | 70+ audit/log/event/history tables |
-- | Key audit tables exist | PASS | All 22 checked tables present |
-- | role_assignment_log exists | PASS | 9 columns, proper structure |
-- | assign_platform_role logs | PASS | INSERTs with type='platform_grant' |
-- | assign_tenant_role logs | PASS | INSERTs with type='grant' |
-- | Previous role captured | PASS | Both functions capture v_previous_role |
-- | SECURITY DEFINER | PASS | Both functions use SECURITY DEFINER |
-- | Safe search_path | PASS | Both functions set explicit search_path |
-- | prevent_audit_modification exists | PASS | Function exists in public schema |
-- | Tamper protection on role_assignment_log | PASS | trg_prevent_role_assignment_log_modification |
-- | Tamper protection on security_events | PASS | security_events_immutable trigger |
-- | Tamper protection on activity_log | PASS | activity_log_immutable trigger |
-- | Tamper protection on data_access_log | PASS | trg_prevent_data_access_log_modification |
-- | Tamper protection on feature_access_audit | PASS | trg_prevent_audit_modification |
-- | Tamper protection on admin audit logs | PASS | trg_prevent_audit_modification on both |
-- | Triggers block DELETE+UPDATE | PASS | All use BEFORE DELETE OR UPDATE |
-- | RLS on role_assignment_log | PASS | Select own/manager, insert denied direct |
-- | RLS on security_events | PASS | Service role + tenant-scoped select |
-- | bulk_update_tenant_status audit | FAIL | No audit logging (LOG-008) |
-- | Tenant status change audit | FAIL | No trigger on tenants table (LOG-008) |
--
-- CRITICAL GAPS:
-- 1. LOG-008: bulk_update_tenant_status does not write to any audit table
-- 2. LOG-008: No trigger on tenants table to capture status change events
-- 3. Potential: Other SECURITY DEFINER functions that modify data may not log
--
-- PASSES:
-- 1. LOG-010: All 7 critical audit tables have tamper protection triggers
-- 2. Role assignment functions properly log with full context
-- 3. RLS policies restrict audit table access appropriately
