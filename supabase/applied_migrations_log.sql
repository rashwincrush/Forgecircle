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

-- ============================================================================
-- Migration: p0_placement_officer_is_admin_like_fix
-- Date: 2026-07-14
-- Applied via: Supabase MCP apply_migration
-- Purpose: Add placement_officer to is_admin_like(uuid) and no-arg overload.
--   Fixes 8 RLS policies blocking placement_officer access to events,
--   event_attendees, event_feedback, event_rsvps, feature_catalog,
--   feature_dependencies, feature_role_permissions, packages.
-- Verification: is_admin_like('669e5210-...'::uuid) returns true for
--   placement_officer user. 8 RLS policies still reference the function.
-- ============================================================================

-- Migration: p1_placement_staff_consolidation
-- Date: 2026-07-14
-- Applied via: Supabase MCP apply_migration
-- Purpose: (1) notify_admin() — add p_include_placement_officer param.
--   (2) save_employer_pipeline_stages() — new audited RPC for bulk-replace.
--   (3) get_placement_drive_summary() — fix to use placement_status instead
--   of dead placement_stage column (was returning wrong metrics).
-- Note: fc_is_placement_staff() and fc_is_placement_admin() already existed
--   in live DB with delegation pattern — NOT replaced (would be regression).
-- Verification: notify_admin has 10-param overload, save_employer_pipeline_stages
--   exists with anon blocked, get_placement_drive_summary uses placement_status.

-- Migration: p1b_drop_old_notify_admin_overload
-- Date: 2026-07-14
-- Applied via: Supabase MCP apply_migration
-- Purpose: Drop old 9-param notify_admin overload so all calls route to
--   the new 10-param version (p_include_placement_officer DEFAULT false).
-- Verification: Only one notify_admin overload exists (10 params).

-- Migration: p2_drop_dead_placement_stage_column
-- Date: 2026-07-14
-- Applied via: Supabase MCP apply_migration
-- Purpose: Drop dead placement_stage column + CHECK constraint from
--   job_applications. No frontend or RPC references it after P1 fix.
-- Verification: placement_stage column gone, placement_status remains.
-- ============================================================================


-- ============================================================================
-- Migrations: P3 batch (5 health check FAILs → all PASS)
-- Date: 2026-07-15
-- Applied via: Supabase MCP apply_migration
-- Purpose: Fix all 5 pre-existing db_health_check.sql FAILs
-- ============================================================================

-- Migration: p3_revoke_anon_on_5_functions
-- Fix: anon_executable_sd (3→0) + anon_executable_non_sd (2→0)
-- Revoke anon/PUBLIC EXECUTE on 5 functions:
--   SD: mentorship_request_respond_safe, update_connection_status, update_placement_drive_status
--   Non-SD: enforce_drive_status_transitions, is_valid_drive_status_transition

-- Migration: p3_add_fk_indexes_reports_warnings
-- Fix: unindexed_fk (7→0)
-- Create covering indexes for 7 FKs on reports + user_warnings tables:
--   idx_reports_dm_message_id, idx_reports_group_id, idx_reports_group_post_id, idx_reports_resolved_by
--   idx_user_warnings_report_id, idx_user_warnings_user_id, idx_user_warnings_warned_by

-- Migration: p3_fix_initplan_reports_warnings
-- Fix: auth_rls_initplan Part 1 — rewrite 10 policies on reports + user_warnings
-- Replace direct auth.uid() with (SELECT auth.uid() AS uid) subquery pattern

-- Migration: p3_fix_initplan_dm_events_profiles
-- Fix: auth_rls_initplan Part 2 — rewrite 3 policies on dm_messages + events + profiles

-- Migration: p3_consolidate_duplicate_policies
-- Fix: multiple_permissive (73→70)
-- Drop 4 redundant duplicate policies:
--   activity_events_authenticated_insert_own (subset of ae_insert_own)
--   profiles_insert_self (identical to profiles_insert_own)
--   profiles_update_self (identical to profiles_update_own)
--   mentorship_requests_insert_mentee (SECURITY FIX: bypassed blocked-user check)

-- Migration: p3b_drop_redundant_notification_prefs_policy
-- Fix: multiple_permissive (70→69)
-- Drop notification_prefs_insert_own (subset of notification_prefs_insert_self_or_admin)
-- ============================================================================

-- ============================================================================
-- Migration: p3_schema_deadline_enum_salary_fix
-- Date: 2026-07-14
-- Findings: 20, 21, 22 from ForgeMaze P3 audit
-- Verification: PASSED (execute_sql confirmed triggers, constraints, data fixes)
-- ============================================================================

-- Step 0: Disable user-defined triggers on jobs to allow data fix
ALTER TABLE public.jobs DISABLE TRIGGER USER;

-- Fix existing rows with salary = 0 (set to NULL since 0 is not a real salary)
UPDATE public.jobs SET salary_max = NULL WHERE salary_max = 0;
UPDATE public.jobs SET salary_min = NULL WHERE salary_min = 0;

-- Finding 20: Backfill application_deadline from deadline where missing
UPDATE public.jobs
SET application_deadline = deadline
WHERE application_deadline IS NULL
  AND deadline IS NOT NULL;

-- Re-enable user-defined triggers
ALTER TABLE public.jobs ENABLE TRIGGER USER;

-- Finding 20: Add trigger to keep application_deadline and deadline in sync
CREATE OR REPLACE FUNCTION public.sync_job_deadlines()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
BEGIN
  IF NEW.deadline IS NOT NULL AND NEW.application_deadline IS NULL THEN
    NEW.application_deadline := NEW.deadline;
  END IF;
  IF NEW.application_deadline IS NOT NULL AND NEW.deadline IS NULL THEN
    NEW.deadline := NEW.application_deadline;
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_sync_job_deadlines ON public.jobs;
CREATE TRIGGER trg_sync_job_deadlines
  BEFORE INSERT OR UPDATE ON public.jobs
  FOR EACH ROW
  EXECUTE FUNCTION public.sync_job_deadlines();

-- Finding 21: Normalize job_type and experience_level to lowercase canonical form
CREATE OR REPLACE FUNCTION public.normalize_job_type(input text)
RETURNS text
LANGUAGE plpgsql
IMMUTABLE
SET search_path TO 'public', 'pg_temp'
AS $$
BEGIN
  IF input IS NULL THEN RETURN NULL; END IF;
  RETURN lower(btrim(input));
END;
$$;

CREATE OR REPLACE FUNCTION public.normalize_experience_level(input text)
RETURNS text
LANGUAGE plpgsql
IMMUTABLE
SET search_path TO 'public', 'pg_temp'
AS $$
BEGIN
  IF input IS NULL THEN RETURN NULL; END IF;
  RETURN lower(btrim(input));
END;
$$;

CREATE OR REPLACE FUNCTION public.normalize_job_fields()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
BEGIN
  IF NEW.job_type IS NOT NULL THEN
    NEW.job_type := public.normalize_job_type(NEW.job_type);
  END IF;
  IF NEW.experience_level IS NOT NULL THEN
    NEW.experience_level := public.normalize_experience_level(NEW.experience_level);
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_normalize_job_fields ON public.jobs;
CREATE TRIGGER trg_normalize_job_fields
  BEFORE INSERT OR UPDATE OF job_type, experience_level ON public.jobs
  FOR EACH ROW
  EXECUTE FUNCTION public.normalize_job_fields();

-- Finding 22: Change salary CHECK from >= 0 to > 0
ALTER TABLE public.jobs DROP CONSTRAINT IF EXISTS jobs_salary_max_nonneg;
ALTER TABLE public.jobs DROP CONSTRAINT IF EXISTS jobs_salary_min_nonneg;

ALTER TABLE public.jobs
  ADD CONSTRAINT jobs_salary_max_positive
  CHECK (salary_max IS NULL OR salary_max > 0);

ALTER TABLE public.jobs
  ADD CONSTRAINT jobs_salary_min_positive
  CHECK (salary_min IS NULL OR salary_min > 0);

-- ============================================================================
-- Migration: p3_schema_security_fixes
-- Date: 2026-07-14
-- Fix: Security advisor warnings from p3_schema_deadline_enum_salary_fix
-- Verification: PASSED (get_advisors confirmed warnings resolved)
-- ============================================================================

-- Fix 1: Add search_path to normalize_job_type and normalize_experience_level
-- (functions recreated with SET search_path TO 'public', 'pg_temp')

-- Fix 2: Revoke EXECUTE from anon and authenticated for trigger functions
REVOKE EXECUTE ON FUNCTION public.normalize_job_fields() FROM anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.sync_job_deadlines() FROM anon, authenticated;

-- ============================================================================


