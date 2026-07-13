-- =============================================================================
-- ForgeCircle — Applied Migrations Log
-- =============================================================================
-- PURPOSE:
--   Records all SQL applied via Supabase MCP apply_migration tool.
--   The migration workflow (create → push via MCP → verify → archive) means
--   the git commit diff does NOT contain the actual SQL applied to the DB.
--   This file bridges that gap so git history is auditable.
--
-- USAGE:
--   After each MCP-applied migration, append the SQL here with a header
--   containing the migration name, date, and verification result.
--   Commit this file alongside any health check or AGENTS.md updates.
--
-- RULE:
--   Never store secrets, credentials, or tokens in this file.
-- =============================================================================

-- ============================================================================
-- FC-P22: Revoke anon + PUBLIC EXECUTE on ALL non-SECURITY DEFINER functions
-- Date: 2026-07-14
-- Applied via: Supabase MCP apply_migration
-- Verification: 0 anon-executable non-SD functions remaining (was 160)
--   drop_all_policies(text): anon=false (confirmed)
--   purge_old_logs(integer): anon=false (confirmed)
--   authenticated: 163/163 EXECUTE preserved
--   service_role: 163/163 EXECUTE preserved
-- Health check: 9/9 PASS (including new anon_executable_non_sd check)
-- ============================================================================

DO $$
DECLARE
  r RECORD;
  revoked_count int := 0;
BEGIN
  FOR r IN
    SELECT p.oid, p.oid::regprocedure::text AS func_sig
    FROM pg_proc p
    JOIN pg_namespace n ON n.oid = p.pronamespace
    WHERE n.nspname = 'public'
      AND p.prosecdef = false
      AND p.prokind = 'f'
      AND has_function_privilege('anon', p.oid, 'EXECUTE') = true
  LOOP
    EXECUTE 'REVOKE EXECUTE ON FUNCTION ' || r.func_sig || ' FROM anon, PUBLIC';
    revoked_count := revoked_count + 1;
  END LOOP;
  RAISE NOTICE 'FC-P22: Revoked anon+PUBLIC EXECUTE on % functions', revoked_count;
END $$;

-- ============================================================================
-- FC-P23: Drop 8 unused non-FK, non-UNIQUE indexes (0 scans in 3.5 months)
-- Date: 2026-07-14
-- Applied via: Supabase MCP apply_migration
-- Verification: 0 remaining droppable unused indexes, 9/9 health check PASS
--   unindexed_fk: 0 PASS (FK-covering indexes preserved)
--   duplicate_index: 0 PASS
-- Stats last reset: 2026-03-30 (3.5 months of data, 0 scans is definitive)
-- Note: 52 non-idx_fk_* indexes were also FK-covering — kept. Only 8 were
--   truly non-FK, non-UNIQUE, unused. 15 UNIQUE indexes kept (constraint enforcement).
-- ============================================================================

DROP INDEX IF EXISTS public.idx_employer_pipeline_stages_company;
DROP INDEX IF EXISTS public.idx_jobs_e2e_run_id;
DROP INDEX IF EXISTS public.idx_notifications_bell_visible;
DROP INDEX IF EXISTS public.idx_notifications_tenant;
DROP INDEX IF EXISTS public.idx_push_tokens_user;
DROP INDEX IF EXISTS public.idx_sso_provider_domain;
DROP INDEX IF EXISTS public.idx_support_search_logs_created;
DROP INDEX IF EXISTS public.idx_support_search_logs_query_hash;

-- ============================================================================
-- FC-Reports-Warnings Feature Flags
-- Date: 2026-07-15
-- Applied via: Supabase MCP apply_migration
-- Verification:
--   feature_flags rows inserted: content_reports_enabled=true, user_warnings_enabled=true, support_assistant_enabled=true
--   is_feature_enabled('content_reports_enabled') returns true
--   is_feature_enabled('user_warnings_enabled') returns true
--   create_report, admin_list_reports, admin_resolve_report now check content_reports_enabled
--   admin_warn_user now checks user_warnings_enabled
-- ============================================================================

INSERT INTO public.feature_flags (key, enabled)
VALUES
  ('content_reports_enabled', true),
  ('user_warnings_enabled', true),
  ('support_assistant_enabled', true)
ON CONFLICT (key) DO NOTHING;

CREATE OR REPLACE FUNCTION public.is_feature_enabled(p_key TEXT) RETURNS BOOLEAN
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = 'public', 'pg_temp'
AS $$
  SELECT COALESCE(enabled, false) FROM public.feature_flags WHERE key = p_key;
$$;

REVOKE EXECUTE ON FUNCTION public.is_feature_enabled(TEXT) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.is_feature_enabled(TEXT) TO authenticated, service_role;

-- ============================================================================
-- Fix: is_feature_enabled must fail-closed for missing keys
-- Date: 2026-07-15
-- Applied via: Supabase MCP apply_migration
-- Root cause: The original scalar query "SELECT COALESCE(enabled, false) FROM
--   public.feature_flags WHERE key = p_key" returns NULL (not false) when no
--   row matches, so PL/pgSQL treats "IF NOT is_feature_enabled(...) THEN" as
--   false and skips the disable branch.
-- Fix: Wrap the subquery: COALESCE((SELECT enabled ...), false).
-- Verification: SELECT is_feature_enabled('nonexistent_flag') returns false.
-- ============================================================================

CREATE OR REPLACE FUNCTION public.is_feature_enabled(p_key TEXT) RETURNS BOOLEAN
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = 'public', 'pg_temp'
AS $$
  SELECT COALESCE((SELECT enabled FROM public.feature_flags WHERE key = p_key), false);
$$;

REVOKE EXECUTE ON FUNCTION public.is_feature_enabled(TEXT) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.is_feature_enabled(TEXT) TO authenticated, service_role;
