-- =============================================================================
-- FC-P0: Enable RLS on admin_impersonation_sessions
-- =============================================================================
-- Root Cause: admin_impersonation_sessions table had RLS policies created
--             but RLS was never enabled on the table. This meant policies
--             were silently ignored and any authenticated user could access
--             all rows.
--
-- Impact: Any authenticated user could read/write admin impersonation sessions
--         belonging to other admins, compromising admin-only debugging features.
--
-- Fix: Enable RLS on the table. Existing policies will then be enforced.
--
-- Verification: 
--   SELECT tablename, rowsecurity FROM pg_tables 
--   WHERE schemaname = 'public' AND tablename = 'admin_impersonation_sessions';
--   Expected: rowsecurity = true
--
-- CI Gate: db_health_check.sql check #7 (rls_enabled_no_policy) must PASS
-- =============================================================================

ALTER TABLE "public"."admin_impersonation_sessions" ENABLE ROW LEVEL SECURITY;

-- Verify RLS is now enabled
-- SELECT tablename, rowsecurity FROM pg_tables 
-- WHERE schemaname = 'public' AND tablename = 'admin_impersonation_sessions';
