-- ============================================================================
-- MENTORSHIP BATCH 5: RLS/Security Verification SQL
-- Run against target DB to prove RLS policies are active and correct.
-- This is NOT a migration; it is a read-only verification script.
-- ============================================================================

-- Verify 1: Core tables have RLS enabled
SELECT 'RLS_ENABLED' AS check_name, tablename, rowsecurity AS enabled
FROM pg_tables t
JOIN pg_class c ON c.relname = t.tablename
WHERE t.schemaname = 'public'
  AND t.tablename IN ('mentorship_requests', 'mentorship_relationships', 'sessions_history', 'mentorship_audit_log')
ORDER BY tablename;

-- Verify 2: mentorship_requests SELECT only allows parties or admin
SELECT 'REQUESTS_SELECT_POLICY' AS check_name,
       policyname, qual::text AS policy_expr
FROM pg_policies
WHERE schemaname = 'public' AND tablename = 'mentorship_requests' AND cmd = 'SELECT';

-- Verify 3: mentorship_requests UPDATE only allows parties or admin
SELECT 'REQUESTS_UPDATE_POLICY' AS check_name,
       policyname, qual::text AS policy_expr
FROM pg_policies
WHERE schemaname = 'public' AND tablename = 'mentorship_requests' AND cmd = 'UPDATE';

-- Verify 4: mentorship_relationships SELECT only allows parties or admin
SELECT 'RELATIONSHIPS_SELECT_POLICY' AS check_name,
       policyname, qual::text AS policy_expr
FROM pg_policies
WHERE schemaname = 'public' AND tablename = 'mentorship_relationships' AND cmd = 'SELECT';

-- Verify 5: sessions_history SELECT only allows parties or admin
SELECT 'SESSIONS_SELECT_POLICY' AS check_name,
       policyname, qual::text AS policy_expr
FROM pg_policies
WHERE schemaname = 'public' AND tablename = 'sessions_history' AND cmd = 'SELECT';

-- Verify 6: mentorship_audit_log is append-only (no INSERT/UPDATE/DELETE for authenticated)
SELECT 'AUDIT_APPEND_ONLY' AS check_name,
       policyname, cmd, qual::text AS policy_expr
FROM pg_policies
WHERE schemaname = 'public' AND tablename = 'mentorship_audit_log'
  AND cmd IN ('INSERT', 'UPDATE', 'DELETE');

-- Verify 7: Required RPCs exist
SELECT 'RPC_EXISTS' AS check_name, proname AS rpc_name
FROM pg_proc
WHERE proname IN (
  'cancel_mentorship_session',
  'mentorship_toggle_availability',
  'update_session_feedback',
  'log_mentorship_audit',
  'mentorship_request_respond_v2',
  'mentorship_relationship_end',
  'mentorship_request_create'
)
ORDER BY proname;

-- Verify 8: Required columns exist
SELECT 'COLUMN_EXISTS' AS check_name,
       table_name, column_name
FROM information_schema.columns
WHERE table_schema = 'public'
  AND (
    (table_name = 'mentorship_requests' AND column_name = 'rejection_reason')
    OR (table_name = 'mentorship_relationships' AND column_name = 'end_reason')
  );
