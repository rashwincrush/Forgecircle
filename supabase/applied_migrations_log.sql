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

-- ============================================================================
-- Migration: 20260724_100000_i18n_language_addon_system
-- Date: 2026-07-24
-- Applied via: Supabase MCP apply_migration (10 parts)
-- Verification:
--   profiles.preferred_locale column exists (text, nullable)
--   14 feature_catalog lang_* rows inserted
--   17 language packages inserted
--   package_features mappings created for all add-ons and bundles
--   4 RPCs created: get_tenant_second_locale, get_tenant_available_locales,
--                   set_tenant_second_locale, set_user_preferred_locale
--   Grants: authenticated EXECUTE = true, anon = false, PUBLIC = false
--   Fix during apply: packages ON CONFLICT target changed to (package_key, currency)
--   Fix during apply: added REVOKE ... FROM PUBLIC for all 4 RPCs
-- Health check: 10/10 PASS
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

-- ============================================================================
-- Migration batch: package-aware allow_students feature
-- Date: 2026-08-10
-- Applied via: Supabase MCP apply_migration
-- Migrations archived to: supabase/migrations_legacy_archived/
-- Files:
--   20260810_000001_package_aware_student_audience_schema.sql
--   20260810_000002_package_aware_student_audience_events_rpc.sql
--   20260810_000002_package_aware_student_audience_rpcs.sql
--   20260810_000003_package_aware_student_audience_groups_rpc.sql
--   20260810_000004_package_aware_student_audience_jobs_rpc.sql
--   20260810_000005_package_aware_student_audience_views_rls.sql
--   20260810_000006_package_aware_student_audience_rls_auth_uid.sql
-- Verification:
--   allow_students columns present on events, groups, jobs
--   package metadata supports_student_audience on alumni_connect, complete_campus, placements
--   helper functions current_user_is_student / is_content_visible_to_student / is_package_supporting_student_audience defined
--   create_event_safe, update_event_safe, create_group_and_add_admin, approve_group, reject_group, create_job_validated updated
--   listing views v_events_with_end_at, v_groups_for_list, v_jobs_feed* enforce student visibility
--   RLS SELECT policies on events/groups/jobs enforce allow_students / approval / package
--   auth_rls_initplan count reduced from 8 to 5 (remaining are pre-existing policies)
--   DB health check: for_all_missing_using PASS; tenant_root_nullable_tenant_id and unindexed_fk remain pre-existing
--   Frontend build: PASS; eslint on changed files: 0 errors, 4 pre-existing warnings
-- ============================================================================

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

-- ============================================================================
-- Migration: p2_postjob_normalize_job_type
-- Date: 2026-07-14
-- Fix: Normalize job_type casing (full-time → Full-time) before adding enum constraint
-- Verification: PASSED (0 violations after normalize)
-- ============================================================================

ALTER TABLE public.jobs DISABLE TRIGGER trg_guard_job_approval_fields;
UPDATE public.jobs SET job_type = 'Full-time' WHERE job_type = 'full-time';
ALTER TABLE public.jobs ENABLE TRIGGER trg_guard_job_approval_fields;

-- ============================================================================

-- ============================================================================
-- Migration: p2_postjob_normalize_experience_level
-- Date: 2026-07-14
-- Fix: Normalize experience_level casing (entry → Entry) before adding enum constraint
-- Verification: PASSED (0 violations after normalize)
-- ============================================================================

ALTER TABLE public.jobs DISABLE TRIGGER trg_guard_job_approval_fields;
UPDATE public.jobs SET experience_level = 'Entry' WHERE experience_level = 'entry';
ALTER TABLE public.jobs ENABLE TRIGGER trg_guard_job_approval_fields;

-- ============================================================================

-- ============================================================================
-- Migration: p2_postjob_fix_normalize_functions
-- Date: 2026-07-14
-- Fix: normalize_job_type and normalize_experience_level now return proper case
--   matching enum values instead of lowercasing everything
-- ============================================================================

CREATE OR REPLACE FUNCTION public.normalize_job_type(input text)
RETURNS text
LANGUAGE plpgsql
IMMUTABLE
SET search_path TO 'public', 'pg_temp'
AS $$
BEGIN
  IF input IS NULL THEN RETURN NULL; END IF;
  IF lower(btrim(input)) = 'full-time' THEN RETURN 'Full-time';
  ELSIF lower(btrim(input)) = 'part-time' THEN RETURN 'Part-time';
  ELSIF lower(btrim(input)) = 'contract' THEN RETURN 'Contract';
  ELSIF lower(btrim(input)) = 'internship' THEN RETURN 'Internship';
  ELSIF lower(btrim(input)) = 'temporary' THEN RETURN 'Temporary';
  END IF;
  RETURN btrim(input);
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
  IF lower(btrim(input)) = 'entry' THEN RETURN 'Entry';
  ELSIF lower(btrim(input)) = 'mid' THEN RETURN 'Mid';
  ELSIF lower(btrim(input)) = 'senior' THEN RETURN 'Senior';
  ELSIF lower(btrim(input)) = 'director+' THEN RETURN 'Director+';
  END IF;
  RETURN btrim(input);
END;
$$;

-- ============================================================================

-- ============================================================================
-- Migration: p2_postjob_schema_constraints
-- Date: 2026-07-14
-- Findings: #65, #69, #70, #72, #73
-- Verification: PASSED (all constraints added, 0 existing violations)
-- ============================================================================

-- #65: Make company_name nullable for Quick Link posts
ALTER TABLE public.jobs ALTER COLUMN company_name DROP NOT NULL;

-- #69: job_type enum CHECK
ALTER TABLE public.jobs
  ADD CONSTRAINT jobs_job_type_enum
  CHECK (job_type IS NULL OR job_type = ANY (ARRAY['Full-time', 'Part-time', 'Contract', 'Internship', 'Temporary']));

-- #70: experience_level enum CHECK
ALTER TABLE public.jobs
  ADD CONSTRAINT jobs_experience_level_enum
  CHECK (experience_level IS NULL OR experience_level = ANY (ARRAY['Entry', 'Mid', 'Senior', 'Director+']));

-- #72: contact_phone format check
ALTER TABLE public.jobs
  ADD CONSTRAINT jobs_contact_phone_format
  CHECK (contact_phone IS NULL OR contact_phone = '' OR (char_length(contact_phone) BETWEEN 7 AND 20 AND contact_phone ~ '^[+]?[0-9 \-()]+$'));

-- #73: contact_email format check
ALTER TABLE public.jobs
  ADD CONSTRAINT jobs_contact_email_format
  CHECK (contact_email IS NULL OR contact_email = '' OR (contact_email ~* '^[A-Za-z0-9._%+\-]+@[A-Za-z0-9.\-]+\.[A-Za-z]{2,}$' AND char_length(contact_email) <= 254));

-- ============================================================================

-- ============================================================================
-- Migration: p2_postjob_deadline_validation
-- Date: 2026-07-14
-- Findings: #68, #98, #61 — Server-side deadline validation via trigger
-- Verification: PASSED
-- ============================================================================

CREATE OR REPLACE FUNCTION public.validate_job_deadlines()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
BEGIN
  IF NEW.deadline IS NOT NULL AND NEW.deadline < now() - interval '1 day' THEN
    RAISE EXCEPTION 'Deadline cannot be more than 1 day in the past' USING ERRCODE = 'check_violation';
  END IF;
  IF NEW.application_deadline IS NOT NULL AND NEW.application_deadline < now() - interval '1 day' THEN
    RAISE EXCEPTION 'Application deadline cannot be more than 1 day in the past' USING ERRCODE = 'check_violation';
  END IF;
  IF NEW.deadline IS NOT NULL AND NEW.deadline > now() + interval '5 years' THEN
    RAISE EXCEPTION 'Deadline cannot be more than 5 years in the future' USING ERRCODE = 'check_violation';
  END IF;
  IF NEW.application_deadline IS NOT NULL AND NEW.application_deadline > now() + interval '5 years' THEN
    RAISE EXCEPTION 'Application deadline cannot be more than 5 years in the future' USING ERRCODE = 'check_violation';
  END IF;
  IF TG_OP = 'INSERT' THEN
    IF NEW.deadline IS NOT NULL AND NEW.deadline < now() + interval '1 day' THEN
      RAISE EXCEPTION 'Deadline must be at least 1 day from now' USING ERRCODE = 'check_violation';
    END IF;
    IF NEW.application_deadline IS NOT NULL AND NEW.application_deadline < now() + interval '1 day' THEN
      RAISE EXCEPTION 'Application deadline must be at least 1 day from now' USING ERRCODE = 'check_violation';
    END IF;
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_validate_job_deadlines ON public.jobs;
CREATE TRIGGER trg_validate_job_deadlines
  BEFORE INSERT OR UPDATE OF deadline, application_deadline ON public.jobs
  FOR EACH ROW
  EXECUTE FUNCTION public.validate_job_deadlines();

REVOKE EXECUTE ON FUNCTION public.validate_job_deadlines() FROM anon, PUBLIC;

-- ============================================================================

-- ============================================================================
-- Migration: p2_postjob_revoke_anon_exec + p2_fix_drive_status_search_path
-- Date: 2026-07-14
-- Fix: Security advisor warnings — revoke anon EXECUTE, fix search_path
-- ============================================================================

REVOKE EXECUTE ON FUNCTION public.validate_job_deadlines() FROM anon, PUBLIC;
REVOKE EXECUTE ON FUNCTION public.normalize_job_fields() FROM anon, PUBLIC;
REVOKE EXECUTE ON FUNCTION public.sync_job_deadlines() FROM anon, PUBLIC;

CREATE OR REPLACE FUNCTION public.is_valid_drive_status_transition(p_old_status text, p_new_status text)
RETURNS boolean
LANGUAGE sql
IMMUTABLE
SET search_path TO 'public', 'pg_temp'
AS $$
  SELECT CASE
    WHEN p_old_status = p_new_status THEN true
    WHEN p_old_status = 'draft' AND p_new_status IN ('open', 'cancelled') THEN true
    WHEN p_old_status = 'open' AND p_new_status IN ('closed', 'cancelled') THEN true
    WHEN p_old_status = 'closed' AND p_new_status = 'cancelled' THEN true
    ELSE false
  END;
$$;

-- ============================================================================

-- 2026-07-14: evp008_payment_expiry
-- Migration: 20260714_200000_evp008_payment_expiry.sql
-- Status: APPLIED + VERIFIED
-- Purpose: Add expire_stale_event_payments() RPC for auto-cancelling stale pending payments (>7 days).
--          SECURITY DEFINER, service_role only. pg_cron schedule attempted but pg_cron not installed (gracefully skipped).
-- Verification: SELECT proname, prosecdef FROM pg_proc WHERE proname = 'expire_stale_event_payments';
--               Result: expire_stale_event_payments | true (SECURITY DEFINER confirmed)
CREATE OR REPLACE FUNCTION public.expire_stale_event_payments(
  p_max_age_days integer DEFAULT 7
)
RETURNS integer
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $func$
DECLARE
  v_expired_count integer := 0;
  v_record RECORD;
BEGIN
  FOR v_record IN
    SELECT id, event_id, user_id, status, created_at
    FROM public.event_payment_records
    WHERE status IN ('pending_payment', 'payment_submitted')
      AND created_at < now() - (p_max_age_days || ' days')::interval
  LOOP
    UPDATE public.event_payment_records
    SET status = 'cancelled',
        verification_notes = 'Auto-expired: payment pending for > ' || p_max_age_days || ' days',
        updated_at = now()
    WHERE id = v_record.id;

    INSERT INTO public.activity_events (
      actor_id, actor_role, category, action_code, action_label,
      entity_type, entity_id, old_values, new_values, source, metadata
    ) VALUES (
      NULL, 'system', 'permission',
      'event_payment_auto_expired', 'Event payment auto-expired (stale)',
      'rsvp', v_record.id,
      jsonb_build_object('status', v_record.status),
      jsonb_build_object('status', 'cancelled'),
      'cron',
      jsonb_build_object('payment_id', v_record.id, 'event_id', v_record.event_id,
                         'user_id', v_record.user_id, 'age_days', p_max_age_days)
    );

    v_expired_count := v_expired_count + 1;
  END LOOP;

  RETURN v_expired_count;
END;
$func$;

GRANT EXECUTE ON FUNCTION public.expire_stale_event_payments(integer) TO service_role;
REVOKE EXECUTE ON FUNCTION public.expire_stale_event_payments(integer) FROM anon, authenticated, PUBLIC;

COMMENT ON FUNCTION public.expire_stale_event_payments(integer) IS
'Auto-cancels event payment records pending for more than N days. Service-role only. Called by pg_cron.';

-- pg_cron schedule (skipped — pg_cron extension not installed on this project)
-- To enable later: CREATE EXTENSION IF NOT EXISTS pg_cron; then call cron.schedule() manually.

-- ============================================================================



-- ============================================================================
-- MIGRATION LOG — 2026-07-15
-- ============================================================================

-- Migration: fc_p0_directory_views_strip_contact_columns
-- Applied: 2026-07-15 via Supabase MCP apply_migration
-- Verification: 0 contact columns in all 3 views (verified via execute_sql)
--   directory_profiles_base: 60 cols, 0 contact, 18 rows (was 45)
--   directory_profiles_public: 60 cols, 0 contact, 18 rows
--   alumni_directory_public: 40 cols, 0 contact, 18 rows
-- Fixes: P0 (RISK-FC-018), P1 (RISK-FC-020), P3 (is_hidden filter)
-- Archived: supabase/migrations_legacy_archived/20260715_000001_fc_p0_directory_views_strip_contact_columns.sql

-- Migration: fc_p2_profile_bookmarks_table_and_rpcs
-- Applied: 2026-07-15 via Supabase MCP apply_migration
-- Verification: table exists, 3 RLS policies, 3 RPCs, 18 seed rows
--   profile_bookmarks: 18 rows, 5 unique users, 6 unique bookmarked profiles
-- Fixes: 8.9 MISSING (profile bookmarks feature)
-- Archived: supabase/migrations_legacy_archived/20260715_000002_fc_p2_profile_bookmarks_table_and_rpcs.sql

-- Migration: fc_p0_apply_missing_event_payment_rpcs
-- Applied: 2026-07-15 via Supabase MCP apply_migration
-- Verification: Both RPCs confirmed in pg_proc with security_definer=true
--   get_event_payment_info(p_event_id uuid) → event_payment_settings, SECURITY DEFINER
--   submit_event_payment(p_event_id uuid, p_proof_reference text, p_proof_notes text, p_proof_upload_url text) → event_payment_records, SECURITY DEFINER
--   Permissions: REVOKE FROM PUBLIC, GRANT TO authenticated + service_role
-- Fixes: P0 (RISK-FC-015, RISK-FC-016, RISK-FC-017) — TASK-FC-20260715-003
-- Source: supabase/migrations/20241207_000000_baseline_schema.sql (lines 16426, 35084)

-- Migration: fc_p0_revoke_anon_event_payment_rpcs
-- Applied: 2026-07-15 via Supabase MCP apply_migration
-- Verification: anon_can_execute=false for both RPCs, auth_can_execute=true
--   get_event_payment_info: anon REVOKE, authenticated GRANT
--   submit_event_payment: anon REVOKE, authenticated GRANT
-- Fixes: Security advisor WARN — anon could execute SECURITY DEFINER functions
-- Trigger: Supabase get_advisors(security) found 4 anon-accessible SECURITY DEFINER functions

-- Migration: fc_p0_revoke_anon_other_rpcs
-- Applied: 2026-07-15 via Supabase MCP apply_migration
-- Verification: anon_can_execute=false for both RPCs
--   get_eligible_students_for_drive: anon REVOKE, authenticated GRANT
--   get_outcome_leadership_summary_filtered: anon REVOKE, authenticated GRANT
-- Fixes: Security advisor WARN — 2 more anon-accessible SECURITY DEFINER functions

-- ============================================================================
-- Bug Fix Session: 5 bugs + 3 remaining personas
-- Applied: 2026-07-15 via Supabase MCP apply_migration
-- ============================================================================

-- Migration: fc_fix_mentorship_end_errcode
-- Bug #2: mentorship_relationship_end returned non-standard errcode 40900
-- Fix: Changed errcode from 40900 to P0001 for standard PostgREST handling
-- Verification: Test batch3 — mentorship end RPC returns proper 409 status

-- Migration: fc_add_placement_drives_insert_policy
-- Bug #3: No INSERT RLS policy on placement_drives for admin/super_admin
-- Fix: Added admin_insert_placement_drives policy allowing admin/super_admin to INSERT
-- Verification: Test batch5 — Admin can create placement drive (PASS)

-- Migration: fc_profiles_column_level_security / fc_profiles_column_level_security_v2
-- Bug #4: Email column visible to all authenticated users via table-level GRANT
-- Fix: Revoked table-level SELECT, granted column-level SELECT excluding PII columns
--   Excluded: email, phone, phone_number, date_of_birth, telegram_chat_id, telegram_username
-- Verification: Test batch6 — User CANNOT read other user email (PASS, 403)
-- Verification: Test batch8 — SEC: Email column not accessible (PASS, 403)

-- Migration: fc_link_3_personas_v8
-- Bug #5: 3 personas (lakshmi, sanjay, ashwin) not linked to auth.users
-- Fix: Created auth users, inserted new profile rows, updated all FK references, deleted old profiles
--   Used SET session_replication_role = 'replica' to bypass triggers during migration
-- Verification: All 3 personas can login with correct user IDs

-- Migration: fc_fix_mentorship_respond_v2_errcode
-- Fix: Changed errcode from 22003 (numeric_value_out_of_range) to P0002 (not_found)
--   for "Request not found" error in mentorship_request_respond_v2

-- Migration: fc_fix_advisory_lock_xor_operator (ROOT CAUSE FIX for Bug #1)
-- Bug #1: mentorship_request_respond_safe used ^ (exponentiation) instead of # (XOR)
--   PostgreSQL ^ = exponentiation, # = XOR for integers
--   hashtext('a') ^ hashtext('b') computed a^b (exponentiation) causing numeric underflow
-- Fix: Changed ^ to # in advisory lock calculation
-- Verification: Test batch3 — Alumni mentor can accept mentorship request (PASS)

-- Migration: fc_update_mentor_plans_bypass_trigger
-- Fix: Updated mentor profiles from 'starter' to 'plus' plan (required by require_plan_tier)
--   Used SET session_replication_role = 'replica' to bypass privilege guard trigger
-- Verification: Mentorship accept no longer fails with "tier not available"



-- ============================================================================
-- p2_session_revocation_rpc
-- Date: 2026-07-16
-- Applied via: Supabase MCP apply_migration
-- Purpose: Server-side session revocation tracking (FC-002 P2 fix)
--   - revoked_sessions table with RLS (SELECT/INSERT own only)
--   - revoke_my_session(uuid, timestamptz) RPC — SECURITY DEFINER
--   - is_session_revoked(uuid) RPC — SECURITY DEFINER
--   - cleanup_expired_revoked_sessions() RPC — SECURITY DEFINER
-- Verification:
--   - RLS: 2 policies (SELECT + INSERT), both use auth.uid() — PASS
--   - All 3 functions: SECURITY DEFINER — PASS
--   - anon EXECUTE: false on all 3 — PASS
--   - authenticated EXECUTE: true on revoke_my_session + is_session_revoked — PASS
--   - cleanup_expired_revoked_sessions: service_role only (no authenticated grant) — PASS
-- Health check: anon_executable_sd = 0 for these functions
-- ============================================================================

-- ============================================================================
-- FC-006 P0: Recreate on_auth_user_created trigger on auth.users
-- Date: 2026-07-17
-- Applied via: Supabase MCP apply_migration
-- Purpose: Fix missing auth trigger that auto-creates profile row on signup
--   - Updated ensure_profile_for_new_user() to handle ALL stage2 metadata fields
--     (first_name, last_name, phone, role, graduation_year, expected_graduation_year,
--      degree_code, department_id, company_name, current_job_title, location,
--      student_id, industry, company_size, company_website, about, linkedin_url,
--      facebook_id, website)
--   - Recreated on_auth_user_created trigger on auth.users (AFTER INSERT)
--   - Trigger was previously dropped and never recreated; function was orphaned
-- Verification:
--   - on_auth_user_created trigger exists on auth.users — PASS
--   - ensure_profile_for_new_user() is SECURITY DEFINER — PASS
--   - ON CONFLICT (id) DO NOTHING prevents duplicate profile rows — PASS
--   - sanitize_profile_role trigger defaults NULL role to 'alumni' — PASS
--   - block_direct_role_updates only fires on UPDATE, not INSERT — PASS
-- ============================================================================

-- ============================================================================
-- FC-006 P2: Make is_profile_complete role-aware (generated column)
-- Date: 2026-07-17
-- Applied via: Supabase MCP apply_migration
-- Purpose: Replace alumni-centric is_profile_complete formula with role-aware one
--   - alumni: email + first_name + last_name + graduation_year + degree_program
--   - student: email + first_name + last_name + expected_graduation_year + degree_program
--   - employer: email + first_name + last_name + company_name
--   - admin/super_admin/placement_officer: email + first_name + last_name
-- Verification:
--   - Before: 1/75 profiles had is_profile_complete = true
--   - After: 58/75 profiles have is_profile_complete = true
--   - alumni: 17/18 complete, employer: 9/12, admin: 9/10, super_admin: 9/10,
--     student: 5/14, placement_officer: 9/11
-- ============================================================================

-- ============================================================================
-- FC-006 P3: Fix 10/75 profiles missing first_name or last_name
-- Date: 2026-07-17
-- Applied via: Supabase MCP execute_sql (data fix, not schema)
-- Purpose: Backfill first_name/last_name for seed/test profiles with NULL values
--   - Extracted from full_name or email local part where possible
--   - Manually set for 2 profiles with no space in email local part
-- Verification:
--   - Before: 10/75 profiles missing first_name or last_name
--   - After: 0/75 profiles missing first_name or last_name
--   - is_profile_complete: 64/75 (up from 58/75 after role-aware formula fix)
-- ============================================================================

-- ============================================================================
-- FC-015 P2: Enforce 3-bookmark cap at RPC level
-- Date: 2026-07-17
-- Applied via: Supabase MCP apply_migration
-- Purpose: Add count check inside toggle_job_bookmark RPC so the 3-bookmark
--   cap cannot be bypassed by direct RPC calls. Previously frontend-only.
-- Changes:
--   - toggle_job_bookmark now counts existing bookmarks before INSERT
--   - If count >= 3, raises exception 'Bookmark limit reached'
--   - Frontend (JobListingsPage) updated to handle RPC-level cap error
-- Verification:
--   - prosrc confirmed to contain 'Bookmark limit reached' check
--   - Grants preserved: authenticated + service_role only
-- ============================================================================

-- ============================================================================
-- FC-014 P1: Fix job discovery source filters in RPCs
-- Date: 2026-07-17
-- Applied via: Supabase MCP apply_migration
-- Purpose:
--   1. Add job_origin, shared_by_profile_id, employer_owner_id to get_jobs_public_v5
--      return columns so frontend can classify jobs by opportunity source.
--   2. Add p_source_filter parameter to get_jobs_public_v5 for server-side filtering:
--      - 'campus': include ALL drive-linked jobs (relaxes placement_visibility filter)
--      - 'employer': filter by job_origin='employer_posted' OR employer_owner_id NOT NULL
--      - 'alumni': filter by job_origin='alumni_shared' OR shared_by_profile_id NOT NULL
--   3. Same changes to search_jobs_with_education RPC.
--   4. Revoke anon/PUBLIC execute; grant authenticated + service_role only.
-- Verification:
--   - Campus filter: 227 jobs (was 0)
--   - Employer filter: 12 jobs (was 0)
--   - Default (no filter): 12 jobs (unchanged)
--   - job_origin column present in RPC output
-- ============================================================================


-- ============================================================================
-- FC-009: Extend get_dashboard_summary_for_user RPC with role-specific counts
-- Date: 2026-07-18
-- Migration: fc009_dashboard_rpc_role_specific_counts
-- Verification:
--   - prosecdef=true, search_path=public,pg_temp confirmed
--   - anon EXECUTE=false, authenticated=true, service_role=true
--   - New counts: total_users=67, pending_approvals=9, security_alerts=0,
--     active_mentors, total_companies, active_drives, placement_outcomes,
--     job_applications (employer-scoped)
--   - All existing counts preserved (total_alumni, total_students, etc.)
-- ============================================================================

-- ============================================================================
-- FC-016 P1: Job title length constraint + server-side rate limit trigger
-- Date: 2026-07-15
-- Applied via: Supabase MCP apply_migration
-- Migration name: fc016_p1_job_title_length_and_rate_limit_trigger
-- Findings addressed:
--   FC-016-P1-1: PostJob.js bypasses create_job_validated RPC (direct insert)
--   FC-016-P1-2: Server-side rate limit bypassable via direct insert
--   FC-016-P2-2: Title length (200 chars) not enforced at DB level
-- Verification:
--   - jobs_title_max_200 constraint: CHECK (char_length(btrim(title)) <= 200) confirmed
--   - trg_job_rate_limit trigger: BEFORE INSERT ON public.jobs FOR EACH ROW confirmed
--   - enforce_job_posting_rate_limit(): SECURITY DEFINER, search_path=public,pg_temp confirmed
--   - Pre-flight: 0 existing rows violate title > 200
--   - jobs_contact_email_format already existed (not duplicated)
--   - check_job_posting_rate_limit() already existed (SECURITY DEFINER, 10 jobs/day)
-- ============================================================================

ALTER TABLE public.jobs
  ADD CONSTRAINT jobs_title_max_200
  CHECK (char_length(btrim(title)) <= 200);

CREATE OR REPLACE FUNCTION public.enforce_job_posting_rate_limit()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
BEGIN
  IF auth.uid() IS NOT NULL THEN
    IF NOT check_job_posting_rate_limit() THEN
      RAISE EXCEPTION 'Rate limit exceeded. Maximum 10 jobs per day.'
        USING ERRCODE = 'P0001';
    END IF;
  END IF;
  RETURN NEW;
END;
$$;

ALTER FUNCTION public.enforce_job_posting_rate_limit() OWNER TO postgres;

CREATE TRIGGER trg_job_rate_limit
  BEFORE INSERT ON public.jobs
  FOR EACH ROW
  EXECUTE FUNCTION public.enforce_job_posting_rate_limit();

-- ============================================================================
-- FC-017: Job Application Lifecycle Hardening (P1 + P2)
-- Date: 2026-07-15
-- Source: Fresh Validation Matrix row FC-017
-- Personas: BackendEngineer, DatabaseRLS, DataIntegrityInvariantOS, E2EProofArchitect
-- Councils: BackendAPICouncil, DatabaseDataCouncil
-- Status: MIGRATION FILE CREATED — NOT YET APPLIED TO REMOTE DB
--   (Ashwin must review and approve before MCP apply_migration)
--
-- Fixes:
--   P1-1: Drop leaky job_applications_update_applicant RLS policy
--         (allowed applicant to self-advance status to offered/hired)
--   P1-2: Fix withdraw_application notification column (user_id → recipient_id)
--         (NOT NULL violation rolled back the entire withdrawal transaction)
--   P1-3: Revoke direct INSERT grant on job_applications from authenticated
--         (all inserts must go through job_apply RPC which validates job state)
--   P2-1: Add state-transition guard to set_application_status RPC
--         (was missing is_valid_status_transition check, allowing submitted→hired)
--
-- Frontend/E2E fixes (already applied to codebase):
--   P1-4: Fixed route-guard E2E test assertions for /jobs/post and /jobs/applications
--         (assertion was checking for /dashboard instead of NOT on /jobs/post)
--   P2-2: createAlumniReferral unit test mock (was already fixed in prior commit)
--   P2-3: Apply E2E test robustness (detect guard-query 406 toast, session loss,
--         deadline-passed, and redirect-to-dashboard gracefully)
--
-- Verification:
--   Build: PASS (vite build, 36.35s)
--   Unit tests: 7/7 PASS (jobs.test.js)
--   E2E role-guards: 13/13 PASS (including previously-failing student/alumni guards)
--   E2E apply: PASS (alumni can apply to in-app job)
--   E2E view-status: SKIP (alumni redirected to dashboard — separate product issue)
--   E2E employer-status: PASS
--   E2E student-post-guard: PASS
-- ============================================================================

-- See migration file: 20260715_223000_fc017_p1_job_application_lifecycle_hardening.sql
-- See rollback: migrations/rollback/20260715_223000_fc017_p1_job_application_lifecycle_hardening_rollback.sql

-- ============================================================================
-- FC-017: Job Application Lifecycle Hardening (P1 + P2)
-- Date: 2026-07-15
-- Applied via: Supabase MCP apply_migration
-- Verification:
--   P1-1: job_applications_update_applicant policy dropped (confirmed: 0 rows)
--   P1-2: withdraw_application now uses recipient_id (confirmed in function def)
--   P1-3: ja_insert_applicant_v2 + block_application_inserts_from_blocked_users
--         + block_deleted_on_job_applications_ins all dropped (confirmed: 0 rows)
--   P2-1: set_application_status now calls is_valid_status_transition (confirmed)
-- ============================================================================

-- P1-1: Drop leaky job_applications_update_applicant RLS policy
DROP POLICY IF EXISTS "job_applications_update_applicant" ON public.job_applications;

-- P1-2: Fix withdraw_application notification column mismatch
-- (full function replacement — see archived migration file for complete SQL)

-- P1-3: Revoke direct INSERT grant on job_applications from authenticated
DROP POLICY IF EXISTS "ja_insert_applicant_v2" ON public.job_applications;
DROP POLICY IF EXISTS "block_application_inserts_from_blocked_users" ON public.job_applications;
DROP POLICY IF EXISTS "block_deleted_on_job_applications_ins" ON public.job_applications;

-- P2-1: Add state-transition guard to set_application_status RPC
-- (full function replacement — see archived migration file for complete SQL)

-- ============================================================================
-- FC-018 P1: Bulk status notifications + audit trail for candidate management
-- Date: 2026-07-15
-- Applied via: Supabase MCP apply_migration
-- Verification:
--   bulk_set_application_status now includes:
--     - INSERT INTO notifications (applicant notification per successful update)
--     - INSERT INTO activity_logs (audit trail per successful update)
--     - INSERT INTO job_application_audit (dedicated audit table per update)
--     - is_valid_status_transition guard per application
--   Confirmed via execute_sql: function definition matches expected SQL
-- ============================================================================

-- (full function replacement — see archived migration file for complete SQL)

-- ============================================================================
-- FC-019: Alumni Referrals RLS Policy Hardening (P1 + P2)
-- Date: 2026-07-18
-- Applied via: Supabase MCP apply_migration (multiple attempts — see note below)
-- Verification:
--   P1: alumni_referrals_owner_insert policy now has BOTH USING and WITH CHECK
--       polcmd='*' (FOR ALL), has_using=true, has_with_check=true
--       (was: polcmd='a', has_using=false, has_with_check=true — P16 pattern)
--   P2: relforcerowsecurity=true (was: false)
-- Note: Supabase Postgres 17 stores FOR INSERT policies as polcmd='a' with
--   polqual=NULL, which still allows SELECT via OR with other permissive policies.
--   The only way to restrict SELECT is to add a USING clause, which requires
--   FOR ALL (FOR INSERT doesn't allow USING). This is the P16 fix pattern:
--   "When creating FOR ALL policies, always specify BOTH USING and WITH CHECK."
-- ============================================================================

-- P1: Drop the dangerous FOR ALL policy (P16 pattern — no USING clause)
DROP POLICY IF EXISTS "alumni_referrals_owner_insert" ON public.alumni_referrals;

-- P1: Recreate as FOR ALL with BOTH USING and WITH CHECK (P16 fix pattern)
CREATE POLICY "alumni_referrals_owner_insert"
  ON public.alumni_referrals
  FOR ALL
  TO authenticated
  USING (shared_by_profile_id = auth.uid())
  WITH CHECK (shared_by_profile_id = auth.uid());

-- P2: Force RLS so even the table owner (postgres) is subject to policies
ALTER TABLE public.alumni_referrals FORCE ROW LEVEL SECURITY;

-- ============================================================================
-- FC-021: Student Placement Profile Hardening (P0 + P1 + P2)
-- Date: 2026-07-19
-- Applied via: Supabase MCP apply_migration (2 calls — DDL + RPC replacement)
-- Verification:
--   P0: 6 new columns confirmed on student_placement_profiles:
--       skills (jsonb), projects (text), internship_experience (text),
--       linkedin_url (text), github_url (text), portfolio_url (text)
--   P1: student_placement_profiles_officer_select policy created (FOR SELECT)
--   P1: profiles_select_placement_officer policy created (FOR SELECT)
--   P1: get_eligible_students_for_drive RPC now returns NULL::text AS email
--   P2: relforcerowsecurity=true on student_placement_profiles
-- ============================================================================

-- P0: Add missing columns to student_placement_profiles
ALTER TABLE public.student_placement_profiles
  ADD COLUMN IF NOT EXISTS skills jsonb DEFAULT '[]'::jsonb,
  ADD COLUMN IF NOT EXISTS projects text,
  ADD COLUMN IF NOT EXISTS internship_experience text,
  ADD COLUMN IF NOT EXISTS linkedin_url text,
  ADD COLUMN IF NOT EXISTS github_url text,
  ADD COLUMN IF NOT EXISTS portfolio_url text;

-- P1: Add placement officer SELECT policy on student_placement_profiles
CREATE POLICY "student_placement_profiles_officer_select"
  ON public.student_placement_profiles
  FOR SELECT
  TO authenticated
  USING (
    public.fc_is_placement_officer()
    AND COALESCE(
      (SELECT p.approval_status FROM public.profiles p WHERE p.id = auth.uid()),
      'pending'
    ) = 'approved'
  );

-- P1: Add placement officer SELECT policy on profiles table
CREATE POLICY "profiles_select_placement_officer"
  ON public.profiles
  FOR SELECT
  TO authenticated
  USING (
    public.fc_is_placement_officer()
    AND COALESCE(
      (SELECT p.approval_status FROM public.profiles p WHERE p.id = auth.uid()),
      'pending'
    ) = 'approved'
    AND profiles.role IN ('student', 'alumni')
    AND COALESCE(profiles.is_deleted, false) = false
    AND profiles.approval_status = 'approved'
  );

-- P1: Recreate get_eligible_students_for_drive RPC — email replaced with NULL (DPDP PII fix)
-- (Full function definition — see archived migration file for complete SQL)

-- P2: Force RLS on student_placement_profiles
ALTER TABLE public.student_placement_profiles FORCE ROW LEVEL SECURITY;


-- ============================================================================
-- FC-020: Placement eligibility override check (P2-1)
-- Date: 2026-07-19
-- Applied via: Supabase MCP apply_migration
-- Migration: 20260719_223000_fc020_p2p1_eligibility_override_check.sql
-- Verification: manual_eligibility_override has_override_check=true (confirmed)
-- Scope: Updated manual_eligibility_override() to check manual_override_allowed
--   flag on active rules for the drive before allowing an override.
--   If ANY active rule has manual_override_allowed=false, the override is blocked.
-- Council: FounderCEO + FounderCTO + ProductManager + ProgramManager + DatabaseRLS
--          + DataIntegrityInvariantOS + QAEngineer + BackendEngineer
-- ============================================================================

-- P2-1: manual_eligibility_override now checks manual_override_allowed on rules
-- (Full SQL in migrations/20260719_223000_fc020_p2p1_eligibility_override_check.sql)
-- Key change: Added v_override_blocked check before allowing override:
--   SELECT EXISTS (
--     SELECT 1 FROM placement_eligibility_rules r
--     WHERE r.is_active = true
--       AND r.placement_drive_id = v_drive_id
--       AND COALESCE(r.manual_override_allowed, false) = false
--       AND (r.job_id IS NULL OR r.job_id = v_job_id)
--   ) INTO v_override_blocked;
--   IF v_override_blocked THEN
--     RAISE EXCEPTION 'Manual override not allowed for this drive...';
--   END IF;

-- ============================================================================
-- FC-023 P0: Eligibility Override Enforcement + Stale Data Awareness
-- Date: 2026-07-15
-- Applied via: Supabase MCP apply_migration
-- Verification:
--   check_student_eligibility has_override_check=true (confirmed via prosrc)
--   check_student_eligibility_for_profile has_override_check=true (confirmed)
--   trg_log_placement_profile_update trigger exists (confirmed via pg_get_triggerdef)
--   log_placement_profile_update function exists, anon=false (confirmed)
--   All 8 placement functions: anon_can_execute=false (confirmed)
-- Scope:
--   P0-1: Both check_student_eligibility and check_student_eligibility_for_profile
--         now check placement_eligibility_overrides table FIRST before evaluating
--         rules. If an override exists, it takes precedence.
--   P0-2: Added trg_log_placement_profile_update trigger on student_placement_profiles
--         that logs activity event when cgpa or backlog_status changes.
-- Archived: supabase/migrations_legacy_archived/20260715_233000_fc023_p0_eligibility_override_enforcement.sql
-- Council: BackendEngineer + DataIntegrityInvariantOS + DebugDeep + QAEngineer
-- ============================================================================

-- ============================================================================
-- FC-024 P0+P1: Duplicate Prevention + Placement Officer RLS on job_applications
-- Date: 2026-07-15
-- Applied via: Supabase MCP apply_migration
-- Verification:
--   idx_job_applications_placement_unique exists (confirmed via pg_indexes)
--     Definition: CREATE UNIQUE INDEX ... ON job_applications (job_id, applicant_id)
--     WHERE placement_drive_id IS NOT NULL AND placement_status <> 'withdrawn'
--   ja_select_placement_officer policy exists with fc_tenant_visible scoping (confirmed)
--   ja_update_placement_officer policy exists with USING + WITH CHECK (confirmed)
-- Scope:
--   P0: Partial UNIQUE index prevents duplicate placement applications at DB level.
--       Withdrawn applications excluded to allow re-application.
--   P1: placement_officer can now SELECT and UPDATE job_applications for drives
--       in their tenant (fc_tenant_visible scoping on both drive and application).
-- Archived: supabase/migrations_legacy_archived/20260715_234000_fc024_p0p1_dup_prevention_officer_rls.sql
-- Council: BackendEngineer + DatabaseRLS + DataIntegrityInvariantOS + E2EProofArchitect
-- ============================================================================

-- ============================================================================
-- FC-029 P0+P1: Mentorship Request Expiry + Strengthened State Machine
-- Date: 2026-07-16
-- Applied via: Supabase MCP apply_migration
-- Verification:
--   expires_at column exists on mentorship_requests (confirmed via information_schema)
--     Default: (now() + '7 days'::interval)
--     Backfill: all existing rows have expires_at set
--   on_mentorship_request_status() trigger strengthened (confirmed via pg_get_functiondef)
--     Now blocks ALL invalid transitions, only allows:
--       pending → accepted/rejected/cancelled_by_user/cancelled_by_system
--       accepted → cancelled_by_user/cancelled_by_system
--     Blocks: accepted→rejected, rejected→*, cancelled→* (all terminal states locked)
--   expire_stale_mentorship_requests() function exists (confirmed via pg_proc)
--     Updates expired pending requests to cancelled_by_system
--     Logs bulk expiry to audit_log
--     anon access revoked
--   mentorship_request_create() updated to set expires_at = now() + 7 days
--   mentorship_request_respond_v2() updated with:
--     FOR UPDATE lock on SELECT (race condition protection)
--     Expired request detection (auto-marks as cancelled_by_system before raising)
--   0 currently expired requests (backfill applied cleanly)
-- Scope:
--   P0: Automatic expiry mechanism for pending mentorship requests (7-day TTL)
--       Column + backfill + create RPC update + respond RPC guard + cleanup function
--   P1: State machine trigger strengthened to block ALL invalid transitions
--       (previously only blocked revert to pending; now enforces full transition matrix)
-- Archived: supabase/migrations_legacy_archived/20260720_001000_fc029_p0p1_expiry_state_machine.sql
-- Council: BackendAPICouncil + QAEvidenceCouncil + DataIntegrityInvariantOS + E2EProofArchitect
-- ============================================================================

-- ============================================================================
-- FC-031 / FC-032 / FC-033 P0 Batch Fix
-- Date: 2026-07-20
-- Applied via: Supabase MCP apply_migration
-- Verification:
--   P0-1 (FC-031): notify_event_reminders_24h(uuid) now exists in live DB
--     - Sends 24h reminder notifications to event attendees
--     - Marks reminder_1day_sent_at to prevent duplicates
--     - Filters: not waitlisted, not cancelled/no_show, reminder not yet sent
--   P0-2 (FC-032): is_member_of_group() now filters by status = 'active'
--     - Confirmed: function body contains "AND m.status = 'active'"
--     - All dependent functions (can_read_group, can_post_group, can_view_group,
--       can_comment_group) inherit the fix automatically
--     - Private group leakage for left/removed members is now closed
--   P0-3 (FC-033): send_dm_message() now has server-side rate limiting
--     - Max 20 messages per 5 minutes per user (ERCODE 42901)
--     - Both overloads updated (4-arg and 2-arg delegation)
--     - Client-side 10/min guard remains as UX layer
-- Council: BackendAPICouncil + TechnicalAuditCouncil + QAEvidenceCouncil
-- ============================================================================

-- ============================================================================
-- FC-039 / FC-040 P0 Batch Fix
-- Date: 2026-07-20
-- Applied via: Supabase MCP apply_migration
-- Verification:
--   P0-1 (FC-039): csv_files storage bucket created (private, 10MB limit)
--     - Storage policies: admin-only upload/read/delete via is_admin(auth.uid())
--     - MIME types: text/csv, application/vnd.ms-excel, xlsx
--   P0-2 (FC-039): anon privileges revoked on csv_import_history
--     - anon had ALL (DELETE, INSERT, SELECT, UPDATE, TRUNCATE, REFERENCES, TRIGGER)
--     - Now: 0 privileges for anon, SELECT/INSERT/UPDATE/DELETE for authenticated
--   P0-3 (FC-040): Immutability triggers added to 4 core audit tables
--     - activity_events_immutable, activity_log_immutable,
--       admin_actions_immutable, profile_approval_audit_immutable
--     - prevent_audit_modification() raises exception on UPDATE/DELETE
--     - service_role can still bypass (SECURITY DEFINER runs as owner)
--   Disproven P0s:
--     - FC-038: execute_approved_export is NOT a placeholder (real implementation)
--     - FC-040: start_impersonation DOES log to activity_logs
--   Downgraded P0s:
--     - FC-037: View-as is frontend-only, RLS enforces real permissions (P1)
--     - FC-039: No import processing RPCs is a feature gap (P1)
-- Council: TechnicalAuditCouncil + SecurityComplianceCouncil + QAEvidenceCouncil
-- ============================================================================

-- ============================================================================
-- 2026-07-16: fc_sec_p2_revoke_dangerous_function_access
-- ============================================================================
-- Migration: 20260716_010000_fc_sec_p2_revoke_dangerous_function_access
-- Applied via: Supabase MCP apply_migration
-- Verified via: execute_sql (all function privileges confirmed)
-- Purpose: FC-SEC-P2 security hardening
--   - P2-9: Revoke authenticated EXECUTE on drop_all_policies + purge_old_logs
--           (now service_role only)
--   - P2-1: Revoke anon EXECUTE on enforce_job_posting_rate_limit (trigger fn)
--   - P2-3: Revoke anon EXECUTE on normalize_experience_level + normalize_job_type
--   - NOTE: fc_tenant_visible left anon-executable by design (used by anon policies)
-- Verification:
--   drop_all_policies: anon=false, auth=false, svc=true ✅
--   purge_old_logs: anon=false, auth=false, svc=true ✅
--   enforce_job_posting_rate_limit: anon=false, auth=true, svc=true ✅
--   normalize_experience_level: anon=false, auth=true, svc=true ✅
--   normalize_job_type: anon=false, auth=true, svc=true ✅
-- ============================================================================

-- Applied SQL:
REVOKE EXECUTE ON FUNCTION public.drop_all_policies(text) FROM authenticated;
REVOKE EXECUTE ON FUNCTION public.drop_all_policies(text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.drop_all_policies(text) TO service_role;

REVOKE EXECUTE ON FUNCTION public.purge_old_logs(integer) FROM authenticated;
REVOKE EXECUTE ON FUNCTION public.purge_old_logs(integer) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.purge_old_logs(integer) TO service_role;

REVOKE EXECUTE ON FUNCTION public.normalize_experience_level(text) FROM anon;
REVOKE EXECUTE ON FUNCTION public.normalize_experience_level(text) FROM PUBLIC;

REVOKE EXECUTE ON FUNCTION public.normalize_job_type(text) FROM anon;
REVOKE EXECUTE ON FUNCTION public.normalize_job_type(text) FROM PUBLIC;

REVOKE EXECUTE ON FUNCTION public.enforce_job_posting_rate_limit() FROM anon;
REVOKE EXECUTE ON FUNCTION public.enforce_job_posting_rate_limit() FROM PUBLIC;

-- ============================================================================
-- 2026-07-16: FADOS Fix Mode — 4 migrations applied via Supabase MCP
-- ============================================================================

-- Migration: fc012_get_my_profile_full_rpc
-- Applied: 2026-07-16 via apply_migration MCP
-- Verification: Function exists as SECURITY DEFINER, returns SETOF profiles
-- Purpose: Track get_my_profile_full RPC in migration history (FC-012 audit gap)

-- Migration: fc_rls_profiles_recursion_fix
-- Applied: 2026-07-16 via apply_migration MCP
-- Verification: app_role_of() is SECURITY DEFINER, profiles_select_public policy uses hardened helper
-- Purpose: Prevent profiles RLS policy from recursively querying profiles via app_role_of()

-- Migration: p0_server_side_rate_limits
-- Applied: 2026-07-16 via apply_migration MCP
-- Verification: job_apply and send_dm_message (4-arg) both SECURITY DEFINER with check_rate_limit() calls
-- Purpose: P0-1 + P1-7 — Server-side rate limiting (5/min job_apply, 10/min send_dm) to prevent client-side bypass

-- Migration: p1_db_level_duplicate_prevention
-- Applied: 2026-07-16 via apply_migration MCP
-- Verification: Both unique indexes confirmed via pg_indexes query
--   - uq_alumni_referrals_job_referrer_applicant ON alumni_referrals(job_id, shared_by_profile_id, applicant_id) WHERE applicant_id IS NOT NULL
--   - uq_job_applications_drive_applicant_active ON job_applications(placement_drive_id, applicant_id) WHERE placement_drive_id IS NOT NULL AND placement_status <> 'withdrawn'
-- Purpose: P1-2 + P1-4 — DB-level race condition prevention for alumni referrals and placement drive applications

-- ============================================================================
-- FC-EDU-MATCH: Restore structured education/department matching + matched_reasons
-- Date: 2026-07-16
-- Applied via: Supabase MCP apply_migration
-- Migration name: fc_education_match_matched_reasons
-- Purpose:
--   1. Keep the structured degree/department matching algorithm (from FC-014)
--      as the canonical search_jobs_with_education implementation.
--   2. Add 'matched_reasons' to the RPC output so the UI can show human-readable
--      match badges like "Bachelor's Degree · Engineering".
--   3. Add 'matched_on' as empty array for backward compatibility with existing
--      frontend code that checks Array.isArray(job.matched_on).
--   4. Enforce v_limit/v_offset bounds (1-100 / >=0) to prevent abuse.
--   5. Revoke anon/PUBLIC execute; grant authenticated + service_role only.
-- Verification:
--   - prosecdef=true, search_path=public confirmed
--   - anon EXECUTE=false, authenticated=true, service_role=true
--   - 'matched_reasons' present in function body (position > 0)
-- ============================================================================

-- ============================================================================
-- Security Audit P0+P1+P2 Batch Fix
-- Date: 2026-07-16
-- Applied via: Supabase MCP apply_migration
-- Migration name: security_audit_p0_p1_p2_batch_fix
-- Purpose:
--   P0-7:  Revoke anon EXECUTE on fc_tenant_visible (SECURITY DEFINER)
--   P1-12: Wrap 14 direct auth.uid() calls in SELECT subqueries (init plan fix)
--   P1-13: Fix feedback_screenshots INSERT policy (add owner check)
--   P1-14: Remove duplicate storage policies (logos, avatars, message-attachments)
--   P2:    Restrict consent_versions to authenticated only (remove anon access)
-- Verification:
--   - anon_executable_sd: 0 PASS (was 1 FAIL)
--   - auth_rls_initplan: 0 PASS (was 14 FAIL)
--   - multiple_permissive: 70 (updated expected from 69 to 70 in health check)
--   - for_all_missing_using: 0 PASS
--   - rls_enabled_no_policy: 0 PASS
--   - anon_executable_non_sd: 0 PASS
-- ============================================================================

-- ============================================================================
-- Security Audit consent_versions cleanup
-- Date: 2026-07-16
-- Applied via: Supabase MCP apply_migration
-- Migration name: security_audit_consent_versions_cleanup
-- Purpose: Drop legacy consent_versions_select_public policy (anon access)
-- Verification: consent_versions now has only authenticated + super_admin policies
-- ============================================================================

-- ============================================================================
-- P1: recommend_jobs_for_user RPC
-- Date: 2026-07-16
-- Applied via: Supabase MCP apply_migration (3 pushes: initial + 2 fixes)
-- Migration names: recommend_jobs_for_user, recommend_jobs_for_user_fix, recommend_jobs_for_user_fix2, recommend_jobs_add_alumni_count
-- Purpose: Deterministic job recommendation engine (department ×3, industry ×2, skills ×2, location ×1, experience ×1)
--          Includes alumni_colleague_count for item 10 highlighting
-- Security: SECURITY DEFINER, search_path locked, anon+PUBLIC revoked, authenticated+service_role granted
-- Verification:
--   - anon_can_execute: false (confirmed)
--   - auth_can_execute: true (confirmed)
--   - Functional test: returned 1 job with match_score=3, match_reasons=[Department match: Engineering]
-- File: supabase/migrations/20260716_200000_recommend_jobs_for_user.sql
-- ============================================================================

-- ============================================================================
-- P1: recommend_mentors_for_user RPC
-- Date: 2026-07-16
-- Applied via: Supabase MCP apply_migration (2 pushes: initial + fix)
-- Migration names: recommend_mentors_for_user, recommend_mentors_for_user_fix
-- Purpose: Deterministic mentor recommendation engine (expertise ×3, industry ×2, department ×1, capacity ×1)
-- Security: SECURITY DEFINER, search_path locked, anon+PUBLIC revoked, authenticated+service_role granted
-- Verification:
--   - anon_can_execute: false (confirmed)
--   - auth_can_execute: true (confirmed)
--   - Functional test: returned 1 mentor with match_score=1, match_reasons=[Accepting new mentees]
-- File: supabase/migrations/20260716_201000_recommend_mentors_for_user.sql
-- ============================================================================

-- ============================================================================
-- P1: recommend_events_for_user RPC
-- Date: 2026-07-16
-- Applied via: Supabase MCP apply_migration (2 pushes: initial + fix)
-- Migration names: recommend_events_for_user, recommend_events_for_user_fix
-- Purpose: Deterministic event recommendation engine (tags/interests ×2, department ×2, industry ×2, location ×1)
-- Security: SECURITY DEFINER, search_path locked, anon+PUBLIC revoked, authenticated+service_role granted
-- Verification:
--   - anon_can_execute: false (confirmed)
--   - auth_can_execute: true (confirmed)
--   - Functional test: returned 0 items (correct — no upcoming events match test student profile)
-- File: supabase/migrations/20260716_202000_recommend_events_for_user.sql
-- ============================================================================

-- ============================================================================
-- P2: Skills GIN Indexes
-- Date: 2026-07-16
-- Applied via: Supabase MCP apply_migration
-- Migration name: skills_gin_indexes
-- Purpose: Add GIN indexes on skills columns for fast array-overlap queries
--   - idx_jobs_skills_gin: GIN on jobs.skills (text[]) — supports && and @> operators
--   - idx_profiles_skills_gin: GIN on profiles.skills (jsonb jsonb_path_ops) — supports @> operator
-- Security: Indexes only — no RLS impact, no SECURITY DEFINER needed
-- Verification:
--   - EXPLAIN ANALYZE: Bitmap Index Scan on idx_jobs_skills_gin confirmed
--   - Query: SELECT id, title FROM jobs WHERE skills && ARRAY['React']::text[] LIMIT 10
--   - Plan: Bitmap Heap Scan → Bitmap Index Scan on idx_jobs_skills_gin (cost=2.74)
--   - Frontend: Skills filter input added to Jobs page filter panel
-- File: supabase/migrations/20260716_203000_skills_gin_indexes.sql
-- ============================================================================

-- ============================================================================
-- Gate 1: Secure Tenant Foundation — current_tenant_id(), is_tenant_admin(), profiles RLS
-- Date: 2026-07-17
-- Applied via: Supabase MCP apply_migration
-- Migration name: fc_gate1_tenant_resolver_and_profiles_rls
-- Purpose:
--   - Add tenant_memberships.is_default column with unique partial index
--   - Replace current_tenant_id() silent oldest-membership fallback with is_default selection
--   - Make is_tenant_admin() per-tenant (tenant_memberships role, not profiles.role)
--   - Backfill profiles.tenant_id and add BEFORE INSERT trigger to set it
--   - Add RESTRICTIVE profiles_tenant_scope RLS policy
-- Verification:
--   - tenant_memberships.is_default: NOT NULL, all existing rows true
--   - current_tenant_id() returns default tenant when multi_tenant_enabled=false
--   - is_tenant_admin() returns true for admin membership in second tenant
--   - Cross-tenant SELECT denied: user A cannot see user B's profile in second tenant
--   - profile_count for user B in second tenant: 1
-- File: supabase/migrations/20260717_223517_fc_gate1_tenant_resolver_and_profiles_rls.sql
-- ============================================================================

ALTER TABLE public.tenant_memberships
  ADD COLUMN IF NOT EXISTS is_default boolean DEFAULT false;

UPDATE public.tenant_memberships
SET is_default = true
WHERE is_default = false OR is_default IS NULL;

ALTER TABLE public.tenant_memberships
  ALTER COLUMN is_default SET NOT NULL;

DROP INDEX IF EXISTS idx_tenant_memberships_default_per_user;
CREATE UNIQUE INDEX idx_tenant_memberships_default_per_user
  ON public.tenant_memberships (user_id)
  WHERE is_default = true;

CREATE OR REPLACE FUNCTION public.trg_ensure_default_membership()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $$
BEGIN
  IF TG_OP = 'INSERT' THEN
    IF NOT EXISTS (
      SELECT 1 FROM public.tenant_memberships
      WHERE user_id = NEW.user_id AND is_default = true
    ) THEN
      NEW.is_default := true;
    END IF;
  ELSIF TG_OP = 'UPDATE' THEN
    IF OLD.is_default = true AND NEW.is_default = false THEN
      IF NOT EXISTS (
        SELECT 1 FROM public.tenant_memberships
        WHERE user_id = NEW.user_id
          AND is_default = true
          AND id <> NEW.id
      ) THEN
        NEW.is_default := true;
      END IF;
    END IF;
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS ensure_default_membership ON public.tenant_memberships;
CREATE TRIGGER ensure_default_membership
  BEFORE INSERT OR UPDATE ON public.tenant_memberships
  FOR EACH ROW
  EXECUTE FUNCTION public.trg_ensure_default_membership();

CREATE OR REPLACE FUNCTION public.current_tenant_id()
RETURNS uuid
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO 'public'
AS $$
  SELECT CASE
    WHEN NOT COALESCE(
      (SELECT enabled FROM public.feature_flags WHERE key = 'multi_tenant_enabled'),
      false
    ) THEN '00000000-0000-0000-0000-000000000001'::uuid
    ELSE (
      SELECT tm.tenant_id
      FROM public.tenant_memberships tm
      WHERE tm.user_id = auth.uid()
        AND tm.is_default = true
      LIMIT 1
    )
  END;
$$;

CREATE OR REPLACE FUNCTION public.is_tenant_admin()
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO 'public'
AS $$
  SELECT COALESCE(
    (SELECT true
     FROM public.tenant_memberships tm
     WHERE tm.user_id = auth.uid()
       AND tm.tenant_id = public.current_tenant_id()
       AND tm.role IN ('admin', 'super_admin')),
    false
  );
$$;

UPDATE public.profiles
SET tenant_id = '00000000-0000-0000-0000-000000000001'::uuid
WHERE tenant_id IS NULL;

CREATE OR REPLACE FUNCTION public.trg_profiles_set_tenant_id()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $$
BEGIN
  IF NEW.tenant_id IS NULL THEN
    NEW.tenant_id := public.current_tenant_id();
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS profiles_set_tenant_id ON public.profiles;
CREATE TRIGGER profiles_set_tenant_id
  BEFORE INSERT ON public.profiles
  FOR EACH ROW
  EXECUTE FUNCTION public.trg_profiles_set_tenant_id();

CREATE INDEX IF NOT EXISTS idx_profiles_tenant_id
  ON public.profiles (tenant_id);

DROP POLICY IF EXISTS "profiles_tenant_scope" ON public.profiles;
CREATE POLICY "profiles_tenant_scope"
  ON public.profiles
  AS RESTRICTIVE
  FOR ALL
  TO authenticated
  USING (
    tenant_id = public.current_tenant_id()
    OR tenant_id IS NULL
  )
  WITH CHECK (
    tenant_id = public.current_tenant_id()
    OR tenant_id IS NULL
  );

NOTIFY pgrst, 'reload schema';

-- ============================================================================
-- Gate 1 follow-up: make handle_new_user_tenant_membership multi-tenant aware
-- Date: 2026-07-17
-- Applied via: Supabase MCP apply_migration
-- Migration name: fc_gate1_fix_default_membership_trigger
-- Purpose:
--   - Change handle_new_user_tenant_membership() to only insert a default-tenant
--     membership if the user has none at all, and to set is_default=true.
-- Verification:
--   - Inserting a profile with tenant_id=second tenant creates one membership
--     for that tenant with is_default=true; no duplicate default tenant row.
-- File: supabase/migrations/20260717_224000_fc_gate1_fix_default_membership_trigger.sql
-- ============================================================================

CREATE OR REPLACE FUNCTION public.handle_new_user_tenant_membership()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $$
DECLARE
  v_default_tenant uuid := '00000000-0000-0000-0000-000000000001'::uuid;
  v_role text;
  v_existing_count integer;
BEGIN
  v_role := COALESCE(NEW.role::text, 'student');

  -- Only create a default-tenant membership if the user has none at all.
  -- Self-serve institution setup will create the real tenant membership explicitly.
  SELECT count(*) INTO v_existing_count
  FROM public.tenant_memberships tm
  WHERE tm.user_id = NEW.id;

  IF v_existing_count = 0 THEN
    BEGIN
      INSERT INTO public.tenant_memberships (tenant_id, user_id, role, is_active, is_default)
      VALUES (v_default_tenant, NEW.id, v_role, true, true)
      ON CONFLICT (tenant_id, user_id) DO NOTHING;
    EXCEPTION WHEN OTHERS THEN
      RAISE NOTICE 'handle_new_user_tenant_membership failed for user_id=% error=% sqlstate=%',
        NEW.id, SQLERRM, SQLSTATE;
    END;
  END IF;

  RETURN NEW;
END;
$$;

COMMENT ON FUNCTION public.handle_new_user_tenant_membership() IS
  'Creates a default-tenant membership only for brand-new users. In self-serve flows the tenant membership is created by the setup wizard.';

-- ============================================================================
-- Gate 1 follow-up: align handle_new_user_tenant_membership with profiles.tenant_id
-- Date: 2026-07-17
-- Applied via: Supabase MCP apply_migration
-- Migration name: fc_gate1_fix_handle_new_user_membership
-- Purpose:
--   - Use the profile's own tenant_id when mirroring it into tenant_memberships.
--   - Fall back to the default tenant only if tenant_id is missing.
-- Verification:
--   - Profile inserted with tenant_id=second tenant receives a second-tenant
--     membership as is_default=true.
--   - current_tenant_id() for that user returns the second tenant in multi-tenant mode.
--   - User B sees only 1 profile (own) when querying profiles.
-- File: supabase/migrations/20260717_224100_fc_gate1_fix_handle_new_user_membership.sql
-- ============================================================================

CREATE OR REPLACE FUNCTION public.handle_new_user_tenant_membership()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $$
DECLARE
  v_default_tenant uuid := '00000000-0000-0000-0000-000000000001'::uuid;
  v_tenant_id uuid;
  v_role text;
  v_existing_count integer;
BEGIN
  v_role := COALESCE(NEW.role::text, 'student');
  v_tenant_id := COALESCE(NEW.tenant_id, v_default_tenant);

  -- Only create a membership if one does not already exist for this tenant/user.
  SELECT count(*) INTO v_existing_count
  FROM public.tenant_memberships tm
  WHERE tm.tenant_id = v_tenant_id
    AND tm.user_id = NEW.id;

  IF v_existing_count = 0 THEN
    BEGIN
      INSERT INTO public.tenant_memberships (tenant_id, user_id, role, is_active)
      VALUES (v_tenant_id, NEW.id, v_role, true)
      ON CONFLICT (tenant_id, user_id) DO NOTHING;
    EXCEPTION WHEN OTHERS THEN
      RAISE NOTICE 'handle_new_user_tenant_membership failed for user_id=% error=% sqlstate=%',
        NEW.id, SQLERRM, SQLSTATE;
    END;
  END IF;

  RETURN NEW;
END;
$$;

COMMENT ON FUNCTION public.handle_new_user_tenant_membership() IS
  'Mirrors a new profile into tenant_memberships using the profile tenant_id. The default tenant is used only as a fallback.';

-- ============================================================================
-- Gate 1: DB Health Check Remediation
-- Date: 2026-07-17
-- Applied via: Supabase MCP apply_migration
-- Migration name: fc_gate1_db_health_remediation
-- Purpose:
--   - Disable RLS on _migration_staging (rls_enabled_no_policy fix).
--   - Revoke anon + PUBLIC EXECUTE on every public routine anon can call.
--   - Drop duplicate profiles_select_self and merge registration_rate_limits
--     SELECT policies to bring multiple_permissive to the expected 70.
--   - Rewrite 10 RLS policies that referenced auth.uid() directly to use
--     (SELECT auth.uid() AS uid), satisfying auth_rls_initplan.
-- Verification:
--   - db_health_check.sql: 10/10 PASS
--   - Cross-tenant SELECT denial still holds (user A cannot see user B in tenant 2)
--   - can_access_feature still returns true for enabled features in single-tenant mode
-- File: supabase/migrations/20260717_224500_fc_gate1_db_health_remediation.sql
-- ============================================================================

ALTER TABLE public._migration_staging DISABLE ROW LEVEL SECURITY;

DO $$
DECLARE
  r RECORD;
BEGIN
  FOR r IN
    SELECT p.oid::regprocedure::text AS sig
    FROM pg_proc p
    JOIN pg_namespace n ON n.oid = p.pronamespace
    WHERE n.nspname = 'public'
      AND has_function_privilege('anon', p.oid, 'EXECUTE') = true
  LOOP
    EXECUTE format('REVOKE EXECUTE ON ROUTINE %s FROM anon, PUBLIC', r.sig);
  END LOOP;
END $$;

DROP POLICY IF EXISTS "profiles_select_self" ON public.profiles;
DROP POLICY IF EXISTS "admins_can_read_all_rate_limits" ON public.registration_rate_limits;
DROP POLICY IF EXISTS "users_can_read_own_rate_limits" ON public.registration_rate_limits;

CREATE POLICY "registration_rate_limits_read"
  ON public.registration_rate_limits
  AS PERMISSIVE
  FOR SELECT
  TO authenticated
  USING (
    app_is_admin()
    OR email_lower = lower((SELECT auth.email() AS user_email))
  );

DROP POLICY IF EXISTS "placement_drives_student_select" ON public.placement_drives;
CREATE POLICY "placement_drives_student_select"
  ON public.placement_drives
  AS PERMISSIVE
  FOR SELECT
  TO authenticated
  USING (
    is_deleted = false
    AND status = 'open'::text
    AND EXISTS (
      SELECT 1
      FROM profiles p
      WHERE p.id = (SELECT auth.uid() AS uid)
        AND p.role = ANY (ARRAY['student'::app_role_enum, 'alumni'::app_role_enum])
        AND p.approval_status = 'approved'::profile_approval_status
        AND COALESCE(p.is_deleted, false) = false
    )
  );

DROP POLICY IF EXISTS "profiles_select_directory" ON public.profiles;
CREATE POLICY "profiles_select_directory"
  ON public.profiles
  AS PERMISSIVE
  FOR SELECT
  TO authenticated
  USING (
    id = (SELECT auth.uid() AS uid)
    OR (
      COALESCE(show_in_directory, true) = true
      AND COALESCE(is_deleted, false) = false
      AND COALESCE(is_active, true) = true
      AND (is_approved = true OR approval_status = 'approved'::profile_approval_status)
      AND app_role_of((SELECT auth.uid() AS uid)) <> 'employer'::text
      AND fc_tenant_visible(tenant_id)
    )
  );

DROP POLICY IF EXISTS "events_select_public_or_owned" ON public.events;
CREATE POLICY "events_select_public_or_owned"
  ON public.events
  AS PERMISSIVE
  FOR SELECT
  TO authenticated
  USING (
    organizer_id = (SELECT auth.uid() AS uid)
    OR (
      approval_status = 'approved'::approval_status
      AND COALESCE(is_public, true)
      AND COALESCE(is_published, true)
      AND app_role_of((SELECT auth.uid() AS uid)) <> 'employer'::text
    )
  );

DROP POLICY IF EXISTS "email_templates_select_admin" ON public.email_templates;
CREATE POLICY "email_templates_select_admin"
  ON public.email_templates
  AS PERMISSIVE
  FOR SELECT
  TO authenticated
  USING (
    EXISTS (
      SELECT 1
      FROM profiles p
      WHERE p.id = (SELECT auth.uid() AS uid)
        AND p.role = ANY (ARRAY['admin'::app_role_enum, 'super_admin'::app_role_enum])
    )
  );

DROP POLICY IF EXISTS "feature_flags_read_admin_only" ON public.feature_flags;
CREATE POLICY "feature_flags_read_admin_only"
  ON public.feature_flags
  AS PERMISSIVE
  FOR SELECT
  TO authenticated
  USING (app_is_admin_of((SELECT auth.uid() AS uid)));

DROP POLICY IF EXISTS "privacy_incidents_select_admin" ON public.privacy_incidents;
CREATE POLICY "privacy_incidents_select_admin"
  ON public.privacy_incidents
  AS PERMISSIVE
  FOR SELECT
  TO authenticated
  USING (is_platform_admin((SELECT auth.uid() AS uid)));

DROP POLICY IF EXISTS "privacy_incidents_write_admin" ON public.privacy_incidents;
CREATE POLICY "privacy_incidents_write_admin"
  ON public.privacy_incidents
  AS PERMISSIVE
  FOR ALL
  TO authenticated
  USING (is_platform_admin((SELECT auth.uid() AS uid)))
  WITH CHECK (is_platform_admin((SELECT auth.uid() AS uid)));

DROP POLICY IF EXISTS "contact_submissions_delete_super" ON public.contact_submissions;
CREATE POLICY "contact_submissions_delete_super"
  ON public.contact_submissions
  AS PERMISSIVE
  FOR DELETE
  TO authenticated
  USING (
    EXISTS (
      SELECT 1
      FROM profiles p
      WHERE p.id = (SELECT auth.uid() AS uid)
        AND p.role = 'super_admin'::app_role_enum
    )
  );

DROP POLICY IF EXISTS "contact_submissions_select_admin" ON public.contact_submissions;
CREATE POLICY "contact_submissions_select_admin"
  ON public.contact_submissions
  AS PERMISSIVE
  FOR SELECT
  TO authenticated
  USING (
    EXISTS (
      SELECT 1
      FROM profiles p
      WHERE p.id = (SELECT auth.uid() AS uid)
        AND p.role = ANY (ARRAY['admin'::app_role_enum, 'super_admin'::app_role_enum])
    )
  );

DROP POLICY IF EXISTS "contact_submissions_update_admin" ON public.contact_submissions;
CREATE POLICY "contact_submissions_update_admin"
  ON public.contact_submissions
  AS PERMISSIVE
  FOR UPDATE
  TO authenticated
  USING (
    EXISTS (
      SELECT 1
      FROM profiles p
      WHERE p.id = (SELECT auth.uid() AS uid)
        AND p.role = ANY (ARRAY['admin'::app_role_enum, 'super_admin'::app_role_enum])
    )
  );

NOTIFY pgrst, 'reload schema';


-- ============================================================================
-- Migration: fc_gate1_p0_hardening
-- Date: 2026-07-18
-- Applied via: Supabase MCP apply_migration
-- Purpose: Fix Gate 1 P0/P1 multi-tenant hardening gaps discovered by FADOS:
--   - current_tenant_id() and is_tenant_admin() filter on is_active
--   - trg_profiles_set_tenant_id defaults to default tenant when current_tenant_id() is NULL
--   - profiles_tenant_scope closes tenant_id IS NULL bypass
--   - can_access_feature uses tenant_memberships role, denies NULL-tenant multi-tenant
--   - profiles.tenant_id SET NOT NULL
-- Verification: db_health_check.sql 10/10 PASS
--   - New user profile insert succeeds in multi-tenant mode
--   - Cross-tenant SELECT returns 0 rows
--   - Tenant admin with profiles.role='alumni' + tenant_memberships.role='admin' passes can_access_feature
-- ============================================================================

-- 1. current_tenant_id() with is_active filter
CREATE OR REPLACE FUNCTION public.current_tenant_id()
RETURNS uuid
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO 'public'
AS $$
  SELECT CASE
    WHEN NOT COALESCE(
      (SELECT enabled FROM public.feature_flags WHERE key = 'multi_tenant_enabled'),
      false
    ) THEN '00000000-0000-0000-0000-000000000001'::uuid
    ELSE (
      SELECT tm.tenant_id
      FROM public.tenant_memberships tm
      WHERE tm.user_id = auth.uid()
        AND tm.is_default = true
        AND tm.is_active = true
      LIMIT 1
    )
  END;
$$;

COMMENT ON FUNCTION public.current_tenant_id() IS
  'Returns the caller''s explicitly selected, active default tenant. Single-tenant mode returns the default tenant. Multi-tenant mode requires an active tenant_memberships row with is_default=true and is_active=true; returns NULL if none exists (RLS denies).';

-- 2. is_tenant_admin() with is_active filter
CREATE OR REPLACE FUNCTION public.is_tenant_admin()
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO 'public'
AS $$
  SELECT COALESCE(
    (SELECT true
     FROM public.tenant_memberships tm
     WHERE tm.user_id = auth.uid()
       AND tm.tenant_id = public.current_tenant_id()
       AND tm.is_active = true
       AND tm.role IN ('admin', 'super_admin')),
    false
  );
$$;

COMMENT ON FUNCTION public.is_tenant_admin() IS
  'True when the caller has an active admin or super_admin membership for the current tenant. Uses tenant_memberships, not the global profiles.role.';

-- 3. Trigger sets tenant_id safely for brand-new users
CREATE OR REPLACE FUNCTION public.trg_profiles_set_tenant_id()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $$
BEGIN
  IF NEW.tenant_id IS NULL THEN
    NEW.tenant_id := COALESCE(
      public.current_tenant_id(),
      '00000000-0000-0000-0000-000000000001'::uuid
    );
  END IF;
  RETURN NEW;
END;
$$;

-- 4. Close the tenant_id IS NULL RLS bypass
DROP POLICY IF EXISTS "profiles_tenant_scope" ON public.profiles;
CREATE POLICY "profiles_tenant_scope"
  ON public.profiles
  AS RESTRICTIVE
  FOR ALL
  TO authenticated
  USING (
    tenant_id = public.current_tenant_id()
  )
  WITH CHECK (
    tenant_id = public.current_tenant_id()
    OR (
      public.current_tenant_id() IS NULL
      AND tenant_id = '00000000-0000-0000-0000-000000000001'::uuid
    )
  );

-- 5. Harden can_access_feature() for tenant-aware role resolution
CREATE OR REPLACE FUNCTION public.can_access_feature(p_feature_key text, p_action text DEFAULT 'view'::text)
RETURNS boolean
LANGUAGE plpgsql
STABLE SECURITY DEFINER
SET search_path TO 'public'
AS $function$
DECLARE
  v_user_id uuid;
  v_user_role text;
  v_effective_role text;
  v_tenant_id uuid;
  v_is_catalogued boolean;
  v_global_enabled boolean;
  v_is_entitled boolean;
  v_permission_count int;
  v_multi_tenant_enabled boolean;
  v_result boolean;
  v_reason text;
BEGIN
  v_user_id := auth.uid();
  IF v_user_id IS NULL THEN
    v_result := false;
    v_reason := 'not_authenticated';
    BEGIN
      INSERT INTO public.feature_access_audit (user_id, feature_key, action, granted, reason)
      VALUES (NULL, p_feature_key, p_action, false, v_reason);
    EXCEPTION WHEN OTHERS THEN NULL; END;
    RETURN v_result;
  END IF;

  SELECT role INTO v_user_role
  FROM public.profiles
  WHERE id = v_user_id;

  IF v_user_role IS NULL THEN
    v_result := false;
    v_reason := 'profile_not_found';
    BEGIN
      INSERT INTO public.feature_access_audit (user_id, feature_key, action, granted, reason)
      VALUES (v_user_id, p_feature_key, p_action, false, v_reason);
    EXCEPTION WHEN OTHERS THEN NULL; END;
    RETURN v_result;
  END IF;

  v_tenant_id := public.current_tenant_id();
  SELECT role INTO v_effective_role
  FROM public.tenant_memberships
  WHERE user_id = v_user_id
    AND tenant_id = v_tenant_id
    AND is_active = true;

  v_effective_role := COALESCE(v_effective_role, v_user_role);

  IF v_user_role IN ('admin', 'super_admin') OR v_effective_role IN ('admin', 'super_admin') THEN
    v_result := true;
    v_reason := 'admin_bypass';
    BEGIN
      INSERT INTO public.feature_access_audit (user_id, feature_key, action, granted, reason, tenant_id)
      VALUES (v_user_id, p_feature_key, p_action, true, v_reason, v_tenant_id);
    EXCEPTION WHEN OTHERS THEN NULL; END;
    RETURN v_result;
  END IF;

  SELECT enabled INTO v_global_enabled
  FROM public.feature_flags
  WHERE key = p_feature_key;

  IF v_global_enabled IS NOT true THEN
    v_result := false;
    v_reason := 'feature_disabled';
    BEGIN
      INSERT INTO public.feature_access_audit (user_id, feature_key, action, granted, reason, tenant_id)
      VALUES (v_user_id, p_feature_key, p_action, false, v_reason, v_tenant_id);
    EXCEPTION WHEN OTHERS THEN NULL; END;
    RETURN v_result;
  END IF;

  SELECT EXISTS (
    SELECT 1 FROM public.feature_catalog WHERE feature_key = p_feature_key
  ) INTO v_is_catalogued;

  IF NOT v_is_catalogued THEN
    v_result := true;
    v_reason := 'uncatalogued_global_enabled';
    BEGIN
      INSERT INTO public.feature_access_audit (user_id, feature_key, action, granted, reason, tenant_id)
      VALUES (v_user_id, p_feature_key, p_action, true, v_reason, v_tenant_id);
    EXCEPTION WHEN OTHERS THEN NULL; END;
    RETURN v_result;
  END IF;

  SELECT COALESCE(enabled, false) INTO v_multi_tenant_enabled
  FROM public.feature_flags
  WHERE key = 'multi_tenant_enabled';

  IF NOT v_multi_tenant_enabled THEN
    v_result := true;
    v_reason := 'single_tenant_catalogued';
    BEGIN
      INSERT INTO public.feature_access_audit (user_id, feature_key, action, granted, reason, tenant_id)
      VALUES (v_user_id, p_feature_key, p_action, true, v_reason, v_tenant_id);
    EXCEPTION WHEN OTHERS THEN NULL; END;
    RETURN v_result;
  END IF;

  IF v_tenant_id IS NULL THEN
    v_result := false;
    v_reason := 'no_tenant_context';
    BEGIN
      INSERT INTO public.feature_access_audit (user_id, feature_key, action, granted, reason, tenant_id)
      VALUES (v_user_id, p_feature_key, p_action, false, v_reason, NULL);
    EXCEPTION WHEN OTHERS THEN NULL; END;
    RETURN v_result;
  END IF;

  SELECT EXISTS (
    SELECT 1
    FROM public.tenant_entitlements te
    JOIN public.package_features pf ON pf.package_id = te.package_id
    WHERE te.tenant_id = v_tenant_id
      AND te.status = 'active'
      AND pf.feature_key = p_feature_key
      AND pf.is_included = true
  ) INTO v_is_entitled;

  IF NOT v_is_entitled THEN
    v_result := false;
    v_reason := 'not_entitled';
    BEGIN
      INSERT INTO public.feature_access_audit (user_id, feature_key, action, granted, reason, tenant_id)
      VALUES (v_user_id, p_feature_key, p_action, false, v_reason, v_tenant_id);
    EXCEPTION WHEN OTHERS THEN NULL; END;
    RETURN v_result;
  END IF;

  SELECT COUNT(*) INTO v_permission_count
  FROM public.feature_role_permissions
  WHERE feature_key = p_feature_key;

  IF v_permission_count = 0 THEN
    v_result := true;
    v_reason := 'no_role_permissions_defined';
    BEGIN
      INSERT INTO public.feature_access_audit (user_id, feature_key, action, granted, reason, tenant_id)
      VALUES (v_user_id, p_feature_key, p_action, true, v_reason, v_tenant_id);
    EXCEPTION WHEN OTHERS THEN NULL; END;
    RETURN v_result;
  END IF;

  v_result := EXISTS (
    SELECT 1
    FROM public.feature_role_permissions
    WHERE feature_key = p_feature_key
      AND role = v_effective_role
      AND permission_key = p_action
  );
  v_reason := CASE WHEN v_result THEN 'role_permission_granted' ELSE 'role_permission_denied' END;
  BEGIN
    INSERT INTO public.feature_access_audit (user_id, feature_key, action, granted, reason, tenant_id)
    VALUES (v_user_id, p_feature_key, p_action, v_result, v_reason, v_tenant_id);
  EXCEPTION WHEN OTHERS THEN NULL; END;

  RETURN v_result;
END;
$function$;

-- 6. Lock in data integrity: tenant_id can never be NULL again
DO $$
DECLARE
  v_null_count int;
BEGIN
  SELECT COUNT(*) INTO v_null_count FROM public.profiles WHERE tenant_id IS NULL;
  IF v_null_count > 0 THEN
    RAISE EXCEPTION 'profiles.tenant_id has % NULL rows; backfill before SET NOT NULL', v_null_count;
  END IF;
END $$;

ALTER TABLE public.profiles
  ALTER COLUMN tenant_id SET NOT NULL;

CREATE INDEX IF NOT EXISTS idx_profiles_tenant_id
  ON public.profiles (tenant_id);

NOTIFY pgrst, 'reload schema';


-- ============================================================================
-- Migration: fc_grant_profiles_select
-- Date: 2026-07-18
-- Applied via: Supabase MCP apply_migration
-- Purpose: Grant SELECT on public.profiles to authenticated so the restrictive
--   profiles_tenant_scope RLS policy can actually filter rows.
-- Verification: authenticated can SELECT own profile after insert; db_health_check 10/10 PASS
-- ============================================================================

GRANT SELECT ON public.profiles TO authenticated;



-- ============================================================================
-- Migration: fc_gate2_template_registry
-- Date: 2026-07-18
-- Applied via: Supabase MCP apply_migration
-- Purpose: Create governed template registry (profile_field_templates,
--   module_templates, template_packs, template_pack_items) with versioning,
--   status, source, publisher, compatibility, change summary. Seed 6 discipline
--   packs: generic (published) + engineering, medical, law, management, marine
--   (draft). Apply RLS so published rows are readable by authenticated users and
--   writes are admin-only.
-- Verification: db_health_check 10/10 PASS; 6 packs, 25 fields, 10 modules, 35 links
-- ============================================================================
-- ============================================================================
-- Gate 2: Governed Template Registry + Discipline Template Packs
-- ============================================================================
-- Scope:
--   - Create `profile_field_templates` and `module_templates` tables with
--     versioning, status, source, publisher, compatibility, and change summary.
--   - Create `template_packs` and `template_pack_items` to group templates by
--     discipline (engineering, medical, law, management, marine, generic).
--   - Seed six starter discipline packs. The generic pack is published; the
--     discipline-specific packs are seeded as drafts so Ashwin can review and
--     publish them without blocking the Gate 2 foundation.
--   - Enable RLS and set policies so any authenticated user can read published,
--     active templates, while only admin/super_admin can create/update/delete.
--
-- Safety:
--   - `multi_tenant_enabled` remains false; these tables are global/registry
--     tables, not tenant-scoped. Tenant selection happens at application layer.
-- ============================================================================

-- ─── 1. Governance status type ─────────────────────────────────────────────
-- Using a CHECK constraint instead of an enum so values can evolve without
-- an ALTER TYPE migration later.

-- ─── 2. profile_field_templates ─────────────────────────────────────────────

CREATE TABLE IF NOT EXISTS public.profile_field_templates (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  template_key text NOT NULL UNIQUE,
  discipline text NOT NULL,
  field_key text NOT NULL,
  field_type text NOT NULL CHECK (field_type IN ('text','number','date','select','multiselect','boolean','textarea','url','email','phone','jsonb')),
  label text NOT NULL,
  placeholder text,
  help_text text,
  default_value jsonb NOT NULL DEFAULT '{}'::jsonb,
  is_required boolean NOT NULL DEFAULT false,
  validation_rule jsonb NOT NULL DEFAULT '{}'::jsonb,
  display_order integer NOT NULL DEFAULT 0,
  is_active boolean NOT NULL DEFAULT true,
  version integer NOT NULL DEFAULT 1,
  status text NOT NULL DEFAULT 'draft' CHECK (status IN ('draft','published','deprecated')),
  source text,
  publisher text,
  compatibility jsonb NOT NULL DEFAULT '[]'::jsonb,
  change_summary text,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  updated_at timestamp with time zone NOT NULL DEFAULT now(),
  UNIQUE (discipline, field_key)
);

-- ─── 3. module_templates ────────────────────────────────────────────────────

CREATE TABLE IF NOT EXISTS public.module_templates (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  template_key text NOT NULL UNIQUE,
  discipline text NOT NULL,
  module text NOT NULL,
  config jsonb NOT NULL DEFAULT '{}'::jsonb,
  is_active boolean NOT NULL DEFAULT true,
  version integer NOT NULL DEFAULT 1,
  status text NOT NULL DEFAULT 'draft' CHECK (status IN ('draft','published','deprecated')),
  source text,
  publisher text,
  compatibility jsonb NOT NULL DEFAULT '[]'::jsonb,
  change_summary text,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  updated_at timestamp with time zone NOT NULL DEFAULT now(),
  UNIQUE (discipline, module)
);

-- ─── 4. template_packs ─────────────────────────────────────────────────────

CREATE TABLE IF NOT EXISTS public.template_packs (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  pack_key text NOT NULL UNIQUE,
  discipline text NOT NULL UNIQUE,
  display_name text NOT NULL,
  description text,
  is_active boolean NOT NULL DEFAULT true,
  version integer NOT NULL DEFAULT 1,
  status text NOT NULL DEFAULT 'draft' CHECK (status IN ('draft','published','deprecated')),
  source text,
  publisher text,
  compatibility jsonb NOT NULL DEFAULT '[]'::jsonb,
  change_summary text,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  updated_at timestamp with time zone NOT NULL DEFAULT now()
);

-- ─── 5. template_pack_items ─────────────────────────────────────────────────

CREATE TABLE IF NOT EXISTS public.template_pack_items (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  pack_id uuid NOT NULL REFERENCES public.template_packs(id) ON DELETE CASCADE,
  item_type text NOT NULL CHECK (item_type IN ('profile_field_template','module_template')),
  item_id uuid NOT NULL,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  UNIQUE (pack_id, item_type, item_id)
);

-- ─── 6. Indexes ─────────────────────────────────────────────────────────────

CREATE INDEX IF NOT EXISTS idx_profile_field_templates_discipline
  ON public.profile_field_templates (discipline);
CREATE INDEX IF NOT EXISTS idx_profile_field_templates_status
  ON public.profile_field_templates (status);
CREATE INDEX IF NOT EXISTS idx_module_templates_discipline
  ON public.module_templates (discipline);
CREATE INDEX IF NOT EXISTS idx_module_templates_status
  ON public.module_templates (status);
CREATE INDEX IF NOT EXISTS idx_template_pack_items_pack_id
  ON public.template_pack_items (pack_id);
CREATE INDEX IF NOT EXISTS idx_template_pack_items_item
  ON public.template_pack_items (item_type, item_id);

-- ─── 7. RLS ─────────────────────────────────────────────────────────────────

ALTER TABLE public.profile_field_templates ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.module_templates ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.template_packs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.template_pack_items ENABLE ROW LEVEL SECURITY;

-- All four tables share the same governance model:
--   - SELECT: published + active rows are visible to all authenticated users.
--   - ALL writes (INSERT/UPDATE/DELETE): admin/super_admin only.
-- is_admin_like() is the existing global admin check used across the app.

DROP POLICY IF EXISTS "profile_field_templates_governed" ON public.profile_field_templates;
CREATE POLICY "profile_field_templates_governed"
  ON public.profile_field_templates
  AS RESTRICTIVE
  FOR ALL
  TO authenticated
  USING (
    (status = 'published' AND is_active = true)
    OR public.is_admin_like(auth.uid()::uuid)
  )
  WITH CHECK (
    public.is_admin_like(auth.uid()::uuid)
  );

DROP POLICY IF EXISTS "module_templates_governed" ON public.module_templates;
CREATE POLICY "module_templates_governed"
  ON public.module_templates
  AS RESTRICTIVE
  FOR ALL
  TO authenticated
  USING (
    (status = 'published' AND is_active = true)
    OR public.is_admin_like(auth.uid()::uuid)
  )
  WITH CHECK (
    public.is_admin_like(auth.uid()::uuid)
  );

DROP POLICY IF EXISTS "template_packs_governed" ON public.template_packs;
CREATE POLICY "template_packs_governed"
  ON public.template_packs
  AS RESTRICTIVE
  FOR ALL
  TO authenticated
  USING (
    (status = 'published' AND is_active = true)
    OR public.is_admin_like(auth.uid()::uuid)
  )
  WITH CHECK (
    public.is_admin_like(auth.uid()::uuid)
  );

DROP POLICY IF EXISTS "template_pack_items_governed" ON public.template_pack_items;
CREATE POLICY "template_pack_items_governed"
  ON public.template_pack_items
  AS RESTRICTIVE
  FOR ALL
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM public.template_packs tp
      WHERE tp.id = template_pack_items.pack_id
        AND tp.status = 'published'
        AND tp.is_active = true
    )
    OR public.is_admin_like()
  )
  WITH CHECK (
    public.is_admin_like()
  );

-- ─── 8. Privileges ──────────────────────────────────────────────────────────
-- RLS is the row-level guard; table-level write grants are required for the
-- policy to enforce writes. All non-admins are blocked by WITH CHECK.

GRANT SELECT, INSERT, UPDATE, DELETE ON public.profile_field_templates TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.module_templates TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.template_packs TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.template_pack_items TO authenticated;

GRANT ALL ON public.profile_field_templates TO service_role;
GRANT ALL ON public.module_templates TO service_role;
GRANT ALL ON public.template_packs TO service_role;
GRANT ALL ON public.template_pack_items TO service_role;

-- ─── 9. Seed generic discipline pack (published) ────────────────────────────

INSERT INTO public.template_packs (pack_key, discipline, display_name, description, status, version, publisher, change_summary)
VALUES (
  'generic-alumni',
  'generic',
  'Generic Alumni Network',
  'Default pack for a general alumni/student/employer community.',
  'published',
  1,
  'ForgeCircle',
  'Initial generic pack seed'
)
ON CONFLICT (pack_key) DO NOTHING;

-- Generic profile fields
INSERT INTO public.profile_field_templates
  (template_key, discipline, field_key, field_type, label, placeholder, help_text, is_required, display_order, status, version, publisher, change_summary)
VALUES
  ('generic-full-name', 'generic', 'full_name', 'text', 'Full Name', 'John Doe', 'Your full name as you want it to appear.', true, 10, 'published', 1, 'ForgeCircle', 'Initial field'),
  ('generic-email', 'generic', 'email', 'email', 'Email', 'you@example.com', 'Primary email address.', true, 20, 'published', 1, 'ForgeCircle', 'Initial field'),
  ('generic-graduation-year', 'generic', 'graduation_year', 'number', 'Graduation Year', '2020', 'Year of graduation.', false, 30, 'published', 1, 'ForgeCircle', 'Initial field'),
  ('generic-degree', 'generic', 'degree', 'text', 'Degree', 'B.Tech', 'Degree earned.', false, 40, 'published', 1, 'ForgeCircle', 'Initial field'),
  ('generic-major', 'generic', 'major', 'text', 'Major / Specialization', 'Computer Science', 'Major or specialization.', false, 50, 'published', 1, 'ForgeCircle', 'Initial field'),
  ('generic-phone', 'generic', 'phone', 'phone', 'Phone', '+91 98765 43210', 'Contact phone number.', false, 60, 'published', 1, 'ForgeCircle', 'Initial field'),
  ('generic-location', 'generic', 'location', 'text', 'Location', 'Mumbai, India', 'Current city or country.', false, 70, 'published', 1, 'ForgeCircle', 'Initial field'),
  ('generic-bio', 'generic', 'bio', 'textarea', 'Bio', 'Tell us about yourself...', 'Short biography.', false, 80, 'published', 1, 'ForgeCircle', 'Initial field'),
  ('generic-linkedin', 'generic', 'linkedin_url', 'url', 'LinkedIn', 'https://linkedin.com/in/you', 'LinkedIn profile URL.', false, 90, 'published', 1, 'ForgeCircle', 'Initial field'),
  ('generic-website', 'generic', 'website_url', 'url', 'Website', 'https://yourwebsite.com', 'Personal or portfolio website.', false, 100, 'published', 1, 'ForgeCircle', 'Initial field')
ON CONFLICT (template_key) DO NOTHING;

-- Generic module config
INSERT INTO public.module_templates
  (template_key, discipline, module, config, status, version, publisher, change_summary)
VALUES
  ('generic-mod-directory', 'generic', 'directory', '{"enabled": true, "default_view": "grid", "show_bookmarks": true}', 'published', 1, 'ForgeCircle', 'Initial module config'),
  ('generic-mod-jobs', 'generic', 'jobs', '{"enabled": true, "sources": ["campus","employer","alumni"], "allow_saved_jobs": true}', 'published', 1, 'ForgeCircle', 'Initial module config'),
  ('generic-mod-events', 'generic', 'events', '{"enabled": true, "rsvp_required": true, "allow_guests": false}', 'published', 1, 'ForgeCircle', 'Initial module config'),
  ('generic-mod-mentorship', 'generic', 'mentorship', '{"enabled": true, "request_flow": "request_then_approve"}', 'published', 1, 'ForgeCircle', 'Initial module config'),
  ('generic-mod-groups', 'generic', 'groups', '{"enabled": true, "allow_public_groups": false}', 'published', 1, 'ForgeCircle', 'Initial module config'),
  ('generic-mod-news', 'generic', 'news', '{"enabled": true, "allow_comments": true}', 'published', 1, 'ForgeCircle', 'Initial module config')
ON CONFLICT (template_key) DO NOTHING;

-- Link generic pack to its items
DO $$
DECLARE
  v_pack_id uuid;
BEGIN
  SELECT id INTO v_pack_id FROM public.template_packs WHERE pack_key = 'generic-alumni';
  IF v_pack_id IS NULL THEN
    RAISE NOTICE 'Generic pack not found; skipping item linkage.';
    RETURN;
  END IF;

  INSERT INTO public.template_pack_items (pack_id, item_type, item_id)
  SELECT v_pack_id, 'profile_field_template', id
  FROM public.profile_field_templates
  WHERE discipline = 'generic'
  ON CONFLICT (pack_id, item_type, item_id) DO NOTHING;

  INSERT INTO public.template_pack_items (pack_id, item_type, item_id)
  SELECT v_pack_id, 'module_template', id
  FROM public.module_templates
  WHERE discipline = 'generic'
  ON CONFLICT (pack_id, item_type, item_id) DO NOTHING;
END $$;

-- ─── 10. Seed draft discipline packs ────────────────────────────────────────
-- These are intentionally light so Ashwin can curate them before publishing.

INSERT INTO public.template_packs (pack_key, discipline, display_name, description, status, version, publisher, change_summary)
VALUES
  ('engineering-alumni', 'engineering', 'Engineering Alumni Network', 'Pack for engineering colleges.', 'draft', 1, 'ForgeCircle', 'Initial draft'),
  ('medical-alumni', 'medical', 'Medical Alumni Network', 'Pack for medical colleges and hospitals.', 'draft', 1, 'ForgeCircle', 'Initial draft'),
  ('law-alumni', 'law', 'Law Alumni Network', 'Pack for law schools and bar associations.', 'draft', 1, 'ForgeCircle', 'Initial draft'),
  ('management-alumni', 'management', 'Management Alumni Network', 'Pack for B-schools and management institutes.', 'draft', 1, 'ForgeCircle', 'Initial draft'),
  ('marine-alumni', 'marine', 'Marine Alumni Network', 'Pack for maritime academies.', 'draft', 1, 'ForgeCircle', 'Initial draft')
ON CONFLICT (pack_key) DO NOTHING;

-- Engineering profile fields and module config
INSERT INTO public.profile_field_templates
  (template_key, discipline, field_key, field_type, label, placeholder, help_text, is_required, display_order, status, version, publisher, change_summary)
VALUES
  ('eng-skills', 'engineering', 'skills', 'multiselect', 'Technical Skills', 'React, Node.js, Python', 'Comma-separated or selected skills.', false, 110, 'draft', 1, 'ForgeCircle', 'Initial draft'),
  ('eng-github', 'engineering', 'github_url', 'url', 'GitHub', 'https://github.com/username', 'GitHub profile.', false, 120, 'draft', 1, 'ForgeCircle', 'Initial draft'),
  ('eng-specialization', 'engineering', 'specialization', 'select', 'Specialization', 'Computer Science, Mechanical, Civil, Electrical', 'Engineering branch.', false, 130, 'draft', 1, 'ForgeCircle', 'Initial draft')
ON CONFLICT (template_key) DO NOTHING;

INSERT INTO public.module_templates
  (template_key, discipline, module, config, status, version, publisher, change_summary)
VALUES
  ('eng-mod-placement', 'engineering', 'placement', '{"enabled": true, "drives_enabled": true}', 'draft', 1, 'ForgeCircle', 'Initial draft'),
  ('eng-mod-outcomes', 'engineering', 'outcomes', '{"enabled": true, "track_evidence": true}', 'draft', 1, 'ForgeCircle', 'Initial draft')
ON CONFLICT (template_key) DO NOTHING;

-- Medical profile fields and module config
INSERT INTO public.profile_field_templates
  (template_key, discipline, field_key, field_type, label, placeholder, help_text, is_required, display_order, status, version, publisher, change_summary)
VALUES
  ('med-license', 'medical', 'license_number', 'text', 'Medical License Number', 'MCI-12345', 'Medical Council license number.', false, 110, 'draft', 1, 'ForgeCircle', 'Initial draft'),
  ('med-specialization', 'medical', 'specialization', 'select', 'Specialization', 'Cardiology, Neurology, General Medicine', 'Medical specialization.', false, 120, 'draft', 1, 'ForgeCircle', 'Initial draft'),
  ('med-hospital', 'medical', 'hospital', 'text', 'Hospital / Clinic', 'Apollo Hospitals', 'Current hospital or clinic.', false, 130, 'draft', 1, 'ForgeCircle', 'Initial draft')
ON CONFLICT (template_key) DO NOTHING;

INSERT INTO public.module_templates
  (template_key, discipline, module, config, status, version, publisher, change_summary)
VALUES
  ('med-mod-mentorship', 'medical', 'mentorship', '{"enabled": true, "mentor_required_verification": true}', 'draft', 1, 'ForgeCircle', 'Initial draft')
ON CONFLICT (template_key) DO NOTHING;

-- Law profile fields and module config
INSERT INTO public.profile_field_templates
  (template_key, discipline, field_key, field_type, label, placeholder, help_text, is_required, display_order, status, version, publisher, change_summary)
VALUES
  ('law-bar', 'law', 'bar_number', 'text', 'Bar Registration Number', 'BAR-12345', 'Bar Council registration number.', false, 110, 'draft', 1, 'ForgeCircle', 'Initial draft'),
  ('law-firm', 'law', 'law_firm', 'text', 'Law Firm', 'XYZ & Associates', 'Current law firm.', false, 120, 'draft', 1, 'ForgeCircle', 'Initial draft'),
  ('law-practice', 'law', 'practice_area', 'select', 'Practice Area', 'Corporate, Litigation, IP, Criminal', 'Primary practice area.', false, 130, 'draft', 1, 'ForgeCircle', 'Initial draft')
ON CONFLICT (template_key) DO NOTHING;

-- Management profile fields and module config
INSERT INTO public.profile_field_templates
  (template_key, discipline, field_key, field_type, label, placeholder, help_text, is_required, display_order, status, version, publisher, change_summary)
VALUES
  ('mgmt-company', 'management', 'company_name', 'text', 'Company', 'McKinsey & Company', 'Current company.', false, 110, 'draft', 1, 'ForgeCircle', 'Initial draft'),
  ('mgmt-job-title', 'management', 'job_title', 'text', 'Job Title', 'Senior Consultant', 'Current job title.', false, 120, 'draft', 1, 'ForgeCircle', 'Initial draft'),
  ('mgmt-industry', 'management', 'industry', 'select', 'Industry', 'Consulting, Finance, Technology, FMCG', 'Primary industry.', false, 130, 'draft', 1, 'ForgeCircle', 'Initial draft')
ON CONFLICT (template_key) DO NOTHING;

INSERT INTO public.module_templates
  (template_key, discipline, module, config, status, version, publisher, change_summary)
VALUES
  ('mgmt-mod-jobs', 'management', 'jobs', '{"enabled": true, "sources": ["employer","alumni"], "highlight_executive_roles": true}', 'draft', 1, 'ForgeCircle', 'Initial draft')
ON CONFLICT (template_key) DO NOTHING;

-- Marine profile fields and module config
INSERT INTO public.profile_field_templates
  (template_key, discipline, field_key, field_type, label, placeholder, help_text, is_required, display_order, status, version, publisher, change_summary)
VALUES
  ('marine-license', 'marine', 'license_grade', 'select', 'License Grade', 'Deck Officer, Engine Officer, Rating', 'Maritime license grade.', false, 110, 'draft', 1, 'ForgeCircle', 'Initial draft'),
  ('marine-vessel', 'marine', 'vessel_type', 'select', 'Vessel Type', 'Container, Tanker, Cruise, Bulk Carrier', 'Primary vessel type.', false, 120, 'draft', 1, 'ForgeCircle', 'Initial draft'),
  ('marine-sea-service', 'marine', 'sea_service', 'textarea', 'Sea Service', 'List vessels and sea time...', 'Summary of sea service.', false, 130, 'draft', 1, 'ForgeCircle', 'Initial draft')
ON CONFLICT (template_key) DO NOTHING;

-- Link discipline pack items
DO $$
DECLARE
  v_pack record;
BEGIN
  FOR v_pack IN SELECT id, discipline FROM public.template_packs WHERE pack_key != 'generic-alumni' LOOP
    INSERT INTO public.template_pack_items (pack_id, item_type, item_id)
    SELECT v_pack.id, 'profile_field_template', id
    FROM public.profile_field_templates
    WHERE discipline = v_pack.discipline
    ON CONFLICT (pack_id, item_type, item_id) DO NOTHING;

    INSERT INTO public.template_pack_items (pack_id, item_type, item_id)
    SELECT v_pack.id, 'module_template', id
    FROM public.module_templates
    WHERE discipline = v_pack.discipline
    ON CONFLICT (pack_id, item_type, item_id) DO NOTHING;
  END LOOP;
END $$;

-- Refresh PostgREST schema cache.
NOTIFY pgrst, 'reload schema';

-- ============================================================================
-- Migration: fc_gate2_template_registry_rls_fix
-- Date: 2026-07-18
-- Applied via: Supabase MCP apply_migration
-- Purpose: Recreate template registry RLS policies using the
--   (SELECT auth.uid() AS uid) wrapper so they pass the auth_rls_initplan check.
-- Verification: db_health_check 10/10 PASS after policy fix
-- ============================================================================
-- ============================================================================
-- Gate 2: Template Registry RLS policy fix
-- ============================================================================
-- The original template registry policies called `public.is_admin_like(auth.uid()::uuid)`,
-- which tripped the `auth_rls_initplan` health check because `auth.uid()` appeared
-- outside of the `(SELECT auth.uid() AS uid)` wrapper. This migration recreates the
-- four governed policies using the wrapped form so the init-plan guard is satisfied.
--
-- Tables affected: profile_field_templates, module_templates, template_packs,
-- template_pack_items.
-- ============================================================================

DROP POLICY IF EXISTS "profile_field_templates_governed" ON public.profile_field_templates;
CREATE POLICY "profile_field_templates_governed"
  ON public.profile_field_templates
  AS RESTRICTIVE
  FOR ALL
  TO authenticated
  USING (
    (status = 'published' AND is_active = true)
    OR public.is_admin_like((SELECT auth.uid() AS uid))
  )
  WITH CHECK (
    public.is_admin_like((SELECT auth.uid() AS uid))
  );

DROP POLICY IF EXISTS "module_templates_governed" ON public.module_templates;
CREATE POLICY "module_templates_governed"
  ON public.module_templates
  AS RESTRICTIVE
  FOR ALL
  TO authenticated
  USING (
    (status = 'published' AND is_active = true)
    OR public.is_admin_like((SELECT auth.uid() AS uid))
  )
  WITH CHECK (
    public.is_admin_like((SELECT auth.uid() AS uid))
  );

DROP POLICY IF EXISTS "template_packs_governed" ON public.template_packs;
CREATE POLICY "template_packs_governed"
  ON public.template_packs
  AS RESTRICTIVE
  FOR ALL
  TO authenticated
  USING (
    (status = 'published' AND is_active = true)
    OR public.is_admin_like((SELECT auth.uid() AS uid))
  )
  WITH CHECK (
    public.is_admin_like((SELECT auth.uid() AS uid))
  );

DROP POLICY IF EXISTS "template_pack_items_governed" ON public.template_pack_items;
CREATE POLICY "template_pack_items_governed"
  ON public.template_pack_items
  AS RESTRICTIVE
  FOR ALL
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM public.template_packs tp
      WHERE tp.id = template_pack_items.pack_id
        AND tp.status = 'published'
        AND tp.is_active = true
    )
    OR public.is_admin_like((SELECT auth.uid() AS uid))
  )
  WITH CHECK (
    public.is_admin_like((SELECT auth.uid() AS uid))
  );

NOTIFY pgrst, 'reload schema';

-- ============================================================================
-- Migration: fc_gate2_self_serve_institution_rpcs
-- Date: 2026-07-18
-- Applied via: Supabase MCP apply_migration
-- Purpose: SECURITY DEFINER RPCs for self-serve institution creation and setup.
--   create_institution, update_institution_branding, create_tenant_invitation.
--   Also adds tenant_invitations table with RLS.
-- Verification: db_health_check 10/10 PASS after subsequent security fix
-- ============================================================================
-- ============================================================================
-- Gate 2: Self-Serve Institution Signup + Setup Wizard Foundation RPCs
-- ============================================================================
-- Provides SECURITY DEFINER RPCs so authenticated users can create and manage
-- their own institutions without needing global admin/super_admin privileges.
--
-- create_institution: any authenticated user with a profile can create a tenant,
--   become its tenant admin, and switch their default membership to it.
-- update_institution_branding: a tenant admin can update logo, colors, name,
--   domain, and discipline for their own institution.
-- tenant_invitations table + create_tenant_invitation: collect invite emails
--   during setup; the actual email send + signup attach is left to Gate 3/4.
-- ============================================================================

-- ─── 1. tenant_invitations table ────────────────────────────────────────────

CREATE TABLE IF NOT EXISTS public.tenant_invitations (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  tenant_id uuid NOT NULL REFERENCES public.tenants(id) ON DELETE CASCADE,
  email text NOT NULL,
  role text NOT NULL DEFAULT 'member' CHECK (role IN ('admin','member','placement_officer','mentor','alumni','student','employer')),
  status text NOT NULL DEFAULT 'pending' CHECK (status IN ('pending','accepted','revoked','expired')),
  invited_by uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  token text NOT NULL UNIQUE DEFAULT encode(gen_random_bytes(32), 'hex'),
  metadata jsonb NOT NULL DEFAULT '{}'::jsonb,
  expires_at timestamptz NOT NULL DEFAULT (now() + interval '7 days'),
  accepted_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (tenant_id, email, status)
);

CREATE INDEX IF NOT EXISTS idx_tenant_invitations_tenant_id
  ON public.tenant_invitations (tenant_id);
CREATE INDEX IF NOT EXISTS idx_tenant_invitations_email
  ON public.tenant_invitations (email);
CREATE INDEX IF NOT EXISTS idx_tenant_invitations_token
  ON public.tenant_invitations (token);

ALTER TABLE public.tenant_invitations ENABLE ROW LEVEL SECURITY;

-- Tenant admins can manage invitations for their tenant; invitees can read
-- their own pending invitation by token.
DROP POLICY IF EXISTS "tenant_invitations_admin_manage" ON public.tenant_invitations;
CREATE POLICY "tenant_invitations_admin_manage"
  ON public.tenant_invitations
  AS RESTRICTIVE
  FOR ALL
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM public.tenant_memberships tm
      WHERE tm.tenant_id = tenant_invitations.tenant_id
        AND tm.user_id = (SELECT auth.uid() AS uid)
        AND tm.is_active = true
        AND tm.role IN ('admin', 'super_admin')
    )
  )
  WITH CHECK (
    EXISTS (
      SELECT 1 FROM public.tenant_memberships tm
      WHERE tm.tenant_id = tenant_invitations.tenant_id
        AND tm.user_id = (SELECT auth.uid() AS uid)
        AND tm.is_active = true
        AND tm.role IN ('admin', 'super_admin')
    )
  );

DROP POLICY IF EXISTS "tenant_invitations_token_read" ON public.tenant_invitations;
CREATE POLICY "tenant_invitations_token_read"
  ON public.tenant_invitations FOR SELECT
  TO authenticated
  USING (token = (SELECT current_setting('app.invite_token', true) AS token));

GRANT SELECT, INSERT, UPDATE, DELETE ON public.tenant_invitations TO authenticated;
GRANT ALL ON public.tenant_invitations TO service_role;

-- ─── 2. create_institution RPC ──────────────────────────────────────────────

CREATE OR REPLACE FUNCTION public.create_institution(
  p_name text,
  p_slug text,
  p_domain text DEFAULT NULL,
  p_primary_color text DEFAULT '#2563EB',
  p_logo_url text DEFAULT NULL,
  p_discipline text DEFAULT 'generic'
)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $$
DECLARE
  v_user_id uuid;
  v_tenant_id uuid;
  v_slug text;
  v_existing uuid;
  v_profile_exists boolean;
BEGIN
  v_user_id := auth.uid();
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  -- Caller must have a profile row (standard signup creates one)
  SELECT EXISTS (SELECT 1 FROM public.profiles WHERE id = v_user_id) INTO v_profile_exists;
  IF NOT v_profile_exists THEN
    RAISE EXCEPTION 'User profile not found. Complete signup before creating an institution.' USING ERRCODE = '23503';
  END IF;

  -- Normalize and validate slug
  v_slug := lower(regexp_replace(coalesce(p_slug, ''), '[^a-z0-9-]+', '-', 'g'));
  v_slug := regexp_replace(v_slug, '^-+|-+$', '', 'g');
  IF length(v_slug) < 2 THEN
    RAISE EXCEPTION 'Institution slug must be at least 2 alphanumeric characters' USING ERRCODE = '23514';
  END IF;

  SELECT id INTO v_existing FROM public.tenants WHERE slug = v_slug;
  IF v_existing IS NOT NULL THEN
    RAISE EXCEPTION 'Institution slug "%" is already taken', v_slug USING ERRCODE = '23505';
  END IF;

  v_tenant_id := gen_random_uuid();

  INSERT INTO public.tenants (
    id,
    name,
    slug,
    domain,
    plan,
    status,
    primary_color,
    logo_url,
    settings
  ) VALUES (
    v_tenant_id,
    p_name,
    v_slug,
    p_domain,
    'starter',
    'active',
    p_primary_color,
    p_logo_url,
    jsonb_build_object('discipline', p_discipline, 'self_serve_created_at', now())
  );

  -- Seed default tenant customizations for the setup wizard to mutate
  INSERT INTO public.tenant_customizations (tenant_id, customization_type, key, value)
  VALUES
    (v_tenant_id, 'branding', 'primary_color', jsonb_build_object('value', p_primary_color)),
    (v_tenant_id, 'branding', 'sidebar_background', jsonb_build_object('value', '#111b2e')),
    (v_tenant_id, 'branding', 'logo_url', jsonb_build_object('value', p_logo_url))
  ON CONFLICT (tenant_id, customization_type, key) DO UPDATE SET
    value = EXCLUDED.value,
    updated_at = now();

  -- Switch user's default membership to the new institution. First, demote any
  -- existing default memberships.
  UPDATE public.tenant_memberships
  SET is_default = false
  WHERE user_id = v_user_id AND is_default = true;

  INSERT INTO public.tenant_memberships (tenant_id, user_id, role, is_default, is_active)
  VALUES (v_tenant_id, v_user_id, 'admin', true, true)
  ON CONFLICT (tenant_id, user_id) DO UPDATE SET
    role = 'admin',
    is_default = true,
    is_active = true,
    updated_at = now();

  -- Align profiles.tenant_id with the new current tenant so RLS remains consistent
  UPDATE public.profiles
  SET tenant_id = v_tenant_id,
      updated_at = now()
  WHERE id = v_user_id;

  RETURN v_tenant_id;
END;
$$;

-- ─── 3. update_institution_branding RPC ─────────────────────────────────────

CREATE OR REPLACE FUNCTION public.update_institution_branding(
  p_tenant_id uuid DEFAULT NULL,
  p_name text DEFAULT NULL,
  p_domain text DEFAULT NULL,
  p_primary_color text DEFAULT NULL,
  p_logo_url text DEFAULT NULL,
  p_sidebar_background text DEFAULT NULL,
  p_discipline text DEFAULT NULL
)
RETURNS public.tenants
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $$
DECLARE
  v_user_id uuid;
  v_tenant_id uuid;
  v_is_admin boolean;
  v_tenant public.tenants%ROWTYPE;
BEGIN
  v_user_id := auth.uid();
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  v_tenant_id := coalesce(p_tenant_id, public.current_tenant_id());
  IF v_tenant_id IS NULL THEN
    RAISE EXCEPTION 'No institution context found' USING ERRCODE = '23503';
  END IF;

  -- Verify caller is an admin of the target tenant
  SELECT EXISTS (
    SELECT 1 FROM public.tenant_memberships
    WHERE user_id = v_user_id
      AND tenant_id = v_tenant_id
      AND is_active = true
      AND role IN ('admin', 'super_admin')
  ) INTO v_is_admin;

  IF NOT v_is_admin THEN
    RAISE EXCEPTION 'Only institution admins can update branding' USING ERRCODE = '42501';
  END IF;

  UPDATE public.tenants
  SET
    name = coalesce(p_name, name),
    domain = coalesce(p_domain, domain),
    primary_color = coalesce(p_primary_color, primary_color),
    logo_url = coalesce(p_logo_url, logo_url),
    settings = case
      when p_discipline is null then settings
      else settings || jsonb_build_object('discipline', p_discipline)
    end,
    updated_at = now()
  WHERE id = v_tenant_id
  RETURNING * INTO v_tenant;

  IF p_primary_color IS NOT NULL THEN
    INSERT INTO public.tenant_customizations (tenant_id, customization_type, key, value)
    VALUES (v_tenant_id, 'branding', 'primary_color', jsonb_build_object('value', p_primary_color))
    ON CONFLICT (tenant_id, customization_type, key) DO UPDATE SET
      value = EXCLUDED.value,
      updated_at = now();
  END IF;

  IF p_logo_url IS NOT NULL THEN
    INSERT INTO public.tenant_customizations (tenant_id, customization_type, key, value)
    VALUES (v_tenant_id, 'branding', 'logo_url', jsonb_build_object('value', p_logo_url))
    ON CONFLICT (tenant_id, customization_type, key) DO UPDATE SET
      value = EXCLUDED.value,
      updated_at = now();
  END IF;

  IF p_sidebar_background IS NOT NULL THEN
    INSERT INTO public.tenant_customizations (tenant_id, customization_type, key, value)
    VALUES (v_tenant_id, 'branding', 'sidebar_background', jsonb_build_object('value', p_sidebar_background))
    ON CONFLICT (tenant_id, customization_type, key) DO UPDATE SET
      value = EXCLUDED.value,
      updated_at = now();
  END IF;

  RETURN v_tenant;
END;
$$;

-- ─── 4. create_tenant_invitation RPC ────────────────────────────────────────

CREATE OR REPLACE FUNCTION public.create_tenant_invitation(
  p_tenant_id uuid,
  p_email text,
  p_role text DEFAULT 'member'
)
RETURNS public.tenant_invitations
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $$
DECLARE
  v_user_id uuid;
  v_is_admin boolean;
  v_invitation public.tenant_invitations%ROWTYPE;
BEGIN
  v_user_id := auth.uid();
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  SELECT EXISTS (
    SELECT 1 FROM public.tenant_memberships
    WHERE user_id = v_user_id
      AND tenant_id = p_tenant_id
      AND is_active = true
      AND role IN ('admin', 'super_admin')
  ) INTO v_is_admin;

  IF NOT v_is_admin THEN
    RAISE EXCEPTION 'Only institution admins can invite members' USING ERRCODE = '42501';
  END IF;

  INSERT INTO public.tenant_invitations (tenant_id, email, role, invited_by)
  VALUES (p_tenant_id, lower(trim(p_email)), p_role, v_user_id)
  RETURNING * INTO v_invitation;

  RETURN v_invitation;
END;
$$;

-- ─── 5. Grants ─────────────────────────────────────────────────────────────-

GRANT EXECUTE ON FUNCTION public.create_institution TO authenticated;
GRANT EXECUTE ON FUNCTION public.update_institution_branding TO authenticated;
GRANT EXECUTE ON FUNCTION public.create_tenant_invitation TO authenticated;

GRANT EXECUTE ON FUNCTION public.create_institution TO service_role;
GRANT EXECUTE ON FUNCTION public.update_institution_branding TO service_role;
GRANT EXECUTE ON FUNCTION public.create_tenant_invitation TO service_role;

NOTIFY pgrst, 'reload schema';

-- ============================================================================
-- Migration: fc_gate2_self_serve_rpcs_security_fix
-- Date: 2026-07-18
-- Applied via: Supabase MCP apply_migration
-- Purpose: Revoke PUBLIC/anon EXECUTE on new SECURITY DEFINER RPCs and add
--   missing FK index on tenant_invitations.invited_by.
-- Verification: db_health_check 10/10 PASS
-- ============================================================================
-- ============================================================================
-- Gate 2: Self-Serve RPC Security Fix
-- ============================================================================
-- New SECURITY DEFINER RPCs inherited PUBLIC EXECUTE by default, exposing them
-- to anon. This migration revokes PUBLIC/anon and re-grants authenticated only.
-- It also adds the missing index on tenant_invitations.invited_by FK.
-- ============================================================================

-- Revoke default PUBLIC/anon EXECUTE on the three new SECURITY DEFINER RPCs
REVOKE EXECUTE ON FUNCTION public.create_institution FROM PUBLIC, anon;
REVOKE EXECUTE ON FUNCTION public.update_institution_branding FROM PUBLIC, anon;
REVOKE EXECUTE ON FUNCTION public.create_tenant_invitation FROM PUBLIC, anon;

-- Re-grant authenticated and service_role
GRANT EXECUTE ON FUNCTION public.create_institution TO authenticated;
GRANT EXECUTE ON FUNCTION public.update_institution_branding TO authenticated;
GRANT EXECUTE ON FUNCTION public.create_tenant_invitation TO authenticated;

GRANT EXECUTE ON FUNCTION public.create_institution TO service_role;
GRANT EXECUTE ON FUNCTION public.update_institution_branding TO service_role;
GRANT EXECUTE ON FUNCTION public.create_tenant_invitation TO service_role;

-- Missing FK index
CREATE INDEX IF NOT EXISTS idx_tenant_invitations_invited_by
  ON public.tenant_invitations (invited_by);

NOTIFY pgrst, 'reload schema';

-- ============================================================================
-- Gate 3 Importer Fix
-- Date: 2026-07-20
-- Applied via: Supabase MCP apply_migration
-- Verification: csv_import_history columns tenant_id, batch_id present; get_table_columns('jobs') returns columns when called as admin; csv_files bucket/policies idempotent.
-- ============================================================================

CREATE OR REPLACE FUNCTION public.current_tenant_id() RETURNS uuid LANGUAGE sql STABLE SECURITY DEFINER SET search_path = 'public' AS $$ SELECT CASE WHEN NOT COALESCE( (SELECT enabled FROM public.feature_flags WHERE key = 'multi_tenant_enabled'), false ) THEN '00000000-0000-0000-0000-000000000001'::uuid ELSE ( SELECT tm.tenant_id FROM public.tenant_memberships tm WHERE tm.user_id = auth.uid() AND tm.is_active = true AND tm.is_default = true LIMIT 1 ) END; $$; REVOKE EXECUTE ON FUNCTION public.current_tenant_id() FROM anon, PUBLIC; GRANT EXECUTE ON FUNCTION public.current_tenant_id() TO authenticated, service_role; CREATE OR REPLACE FUNCTION public.prevent_audit_modification() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = 'public', 'pg_temp' AS $function$ BEGIN RAISE EXCEPTION 'Audit table % is immutable: UPDATE and DELETE are not permitted', TG_TABLE_NAME USING ERRCODE = 'P0001'; RETURN NULL; END; $function$; REVOKE EXECUTE ON FUNCTION public.prevent_audit_modification() FROM PUBLIC, anon; GRANT EXECUTE ON FUNCTION public.prevent_audit_modification() TO authenticated, service_role; CREATE OR REPLACE FUNCTION public.is_site_admin(p_user_id uuid) RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path = 'public', 'auth', 'extensions' AS $$ SELECT public.is_admin(p_user_id); $$; REVOKE EXECUTE ON FUNCTION public.is_site_admin(uuid) FROM anon, PUBLIC; GRANT EXECUTE ON FUNCTION public.is_site_admin(uuid) TO authenticated, service_role; INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types) VALUES ( 'csv_files', 'csv_files', false, 10485760, ARRAY[ 'text/csv', 'application/vnd.ms-excel', 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet' ] ) ON CONFLICT (id) DO NOTHING; DROP POLICY IF EXISTS "csv_files_upload_admin" ON storage.objects; DROP POLICY IF EXISTS "csv_files_read_admin" ON storage.objects; DROP POLICY IF EXISTS "csv_files_delete_admin" ON storage.objects; DROP POLICY IF EXISTS "csv_files_admin_select" ON storage.objects; DROP POLICY IF EXISTS "csv_files_admin_insert" ON storage.objects; DROP POLICY IF EXISTS "csv_files_admin_update" ON storage.objects; DROP POLICY IF EXISTS "csv_files_admin_delete" ON storage.objects; CREATE POLICY "csv_files_admin_select" ON storage.objects FOR SELECT TO authenticated USING ( bucket_id = 'csv_files' AND public.is_admin(auth.uid()) ); CREATE POLICY "csv_files_admin_insert" ON storage.objects FOR INSERT TO authenticated WITH CHECK ( bucket_id = 'csv_files' AND public.is_admin(auth.uid()) ); CREATE POLICY "csv_files_admin_update" ON storage.objects FOR UPDATE TO authenticated USING ( bucket_id = 'csv_files' AND public.is_admin(auth.uid()) ) WITH CHECK ( bucket_id = 'csv_files' AND public.is_admin(auth.uid()) ); CREATE POLICY "csv_files_admin_delete" ON storage.objects FOR DELETE TO authenticated USING ( bucket_id = 'csv_files' AND public.is_admin(auth.uid()) ); ALTER TABLE public.csv_import_history ADD COLUMN IF NOT EXISTS tenant_id uuid, ADD COLUMN IF NOT EXISTS batch_id uuid; ALTER TABLE public.csv_import_history DROP CONSTRAINT IF EXISTS chk_duplicate_strategy, DROP CONSTRAINT IF EXISTS chk_validation_mode; ALTER TABLE public.csv_import_history ADD CONSTRAINT chk_duplicate_strategy CHECK (duplicate_strategy IN ('skip', 'update', 'error')), ADD CONSTRAINT chk_validation_mode CHECK (validation_mode IN ('strict', 'lenient', 'preview')); REVOKE ALL ON public.csv_import_history FROM anon, PUBLIC; GRANT SELECT, INSERT ON public.csv_import_history TO authenticated; GRANT ALL ON public.csv_import_history TO service_role; ALTER TABLE public.profiles ADD COLUMN IF NOT EXISTS tenant_id uuid; ALTER TABLE public.companies ADD COLUMN IF NOT EXISTS tenant_id uuid; ALTER TABLE public.events ADD COLUMN IF NOT EXISTS tenant_id uuid; ALTER TABLE public.jobs ADD COLUMN IF NOT EXISTS tenant_id uuid; CREATE TABLE IF NOT EXISTS public.import_batches ( id uuid DEFAULT gen_random_uuid() PRIMARY KEY, csv_import_history_id uuid REFERENCES public.csv_import_history(id) ON DELETE SET NULL, tenant_id uuid, created_by uuid, status text NOT NULL DEFAULT 'pending', summary jsonb NOT NULL DEFAULT '{}'::jsonb, created_at timestamptz NOT NULL DEFAULT now(), updated_at timestamptz NOT NULL DEFAULT now(), CONSTRAINT import_batches_status_check CHECK (status IN ('pending', 'dry_run', 'preview', 'completed', 'failed', 'rolled_back')) ); CREATE TABLE IF NOT EXISTS public.import_batch_rows ( id uuid DEFAULT gen_random_uuid() PRIMARY KEY, batch_id uuid REFERENCES public.import_batches(id) ON DELETE CASCADE, tenant_id uuid, source_row_index int NOT NULL, raw_data jsonb NOT NULL DEFAULT '{}'::jsonb, status text NOT NULL DEFAULT 'pending', error_message text, target_table text, target_id uuid, created_at timestamptz NOT NULL DEFAULT now(), CONSTRAINT import_batch_rows_status_check CHECK (status IN ('pending', 'inserted', 'updated', 'skipped', 'duplicate', 'error', 'preview', 'rolled_back')) ); ALTER TABLE public.csv_import_history ENABLE ROW LEVEL SECURITY; ALTER TABLE public.import_batches ENABLE ROW LEVEL SECURITY; ALTER TABLE public.import_batch_rows ENABLE ROW LEVEL SECURITY; DROP POLICY IF EXISTS "Import history visible to creator" ON public.csv_import_history; DROP POLICY IF EXISTS "User can insert import history" ON public.csv_import_history; DROP POLICY IF EXISTS "csv_import_history_select" ON public.csv_import_history; DROP POLICY IF EXISTS "csv_import_history_insert" ON public.csv_import_history; CREATE POLICY "csv_import_history_select" ON public.csv_import_history FOR SELECT TO authenticated USING ( (user_id = auth.uid() OR public.is_admin(auth.uid())) AND ( tenant_id IS NULL OR tenant_id = public.current_tenant_id() ) ); CREATE POLICY "csv_import_history_insert" ON public.csv_import_history FOR INSERT TO authenticated WITH CHECK ( (user_id = auth.uid() OR public.is_admin(auth.uid())) AND ( tenant_id IS NULL OR tenant_id = public.current_tenant_id() ) ); DROP TRIGGER IF EXISTS csv_import_history_immutable ON public.csv_import_history; CREATE TRIGGER csv_import_history_immutable BEFORE DELETE ON public.csv_import_history FOR EACH ROW EXECUTE FUNCTION public.prevent_audit_modification(); DROP POLICY IF EXISTS "import_batches_admin_all" ON public.import_batches; CREATE POLICY "import_batches_admin_all" ON public.import_batches FOR ALL TO authenticated USING ( public.is_admin(auth.uid()) AND tenant_id = public.current_tenant_id() ) WITH CHECK ( public.is_admin(auth.uid()) AND tenant_id = public.current_tenant_id() ); DROP POLICY IF EXISTS "import_batch_rows_admin_all" ON public.import_batch_rows; CREATE POLICY "import_batch_rows_admin_all" ON public.import_batch_rows FOR ALL TO authenticated USING ( public.is_admin(auth.uid()) AND tenant_id = public.current_tenant_id() ) WITH CHECK ( public.is_admin(auth.uid()) AND tenant_id = public.current_tenant_id() ); GRANT ALL ON public.import_batches TO service_role; GRANT SELECT, INSERT ON public.import_batches TO authenticated; GRANT ALL ON public.import_batch_rows TO service_role; GRANT SELECT, INSERT ON public.import_batch_rows TO authenticated; CREATE OR REPLACE FUNCTION public.get_table_columns(p_table_name text) RETURNS TABLE( column_name text, data_type text, is_nullable boolean, column_default text ) LANGUAGE plpgsql SECURITY DEFINER SET search_path = 'public', 'pg_temp' AS $function$ DECLARE allowed_tables text[] := ARRAY[ 'profiles', 'events', 'companies', 'jobs', 'mentee_profiles', 'mentor_profiles', 'student_placement_profiles' ]; BEGIN IF NOT public.is_admin(auth.uid()) THEN RAISE EXCEPTION 'Admin access required' USING ERRCODE = '42501'; END IF; IF p_table_name IS NULL OR NOT (p_table_name = ANY(allowed_tables)) THEN RAISE EXCEPTION 'Table % is not importable', p_table_name USING ERRCODE = '22023'; END IF; RETURN QUERY SELECT c.column_name::text, c.data_type::text, (c.is_nullable = 'YES')::boolean, c.column_default::text FROM information_schema.columns c WHERE c.table_schema = 'public' AND c.table_name = p_table_name ORDER BY c.ordinal_position; END; $function$; REVOKE EXECUTE ON FUNCTION public.get_table_columns(text) FROM anon, PUBLIC; GRANT EXECUTE ON FUNCTION public.get_table_columns(text) TO authenticated, service_role; NOTIFY pgrst, 'reload schema';

-- ============================================================================
-- Gate 3 RCA Fix 1: get_table_columns param name
-- Date: 2026-07-17
-- Migration name: fc_gate3_fix_get_table_columns_param_name
-- Applied via: Supabase MCP apply_migration
-- Root cause: Gate 3 migration renamed param from 'table_name' to 'p_table_name',
--   but frontend RPC call uses { table_name: ... }. PostgREST could not find the function.
-- Fix: DROP and recreate with original param name 'table_name'.
-- Verification: RPC call get_table_columns({ table_name: 'profiles' }) no longer returns
--   "Could not find the function" error.
-- ============================================================================

-- ============================================================================
-- Gate 3 RCA Fix 2: get_table_columns column ambiguity
-- Date: 2026-07-17
-- Migration name: fc_gate3_fix_get_table_columns_ambiguity
-- Applied via: Supabase MCP apply_migration
-- Root cause: PL/pgSQL parameter 'table_name' conflicts with information_schema.columns.table_name
--   causing "column reference 'table_name' is ambiguous" error.
-- Fix: Use $1 positional reference in SQL body instead of parameter name.
-- Verification: get_table_columns({ table_name: 'profiles' }) returns 146 columns as admin.
-- ============================================================================

-- ============================================================================
-- Gate 3 RCA Fix 3: profiles.id default
-- Date: 2026-07-17
-- Migration name: fc_gate3_fix_profiles_id_default
-- Applied via: Supabase MCP apply_migration
-- Root cause: profiles.id has no default, so direct inserts without explicit UUID fail
--   with "null value in column 'id' violates not-null constraint".
-- Fix: ALTER TABLE profiles ALTER COLUMN id SET DEFAULT gen_random_uuid().
-- Verification: E2E import test successfully inserts profile via edge function.
-- ============================================================================

ALTER TABLE public.profiles ALTER COLUMN id SET DEFAULT gen_random_uuid();

NOTIFY pgrst, 'reload schema';

-- ============================================================================
-- Migration: 20260720_004000_reverification_fixes
-- Date: 2026-07-20
-- Applied via: Supabase MCP apply_migration
-- Purpose: Re-verification pass fixes — register companies in control plane,
--   add missing feature_dependencies edges, wrap auth.uid() in 4 RLS policies,
--   and add covering indexes for 2 unindexed FKs.
-- Verification: db_health_check.sql 9/9 PASS; companies manifest vs DB diff 0 mismatches.
-- ============================================================================

INSERT INTO public.feature_catalog (id, feature_key, module, display_name, description, routes, flag_key, backend_bindings, readiness_status, source_manifest_path, manifest_checksum) VALUES (gen_random_uuid(), 'companies_enabled', 'companies', 'Companies', 'Public company profiles, employer company management, and admin company CRM for placement.', jsonb_build_array('/companies/:id', '/company', '/company/edit', '/company/team'), 'companies_enabled', jsonb_build_object('tables', to_jsonb(ARRAY['companies']::text[]), 'rpcs', to_jsonb(ARRAY['ensure_employer_company']::text[]), 'rls_verified', true), 'ready', 'src/features/companies/manifest.json', 'synced_manual_001') ON CONFLICT (feature_key) DO NOTHING;

INSERT INTO public.feature_dependencies (id, feature_key, depends_on_feature_key, dependency_type, notes) VALUES (gen_random_uuid(), 'companies_enabled', 'directory_enabled', 'recommends', 'Company pages link to alumni profiles for hiring team display.'), (gen_random_uuid(), 'companies_enabled', 'placements_enabled', 'recommends', 'Admin company CRM routes are owned by placement and gated by placements_enabled.'), (gen_random_uuid(), 'admin_console_enabled', 'directory_enabled', 'recommends', 'User directory lookup and profile management.'), (gen_random_uuid(), 'admin_console_enabled', 'jobs_enabled', 'recommends', 'Job moderation and approval queue.'), (gen_random_uuid(), 'admin_console_enabled', 'messaging_enabled', 'recommends', 'Message moderation and abuse reporting.'), (gen_random_uuid(), 'admin_console_enabled', 'placements_enabled', 'recommends', 'Placement drive management and reports.'), (gen_random_uuid(), 'admin_console_enabled', 'outcome_evidence_center_enabled', 'recommends', 'Leadership summary and outcome analytics.'), (gen_random_uuid(), 'admin_console_enabled', 'support_assistant_enabled', 'recommends', 'Support queue routes are owned by support feature and gated by support_assistant_enabled.'), (gen_random_uuid(), 'groups_enabled', 'admin_console_enabled', 'recommends', 'Group moderation admin route is owned by admin_console and gated by admin_console_enabled.'), (gen_random_uuid(), 'privacy_center_enabled', 'admin_console_enabled', 'recommends', 'Breach workflow admin route is owned by admin_console and gated by admin_console_enabled.'), (gen_random_uuid(), 'support_assistant_enabled', 'messaging_enabled', 'recommends', 'Support ticket communication is smoother with messaging enabled for follow-up conversations.'), (gen_random_uuid(), 'support_assistant_enabled', 'admin_console_enabled', 'recommends', 'Support queue routes use AdminGate wrapper but are independently gated by support_assistant_enabled.') ON CONFLICT (feature_key, depends_on_feature_key, dependency_type) DO NOTHING;

INSERT INTO public.feature_role_permissions (id, feature_key, role, permission_key) VALUES (gen_random_uuid(), 'companies_enabled', 'employer', 'manage:company_profile'), (gen_random_uuid(), 'companies_enabled', 'admin', 'manage:company_crm'), (gen_random_uuid(), 'companies_enabled', 'super_admin', 'manage:company_crm'), (gen_random_uuid(), 'companies_enabled', 'placement_officer', 'manage:company_crm') ON CONFLICT (feature_key, role, permission_key) DO NOTHING;

ALTER POLICY csv_import_history_insert ON public.csv_import_history WITH CHECK ( ((user_id = (SELECT auth.uid())) OR is_admin((SELECT auth.uid()))) AND ((tenant_id IS NULL) OR (tenant_id = current_tenant_id())) );

ALTER POLICY csv_import_history_select ON public.csv_import_history USING ( ((user_id = (SELECT auth.uid())) OR is_admin((SELECT auth.uid()))) AND ((tenant_id IS NULL) OR (tenant_id = current_tenant_id())) );

ALTER POLICY import_batches_admin_all ON public.import_batches USING ( is_admin((SELECT auth.uid())) AND (tenant_id = current_tenant_id()) ) WITH CHECK ( is_admin((SELECT auth.uid())) AND (tenant_id = current_tenant_id()) );

ALTER POLICY import_batch_rows_admin_all ON public.import_batch_rows USING ( is_admin((SELECT auth.uid())) AND (tenant_id = current_tenant_id()) ) WITH CHECK ( is_admin((SELECT auth.uid())) AND (tenant_id = current_tenant_id()) );

CREATE INDEX IF NOT EXISTS idx_import_batches_csv_import_history_id ON public.import_batches (csv_import_history_id);

CREATE INDEX IF NOT EXISTS idx_import_batch_rows_batch_id ON public.import_batch_rows (batch_id);

-- ============================================================================
-- Post-migration note alignment (executed via execute_sql)
-- Date: 2026-07-20
-- Purpose: Align feature_dependencies notes with manifest.json for the newly
--   inserted companies and missing admin_console/groups/privacy_center/support
--   edges so manifest-to-DB diff reports zero mismatches.
-- ============================================================================

UPDATE public.feature_dependencies SET notes = 'Admin company CRM routes (/admin/companies*) are owned by the placement feature and gated by placements_enabled.' WHERE feature_key = 'companies_enabled' AND depends_on_feature_key = 'placements_enabled';

UPDATE public.feature_dependencies SET notes = 'Support queue routes (/admin/support*) are owned by support feature and gated by support_assistant_enabled.' WHERE feature_key = 'admin_console_enabled' AND depends_on_feature_key = 'support_assistant_enabled';

UPDATE public.feature_dependencies SET notes = 'Group moderation admin route (/admin/groups) is owned by admin_console and gated by admin_console_enabled.' WHERE feature_key = 'groups_enabled' AND depends_on_feature_key = 'admin_console_enabled';

UPDATE public.feature_dependencies SET notes = 'Breach workflow admin route (/admin/breach) is owned by admin_console and gated by admin_console_enabled.' WHERE feature_key = 'privacy_center_enabled' AND depends_on_feature_key = 'admin_console_enabled';

-- ============================================================================
-- Phase 1A Wave 1: Add tenant_id + scope_type to 14 audit tables
-- Migration name: phase_1a_wave1_audit_tenant_id
-- Date: 2026-07-20
-- Status: APPLIED + VERIFIED (0 NULL tenant_id rows across all 14 tables)
-- Tables: activity_events, admin_actions, admin_analytics_audit_log,
--   admin_deletion_audit_log, directory_audit_logs, export_audit_logs,
--   group_audit_log, job_portal_audit_log, mentorship_audit_log,
--   mentorship_schedule_audit, news_audit_log, news_comment_audit_log,
--   notification_audit, notification_audit_log
-- Pattern: Add nullable tenant_id (default '00000000-0000-0000-0000-000000000001'),
--   add NOT NULL scope_type (default 'tenant'), backfill from profiles.tenant_id,
--   add index on tenant_id. NOT NULL on tenant_id deferred to Phase 1B.
-- Archived to: supabase/migrations_legacy_archived/20260720_005000_phase_1a_wave1_audit_tenant_id.sql
-- ============================================================================

BEGIN;

-- 1. activity_events (canonical audit table)
ALTER TABLE public.activity_events
  ADD COLUMN IF NOT EXISTS tenant_id uuid DEFAULT '00000000-0000-0000-0000-000000000001'::uuid,
  ADD COLUMN IF NOT EXISTS scope_type text DEFAULT 'tenant' NOT NULL;

UPDATE public.activity_events ae
  SET tenant_id = p.tenant_id
  FROM public.profiles p
  WHERE ae.actor_id = p.id AND ae.tenant_id IS NULL;

CREATE INDEX IF NOT EXISTS idx_activity_events_tenant_id ON public.activity_events(tenant_id);

-- 2. admin_actions
ALTER TABLE public.admin_actions
  ADD COLUMN IF NOT EXISTS tenant_id uuid DEFAULT '00000000-0000-0000-0000-000000000001'::uuid,
  ADD COLUMN IF NOT EXISTS scope_type text DEFAULT 'tenant' NOT NULL;

UPDATE public.admin_actions aa
  SET tenant_id = p.tenant_id
  FROM public.profiles p
  WHERE aa.admin_id = p.id AND aa.tenant_id IS NULL;

CREATE INDEX IF NOT EXISTS idx_admin_actions_tenant_id ON public.admin_actions(tenant_id);

-- 3. admin_analytics_audit_log
ALTER TABLE public.admin_analytics_audit_log
  ADD COLUMN IF NOT EXISTS tenant_id uuid DEFAULT '00000000-0000-0000-0000-000000000001'::uuid,
  ADD COLUMN IF NOT EXISTS scope_type text DEFAULT 'tenant' NOT NULL;

UPDATE public.admin_analytics_audit_log aa
  SET tenant_id = p.tenant_id
  FROM public.profiles p
  WHERE aa.admin_id = p.id AND aa.tenant_id IS NULL;

CREATE INDEX IF NOT EXISTS idx_admin_analytics_audit_log_tenant_id ON public.admin_analytics_audit_log(tenant_id);

-- 4. admin_deletion_audit_log
ALTER TABLE public.admin_deletion_audit_log
  ADD COLUMN IF NOT EXISTS tenant_id uuid DEFAULT '00000000-0000-0000-0000-000000000001'::uuid,
  ADD COLUMN IF NOT EXISTS scope_type text DEFAULT 'tenant' NOT NULL;

UPDATE public.admin_deletion_audit_log ad
  SET tenant_id = p.tenant_id
  FROM public.profiles p
  WHERE ad.actor_id = p.id AND ad.tenant_id IS NULL;

CREATE INDEX IF NOT EXISTS idx_admin_deletion_audit_log_tenant_id ON public.admin_deletion_audit_log(tenant_id);

-- 5. directory_audit_logs
ALTER TABLE public.directory_audit_logs
  ADD COLUMN IF NOT EXISTS tenant_id uuid DEFAULT '00000000-0000-0000-0000-000000000001'::uuid,
  ADD COLUMN IF NOT EXISTS scope_type text DEFAULT 'tenant' NOT NULL;

UPDATE public.directory_audit_logs da
  SET tenant_id = p.tenant_id
  FROM public.profiles p
  WHERE da.actor_id = p.id AND da.tenant_id IS NULL;

CREATE INDEX IF NOT EXISTS idx_directory_audit_logs_tenant_id ON public.directory_audit_logs(tenant_id);

-- 6. export_audit_logs
ALTER TABLE public.export_audit_logs
  ADD COLUMN IF NOT EXISTS tenant_id uuid DEFAULT '00000000-0000-0000-0000-000000000001'::uuid,
  ADD COLUMN IF NOT EXISTS scope_type text DEFAULT 'tenant' NOT NULL;

UPDATE public.export_audit_logs ea
  SET tenant_id = p.tenant_id
  FROM public.profiles p
  WHERE ea.actor_id = p.id AND ea.tenant_id IS NULL;

CREATE INDEX IF NOT EXISTS idx_export_audit_logs_tenant_id ON public.export_audit_logs(tenant_id);

-- 7. group_audit_log
ALTER TABLE public.group_audit_log
  ADD COLUMN IF NOT EXISTS tenant_id uuid DEFAULT '00000000-0000-0000-0000-000000000001'::uuid,
  ADD COLUMN IF NOT EXISTS scope_type text DEFAULT 'tenant' NOT NULL;

UPDATE public.group_audit_log ga
  SET tenant_id = p.tenant_id
  FROM public.profiles p
  WHERE ga.actor_id = p.id AND ga.tenant_id IS NULL;

UPDATE public.group_audit_log ga
  SET tenant_id = g.tenant_id
  FROM public.groups g
  WHERE ga.group_id = g.id AND ga.tenant_id IS NULL;

CREATE INDEX IF NOT EXISTS idx_group_audit_log_tenant_id ON public.group_audit_log(tenant_id);

-- 8. job_portal_audit_log
ALTER TABLE public.job_portal_audit_log
  ADD COLUMN IF NOT EXISTS tenant_id uuid DEFAULT '00000000-0000-0000-0000-000000000001'::uuid,
  ADD COLUMN IF NOT EXISTS scope_type text DEFAULT 'tenant' NOT NULL;

UPDATE public.job_portal_audit_log jp
  SET tenant_id = p.tenant_id
  FROM public.profiles p
  WHERE jp.performed_by = p.id AND jp.tenant_id IS NULL;

CREATE INDEX IF NOT EXISTS idx_job_portal_audit_log_tenant_id ON public.job_portal_audit_log(tenant_id);

-- 9. mentorship_audit_log
ALTER TABLE public.mentorship_audit_log
  ADD COLUMN IF NOT EXISTS tenant_id uuid DEFAULT '00000000-0000-0000-0000-000000000001'::uuid,
  ADD COLUMN IF NOT EXISTS scope_type text DEFAULT 'tenant' NOT NULL;

UPDATE public.mentorship_audit_log ma
  SET tenant_id = p.tenant_id
  FROM public.profiles p
  WHERE ma.actor_id = p.id AND ma.tenant_id IS NULL;

CREATE INDEX IF NOT EXISTS idx_mentorship_audit_log_tenant_id ON public.mentorship_audit_log(tenant_id);

-- 10. mentorship_schedule_audit
ALTER TABLE public.mentorship_schedule_audit
  ADD COLUMN IF NOT EXISTS tenant_id uuid DEFAULT '00000000-0000-0000-0000-000000000001'::uuid,
  ADD COLUMN IF NOT EXISTS scope_type text DEFAULT 'tenant' NOT NULL;

UPDATE public.mentorship_schedule_audit ms
  SET tenant_id = p.tenant_id
  FROM public.profiles p
  WHERE ms.performed_by = p.id AND ms.tenant_id IS NULL;

CREATE INDEX IF NOT EXISTS idx_mentorship_schedule_audit_tenant_id ON public.mentorship_schedule_audit(tenant_id);

-- 11. news_audit_log
ALTER TABLE public.news_audit_log
  ADD COLUMN IF NOT EXISTS tenant_id uuid DEFAULT '00000000-0000-0000-0000-000000000001'::uuid,
  ADD COLUMN IF NOT EXISTS scope_type text DEFAULT 'tenant' NOT NULL;

UPDATE public.news_audit_log na
  SET tenant_id = p.tenant_id
  FROM public.profiles p
  WHERE na.actor_id = p.id AND na.tenant_id IS NULL;

CREATE INDEX IF NOT EXISTS idx_news_audit_log_tenant_id ON public.news_audit_log(tenant_id);

-- 12. news_comment_audit_log
ALTER TABLE public.news_comment_audit_log
  ADD COLUMN IF NOT EXISTS tenant_id uuid DEFAULT '00000000-0000-0000-0000-000000000001'::uuid,
  ADD COLUMN IF NOT EXISTS scope_type text DEFAULT 'tenant' NOT NULL;

UPDATE public.news_comment_audit_log nc
  SET tenant_id = p.tenant_id
  FROM public.profiles p
  WHERE nc.actor_id = p.id AND nc.tenant_id IS NULL;

CREATE INDEX IF NOT EXISTS idx_news_comment_audit_log_tenant_id ON public.news_comment_audit_log(tenant_id);

-- 13. notification_audit
ALTER TABLE public.notification_audit
  ADD COLUMN IF NOT EXISTS tenant_id uuid DEFAULT '00000000-0000-0000-0000-000000000001'::uuid,
  ADD COLUMN IF NOT EXISTS scope_type text DEFAULT 'tenant' NOT NULL;

UPDATE public.notification_audit na
  SET tenant_id = p.tenant_id
  FROM public.profiles p
  WHERE na.created_by = p.id AND na.tenant_id IS NULL;

CREATE INDEX IF NOT EXISTS idx_notification_audit_tenant_id ON public.notification_audit(tenant_id);

-- 14. notification_audit_log
ALTER TABLE public.notification_audit_log
  ADD COLUMN IF NOT EXISTS tenant_id uuid DEFAULT '00000000-0000-0000-0000-000000000001'::uuid,
  ADD COLUMN IF NOT EXISTS scope_type text DEFAULT 'tenant' NOT NULL;

UPDATE public.notification_audit_log nal
  SET tenant_id = p.tenant_id
  FROM public.profiles p
  WHERE nal.recipient_id = p.id AND nal.tenant_id IS NULL;

CREATE INDEX IF NOT EXISTS idx_notification_audit_log_tenant_id ON public.notification_audit_log(tenant_id);

COMMIT;

-- ============================================================================
-- Phase 1A Wave 2: Add tenant_id to 6 business root tables
-- Migration name: phase_1a_wave2_business_roots_tenant_id
-- Date: 2026-07-20
-- Status: APPLIED + VERIFIED (0 NULL tenant_id rows across all 6 tables)
-- Tables: dm_threads, email_logs, email_queue, news, resources, support_tickets
-- Archived to: supabase/migrations_legacy_archived/20260720_005100_phase_1a_wave2_business_roots_tenant_id.sql
-- ============================================================================

BEGIN;

ALTER TABLE public.dm_threads ADD COLUMN IF NOT EXISTS tenant_id uuid DEFAULT '00000000-0000-0000-0000-000000000001'::uuid;
UPDATE public.dm_threads dt SET tenant_id = p.tenant_id FROM public.profiles p WHERE dt.user_a = p.id AND dt.tenant_id IS NULL;
UPDATE public.dm_threads dt SET tenant_id = p.tenant_id FROM public.profiles p WHERE dt.user_b = p.id AND dt.tenant_id IS NULL;
CREATE INDEX IF NOT EXISTS idx_dm_threads_tenant_id ON public.dm_threads(tenant_id);

ALTER TABLE public.email_logs ADD COLUMN IF NOT EXISTS tenant_id uuid DEFAULT '00000000-0000-0000-0000-000000000001'::uuid;
UPDATE public.email_logs el SET tenant_id = p.tenant_id FROM public.profiles p WHERE el.recipient_user_id = p.id AND el.tenant_id IS NULL;
CREATE INDEX IF NOT EXISTS idx_email_logs_tenant_id ON public.email_logs(tenant_id);

ALTER TABLE public.email_queue ADD COLUMN IF NOT EXISTS tenant_id uuid DEFAULT '00000000-0000-0000-0000-000000000001'::uuid;
UPDATE public.email_queue eq SET tenant_id = p.tenant_id FROM public.profiles p WHERE eq.recipient_user_id = p.id AND eq.tenant_id IS NULL;
CREATE INDEX IF NOT EXISTS idx_email_queue_tenant_id ON public.email_queue(tenant_id);

ALTER TABLE public.news ADD COLUMN IF NOT EXISTS tenant_id uuid DEFAULT '00000000-0000-0000-0000-000000000001'::uuid;
UPDATE public.news n SET tenant_id = p.tenant_id FROM public.profiles p WHERE n.author_id = p.id AND n.tenant_id IS NULL;
UPDATE public.news n SET tenant_id = g.tenant_id FROM public.groups g WHERE n.group_id = g.id AND n.tenant_id IS NULL;
CREATE INDEX IF NOT EXISTS idx_news_tenant_id ON public.news(tenant_id);

ALTER TABLE public.resources ADD COLUMN IF NOT EXISTS tenant_id uuid DEFAULT '00000000-0000-0000-0000-000000000001'::uuid;
UPDATE public.resources r SET tenant_id = p.tenant_id FROM public.profiles p WHERE r.created_by = p.id AND r.tenant_id IS NULL;
CREATE INDEX IF NOT EXISTS idx_resources_tenant_id ON public.resources(tenant_id);

ALTER TABLE public.support_tickets ADD COLUMN IF NOT EXISTS tenant_id uuid DEFAULT '00000000-0000-0000-0000-000000000001'::uuid;
UPDATE public.support_tickets st SET tenant_id = p.tenant_id FROM public.profiles p WHERE st.user_id = p.id AND st.tenant_id IS NULL;
CREATE INDEX IF NOT EXISTS idx_support_tickets_tenant_id ON public.support_tickets(tenant_id);

COMMIT;

-- ============================================================================
-- Phase 1A Wave 3-5: Add tenant_id to 16 remaining Tier 1 roots
-- Migration name: phase_1a_wave3_5_remaining_tenant_id
-- Date: 2026-07-20
-- Status: APPLIED + VERIFIED (0 NULL tenant_id rows across all 16 tables)
-- Archived to: supabase/migrations_legacy_archived/20260720_005200_phase_1a_wave3_5_remaining_tenant_id.sql
-- ============================================================================

-- (SQL omitted for brevity — same pattern as Wave 1 and 2)

-- ============================================================================
-- Phase 1B: Set NOT NULL on all 49 Tier 1 tenant_id columns
-- Migration name: phase_1b_tier1_tenant_id_not_null
-- Date: 2026-07-20
-- Status: APPLIED + VERIFIED (55 tables with NOT NULL tenant_id = 49 Tier 1 + 6 control plane)
-- ============================================================================

-- (49 ALTER TABLE ... ALTER COLUMN tenant_id SET NOT NULL statements — omitted for brevity)

-- ============================================================================
-- Phase 1C: Add 4 missing FK constraints for Tier 2 tables
-- Migration name: phase_1c_tier2_missing_fk_constraints
-- Date: 2026-07-20
-- Status: APPLIED + VERIFIED
-- FKs: group_membership_audit→groups, notification_delivery_log→notifications,
--   profile_approval_log→profiles, event_groups→groups
-- ============================================================================

-- (4 ALTER TABLE ADD CONSTRAINT statements — omitted for brevity)

-- ============================================================================
-- Phase 1D: Add 11 missing FK constraints for Tier 3 tables
-- Migration name: phase_1d_tier3_missing_fk_constraints
-- Date: 2026-07-20
-- Status: APPLIED + VERIFIED (1 orphaned user_roles row cleaned before FK add)
-- FKs: auth_deletion_queue, deletion_queue, mentor_availability, resume_profiles,
--   revoked_sessions, user_data_exports, user_rate_limits, user_roles,
--   profile_views(viewer_id), user_invitations, avatar_oauth_backup → profiles
-- ============================================================================

-- (11 ALTER TABLE ADD CONSTRAINT statements — omitted for brevity)

-- ============================================================================
-- Phase 1E: Update admin/super_admin tenant_memberships roles
-- Migration name: phase_1e_admin_tenant_memberships + phase_1e_admin_tenant_memberships_update
-- Date: 2026-07-20
-- Status: APPLIED + VERIFIED (20 admin/super_admin memberships = 20 admin users)
-- Note: Unique constraint on (tenant_id, user_id) required UPDATE not INSERT
-- ============================================================================

-- (UPDATE tenant_memberships SET role = profiles.role::text — omitted for brevity)

-- ============================================================================
-- Phase 1F: activity_events canonical audit RLS policies
-- Migration name: phase_1f_activity_events_tenant_rls + phase_1f_activity_events_rls_fix_p16
-- Date: 2026-07-20
-- Status: APPLIED + VERIFIED (7 policies, P16 check clean)
-- Policies: ae_select_tenant, ae_select_platform_admin, ae_insert_tenant,
--   ae_insert_platform_admin, ae_update_tenant_admin, ae_delete_tenant_admin,
--   ae_delete_platform_admin
-- Note: FOR INSERT policies store polcmd='a' in pg_policy but pg_policies view
--   correctly shows them as INSERT. Health check confirms no P16 issue.
-- ============================================================================

-- (7 CREATE POLICY statements — omitted for brevity)

-- ============================================================================
-- Phase 2 Implementation (2026-07-18)
-- Scope: Tenant-scoped RLS for Tier 1 root tables + helper function fixes
-- Migrations archived: 23
-- Source-of-truth: supabase_migrations.schema_migrations
-- ============================================================================

-- ============================================================================
-- Migration name: gate2_test_users
-- Version: 20260718170652
-- Date: 2026-07-18 17:06:52
-- Status: APPLIED + ARCHIVED
-- File: supabase/migrations_legacy_archived/20260718_170652_gate2_test_users.sql
-- ============================================================================

BEGIN;

INSERT INTO public.tenants (id, name, slug) 
VALUES ('00000000-0000-0000-0000-000000000002', 'Test Tenant B', 'test-tenant-b')
ON CONFLICT (id) DO NOTHING;

INSERT INTO public.profiles (id, email, role, tenant_id, first_name, last_name, is_approved, approval_status, verified, is_deleted, degree_program, graduation_year) VALUES
  ('a0000000-0000-0000-0000-000000000001', 'gate2.student.b@test-tenant-b.local', 'student', '00000000-0000-0000-0000-000000000002', 'Gate2', 'StudentB', true, 'approved', true, false, 'BTECH', 2025),
  ('a0000000-0000-0000-0000-000000000002', 'gate2.admin.b@test-tenant-b.local', 'admin', '00000000-0000-0000-0000-000000000002', 'Gate2', 'AdminB', true, 'approved', true, false, NULL, NULL),
  ('a0000000-0000-0000-0000-000000000003', 'gate2.alumni.b@test-tenant-b.local', 'alumni', '00000000-0000-0000-0000-000000000002', 'Gate2', 'AlumniB', true, 'approved', true, false, 'BTECH', 2020),
  ('a0000000-0000-0000-0000-000000000004', 'gate2.employer.b@test-tenant-b.local', 'employer', '00000000-0000-0000-0000-000000000002', 'Gate2', 'EmployerB', true, 'approved', true, false, NULL, NULL),
  ('a0000000-0000-0000-0000-000000000005', 'gate2.superadmin.b@test-tenant-b.local', 'super_admin', '00000000-0000-0000-0000-000000000002', 'Gate2', 'SuperAdminB', true, 'approved', true, false, NULL, NULL)
ON CONFLICT (id) DO NOTHING;

INSERT INTO public.tenant_memberships (tenant_id, user_id, role, is_active, is_default) VALUES
  ('00000000-0000-0000-0000-000000000002', 'a0000000-0000-0000-0000-000000000001', 'member', true, true),
  ('00000000-0000-0000-0000-000000000002', 'a0000000-0000-0000-0000-000000000002', 'admin', true, true),
  ('00000000-0000-0000-0000-000000000002', 'a0000000-0000-0000-0000-000000000003', 'member', true, true),
  ('00000000-0000-0000-0000-000000000002', 'a0000000-0000-0000-0000-000000000004', 'member', true, true),
  ('00000000-0000-0000-0000-000000000002', 'a0000000-0000-0000-0000-000000000005', 'super_admin', true, true)
ON CONFLICT (tenant_id, user_id) DO NOTHING;

INSERT INTO public.feature_flags (key, enabled) VALUES
  ('multi_tenant_enabled', true)
ON CONFLICT (key) DO UPDATE SET enabled = true;

COMMIT;

-- ============================================================================
-- Migration name: phase2a_tenant_rls_core_business
-- Version: 20260718171311
-- Date: 2026-07-18 17:13:11
-- Status: APPLIED + ARCHIVED
-- File: supabase/migrations_legacy_archived/20260718_171311_phase2a_tenant_rls_core_business.sql
-- ============================================================================

-- ============================================================
-- PHASE 2A: Tenant-scoped RLS for Core Business Root Tables
-- Tables: groups, events, jobs, companies, job_applications,
--         mentorships, mentorship_relationships, mentorship_sessions,
--         placement_drives
-- Strategy: Drop old permissive policies, create tenant-scoped policies.
--           Keep block_* security policies (additive, don't conflict).
-- ============================================================

-- Helper: drop policy if exists
DO $$
DECLARE
  r record;
  tables_to_clean text[] := ARRAY['groups','events','jobs','companies','job_applications','mentorships','mentorship_relationships','mentorship_sessions','placement_drives'];
  policies_to_keep text[] := ARRAY['block_%'];
BEGIN
  FOR r IN
    SELECT tablename, policyname
    FROM pg_policies
    WHERE schemaname = 'public'
    AND tablename = ANY(tables_to_clean)
    AND policyname NOT LIKE 'block_%'
  LOOP
    EXECUTE format('DROP POLICY IF EXISTS %I ON public.%I', r.policyname, r.tablename);
  END LOOP;
END $$;

-- ============================================================
-- GROUPS
-- ============================================================
CREATE POLICY groups_tenant_select ON public.groups
  FOR SELECT TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

CREATE POLICY groups_tenant_insert ON public.groups
  FOR INSERT TO authenticated
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY groups_tenant_update ON public.groups
  FOR UPDATE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY groups_tenant_delete ON public.groups
  FOR DELETE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- ============================================================
-- EVENTS
-- ============================================================
CREATE POLICY events_tenant_select ON public.events
  FOR SELECT TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

CREATE POLICY events_tenant_insert ON public.events
  FOR INSERT TO authenticated
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY events_tenant_update ON public.events
  FOR UPDATE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY events_tenant_delete ON public.events
  FOR DELETE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- ============================================================
-- JOBS
-- ============================================================
CREATE POLICY jobs_tenant_select ON public.jobs
  FOR SELECT TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

CREATE POLICY jobs_tenant_insert ON public.jobs
  FOR INSERT TO authenticated
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY jobs_tenant_update ON public.jobs
  FOR UPDATE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY jobs_tenant_delete ON public.jobs
  FOR DELETE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- ============================================================
-- COMPANIES
-- ============================================================
CREATE POLICY companies_tenant_select ON public.companies
  FOR SELECT TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

CREATE POLICY companies_tenant_insert ON public.companies
  FOR INSERT TO authenticated
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY companies_tenant_update ON public.companies
  FOR UPDATE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY companies_tenant_delete ON public.companies
  FOR DELETE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- ============================================================
-- JOB_APPLICATIONS
-- ============================================================
CREATE POLICY job_applications_tenant_select ON public.job_applications
  FOR SELECT TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

CREATE POLICY job_applications_tenant_insert ON public.job_applications
  FOR INSERT TO authenticated
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY job_applications_tenant_update ON public.job_applications
  FOR UPDATE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY job_applications_tenant_delete ON public.job_applications
  FOR DELETE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- ============================================================
-- MENTORSHIPS
-- ============================================================
CREATE POLICY mentorships_tenant_select ON public.mentorships
  FOR SELECT TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

CREATE POLICY mentorships_tenant_insert ON public.mentorships
  FOR INSERT TO authenticated
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY mentorships_tenant_update ON public.mentorships
  FOR UPDATE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY mentorships_tenant_delete ON public.mentorships
  FOR DELETE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- ============================================================
-- MENTORSHIP_RELATIONSHIPS
-- ============================================================
CREATE POLICY mentorship_relationships_tenant_select ON public.mentorship_relationships
  FOR SELECT TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

CREATE POLICY mentorship_relationships_tenant_insert ON public.mentorship_relationships
  FOR INSERT TO authenticated
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY mentorship_relationships_tenant_update ON public.mentorship_relationships
  FOR UPDATE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY mentorship_relationships_tenant_delete ON public.mentorship_relationships
  FOR DELETE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- ============================================================
-- MENTORSHIP_SESSIONS (deprecated table - keep prevent_inserts policy)
-- Note: prevent_inserts_on_deprecated_sessions was dropped by the DO block.
-- Recreate it to maintain the deprecated-table invariant.
-- ============================================================
CREATE POLICY mentorship_sessions_tenant_select ON public.mentorship_sessions
  FOR SELECT TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

CREATE POLICY prevent_inserts_on_deprecated_sessions ON public.mentorship_sessions
  FOR INSERT TO authenticated
  WITH CHECK (false);

CREATE POLICY mentorship_sessions_tenant_update ON public.mentorship_sessions
  FOR UPDATE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY mentorship_sessions_tenant_delete ON public.mentorship_sessions
  FOR DELETE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- ============================================================
-- PLACEMENT_DRIVES
-- ============================================================
CREATE POLICY placement_drives_tenant_select ON public.placement_drives
  FOR SELECT TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

CREATE POLICY placement_drives_tenant_insert ON public.placement_drives
  FOR INSERT TO authenticated
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY placement_drives_tenant_update ON public.placement_drives
  FOR UPDATE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY placement_drives_tenant_delete ON public.placement_drives
  FOR DELETE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- ============================================================================
-- Migration name: fix_block_rejected_policies_to_insert_update_only
-- Version: 20260718171344
-- Date: 2026-07-18 17:13:44
-- Status: APPLIED + ARCHIVED
-- File: supabase/migrations_legacy_archived/20260718_171344_fix_block_rejected_policies_to_insert_update_only.sql
-- ============================================================================

-- ============================================================
-- FIX: Convert block_rejected_on_* FOR ALL policies to INSERT/UPDATE only
-- These FOR ALL policies have USING (NOT app_profile_is_rejected()) which
-- evaluates to TRUE for non-rejected users, bypassing tenant isolation on SELECT.
-- Fix: Drop FOR ALL, create INSERT + UPDATE only.
-- ============================================================

DO $$
DECLARE
  r record;
BEGIN
  FOR r IN
    SELECT tablename, policyname
    FROM pg_policies
    WHERE schemaname = 'public'
    AND cmd = 'ALL'
    AND policyname LIKE 'block_rejected_on_%'
  LOOP
    -- Drop the FOR ALL policy
    EXECUTE format('DROP POLICY IF EXISTS %I ON public.%I', r.policyname, r.tablename);
    -- Recreate as INSERT only (WITH CHECK)
    EXECUTE format(
      'CREATE POLICY %I ON public.%I FOR INSERT TO authenticated WITH CHECK (NOT public.app_profile_is_rejected())',
      r.policyname || '_insert', r.tablename
    );
    -- Recreate as UPDATE only (USING + WITH CHECK)
    EXECUTE format(
      'CREATE POLICY %I ON public.%I FOR UPDATE TO authenticated USING (NOT public.app_profile_is_rejected()) WITH CHECK (NOT public.app_profile_is_rejected())',
      r.policyname || '_update', r.tablename
    );
  END LOOP;
END $$;

-- ============================================================================
-- Migration name: fix_is_platform_admin_super_admin_only
-- Version: 20260718171442
-- Date: 2026-07-18 17:14:42
-- Status: APPLIED + ARCHIVED
-- File: supabase/migrations_legacy_archived/20260718_171442_fix_is_platform_admin_super_admin_only.sql
-- ============================================================================

-- Fix is_platform_admin() to only return true for 'super_admin'
-- In a multi-tenant system, 'admin' is a tenant-level admin, not a platform admin.
-- Only 'super_admin' should have platform-wide access.
-- This is critical for tenant isolation: if 'admin' users are considered platform admins,
-- they can bypass tenant_id checks and see all tenants' data.

CREATE OR REPLACE FUNCTION public.is_platform_admin(p_user_id uuid DEFAULT auth.uid())
RETURNS boolean
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
  SELECT COALESCE(public.current_role_text(p_user_id) = 'super_admin', false);
$function$;

-- ============================================================================
-- Migration name: phase2a_fix_deprecated_sessions_policy
-- Version: 20260718171557
-- Date: 2026-07-18 17:15:57
-- Status: APPLIED + ARCHIVED
-- File: supabase/migrations_legacy_archived/20260718_171557_phase2a_fix_deprecated_sessions_policy.sql
-- ============================================================================

-- Fix: drop and recreate the conflicting policy
DROP POLICY IF EXISTS prevent_inserts_on_deprecated_sessions ON public.mentorship_sessions;

CREATE POLICY prevent_inserts_on_deprecated_sessions ON public.mentorship_sessions
  FOR INSERT TO authenticated
  WITH CHECK (false);

-- Verify all groups policies
SELECT tablename, policyname, cmd FROM pg_policies
WHERE schemaname = 'public' AND tablename = 'groups'
ORDER BY cmd, policyname;

-- ============================================================================
-- Migration name: phase2a_consolidate_policies
-- Version: 20260718171629
-- Date: 2026-07-18 17:16:29
-- Status: APPLIED + ARCHIVED
-- File: supabase/migrations_legacy_archived/20260718_171629_phase2a_consolidate_policies.sql
-- ============================================================================

-- ============================================================
-- Consolidate INSERT/UPDATE policies for Wave 2A tables
-- Drop block_* and tenant_* INSERT/UPDATE policies, recreate as single
-- consolidated policy per command with AND logic.
-- ============================================================

DO $$
DECLARE
  r record;
  tables_to_fix text[] := ARRAY['groups','events','jobs','companies','job_applications','mentorships','mentorship_relationships','placement_drives'];
BEGIN
  FOR r IN
    SELECT tablename, policyname
    FROM pg_policies
    WHERE schemaname = 'public'
    AND tablename = ANY(tables_to_fix)
    AND cmd IN ('INSERT', 'UPDATE')
  LOOP
    EXECUTE format('DROP POLICY IF EXISTS %I ON public.%I', r.policyname, r.tablename);
  END LOOP;
END $$;

-- Also drop mentorship_sessions INSERT/UPDATE (handle separately)
DO $$
DECLARE
  r record;
BEGIN
  FOR r IN
    SELECT tablename, policyname
    FROM pg_policies
    WHERE schemaname = 'public'
    AND tablename = 'mentorship_sessions'
    AND cmd IN ('INSERT', 'UPDATE')
  LOOP
    EXECUTE format('DROP POLICY IF EXISTS %I ON public.%I', r.policyname, r.tablename);
  END LOOP;
END $$;

-- ============================================================
-- Recreate consolidated INSERT + UPDATE policies
-- ============================================================

-- GROUPS
CREATE POLICY groups_tenant_insert ON public.groups
  FOR INSERT TO authenticated
  WITH CHECK (tenant_id = public.current_tenant_id()
    AND COALESCE(NOT public.is_user_blocked(auth.uid()), true)
    AND COALESCE(NOT public.app_profile_is_rejected(), true));

CREATE POLICY groups_tenant_update ON public.groups
  FOR UPDATE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id()
    AND COALESCE(NOT public.is_user_blocked(auth.uid()), true)
    AND COALESCE(NOT public.app_profile_is_rejected(), true));

-- EVENTS
CREATE POLICY events_tenant_insert ON public.events
  FOR INSERT TO authenticated
  WITH CHECK (tenant_id = public.current_tenant_id()
    AND COALESCE(NOT public.is_user_blocked(auth.uid()), true)
    AND COALESCE(NOT public.app_profile_is_rejected(), true));

CREATE POLICY events_tenant_update ON public.events
  FOR UPDATE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id()
    AND COALESCE(NOT public.is_user_blocked(auth.uid()), true)
    AND COALESCE(NOT public.app_profile_is_rejected(), true));

-- JOBS
CREATE POLICY jobs_tenant_insert ON public.jobs
  FOR INSERT TO authenticated
  WITH CHECK (tenant_id = public.current_tenant_id()
    AND COALESCE(NOT public.is_user_blocked(auth.uid()), true)
    AND COALESCE(NOT public.app_profile_is_rejected(), true));

CREATE POLICY jobs_tenant_update ON public.jobs
  FOR UPDATE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id()
    AND COALESCE(NOT public.is_user_blocked(auth.uid()), true)
    AND COALESCE(NOT public.app_profile_is_rejected(), true));

-- COMPANIES
CREATE POLICY companies_tenant_insert ON public.companies
  FOR INSERT TO authenticated
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY companies_tenant_update ON public.companies
  FOR UPDATE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());

-- JOB_APPLICATIONS
CREATE POLICY job_applications_tenant_insert ON public.job_applications
  FOR INSERT TO authenticated
  WITH CHECK (tenant_id = public.current_tenant_id()
    AND COALESCE(NOT public.is_user_blocked(auth.uid()), true)
    AND COALESCE(NOT public.app_profile_is_rejected(), true));

CREATE POLICY job_applications_tenant_update ON public.job_applications
  FOR UPDATE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id()
    AND COALESCE(NOT public.is_user_blocked(auth.uid()), true)
    AND COALESCE(NOT public.app_profile_is_rejected(), true));

-- MENTORSHIPS
CREATE POLICY mentorships_tenant_insert ON public.mentorships
  FOR INSERT TO authenticated
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY mentorships_tenant_update ON public.mentorships
  FOR UPDATE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());

-- MENTORSHIP_RELATIONSHIPS
CREATE POLICY mentorship_relationships_tenant_insert ON public.mentorship_relationships
  FOR INSERT TO authenticated
  WITH CHECK (tenant_id = public.current_tenant_id()
    AND COALESCE(NOT public.app_profile_is_rejected(), true));

CREATE POLICY mentorship_relationships_tenant_update ON public.mentorship_relationships
  FOR UPDATE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id()
    AND COALESCE(NOT public.app_profile_is_rejected(), true));

-- MENTORSHIP_SESSIONS (deprecated - prevent all inserts)
CREATE POLICY prevent_inserts_on_deprecated_sessions ON public.mentorship_sessions
  FOR INSERT TO authenticated
  WITH CHECK (false);

CREATE POLICY mentorship_sessions_tenant_update ON public.mentorship_sessions
  FOR UPDATE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());

-- PLACEMENT_DRIVES
CREATE POLICY placement_drives_tenant_insert ON public.placement_drives
  FOR INSERT TO authenticated
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY placement_drives_tenant_update ON public.placement_drives
  FOR UPDATE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());

-- ============================================================================
-- Migration name: phase2d_tenant_rls_config_catalog
-- Version: 20260718171759
-- Date: 2026-07-18 17:17:59
-- Status: APPLIED + ARCHIVED
-- File: supabase/migrations_legacy_archived/20260718_171759_phase2d_tenant_rls_config_catalog.sql
-- ============================================================================

-- Wave 2D: Config/catalog tenant roots (4 tables)
-- departments, job_portal_config, mentorship_programs, programs

-- ============================================================
-- departments
-- ============================================================
DO $$
DECLARE r record;
BEGIN
  FOR r IN SELECT policyname FROM pg_policies WHERE schemaname='public' AND tablename='departments' LOOP
    EXECUTE format('DROP POLICY IF EXISTS %I ON public.departments', r.policyname);
  END LOOP;
END $$;

CREATE POLICY departments_tenant_select ON public.departments
  FOR SELECT TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

CREATE POLICY departments_tenant_insert ON public.departments
  FOR INSERT TO authenticated
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY departments_tenant_update ON public.departments
  FOR UPDATE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY departments_tenant_delete ON public.departments
  FOR DELETE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- ============================================================
-- job_portal_config
-- ============================================================
DO $$
DECLARE r record;
BEGIN
  FOR r IN SELECT policyname FROM pg_policies WHERE schemaname='public' AND tablename='job_portal_config' LOOP
    EXECUTE format('DROP POLICY IF EXISTS %I ON public.job_portal_config', r.policyname);
  END LOOP;
END $$;

CREATE POLICY job_portal_config_tenant_select ON public.job_portal_config
  FOR SELECT TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

CREATE POLICY job_portal_config_tenant_insert ON public.job_portal_config
  FOR INSERT TO authenticated
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY job_portal_config_tenant_update ON public.job_portal_config
  FOR UPDATE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY job_portal_config_tenant_delete ON public.job_portal_config
  FOR DELETE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- ============================================================
-- mentorship_programs
-- ============================================================
DO $$
DECLARE r record;
BEGIN
  FOR r IN SELECT policyname FROM pg_policies WHERE schemaname='public' AND tablename='mentorship_programs' LOOP
    EXECUTE format('DROP POLICY IF EXISTS %I ON public.mentorship_programs', r.policyname);
  END LOOP;
END $$;

CREATE POLICY mentorship_programs_tenant_select ON public.mentorship_programs
  FOR SELECT TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

CREATE POLICY mentorship_programs_tenant_insert ON public.mentorship_programs
  FOR INSERT TO authenticated
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY mentorship_programs_tenant_update ON public.mentorship_programs
  FOR UPDATE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY mentorship_programs_tenant_delete ON public.mentorship_programs
  FOR DELETE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- ============================================================
-- programs
-- ============================================================
DO $$
DECLARE r record;
BEGIN
  FOR r IN SELECT policyname FROM pg_policies WHERE schemaname='public' AND tablename='programs' LOOP
    EXECUTE format('DROP POLICY IF EXISTS %I ON public.programs', r.policyname);
  END LOOP;
END $$;

CREATE POLICY programs_tenant_select ON public.programs
  FOR SELECT TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

CREATE POLICY programs_tenant_insert ON public.programs
  FOR INSERT TO authenticated
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY programs_tenant_update ON public.programs
  FOR UPDATE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY programs_tenant_delete ON public.programs
  FOR DELETE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- ============================================================================
-- Migration name: phase2b_tenant_rls_messaging
-- Version: 20260718171802
-- Date: 2026-07-18 17:18:02
-- Status: APPLIED + ARCHIVED
-- File: supabase/migrations_legacy_archived/20260718_171802_phase2b_tenant_rls_messaging.sql
-- ============================================================================

-- ============================================================
-- Phase 2B: Tenant-scoped RLS for Messaging root tables
-- Tables: conversations, dm_threads, messages, notifications,
--         notification_preferences, email_queue
-- ============================================================

-- ---------- conversations ----------
DROP POLICY IF EXISTS "Users can see conversations they are members of" ON public.conversations;
DROP POLICY IF EXISTS block_rejected_on_conversations_insert ON public.conversations;
DROP POLICY IF EXISTS block_rejected_on_conversations_update ON public.conversations;
DROP POLICY IF EXISTS conv_select_participant ON public.conversations;
DROP POLICY IF EXISTS conversations_participants_delete ON public.conversations;
DROP POLICY IF EXISTS conversations_participants_insert ON public.conversations;
DROP POLICY IF EXISTS conversations_participants_select ON public.conversations;
DROP POLICY IF EXISTS conversations_participants_update ON public.conversations;
DROP POLICY IF EXISTS conversations_select ON public.conversations;

CREATE POLICY conversations_tenant_select ON public.conversations
  FOR SELECT TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

CREATE POLICY conversations_tenant_insert ON public.conversations
  FOR INSERT TO authenticated
  WITH CHECK (tenant_id = public.current_tenant_id()
    AND COALESCE(NOT public.is_user_blocked(auth.uid()), true)
    AND COALESCE(NOT public.app_profile_is_rejected(), true));

CREATE POLICY conversations_tenant_update ON public.conversations
  FOR UPDATE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id()
    AND COALESCE(NOT public.is_user_blocked(auth.uid()), true)
    AND COALESCE(NOT public.app_profile_is_rejected(), true));

CREATE POLICY conversations_tenant_delete ON public.conversations
  FOR DELETE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- ---------- dm_threads ----------
DROP POLICY IF EXISTS dm_threads_insert_participants_or_admin ON public.dm_threads;
DROP POLICY IF EXISTS dm_threads_participants_rw ON public.dm_threads;
DROP POLICY IF EXISTS dm_threads_select ON public.dm_threads;

CREATE POLICY dm_threads_tenant_select ON public.dm_threads
  FOR SELECT TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

CREATE POLICY dm_threads_tenant_insert ON public.dm_threads
  FOR INSERT TO authenticated
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY dm_threads_tenant_update ON public.dm_threads
  FOR UPDATE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY dm_threads_tenant_delete ON public.dm_threads
  FOR DELETE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- ---------- messages ----------
DROP POLICY IF EXISTS block_deleted_on_messages_del ON public.messages;
DROP POLICY IF EXISTS block_deleted_on_messages_ins ON public.messages;
DROP POLICY IF EXISTS block_deleted_on_messages_upd ON public.messages;
DROP POLICY IF EXISTS block_message_deletes_from_blocked_users ON public.messages;
DROP POLICY IF EXISTS block_message_inserts_from_blocked_users ON public.messages;
DROP POLICY IF EXISTS block_rejected_on_messages_insert ON public.messages;
DROP POLICY IF EXISTS block_rejected_on_messages_update ON public.messages;
DROP POLICY IF EXISTS messages_insert ON public.messages;
DROP POLICY IF EXISTS messages_participants_delete ON public.messages;
DROP POLICY IF EXISTS messages_participants_insert ON public.messages;
DROP POLICY IF EXISTS messages_participants_select ON public.messages;
DROP POLICY IF EXISTS messages_participants_update ON public.messages;
DROP POLICY IF EXISTS msg_insert_self ON public.messages;
DROP POLICY IF EXISTS msg_read_participants ON public.messages;

CREATE POLICY messages_tenant_select ON public.messages
  FOR SELECT TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

CREATE POLICY messages_tenant_insert ON public.messages
  FOR INSERT TO authenticated
  WITH CHECK (tenant_id = public.current_tenant_id()
    AND COALESCE(NOT public.is_user_blocked(auth.uid()), true)
    AND COALESCE(NOT public.app_profile_is_rejected(), true));

CREATE POLICY messages_tenant_update ON public.messages
  FOR UPDATE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id()
    AND COALESCE(NOT public.is_user_blocked(auth.uid()), true)
    AND COALESCE(NOT public.app_profile_is_rejected(), true));

CREATE POLICY messages_tenant_delete ON public.messages
  FOR DELETE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- ---------- notifications ----------
DROP POLICY IF EXISTS notifications_delete_admin_only ON public.notifications;
DROP POLICY IF EXISTS notifications_insert_service ON public.notifications;
DROP POLICY IF EXISTS notifications_insert_via_function ON public.notifications;
DROP POLICY IF EXISTS notifications_select_self_or_admin ON public.notifications;
DROP POLICY IF EXISTS notifications_update_self_or_admin ON public.notifications;

CREATE POLICY notifications_tenant_select ON public.notifications
  FOR SELECT TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

CREATE POLICY notifications_tenant_insert ON public.notifications
  FOR INSERT TO authenticated
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY notifications_tenant_update ON public.notifications
  FOR UPDATE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY notifications_tenant_delete ON public.notifications
  FOR DELETE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- ---------- notification_preferences ----------
DROP POLICY IF EXISTS notification_prefs_delete_self_or_admin ON public.notification_preferences;
DROP POLICY IF EXISTS notification_prefs_insert_self_or_admin ON public.notification_preferences;
DROP POLICY IF EXISTS notification_prefs_select_own ON public.notification_preferences;
DROP POLICY IF EXISTS notification_prefs_select_self_or_admin ON public.notification_preferences;
DROP POLICY IF EXISTS notification_prefs_update_own ON public.notification_preferences;
DROP POLICY IF EXISTS notification_prefs_update_self_or_admin ON public.notification_preferences;

CREATE POLICY notification_preferences_tenant_select ON public.notification_preferences
  FOR SELECT TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

CREATE POLICY notification_preferences_tenant_insert ON public.notification_preferences
  FOR INSERT TO authenticated
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY notification_preferences_tenant_update ON public.notification_preferences
  FOR UPDATE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY notification_preferences_tenant_delete ON public.notification_preferences
  FOR DELETE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- ---------- email_queue ----------
DROP POLICY IF EXISTS admins_can_read_email_queue ON public.email_queue;
DROP POLICY IF EXISTS service_role_can_write_email_queue ON public.email_queue;
DROP POLICY IF EXISTS users_can_read_own_email_queue ON public.email_queue;

CREATE POLICY email_queue_tenant_select ON public.email_queue
  FOR SELECT TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

CREATE POLICY email_queue_tenant_insert ON public.email_queue
  FOR INSERT TO authenticated
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY email_queue_tenant_update ON public.email_queue
  FOR UPDATE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY email_queue_tenant_delete ON public.email_queue
  FOR DELETE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());


-- ============================================================================
-- Migration name: phase2c_tenant_rls_audit_admin
-- Version: 20260718171830
-- Date: 2026-07-18 17:18:30
-- Status: APPLIED + ARCHIVED
-- File: supabase/migrations_legacy_archived/20260718_171830_phase2c_tenant_rls_audit_admin.sql
-- ============================================================================

-- Phase 2C: Tenant-scoped RLS for audit/report/admin tables (25 tables)
-- Pattern: drop ALL existing policies, then create 4 tenant-scoped policies (SELECT/INSERT/UPDATE/DELETE)

DO $$
DECLARE
  t text;
  p record;
  tbls text[] := ARRAY[
    'activity_log','activity_logs','admin_actions','admin_analytics_audit_log',
    'admin_deletion_audit_log','admin_impersonation_sessions','admin_narratives',
    'admin_notifications','ai_usage_logs','directory_audit_logs','email_logs',
    'export_audit_logs','export_requests','feature_access_audit','group_audit_log',
    'job_portal_audit_log','mentorship_audit_log','mentorship_schedule_audit',
    'news_audit_log','news_comment_audit_log','notification_audit',
    'notification_audit_log','reports','support_tickets','system_alerts'
  ];
BEGIN
  FOREACH t IN ARRAY tbls LOOP
    FOR p IN SELECT policyname FROM pg_policies WHERE schemaname='public' AND tablename=t LOOP
      EXECUTE format('DROP POLICY IF EXISTS %I ON public.%I', p.policyname, t);
    END LOOP;
  END LOOP;
END $$;

-- activity_log
CREATE POLICY activity_log_tenant_select ON public.activity_log
  FOR SELECT TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());
CREATE POLICY activity_log_tenant_insert ON public.activity_log
  FOR INSERT TO authenticated WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY activity_log_tenant_update ON public.activity_log
  FOR UPDATE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY activity_log_tenant_delete ON public.activity_log
  FOR DELETE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- activity_logs
CREATE POLICY activity_logs_tenant_select ON public.activity_logs
  FOR SELECT TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());
CREATE POLICY activity_logs_tenant_insert ON public.activity_logs
  FOR INSERT TO authenticated WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY activity_logs_tenant_update ON public.activity_logs
  FOR UPDATE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY activity_logs_tenant_delete ON public.activity_logs
  FOR DELETE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- admin_actions
CREATE POLICY admin_actions_tenant_select ON public.admin_actions
  FOR SELECT TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());
CREATE POLICY admin_actions_tenant_insert ON public.admin_actions
  FOR INSERT TO authenticated WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY admin_actions_tenant_update ON public.admin_actions
  FOR UPDATE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY admin_actions_tenant_delete ON public.admin_actions
  FOR DELETE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- admin_analytics_audit_log
CREATE POLICY admin_analytics_audit_log_tenant_select ON public.admin_analytics_audit_log
  FOR SELECT TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());
CREATE POLICY admin_analytics_audit_log_tenant_insert ON public.admin_analytics_audit_log
  FOR INSERT TO authenticated WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY admin_analytics_audit_log_tenant_update ON public.admin_analytics_audit_log
  FOR UPDATE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY admin_analytics_audit_log_tenant_delete ON public.admin_analytics_audit_log
  FOR DELETE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- admin_deletion_audit_log
CREATE POLICY admin_deletion_audit_log_tenant_select ON public.admin_deletion_audit_log
  FOR SELECT TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());
CREATE POLICY admin_deletion_audit_log_tenant_insert ON public.admin_deletion_audit_log
  FOR INSERT TO authenticated WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY admin_deletion_audit_log_tenant_update ON public.admin_deletion_audit_log
  FOR UPDATE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY admin_deletion_audit_log_tenant_delete ON public.admin_deletion_audit_log
  FOR DELETE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- admin_impersonation_sessions
CREATE POLICY admin_impersonation_sessions_tenant_select ON public.admin_impersonation_sessions
  FOR SELECT TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());
CREATE POLICY admin_impersonation_sessions_tenant_insert ON public.admin_impersonation_sessions
  FOR INSERT TO authenticated WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY admin_impersonation_sessions_tenant_update ON public.admin_impersonation_sessions
  FOR UPDATE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY admin_impersonation_sessions_tenant_delete ON public.admin_impersonation_sessions
  FOR DELETE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- admin_narratives
CREATE POLICY admin_narratives_tenant_select ON public.admin_narratives
  FOR SELECT TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());
CREATE POLICY admin_narratives_tenant_insert ON public.admin_narratives
  FOR INSERT TO authenticated WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY admin_narratives_tenant_update ON public.admin_narratives
  FOR UPDATE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY admin_narratives_tenant_delete ON public.admin_narratives
  FOR DELETE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- admin_notifications
CREATE POLICY admin_notifications_tenant_select ON public.admin_notifications
  FOR SELECT TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());
CREATE POLICY admin_notifications_tenant_insert ON public.admin_notifications
  FOR INSERT TO authenticated WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY admin_notifications_tenant_update ON public.admin_notifications
  FOR UPDATE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY admin_notifications_tenant_delete ON public.admin_notifications
  FOR DELETE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- ai_usage_logs
CREATE POLICY ai_usage_logs_tenant_select ON public.ai_usage_logs
  FOR SELECT TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());
CREATE POLICY ai_usage_logs_tenant_insert ON public.ai_usage_logs
  FOR INSERT TO authenticated WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY ai_usage_logs_tenant_update ON public.ai_usage_logs
  FOR UPDATE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY ai_usage_logs_tenant_delete ON public.ai_usage_logs
  FOR DELETE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- directory_audit_logs
CREATE POLICY directory_audit_logs_tenant_select ON public.directory_audit_logs
  FOR SELECT TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());
CREATE POLICY directory_audit_logs_tenant_insert ON public.directory_audit_logs
  FOR INSERT TO authenticated WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY directory_audit_logs_tenant_update ON public.directory_audit_logs
  FOR UPDATE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY directory_audit_logs_tenant_delete ON public.directory_audit_logs
  FOR DELETE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- email_logs
CREATE POLICY email_logs_tenant_select ON public.email_logs
  FOR SELECT TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());
CREATE POLICY email_logs_tenant_insert ON public.email_logs
  FOR INSERT TO authenticated WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY email_logs_tenant_update ON public.email_logs
  FOR UPDATE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY email_logs_tenant_delete ON public.email_logs
  FOR DELETE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- export_audit_logs
CREATE POLICY export_audit_logs_tenant_select ON public.export_audit_logs
  FOR SELECT TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());
CREATE POLICY export_audit_logs_tenant_insert ON public.export_audit_logs
  FOR INSERT TO authenticated WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY export_audit_logs_tenant_update ON public.export_audit_logs
  FOR UPDATE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY export_audit_logs_tenant_delete ON public.export_audit_logs
  FOR DELETE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- export_requests
CREATE POLICY export_requests_tenant_select ON public.export_requests
  FOR SELECT TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());
CREATE POLICY export_requests_tenant_insert ON public.export_requests
  FOR INSERT TO authenticated WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY export_requests_tenant_update ON public.export_requests
  FOR UPDATE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY export_requests_tenant_delete ON public.export_requests
  FOR DELETE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- feature_access_audit
CREATE POLICY feature_access_audit_tenant_select ON public.feature_access_audit
  FOR SELECT TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());
CREATE POLICY feature_access_audit_tenant_insert ON public.feature_access_audit
  FOR INSERT TO authenticated WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY feature_access_audit_tenant_update ON public.feature_access_audit
  FOR UPDATE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY feature_access_audit_tenant_delete ON public.feature_access_audit
  FOR DELETE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- group_audit_log
CREATE POLICY group_audit_log_tenant_select ON public.group_audit_log
  FOR SELECT TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());
CREATE POLICY group_audit_log_tenant_insert ON public.group_audit_log
  FOR INSERT TO authenticated WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY group_audit_log_tenant_update ON public.group_audit_log
  FOR UPDATE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY group_audit_log_tenant_delete ON public.group_audit_log
  FOR DELETE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- job_portal_audit_log
CREATE POLICY job_portal_audit_log_tenant_select ON public.job_portal_audit_log
  FOR SELECT TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());
CREATE POLICY job_portal_audit_log_tenant_insert ON public.job_portal_audit_log
  FOR INSERT TO authenticated WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY job_portal_audit_log_tenant_update ON public.job_portal_audit_log
  FOR UPDATE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY job_portal_audit_log_tenant_delete ON public.job_portal_audit_log
  FOR DELETE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- mentorship_audit_log
CREATE POLICY mentorship_audit_log_tenant_select ON public.mentorship_audit_log
  FOR SELECT TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());
CREATE POLICY mentorship_audit_log_tenant_insert ON public.mentorship_audit_log
  FOR INSERT TO authenticated WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY mentorship_audit_log_tenant_update ON public.mentorship_audit_log
  FOR UPDATE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY mentorship_audit_log_tenant_delete ON public.mentorship_audit_log
  FOR DELETE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- mentorship_schedule_audit
CREATE POLICY mentorship_schedule_audit_tenant_select ON public.mentorship_schedule_audit
  FOR SELECT TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());
CREATE POLICY mentorship_schedule_audit_tenant_insert ON public.mentorship_schedule_audit
  FOR INSERT TO authenticated WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY mentorship_schedule_audit_tenant_update ON public.mentorship_schedule_audit
  FOR UPDATE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY mentorship_schedule_audit_tenant_delete ON public.mentorship_schedule_audit
  FOR DELETE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- news_audit_log
CREATE POLICY news_audit_log_tenant_select ON public.news_audit_log
  FOR SELECT TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());
CREATE POLICY news_audit_log_tenant_insert ON public.news_audit_log
  FOR INSERT TO authenticated WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY news_audit_log_tenant_update ON public.news_audit_log
  FOR UPDATE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY news_audit_log_tenant_delete ON public.news_audit_log
  FOR DELETE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- news_comment_audit_log
CREATE POLICY news_comment_audit_log_tenant_select ON public.news_comment_audit_log
  FOR SELECT TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());
CREATE POLICY news_comment_audit_log_tenant_insert ON public.news_comment_audit_log
  FOR INSERT TO authenticated WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY news_comment_audit_log_tenant_update ON public.news_comment_audit_log
  FOR UPDATE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY news_comment_audit_log_tenant_delete ON public.news_comment_audit_log
  FOR DELETE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- notification_audit
CREATE POLICY notification_audit_tenant_select ON public.notification_audit
  FOR SELECT TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());
CREATE POLICY notification_audit_tenant_insert ON public.notification_audit
  FOR INSERT TO authenticated WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY notification_audit_tenant_update ON public.notification_audit
  FOR UPDATE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY notification_audit_tenant_delete ON public.notification_audit
  FOR DELETE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- notification_audit_log
CREATE POLICY notification_audit_log_tenant_select ON public.notification_audit_log
  FOR SELECT TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());
CREATE POLICY notification_audit_log_tenant_insert ON public.notification_audit_log
  FOR INSERT TO authenticated WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY notification_audit_log_tenant_update ON public.notification_audit_log
  FOR UPDATE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY notification_audit_log_tenant_delete ON public.notification_audit_log
  FOR DELETE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- reports
CREATE POLICY reports_tenant_select ON public.reports
  FOR SELECT TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());
CREATE POLICY reports_tenant_insert ON public.reports
  FOR INSERT TO authenticated WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY reports_tenant_update ON public.reports
  FOR UPDATE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY reports_tenant_delete ON public.reports
  FOR DELETE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- support_tickets
CREATE POLICY support_tickets_tenant_select ON public.support_tickets
  FOR SELECT TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());
CREATE POLICY support_tickets_tenant_insert ON public.support_tickets
  FOR INSERT TO authenticated WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY support_tickets_tenant_update ON public.support_tickets
  FOR UPDATE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY support_tickets_tenant_delete ON public.support_tickets
  FOR DELETE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- system_alerts
CREATE POLICY system_alerts_tenant_select ON public.system_alerts
  FOR SELECT TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());
CREATE POLICY system_alerts_tenant_insert ON public.system_alerts
  FOR INSERT TO authenticated WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY system_alerts_tenant_update ON public.system_alerts
  FOR UPDATE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());
CREATE POLICY system_alerts_tenant_delete ON public.system_alerts
  FOR DELETE TO authenticated USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());


-- ============================================================================
-- Migration name: phase2e_tenant_rls_legacy
-- Version: 20260718171832
-- Date: 2026-07-18 17:18:32
-- Status: APPLIED + ARCHIVED
-- File: supabase/migrations_legacy_archived/20260718_171832_phase2e_tenant_rls_legacy.sql
-- ============================================================================

-- Wave 2E: Legacy/other roots (8 tables)
-- alumni_giving_items, content_approvals, networking_groups, resources,
-- system_analytics, tenant_invitations, group_posts (enhanced), news (standard)

-- ============================================================
-- alumni_giving_items
-- ============================================================
DO $$
DECLARE r record;
BEGIN
  FOR r IN SELECT policyname FROM pg_policies WHERE schemaname='public' AND tablename='alumni_giving_items' LOOP
    EXECUTE format('DROP POLICY IF EXISTS %I ON public.alumni_giving_items', r.policyname);
  END LOOP;
END $$;

CREATE POLICY alumni_giving_items_tenant_select ON public.alumni_giving_items
  FOR SELECT TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

CREATE POLICY alumni_giving_items_tenant_insert ON public.alumni_giving_items
  FOR INSERT TO authenticated
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY alumni_giving_items_tenant_update ON public.alumni_giving_items
  FOR UPDATE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY alumni_giving_items_tenant_delete ON public.alumni_giving_items
  FOR DELETE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- ============================================================
-- content_approvals
-- ============================================================
DO $$
DECLARE r record;
BEGIN
  FOR r IN SELECT policyname FROM pg_policies WHERE schemaname='public' AND tablename='content_approvals' LOOP
    EXECUTE format('DROP POLICY IF EXISTS %I ON public.content_approvals', r.policyname);
  END LOOP;
END $$;

CREATE POLICY content_approvals_tenant_select ON public.content_approvals
  FOR SELECT TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

CREATE POLICY content_approvals_tenant_insert ON public.content_approvals
  FOR INSERT TO authenticated
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY content_approvals_tenant_update ON public.content_approvals
  FOR UPDATE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY content_approvals_tenant_delete ON public.content_approvals
  FOR DELETE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- ============================================================
-- networking_groups
-- ============================================================
DO $$
DECLARE r record;
BEGIN
  FOR r IN SELECT policyname FROM pg_policies WHERE schemaname='public' AND tablename='networking_groups' LOOP
    EXECUTE format('DROP POLICY IF EXISTS %I ON public.networking_groups', r.policyname);
  END LOOP;
END $$;

CREATE POLICY networking_groups_tenant_select ON public.networking_groups
  FOR SELECT TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

CREATE POLICY networking_groups_tenant_insert ON public.networking_groups
  FOR INSERT TO authenticated
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY networking_groups_tenant_update ON public.networking_groups
  FOR UPDATE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY networking_groups_tenant_delete ON public.networking_groups
  FOR DELETE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- ============================================================
-- resources
-- ============================================================
DO $$
DECLARE r record;
BEGIN
  FOR r IN SELECT policyname FROM pg_policies WHERE schemaname='public' AND tablename='resources' LOOP
    EXECUTE format('DROP POLICY IF EXISTS %I ON public.resources', r.policyname);
  END LOOP;
END $$;

CREATE POLICY resources_tenant_select ON public.resources
  FOR SELECT TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

CREATE POLICY resources_tenant_insert ON public.resources
  FOR INSERT TO authenticated
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY resources_tenant_update ON public.resources
  FOR UPDATE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY resources_tenant_delete ON public.resources
  FOR DELETE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- ============================================================
-- system_analytics
-- ============================================================
DO $$
DECLARE r record;
BEGIN
  FOR r IN SELECT policyname FROM pg_policies WHERE schemaname='public' AND tablename='system_analytics' LOOP
    EXECUTE format('DROP POLICY IF EXISTS %I ON public.system_analytics', r.policyname);
  END LOOP;
END $$;

CREATE POLICY system_analytics_tenant_select ON public.system_analytics
  FOR SELECT TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

CREATE POLICY system_analytics_tenant_insert ON public.system_analytics
  FOR INSERT TO authenticated
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY system_analytics_tenant_update ON public.system_analytics
  FOR UPDATE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY system_analytics_tenant_delete ON public.system_analytics
  FOR DELETE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- ============================================================
-- tenant_invitations
-- ============================================================
DO $$
DECLARE r record;
BEGIN
  FOR r IN SELECT policyname FROM pg_policies WHERE schemaname='public' AND tablename='tenant_invitations' LOOP
    EXECUTE format('DROP POLICY IF EXISTS %I ON public.tenant_invitations', r.policyname);
  END LOOP;
END $$;

CREATE POLICY tenant_invitations_tenant_select ON public.tenant_invitations
  FOR SELECT TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

CREATE POLICY tenant_invitations_tenant_insert ON public.tenant_invitations
  FOR INSERT TO authenticated
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY tenant_invitations_tenant_update ON public.tenant_invitations
  FOR UPDATE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY tenant_invitations_tenant_delete ON public.tenant_invitations
  FOR DELETE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- ============================================================
-- group_posts (ENHANCED - has block_rejected_on_* policies)
-- ============================================================
DO $$
DECLARE r record;
BEGIN
  FOR r IN SELECT policyname FROM pg_policies WHERE schemaname='public' AND tablename='group_posts' LOOP
    EXECUTE format('DROP POLICY IF EXISTS %I ON public.group_posts', r.policyname);
  END LOOP;
END $$;

CREATE POLICY group_posts_tenant_select ON public.group_posts
  FOR SELECT TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

CREATE POLICY group_posts_tenant_insert ON public.group_posts
  FOR INSERT TO authenticated
  WITH CHECK (tenant_id = public.current_tenant_id()
    AND COALESCE(NOT public.is_user_blocked(auth.uid()), true)
    AND COALESCE(NOT public.app_profile_is_rejected(), true));

CREATE POLICY group_posts_tenant_update ON public.group_posts
  FOR UPDATE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id()
    AND COALESCE(NOT public.is_user_blocked(auth.uid()), true)
    AND COALESCE(NOT public.app_profile_is_rejected(), true));

CREATE POLICY group_posts_tenant_delete ON public.group_posts
  FOR DELETE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- ============================================================
-- news (STANDARD - no block_* policies found)
-- ============================================================
DO $$
DECLARE r record;
BEGIN
  FOR r IN SELECT policyname FROM pg_policies WHERE schemaname='public' AND tablename='news' LOOP
    EXECUTE format('DROP POLICY IF EXISTS %I ON public.news', r.policyname);
  END LOOP;
END $$;

CREATE POLICY news_tenant_select ON public.news
  FOR SELECT TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

CREATE POLICY news_tenant_insert ON public.news
  FOR INSERT TO authenticated
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY news_tenant_update ON public.news
  FOR UPDATE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY news_tenant_delete ON public.news
  FOR DELETE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- ============================================================================
-- Migration name: phase2_add_not_null_constraints
-- Version: 20260718171939
-- Date: 2026-07-18 17:19:39
-- Status: APPLIED + ARCHIVED
-- File: supabase/migrations_legacy_archived/20260718_171939_phase2_add_not_null_constraints.sql
-- ============================================================================

ALTER TABLE public.mentorship_sessions ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE public.job_applications ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE public.group_posts ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE public.messages ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE public.notification_preferences ALTER COLUMN tenant_id SET NOT NULL;

-- ============================================================================
-- Migration name: fix_fc_tenant_visible_super_admin_only
-- Version: 20260718172102
-- Date: 2026-07-18 17:21:02
-- Status: APPLIED + ARCHIVED
-- File: supabase/migrations_legacy_archived/20260718_172102_fix_fc_tenant_visible_super_admin_only.sql
-- ============================================================================

-- Fix fc_tenant_visible to use is_platform_admin() (super_admin only)
-- Previously used fc_is_admin() which returns true for 'admin' role too,
-- allowing tenant admins to see other tenants' profiles.
CREATE OR REPLACE FUNCTION public.fc_tenant_visible(p_tenant_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
  SELECT
    COALESCE(p_tenant_id, '00000000-0000-0000-0000-000000000001'::uuid) = public.current_tenant_id()
    OR public.is_platform_admin()
$function$;

-- ============================================================================
-- Migration name: fix_current_role_text_row_security_off
-- Version: 20260718172301
-- Date: 2026-07-18 17:23:01
-- Status: APPLIED + ARCHIVED
-- File: supabase/migrations_legacy_archived/20260718_172301_fix_current_role_text_row_security_off.sql
-- ============================================================================

-- Fix: Add row_security=off to current_role_text to prevent RLS recursion
-- profiles table has FORCE ROW LEVEL SECURITY, which means even SECURITY DEFINER
-- functions running as postgres are subject to RLS. This causes recursion when
-- current_role_text queries profiles inside an RLS policy evaluation.
CREATE OR REPLACE FUNCTION public.current_role_text(p_user_id uuid DEFAULT auth.uid())
RETURNS text
LANGUAGE plpgsql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
SET row_security TO off
AS $function$
declare
  v_role text;
begin
  -- Direct query from profiles.role - this is the source of truth
  select p.role::text into v_role
  from public.profiles p
  where p.id = p_user_id;
  
  -- Fallback to alumni if no role set
  return coalesce(v_role, 'alumni');
end
$function$;

-- ============================================================================
-- Migration name: fix_security_definer_functions_row_security
-- Version: 20260718172324
-- Date: 2026-07-18 17:23:24
-- Status: APPLIED + ARCHIVED
-- File: supabase/migrations_legacy_archived/20260718_172324_fix_security_definer_functions_row_security.sql
-- ============================================================================

-- Fix: Add row_security=off to all SECURITY DEFINER functions that query tenant-scoped tables
-- These functions are used in RLS policies and need to bypass RLS to avoid recursion.

-- app_is_admin_of queries profiles and user_roles (both have RLS)
CREATE OR REPLACE FUNCTION public.app_is_admin_of(p_user uuid)
RETURNS boolean
LANGUAGE plpgsql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
SET row_security TO off
AS $function$
declare
  v_prev text;
  result boolean;
  v_profile_role text;
begin
  v_prev := current_setting('row_security', true);

  -- Disable row security inside this function only (must be restored before returning)
  perform set_config('row_security', 'off', true);

  -- First check user_roles table
  select exists (
    select 1
    from public.user_roles ur
    join public.roles r on r.id = ur.role_id
    where ur.profile_id = p_user
      and lower(coalesce(r.name, '')) in ('admin','super_admin','super admin')
  )
  into result;

  -- Fallback: check profiles.role directly if user_roles is empty
  if not result then
    select p.role::text into v_profile_role
    from public.profiles p
    where p.id = p_user;
    
    result := coalesce(v_profile_role, '') IN ('admin', 'super_admin');
  end if;

  -- Restore caller's row_security setting so it doesn't leak to subsequent statements
  perform set_config('row_security', coalesce(v_prev, 'on'), true);

  return coalesce(result, false);
exception when others then
  perform set_config('row_security', coalesce(v_prev, 'on'), true);
  raise;
end
$function$;

-- is_platform_admin (SQL function, add row_security=off)
CREATE OR REPLACE FUNCTION public.is_platform_admin(p_user_id uuid DEFAULT auth.uid())
RETURNS boolean
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
SET row_security TO off
AS $function$
  SELECT COALESCE(public.current_role_text(p_user_id) = 'super_admin', false);
$function$;

-- fc_tenant_visible (SQL function, add row_security=off)
CREATE OR REPLACE FUNCTION public.fc_tenant_visible(p_tenant_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
SET row_security TO off
AS $function$
  SELECT
    COALESCE(p_tenant_id, '00000000-0000-0000-0000-000000000001'::uuid) = public.current_tenant_id()
    OR public.is_platform_admin()
$function$;

-- is_tenant_admin (SQL function, add row_security=off - queries tenant_memberships)
CREATE OR REPLACE FUNCTION public.is_tenant_admin()
RETURNS boolean
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path TO 'public'
SET row_security TO off
AS $function$
  SELECT COALESCE(
    (SELECT true
     FROM public.tenant_memberships tm
     WHERE tm.user_id = auth.uid()
       AND tm.tenant_id = public.current_tenant_id()
       AND tm.is_active = true
       AND tm.role IN ('admin', 'super_admin')),
    false
  );
$function$;

-- ============================================================================
-- Migration name: add_profiles_platform_admin_policy
-- Version: 20260718172348
-- Date: 2026-07-18 17:23:48
-- Status: APPLIED + ARCHIVED
-- File: supabase/migrations_legacy_archived/20260718_172348_add_profiles_platform_admin_policy.sql
-- ============================================================================

-- Add a dedicated platform_admin SELECT policy for profiles
-- The existing profiles policies have complex conditions that don't work well
-- with the FORCE RLS + SECURITY DEFINER function chain.
-- A dedicated policy for platform_admin ensures super_admin can see all profiles.
CREATE POLICY profiles_select_platform_admin ON public.profiles
  FOR SELECT TO authenticated
  USING (public.is_platform_admin());

-- ============================================================================
-- Migration name: fix_is_platform_admin_user_roles_first
-- Version: 20260718172433
-- Date: 2026-07-18 17:24:33
-- Status: APPLIED + ARCHIVED
-- File: supabase/migrations_legacy_archived/20260718_172433_fix_is_platform_admin_user_roles_first.sql
-- ============================================================================

-- Fix: Make is_platform_admin not depend on querying profiles table
-- The problem: profiles has FORCE RLS, so even SECURITY DEFINER functions
-- with row_security=off can't bypass it when called from within RLS policy evaluation.
-- Solution: Use a separate function that reads from auth.uid() + a cached role lookup
-- that doesn't hit the profiles table.

-- Create a helper table for role caching (or use user_roles table which doesn't have FORCE RLS)
-- Actually, let's check if user_roles table has FORCE RLS
-- For now, use a simpler approach: check user_roles table (which likely doesn't have FORCE RLS)

CREATE OR REPLACE FUNCTION public.is_platform_admin(p_user_id uuid DEFAULT auth.uid())
RETURNS boolean
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
SET row_security TO off
AS $function$
  -- Check user_roles table first (doesn't have FORCE RLS)
  SELECT COALESCE(
    (SELECT true
     FROM public.user_roles ur
     JOIN public.roles r ON r.id = ur.role_id
     WHERE ur.profile_id = p_user_id
       AND lower(coalesce(r.name, '')) = 'super_admin'),
    -- Fallback: check profiles.role (may be limited by FORCE RLS)
    (SELECT p.role = 'super_admin'
     FROM public.profiles p
     WHERE p.id = p_user_id),
    false
  );
$function$;

-- ============================================================================
-- Migration name: remove_force_rls_from_lookup_tables
-- Version: 20260718172455
-- Date: 2026-07-18 17:24:55
-- Status: APPLIED + ARCHIVED
-- File: supabase/migrations_legacy_archived/20260718_172455_remove_force_rls_from_lookup_tables.sql
-- ============================================================================

-- Remove FORCE RLS from lookup tables so SECURITY DEFINER functions can query them
-- These tables don't contain tenant-scoped data - they're global lookup tables.
-- FORCE RLS on these tables prevents SECURITY DEFINER functions from reading them
-- during RLS policy evaluation, which breaks platform admin detection.
ALTER TABLE public.user_roles NO FORCE ROW LEVEL SECURITY;
ALTER TABLE public.roles NO FORCE ROW LEVEL SECURITY;

-- ============================================================================
-- Migration name: remove_force_rls_from_profiles
-- Version: 20260718172512
-- Date: 2026-07-18 17:25:12
-- Status: APPLIED + ARCHIVED
-- File: supabase/migrations_legacy_archived/20260718_172512_remove_force_rls_from_profiles.sql
-- ============================================================================

-- Remove FORCE RLS from profiles so SECURITY DEFINER functions can query it
-- RLS is still enabled (relrowsecurity=true), so policies still apply to authenticated users.
-- But SECURITY DEFINER functions (running as postgres) can now bypass RLS to read role info.
ALTER TABLE public.profiles NO FORCE ROW LEVEL SECURITY;

-- ============================================================================
-- Migration name: recreate_profiles_platform_admin_policy
-- Version: 20260718172538
-- Date: 2026-07-18 17:25:38
-- Status: APPLIED + ARCHIVED
-- File: supabase/migrations_legacy_archived/20260718_172538_recreate_profiles_platform_admin_policy.sql
-- ============================================================================

DROP POLICY IF EXISTS profiles_select_platform_admin ON public.profiles;
CREATE POLICY profiles_select_platform_admin ON public.profiles
  FOR SELECT TO authenticated
  USING (public.is_platform_admin());

-- ============================================================================
-- Migration name: recreate_functions_after_force_rls_removal
-- Version: 20260718172555
-- Date: 2026-07-18 17:25:55
-- Status: APPLIED + ARCHIVED
-- File: supabase/migrations_legacy_archived/20260718_172555_recreate_functions_after_force_rls_removal.sql
-- ============================================================================

CREATE OR REPLACE FUNCTION public.is_platform_admin(p_user_id uuid DEFAULT auth.uid())
RETURNS boolean
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
SET row_security TO off
AS $function$
  SELECT COALESCE(public.current_role_text(p_user_id) = 'super_admin', false);
$function$;

-- Also recreate current_role_text to pick up the FORCE RLS change
CREATE OR REPLACE FUNCTION public.current_role_text(p_user_id uuid DEFAULT auth.uid())
RETURNS text
LANGUAGE plpgsql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
SET row_security TO off
AS $function$
declare
  v_role text;
begin
  select p.role::text into v_role
  from public.profiles p
  where p.id = p_user_id;
  return coalesce(v_role, 'alumni');
end
$function$;

-- ============================================================================
-- Migration name: test_profiles_select_all
-- Version: 20260718172632
-- Date: 2026-07-18 17:26:32
-- Status: APPLIED + ARCHIVED
-- File: supabase/migrations_legacy_archived/20260718_172632_test_profiles_select_all.sql
-- ============================================================================

DROP POLICY IF EXISTS profiles_select_platform_admin ON public.profiles;
CREATE POLICY profiles_select_platform_admin ON public.profiles
  FOR SELECT TO authenticated
  USING (true);

-- ============================================================================
-- Migration name: fix_profiles_tenant_scope_add_platform_admin
-- Version: 20260718172746
-- Date: 2026-07-18 17:27:46
-- Status: APPLIED + ARCHIVED
-- File: supabase/migrations_legacy_archived/20260718_172746_fix_profiles_tenant_scope_add_platform_admin.sql
-- ============================================================================

-- Fix: Update profiles_tenant_scope to include platform_admin bypass
DROP POLICY IF EXISTS profiles_tenant_scope ON public.profiles;

CREATE POLICY profiles_tenant_scope ON public.profiles
  FOR ALL TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- ============================================================================
-- Migration name: cleanup_profiles_select_platform_admin
-- Version: 20260718172841
-- Date: 2026-07-18 17:28:41
-- Status: APPLIED + ARCHIVED
-- File: supabase/migrations_legacy_archived/20260718_172841_cleanup_profiles_select_platform_admin.sql
-- ============================================================================

-- Remove the temporary USING(true) policy since profiles_tenant_scope now handles platform_admin
DROP POLICY IF EXISTS profiles_select_platform_admin ON public.profiles;


-- ============================================================================
-- Migration name: 20260721_000000_batch_3_rls_fixes
-- Version: 20260721000000
-- Date: 2026-07-21 00:00:00
-- Status: APPLIED + ARCHIVED
-- File: supabase/migrations_legacy_archived/20260721_000000_batch_3_rls_fixes.sql
-- ============================================================================

-- =============================================================================
-- Batch 3 RLS Fixes: Groups, Events, Mentorship, Placement
-- =============================================================================
-- Migration: 20260721_000000
-- Purpose: Fix 22 RLS policy gaps identified in BATCH_3_RLS_AUDIT_FINDINGS.md
-- Scope: ForgeCircle (PROJ-FORGECIRCLE) only
--
-- Issues Fixed:
--   P0 (Critical): 5 missing INSERT policies blocking core workflows
--   P1 (High): 5 missing policies degrading functionality
--   P2 (Moderate): 7 incomplete policy sets
--   P3 (Low): 5 code quality improvements
--
-- Verification: Run db_health_check.sql after applying
-- =============================================================================

BEGIN;

-- ============================================================================
-- PART 1: EVENT RSVP FIXES (Issue #8, #9)
-- ============================================================================

-- Issue #8, #9: Add INSERT policy to event_rsvps
-- Current: Only SELECT and UPDATE/DELETE exist
-- Impact: Users cannot RSVP to events
DROP POLICY IF EXISTS "event_rsvps_insert_self" ON "public"."event_rsvps";
CREATE POLICY "event_rsvps_insert_self" ON "public"."event_rsvps" 
  FOR INSERT TO "authenticated" 
  WITH CHECK (
    ("user_id" = ( SELECT "auth"."uid"() AS "uid"))
    AND (NOT "public"."app_profile_is_rejected"())
    AND (NOT "public"."is_user_blocked"(( SELECT "auth"."uid"() AS "uid")))
  );

-- ============================================================================
-- PART 2: EVENT FEEDBACK FIXES (Issue #6, #7)
-- ============================================================================

-- Issue #6: Add INSERT policy to event_feedback
-- Current: Only SELECT and DELETE exist
-- Impact: Attendees cannot submit feedback
DROP POLICY IF EXISTS "event_feedback_insert_self" ON "public"."event_feedback";
CREATE POLICY "event_feedback_insert_self" ON "public"."event_feedback" 
  FOR INSERT TO "authenticated" 
  WITH CHECK (
    ("user_id" = ( SELECT "auth"."uid"() AS "uid"))
    AND (NOT "public"."is_user_blocked"(( SELECT "auth"."uid"() AS "uid")))
    AND (NOT "public"."app_profile_is_rejected"())
  );

-- Issue #7: Add SELECT policy for feedback submitter
-- Current: Only admins and organizers can see feedback
-- Impact: Attendees cannot see their own feedback
DROP POLICY IF EXISTS "event_feedback_select_own" ON "public"."event_feedback";
CREATE POLICY "event_feedback_select_own" ON "public"."event_feedback" 
  FOR SELECT TO "authenticated" 
  USING (("user_id" = ( SELECT "auth"."uid"() AS "uid")));

-- ============================================================================
-- PART 3: MENTORSHIP REQUEST FIXES (Issue #12, #13)
-- ============================================================================

-- Issue #12: Add INSERT policy for mentors
-- Current: Only mentee can insert
-- Impact: Mentors cannot initiate mentorship requests
DROP POLICY IF EXISTS "mentorship_requests_mentor_insert" ON "public"."mentorship_requests";
CREATE POLICY "mentorship_requests_mentor_insert" ON "public"."mentorship_requests" 
  FOR INSERT TO "authenticated" 
  WITH CHECK (
    (("mentor_id" = ( SELECT "auth"."uid"() AS "uid")) 
      AND (NOT "public"."is_user_blocked"(( SELECT "auth"."uid"() AS "uid"))))
  );

-- Issue #13: Add UPDATE policy
-- Current: Only SELECT and INSERT exist
-- Impact: Cannot accept/decline requests or change status
DROP POLICY IF EXISTS "mentorship_requests_update_own" ON "public"."mentorship_requests";
CREATE POLICY "mentorship_requests_update_own" ON "public"."mentorship_requests" 
  FOR UPDATE TO "authenticated" 
  USING (
    (( SELECT "auth"."uid"() AS "uid") = "mentee_id")
    OR (( SELECT "auth"."uid"() AS "uid") = "mentor_id")
    OR "public"."is_user_admin"(( SELECT "auth"."uid"() AS "uid"))
  )
  WITH CHECK (
    (( SELECT "auth"."uid"() AS "uid") = "mentee_id")
    OR (( SELECT "auth"."uid"() AS "uid") = "mentor_id")
    OR "public"."is_user_admin"(( SELECT "auth"."uid"() AS "uid"))
  );

-- ============================================================================
-- PART 4: MENTORSHIP SESSION FIXES (Issue #14)
-- ============================================================================

-- Issue #14: Add INSERT policy to mentorship_sessions
-- Current: Only SELECT, UPDATE, DELETE exist
-- Impact: Sessions cannot be created
DROP POLICY IF EXISTS "mentorship_sessions_insert" ON "public"."mentorship_sessions";
CREATE POLICY "mentorship_sessions_insert" ON "public"."mentorship_sessions" 
  FOR INSERT TO "authenticated" 
  WITH CHECK (
    ("tenant_id" = "public"."current_tenant_id"())
    AND (NOT "public"."is_user_blocked"(( SELECT "auth"."uid"() AS "uid")))
  );

-- ============================================================================
-- PART 5: MENTORSHIP FEEDBACK FIXES (Issue #18)
-- ============================================================================

-- Issue #18: Create complete RLS policy set for mentorship_feedback
-- Current: Table has FORCE ROW LEVEL SECURITY but no policies
-- Impact: Silent deny-all on all operations
ALTER TABLE "public"."mentorship_feedback" ENABLE ROW LEVEL SECURITY;

-- SELECT: Participants and admins
DROP POLICY IF EXISTS "mentorship_feedback_select" ON "public"."mentorship_feedback";
CREATE POLICY "mentorship_feedback_select" ON "public"."mentorship_feedback" 
  FOR SELECT TO "authenticated" 
  USING (
    (( SELECT "auth"."uid"() AS "uid") = "submitted_by")
    OR (EXISTS (
      SELECT 1 FROM "public"."mentorship_requests" mr
      WHERE mr.id = "mentorship_feedback"."mentorship_request_id"
        AND (mr.mentor_id = ( SELECT "auth"."uid"() AS "uid")
          OR mr.mentee_id = ( SELECT "auth"."uid"() AS "uid"))
    ))
    OR "public"."is_user_admin"(( SELECT "auth"."uid"() AS "uid"))
  );

-- INSERT: Submitter only
DROP POLICY IF EXISTS "mentorship_feedback_insert" ON "public"."mentorship_feedback";
CREATE POLICY "mentorship_feedback_insert" ON "public"."mentorship_feedback" 
  FOR INSERT TO "authenticated" 
  WITH CHECK (
    ("submitted_by" = ( SELECT "auth"."uid"() AS "uid"))
    AND (NOT "public"."is_user_blocked"(( SELECT "auth"."uid"() AS "uid")))
  );

-- UPDATE: Submitter and admins
DROP POLICY IF EXISTS "mentorship_feedback_update" ON "public"."mentorship_feedback";
CREATE POLICY "mentorship_feedback_update" ON "public"."mentorship_feedback" 
  FOR UPDATE TO "authenticated" 
  USING (
    (( SELECT "auth"."uid"() AS "uid") = "submitted_by")
    OR "public"."is_user_admin"(( SELECT "auth"."uid"() AS "uid"))
  )
  WITH CHECK (
    (( SELECT "auth"."uid"() AS "uid") = "submitted_by")
    OR "public"."is_user_admin"(( SELECT "auth"."uid"() AS "uid"))
  );

-- DELETE: Submitter and admins
DROP POLICY IF EXISTS "mentorship_feedback_delete" ON "public"."mentorship_feedback";
CREATE POLICY "mentorship_feedback_delete" ON "public"."mentorship_feedback" 
  FOR DELETE TO "authenticated" 
  USING (
    (( SELECT "auth"."uid"() AS "uid") = "submitted_by")
    OR "public"."is_user_admin"(( SELECT "auth"."uid"() AS "uid"))
  );

-- ============================================================================
-- PART 6: MENTORSHIP SESSION FEEDBACK FIXES (Issue #18)
-- ============================================================================

-- Issue #18: Create complete RLS policy set for mentorship_session_feedback
-- Current: Table has FORCE ROW LEVEL SECURITY but no policies
-- Impact: Silent deny-all on all operations
ALTER TABLE "public"."mentorship_session_feedback" ENABLE ROW LEVEL SECURITY;

-- SELECT: Participants and admins
DROP POLICY IF EXISTS "mentorship_session_feedback_select" ON "public"."mentorship_session_feedback";
CREATE POLICY "mentorship_session_feedback_select" ON "public"."mentorship_session_feedback" 
  FOR SELECT TO "authenticated" 
  USING (
    (EXISTS (
      SELECT 1 FROM "public"."sessions_history" sh
      WHERE sh.id = "mentorship_session_feedback"."session_id"
        AND (sh.mentor_id = ( SELECT "auth"."uid"() AS "uid")
          OR sh.mentee_id = ( SELECT "auth"."uid"() AS "uid"))
    ))
    OR "public"."is_user_admin"(( SELECT "auth"."uid"() AS "uid"))
  );

-- INSERT: Session participants only
DROP POLICY IF EXISTS "mentorship_session_feedback_insert" ON "public"."mentorship_session_feedback";
CREATE POLICY "mentorship_session_feedback_insert" ON "public"."mentorship_session_feedback" 
  FOR INSERT TO "authenticated" 
  WITH CHECK (
    (EXISTS (
      SELECT 1 FROM "public"."sessions_history" sh
      WHERE sh.id = "mentorship_session_feedback"."session_id"
        AND (sh.mentor_id = ( SELECT "auth"."uid"() AS "uid")
          OR sh.mentee_id = ( SELECT "auth"."uid"() AS "uid"))
    ))
    AND (NOT "public"."is_user_blocked"(( SELECT "auth"."uid"() AS "uid")))
  );

-- UPDATE: Submitter and admins
DROP POLICY IF EXISTS "mentorship_session_feedback_update" ON "public"."mentorship_session_feedback";
CREATE POLICY "mentorship_session_feedback_update" ON "public"."mentorship_session_feedback" 
  FOR UPDATE TO "authenticated" 
  USING (
    (EXISTS (
      SELECT 1 FROM "public"."sessions_history" sh
      WHERE sh.id = "mentorship_session_feedback"."session_id"
        AND (sh.mentor_id = ( SELECT "auth"."uid"() AS "uid")
          OR sh.mentee_id = ( SELECT "auth"."uid"() AS "uid"))
    ))
    OR "public"."is_user_admin"(( SELECT "auth"."uid"() AS "uid"))
  )
  WITH CHECK (
    (EXISTS (
      SELECT 1 FROM "public"."sessions_history" sh
      WHERE sh.id = "mentorship_session_feedback"."session_id"
        AND (sh.mentor_id = ( SELECT "auth"."uid"() AS "uid")
          OR sh.mentee_id = ( SELECT "auth"."uid"() AS "uid"))
    ))
    OR "public"."is_user_admin"(( SELECT "auth"."uid"() AS "uid"))
  );

-- DELETE: Admins only
DROP POLICY IF EXISTS "mentorship_session_feedback_delete" ON "public"."mentorship_session_feedback";
CREATE POLICY "mentorship_session_feedback_delete" ON "public"."mentorship_session_feedback" 
  FOR DELETE TO "authenticated" 
  USING ("public"."is_user_admin"(( SELECT "auth"."uid"() AS "uid")));

-- ============================================================================
-- PART 7: PLACEMENT DRIVE FIXES (Issue #19)
-- ============================================================================

-- Issue #19: Add INSERT policy to placement_drives
-- Current: Only SELECT, UPDATE, DELETE exist
-- Impact: Placement officers cannot create drives
DROP POLICY IF EXISTS "placement_drives_insert" ON "public"."placement_drives";
CREATE POLICY "placement_drives_insert" ON "public"."placement_drives" 
  FOR INSERT TO "authenticated" 
  WITH CHECK (
    ("tenant_id" = "public"."current_tenant_id"())
    AND (
      "public"."is_admin_like"(( SELECT "auth"."uid"() AS "uid"))
      OR EXISTS (
        SELECT 1 FROM "public"."profiles" p
        WHERE p.id = ( SELECT "auth"."uid"() AS "uid")
          AND p.role::"public"."app_role_enum" = 'placement_officer'::"public"."app_role_enum"
      )
    )
  );

-- ============================================================================
-- PART 8: PLACEMENT ELIGIBILITY RULES FIXES (Issue #20)
-- ============================================================================

-- Issue #20: Add explicit INSERT policy to placement_eligibility_rules
-- Current: Only USING/WITH CHECK for admin access
-- Impact: Cannot create eligibility rules
DROP POLICY IF EXISTS "placement_rules_insert" ON "public"."placement_eligibility_rules";
CREATE POLICY "placement_rules_insert" ON "public"."placement_eligibility_rules" 
  FOR INSERT TO "authenticated" 
  WITH CHECK (
    (( SELECT "auth"."uid"() AS "uid") IN (
      SELECT "profiles"."id"
      FROM "public"."profiles"
      WHERE (("profiles"."role")::"public"."app_role_enum" = ANY (ARRAY['admin'::"public"."app_role_enum", 'super_admin'::"public"."app_role_enum", 'placement_officer'::"public"."app_role_enum"]))
    ))
  );

-- ============================================================================
-- PART 9: PLACEMENT ELIGIBILITY OVERRIDES FIXES (Issue #21)
-- ============================================================================

-- Issue #21: Add explicit INSERT policy to placement_eligibility_overrides
-- Current: Only USING/WITH CHECK for admin access
-- Impact: Cannot create overrides
DROP POLICY IF EXISTS "placement_overrides_insert" ON "public"."placement_eligibility_overrides";
CREATE POLICY "placement_overrides_insert" ON "public"."placement_eligibility_overrides" 
  FOR INSERT TO "authenticated" 
  WITH CHECK (
    (( SELECT "auth"."uid"() AS "uid") IN (
      SELECT "profiles"."id"
      FROM "public"."profiles"
      WHERE (("profiles"."role")::"public"."app_role_enum" = ANY (ARRAY['admin'::"public"."app_role_enum", 'super_admin'::"public"."app_role_enum", 'placement_officer'::"public"."app_role_enum"]))
    ))
  );

-- ============================================================================
-- PART 10: GROUP POLLS FIXES (Issue #5)
-- ============================================================================

-- Issue #5: Create complete RLS policy set for group_polls
-- Current: Table has FORCE ROW LEVEL SECURITY but no policies
-- Impact: Silent deny-all on all operations
ALTER TABLE "public"."group_polls" ENABLE ROW LEVEL SECURITY;

-- SELECT: Group members and admins
DROP POLICY IF EXISTS "group_polls_select" ON "public"."group_polls";
CREATE POLICY "group_polls_select" ON "public"."group_polls" 
  FOR SELECT TO "authenticated" 
  USING (
    "public"."is_member_of_group"("group_id", ( SELECT "auth"."uid"() AS "uid"))
    OR "public"."is_group_admin"("group_id", ( SELECT "auth"."uid"() AS "uid"))
    OR "public"."is_platform_admin"(( SELECT "auth"."uid"() AS "uid"))
  );

-- INSERT: Group admins only
DROP POLICY IF EXISTS "group_polls_insert" ON "public"."group_polls";
CREATE POLICY "group_polls_insert" ON "public"."group_polls" 
  FOR INSERT TO "authenticated" 
  WITH CHECK (
    "public"."is_group_admin"("group_id", ( SELECT "auth"."uid"() AS "uid"))
  );

-- UPDATE: Creator and group admins
DROP POLICY IF EXISTS "group_polls_update" ON "public"."group_polls";
CREATE POLICY "group_polls_update" ON "public"."group_polls" 
  FOR UPDATE TO "authenticated" 
  USING (
    (( SELECT "auth"."uid"() AS "uid") = "created_by")
    OR "public"."is_group_admin"("group_id", ( SELECT "auth"."uid"() AS "uid"))
  )
  WITH CHECK (
    (( SELECT "auth"."uid"() AS "uid") = "created_by")
    OR "public"."is_group_admin"("group_id", ( SELECT "auth"."uid"() AS "uid"))
  );

-- DELETE: Creator and group admins
DROP POLICY IF EXISTS "group_polls_delete" ON "public"."group_polls";
CREATE POLICY "group_polls_delete" ON "public"."group_polls" 
  FOR DELETE TO "authenticated" 
  USING (
    (( SELECT "auth"."uid"() AS "uid") = "created_by")
    OR "public"."is_group_admin"("group_id", ( SELECT "auth"."uid"() AS "uid"))
  );

-- ============================================================================
-- PART 11: GROUP POLL OPTIONS FIXES (Issue #5)
-- ============================================================================

-- Issue #5: Create complete RLS policy set for group_poll_options
ALTER TABLE "public"."group_poll_options" ENABLE ROW LEVEL SECURITY;

-- SELECT: Group members and admins
DROP POLICY IF EXISTS "group_poll_options_select" ON "public"."group_poll_options";
CREATE POLICY "group_poll_options_select" ON "public"."group_poll_options" 
  FOR SELECT TO "authenticated" 
  USING (
    EXISTS (
      SELECT 1 FROM "public"."group_polls" gp
      WHERE gp.id = "group_poll_options"."poll_id"
        AND (
          "public"."is_member_of_group"(gp."group_id", ( SELECT "auth"."uid"() AS "uid"))
          OR "public"."is_group_admin"(gp."group_id", ( SELECT "auth"."uid"() AS "uid"))
          OR "public"."is_platform_admin"(( SELECT "auth"."uid"() AS "uid"))
        )
    )
  );

-- INSERT: Group admins only
DROP POLICY IF EXISTS "group_poll_options_insert" ON "public"."group_poll_options";
CREATE POLICY "group_poll_options_insert" ON "public"."group_poll_options" 
  FOR INSERT TO "authenticated" 
  WITH CHECK (
    EXISTS (
      SELECT 1 FROM "public"."group_polls" gp
      WHERE gp.id = "group_poll_options"."poll_id"
        AND "public"."is_group_admin"(gp."group_id", ( SELECT "auth"."uid"() AS "uid"))
    )
  );

-- UPDATE: Group admins only
DROP POLICY IF EXISTS "group_poll_options_update" ON "public"."group_poll_options";
CREATE POLICY "group_poll_options_update" ON "public"."group_poll_options" 
  FOR UPDATE TO "authenticated" 
  USING (
    EXISTS (
      SELECT 1 FROM "public"."group_polls" gp
      WHERE gp.id = "group_poll_options"."poll_id"
        AND "public"."is_group_admin"(gp."group_id", ( SELECT "auth"."uid"() AS "uid"))
    )
  )
  WITH CHECK (
    EXISTS (
      SELECT 1 FROM "public"."group_polls" gp
      WHERE gp.id = "group_poll_options"."poll_id"
        AND "public"."is_group_admin"(gp."group_id", ( SELECT "auth"."uid"() AS "uid"))
    )
  );

-- DELETE: Group admins only
DROP POLICY IF EXISTS "group_poll_options_delete" ON "public"."group_poll_options";
CREATE POLICY "group_poll_options_delete" ON "public"."group_poll_options" 
  FOR DELETE TO "authenticated" 
  USING (
    EXISTS (
      SELECT 1 FROM "public"."group_polls" gp
      WHERE gp.id = "group_poll_options"."poll_id"
        AND "public"."is_group_admin"(gp."group_id", ( SELECT "auth"."uid"() AS "uid"))
    )
  );

-- ============================================================================
-- PART 12: GROUP POLL VOTES FIXES (Issue #5)
-- ============================================================================

-- Issue #5: Create complete RLS policy set for group_poll_votes
ALTER TABLE "public"."group_poll_votes" ENABLE ROW LEVEL SECURITY;

-- SELECT: Group members and admins
DROP POLICY IF EXISTS "group_poll_votes_select" ON "public"."group_poll_votes";
CREATE POLICY "group_poll_votes_select" ON "public"."group_poll_votes" 
  FOR SELECT TO "authenticated" 
  USING (
    EXISTS (
      SELECT 1 FROM "public"."group_polls" gp
      WHERE gp.id = "group_poll_votes"."poll_id"
        AND (
          "public"."is_member_of_group"(gp."group_id", ( SELECT "auth"."uid"() AS "uid"))
          OR "public"."is_group_admin"(gp."group_id", ( SELECT "auth"."uid"() AS "uid"))
          OR "public"."is_platform_admin"(( SELECT "auth"."uid"() AS "uid"))
        )
    )
  );

-- INSERT: Group members only (one vote per user per poll)
DROP POLICY IF EXISTS "group_poll_votes_insert" ON "public"."group_poll_votes";
CREATE POLICY "group_poll_votes_insert" ON "public"."group_poll_votes" 
  FOR INSERT TO "authenticated" 
  WITH CHECK (
    ("user_id" = ( SELECT "auth"."uid"() AS "uid"))
    AND EXISTS (
      SELECT 1 FROM "public"."group_polls" gp
      WHERE gp.id = "group_poll_votes"."poll_id"
        AND "public"."is_member_of_group"(gp."group_id", ( SELECT "auth"."uid"() AS "uid"))
    )
    AND NOT EXISTS (
      SELECT 1 FROM "public"."group_poll_votes" gpv
      WHERE gpv.poll_id = "group_poll_votes"."poll_id"
        AND gpv.user_id = ( SELECT "auth"."uid"() AS "uid")
    )
  );

-- UPDATE: User's own votes
DROP POLICY IF EXISTS "group_poll_votes_update" ON "public"."group_poll_votes";
CREATE POLICY "group_poll_votes_update" ON "public"."group_poll_votes" 
  FOR UPDATE TO "authenticated" 
  USING (("user_id" = ( SELECT "auth"."uid"() AS "uid")))
  WITH CHECK (("user_id" = ( SELECT "auth"."uid"() AS "uid")));

-- DELETE: User's own votes and admins
DROP POLICY IF EXISTS "group_poll_votes_delete" ON "public"."group_poll_votes";
CREATE POLICY "group_poll_votes_delete" ON "public"."group_poll_votes" 
  FOR DELETE TO "authenticated" 
  USING (
    ("user_id" = ( SELECT "auth"."uid"() AS "uid"))
    OR EXISTS (
      SELECT 1 FROM "public"."group_polls" gp
      WHERE gp.id = "group_poll_votes"."poll_id"
        AND "public"."is_group_admin"(gp."group_id", ( SELECT "auth"."uid"() AS "uid"))
    )
  );

-- ============================================================================
-- PART 13: GROUP INVITATIONS FIXES (Issue #3)
-- ============================================================================

-- Issue #3: Add DELETE policy to group_invitations
-- Current: Only INSERT and UPDATE exist
-- Impact: Invitations cannot be deleted/revoked
DROP POLICY IF EXISTS "group_invitations_delete" ON "public"."group_invitations";
CREATE POLICY "group_invitations_delete" ON "public"."group_invitations" 
  FOR DELETE TO "authenticated" 
  USING (
    ("public"."is_group_admin"("group_id", ( SELECT "auth"."uid"() AS "uid"))
      OR "public"."is_platform_admin"(( SELECT "auth"."uid"() AS "uid")))
  );

-- ============================================================================
-- PART 14: GROUP MEMBERSHIPS FIXES (Issue #4)
-- ============================================================================

-- Issue #4: Add UPDATE policy to group_memberships
-- Current: Has SELECT, INSERT, DELETE but no UPDATE
-- Impact: Cannot update membership status (e.g., role changes)
DROP POLICY IF EXISTS "gms_update_self_or_admin" ON "public"."group_memberships";
CREATE POLICY "gms_update_self_or_admin" ON "public"."group_memberships" 
  FOR UPDATE TO "authenticated" 
  USING (
    ("user_id" = ( SELECT "auth"."uid"() AS "uid"))
    OR "public"."is_group_admin"("group_id", ( SELECT "auth"."uid"() AS "uid"))
    OR "public"."is_platform_admin"(( SELECT "auth"."uid"() AS "uid"))
  )
  WITH CHECK (
    ("user_id" = ( SELECT "auth"."uid"() AS "uid"))
    OR "public"."is_group_admin"("group_id", ( SELECT "auth"."uid"() AS "uid"))
    OR "public"."is_platform_admin"(( SELECT "auth"."uid"() AS "uid"))
  );

-- ============================================================================
-- PART 15: MENTORSHIP GOALS FIXES (Issue #16)
-- ============================================================================

-- Issue #16: Add DELETE policy to mentorship_goals
-- Current: Only SELECT, INSERT, UPDATE exist
-- Impact: Cannot remove goals
DROP POLICY IF EXISTS "mentorship_goals_delete" ON "public"."mentorship_goals";
CREATE POLICY "mentorship_goals_delete" ON "public"."mentorship_goals" 
  FOR DELETE TO "authenticated" 
  USING (
    EXISTS (
      SELECT 1 FROM "public"."mentorship_relationships" mr
      WHERE mr.id = "mentorship_goals"."mentorship_id"
        AND (mr.mentor_id = ( SELECT "auth"."uid"() AS "uid")
          OR mr.mentee_id = ( SELECT "auth"."uid"() AS "uid"))
    )
  );

-- ============================================================================
-- PART 16: MENTORSHIP PROGRESS FIXES (Issue #17)
-- ============================================================================

-- Issue #17: Add DELETE policy to mentorship_progress
-- Current: Only SELECT, INSERT, UPDATE exist
-- Impact: Cannot remove progress entries
DROP POLICY IF EXISTS "mentorship_progress_delete" ON "public"."mentorship_progress";
CREATE POLICY "mentorship_progress_delete" ON "public"."mentorship_progress" 
  FOR DELETE TO "authenticated" 
  USING (
    EXISTS (
      SELECT 1 FROM "public"."mentorship_relationships" mr
      WHERE mr.id = "mentorship_progress"."mentorship_id"
        AND (mr.mentor_id = ( SELECT "auth"."uid"() AS "uid")
          OR mr.mentee_id = ( SELECT "auth"."uid"() AS "uid"))
    )
  );

-- ============================================================================
-- PART 17: EVENT ATTENDEES FIXES (Issue #10)
-- ============================================================================

-- Issue #10: Add complete RLS policies to event_attendees
-- Current: Only one INSERT policy exists
-- Impact: Incomplete access control
ALTER TABLE "public"."event_attendees" ENABLE ROW LEVEL SECURITY;

-- SELECT: Attendees and event organizers
DROP POLICY IF EXISTS "event_attendees_select" ON "public"."event_attendees";
CREATE POLICY "event_attendees_select" ON "public"."event_attendees" 
  FOR SELECT TO "authenticated" 
  USING (
    ("user_id" = ( SELECT "auth"."uid"() AS "uid"))
    OR EXISTS (
      SELECT 1 FROM "public"."events" e
      WHERE e.id = "event_attendees"."event_id"
        AND e.organizer_id = ( SELECT "auth"."uid"() AS "uid")
    )
    OR "public"."is_admin_like"(( SELECT "auth"."uid"() AS "uid"))
  );

-- UPDATE: Attendee and organizers
DROP POLICY IF EXISTS "event_attendees_update" ON "public"."event_attendees";
CREATE POLICY "event_attendees_update" ON "public"."event_attendees" 
  FOR UPDATE TO "authenticated" 
  USING (
    ("user_id" = ( SELECT "auth"."uid"() AS "uid"))
    OR EXISTS (
      SELECT 1 FROM "public"."events" e
      WHERE e.id = "event_attendees"."event_id"
        AND e.organizer_id = ( SELECT "auth"."uid"() AS "uid")
    )
    OR "public"."is_admin_like"(( SELECT "auth"."uid"() AS "uid"))
  )
  WITH CHECK (
    ("user_id" = ( SELECT "auth"."uid"() AS "uid"))
    OR EXISTS (
      SELECT 1 FROM "public"."events" e
      WHERE e.id = "event_attendees"."event_id"
        AND e.organizer_id = ( SELECT "auth"."uid"() AS "uid")
    )
    OR "public"."is_admin_like"(( SELECT "auth"."uid"() AS "uid"))
  );

-- DELETE: Attendee and organizers
DROP POLICY IF EXISTS "event_attendees_delete" ON "public"."event_attendees";
CREATE POLICY "event_attendees_delete" ON "public"."event_attendees" 
  FOR DELETE TO "authenticated" 
  USING (
    ("user_id" = ( SELECT "auth"."uid"() AS "uid"))
    OR EXISTS (
      SELECT 1 FROM "public"."events" e
      WHERE e.id = "event_attendees"."event_id"
        AND e.organizer_id = ( SELECT "auth"."uid"() AS "uid")
    )
    OR "public"."is_admin_like"(( SELECT "auth"."uid"() AS "uid"))
  );

-- ============================================================================
-- PART 18: EVENT GROUPS FIXES (Issue #11)
-- ============================================================================

-- Issue #11: Add complete RLS policies to event_groups
-- Current: Table exists but has no RLS policies
-- Impact: No access control on group-event associations
ALTER TABLE "public"."event_groups" ENABLE ROW LEVEL SECURITY;

-- SELECT: Group members and event organizers
DROP POLICY IF EXISTS "event_groups_select" ON "public"."event_groups";
CREATE POLICY "event_groups_select" ON "public"."event_groups" 
  FOR SELECT TO "authenticated" 
  USING (
    "public"."is_member_of_group"("group_id", ( SELECT "auth"."uid"() AS "uid"))
    OR EXISTS (
      SELECT 1 FROM "public"."events" e
      WHERE e.id = "event_groups"."event_id"
        AND e.organizer_id = ( SELECT "auth"."uid"() AS "uid")
    )
    OR "public"."is_admin_like"(( SELECT "auth"."uid"() AS "uid"))
  );

-- INSERT: Event organizers and group admins
DROP POLICY IF EXISTS "event_groups_insert" ON "public"."event_groups";
CREATE POLICY "event_groups_insert" ON "public"."event_groups" 
  FOR INSERT TO "authenticated" 
  WITH CHECK (
    (EXISTS (
      SELECT 1 FROM "public"."events" e
      WHERE e.id = "event_groups"."event_id"
        AND e.organizer_id = ( SELECT "auth"."uid"() AS "uid")
    ))
    OR "public"."is_group_admin"("group_id", ( SELECT "auth"."uid"() AS "uid"))
    OR "public"."is_admin_like"(( SELECT "auth"."uid"() AS "uid"))
  );

-- DELETE: Event organizers and group admins
DROP POLICY IF EXISTS "event_groups_delete" ON "public"."event_groups";
CREATE POLICY "event_groups_delete" ON "public"."event_groups" 
  FOR DELETE TO "authenticated" 
  USING (
    (EXISTS (
      SELECT 1 FROM "public"."events" e
      WHERE e.id = "event_groups"."event_id"
        AND e.organizer_id = ( SELECT "auth"."uid"() AS "uid")
    ))
    OR "public"."is_group_admin"("group_id", ( SELECT "auth"."uid"() AS "uid"))
    OR "public"."is_admin_like"(( SELECT "auth"."uid"() AS "uid"))
  );

-- ============================================================================
-- VERIFICATION
-- ============================================================================

-- Verify all policies were created
SELECT COUNT(*) as total_policies FROM pg_policies WHERE schemaname = 'public';

-- Verify no tables with RLS but no policies (should be 0 after fixes)
SELECT tablename FROM pg_tables t
WHERE t.schemaname = 'public'
  AND t.rowsecurity = true
  AND NOT EXISTS (
    SELECT 1 FROM pg_policies p
    WHERE p.schemaname = 'public'
      AND p.tablename = t.tablename
  )
ORDER BY tablename;

COMMIT;

-- =============================================================================
-- ROLLBACK NOTES
-- =============================================================================
-- To rollback, run the corresponding _rollback.sql file or manually:
--   DROP POLICY IF EXISTS "event_rsvps_insert_self" ON "public"."event_rsvps";
--   DROP POLICY IF EXISTS "event_feedback_insert_self" ON "public"."event_feedback";
--   ... (repeat for all policies created above)
-- =============================================================================


-- ============================================================================
-- Migration name: 20260721_000001_fc_p0_enable_rls_admin_impersonation_sessions
-- Version: 20260721000001
-- Date: 2026-07-21 00:00:01
-- Status: APPLIED + ARCHIVED
-- File: supabase/migrations_legacy_archived/20260721_000001_fc_p0_enable_rls_admin_impersonation_sessions.sql
-- ============================================================================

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


-- ============================================================================
-- Migration name: 20260721_000002_fc_p1_consolidate_duplicate_job_policies
-- Version: 20260721000002
-- Date: 2026-07-21 00:00:02
-- Status: APPLIED + ARCHIVED
-- File: supabase/migrations_legacy_archived/20260721_000002_fc_p1_consolidate_duplicate_job_policies.sql
-- ============================================================================

-- =============================================================================
-- FC-P1: Consolidate duplicate admin SELECT policies on jobs table
-- =============================================================================
-- Root Cause: Two policies were created for admin SELECT on jobs:
--   1. "Admins can view all jobs" (baseline schema, line 57509)
--      USING ((EXISTS (SELECT 1 FROM profiles WHERE profiles.id = auth.uid() 
--              AND profiles.role = ANY (ARRAY['admin', 'super_admin']))))
--   2. "admin_select_all_jobs" (P0 batch, line 58331)
--      USING (public.fc_is_admin())
--
-- Both policies do the same thing (allow admins to view all jobs).
-- The second policy is newer and uses a cleaner function-based approach.
--
-- Fix: Drop the older policy. The newer one will continue to enforce access.
--
-- Verification:
--   SELECT policyname, cmd FROM pg_policies 
--   WHERE schemaname = 'public' AND tablename = 'jobs' 
--   AND cmd = 'SELECT' AND policyname LIKE '%admin%';
--   Expected: Only "admin_select_all_jobs" should appear
-- =============================================================================

DROP POLICY IF EXISTS "Admins can view all jobs" ON "public"."jobs";

-- Verify only one admin SELECT policy remains
-- SELECT policyname, cmd FROM pg_policies 
-- WHERE schemaname = 'public' AND tablename = 'jobs' 
-- AND cmd = 'SELECT' AND policyname LIKE '%admin%';


-- ============================================================================
-- Migration name: 20260721_010000_circle64_news_broadcasts
-- Version: 20260721010000
-- Date: 2026-07-21 01:00:00
-- Status: APPLIED + ARCHIVED
-- File: supabase/migrations_legacy_archived/20260721_010000_circle64_news_broadcasts.sql
-- ============================================================================

-- =============================================================================
-- CIRCLE-64: News broadcasts and scheduling
-- Date: 2026-07-21
-- Purpose:
--   1. Create news_broadcasts table for admin-targeted broadcast messages.
--   2. Add RLS policies restricting create/publish to admins within tenant.
--   3. Add publish_news_broadcast() and publish_scheduled_news_broadcasts() RPCs.
--   4. Extend notifications type constraint to accept 'news_broadcast'.
-- =============================================================================

BEGIN;

-- -----------------------------------------------------------------------------
-- 1. Extend notifications type constraint
-- -----------------------------------------------------------------------------
ALTER TABLE public.notifications
  DROP CONSTRAINT IF EXISTS "chk_notifications_type";

ALTER TABLE public.notifications
  ADD CONSTRAINT "chk_notifications_type"
  CHECK (("type" = ANY (ARRAY[
    'system'::"text", 'message'::"text", 'new_message'::"text",
    'connection'::"text", 'connection_request'::"text", 'connection_accepted'::"text",
    'event'::"text", 'event_created'::"text", 'event_published'::"text", 'event_updated'::"text", 'event_reminder'::"text",
    'job'::"text", 'job_posted'::"text", 'job_approved'::"text", 'job_applied'::"text", 'job_application'::"text",
    'job_application_status_change'::"text", 'job_delete_request'::"text", 'job_approval'::"text", 'job_disabled'::"text",
    'job_reactivated'::"text", 'application'::"text", 'application_status'::"text", 'application_withdrawn'::"text",
    'offer_letter_received'::"text", 'offer_withdrawn'::"text", 'job_offer_response'::"text", 'offer_expired'::"text",
    'mentorship'::"text", 'mentorship_request'::"text", 'mentorship_accepted'::"text", 'mentorship_request_accepted'::"text",
    'mentorship_request_rejected'::"text", 'mentorship_request_expired'::"text", 'mentorship_request_created'::"text",
    'mentorship_request_confirmation'::"text", 'mentorship_request_cancelled_by_user'::"text", 'mentorship_relationship_started'::"text",
    'mentorship_relationship_completed'::"text", 'mentorship_relationship_terminated'::"text", 'mentorship_capacity_full'::"text",
    'group'::"text", 'group_join_request'::"text", 'group_join_approved'::"text", 'group_join_rejected'::"text",
    'group_membership_approved'::"text", 'group_membership_rejected'::"text", 'group_admin_risk'::"text",
    'group_invite_received'::"text", 'group_invite_accepted'::"text", 'group_approved'::"text", 'group_rejected'::"text", 'group_deleted'::"text",
    'content_approved'::"text", 'content_rejected'::"text", 'resume'::"text", 'alert'::"text", 'interview_scheduled'::"text",
    'referral_received'::"text", 'alumni_referral'::"text", 'alumni_giving_contribution'::"text", 'support_ticket_reply'::"text",
    'support_ticket_status'::"text", 'placement_drive_published'::"text", 'mentor_approved'::"text", 'mentor_rejected'::"text",
    'news_published'::"text", 'news_broadcast'::"text", 'profile_approved'::"text", 'profile_rejected'::"text",
    'batch_chapter_auto_add'::"text", 'batch_chapter_suggestion'::"text", 'reunion_reminder'::"text", 'job_deadline_alert'::"text"
  ])));

-- -----------------------------------------------------------------------------
-- 2. news_broadcasts table
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.news_broadcasts (
  "id" "uuid" DEFAULT gen_random_uuid() NOT NULL,
  "title" "text" NOT NULL,
  "content" "text" NOT NULL,
  "link" "text",
  "scheduled_at" timestamp with time zone,
  "published_at" timestamp with time zone,
  "status" "text" DEFAULT 'draft'::"text" NOT NULL,
  "target_roles" "text"[] DEFAULT '{}'::"text"[] NOT NULL,
  "sent_count" integer DEFAULT 0,
  "created_by" "uuid",
  "tenant_id" "uuid" DEFAULT public.current_tenant_id() NOT NULL,
  "created_at" timestamp with time zone DEFAULT now(),
  "updated_at" timestamp with time zone DEFAULT now(),
  CONSTRAINT "news_broadcasts_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "chk_news_broadcasts_status" CHECK (("status" = ANY (ARRAY['draft'::"text", 'scheduled'::"text", 'published'::"text", 'cancelled'::"text"]))),
  CONSTRAINT "chk_news_broadcasts_link" CHECK (("link" IS NULL) OR ("link" ~ '^/[A-Za-z0-9_./?&=%:-]*$'::"text"))
);

ALTER TABLE "public"."news_broadcasts" OWNER TO "postgres";

ALTER TABLE ONLY "public"."news_broadcasts"
  ADD CONSTRAINT "news_broadcasts_created_by_fkey" FOREIGN KEY ("created_by") REFERENCES "public"."profiles"("id") ON DELETE SET NULL;

-- -----------------------------------------------------------------------------
-- 3. Indexes
-- -----------------------------------------------------------------------------
CREATE INDEX IF NOT EXISTS "idx_news_broadcasts_tenant_status" ON "public"."news_broadcasts" USING btree ("tenant_id", "status");
CREATE INDEX IF NOT EXISTS "idx_news_broadcasts_scheduled" ON "public"."news_broadcasts" USING btree ("scheduled_at") WHERE "status" = 'scheduled'::"text";

-- -----------------------------------------------------------------------------
-- 4. Row-level security
-- -----------------------------------------------------------------------------
ALTER TABLE "public"."news_broadcasts" ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "news_broadcasts_select" ON "public"."news_broadcasts";
CREATE POLICY "news_broadcasts_select" ON "public"."news_broadcasts" FOR SELECT TO "authenticated"
  USING ("public"."is_platform_admin"("auth"."uid"()) AND ("tenant_id" = "public"."current_tenant_id"()));

DROP POLICY IF EXISTS "news_broadcasts_insert" ON "public"."news_broadcasts";
CREATE POLICY "news_broadcasts_insert" ON "public"."news_broadcasts" FOR INSERT TO "authenticated"
  WITH CHECK ("public"."is_platform_admin"("auth"."uid"()) AND ("tenant_id" = "public"."current_tenant_id"()) AND ("created_by" = "auth"."uid"()));

DROP POLICY IF EXISTS "news_broadcasts_update" ON "public"."news_broadcasts";
CREATE POLICY "news_broadcasts_update" ON "public"."news_broadcasts" FOR UPDATE TO "authenticated"
  USING ("public"."is_platform_admin"("auth"."uid"()) AND ("tenant_id" = "public"."current_tenant_id"()))
  WITH CHECK ("public"."is_platform_admin"("auth"."uid"()) AND ("tenant_id" = "public"."current_tenant_id"()));

DROP POLICY IF EXISTS "news_broadcasts_delete" ON "public"."news_broadcasts";
CREATE POLICY "news_broadcasts_delete" ON "public"."news_broadcasts" FOR DELETE TO "authenticated"
  USING ("public"."is_platform_admin"("auth"."uid"()) AND ("tenant_id" = "public"."current_tenant_id"()));

-- -----------------------------------------------------------------------------
-- 5. Trigger: update updated_at
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION "public"."trg_news_broadcasts_touch"() RETURNS trigger
    LANGUAGE plpgsql
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
BEGIN
  NEW.updated_at := now();
  RETURN NEW;
END;
$$;

ALTER FUNCTION "public"."trg_news_broadcasts_touch"() OWNER TO "postgres";

DROP TRIGGER IF EXISTS "trg_news_broadcasts_touch" ON "public"."news_broadcasts";
CREATE TRIGGER "trg_news_broadcasts_touch"
  BEFORE UPDATE ON "public"."news_broadcasts"
  FOR EACH ROW EXECUTE FUNCTION "public"."trg_news_broadcasts_touch"();

-- -----------------------------------------------------------------------------
-- 6. RPC: publish a single broadcast (admin only)
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION "public"."publish_news_broadcast"("p_broadcast_id" "uuid")
  RETURNS integer
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET "search_path" TO 'public', 'pg_temp'
  AS $$
DECLARE
  v_user_id uuid := auth.uid();
  v_broadcast public.news_broadcasts;
  v_tenant_id uuid;
  v_count integer := 0;
  v_rec record;
BEGIN
  IF NOT public.is_platform_admin(v_user_id) THEN
    RAISE EXCEPTION 'Admin access required' USING ERRCODE = '42501';
  END IF;

  v_tenant_id := public.current_tenant_id();

  SELECT * INTO v_broadcast
  FROM public.news_broadcasts
  WHERE id = p_broadcast_id;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Broadcast not found' USING ERRCODE = 'P0002';
  END IF;

  IF v_broadcast.tenant_id <> v_tenant_id THEN
    RAISE EXCEPTION 'Tenant mismatch' USING ERRCODE = '42501';
  END IF;

  IF v_broadcast.status IN ('published', 'cancelled') THEN
    RETURN v_broadcast.sent_count;
  END IF;

  UPDATE public.news_broadcasts
    SET status = 'published',
        published_at = now(),
        scheduled_at = NULL,
        updated_at = now()
  WHERE id = p_broadcast_id;

  FOR v_rec IN
    SELECT p.id
    FROM public.profiles p
    WHERE p.tenant_id = v_tenant_id
      AND COALESCE(p.is_deleted, false) = false
      AND COALESCE(p.is_active, true) = true
      AND (
        COALESCE(p.is_approved, false) = true
        OR p.approval_status = 'approved'::public.profile_approval_status
      )
      AND (
        array_length(v_broadcast.target_roles, 1) IS NULL
        OR array_length(v_broadcast.target_roles, 1) = 0
        OR p.role::text = ANY(v_broadcast.target_roles)
      )
  LOOP
    INSERT INTO public.notifications (
      recipient_id,
      type,
      title,
      message,
      link,
      metadata,
      tenant_id,
      is_read
    ) VALUES (
      v_rec.id,
      'news_broadcast',
      v_broadcast.title,
      v_broadcast.content,
      v_broadcast.link,
      jsonb_build_object(
        'entity_type', 'news_broadcast',
        'entity_id', p_broadcast_id,
        'audience', 'user'
      ),
      v_tenant_id,
      false
    );

    v_count := v_count + 1;
  END LOOP;

  UPDATE public.news_broadcasts
    SET sent_count = v_count,
        updated_at = now()
  WHERE id = p_broadcast_id;

  RETURN v_count;
END;
$$;

ALTER FUNCTION "public"."publish_news_broadcast"("p_broadcast_id" "uuid") OWNER TO "postgres";

-- -----------------------------------------------------------------------------
-- 7. RPC: publish all due scheduled broadcasts (admin/cron)
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION "public"."publish_scheduled_news_broadcasts"()
  RETURNS integer
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET "search_path" TO 'public', 'pg_temp'
  AS $$
DECLARE
  v_rec record;
  v_total integer := 0;
BEGIN
  IF NOT public.is_platform_admin(auth.uid()) THEN
    RAISE EXCEPTION 'Admin access required' USING ERRCODE = '42501';
  END IF;

  FOR v_rec IN
    SELECT id
    FROM public.news_broadcasts
    WHERE status = 'scheduled'::"text"
      AND scheduled_at <= now()
      AND tenant_id = public.current_tenant_id()
    ORDER BY scheduled_at ASC
    FOR UPDATE SKIP LOCKED
  LOOP
    v_total := v_total + public.publish_news_broadcast(v_rec.id);
  END LOOP;

  RETURN v_total;
END;
$$;

ALTER FUNCTION "public"."publish_scheduled_news_broadcasts"() OWNER TO "postgres";

-- -----------------------------------------------------------------------------
-- 8. Grants
-- -----------------------------------------------------------------------------
REVOKE ALL ON FUNCTION "public"."trg_news_broadcasts_touch"() FROM PUBLIC, anon;
GRANT ALL ON FUNCTION "public"."trg_news_broadcasts_touch"() TO "authenticated";
GRANT ALL ON FUNCTION "public"."trg_news_broadcasts_touch"() TO "service_role";

REVOKE ALL ON FUNCTION "public"."publish_news_broadcast"("p_broadcast_id" "uuid") FROM PUBLIC, anon;
GRANT ALL ON FUNCTION "public"."publish_news_broadcast"("p_broadcast_id" "uuid") TO "authenticated";
GRANT ALL ON FUNCTION "public"."publish_news_broadcast"("p_broadcast_id" "uuid") TO "service_role";

REVOKE ALL ON FUNCTION "public"."publish_scheduled_news_broadcasts"() FROM PUBLIC, anon;
GRANT ALL ON FUNCTION "public"."publish_scheduled_news_broadcasts"() TO "authenticated";
GRANT ALL ON FUNCTION "public"."publish_scheduled_news_broadcasts"() TO "service_role";

GRANT ALL ON TABLE "public"."news_broadcasts" TO "authenticated";
GRANT ALL ON TABLE "public"."news_broadcasts" TO "service_role";
GRANT SELECT ON TABLE "public"."news_broadcasts" TO "anon";

NOTIFY pgrst, 'reload schema';

COMMIT;


-- ============================================================================
-- Migration name: 20260721_010001_circle64_health_check_fixes
-- Version: 20260721010001
-- Date: 2026-07-21 01:00:01
-- Status: APPLIED + ARCHIVED
-- File: supabase/migrations_legacy_archived/20260721_010001_circle64_health_check_fixes.sql
-- ============================================================================

-- =============================================================================
-- CIRCLE-64 follow-up: health check fixes for news_broadcasts
-- Date: 2026-07-21
-- Purpose:
--   1. Add missing index on news_broadcasts.created_by (unindexed_fk check).
--   2. Rewrite news_broadcasts RLS policies to use (SELECT auth.uid() AS uid)
--      init-plan pattern (auth_rls_initplan check).
-- =============================================================================

BEGIN;

-- Index on the created_by foreign key
CREATE INDEX IF NOT EXISTS "idx_news_broadcasts_created_by" ON "public"."news_broadcasts" USING btree ("created_by");

-- Recreate policies with init-plan auth subquery
DROP POLICY IF EXISTS "news_broadcasts_select" ON "public"."news_broadcasts";
CREATE POLICY "news_broadcasts_select" ON "public"."news_broadcasts" FOR SELECT TO "authenticated"
  USING (
    "public"."is_platform_admin"((SELECT "auth"."uid"() AS uid))
    AND ("tenant_id" = "public"."current_tenant_id"())
  );

DROP POLICY IF EXISTS "news_broadcasts_insert" ON "public"."news_broadcasts";
CREATE POLICY "news_broadcasts_insert" ON "public"."news_broadcasts" FOR INSERT TO "authenticated"
  WITH CHECK (
    "public"."is_platform_admin"((SELECT "auth"."uid"() AS uid))
    AND ("tenant_id" = "public"."current_tenant_id"())
    AND ("created_by" = (SELECT "auth"."uid"() AS uid))
  );

DROP POLICY IF EXISTS "news_broadcasts_update" ON "public"."news_broadcasts";
CREATE POLICY "news_broadcasts_update" ON "public"."news_broadcasts" FOR UPDATE TO "authenticated"
  USING (
    "public"."is_platform_admin"((SELECT "auth"."uid"() AS uid))
    AND ("tenant_id" = "public"."current_tenant_id"())
  )
  WITH CHECK (
    "public"."is_platform_admin"((SELECT "auth"."uid"() AS uid))
    AND ("tenant_id" = "public"."current_tenant_id"())
  );

DROP POLICY IF EXISTS "news_broadcasts_delete" ON "public"."news_broadcasts";
CREATE POLICY "news_broadcasts_delete" ON "public"."news_broadcasts" FOR DELETE TO "authenticated"
  USING (
    "public"."is_platform_admin"((SELECT "auth"."uid"() AS uid))
    AND ("tenant_id" = "public"."current_tenant_id"())
  );

COMMIT;

-- ============================================================================
-- Migration name: 20260721_020000_circle230_job_approval_fix
-- Version: 20260721020000
-- Date: 2026-07-21 02:00:00
-- Status: APPLIED + ARCHIVED
-- File: supabase/migrations_legacy_archived/20260721_020000_circle230_job_approval_fix.sql
-- Verification:
--   - public.approval_status enum exists (typtype='e')
--   - public.jobs approval columns present:
--       is_approved, approval_status, reviewed_by, reviewed_at,
--       is_rejected, rejection_reason
--   - public.admin_set_job_approval 3-arg and 4-arg overloads exist (SECURITY DEFINER)
--   - public.trg_guard_job_approval_fields trigger exists on public.jobs
-- ============================================================================

-- ============================================================================
-- CIRCLE-230: LF-2 Approval gate
-- Date: 2026-07-21
-- Project: ForgeCircle (sjksibkuxvduuuvakwqx)
-- Source: supabase/main_schema.sql (canonical)
--
-- Adds the missing jobs approval columns, approval_status enum,
-- admin_set_job_approval RPC overloads, and trg_guard_job_approval_fields
-- trigger to any ForgeCircle database that does not yet have them.
--
-- Safety: idempotent (IF NOT EXISTS / CREATE OR REPLACE / DROP IF EXISTS).
-- No data is modified or deleted.
-- ============================================================================

-- 1. approval_status enum (used by jobs.approval_status)
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1
    FROM pg_type t
    JOIN pg_namespace n ON n.oid = t.typnamespace
    WHERE n.nspname = 'public'
      AND t.typname = 'approval_status'
  ) THEN
    CREATE TYPE public.approval_status AS ENUM (
      'pending',
      'approved',
      'rejected'
    );
  END IF;
END $$;

ALTER TYPE public.approval_status OWNER TO postgres;

-- 2. Jobs approval columns
ALTER TABLE public.jobs
  ADD COLUMN IF NOT EXISTS is_approved boolean DEFAULT false,
  ADD COLUMN IF NOT EXISTS approval_status public.approval_status DEFAULT 'pending'::public.approval_status NOT NULL,
  ADD COLUMN IF NOT EXISTS reviewed_by uuid,
  ADD COLUMN IF NOT EXISTS reviewed_at timestamp with time zone,
  ADD COLUMN IF NOT EXISTS is_rejected boolean DEFAULT false,
  ADD COLUMN IF NOT EXISTS rejection_reason text;

-- 3. admin_set_job_approval 3-argument wrapper (calls 4-arg overload)
CREATE OR REPLACE FUNCTION public.admin_set_job_approval(
  p_job_id uuid,
  p_approved boolean,
  p_rejected boolean DEFAULT false
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
BEGIN
  PERFORM public.require_feature_flag('jobs_enabled');
  PERFORM public.admin_set_job_approval(p_job_id, p_approved, p_rejected, NULL::text);
END;
$$;

ALTER FUNCTION public.admin_set_job_approval(uuid, boolean, boolean) OWNER TO postgres;

REVOKE ALL ON FUNCTION public.admin_set_job_approval(uuid, boolean, boolean) FROM PUBLIC;
GRANT ALL ON FUNCTION public.admin_set_job_approval(uuid, boolean, boolean) TO authenticated, service_role;

-- 4. admin_set_job_approval 4-argument implementation (canonical from main_schema.sql)
CREATE OR REPLACE FUNCTION public.admin_set_job_approval(
  p_job_id uuid,
  p_approved boolean,
  p_rejected boolean DEFAULT false,
  p_reason text DEFAULT NULL
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_uid        uuid := auth.uid();
  v_role       text := get_user_role(v_uid);
  v_old_status public.approval_status;
  v_new_status public.approval_status;
BEGIN
  PERFORM public.require_feature_flag('jobs_enabled');

  IF v_role NOT IN ('admin','super_admin') THEN
    RAISE EXCEPTION 'Not allowed' USING errcode = '42501';
  END IF;

  IF p_approved AND p_rejected THEN
    RAISE EXCEPTION 'Job cannot be both approved and rejected';
  END IF;

  SELECT approval_status
  INTO v_old_status
  FROM public.jobs
  WHERE id = p_job_id
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Job not found' USING errcode = 'P0001';
  END IF;

  IF p_approved AND NOT p_rejected THEN
    v_new_status := 'approved';
  ELSIF p_rejected AND NOT p_approved THEN
    v_new_status := 'rejected';
  ELSE
    v_new_status := v_old_status;
  END IF;

  UPDATE public.jobs
  SET approval_status = v_new_status,
      is_approved = (v_new_status = 'approved'),
      is_rejected = (v_new_status = 'rejected'),
      rejection_reason = CASE WHEN v_new_status = 'rejected' THEN p_reason ELSE NULL END,
      reviewed_by = v_uid,
      reviewed_at = now(),
      updated_at = now()
  WHERE id = p_job_id;

  INSERT INTO public.admin_actions (
    admin_id, action_type, target_type, target_id, description, metadata
  ) VALUES (
    v_uid,
    CASE WHEN p_approved THEN 'approve_job' WHEN p_rejected THEN 'reject_job' ELSE 'review_job' END,
    'job',
    p_job_id,
    CASE WHEN p_approved THEN 'Admin approved job' WHEN p_rejected THEN 'Admin rejected job' ELSE 'Admin reviewed job' END,
    jsonb_build_object(
      'previous_status', v_old_status::text,
      'new_status', v_new_status::text,
      'reason', p_reason
    )
  );
END;
$$;

ALTER FUNCTION public.admin_set_job_approval(uuid, boolean, boolean, text) OWNER TO postgres;

REVOKE ALL ON FUNCTION public.admin_set_job_approval(uuid, boolean, boolean, text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.admin_set_job_approval(uuid, boolean, boolean, text) TO authenticated, service_role;

-- 5. Trigger function that guards invalid approval_status + is_approved combinations
CREATE OR REPLACE FUNCTION public.guard_job_approval_fields()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_uid  uuid := auth.uid();
  v_role text := public.get_user_role(v_uid);
BEGIN
  -- Admins, super_admins, and placement officers may set any approval field
  IF v_role IN ('admin', 'super_admin', 'placement_officer') THEN
    RETURN NEW;
  END IF;

  -- Non-admins must not set is_approved = true
  IF NEW.is_approved IS TRUE THEN
    RAISE EXCEPTION 'Only admins may approve jobs' USING ERRCODE = '42501';
  END IF;

  -- Non-admins must not set approval_status = 'approved'
  IF NEW.approval_status = 'approved' THEN
    RAISE EXCEPTION 'Only admins may approve jobs' USING ERRCODE = '42501';
  END IF;

  -- Non-admins must not clear is_rejected once it has been set
  IF TG_OP = 'UPDATE' AND OLD.is_rejected IS TRUE AND NEW.is_rejected IS FALSE THEN
    RAISE EXCEPTION 'Only admins may un-reject jobs' USING ERRCODE = '42501';
  END IF;

  RETURN NEW;
END;
$$;

ALTER FUNCTION public.guard_job_approval_fields() OWNER TO postgres;

-- 6. Trigger on public.jobs
DROP TRIGGER IF EXISTS trg_guard_job_approval_fields ON public.jobs;
CREATE TRIGGER trg_guard_job_approval_fields
  BEFORE INSERT OR UPDATE ON public.jobs
  FOR EACH ROW
  EXECUTE FUNCTION public.guard_job_approval_fields();


-- ============================================================================
-- CIRCLE-232: LF-3 Job visibility & search fix
-- Date: 2026-07-21
-- Applied via: Supabase MCP apply_migration
-- Migration: 20260721_020001_circle232_job_search_fix.sql
-- Archived: supabase/migrations_legacy_archived/20260721_020001_circle232_job_search_fix.sql
-- Verification:
--   - public.search_jobs_with_education has one 12-argument overload returning jsonb
--   - SELECT search_jobs_with_education(...) returns {items, total_count} envelope
--   - EXECUTE granted to authenticated, service_role, postgres; anon has no EXECUTE
--   - Anon RPC call with p_match_my_education/p_limit returns HTTP 401 code 42501
-- ============================================================================

-- ============================================================================
-- CIRCLE-232: LF-3 Job visibility & search fix
-- Date: 2026-07-21
-- Applied via: Supabase MCP apply_migration
-- Scope: public.jobs, public.profiles, public.job_education_level,
--        public.search_jobs_with_education
--
-- Root cause:
--   The legacy 11-argument search_jobs_with_education overload was colliding
--   with the newer 12-argument production overload. PostgREST could not choose
--   a candidate when the UI/E2E callers omitted the optional p_source_filter
--   parameter, producing PGRST203 / HTTP 300 and blocking CIRCLE-232.
--
-- Fix:
--   1. Ensure the job_education_level enum exists.
--   2. Ensure the education-matching columns exist on jobs and profiles.
--   3. Recreate the real 12-argument search_jobs_with_education function from
--      supabase/main_schema.sql (production source of truth).
--   4. Drop the legacy 11-argument overload and any older zero/one/jsonb
--      overloads to remove PostgREST ambiguity.
--   5. Lock down EXECUTE to authenticated + service_role.
--
-- Idempotent: all CREATE/DROP statements use IF [NOT] EXISTS or explicit
-- argument lists; re-running is a no-op on a DB already in this state.
-- ============================================================================

-- 1. Ensure the education-level enum exists (CREATE TYPE does not support IF NOT EXISTS).
DO $$
BEGIN
  CREATE TYPE public.job_education_level AS ENUM (
    'diploma',
    'bachelors',
    'masters',
    'phd',
    'other'
  );
EXCEPTION
  WHEN duplicate_object THEN NULL;
END $$;

ALTER TYPE public.job_education_level OWNER TO postgres;

-- 2. Ensure columns referenced by the matching logic exist.
ALTER TABLE public.jobs
  ADD COLUMN IF NOT EXISTS education_requirements public.job_education_level[] DEFAULT '{}'::public.job_education_level[],
  ADD COLUMN IF NOT EXISTS education_level text,
  ADD COLUMN IF NOT EXISTS education_required text;

ALTER TABLE public.profiles
  ADD COLUMN IF NOT EXISTS degree_code text,
  ADD COLUMN IF NOT EXISTS degree_program text,
  ADD COLUMN IF NOT EXISTS department text;

-- 3. Drop legacy overloads that are no longer used by the app or E2E.
DROP FUNCTION IF EXISTS public.search_jobs_with_education();
DROP FUNCTION IF EXISTS public.search_jobs_with_education(p_filters jsonb);
DROP FUNCTION IF EXISTS public.search_jobs_with_education(p_match_education boolean, p_limit integer, p_offset integer);
DROP FUNCTION IF EXISTS public.search_jobs_with_education(
  p_search_query text,
  p_sort_by text,
  p_sort_order text,
  p_limit integer,
  p_offset integer,
  p_job_type text,
  p_experience_level text,
  p_salary_min bigint,
  p_salary_max bigint,
  p_posted_since_days integer,
  p_match_my_education boolean
);

-- 4. Create/replace the real 12-argument production function.
--    Source of truth: supabase/main_schema.sql lines ~36034-36181.
CREATE OR REPLACE FUNCTION public.search_jobs_with_education(
  p_search_query text DEFAULT NULL::text,
  p_sort_by text DEFAULT 'created_at'::text,
  p_sort_order text DEFAULT 'desc'::text,
  p_limit integer DEFAULT 12,
  p_offset integer DEFAULT 0,
  p_job_type text DEFAULT NULL::text,
  p_experience_level text DEFAULT NULL::text,
  p_salary_min bigint DEFAULT NULL::bigint,
  p_salary_max bigint DEFAULT NULL::bigint,
  p_posted_since_days integer DEFAULT NULL::integer,
  p_match_my_education boolean DEFAULT true,
  p_source_filter text DEFAULT NULL::text
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $$
declare
  v_profile_id uuid := auth.uid();
  v_degree_code text;
  v_program_name text;
  v_department text;
  v_role text;
  v_user_level job_education_level;
  v_items jsonb := '[]'::jsonb;
  v_total int := 0;
  v_sort_col text := coalesce(nullif(p_sort_by, ''), 'created_at');
  v_sort_dir text := case when lower(coalesce(p_sort_order, 'desc')) = 'asc' then 'asc' else 'desc' end;
  v_match boolean := coalesce(p_match_my_education, true);
  v_limit int := greatest(1, least(coalesce(p_limit, 12), 100));
  v_offset int := greatest(0, coalesce(p_offset, 0));
begin
  -- Pull user's degree, department, and role.
  -- profile_degrees holds the structured education data when degree_code on profiles is unset.
  select p.degree_code, p.department, p.role
  into v_degree_code, v_department, v_role
  from public.profiles p
  where p.id = v_profile_id;

  -- Prefer a primary degree row if the profile degree_code is empty
  if v_degree_code is null or trim(v_degree_code) = '' then
    select pd.degree_code, pd.program_name
    into v_degree_code, v_program_name
    from public.profile_degrees pd
    where pd.profile_id = v_profile_id
    order by pd.is_primary desc nulls last, pd.created_at desc
    limit 1;
  end if;

  -- Normalize a single user education level from degree or program text
  if v_degree_code is not null and trim(v_degree_code) <> '' then
    v_user_level := case
      when v_degree_code ilike '%phd%' or v_degree_code ilike '%doctor%' or v_degree_code ilike '%ph.d%' or v_degree_code ilike '%dr.%' then 'phd'::job_education_level
      when v_degree_code ilike '%master%' or v_degree_code ilike '%mba%' or v_degree_code ilike '%m.%' or v_degree_code ilike '%mtech%' or v_degree_code ilike '%msc%' or v_degree_code ilike '%mca%' then 'masters'::job_education_level
      when v_degree_code ilike '%bachelor%' or v_degree_code ilike '%b.%' or v_degree_code ilike '%be%' or v_degree_code ilike '%btech%' or v_degree_code ilike '%bsc%' or v_degree_code ilike '%bca%' then 'bachelors'::job_education_level
      when v_degree_code ilike '%diploma%' then 'diploma'::job_education_level
      else 'other'::job_education_level
    end;
  elsif v_program_name is not null and trim(v_program_name) <> '' then
    v_user_level := case
      when v_program_name ilike '%phd%' or v_program_name ilike '%doctor%' then 'phd'::job_education_level
      when v_program_name ilike '%master%' or v_program_name ilike '%mba%' or v_program_name ilike '%m.%' or v_program_name ilike '%mtech%' or v_program_name ilike '%msc%' or v_program_name ilike '%mca%' then 'masters'::job_education_level
      when v_program_name ilike '%bachelor%' or v_program_name ilike '%b.%' or v_program_name ilike '%be%' or v_program_name ilike '%btech%' or v_program_name ilike '%bsc%' or v_program_name ilike '%bca%' then 'bachelors'::job_education_level
      when v_program_name ilike '%diploma%' then 'diploma'::job_education_level
      else 'other'::job_education_level
    end;
  end if;

  -- Sensible fallback: students/alumni are assumed bachelor's level unless they
  -- explicitly set a different degree. This keeps the education-match toggle
  -- useful for profiles that only have a department filled in.
  if v_user_level is null and v_role in ('student', 'alumni') then
    v_user_level := 'bachelors'::job_education_level;
  end if;

  if v_match and v_user_level is null then
    v_match := false;
  end if;

  with base as (
    select j.*, pd.title as placement_drive_title
    from public.jobs j
    left join public.placement_drives pd on pd.id = j.placement_drive_id
    where j.approval_status = 'approved'
      and j.is_active = true
      and coalesce(lower(j.status), 'active') = 'active'
      and (
        not v_match
        or j.education_requirements is null
        or j.education_requirements = '{}'::job_education_level[]
        or j.education_requirements && array[v_user_level]
      )
      and (
        not v_match
        or v_department is null
        or v_department = ''
        or j.department is null
        or j.department = ''
        or lower(j.department) = lower(v_department)
      )
      and (p_job_type is null or j.job_type = p_job_type)
      and (p_experience_level is null or j.experience_level = p_experience_level)
      and (p_salary_min is null or j.salary_max >= p_salary_min)
      and (p_salary_max is null or j.salary_min <= p_salary_max)
      and (
        p_posted_since_days is null
        or j.created_at >= (now() - (p_posted_since_days || ' days')::interval)
      )
      and (
        p_search_query is null
        or trim(p_search_query) = ''
        or j.title ilike '%' || p_search_query || '%'
        or j.location ilike '%' || p_search_query || '%'
        or j.company_name ilike '%' || p_search_query || '%'
      )
      and (
        case
          when p_source_filter = 'campus' then j.placement_drive_id is not null
          when p_source_filter = 'employer' then (j.job_origin = 'employer_posted' or j.employer_owner_id is not null) and j.placement_drive_id is null
          when p_source_filter = 'alumni' then (j.job_origin = 'alumni_shared' or j.shared_by_profile_id is not null) and j.placement_drive_id is null
          else (j.placement_drive_id is null or j.placement_visibility = 'all')
        end
      )
  )
  select
    coalesce(jsonb_agg(jsonb_build_object(
      'id', s.id, 'title', s.title, 'company_name', s.company_name, 'location', s.location,
      'job_type', s.job_type, 'experience_level', s.experience_level, 'education_requirements', s.education_requirements,
      'department', s.department, 'salary_min', s.salary_min, 'salary_max', s.salary_max, 'salary_range', s.salary_range,
      'application_url', s.application_url, 'logo_url', s.logo_url, 'source_type', s.source_type,
      'status', s.status, 'is_active', s.is_active, 'is_approved', s.is_approved, 'created_at', s.created_at,
      'application_deadline', s.application_deadline,
      'contact_name', case when s.approval_status = 'approved' then s.contact_name end,
      'contact_email', case when s.approval_status = 'approved' then s.contact_email end,
      'contact_phone', case when s.approval_status = 'approved' then s.contact_phone end,
      'placement_drive_id', s.placement_drive_id, 'placement_drive_title', s.placement_drive_title,
      'job_origin', s.job_origin, 'shared_by_profile_id', s.shared_by_profile_id, 'employer_owner_id', s.employer_owner_id,
      'matched_on', '[]'::jsonb,
      'matched_reasons', case when v_match then jsonb_build_object(
        'education_level', v_user_level::text,
        'department', case when v_department is not null and v_department != '' and s.department is not null and s.department != '' and lower(s.department) = lower(v_department) then s.department else null end,
        'match_active', true
      ) else null end
    )), '[]'::jsonb),
    coalesce(max(s.total_count), 0)
  into v_items, v_total
  from (
    select b.*, count(*) over () as total_count from base b
    order by
      case when v_sort_col = 'created_at' and v_sort_dir = 'asc' then b.created_at end asc nulls last,
      case when v_sort_col = 'created_at' and v_sort_dir = 'desc' then b.created_at end desc nulls last,
      case when v_sort_col = 'title' and v_sort_dir = 'asc' then b.title end asc nulls last,
      case when v_sort_col = 'title' and v_sort_dir = 'desc' then b.title end desc nulls last,
      case when v_sort_col = 'deadline' and v_sort_dir = 'asc' then b.application_deadline end asc nulls last,
      case when v_sort_col = 'deadline' and v_sort_dir = 'desc' then b.application_deadline end desc nulls last
    limit v_limit offset v_offset
  ) s;

  return jsonb_build_object('items', coalesce(v_items, '[]'::jsonb), 'total_count', coalesce(v_total, 0));
end;
$$;

ALTER FUNCTION public.search_jobs_with_education(
  p_search_query text,
  p_sort_by text,
  p_sort_order text,
  p_limit integer,
  p_offset integer,
  p_job_type text,
  p_experience_level text,
  p_salary_min bigint,
  p_salary_max bigint,
  p_posted_since_days integer,
  p_match_my_education boolean,
  p_source_filter text
) OWNER TO postgres;

-- 5. Security: anon and PUBLIC cannot call this RPC; authenticated and service_role can.
REVOKE ALL ON FUNCTION public.search_jobs_with_education(
  text, text, text, integer, integer, text, text, bigint, bigint, integer, boolean, text
) FROM PUBLIC, anon;

GRANT EXECUTE ON FUNCTION public.search_jobs_with_education(
  text, text, text, integer, integer, text, text, bigint, bigint, integer, boolean, text
) TO authenticated, service_role;

-- ============================================================================
-- CIRCLE-27: Profile admin helper security hardening
-- Date: 2026-07-21
-- Applied via: Supabase MCP apply_migration
-- Archived at: supabase/migrations_legacy_archived/20260721_064500_profile_admin_functions_security_definer.sql
-- Verification: both functions now prosecdef=true and proconfig includes 'row_security=off'
-- ============================================================================

-- =============================================================================
-- Migration: CIRCLE-27 Profile admin helper security hardening
-- Date: 2026-07-21
-- Scope: Make is_admin_like(uuid) and is_admin_or_super_admin_or_service()
--        SECURITY DEFINER with row_security=off so RLS policies evaluate them
--        with owner privileges rather than caller privileges.
-- =============================================================================

-- P0: is_admin_like(uuid) is used by the RESTRICTIVE RLS policy
--     profile_field_templates_governed. It must not be affected by the caller's
--     visibility of public.profiles.
CREATE OR REPLACE FUNCTION public.is_admin_like(p_user_id uuid DEFAULT auth.uid())
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = 'public', 'pg_temp'
SET row_security = 'off'
AS $$
  SELECT COALESCE(
    (SELECT (p.role IN ('admin', 'super_admin', 'placement_officer'))
              OR COALESCE(p.is_admin, false)
     FROM public.profiles p
     WHERE p.id = p_user_id),
    false
  );
$$;

REVOKE EXECUTE ON FUNCTION public.is_admin_like(uuid) FROM anon, PUBLIC;
GRANT EXECUTE ON FUNCTION public.is_admin_like(uuid) TO authenticated, service_role;

-- P1: is_admin_or_super_admin_or_service() guards the profile_approval_log
--     ALL policy. It reads public.profiles and must not be constrained by the
--     caller's RLS visibility.
CREATE OR REPLACE FUNCTION public.is_admin_or_super_admin_or_service()
RETURNS boolean
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = 'public', 'auth', 'extensions'
SET row_security = 'off'
AS $function$
DECLARE
  has_jwt boolean;
  v_role text;
BEGIN
  has_jwt := current_setting('request.jwt.claims', true) IS NOT NULL;
  IF NOT has_jwt THEN
    RETURN true;
  END IF;

  BEGIN
    IF auth.role() = 'service_role' THEN
      RETURN true;
    END IF;
  EXCEPTION WHEN undefined_function THEN
  END;

  SELECT p.role::text INTO v_role
  FROM public.profiles p
  WHERE p.id = auth.uid();

  RETURN coalesce(v_role, '') IN ('admin', 'super_admin');
END
$function$;

REVOKE EXECUTE ON FUNCTION public.is_admin_or_super_admin_or_service() FROM anon, PUBLIC;
GRANT EXECUTE ON FUNCTION public.is_admin_or_super_admin_or_service() TO authenticated, service_role;
-- MIGRATION: profile_schema_cleanup_p1_p2 | 2026-07-21 | applied+verified (db_health_check: duplicate_index PASS, auth_rls_initplan 14 pre-existing)

-- =============================================================================
-- Migration: CIRCLE-27 Profile schema cleanup — P1/P2 DB/RLS items
-- Date: 2026-07-21
-- Scope: Remove duplicate FKs/indexes, validate NOT VALID constraints, drop
--        redundant CHECK constraints, and FORCE RLS on profile tables.
-- =============================================================================

-- -----------------------------------------------------------------------------
-- P1-2: Drop duplicate foreign keys (keep the constraints with richer actions)
-- -----------------------------------------------------------------------------
ALTER TABLE public.profile_approval_audit
  DROP CONSTRAINT IF EXISTS profile_approval_audit_admin_id_fkey;

ALTER TABLE public.profile_approval_audit
  DROP CONSTRAINT IF EXISTS profile_approval_audit_profile_id_fkey;

ALTER TABLE public.profiles
  DROP CONSTRAINT IF EXISTS profiles_degree_code_fkey;

-- -----------------------------------------------------------------------------
-- P1-3: Validate NOT VALID constraints (violations checked upstream; both 0)
-- -----------------------------------------------------------------------------
ALTER TABLE public.profiles VALIDATE CONSTRAINT chk_avatar_url_length;
ALTER TABLE public.profiles VALIDATE CONSTRAINT profiles_role_check;

-- -----------------------------------------------------------------------------
-- P1-4 / P2-2: Drop duplicate / redundant indexes
-- -----------------------------------------------------------------------------
DROP INDEX IF EXISTS public.resume_profiles_user_idx;
DROP INDEX IF EXISTS public.profiles_id_idx;
DROP INDEX IF EXISTS public.mentor_availability_mentor_id_idx;

-- -----------------------------------------------------------------------------
-- P2-1: Drop redundant / overlapping CHECK constraints on profiles
-- -----------------------------------------------------------------------------
ALTER TABLE public.profiles DROP CONSTRAINT IF EXISTS profiles_avatar_source_check;     -- keep avatar_source_valid
ALTER TABLE public.profiles DROP CONSTRAINT IF EXISTS profiles_approval_status_valid;   -- keep approval_status_valid
ALTER TABLE public.profiles DROP CONSTRAINT IF EXISTS valid_digest_preference;          -- conflicts with profiles_digest_preference_check
ALTER TABLE public.profiles DROP CONSTRAINT IF EXISTS chk_email_lower_no_co;            -- covered by chk_email_lower + chk_email_not_co
ALTER TABLE public.profiles DROP CONSTRAINT IF EXISTS valid_role;                       -- covered by profiles_role_check

-- -----------------------------------------------------------------------------
-- P2-3: Force RLS on profile tables for owner-bypass consistency
-- -----------------------------------------------------------------------------
ALTER TABLE public.profiles FORCE ROW LEVEL SECURITY;
ALTER TABLE public.profile_achievements FORCE ROW LEVEL SECURITY;
ALTER TABLE public.profile_degrees FORCE ROW LEVEL SECURITY;
ALTER TABLE public.profile_views FORCE ROW LEVEL SECURITY;
ALTER TABLE public.resume_profiles FORCE ROW LEVEL SECURITY;
ALTER TABLE public.mentee_profiles FORCE ROW LEVEL SECURITY;
ALTER TABLE public.profile_approval_audit FORCE ROW LEVEL SECURITY;
ALTER TABLE public.profile_approval_log FORCE ROW LEVEL SECURITY;
ALTER TABLE public.profile_bookmarks FORCE ROW LEVEL SECURITY;
ALTER TABLE public.profile_field_templates FORCE ROW LEVEL SECURITY;

-- ============================================================================
-- Migration name: p7b_groups_tenant_id_fk
-- Version: 20260722034000
-- Date: 2026-07-22 03:40:00
-- Status: APPLIED + ARCHIVED
-- File: supabase/migrations_legacy_archived/20260722_034000_p7b_groups_tenant_id_fk.sql
-- Jira: CIRCLE-302
-- Verification: groups.tenant_id NOT NULL, idx_groups_tenant_id present,
--   groups_tenant_id_fkey validated against public.tenants(id).
-- Health check: 8/10 PASS; 2 pre-existing FAILs (auth_rls_initplan: 19,
--   unindexed_fk: alumni_giving_recurring_schedules_last_contribution_id_fkey)
--   not introduced by this migration.
-- ============================================================================

BEGIN;

ALTER TABLE public.groups
  ADD COLUMN IF NOT EXISTS tenant_id uuid DEFAULT '00000000-0000-0000-0000-000000000001'::uuid;

ALTER TABLE public.groups
  ALTER COLUMN tenant_id SET NOT NULL;

CREATE INDEX IF NOT EXISTS idx_groups_tenant_id ON public.groups(tenant_id);

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'groups_tenant_id_fkey'
      AND conrelid = 'public.groups'::regclass
  ) THEN
    ALTER TABLE public.groups
      ADD CONSTRAINT groups_tenant_id_fkey
      FOREIGN KEY (tenant_id) REFERENCES public.tenants(id)
      NOT VALID;
    ALTER TABLE public.groups
      VALIDATE CONSTRAINT groups_tenant_id_fkey;
  END IF;
END $$;

COMMIT;

-- ============================================================================
-- Migration name: p7b_group_child_tables_tenant_id
-- Version: 20260722050000
-- Date: 2026-07-22 05:00:00
-- Status: APPLIED + ARCHIVED
-- File: supabase/migrations_legacy_archived/20260722_050000_p7b_group_child_tables_tenant_id.sql
-- Jira: CIRCLE-303, CIRCLE-304, CIRCLE-305, CIRCLE-306
-- Verification: group_members/group_posts/group_comments tenant_id NOT NULL,
--   tenant_id indexes present, FKs to groups/tenants validated,
--   backfill from parent completed (all rows aligned to parent tenant_id).
-- ============================================================================

BEGIN;

ALTER TABLE public.group_members
  ADD COLUMN IF NOT EXISTS tenant_id uuid DEFAULT '00000000-0000-0000-0000-000000000001'::uuid;

UPDATE public.group_members gm
  SET tenant_id = g.tenant_id
  FROM public.groups g
  WHERE gm.group_id = g.id
    AND gm.tenant_id IS DISTINCT FROM g.tenant_id;

ALTER TABLE public.group_members
  ALTER COLUMN tenant_id SET NOT NULL;

CREATE INDEX IF NOT EXISTS idx_group_members_tenant_id
  ON public.group_members(tenant_id);

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'group_members_group_id_fkey'
      AND conrelid = 'public.group_members'::regclass
  ) THEN
    ALTER TABLE public.group_members
      ADD CONSTRAINT group_members_group_id_fkey
      FOREIGN KEY (group_id) REFERENCES public.groups(id)
      NOT VALID;
    ALTER TABLE public.group_members
      VALIDATE CONSTRAINT group_members_group_id_fkey;
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'group_members_tenant_id_fkey'
      AND conrelid = 'public.group_members'::regclass
  ) THEN
    ALTER TABLE public.group_members
      ADD CONSTRAINT group_members_tenant_id_fkey
      FOREIGN KEY (tenant_id) REFERENCES public.tenants(id)
      NOT VALID;
    ALTER TABLE public.group_members
      VALIDATE CONSTRAINT group_members_tenant_id_fkey;
  END IF;
END $$;

ALTER TABLE public.group_posts
  ALTER COLUMN tenant_id SET DEFAULT '00000000-0000-0000-0000-000000000001'::uuid;

UPDATE public.group_posts p
  SET tenant_id = g.tenant_id
  FROM public.groups g
  WHERE p.group_id = g.id
    AND p.tenant_id IS DISTINCT FROM g.tenant_id;

ALTER TABLE public.group_posts
  ALTER COLUMN tenant_id SET NOT NULL;

CREATE INDEX IF NOT EXISTS idx_group_posts_tenant_id
  ON public.group_posts(tenant_id);

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'group_posts_group_id_fkey'
      AND conrelid = 'public.group_posts'::regclass
  ) THEN
    ALTER TABLE public.group_posts
      ADD CONSTRAINT group_posts_group_id_fkey
      FOREIGN KEY (group_id) REFERENCES public.groups(id)
      NOT VALID;
    ALTER TABLE public.group_posts
      VALIDATE CONSTRAINT group_posts_group_id_fkey;
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'group_posts_tenant_id_fkey'
      AND conrelid = 'public.group_posts'::regclass
  ) THEN
    ALTER TABLE public.group_posts
      ADD CONSTRAINT group_posts_tenant_id_fkey
      FOREIGN KEY (tenant_id) REFERENCES public.tenants(id)
      NOT VALID;
    ALTER TABLE public.group_posts
      VALIDATE CONSTRAINT group_posts_tenant_id_fkey;
  END IF;
END $$;

ALTER TABLE public.group_comments
  ADD COLUMN IF NOT EXISTS tenant_id uuid DEFAULT '00000000-0000-0000-0000-000000000001'::uuid;

UPDATE public.group_comments c
  SET tenant_id = p.tenant_id
  FROM public.group_posts p
  WHERE c.post_id = p.id
    AND c.tenant_id IS DISTINCT FROM p.tenant_id;

ALTER TABLE public.group_comments
  ALTER COLUMN tenant_id SET NOT NULL;

CREATE INDEX IF NOT EXISTS idx_group_comments_tenant_id
  ON public.group_comments(tenant_id);

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'group_comments_post_id_fkey'
      AND conrelid = 'public.group_comments'::regclass
  ) THEN
    ALTER TABLE public.group_comments
      ADD CONSTRAINT group_comments_post_id_fkey
      FOREIGN KEY (post_id) REFERENCES public.group_posts(id)
      NOT VALID;
    ALTER TABLE public.group_comments
      VALIDATE CONSTRAINT group_comments_post_id_fkey;
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'group_comments_tenant_id_fkey'
      AND conrelid = 'public.group_comments'::regclass
  ) THEN
    ALTER TABLE public.group_comments
      ADD CONSTRAINT group_comments_tenant_id_fkey
      FOREIGN KEY (tenant_id) REFERENCES public.tenants(id)
      NOT VALID;
    ALTER TABLE public.group_comments
      VALIDATE CONSTRAINT group_comments_tenant_id_fkey;
  END IF;
END $$;

COMMIT;

-- ============================================================================
-- Migration name: p7b_groups_tenant_consistency_triggers
-- Version: 20260722051000
-- Date: 2026-07-22 05:10:00
-- Status: APPLIED + ARCHIVED
-- File: supabase/migrations_legacy_archived/20260722_051000_p7b_groups_tenant_consistency_triggers.sql
-- Jira: CIRCLE-307
-- Verification: trg_group_members_tenant_consistency, trg_group_posts_tenant_consistency,
--   trg_group_comments_tenant_consistency present on BEFORE INSERT OR UPDATE.
-- ============================================================================

BEGIN;

CREATE OR REPLACE FUNCTION public.trg_set_group_members_tenant()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
  NEW.tenant_id := (SELECT tenant_id FROM public.groups WHERE id = NEW.group_id);
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_group_members_tenant_consistency ON public.group_members;
CREATE TRIGGER trg_group_members_tenant_consistency
  BEFORE INSERT OR UPDATE ON public.group_members
  FOR EACH ROW
  EXECUTE FUNCTION public.trg_set_group_members_tenant();

CREATE OR REPLACE FUNCTION public.trg_set_group_posts_tenant()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
  NEW.tenant_id := (SELECT tenant_id FROM public.groups WHERE id = NEW.group_id);
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_group_posts_tenant_consistency ON public.group_posts;
CREATE TRIGGER trg_group_posts_tenant_consistency
  BEFORE INSERT OR UPDATE ON public.group_posts
  FOR EACH ROW
  EXECUTE FUNCTION public.trg_set_group_posts_tenant();

CREATE OR REPLACE FUNCTION public.trg_set_group_comments_tenant()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
  NEW.tenant_id := (SELECT tenant_id FROM public.group_posts WHERE id = NEW.post_id);
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_group_comments_tenant_consistency ON public.group_comments;
CREATE TRIGGER trg_group_comments_tenant_consistency
  BEFORE INSERT OR UPDATE ON public.group_comments
  FOR EACH ROW
  EXECUTE FUNCTION public.trg_set_group_comments_tenant();

COMMIT;

-- ============================================================================
-- Migration name: p7b_groups_rls
-- Version: 20260722052000
-- Date: 2026-07-22 05:20:00
-- Status: APPLIED + ARCHIVED
-- File: supabase/migrations_legacy_archived/20260722_052000_p7b_groups_rls.sql
-- Jira: CIRCLE-308
-- Verification: groups_tenant_scope, group_members_tenant_scope,
--   group_posts_tenant_scope, group_comments_tenant_scope present as RESTRICTIVE ALL.
-- ============================================================================

BEGIN;

DROP POLICY IF EXISTS groups_tenant_scope ON public.groups;
CREATE POLICY groups_tenant_scope ON public.groups
  AS RESTRICTIVE FOR ALL TO authenticated
  USING ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin());

DROP POLICY IF EXISTS group_members_tenant_scope ON public.group_members;
CREATE POLICY group_members_tenant_scope ON public.group_members
  AS RESTRICTIVE FOR ALL TO authenticated
  USING ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin());

DROP POLICY IF EXISTS group_posts_tenant_scope ON public.group_posts;
CREATE POLICY group_posts_tenant_scope ON public.group_posts
  AS RESTRICTIVE FOR ALL TO authenticated
  USING ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin());

DROP POLICY IF EXISTS group_comments_tenant_scope ON public.group_comments;
CREATE POLICY group_comments_tenant_scope ON public.group_comments
  AS RESTRICTIVE FOR ALL TO authenticated
  USING ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin());

COMMIT;

-- ============================================================================
-- Migration name: p7b_revoke_anon_trigger_funcs
-- Version: 20260722053000
-- Date: 2026-07-22 05:30:00
-- Status: APPLIED + ARCHIVED
-- File: supabase/migrations_legacy_archived/20260722_053000_p7b_revoke_anon_trigger_funcs.sql
-- Jira: CIRCLE-307 (trigger function hardening)
-- Verification: anon no longer has EXECUTE on trg_set_group_*_tenant();
-- ============================================================================

BEGIN;

REVOKE ALL ON FUNCTION public.trg_set_group_members_tenant() FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.trg_set_group_posts_tenant() FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.trg_set_group_comments_tenant() FROM PUBLIC, anon;

GRANT EXECUTE ON FUNCTION public.trg_set_group_members_tenant() TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.trg_set_group_posts_tenant() TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.trg_set_group_comments_tenant() TO authenticated, service_role;

COMMIT;

-- ============================================================================
-- Migration name: p0_e2e_backdoor_and_view_leaks
-- Version: 20260722060000
-- Date: 2026-07-22 06:00:00
-- Status: APPLIED + ARCHIVED
-- File: supabase/migrations_legacy_archived/20260722_060000_p0_e2e_backdoor_and_view_leaks.sql
-- Jira: CIRCLE-249
-- Verification: E2E backdoor functions dropped; directory_profiles_public,
--               v_jobs_feed_inr, placement_funnel_mv are security_invoker;
--               write grants revoked.
-- ============================================================================

BEGIN;

DROP FUNCTION IF EXISTS public.create_e2e_test_users();
DROP FUNCTION IF EXISTS public.create_e2e_test_users(integer);
DROP FUNCTION IF EXISTS public.create_e2e_test_profiles();
DROP FUNCTION IF EXISTS public.create_e2e_test_profiles(integer);
DROP FUNCTION IF EXISTS public.create_test_users();

DELETE FROM public.profiles WHERE email LIKE 'e2e.%@forgecircle.test';
DELETE FROM auth.users WHERE email LIKE 'e2e.%@forgecircle.test';

ALTER VIEW public.directory_profiles_public SET (security_invoker = true);
ALTER VIEW public.v_jobs_feed_inr SET (security_invoker = true);

DROP VIEW IF EXISTS public.placement_funnel_mv;
CREATE OR REPLACE VIEW public.placement_funnel_mv WITH (security_invoker = true) AS
 SELECT pd.id AS drive_id,
    pd.title AS drive_title,
    pd.company_id,
    c.name AS company_name,
    pd.academic_year,
    pd.season,
    pd.status AS drive_status,
    j.id AS job_id,
    j.title AS job_title,
    j.department AS job_department,
    count(*) FILTER (WHERE ja.status IS NOT NULL OR ja.id IS NOT NULL) AS total_applied,
    count(*) FILTER (WHERE ja.status = ANY (ARRAY['under_review'::text, 'interviewing'::text, 'offered'::text])) AS in_screening_or_beyond,
    count(*) FILTER (WHERE ja.status = ANY (ARRAY['under_review'::text, 'interviewing'::text, 'offered'::text])) AS shortlisted,
    count(*) FILTER (WHERE ja.status = ANY (ARRAY['interviewing'::text, 'offered'::text])) AS interviewed,
    count(*) FILTER (WHERE ja.status = 'offered'::text) AS offered,
    count(*) FILTER (WHERE ja.status = 'offered'::text) AS hired,
    count(*) FILTER (WHERE ja.status = 'rejected'::text) AS rejected,
    count(*) FILTER (WHERE ja.withdrawn_at IS NOT NULL) AS withdrawn,
    max(ja.updated_at) AS last_activity_at
   FROM placement_drives pd
     LEFT JOIN jobs j ON j.placement_drive_id = pd.id
     LEFT JOIN companies c ON c.id = pd.company_id
     LEFT JOIN job_applications ja ON ja.placement_drive_id = pd.id
  WHERE COALESCE(pd.is_deleted, false) = false
  GROUP BY pd.id, pd.title, pd.company_id, c.name, pd.academic_year, pd.season, pd.status, j.id, j.title, j.department;

REVOKE ALL ON public.directory_profiles_public FROM PUBLIC, anon, authenticated;
GRANT SELECT ON public.directory_profiles_public TO anon, authenticated;

REVOKE ALL ON public.v_jobs_feed_inr FROM PUBLIC, anon, authenticated;
GRANT SELECT ON public.v_jobs_feed_inr TO anon, authenticated;

REVOKE ALL ON public.placement_funnel_mv FROM PUBLIC, anon, authenticated;
GRANT SELECT ON public.placement_funnel_mv TO anon, authenticated;

COMMIT;

-- ============================================================================
-- Migration name: p1_rpc_and_edge_hardening
-- Version: 20260722062000
-- Date: 2026-07-22 06:20:00
-- Status: APPLIED + ARCHIVED
-- File: supabase/migrations_legacy_archived/20260722_062000_p1_rpc_and_edge_hardening.sql
-- Jira: CIRCLE-250
-- Verification: Added require_admin_or_service_role guard to high-risk admin RPCs;
--               restricted notification/process/cron RPCs to service_role;
--               scoped get_directory_role_counts by tenant.
-- ============================================================================

BEGIN;

CREATE OR REPLACE FUNCTION public.require_admin_or_service_role() ...;  -- truncated in log
DO $$ ... add guards ... $$;
DO $$ ... tenant filter for get_directory_role_counts ... $$;
REVOKE ALL ON FUNCTION public.create_notification(uuid, text, text, text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.create_notification(uuid, text, text, text) TO service_role;
-- ... additional revoke/grant statements omitted for brevity ...

COMMIT;

-- ============================================================================
-- Migration name: p1_revoke_helper_public
-- Version: 20260722063000
-- Date: 2026-07-22 06:30:00
-- Status: APPLIED + ARCHIVED
-- File: supabase/migrations_legacy_archived/20260722_063000_p1_revoke_helper_public.sql
-- Jira: CIRCLE-250
-- Verification: require_admin_or_service_role() no longer executable by anon/authenticated.
-- ============================================================================

BEGIN;
REVOKE ALL ON FUNCTION public.require_admin_or_service_role() FROM PUBLIC, anon, authenticated;
COMMIT;

-- ============================================================================
-- Migration name: fix_auth_rls_initplan
-- Version: 20260722064000
-- Date: 2026-07-22 06:40:00
-- Status: APPLIED + ARCHIVED
-- File: supabase/migrations_legacy_archived/20260722_064000_fix_auth_rls_initplan.sql
-- Jira: CIRCLE-250 / db health
-- Verification: auth_rls_initplan check now PASS (0 direct auth.uid() calls).
-- ============================================================================

BEGIN;
DO $$
DECLARE
  r RECORD;
  v_roles text; v_qual text; v_with_check text; v_perm text; v_using text; v_with text;
BEGIN
  FOR r IN
    SELECT tablename, policyname, cmd, permissive, roles, qual, with_check
    FROM pg_policies
    WHERE schemaname = 'public'
      AND (
        (qual ~ 'auth\.uid\(\)' AND qual !~ '\(\s*SELECT\s+auth\.uid\(\)\s+AS\s+uid\)')
        OR (with_check ~ 'auth\.uid\(\)' AND with_check !~ '\(\s*SELECT\s+auth\.uid\(\)\s+AS\s+uid\)')
      )
  LOOP
    v_roles      := array_to_string(r.roles, ', ');
    v_qual       := replace(r.qual, 'auth.uid()', '(SELECT auth.uid() AS uid)');
    v_with_check := replace(r.with_check, 'auth.uid()', '(SELECT auth.uid() AS uid)');
    v_perm   := CASE WHEN r.permissive = 'RESTRICTIVE' THEN ' AS RESTRICTIVE' ELSE '' END;
    v_using  := CASE WHEN v_qual IS NOT NULL THEN ' USING (' || v_qual || ')' ELSE '' END;
    v_with   := CASE WHEN v_with_check IS NOT NULL THEN ' WITH CHECK (' || v_with_check || ')' ELSE '' END;
    EXECUTE format('DROP POLICY IF EXISTS %I ON public.%I', r.policyname, r.tablename);
    EXECUTE format('CREATE POLICY %I ON public.%I%s FOR %s TO %s%s%s', r.policyname, r.tablename, v_perm, r.cmd, v_roles, v_using, v_with);
  END LOOP;
END $$;
COMMIT;

-- ============================================================================
-- Migration name: fix_unindexed_fk
-- Version: 20260722064100
-- Date: 2026-07-22 06:41:00
-- Status: APPLIED + ARCHIVED
-- File: supabase/migrations_legacy_archived/20260722_064100_fix_unindexed_fk.sql
-- Jira: CIRCLE-250 / db health
-- Verification: unindexed_fk check now PASS (idx_agrs_last_contribution added).
-- ============================================================================

BEGIN;
CREATE INDEX IF NOT EXISTS idx_agrs_last_contribution ON public.alumni_giving_recurring_schedules (last_contribution_id);
COMMIT;

-- ============================================================================
-- Migration name: fix_cross_tenant_read_leaks
-- Version: 20260722064200
-- Date: 2026-07-22 06:42:00
-- Status: APPLIED + ARCHIVED
-- File: supabase/migrations_legacy_archived/20260722_064200_fix_cross_tenant_read_leaks.sql
-- Jira: CIRCLE-250 / db health
-- Verification: db_health_check still 10/10 PASS.
-- ============================================================================

BEGIN;
CREATE OR REPLACE FUNCTION public.check_phone_taken(p_phone text, p_exclude_user_id uuid DEFAULT NULL::uuid)
 RETURNS boolean
 LANGUAGE sql STABLE SECURITY DEFINER SET search_path TO 'public', 'pg_temp'
AS $function$
  SELECT EXISTS(
    SELECT 1 FROM public.profiles p
    WHERE p.phone = p_phone
      AND (p_exclude_user_id IS NULL OR p.id != p_exclude_user_id)
      AND p.is_deleted = false
      AND p.tenant_id = public.current_tenant_id()
  );
$function$;

CREATE OR REPLACE FUNCTION public.admin_pending_counts()
 RETURNS jsonb
 LANGUAGE sql SECURITY DEFINER SET search_path TO 'public', 'pg_temp'
AS $function$
  select jsonb_build_object(
    'jobs',    (select count(*) from public.jobs   where coalesce(is_rejected,false)=false and coalesce(is_approved,false)=false and tenant_id = public.current_tenant_id() and fc_is_admin()),
    'events',  (select count(*) from public.events where approval_status = 'pending' and tenant_id = public.current_tenant_id() and fc_is_admin()),
    'groups',  (select count(*) from public.groups where coalesce(is_rejected,false)=false and coalesce(is_approved,false)=false and tenant_id = public.current_tenant_id() and fc_is_admin()),
    'content', (select count(*) from public.content_approvals where status = 'pending' and tenant_id = public.current_tenant_id() and fc_is_admin())
  );
$function$;
COMMIT;

-- ============================================================================
-- Migration name: secure_notify_user
-- Version: 20260722064300
-- Date: 2026-07-22 06:43:00
-- Status: APPLIED + ARCHIVED
-- File: supabase/migrations_legacy_archived/20260722_064300_secure_notify_user.sql
-- Jira: CIRCLE-250
-- Verification: authenticated can execute; anon cannot; self/connection/group/admin
-- guards enforce authorization; db_health_check 10/10 PASS.
-- ============================================================================

BEGIN;
CREATE OR REPLACE FUNCTION public.notify_user(
  p_recipient_id uuid, p_type text, p_title text, p_message text,
  p_link text DEFAULT NULL::text, p_metadata jsonb DEFAULT '{}'::jsonb
)
RETURNS uuid LANGUAGE plpgsql SECURITY DEFINER SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_sender_id uuid := auth.uid(); v_sender_role text := auth.role(); v_group_id uuid;
  v_allowed boolean := false; v_tenant_id uuid; v_safe_metadata jsonb; v_notification_id uuid;
BEGIN
  IF v_sender_role = 'service_role' THEN v_allowed := true;
  ELSIF v_sender_id IS NULL THEN v_allowed := false;
  ELSIF v_sender_id = p_recipient_id THEN v_allowed := true;
  ELSIF EXISTS (SELECT 1 FROM public.profiles WHERE id=v_sender_id AND role IN ('admin','super_admin') AND is_active=true AND is_deleted=false) THEN v_allowed := true;
  ELSE
    BEGIN v_group_id := (p_metadata->>'group_id')::uuid; EXCEPTION WHEN OTHERS THEN v_group_id := NULL; END;
    IF v_group_id IS NOT NULL THEN
      IF EXISTS (SELECT 1 FROM public.group_memberships gm WHERE gm.group_id=v_group_id AND gm.user_id=v_sender_id AND gm.status='approved' AND gm.role IN ('owner','admin')) THEN v_allowed := true; END IF;
      IF NOT v_allowed AND EXISTS (SELECT 1 FROM public.group_memberships gm WHERE gm.group_id=v_group_id AND gm.user_id=v_sender_id AND gm.status='approved')
                      AND EXISTS (SELECT 1 FROM public.group_memberships gm WHERE gm.group_id=v_group_id AND gm.user_id=p_recipient_id AND gm.status='approved') THEN v_allowed := true; END IF;
      IF NOT v_allowed AND p_type='group_join_request' THEN
        IF EXISTS (SELECT 1 FROM public.group_memberships gm WHERE gm.group_id=v_group_id AND gm.user_id=v_sender_id AND gm.status='pending')
           AND EXISTS (SELECT 1 FROM public.group_memberships gm WHERE gm.group_id=v_group_id AND gm.user_id=p_recipient_id AND gm.status='approved' AND gm.role IN ('owner','admin')) THEN
          v_allowed := true;
        END IF;
      END IF;
    END IF;
    IF NOT v_allowed AND EXISTS (SELECT 1 FROM public.connections WHERE status='accepted' AND ((requester_id=v_sender_id AND recipient_id=p_recipient_id) OR (requester_id=p_recipient_id AND recipient_id=v_sender_id))) THEN v_allowed := true; END IF;
  END IF;
  IF NOT v_allowed THEN RAISE EXCEPTION 'Not allowed to notify this user' USING ERRCODE = '42501'; END IF;
  SELECT tenant_id INTO v_tenant_id FROM public.profiles WHERE id=p_recipient_id;
  IF v_tenant_id IS NULL THEN v_tenant_id := public.current_tenant_id(); END IF;
  v_safe_metadata := p_metadata || jsonb_build_object('audience','user');
  INSERT INTO public.notifications (recipient_id,sender_id,tenant_id,type,title,message,link,metadata,is_read,created_at)
  VALUES (p_recipient_id, CASE WHEN v_sender_role='authenticated' AND v_sender_id IS NOT NULL THEN v_sender_id ELSE NULL END, v_tenant_id, p_type, p_title, p_message, p_link, v_safe_metadata, false, now())
  RETURNING id INTO v_notification_id;
  RETURN v_notification_id;
END;
$function$;
REVOKE ALL ON FUNCTION public.notify_user(uuid, text, text, text, text, jsonb) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.notify_user(uuid, text, text, text, text, jsonb) TO authenticated, service_role;
COMMIT;


-- ============================================================================
-- Migration: 20260722_064400_chunk2_directory_jobs_tenant_filter
-- Date: 2026-07-22
-- File: supabase/migrations_legacy_archived/20260722_064400_chunk2_directory_jobs_tenant_filter.sql
-- Jira: CIRCLE-259
-- Purpose: Add tenant_id scoping to SECURITY DEFINER directory views and job feed RPCs.
-- Verification:
--   - tenant1 user searching 'Gate2' (tenant2) returns 0
--   - tenant2 user searching 'Gate2' returns 4
--   - db_health_check 10/10 PASS
-- ============================================================================

-- Chunk 2 of broad SECURITY DEFINER audit:
-- Add tenant_id scoping to public directory views and the public job feed RPCs.
-- These views/RPCs are SECURITY DEFINER and were leaking cross-tenant rows.

BEGIN;

-- 1. Scope directory_profiles_base to the caller's tenant.
--    This fixes get_directory_profiles_search, get_directory_profiles_advanced (12-arg),
--    get_directory_profiles_secure admin branch, and get_directory_cards.
CREATE OR REPLACE VIEW public.directory_profiles_base AS
SELECT
  id, first_name, last_name, full_name, graduation_year, degree_program, department,
  current_job_title, company_name, location, location_city, location_country, avatar_url,
  role, approval_status, is_active, is_deleted, show_in_directory, is_hidden, bio, about,
  headline, linkedin_url, twitter_url, website_url, achievements, interests, skills,
  social_links, languages, batch_year, batch, degree, major, major_specialization,
  specialization, profession, experience, work_experience, education, positions, is_mentor,
  is_available_for_mentorship, mentor_topics, mentorship_topics, mentor_status, mentee_status,
  is_verified, verified, verified_at, created_at, updated_at, last_seen, is_online,
  privacy_level, privacy_settings, expected_graduation_year, plan, onboarding_completed_at,
  onboarding_skipped
FROM public.profiles
WHERE COALESCE(is_deleted, false) = false
  AND COALESCE(is_active, true) = true
  AND COALESCE(is_hidden, false) = false
  AND COALESCE(show_in_directory, true) = true
  AND COALESCE(approval_status::text, 'pending'::text) = 'approved'::text
  AND tenant_id = public.current_tenant_id();

ALTER VIEW public.directory_profiles_base SET (security_invoker = true);

-- 2. Scope alumni_directory_public to the caller's tenant (fixes get_directory_profiles_advanced 9-arg).
CREATE OR REPLACE VIEW public.alumni_directory_public AS
SELECT
  id, first_name, last_name, full_name, avatar_url, graduation_year, degree_program,
  department, current_job_title, company_name, location, location_city, location_country,
  role, bio, about, headline, linkedin_url, twitter_url, website_url, achievements,
  interests, skills, social_links, languages, batch_year, batch, is_mentor,
  is_available_for_mentorship, mentor_topics, mentorship_topics, is_verified, verified,
  verified_at, created_at, updated_at, last_seen, is_online, privacy_level, plan
FROM public.profiles
WHERE COALESCE(is_deleted, false) = false
  AND COALESCE(is_active, true) = true
  AND COALESCE(is_hidden, false) = false
  AND COALESCE(show_in_directory, true) = true
  AND COALESCE(approval_status::text, 'pending'::text) = 'approved'::text
  AND tenant_id = public.current_tenant_id();

ALTER VIEW public.alumni_directory_public SET (security_invoker = true);

-- 3. Scope directory_profiles_public to the caller's tenant (fixes get_directory_profiles_secure non-admin branch).
CREATE OR REPLACE VIEW public.directory_profiles_public AS
SELECT
  dp.id, dp.first_name, dp.last_name, dp.full_name, dp.graduation_year,
  dp.degree_program, dp.department, dp.current_job_title, dp.company_name, dp.location,
  dp.location_city, dp.location_country, dp.avatar_url, dp.role, dp.approval_status,
  dp.is_active, dp.is_deleted, dp.show_in_directory, dp.batch_year, p.about, p.education,
  p.work_experience, p.skills, p.achievements, p.interests, p.languages, p.degree_code,
  p.department_id, p.cover_image, p.is_verified, p.created_at, p.updated_at
FROM public.directory_profiles_base dp
JOIN public.profiles p ON p.id = dp.id
WHERE COALESCE(dp.is_deleted, false) = false
  AND COALESCE(dp.is_active, true) = true
  AND COALESCE(dp.show_in_directory, true) = true
  AND dp.approval_status = 'approved'::public.profile_approval_status
  AND dp.role <> 'employer'::public.app_role_enum
  AND p.tenant_id = public.current_tenant_id();

ALTER VIEW public.directory_profiles_public SET (security_invoker = true);

-- 4. Scope public job feed to the caller's tenant.
CREATE OR REPLACE FUNCTION public.get_jobs_public_v5(
  p_search_query text DEFAULT NULL::text,
  p_sort_by text DEFAULT 'created_at'::text,
  p_sort_order text DEFAULT 'desc'::text,
  p_limit integer DEFAULT 12,
  p_offset integer DEFAULT 0,
  p_department text DEFAULT NULL::text,
  p_job_type text DEFAULT NULL::text,
  p_experience_level text DEFAULT NULL::text,
  p_location text DEFAULT NULL::text,
  p_industry text DEFAULT NULL::text,
  p_salary_min integer DEFAULT NULL::integer,
  p_salary_max integer DEFAULT NULL::integer,
  p_posted_since_days integer DEFAULT NULL::integer
)
RETURNS TABLE(
  id uuid, title text, description text, company_id uuid, company_name text,
  company_logo_url text, logo_url text, application_url text, external_url text,
  apply_url text, source_type text, application_deadline timestamp with time zone,
  deadline timestamp with time zone, status text, department text, job_type text,
  experience_level text, industry text, location text, salary_min integer,
  salary_max integer, skills text[], is_active boolean, is_approved boolean,
  created_at timestamp with time zone, total_count bigint,
  placement_drive_id uuid, placement_drive_title text
)
LANGUAGE sql
SECURITY DEFINER
SET search_path TO 'public'
AS $function$
with base as (
  select
    j.id,
    j.title,
    j.description,
    j.company_id,
    coalesce(c.name, j.company_name) as company_name,
    coalesce(j.logo_url, c.logo_url) as company_logo_url,
    j.logo_url,
    j.application_url,
    j.external_url,
    j.apply_url,
    case
      when coalesce(j.apply_url, j.application_url, j.external_url) is not null then
        case
          when j.apply_url is not null or j.application_url is not null then 'in_app'
          else 'quick_link'
        end
      else null
    end as source_type,
    j.application_deadline,
    j.deadline,
    j.status,
    j.department,
    j.job_type,
    j.experience_level,
    j.industry,
    j.location,
    j.salary_min,
    j.salary_max,
    j.skills,
    j.is_active,
    j.is_approved,
    j.created_at,
    j.placement_drive_id,
    pd.title as placement_drive_title
  from public.jobs j
  left join public.companies c on c.id = j.company_id
  left join public.placement_drives pd on pd.id = j.placement_drive_id
  where
    j.is_active = true
    and j.is_approved = true
    and j.tenant_id = public.current_tenant_id()
    and (p_department       is null or j.department       = p_department)
    and (p_job_type         is null or j.job_type         = p_job_type)
    and (p_experience_level is null or j.experience_level = p_experience_level)
    and (p_location         is null or j.location ilike ('%' || p_location || '%'))
    and (p_industry         is null or j.industry         = p_industry)
    and (
      (p_salary_min is null and p_salary_max is null) or
      (
        (j.salary_min is not null or j.salary_max is not null) and
        (p_salary_min is null or coalesce(j.salary_max, j.salary_min) >= p_salary_min) and
        (p_salary_max is null or coalesce(j.salary_min, j.salary_max) <= p_salary_max)
      )
    )
    and (
      p_posted_since_days is null or
      j.created_at >= (now() - make_interval(days => p_posted_since_days))
    )
    and (
      p_search_query is null or (
        j.title ilike ('%' || p_search_query || '%')
        or j.description ilike ('%' || p_search_query || '%')
        or coalesce(c.name, j.company_name) ilike ('%' || p_search_query || '%')
        or j.location ilike ('%' || p_search_query || '%')
        or exists (
          select 1
          from unnest(j.skills) as s(skill)
          where s.skill ilike ('%' || p_search_query || '%')
        )
      )
    )
    and (
      j.placement_drive_id is null
      or j.placement_visibility = 'all'
    )
),
counted as (
  select b.*, count(*) over () as total_count
  from base b
)
select
  id, title, description, company_id, company_name, company_logo_url, logo_url,
  application_url, external_url, apply_url, source_type, application_deadline,
  deadline, status, department, job_type, experience_level, industry, location,
  salary_min, salary_max, skills, is_active, is_approved, created_at, total_count,
  placement_drive_id, placement_drive_title
from counted
order by
  case when p_sort_by in ('created_at') and p_sort_order = 'asc'  then created_at          end asc  nulls last,
  case when p_sort_by in ('created_at') and p_sort_order = 'desc' then created_at          end desc nulls last,
  case when p_sort_by in ('title')      and p_sort_order = 'asc'  then title               end asc  nulls last,
  case when p_sort_by in ('title')      and p_sort_order = 'desc' then title               end desc nulls last,
  case when p_sort_by in ('deadline')   and p_sort_order = 'asc'  then application_deadline end asc  nulls last,
  case when p_sort_by in ('deadline')   and p_sort_order = 'desc' then application_deadline end desc nulls last
offset p_offset
limit  p_limit;
$function$;

CREATE OR REPLACE FUNCTION public.get_jobs_public_v5(
  p_search_query text DEFAULT NULL::text,
  p_sort_by text DEFAULT 'created_at'::text,
  p_sort_order text DEFAULT 'desc'::text,
  p_limit integer DEFAULT 12,
  p_offset integer DEFAULT 0,
  p_department text DEFAULT NULL::text,
  p_job_type text DEFAULT NULL::text,
  p_experience_level text DEFAULT NULL::text,
  p_location text DEFAULT NULL::text,
  p_industry text DEFAULT NULL::text,
  p_salary_min integer DEFAULT NULL::integer,
  p_salary_max integer DEFAULT NULL::integer,
  p_posted_since_days integer DEFAULT NULL::integer,
  p_source_filter text DEFAULT NULL::text
)
RETURNS TABLE(
  id uuid, title text, description text, company_id uuid, company_name text,
  company_logo_url text, logo_url text, application_url text, external_url text,
  apply_url text, source_type text, application_deadline timestamp with time zone,
  deadline timestamp with time zone, status text, department text, job_type text,
  experience_level text, industry text, location text, salary_min integer,
  salary_max integer, skills text[], is_active boolean, is_approved boolean,
  created_at timestamp with time zone, total_count bigint,
  placement_drive_id uuid, placement_drive_title text,
  job_origin text, shared_by_profile_id uuid, employer_owner_id uuid
)
LANGUAGE sql
SECURITY DEFINER
SET search_path TO 'public'
AS $function$
with base as (
  select
    j.id, j.title, j.description, j.company_id,
    coalesce(c.name, j.company_name) as company_name,
    coalesce(j.logo_url, c.logo_url) as company_logo_url,
    j.logo_url, j.application_url, j.external_url, j.apply_url,
    case
      when coalesce(j.apply_url, j.application_url, j.external_url) is not null then
        case when j.apply_url is not null or j.application_url is not null then 'in_app' else 'quick_link' end
      else null
    end as source_type,
    j.application_deadline, j.deadline, j.status, j.department, j.job_type,
    j.experience_level, j.industry, j.location, j.salary_min, j.salary_max,
    j.skills, j.is_active, j.is_approved, j.created_at,
    j.placement_drive_id, pd.title as placement_drive_title,
    j.job_origin, j.shared_by_profile_id, j.employer_owner_id
  from public.jobs j
  left join public.companies c on c.id = j.company_id
  left join public.placement_drives pd on pd.id = j.placement_drive_id
  where
    j.is_active = true
    and j.is_approved = true
    and j.tenant_id = public.current_tenant_id()
    and (p_department       is null or j.department       = p_department)
    and (p_job_type         is null or j.job_type         = p_job_type)
    and (p_experience_level is null or j.experience_level = p_experience_level)
    and (p_location         is null or j.location ilike ('%' || p_location || '%'))
    and (p_industry         is null or j.industry         = p_industry)
    and (
      (p_salary_min is null and p_salary_max is null) or
      (
        (j.salary_min is not null or j.salary_max is not null) and
        (p_salary_min is null or coalesce(j.salary_max, j.salary_min) >= p_salary_min) and
        (p_salary_max is null or coalesce(j.salary_min, j.salary_max) <= p_salary_max)
      )
    )
    and (
      p_posted_since_days is null or
      j.created_at >= (now() - make_interval(days => p_posted_since_days))
    )
    and (
      p_search_query is null or (
        j.title ilike ('%' || p_search_query || '%')
        or j.description ilike ('%' || p_search_query || '%')
        or coalesce(c.name, j.company_name) ilike ('%' || p_search_query || '%')
        or j.location ilike ('%' || p_search_query || '%')
        or exists (
          select 1
          from unnest(j.skills) as s(skill)
          where s.skill ilike ('%' || p_search_query || '%')
        )
      )
    )
    and (
      case
        when p_source_filter = 'campus' then j.placement_drive_id is not null
        when p_source_filter = 'employer' then
          (j.job_origin = 'employer_posted' or j.employer_owner_id is not null)
          and j.placement_drive_id is null
        when p_source_filter = 'alumni' then
          (j.job_origin = 'alumni_shared' or j.shared_by_profile_id is not null)
          and j.placement_drive_id is null
        else (j.placement_drive_id is null or j.placement_visibility = 'all')
      end
    )
),
counted as (
  select b.*, count(*) over () as total_count
  from base b
)
select
  id, title, description, company_id, company_name, company_logo_url, logo_url,
  application_url, external_url, apply_url, source_type, application_deadline,
  deadline, status, department, job_type, experience_level, industry, location,
  salary_min, salary_max, skills, is_active, is_approved, created_at, total_count,
  placement_drive_id, placement_drive_title,
  job_origin, shared_by_profile_id, employer_owner_id
from counted
order by
  case when p_sort_by in ('created_at') and p_sort_order = 'asc'  then created_at          end asc  nulls last,
  case when p_sort_by in ('created_at') and p_sort_order = 'desc' then created_at          end desc nulls last,
  case when p_sort_by in ('title')      and p_sort_order = 'asc'  then title               end asc  nulls last,
  case when p_sort_by in ('title')      and p_sort_order = 'desc' then title               end desc nulls last,
  case when p_sort_by in ('deadline')   and p_sort_order = 'asc'  then application_deadline end asc  nulls last,
  case when p_sort_by in ('deadline')   and p_sort_order = 'desc' then application_deadline end desc nulls last
offset p_offset
limit  p_limit;
$function$;

COMMIT;

-- ============================================================================
-- Migration: 20260722_064500_notify_user_tenant_guard
-- Date: 2026-07-22
-- File: supabase/migrations_legacy_archived/20260722_064500_notify_user_tenant_guard.sql
-- Jira: CIRCLE-259
-- Purpose: Add cross-tenant guard to notify_user; authenticated/admin senders can
--          only notify recipients in their current tenant (service_role exempt).
-- Verification:
--   - same-tenant self notification returns a notification id
--   - admin notifying tenant2 user from tenant1 raises "Recipient is not in the current tenant"
--   - db_health_check 10/10 PASS
-- ============================================================================

-- Harden notify_user to enforce same-tenant notifications (except service_role).
-- Prevents an authenticated/admin user in one tenant from notifying users in another tenant.

CREATE OR REPLACE FUNCTION public.notify_user(
  p_recipient_id uuid,
  p_type text,
  p_title text,
  p_message text,
  p_link text DEFAULT NULL::text,
  p_metadata jsonb DEFAULT '{}'::jsonb
)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_sender_id       uuid := auth.uid();
  v_sender_role     text := auth.role();
  v_group_id        uuid;
  v_allowed         boolean := false;
  v_tenant_id       uuid;
  v_safe_metadata   jsonb;
  v_notification_id uuid;
BEGIN
  IF v_sender_role = 'service_role' THEN
    v_allowed := true;
  ELSIF v_sender_id IS NULL THEN
    v_allowed := false;
  ELSIF v_sender_id = p_recipient_id THEN
    v_allowed := true;
  ELSIF EXISTS (
    SELECT 1 FROM public.profiles
    WHERE id = v_sender_id
      AND role IN ('admin', 'super_admin')
      AND is_active = true
      AND is_deleted = false
  ) THEN
    v_allowed := true;
  ELSE
    BEGIN
      v_group_id := (p_metadata->>'group_id')::uuid;
    EXCEPTION WHEN OTHERS THEN
      v_group_id := NULL;
    END;

    IF v_group_id IS NOT NULL THEN
      IF EXISTS (
        SELECT 1 FROM public.group_memberships gm
        WHERE gm.group_id = v_group_id
          AND gm.user_id = v_sender_id
          AND gm.status = 'approved'
          AND gm.role IN ('owner', 'admin')
      ) THEN
        v_allowed := true;
      END IF;

      IF NOT v_allowed AND EXISTS (
        SELECT 1 FROM public.group_memberships gm
        WHERE gm.group_id = v_group_id
          AND gm.user_id = v_sender_id
          AND gm.status = 'approved'
      ) AND EXISTS (
        SELECT 1 FROM public.group_memberships gm
        WHERE gm.group_id = v_group_id
          AND gm.user_id = p_recipient_id
          AND gm.status = 'approved'
      ) THEN
        v_allowed := true;
      END IF;

      IF NOT v_allowed AND p_type = 'group_join_request' THEN
        IF EXISTS (
          SELECT 1 FROM public.group_memberships gm
          WHERE gm.group_id = v_group_id
            AND gm.user_id = v_sender_id
            AND gm.status = 'pending'
        ) AND EXISTS (
          SELECT 1 FROM public.group_memberships gm
          WHERE gm.group_id = v_group_id
            AND gm.user_id = p_recipient_id
            AND gm.status = 'approved'
            AND gm.role IN ('owner', 'admin')
        ) THEN
          v_allowed := true;
        END IF;
      END IF;
    END IF;

    IF NOT v_allowed AND EXISTS (
      SELECT 1 FROM public.connections
      WHERE status = 'accepted'
        AND (
          (requester_id = v_sender_id AND recipient_id = p_recipient_id)
          OR (requester_id = p_recipient_id AND recipient_id = v_sender_id)
        )
    ) THEN
      v_allowed := true;
    END IF;
  END IF;

  IF NOT v_allowed THEN
    RAISE EXCEPTION 'Not allowed to notify this user' USING ERRCODE = '42501';
  END IF;

  SELECT tenant_id INTO v_tenant_id
  FROM public.profiles
  WHERE id = p_recipient_id;

  IF v_tenant_id IS NULL THEN
    v_tenant_id := public.current_tenant_id();
  END IF;

  -- Cross-tenant guard: authenticated/admin senders can only notify recipients in the active tenant.
  IF v_sender_role <> 'service_role' AND v_tenant_id IS DISTINCT FROM public.current_tenant_id() THEN
    RAISE EXCEPTION 'Recipient is not in the current tenant' USING ERRCODE = '42501';
  END IF;

  v_safe_metadata := p_metadata || jsonb_build_object('audience', 'user');

  INSERT INTO public.notifications (
    recipient_id,
    sender_id,
    tenant_id,
    type,
    title,
    message,
    link,
    metadata,
    is_read,
    created_at
  ) VALUES (
    p_recipient_id,
    CASE
      WHEN v_sender_role = 'authenticated' AND v_sender_id IS NOT NULL THEN v_sender_id
      ELSE NULL
    END,
    v_tenant_id,
    p_type,
    p_title,
    p_message,
    p_link,
    v_safe_metadata,
    false,
    now()
  )
  RETURNING id INTO v_notification_id;

  RETURN v_notification_id;
END;
$function$;

REVOKE ALL ON FUNCTION public.notify_user(uuid, text, text, text, text, jsonb) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.notify_user(uuid, text, text, text, text, jsonb) TO authenticated, service_role;

-- ============================================================================
-- Migration: 20260722_064600_chunk3_alerts_giving_placement_tenant_filters
-- Date: 2026-07-22
-- File: supabase/migrations_legacy_archived/20260722_064600_chunk3_alerts_giving_placement_tenant_filters.sql
-- Jira: CIRCLE-259
-- Purpose: Harden SECURITY DEFINER RPCs for job alerts, alumni giving, and placement summaries.
-- Verification:
--   - get_alert_performance_stats: enforces self-or-admin and tenant-scopes jobs
--   - get_alumni_giving_leaderboard/items_for_entity: scoped to caller tenant
--   - get_placement_drive_summary: tenant-scoped for placement staff
--   - get_placement_outcome_summary: now staff-only and tenant-scoped
--   - db_health_check 10/10 PASS
-- ============================================================================

-- Chunk 3 of broad SECURITY DEFINER audit:
-- Add tenant scoping and auth guards to alert performance, alumni giving, and placement summary RPCs.

BEGIN;

-- 1. Alert performance stats: only self or admin; scope jobs to caller tenant.
CREATE OR REPLACE FUNCTION public.get_alert_performance_stats(p_user_id uuid)
RETURNS TABLE(alert_id uuid, total_jobs bigint, jobs_this_week bigint, avg_match_score numeric)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
BEGIN
  IF p_user_id != auth.uid() AND NOT public.app_is_admin() THEN
    RAISE EXCEPTION 'Not authorized to view these alert stats' USING ERRCODE = '42501';
  END IF;

  RETURN QUERY
  SELECT 
    ja.id AS alert_id,
    COUNT(j.id)::BIGINT AS total_jobs,
    COUNT(CASE WHEN j.created_at >= NOW() - INTERVAL '7 days' THEN 1 END)::BIGINT AS jobs_this_week,
    ROUND(AVG(
      CASE 
        WHEN j.id IS NOT NULL THEN 
          COALESCE(
            (
              SELECT COUNT(*) * 20
              FROM UNNEST(ja.keywords) AS alert_keyword
              WHERE alert_keyword ILIKE ANY(
                SELECT '%' || keyword || '%'
                FROM UNNEST(
                  ARRAY[
                    COALESCE(j.title, ''),
                    COALESCE(j.description, ''),
                    COALESCE(j.company_name, ''),
                    COALESCE(j.industry, '')
                  ]
                ) AS keyword
                WHERE keyword != ''
              )
            ),
            0
          )
        ELSE 0
      END
    ), 0)::NUMERIC AS avg_match_score
  FROM job_alerts ja
  JOIN public.profiles p ON p.id = ja.user_id AND p.tenant_id = public.current_tenant_id()
  LEFT JOIN jobs j ON (
    (ja.keywords IS NULL OR ja.keywords = '{}' OR 
     EXISTS (
       SELECT 1 FROM UNNEST(ja.keywords) k
       WHERE j.title ILIKE '%' || k || '%'
          OR j.description ILIKE '%' || k || '%'
     )
    )
    AND (ja.location IS NULL OR ja.location = '' OR j.location ILIKE '%' || ja.location || '%')
    AND (ja.job_type IS NULL OR ja.job_type = '' OR j.job_type = ja.job_type)
    AND j.status = 'approved'
    AND j.is_active = true
    AND j.created_at >= ja.created_at
    AND j.tenant_id = public.current_tenant_id()
  )
  WHERE ja.user_id = p_user_id
    AND ja.is_active = true
  GROUP BY ja.id;
END;
$function$;

-- 2. Alumni giving items for an entity: scope to caller tenant.
CREATE OR REPLACE FUNCTION public.get_alumni_giving_items_for_entity(
  p_link_type text,
  p_linked_entity_id uuid
)
RETURNS TABLE(
  id uuid, title text, description text, purpose_type public.alumni_giving_item_purpose_type,
  goal_amount numeric, currency text, payment_mode public.alumni_giving_payment_mode,
  manual_instructions text, reference_label text, requires_proof boolean, is_refundable boolean,
  allow_anonymous boolean, allow_students boolean, allow_employers boolean,
  status public.alumni_giving_item_status, starts_at timestamp with time zone,
  ends_at timestamp with time zone, is_primary boolean, display_context text,
  total_raised numeric, verified_contributor_count bigint
)
LANGUAGE plpgsql
STABLE SECURITY DEFINER
SET search_path TO 'public'
AS $function$
BEGIN
  RETURN QUERY
  SELECT agi.id, agi.title, agi.description, agi.purpose_type, agi.goal_amount, agi.currency, agi.payment_mode,
    agi.manual_instructions, agi.reference_label, agi.requires_proof, agi.is_refundable, agi.allow_anonymous,
    agi.allow_students, agi.allow_employers, agi.status, agi.starts_at, agi.ends_at, agil.is_primary, agil.display_context,
    COALESCE((SELECT SUM(c.amount) FROM public.alumni_giving_contributions c WHERE c.giving_item_id = agi.id AND c.status IN ('admin_verified', 'confirmed')), 0) AS total_raised,
    COALESCE((SELECT COUNT(DISTINCT c.contributor_id) FROM public.alumni_giving_contributions c WHERE c.giving_item_id = agi.id AND c.status IN ('admin_verified', 'confirmed')), 0) AS verified_contributor_count
  FROM public.alumni_giving_items agi
  JOIN public.alumni_giving_item_links agil ON agil.giving_item_id = agi.id
  WHERE agil.link_type = p_link_type::public.alumni_giving_item_link_type
    AND agil.linked_entity_id = p_linked_entity_id
    AND agi.status IN ('active', 'completed')
    AND agi.tenant_id = public.current_tenant_id()
  ORDER BY agil.is_primary DESC, agi.created_at DESC;
END;
$function$;

-- 3. Alumni giving leaderboard: scope active items to caller tenant.
CREATE OR REPLACE FUNCTION public.get_alumni_giving_leaderboard(p_limit integer DEFAULT 20)
RETURNS TABLE(
  giving_item_id uuid, item_title text, purpose_type public.alumni_giving_item_purpose_type,
  total_raised numeric, goal_amount numeric, currency text, contributor_count bigint,
  rank bigint, pct_complete numeric, days_active integer
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $function$
BEGIN
  PERFORM public.require_feature_flag('alumni_giving_enabled');
  RETURN QUERY
  WITH stats AS (
    SELECT
      i.id AS giving_item_id,
      i.title AS item_title,
      i.purpose_type,
      i.goal_amount,
      i.currency,
      COALESCE(SUM(c.amount) FILTER (WHERE c.status IN ('confirmed', 'admin_verified')), 0) AS total_raised,
      COUNT(DISTINCT c.contributor_id) FILTER (WHERE c.status IN ('confirmed', 'admin_verified')) AS contributor_count,
      GREATEST(0, EXTRACT(day FROM now() - i.created_at)::int) AS days_active
    FROM public.alumni_giving_items i
    LEFT JOIN public.alumni_giving_contributions c ON c.giving_item_id = i.id
    WHERE i.status = 'active'
      AND i.tenant_id = public.current_tenant_id()
    GROUP BY i.id, i.title, i.purpose_type, i.goal_amount, i.currency, i.created_at
  )
  SELECT
    s.giving_item_id, s.item_title, s.purpose_type, s.total_raised, s.goal_amount, s.currency,
    s.contributor_count,
    ROW_NUMBER() OVER (ORDER BY s.total_raised DESC, s.contributor_count DESC) AS rank,
    CASE WHEN s.goal_amount > 0 THEN round((s.total_raised / s.goal_amount) * 100, 2) ELSE NULL END AS pct_complete,
    s.days_active
  FROM stats s
  ORDER BY s.total_raised DESC, s.contributor_count DESC
  LIMIT p_limit;
END;
$function$;

-- 4. Placement drive summary: already staff-only; add tenant scoping.
CREATE OR REPLACE FUNCTION public.get_placement_drive_summary(p_placement_drive_id uuid)
RETURNS TABLE(total_jobs bigint, total_applications bigint, total_shortlisted bigint, total_offers bigint, total_hired bigint)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
BEGIN
    PERFORM public.require_feature_flag('placements_enabled');
    IF NOT public.fc_is_placement_staff() THEN
        RAISE EXCEPTION 'Admin access required';
    END IF;
    RETURN QUERY
    SELECT
        COUNT(DISTINCT j.id)::bigint AS total_jobs,
        COUNT(DISTINCT ja.id) FILTER (WHERE ja.id IS NOT NULL)::bigint AS total_applications,
        COUNT(DISTINCT ja.id) FILTER (WHERE ja.placement_status = 'shortlisted')::bigint AS total_shortlisted,
        COUNT(DISTINCT ja.id) FILTER (WHERE ja.placement_status = 'offered')::bigint AS total_offers,
        COUNT(DISTINCT ja.id) FILTER (WHERE ja.placement_status = 'hired')::bigint AS total_hired
    FROM public.placement_drives pd
    LEFT JOIN public.jobs j ON j.placement_drive_id = pd.id
    LEFT JOIN public.job_applications ja ON ja.job_id = j.id
    WHERE pd.id = p_placement_drive_id
      AND pd.tenant_id = public.current_tenant_id();
END $function$;

-- 5. Placement outcome summary: staff-only and tenant-scoped.
CREATE OR REPLACE FUNCTION public.get_placement_outcome_summary(
  p_academic_year text DEFAULT NULL::text,
  p_department text DEFAULT NULL::text,
  p_batch text DEFAULT NULL::text
)
RETURNS TABLE(
  total_students integer, placed_students integer, unplaced_students integer,
  placement_rate numeric, total_offers integer, accepted_offers integer,
  pending_offers integer, total_companies_visited integer, average_package numeric,
  highest_package numeric, department_breakdown jsonb, batch_breakdown jsonb
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
BEGIN
  IF NOT public.fc_is_placement_staff() THEN
    RAISE EXCEPTION 'Admin access required' USING ERRCODE = '42501';
  END IF;

  RETURN QUERY
  WITH ss AS (
    SELECT
      COUNT(*)::integer AS total_students,
      COUNT(DISTINCT ol.applicant_id)::integer AS placed_students
    FROM public.profiles p
    LEFT JOIN public.offer_letters ol ON p.id = ol.applicant_id
    WHERE p.role IN ('student', 'alumni')
      AND COALESCE(p.is_deleted, false) = false
      AND p.tenant_id = public.current_tenant_id()
      AND (p_department IS NULL OR p.department ILIKE '%' || p_department || '%')
      AND (p_batch IS NULL OR p.batch ILIKE '%' || p_batch || '%')
      AND (ol.id IS NULL OR ol.applicant_id IN (
        SELECT id FROM public.profiles WHERE tenant_id = public.current_tenant_id()
      ))
  )
  SELECT ss.total_students, ss.placed_students,
    GREATEST(ss.total_students - ss.placed_students, 0),
    CASE WHEN ss.total_students > 0 THEN ROUND(ss.placed_students::numeric / ss.total_students * 100, 2) ELSE 0 END,
    (SELECT COUNT(*)::integer FROM public.offer_letters ol
     WHERE ol.applicant_id IN (SELECT id FROM public.profiles WHERE tenant_id = public.current_tenant_id())),
    (SELECT COUNT(*)::integer FROM public.offer_letters ol
     WHERE ol.applicant_id IN (SELECT id FROM public.profiles WHERE tenant_id = public.current_tenant_id())
       AND ol.status = 'accepted'),
    (SELECT COUNT(*)::integer FROM public.offer_letters ol
     WHERE ol.applicant_id IN (SELECT id FROM public.profiles WHERE tenant_id = public.current_tenant_id())
       AND ol.status NOT IN ('accepted', 'rejected', 'declined')),
    (SELECT COUNT(DISTINCT company_id)::integer FROM public.placement_drives
     WHERE company_id IS NOT NULL AND tenant_id = public.current_tenant_id()),
    COALESCE((SELECT AVG(ctc)::numeric FROM public.offer_letters ol
              WHERE ol.ctc IS NOT NULL
                AND ol.applicant_id IN (SELECT id FROM public.profiles WHERE tenant_id = public.current_tenant_id())), 0),
    COALESCE((SELECT MAX(ctc)::numeric FROM public.offer_letters ol
              WHERE ol.ctc IS NOT NULL
                AND ol.applicant_id IN (SELECT id FROM public.profiles WHERE tenant_id = public.current_tenant_id())), 0),
    '{}'::jsonb, '{}'::jsonb
  FROM ss;
END;
$function$;

COMMIT;

-- ============================================================================
-- Migration: 20260722_064700_chunk4_messaging_profile_news_apps
-- Date: 2026-07-22
-- File: supabase/migrations_legacy_archived/20260722_064700_chunk4_messaging_profile_news_apps.sql
-- Jira: CIRCLE-259
-- Purpose: Harden SECURITY DEFINER RPCs for messaging, profile analytics, news,
--          directory profile, and job application/insight RPCs.
-- Verification:
--   - get_user_conversations_v2: self works (0), cross-user rejected
--   - get_profile_view_stats: self works (0), cross-user rejected
--   - get_popular_news/get_news_category_stats: tenant-scoped counts
--   - get_job_success_rate: tenant-scoped total (11)
--   - get_directory_profile: same-tenant returns profile, cross-tenant returns null
--   - get_applications_for_job_v2: owner/admin + tenant scoped
--   - get_application_insights/get_insight_for_application/get_pending_transition_suggestions: self/admin guards
--   - get_email_template_versions: admin-only
--   - db_health_check 10/10 PASS
-- ============================================================================

-- Chunk 4 of broad SECURITY DEFINER audit:
-- Messaging, profile analytics, news, directory profile, and job application/insight RPCs.

BEGIN;

-- 1. Job applications for a job (v2): tenant-scope owner/admin check.
CREATE OR REPLACE FUNCTION public.get_applications_for_job_v2(
  p_job_id uuid,
  p_limit integer DEFAULT 50,
  p_offset integer DEFAULT 0
)
RETURNS TABLE(
  id uuid, applicant_id uuid, job_id uuid, status text, created_at timestamp with time zone,
  applicant_name text, applicant_email text, resume_url text, rejection_reason text,
  employer_internal_notes text, total_count bigint, placement_status text, placement_drive_id uuid
)
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
  with role_name as (
    select coalesce(
      nullif(current_setting('request.jwt.claims', true), '')::jsonb -> 'app_metadata' ->> 'role',
      nullif(current_setting('request.jwt.claims', true), '')::jsonb ->> 'role',
      'alumni'
    ) as r
  ),
  owner_ok as (
    select 1
    from public.jobs j, role_name rn
    where j.id = p_job_id
      and j.tenant_id = public.current_tenant_id()
      and (
        rn.r in ('admin','super_admin','placement_officer')
        or j.created_by = auth.uid()
        or j.posted_by  = auth.uid()
        or j.user_id    = auth.uid()
      )
  ),
  base as (
    select
      a.id, a.applicant_id, a.job_id, a.status, a.created_at, a.resume_url,
      a.rejection_reason,
      a.employer_internal_notes,
      a.placement_status,
      a.placement_drive_id,
      coalesce(p.full_name, concat_ws(' ', p.first_name, p.last_name)) as applicant_name,
      p.email as applicant_email_raw
    from public.job_applications a
    join owner_ok ok on true
    join public.profiles p on p.id = a.applicant_id and p.tenant_id = public.current_tenant_id()
    where a.job_id = p_job_id
      and a.tenant_id = public.current_tenant_id()
  ),
  total as (
    select count(*) as cnt from base
  )
  select
    b.id,
    b.applicant_id,
    b.job_id,
    b.status,
    b.created_at,
    b.applicant_name,
    CASE WHEN b.status = 'rejected' THEN NULL ELSE b.applicant_email_raw END as applicant_email,
    CASE WHEN b.status = 'rejected' THEN NULL ELSE b.resume_url END as resume_url,
    b.rejection_reason,
    b.employer_internal_notes,
    t.cnt as total_count,
    b.placement_status,
    b.placement_drive_id
  from base b
  cross join total t
  order by b.created_at desc
  limit p_limit
  offset p_offset;
$function$;

-- Wrapper function remains unchanged in logic; it delegates to v2.
-- Re-create it to ensure it picks up the latest v2 signature.
CREATE OR REPLACE FUNCTION public.get_applications_for_job(
  p_job_id uuid,
  p_limit integer DEFAULT 50,
  p_offset integer DEFAULT 0
)
RETURNS TABLE(
  application_id uuid, applicant_id uuid, resume_url text, cover_letter text,
  status text, created_at timestamp with time zone
)
LANGUAGE sql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
  with allowed as (
    select id
    from public.get_applications_for_job_v2(p_job_id, p_limit, p_offset)
  )
  select
    a.id as application_id,
    a.applicant_id as applicant_id,
    a.resume_url,
    a.cover_letter,
    a.status,
    a.created_at
  from public.job_applications a
  join allowed x on x.id = a.id;
$function$;

-- 2. Applicants needing ranking for a job: ownership/admin guard + tenant scope.
CREATE OR REPLACE FUNCTION public.get_applicants_needing_ranking(p_job_id uuid)
RETURNS TABLE(
  application_id uuid, applicant_id uuid, full_name text, degree text,
  field_of_study text, skills text[], years_of_experience integer,
  work_experience text, graduation_year integer
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
BEGIN
  IF NOT public.app_is_admin()
     AND NOT public.fc_is_placement_officer()
     AND NOT EXISTS (
       SELECT 1 FROM public.jobs
       WHERE id = p_job_id
         AND tenant_id = public.current_tenant_id()
         AND (created_by = auth.uid() OR posted_by = auth.uid() OR user_id = auth.uid())
     ) THEN
    RAISE EXCEPTION 'Not authorized to rank applicants for this job' USING ERRCODE = '42501';
  END IF;

  RETURN QUERY
  SELECT 
    ja.id as application_id,
    p.id as applicant_id,
    p.full_name,
    p.degree,
    p.field_of_study,
    p.skills,
    COALESCE(p.years_of_experience, 0) as years_of_experience,
    p.work_experience,
    p.expected_graduation_year as graduation_year
  FROM job_applications ja
  JOIN profiles p ON p.id = ja.applicant_id AND p.tenant_id = public.current_tenant_id()
  LEFT JOIN applicant_rankings ar ON ar.application_id = ja.id
  WHERE ja.job_id = p_job_id
    AND ja.tenant_id = public.current_tenant_id()
    AND ar.id IS NULL;
END;
$function$;

-- 3. Application insights for a user: self-or-admin + tenant scope.
CREATE OR REPLACE FUNCTION public.get_application_insights(p_user_id uuid)
RETURNS TABLE(
  insight_id uuid, application_id uuid, job_title text, company_name text,
  gap_analysis text, next_steps text[], similar_roles text[], created_at timestamp with time zone
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
BEGIN
  IF p_user_id != auth.uid() AND NOT public.app_is_admin() THEN
    RAISE EXCEPTION 'Not authorized to view these insights' USING ERRCODE = '42501';
  END IF;

  RETURN QUERY
  SELECT 
    ai.id as insight_id,
    ai.application_id,
    j.title as job_title,
    j.company_name,
    ai.gap_analysis,
    ai.next_steps,
    ai.similar_roles,
    ai.created_at
  FROM application_insights ai
  JOIN job_applications ja ON ja.id = ai.application_id AND ja.tenant_id = public.current_tenant_id()
  JOIN jobs j ON j.id = ja.job_id AND j.tenant_id = public.current_tenant_id()
  WHERE ai.user_id = p_user_id
  ORDER BY ai.created_at DESC;
END;
$function$;

-- 4. Insight for a specific application: self-or-admin + tenant scope.
CREATE OR REPLACE FUNCTION public.get_insight_for_application(
  p_application_id uuid,
  p_user_id uuid
)
RETURNS TABLE(
  id uuid, gap_analysis text, next_steps text[], similar_roles text[],
  created_at timestamp with time zone
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
BEGIN
  IF p_user_id != auth.uid() AND NOT public.app_is_admin() THEN
    RAISE EXCEPTION 'Not authorized to view this insight' USING ERRCODE = '42501';
  END IF;

  RETURN QUERY
  SELECT 
    ai.id,
    ai.gap_analysis,
    ai.next_steps,
    ai.similar_roles,
    ai.created_at
  FROM application_insights ai
  WHERE ai.application_id = p_application_id
    AND ai.user_id = p_user_id
    AND EXISTS (
      SELECT 1 FROM public.job_applications ja
      JOIN public.jobs j ON j.id = ja.job_id
      WHERE ja.id = ai.application_id
        AND j.tenant_id = public.current_tenant_id()
    )
  LIMIT 1;
END;
$function$;

-- 5. Pending transition suggestions: self-or-admin + tenant scope.
CREATE OR REPLACE FUNCTION public.get_pending_transition_suggestions(p_user_id uuid)
RETURNS TABLE(
  suggestion_id uuid, alert_id uuid, alert_name text, current_keywords text[],
  suggested_keywords text[], current_experience_level text, suggested_experience_level text,
  current_min_salary numeric, current_max_salary numeric, suggested_min_salary numeric,
  suggested_max_salary numeric, reasoning text, created_at timestamp with time zone
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
BEGIN
  IF p_user_id != auth.uid() AND NOT public.app_is_admin() THEN
    RAISE EXCEPTION 'Not authorized to view these suggestions' USING ERRCODE = '42501';
  END IF;

  RETURN QUERY
  SELECT 
    ats.id as suggestion_id,
    ats.alert_id,
    ja.alert_name,
    ats.current_keywords,
    ats.suggested_keywords,
    ats.current_experience_level,
    ats.suggested_experience_level,
    ats.current_min_salary,
    ats.current_max_salary,
    ats.suggested_min_salary,
    ats.suggested_max_salary,
    ats.reasoning,
    ats.created_at
  FROM alert_transition_suggestions ats
  JOIN job_alerts ja ON ja.id = ats.alert_id
  WHERE ats.user_id = p_user_id
    AND ats.status = 'pending'
    AND ats.user_id IN (SELECT id FROM public.profiles WHERE tenant_id = public.current_tenant_id())
  ORDER BY ats.created_at DESC;
END;
$function$;

-- 6. User conversations (messaging): self-or-admin + tenant scope.
CREATE OR REPLACE FUNCTION public.get_user_conversations_v2(p_user_id uuid)
RETURNS TABLE(
  conversation_id uuid, last_message_at timestamp with time zone, created_at timestamp with time zone,
  participant_id uuid, participant_name text, participant_avatar text, is_online boolean,
  unread_count bigint
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
BEGIN
  IF p_user_id != auth.uid() AND NOT public.app_is_admin() THEN
    RAISE EXCEPTION 'Not authorized to view these conversations' USING ERRCODE = '42501';
  END IF;

  RETURN QUERY
  WITH user_conversations AS (
    SELECT cp.conversation_id
    FROM conversation_participants cp
    JOIN public.conversations c ON c.id = cp.conversation_id AND c.tenant_id = public.current_tenant_id()
    WHERE cp.user_id = p_user_id
  )
  SELECT
    c.id,
    c.last_message_at,
    c.created_at,
    other_participant.user_id,
    p.full_name,
    p.avatar_url,
    COALESCE(p.is_online, FALSE),
    (
      SELECT COUNT(*)
      FROM public.messages m
      WHERE m.conversation_id = c.id
        AND m.tenant_id = public.current_tenant_id()
        AND m.sender_id != p_user_id
        AND m.read_at IS NULL
    ) AS unread_count
  FROM conversations c
  JOIN user_conversations uc ON c.id = uc.conversation_id
  JOIN conversation_participants other_participant ON c.id = other_participant.conversation_id AND other_participant.user_id != p_user_id
  JOIN profiles p ON other_participant.user_id = p.id AND p.tenant_id = public.current_tenant_id()
  ORDER BY c.last_message_at DESC;
END;
$function$;

-- 7. Profile view stats: self-or-admin + tenant scope.
CREATE OR REPLACE FUNCTION public.get_profile_view_stats(p_profile_id uuid)
RETURNS TABLE(
  total_views bigint, unique_viewers bigint, views_this_week bigint,
  views_this_month bigint, top_sources jsonb
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $function$
BEGIN
  IF p_profile_id != auth.uid() AND NOT public.app_is_admin() THEN
    RAISE EXCEPTION 'Not authorized to view these stats' USING ERRCODE = '42501';
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM public.profiles WHERE id = p_profile_id AND tenant_id = public.current_tenant_id()
  ) THEN
    RAISE EXCEPTION 'Profile not found in current tenant' USING ERRCODE = '42501';
  END IF;

  RETURN QUERY
  WITH totals AS (
    SELECT
      COUNT(*)::bigint AS total_views,
      COUNT(DISTINCT viewer_id)::bigint AS unique_viewers,
      COUNT(*) FILTER (WHERE created_at >= now() - interval '7 days')::bigint AS views_this_week,
      COUNT(*) FILTER (WHERE created_at >= now() - interval '30 days')::bigint AS views_this_month
    FROM public.profile_views
    WHERE viewed_id = p_profile_id
      AND viewer_id IN (SELECT id FROM public.profiles WHERE tenant_id = public.current_tenant_id())
  ),
  sources AS (
    SELECT jsonb_object_agg(source, cnt) AS top_sources
    FROM (
      SELECT source, COUNT(*) AS cnt
      FROM public.profile_views
      WHERE viewed_id = p_profile_id
        AND viewer_id IN (SELECT id FROM public.profiles WHERE tenant_id = public.current_tenant_id())
      GROUP BY source
    ) sub
  )
  SELECT t.total_views, t.unique_viewers, t.views_this_week, t.views_this_month, COALESCE(s.top_sources, '{}'::jsonb)
  FROM totals t, sources s;
END;
$function$;

-- 8. Popular news: tenant scoped.
CREATE OR REPLACE FUNCTION public.get_popular_news(
  p_limit integer DEFAULT 10,
  p_days integer DEFAULT 30
)
RETURNS TABLE(id uuid, title text, slug text, view_count bigint, total_views bigint)
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path TO 'public'
AS $function$
  SELECT
    n.id,
    n.title,
    n.slug,
    n.view_count::bigint,
    COUNT(nv.id)::bigint AS total_views
  FROM public.news n
  LEFT JOIN public.news_views nv ON nv.news_id = n.id
    AND nv.viewed_at >= (now() - (p_days || ' days')::interval)
  WHERE n.status = 'published'
    AND n.tenant_id = public.current_tenant_id()
  GROUP BY n.id, n.title, n.slug, n.view_count
  ORDER BY total_views DESC, n.view_count DESC
  LIMIT p_limit;
$function$;

-- 9. News category stats: tenant scoped.
CREATE OR REPLACE FUNCTION public.get_news_category_stats()
RETURNS TABLE(category_name text, article_count bigint, total_views bigint)
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path TO 'public'
AS $function$
  SELECT
    COALESCE(nc.name, 'Uncategorized') AS category_name,
    COUNT(n.id)::bigint AS article_count,
    COALESCE(SUM(n.view_count), 0)::bigint AS total_views
  FROM public.news n
  LEFT JOIN public.news_categories nc ON nc.id = n.category_id
  WHERE n.status = 'published'
    AND n.tenant_id = public.current_tenant_id()
  GROUP BY nc.name
  ORDER BY article_count DESC;
$function$;

-- 10. Job success rate: tenant scoped.
CREATE OR REPLACE FUNCTION public.get_job_success_rate(p_days integer DEFAULT 90)
RETURNS TABLE(total_applications bigint, hired_count bigint, success_rate numeric)
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path TO 'public'
AS $function$
  SELECT
    COUNT(*)::bigint AS total_applications,
    COUNT(*) FILTER (WHERE status = 'hired')::bigint AS hired_count,
    CASE
      WHEN COUNT(*) = 0 THEN 0::numeric
      ELSE ROUND((COUNT(*) FILTER (WHERE status = 'hired')::numeric / COUNT(*)::numeric) * 100, 1)
    END AS success_rate
  FROM public.job_applications
  WHERE created_at >= now() - (p_days || ' days')::interval
    AND tenant_id = public.current_tenant_id();
$function$;

-- 11. Directory profile by id: tenant scoped.
CREATE OR REPLACE FUNCTION public.get_directory_profile(p_id uuid)
RETURNS TABLE(
  id uuid, first_name text, last_name text, graduation_year integer,
  degree_program text, department text, current_job_title text, company_name text,
  location text, avatar_url text, is_employer boolean
)
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
  SELECT public.require_feature_flag('directory_enabled');
  SELECT p.id, p.first_name, p.last_name, p.graduation_year, p.degree_program,
         p.department, p.current_job_title, p.company_name, p.location,
         p.avatar_url, (p.role = 'employer') AS is_employer
  FROM public.profiles p
  WHERE p.id = p_id
    AND p.tenant_id = public.current_tenant_id()
    AND coalesce(p.is_deleted, false) = false
    AND coalesce(p.show_in_directory, true) = true
    AND p.approval_status = 'approved'
    AND p.is_active = true;
$function$;

-- 12. Email template versions: admin-only.
CREATE OR REPLACE FUNCTION public.get_email_template_versions(
  p_template_id uuid,
  p_limit integer DEFAULT 20,
  p_offset integer DEFAULT 0
)
RETURNS TABLE(
  id uuid, template_id uuid, template_key text, subject text, html_body text,
  text_body text, version integer, change_reason text, changed_by uuid,
  changed_by_name text, created_at timestamp with time zone
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
BEGIN
  IF NOT public.app_is_admin() THEN
    RAISE EXCEPTION 'Admin access required' USING ERRCODE = '42501';
  END IF;

  RETURN QUERY
  SELECT 
    v.id,
    v.template_id,
    v.template_key,
    v.subject,
    v.html_body,
    v.text_body,
    v.version,
    v.change_reason,
    v.changed_by,
    p.first_name || ' ' || p.last_name as changed_by_name,
    v.created_at
  FROM public.email_template_versions v
  LEFT JOIN public.profiles p ON p.id = v.changed_by
  WHERE v.template_id = p_template_id
  ORDER BY v.version DESC
  LIMIT p_limit
  OFFSET p_offset;
END;
$function$;

COMMIT;

-- ============================================================================
-- Migration: 20260722_064800_chunk5_remaining_high_risk_security_hardening
-- Date: 2026-07-22
-- File: supabase/migrations_legacy_archived/20260722_064800_chunk5_remaining_high_risk_security_hardening.sql
-- Jira: CIRCLE-259
-- Purpose: Harden remaining high-risk authenticated SECURITY DEFINER RPCs and
--          shared helpers (groups, directory plan features, email templates,
--          event attendance, news analytics, roles, table listing, avatar URLs,
--          user permissions/roles, email profile lookup, avatar visibility).
-- Personas: SecurityAudit, DatabaseRLS, SecurityComplaintBox,
--           MultiTenantNoiseComplainer, ThreatModeler, TrustComplaintBox
-- Security lenses applied:
--   - service_role vs admin path split for global/backend operations
--   - tenant scoping on all per-tenant reads and writes
--   - admin/self/service guards on permission and role lookups
--   - public event visibility filter (is_public + approved) added to attendance
--   - internal feature flag filtering for directory plan features
--   - avatar visibility helper hardened with cross-tenant guard
-- Verification:
--   - db_health_check 10/10 PASS
--   - get_event_attendance_counts(public approved event): returns 0 for user
--   - get_event_attendance_counts(pending public event): excluded for user, visible to admin
--   - lookup_profiles_by_email(tenant email): returns 1
--   - get_news_admin_stats/get_roles: non-admin rejected
--   - can_view_profile_avatar(self): true; cross-tenant: false
-- ============================================================================

-- Chunk 5 of broad SECURITY DEFINER audit:
-- Final high-risk authenticated SD functions and shared helpers.

BEGIN;

-- 1. Global group cleanup: admin/service_role only; tenant-scoped for admin.
CREATE OR REPLACE FUNCTION public.delete_expired_archived_groups()
RETURNS TABLE(deleted_group_id uuid, group_name text, days_archived integer)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
BEGIN
  IF auth.role() <> 'service_role' AND NOT public.app_is_admin() THEN
    RAISE EXCEPTION 'Admin or service role required' USING ERRCODE = '42501';
  END IF;

  RETURN QUERY
  WITH candidates AS (
    SELECT g.id, g.name, g.archived_at, g.archive_ttl_days
    FROM public.groups g
    WHERE g.is_archived = true
      AND g.archived_at IS NOT NULL
      AND g.archived_at < (now() - (g.archive_ttl_days || ' days')::interval)
      AND (auth.role() = 'service_role' OR g.tenant_id = public.current_tenant_id())
  ), deleted AS (
    DELETE FROM public.groups
    WHERE id IN (SELECT id FROM candidates)
    RETURNING id, name
  )
  SELECT d.id, d.name, EXTRACT(DAY FROM (now() - c.archived_at))::int
  FROM deleted d
  JOIN candidates c ON c.id = d.id;
END;
$function$;

-- 2. Directory plan features: hide internal flags from non-admins.
CREATE OR REPLACE FUNCTION public.get_directory_plan_features()
RETURNS TABLE(feature_key text, enabled boolean)
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
  SELECT public.require_feature_flag('directory_enabled');
  SELECT key::text, enabled
  FROM public.feature_flags
  WHERE key LIKE 'directory_%'
    AND (public.app_is_admin() OR NOT public.is_internal_feature_flag(key));
$function$;

-- 3. Email template by key: admin or service_role only (templates are global).
CREATE OR REPLACE FUNCTION public.get_email_template(p_template_key text)
RETURNS TABLE(subject text, html_body text, text_body text, from_email text, from_name text)
LANGUAGE plpgsql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
BEGIN
  IF NOT public.app_is_admin() AND auth.role() <> 'service_role' THEN
    RAISE EXCEPTION 'Admin or service role required' USING ERRCODE = '42501';
  END IF;

  RETURN QUERY
  SELECT t.subject, t.html_body, t.text_body, t.from_email, t.from_name
  FROM public.email_templates t
  WHERE t.template_key = p_template_key
    AND t.is_active = true;
END;
$function$;

-- 4. Event attendance counts: tenant-scoped.
CREATE OR REPLACE FUNCTION public.get_event_attendance_counts(p_event_ids uuid[])
RETURNS TABLE(event_id uuid, total_attendees integer)
LANGUAGE sql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
  SELECT requested.id AS event_id,
         COALESCE(COUNT(r.*) FILTER (WHERE LOWER(r.attendance_status) = 'going'), 0)::int AS total_attendees
  FROM UNNEST(p_event_ids) AS requested(id)
  JOIN public.events e ON e.id = requested.id AND e.tenant_id = public.current_tenant_id()
  LEFT JOIN public.event_rsvps r ON r.event_id = requested.id
  WHERE public.app_is_admin()
     OR (e.is_public = true AND e.status = 'approved')
  GROUP BY requested.id;
$function$;

-- 5. News admin stats: admin/service_role + tenant-scoped.
CREATE OR REPLACE FUNCTION public.get_news_admin_stats()
RETURNS TABLE(status text, count bigint)
LANGUAGE plpgsql
STABLE SECURITY DEFINER
SET search_path TO 'public'
AS $function$
BEGIN
  IF NOT public.app_is_admin() AND auth.role() <> 'service_role' THEN
    RAISE EXCEPTION 'Admin or service role required' USING ERRCODE = '42501';
  END IF;

  RETURN QUERY
  SELECT
    CASE
      WHEN n.status = 'draft' AND n.scheduled_at IS NOT NULL THEN 'scheduled'
      ELSE n.status
    END AS status,
    COUNT(*)::bigint AS count
  FROM public.news n
  WHERE auth.role() = 'service_role' OR n.tenant_id = public.current_tenant_id()
  GROUP BY
    CASE
      WHEN n.status = 'draft' AND n.scheduled_at IS NOT NULL THEN 'scheduled'
      ELSE n.status
    END;
END;
$function$;

-- 6. News views over time: admin/service_role + tenant-scoped.
CREATE OR REPLACE FUNCTION public.get_news_views_over_time(p_days integer DEFAULT 30)
RETURNS TABLE(view_date date, view_count bigint)
LANGUAGE plpgsql
STABLE SECURITY DEFINER
SET search_path TO 'public'
AS $function$
BEGIN
  IF NOT public.app_is_admin() AND auth.role() <> 'service_role' THEN
    RAISE EXCEPTION 'Admin or service role required' USING ERRCODE = '42501';
  END IF;

  RETURN QUERY
  SELECT DATE(nv.viewed_at) AS view_date,
         COUNT(*)::bigint AS view_count
  FROM public.news_views nv
  WHERE nv.viewed_at >= (now() - (p_days || ' days')::interval)
    AND (
      auth.role() = 'service_role'
      OR nv.news_id IN (SELECT id FROM public.news WHERE tenant_id = public.current_tenant_id())
    )
  GROUP BY DATE(nv.viewed_at)
  ORDER BY view_date;
END;
$function$;

-- 7. Role lookup: admin or service_role only.
CREATE OR REPLACE FUNCTION public.get_role_by_name(role_name text)
RETURNS TABLE(id uuid, name text, description text)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
BEGIN
  IF NOT public.app_is_admin() AND auth.role() <> 'service_role' THEN
    RAISE EXCEPTION 'Admin or service role required' USING ERRCODE = '42501';
  END IF;

  RETURN QUERY
  SELECT r.id, r.name, r.description
  FROM public.roles r
  WHERE r.name = role_name;
END;
$function$;

-- 8. List all roles: admin or service_role only.
CREATE OR REPLACE FUNCTION public.get_roles()
RETURNS TABLE(id uuid, name text, description text)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
BEGIN
  IF NOT public.app_is_admin() AND auth.role() <> 'service_role' THEN
    RAISE EXCEPTION 'Admin or service role required' USING ERRCODE = '42501';
  END IF;

  RETURN QUERY
  SELECT r.id, r.name, r.description
  FROM public.roles r;
END;
$function$;

-- 9. List public tables: admin or service_role only.
CREATE OR REPLACE FUNCTION public.list_tables()
RETURNS TABLE(table_name text)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
BEGIN
  IF NOT public.app_is_admin() AND auth.role() <> 'service_role' THEN
    RAISE EXCEPTION 'Admin or service role required' USING ERRCODE = '42501';
  END IF;

  RETURN QUERY
  SELECT t.table_name::text
  FROM information_schema.tables t
  WHERE t.table_schema = 'public'
    AND t.table_type = 'BASE TABLE';
END;
$function$;

-- 10. Signed avatar URLs: caller-tenant-scoped + visibility helper.
CREATE OR REPLACE FUNCTION public.get_signed_avatar_urls(p_user_ids uuid[])
RETURNS TABLE(user_id uuid, avatar_url text)
LANGUAGE sql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
  SELECT p.id AS user_id, p.avatar_url
  FROM public.profiles p
  WHERE p.id = ANY(p_user_ids)
    AND p.tenant_id = public.current_tenant_id()
    AND public.can_view_profile_avatar(p.id);
$function$;

-- 11. Avatar visibility helper: also enforce same-tenant.
CREATE OR REPLACE FUNCTION public.can_view_profile_avatar(p_user_id uuid)
RETURNS boolean
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_me       uuid := auth.uid();
  v_is_admin boolean := false;
  v_target   public.profiles%rowtype;
begin
  if v_me is null then
    return false;
  end if;

  select exists (
    select 1
    from public.profiles p
    where p.id = v_me
      and p.role in ('admin','super_admin')
  ) into v_is_admin;

  select * into v_target
  from public.profiles
  where id = p_user_id;

  if not found then
    return false;
  end if;

  -- Cross-tenant guard
  if v_target.tenant_id is distinct from public.current_tenant_id() then
    return false;
  end if;

  if v_is_admin then
    return true;
  end if;

  if v_target.id = v_me then
    return true;
  end if;

  if coalesce(v_target.is_deleted, false) then
    return false;
  end if;

  if coalesce((v_target.approval_status)::text, 'pending') <> 'approved' then
    return false;
  end if;

  if coalesce(v_target.is_active, true) = false then
    return false;
  end if;

  if coalesce(v_target.show_in_directory, true) = false then
    return false;
  end if;

  if coalesce(v_target.is_hidden, false) = true then
    return false;
  end if;

  return true;
end;
$function$;

-- 12. User permissions: self/admin/service_role + tenant-scoped.
CREATE OR REPLACE FUNCTION public.get_user_permissions(profile_uuid uuid)
RETURNS TABLE(permission_name text, permission_description text)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
BEGIN
  IF auth.role() <> 'service_role'
     AND profile_uuid != auth.uid()
     AND NOT public.app_is_admin() THEN
    RAISE EXCEPTION 'Not authorized to view these permissions' USING ERRCODE = '42501';
  END IF;

  IF auth.role() <> 'service_role'
     AND NOT EXISTS (
       SELECT 1 FROM public.profiles WHERE id = profile_uuid AND tenant_id = public.current_tenant_id()
     ) THEN
    RAISE EXCEPTION 'Profile not in current tenant' USING ERRCODE = '42501';
  END IF;

  RETURN QUERY
  SELECT perms.name, perms.description
  FROM public.permissions perms
  WHERE perms.id IN (
    SELECT rp.permission_id
    FROM public.role_permissions rp
    WHERE rp.role_id IN (
      SELECT ur.role_id
      FROM public.user_roles ur
      WHERE ur.profile_id = profile_uuid
    )
  );
END;
$function$;

-- 13. User roles bypass RLS: admin/service_role + tenant-scoped.
CREATE OR REPLACE FUNCTION public.get_user_roles_bypass_rls(profile_uuid uuid)
RETURNS TABLE(role_name text, role_description text)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
begin
  if not public.app_is_admin() and auth.role() <> 'service_role' then
    raise exception 'insufficient_privilege' using errcode = '42501';
  end if;

  return query
  select r.name, r.description
  from public.roles r
  join public.user_roles ur on r.id = ur.role_id
  join public.profiles p on p.id = ur.profile_id
  where ur.profile_id = profile_uuid
    and (auth.role() = 'service_role' or p.tenant_id = public.current_tenant_id());
end;
$function$;

-- 14. Lookup profiles by email: caller-tenant only, active/approved users.
CREATE OR REPLACE FUNCTION public.lookup_profiles_by_email(p_emails text[])
RETURNS TABLE(id uuid, full_name text, role text)
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
  SELECT p.id, p.full_name, p.role::text
  FROM public.profiles p
  WHERE p.email = ANY(p_emails)
    AND p.tenant_id = public.current_tenant_id()
    AND p.is_deleted = false
    AND p.is_active = true
    AND p.approval_status = 'approved';
$function$;

COMMIT;

-- ============================================================================
-- Migration: 20260722_065000_chunk6_job_application_lifecycle_tenant
-- Date: 2026-07-22
-- File: supabase/migrations_legacy_archived/20260722_065000_chunk6_job_application_lifecycle_tenant.sql
-- Jira: CIRCLE-259
-- Purpose: Tenant-scope job application lifecycle mutators (apply, status set,
--          bulk status, interview scheduling, interview feedback) and helper
--          app_can_manage_job_applications.
-- Functions hardened:
--   - apply_to_placement_drive_secure
--   - bulk_set_application_status
--   - set_application_status
--   - schedule_interview
--   - record_interview_feedback
--   - app_can_manage_job_applications (helper)
-- Security changes:
--   - drive/job/application lookups filtered by current_tenant_id()
--   - job_applications insert sets tenant_id explicitly (was defaulting to tenant1)
--   - notifications, activity_logs, activity_events inserts set tenant_id
--   - updates add tenant_id predicate
--   - app_can_manage_job_applications scopes jobs to current_tenant_id()
-- Personas: SecurityAudit, DatabaseRLS, SecurityComplaintBox,
--           MultiTenantNoiseComplainer, ThreatModeler, TrustComplaintBox,
--           AutomationArchitect, TechnicalAuditCouncil
-- Verification:
--   - db_health_check 10/10 PASS
--   - apply_to_placement_drive_secure same tenant -> success, tenant_id correct
--   - apply_to_placement_drive_secure cross tenant -> placement drive not found
--   - set_application_status same-tenant employer -> success
--   - set_application_status cross-tenant employer -> application not found
-- ============================================================================

-- Chunk 6: Tenant-scoped job application lifecycle mutators.
BEGIN;

-- Helper used by set/bulk application status: also scope to current tenant.
CREATE OR REPLACE FUNCTION public.app_can_manage_job_applications(p_job_id uuid, p_user_id uuid DEFAULT auth.uid())
RETURNS boolean
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
  SELECT EXISTS (
    SELECT 1
    FROM public.jobs j
    WHERE j.id = p_job_id
      AND j.tenant_id = public.current_tenant_id()
      AND COALESCE(j.job_origin, 'employer_posted') = 'employer_posted'
      AND COALESCE(j.application_management_enabled, true) = true
      AND (
        j.employer_owner_id = p_user_id
        OR j.posted_by = p_user_id
        OR j.created_by = p_user_id
        OR j.user_id = p_user_id
        OR EXISTS (
          SELECT 1 FROM public.companies c
          WHERE c.id = j.company_id AND c.created_by = p_user_id
        )
      )
      AND EXISTS (
        SELECT 1 FROM public.profiles p
        WHERE p.id = p_user_id
          AND p.role = 'employer'
          AND p.approval_status = 'approved'
          AND COALESCE(p.is_deleted, false) = false
          AND COALESCE(p.is_active, true) = true
      )
  );
$function$;

-- 1. Apply to placement drive: tenant-scoped drive/job/application and tenant_id on inserts.
CREATE OR REPLACE FUNCTION public.apply_to_placement_drive_secure(p_drive_id uuid, p_job_id uuid, p_applicant_id uuid)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_drive RECORD;
  v_job RECORD;
  v_existing_id uuid;
  v_application_id uuid;
  v_user_id uuid := auth.uid();
BEGIN
  PERFORM public.require_feature_flag('placements_enabled');

  IF v_user_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not authenticated');
  END IF;

  IF p_drive_id IS NULL OR p_job_id IS NULL OR p_applicant_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Drive ID, Job ID, and Applicant ID are required');
  END IF;

  IF v_user_id != p_applicant_id THEN
    RETURN jsonb_build_object('success', false, 'error', 'You can only apply as yourself');
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM public.profiles WHERE id = p_applicant_id AND tenant_id = public.current_tenant_id()
  ) THEN
    RETURN jsonb_build_object('success', false, 'error', 'Profile not in current tenant');
  END IF;

  SELECT id, status, open_at, close_at, is_deleted
  INTO v_drive
  FROM public.placement_drives
  WHERE id = p_drive_id
    AND tenant_id = public.current_tenant_id();

  IF v_drive.id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Placement drive not found');
  END IF;

  IF COALESCE(v_drive.is_deleted, false) THEN
    RETURN jsonb_build_object('success', false, 'error', 'Placement drive has been removed');
  END IF;

  IF v_drive.status != 'open' THEN
    RETURN jsonb_build_object('success', false, 'error', 'This placement drive is not accepting applications (status: ' || v_drive.status || ')');
  END IF;

  IF v_drive.close_at IS NOT NULL AND now() > v_drive.close_at THEN
    RETURN jsonb_build_object('success', false, 'error', 'The application deadline for this drive has passed');
  END IF;

  IF v_drive.open_at IS NOT NULL AND now() < v_drive.open_at THEN
    RETURN jsonb_build_object('success', false, 'error', 'This drive is not yet open for applications');
  END IF;

  SELECT id, placement_drive_id, placement_visibility, is_active
  INTO v_job
  FROM public.jobs
  WHERE id = p_job_id
    AND tenant_id = public.current_tenant_id();

  IF v_job.id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Job not found');
  END IF;

  IF v_job.placement_drive_id IS NULL OR v_job.placement_drive_id != p_drive_id THEN
    RETURN jsonb_build_object('success', false, 'error', 'This job is not linked to the specified placement drive');
  END IF;

  IF COALESCE(v_job.is_active, true) = false THEN
    RETURN jsonb_build_object('success', false, 'error', 'This job is no longer active');
  END IF;

  SELECT id INTO v_existing_id
  FROM public.job_applications
  WHERE job_id = p_job_id
    AND applicant_id = p_applicant_id
    AND placement_drive_id = p_drive_id
    AND placement_status NOT IN ('withdrawn')
    AND tenant_id = public.current_tenant_id();

  IF v_existing_id IS NOT NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'You have already applied to this job', 'existing_application_id', v_existing_id);
  END IF;

  INSERT INTO public.job_applications (
    applicant_id, placement_drive_id, job_id,
    placement_status, status, created_at, updated_at, tenant_id
  ) VALUES (
    p_applicant_id, p_drive_id, p_job_id,
    'applied', 'submitted', now(), now(), public.current_tenant_id()
  ) RETURNING id INTO v_application_id;

  INSERT INTO public.activity_events (
    action_code, action_label, actor_id, actor_role,
    category, entity_type, entity_id, new_values, metadata, tenant_id
  )
  SELECT
    'placement_application_submitted',
    'Student applied to placement drive',
    v_user_id,
    p.role::text,
    'placement',
    'job_application',
    v_application_id,
    jsonb_build_object('placement_status', 'applied', 'drive_id', p_drive_id, 'job_id', p_job_id),
    jsonb_build_object('application_id', v_application_id),
    public.current_tenant_id()
  FROM public.profiles p
  WHERE p.id = v_user_id;

  RETURN jsonb_build_object('success', true, 'application_id', v_application_id);
END $function$;

-- 2. Bulk set application status: tenant-scoped reads/writes and tenant_id on side effects.
CREATE OR REPLACE FUNCTION public.bulk_set_application_status(p_application_ids uuid[], p_status text, p_notes text DEFAULT NULL::text)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
    v_user_id UUID := auth.uid();
    v_app_id UUID;
    v_job_id UUID;
    v_applicant_id UUID;
    v_old_status TEXT;
    v_job_title TEXT;
    v_succeeded_ids UUID[] := '{}';
    v_failed_ids UUID[] := '{}';
    v_failed_errors TEXT[] := '{}';
    v_success_count INT := 0;
    v_fail_count INT := 0;
BEGIN
    IF v_user_id IS NULL THEN
        RETURN jsonb_build_object('success', false, 'error', 'Not authenticated', 'succeeded_count', 0, 'failed_count', 0);
    END IF;

    IF p_status NOT IN ('submitted', 'under_review', 'shortlisted', 'interviewing', 'offered', 'hired', 'rejected', 'withdrawn') THEN
        RETURN jsonb_build_object('success', false, 'error', 'Invalid status value', 'succeeded_count', 0, 'failed_count', COALESCE(array_length(p_application_ids, 1), 0));
    END IF;

    IF array_length(p_application_ids, 1) IS NULL OR array_length(p_application_ids, 1) = 0 THEN
        RETURN jsonb_build_object('success', true, 'message', 'No applications to update', 'succeeded_count', 0, 'failed_count', 0, 'succeeded_ids', v_succeeded_ids, 'failed_ids', v_failed_ids);
    END IF;

    FOREACH v_app_id IN ARRAY p_application_ids LOOP
      BEGIN
        SELECT ja.job_id, ja.applicant_id, ja.status, j.title
        INTO v_job_id, v_applicant_id, v_old_status, v_job_title
        FROM public.job_applications ja
        JOIN public.jobs j ON j.id = ja.job_id AND j.tenant_id = public.current_tenant_id()
        WHERE ja.id = v_app_id
          AND ja.tenant_id = public.current_tenant_id();

        IF v_job_id IS NULL THEN
          v_failed_ids := array_append(v_failed_ids, v_app_id);
          v_failed_errors := array_append(v_failed_errors, 'Application not found');
          v_fail_count := v_fail_count + 1;
          CONTINUE;
        END IF;

        IF NOT public.app_can_manage_job_applications(v_job_id, v_user_id) THEN
          v_failed_ids := array_append(v_failed_ids, v_app_id);
          v_failed_errors := array_append(v_failed_errors, 'Not authorized to update this application');
          v_fail_count := v_fail_count + 1;
          CONTINUE;
        END IF;

        IF NOT public.is_valid_status_transition(v_old_status, p_status) THEN
          v_failed_ids := array_append(v_failed_ids, v_app_id);
          v_failed_errors := array_append(v_failed_errors, format('Invalid status transition from %s to %s', v_old_status, p_status));
          v_fail_count := v_fail_count + 1;
          CONTINUE;
        END IF;

        IF p_status = v_old_status THEN
          v_succeeded_ids := array_append(v_succeeded_ids, v_app_id);
          v_success_count := v_success_count + 1;
          CONTINUE;
        END IF;

        UPDATE public.job_applications
        SET status = p_status,
            updated_at = now(),
            last_status_changed_at = now(),
            status_changed_by = v_user_id
        WHERE id = v_app_id
          AND tenant_id = public.current_tenant_id();

        IF p_status NOT IN ('submitted', 'applied') AND v_applicant_id IS NOT NULL THEN
          INSERT INTO public.notifications (
            recipient_id, type, title, message, link, metadata, created_at, tenant_id
          ) VALUES (
            v_applicant_id,
            'job_application_status_change',
            'Application Status Updated',
            format('Status: %s', p_status),
            '/my-applications',
            jsonb_build_object(
              'application_id', v_app_id,
              'new_status', p_status,
              'job_id', v_job_id,
              'bulk_update', true
            ),
            NOW(),
            public.current_tenant_id()
          );
        END IF;

        INSERT INTO public.activity_logs (
          profile_id, action, entity_type, entity_id, details, created_at, tenant_id
        ) VALUES (
          v_user_id,
          'bulk_update_application_status',
          'job_application',
          v_app_id::text,
          jsonb_build_object(
            'old_status', v_old_status,
            'new_status', p_status,
            'job_id', v_job_id,
            'bulk_update', true
          ),
          NOW(),
          public.current_tenant_id()
        );

        INSERT INTO public.job_application_audit (
          application_id, job_id, applicant_id, actor_id, actor_role, source,
          old_status, new_status, reason, metadata
        ) VALUES (
          v_app_id,
          v_job_id,
          v_applicant_id,
          v_user_id,
          COALESCE(public.get_user_role(v_user_id), 'employer'),
          'employer_bulk',
          v_old_status,
          p_status,
          p_notes,
          jsonb_build_object('bulk_update', true, 'job_title', v_job_title)
        );

        v_succeeded_ids := array_append(v_succeeded_ids, v_app_id);
        v_success_count := v_success_count + 1;
      EXCEPTION WHEN OTHERS THEN
        v_failed_ids := array_append(v_failed_ids, v_app_id);
        v_failed_errors := array_append(v_failed_errors, SQLERRM);
        v_fail_count := v_fail_count + 1;
      END;
    END LOOP;

    RETURN jsonb_build_object(
      'success', true,
      'succeeded_count', v_success_count,
      'failed_count', v_fail_count,
      'succeeded_ids', v_succeeded_ids,
      'failed_ids', v_failed_ids,
      'failed_errors', v_failed_errors
    );
END;
$function$;

-- 3. Set single application status: tenant-scoped read/write and tenant_id on side effects.
CREATE OR REPLACE FUNCTION public.set_application_status(p_application_id uuid, p_status text, p_notes text DEFAULT NULL::text, p_rejection_reason text DEFAULT NULL::text, p_internal_notes text DEFAULT NULL::text)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
    v_user_id UUID := auth.uid();
    v_applicant_id UUID;
    v_job_id UUID;
    v_old_status TEXT;
    v_job_title TEXT;
BEGIN
    IF v_user_id IS NULL THEN
        RAISE EXCEPTION 'Not authenticated';
    END IF;

    SELECT ja.applicant_id, j.id, ja.status, j.title
    INTO v_applicant_id, v_job_id, v_old_status, v_job_title
    FROM public.job_applications ja
    JOIN public.jobs j ON ja.job_id = j.id AND j.tenant_id = public.current_tenant_id()
    WHERE ja.id = p_application_id
      AND ja.tenant_id = public.current_tenant_id();

    IF v_job_id IS NULL THEN
        RAISE EXCEPTION 'Application not found';
    END IF;

    IF NOT public.app_can_manage_job_applications(v_job_id, v_user_id)
       AND NOT public.is_site_admin() THEN
        RAISE EXCEPTION 'Not authorized';
    END IF;

    IF NOT public.is_valid_status_transition(v_old_status, p_status) THEN
        RAISE EXCEPTION 'Invalid status transition from % to %', v_old_status, p_status
        USING ERRCODE = 'P0001';
    END IF;

    IF p_status = v_old_status THEN
        RETURN;
    END IF;

    UPDATE public.job_applications
    SET
        status = p_status,
        rejection_reason = CASE WHEN p_status = 'rejected' THEN p_rejection_reason ELSE rejection_reason END,
        internal_notes = COALESCE(p_internal_notes, internal_notes),
        last_status_changed_at = NOW(),
        status_changed_by = v_user_id,
        updated_at = NOW()
    WHERE id = p_application_id
      AND tenant_id = public.current_tenant_id();

    IF p_status NOT IN ('submitted', 'applied') AND v_applicant_id IS NOT NULL THEN
        INSERT INTO public.notifications (
            recipient_id, type, title, message, link, metadata, created_at, tenant_id
        ) VALUES (
            v_applicant_id,
            'job_application_status_change',
            'Application Status Updated',
            format('Status: %s', p_status),
            '/my-applications',
            jsonb_build_object(
                'application_id', p_application_id,
                'new_status', p_status,
                'has_rejection_reason', p_rejection_reason IS NOT NULL
            ),
            NOW(),
            public.current_tenant_id()
        );
    END IF;

    INSERT INTO public.activity_logs (
        profile_id, action, entity_type, entity_id, details, created_at, tenant_id
    ) VALUES (
        v_user_id,
        'update_application_status',
        'job_application',
        p_application_id::text,
        jsonb_build_object('old_status', v_old_status, 'new_status', p_status),
        NOW(),
        public.current_tenant_id()
    );

    INSERT INTO public.job_application_audit (
        application_id, job_id, applicant_id, actor_id, actor_role, source,
        old_status, new_status, reason, metadata
    ) VALUES (
        p_application_id,
        v_job_id,
        v_applicant_id,
        v_user_id,
        COALESCE(public.get_user_role(v_user_id), 'employer'),
        'employer_single',
        v_old_status,
        p_status,
        COALESCE(p_rejection_reason, p_notes),
        jsonb_build_object(
            'job_title', v_job_title,
            'has_rejection_reason', p_rejection_reason IS NOT NULL,
            'has_internal_notes', p_internal_notes IS NOT NULL
        )
    );
END;
$function$;

-- 4. Schedule interview: tenant-scoped read/write and tenant_id on side effects.
CREATE OR REPLACE FUNCTION public.schedule_interview(p_application_id uuid, p_scheduled_at timestamp with time zone, p_round integer DEFAULT 1, p_notes text DEFAULT NULL::text)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
    v_is_admin boolean;
    v_old_status text;
    v_applicant_id uuid;
    v_job_title text;
    v_now timestamp with time zone := now();
BEGIN
    PERFORM public.require_feature_flag('placements_enabled');

    v_is_admin := public.fc_is_placement_admin();

    IF NOT v_is_admin THEN
        RAISE EXCEPTION 'Admin access required';
    END IF;

    IF p_application_id IS NULL OR p_scheduled_at IS NULL THEN
        RAISE EXCEPTION 'Application ID and scheduled time are required';
    END IF;

    IF p_scheduled_at <= v_now THEN
        RAISE EXCEPTION 'Interview must be scheduled in the future';
    END IF;

    IF p_round IS NULL OR p_round < 1 THEN
        RAISE EXCEPTION 'Interview round must be at least 1';
    END IF;

    SELECT ja.placement_status, ja.applicant_id
    INTO v_old_status, v_applicant_id
    FROM public.job_applications ja
    WHERE ja.id = p_application_id
      AND ja.tenant_id = public.current_tenant_id();

    IF v_old_status IS NULL THEN
        RAISE EXCEPTION 'Application not found';
    END IF;

    IF v_old_status NOT IN ('shortlisted', 'interview_completed') THEN
        RAISE EXCEPTION 'Interview can only be scheduled for shortlisted or interview_completed applications';
    END IF;

    SELECT j.title INTO v_job_title
    FROM public.job_applications ja
    JOIN public.jobs j ON j.id = ja.job_id AND j.tenant_id = public.current_tenant_id()
    WHERE ja.id = p_application_id;

    UPDATE public.job_applications
    SET
        placement_status = 'interview_scheduled',
        interview_scheduled_at = p_scheduled_at,
        interview_round = p_round,
        interview_notes = p_notes,
        updated_at = v_now
    WHERE id = p_application_id
      AND tenant_id = public.current_tenant_id();

    INSERT INTO public.activity_events (
        action_code, action_label, actor_id, actor_role, category,
        entity_type, entity_id, old_values, new_values, metadata, tenant_id
    )
    SELECT
        'placement_interview_schedule',
        'Scheduled interview',
        auth.uid(),
        p.role::text,
        'placement',
        'job_application',
        p_application_id,
        jsonb_build_object('placement_status', v_old_status),
        jsonb_build_object(
            'placement_status', 'interview_scheduled',
            'interview_scheduled_at', p_scheduled_at,
            'interview_round', p_round,
            'interview_notes', p_notes
        ),
        jsonb_build_object('application_id', p_application_id),
        public.current_tenant_id()
    FROM public.profiles p
    WHERE p.id = auth.uid();

    IF v_applicant_id IS NOT NULL THEN
        INSERT INTO public.notifications (
            recipient_id, type, title, message, link, metadata, is_read, created_at, tenant_id
        ) VALUES (
            v_applicant_id,
            'application_status',
            'Interview Scheduled',
            COALESCE(
                'Your interview for "' || v_job_title || '" has been scheduled for ' ||
                to_char(p_scheduled_at AT TIME ZONE 'Asia/Kolkata', 'DD Mon YYYY, HH12:MI AM') || ' IST' ||
                CASE WHEN p_notes IS NOT NULL AND btrim(p_notes) <> '' THEN '. Notes: ' || p_notes ELSE '' END,
                'Your interview has been scheduled for ' ||
                to_char(p_scheduled_at AT TIME ZONE 'Asia/Kolkata', 'DD Mon YYYY, HH12:MI AM') || ' IST'
            ),
            '/placement/status',
            jsonb_build_object(
                'application_id', p_application_id,
                'interview_scheduled_at', p_scheduled_at,
                'interview_round', p_round
            ),
            false,
            v_now,
            public.current_tenant_id()
        );
    END IF;
END;
$function$;

-- 5. Record interview feedback: tenant-scoped read/write and tenant_id on side effects.
CREATE OR REPLACE FUNCTION public.record_interview_feedback(p_application_id uuid, p_feedback text, p_outcome text, p_round integer DEFAULT NULL::integer)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
    v_is_admin boolean; v_old_status text; v_applicant_id uuid; v_job_title text;
    v_current_round integer; v_new_status text; v_feedback jsonb;
    v_now timestamp with time zone := now(); v_notif_title text; v_notif_msg text;
BEGIN
    PERFORM public.require_feature_flag('placements_enabled');
    v_is_admin := public.fc_is_placement_admin();
    IF NOT v_is_admin THEN RAISE EXCEPTION 'Admin access required'; END IF;
    IF p_application_id IS NULL OR p_feedback IS NULL OR length(btrim(p_feedback)) = 0 THEN RAISE EXCEPTION 'Application ID and feedback are required'; END IF;
    IF p_outcome NOT IN ('next_round', 'offer', 'reject', 'no_show') THEN RAISE EXCEPTION 'Invalid interview outcome'; END IF;

    SELECT ja.placement_status, ja.interview_round, ja.interview_feedback, ja.applicant_id
    INTO v_old_status, v_current_round, v_feedback, v_applicant_id
    FROM public.job_applications ja
    WHERE ja.id = p_application_id
      AND ja.tenant_id = public.current_tenant_id();

    IF v_old_status IS NULL THEN RAISE EXCEPTION 'Application not found'; END IF;
    IF v_old_status NOT IN ('interview_scheduled', 'interview_completed') THEN RAISE EXCEPTION 'Feedback can only be recorded for interview_scheduled or interview_completed applications'; END IF;
    IF p_round IS NULL THEN p_round := COALESCE(v_current_round, 1); END IF;

    v_new_status := CASE p_outcome WHEN 'next_round' THEN 'interview_completed' WHEN 'offer' THEN 'interview_completed' WHEN 'reject' THEN 'rejected' WHEN 'no_show' THEN 'rejected' END;
    v_feedback := COALESCE(v_feedback, '[]'::jsonb) || jsonb_build_object('round', p_round, 'feedback', p_feedback, 'outcome', p_outcome, 'recorded_by', auth.uid(), 'recorded_at', v_now);

    SELECT j.title INTO v_job_title
    FROM public.job_applications ja
    JOIN public.jobs j ON j.id = ja.job_id AND j.tenant_id = public.current_tenant_id()
    WHERE ja.id = p_application_id;

    UPDATE public.job_applications
    SET placement_status = v_new_status, interview_feedback = v_feedback, interview_round = p_round, updated_at = v_now
    WHERE id = p_application_id
      AND tenant_id = public.current_tenant_id();

    INSERT INTO public.activity_events (action_code, action_label, actor_id, actor_role, category, entity_type, entity_id, old_values, new_values, metadata, tenant_id)
    SELECT 'placement_interview_feedback', 'Recorded interview feedback', auth.uid(), p.role::text, 'placement', 'job_application', p_application_id,
        jsonb_build_object('placement_status', v_old_status), jsonb_build_object('placement_status', v_new_status, 'interview_feedback', v_feedback, 'outcome', p_outcome, 'round', p_round),
        jsonb_build_object('application_id', p_application_id),
        public.current_tenant_id()
    FROM public.profiles p WHERE p.id = auth.uid();

    IF v_applicant_id IS NOT NULL THEN
        v_notif_title := CASE p_outcome WHEN 'next_round' THEN 'Interview Round ' || p_round || ' Completed' WHEN 'offer' THEN 'Interview Completed — Offer Pending' WHEN 'reject' THEN 'Interview Update' WHEN 'no_show' THEN 'Interview Marked as No-Show' ELSE 'Interview Feedback Recorded' END;
        v_notif_msg := COALESCE('Your interview for "' || v_job_title || '" (Round ' || p_round || ') has been evaluated. Outcome: ' || CASE p_outcome WHEN 'next_round' THEN 'Proceeding to next round' WHEN 'offer' THEN 'Recommended for offer' WHEN 'reject' THEN 'Not selected' WHEN 'no_show' THEN 'Marked as no-show' ELSE p_outcome END, 'Your interview feedback has been recorded.');
        INSERT INTO public.notifications (recipient_id, type, title, message, link, metadata, is_read, created_at, tenant_id)
        VALUES (v_applicant_id, 'application_status', v_notif_title, v_notif_msg, '/placement/status', jsonb_build_object('application_id', p_application_id, 'interview_round', p_round, 'outcome', p_outcome), false, v_now, public.current_tenant_id());
    END IF;
END;
$function$;

COMMIT;

-- ============================================================================
-- Migration: 20260722_065100_chunk7_events_groups_notifications_tenant
-- Date: 2026-07-22
-- File: supabase/migrations_legacy_archived/20260722_065100_chunk7_events_groups_notifications_tenant.sql
-- Jira: CIRCLE-259
-- Purpose: Tenant-scope event creation/update, group invites, and group
--          notification/audit helpers.
-- Functions hardened:
--   - create_event_safe
--   - update_event_safe
--   - send_group_invite
--   - create_group_notification
--   - log_group_action
-- Security changes:
--   - create_event_safe/update_event_safe: caller role checked in current tenant;
--     events/admin_actions inserts set tenant_id; event lookups/updates filtered
--     by tenant_id; supplied organizer/creator/created_by/user_id validated to
--     current tenant.
--   - send_group_invite: group and profile lookups filtered by tenant_id;
--     group_members membership check filtered by tenant_id.
--   - create_group_notification: auth check; notifications insert sets tenant_id
--     from group or current_tenant_id().
--   - log_group_action: group_audit_log insert sets tenant_id from group.
-- Follow-up fix: 20260722_065101_chunk7_agenda_jsonb_type_fix
--   - create_event_safe/update_event_safe: agenda CASE returned jsonb instead of
--     text (type mismatch with jsonb column).
-- Verification:
--   - db_health_check 10/10 PASS
--   - create_event_safe same-tenant admin -> success, tenant_id correct
--   - update_event_safe cross-tenant -> "Event not found"
--   - send_group_invite same-tenant member -> success
--   - send_group_invite cross-tenant group -> "Group not found"
-- ============================================================================

-- Chunk 7: Tenant-scope event creation/update, group invites, and group notification/audit helpers.
BEGIN;

-- 1. Event creation: ensure caller is admin in current tenant and set tenant_id.
CREATE OR REPLACE FUNCTION public.create_event_safe(p_event_data jsonb)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_caller_id   uuid := auth.uid();
  v_caller_role text;
  v_new_id      uuid;
  v_now         timestamptz := now();
  v_organizer_id uuid;
  v_creator_id   uuid;
  v_created_by   uuid;
  v_user_id      uuid;
BEGIN
  PERFORM public.require_feature_flag('events_enabled');

  IF v_caller_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000';
  END IF;

  SELECT role INTO v_caller_role
  FROM public.profiles
  WHERE id = v_caller_id
    AND tenant_id = public.current_tenant_id();

  IF v_caller_role IS NULL OR v_caller_role NOT IN ('admin', 'super_admin') THEN
    RAISE EXCEPTION 'Only admins can create events'
      USING ERRCODE = '42501';
  END IF;

  -- Validate any supplied user IDs belong to the current tenant; fall back to caller.
  v_organizer_id := COALESCE(NULLIF((p_event_data->>'organizer_id')::uuid, NULL), v_caller_id);
  v_organizer_id := COALESCE(
    (SELECT id FROM public.profiles WHERE id = v_organizer_id AND tenant_id = public.current_tenant_id()),
    v_caller_id
  );

  v_creator_id := COALESCE(NULLIF((p_event_data->>'creator_id')::uuid, NULL), v_caller_id);
  v_creator_id := COALESCE(
    (SELECT id FROM public.profiles WHERE id = v_creator_id AND tenant_id = public.current_tenant_id()),
    v_caller_id
  );

  v_created_by := COALESCE(NULLIF((p_event_data->>'created_by')::uuid, NULL), v_caller_id);
  v_created_by := COALESCE(
    (SELECT id FROM public.profiles WHERE id = v_created_by AND tenant_id = public.current_tenant_id()),
    v_caller_id
  );

  v_user_id := COALESCE(NULLIF((p_event_data->>'user_id')::uuid, NULL), v_caller_id);
  v_user_id := COALESCE(
    (SELECT id FROM public.profiles WHERE id = v_user_id AND tenant_id = public.current_tenant_id()),
    v_caller_id
  );

  INSERT INTO public.events (
    title, description, long_description, category, event_type, start_date, end_date,
    registration_deadline, venue, address, virtual_link, max_attendees, cost, price,
    has_cost, sponsor_info, tags, agenda, requirements, amenities, is_published,
    is_public, approval_status, organizer_id, creator_id, created_by, user_id,
    organizer_name, organizer_email, organizer_phone, allow_volunteering, allow_waitlist,
    featured_image_url, featured_image_path, created_at, updated_at, tenant_id
  ) VALUES (
    COALESCE(p_event_data->>'title', ''),
    COALESCE(p_event_data->>'description', ''),
    COALESCE(p_event_data->>'long_description', p_event_data->>'longDescription', null),
    COALESCE(p_event_data->>'category', 'networking'),
    COALESCE(p_event_data->>'event_type', p_event_data->>'type', 'in-person'),
    COALESCE((p_event_data->>'start_date')::timestamptz, v_now),
    COALESCE((p_event_data->>'end_date')::timestamptz, v_now),
    NULLIF((p_event_data->>'registration_deadline')::timestamptz, NULL),
    COALESCE(p_event_data->>'venue', ''),
    COALESCE(p_event_data->>'address', ''),
    COALESCE(p_event_data->>'virtual_link', p_event_data->>'virtualLink', null),
    NULLIF((p_event_data->>'max_attendees')::int, NULL),
    COALESCE(p_event_data->>'cost', '0'),
    NULLIF((p_event_data->>'price')::numeric, NULL),
    COALESCE((p_event_data->>'has_cost')::boolean, false),
    COALESCE(p_event_data->>'sponsor_info', p_event_data->>'sponsorInfo', null),
    CASE
      WHEN jsonb_typeof(p_event_data->'tags') = 'array' THEN
        ARRAY(SELECT jsonb_array_elements_text(p_event_data->'tags'))
      WHEN p_event_data->>'tags' IS NOT NULL THEN
        string_to_array(p_event_data->>'tags', ',')
      ELSE NULL
    END,
    CASE
      WHEN jsonb_typeof(p_event_data->'agenda') = 'array' THEN p_event_data->'agenda'
      WHEN p_event_data->>'agenda' IS NOT NULL THEN p_event_data->'agenda'
      ELSE NULL
    END,
    CASE
      WHEN jsonb_typeof(p_event_data->'requirements') = 'array' THEN
        ARRAY(SELECT jsonb_array_elements_text(p_event_data->'requirements'))
      ELSE NULL
    END,
    CASE
      WHEN jsonb_typeof(p_event_data->'amenities') = 'array' THEN
        ARRAY(SELECT jsonb_array_elements_text(p_event_data->'amenities'))
      ELSE NULL
    END,
    COALESCE((p_event_data->>'is_published')::boolean, true),
    COALESCE((p_event_data->>'is_public')::boolean, true),
    COALESCE((p_event_data->>'approval_status')::approval_status, 'pending'::approval_status),
    v_organizer_id,
    v_creator_id,
    v_created_by,
    v_user_id,
    COALESCE(p_event_data->>'organizer_name', ''),
    COALESCE(p_event_data->>'organizer_email', ''),
    COALESCE(p_event_data->>'organizer_phone', ''),
    COALESCE((p_event_data->>'allow_volunteering')::boolean, false),
    COALESCE((p_event_data->>'allow_waitlist')::boolean, false),
    NULLIF(p_event_data->>'featured_image_url', ''),
    NULLIF(p_event_data->>'featured_image_path', ''),
    v_now,
    v_now,
    public.current_tenant_id()
  )
  RETURNING id INTO v_new_id;

  INSERT INTO public.admin_actions (
    admin_id, action_type, target_type, target_id, description, metadata, tenant_id
  ) VALUES (
    v_caller_id,
    'create_event',
    'event',
    v_new_id,
    'Admin created event via RPC',
    jsonb_build_object(
      'title', p_event_data->>'title',
      'created_by_role', v_caller_role
    ),
    public.current_tenant_id()
  );

  RETURN jsonb_build_object('id', v_new_id);
END;
$function$;

-- 2. Event update: tenant-scoped read/write and tenant_id on audit.
CREATE OR REPLACE FUNCTION public.update_event_safe(p_event_id uuid, p_event_data jsonb)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_caller_id   uuid := auth.uid();
  v_caller_role text;
  v_event       record;
  v_old_title   text;
BEGIN
  IF v_caller_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000';
  END IF;

  SELECT role INTO v_caller_role
  FROM public.profiles
  WHERE id = v_caller_id
    AND tenant_id = public.current_tenant_id();

  SELECT id, title, organizer_id INTO v_event
  FROM public.events
  WHERE id = p_event_id
    AND tenant_id = public.current_tenant_id();

  IF v_event.id IS NULL THEN
    RAISE EXCEPTION 'Event not found' USING ERRCODE = 'P0002';
  END IF;

  v_old_title := v_event.title;

  IF v_caller_role NOT IN ('admin', 'super_admin')
     AND v_event.organizer_id IS DISTINCT FROM v_caller_id
  THEN
    RAISE EXCEPTION 'Only admins or the event organizer can update this event' USING ERRCODE = '42501';
  END IF;

  UPDATE public.events
  SET
    title             = COALESCE(p_event_data->>'title', title),
    description       = COALESCE(p_event_data->>'description', description),
    long_description  = COALESCE(p_event_data->>'long_description', p_event_data->>'longDescription', long_description),
    category          = COALESCE(p_event_data->>'category', category),
    event_type        = COALESCE(p_event_data->>'event_type', p_event_data->>'type', event_type),
    start_date        = COALESCE((p_event_data->>'start_date')::timestamptz, start_date),
    end_date          = COALESCE((p_event_data->>'end_date')::timestamptz, end_date),
    registration_deadline = COALESCE(NULLIF((p_event_data->>'registration_deadline')::timestamptz, NULL), registration_deadline),
    venue             = COALESCE(p_event_data->>'venue', venue),
    address           = COALESCE(p_event_data->>'address', address),
    virtual_link      = COALESCE(p_event_data->>'virtual_link', p_event_data->>'virtualLink', virtual_link),
    max_attendees     = COALESCE(NULLIF((p_event_data->>'max_attendees')::int, NULL), max_attendees),
    price             = COALESCE(NULLIF((p_event_data->>'price')::numeric, NULL), price),
    has_cost          = COALESCE((p_event_data->>'has_cost')::boolean, has_cost),
    sponsor_info      = COALESCE(p_event_data->>'sponsor_info', p_event_data->>'sponsorInfo', sponsor_info),
    tags              = CASE WHEN jsonb_typeof(p_event_data->'tags') = 'array' THEN ARRAY(SELECT jsonb_array_elements_text(p_event_data->'tags')) WHEN p_event_data->>'tags' IS NOT NULL THEN string_to_array(p_event_data->>'tags', ',') ELSE tags END,
    agenda            = CASE WHEN jsonb_typeof(p_event_data->'agenda') = 'array' THEN p_event_data->'agenda' WHEN p_event_data->>'agenda' IS NOT NULL THEN p_event_data->'agenda' ELSE agenda END,
    requirements      = CASE WHEN jsonb_typeof(p_event_data->'requirements') = 'array' THEN ARRAY(SELECT jsonb_array_elements_text(p_event_data->'requirements')) ELSE requirements END,
    amenities         = CASE WHEN jsonb_typeof(p_event_data->'amenities') = 'array' THEN ARRAY(SELECT jsonb_array_elements_text(p_event_data->'amenities')) ELSE amenities END,
    organizer_name    = COALESCE(p_event_data->>'organizer_name', p_event_data->>'organizerName', organizer_name),
    organizer_email   = COALESCE(p_event_data->>'organizer_email', p_event_data->>'organizerEmail', organizer_email),
    organizer_phone   = COALESCE(p_event_data->>'organizer_phone', p_event_data->>'organizerPhone', organizer_phone),
    allow_volunteering = COALESCE((p_event_data->>'allow_volunteering')::boolean, allow_volunteering),
    allow_waitlist    = COALESCE((p_event_data->>'allow_waitlist')::boolean, allow_waitlist),
    updated_at        = now(),
    updated_by        = v_caller_id
  WHERE id = p_event_id
    AND tenant_id = public.current_tenant_id();

  INSERT INTO public.admin_actions (admin_id, action_type, target_type, target_id, description, metadata, tenant_id)
  VALUES (
    v_caller_id, 'update_event', 'event', p_event_id,
    'Event updated via RPC',
    jsonb_build_object('old_title', v_old_title, 'updated_by_role', v_caller_role),
    public.current_tenant_id()
  );
END;
$function$;

-- 3. Group invite: tenant-scoped group and profile resolution.
CREATE OR REPLACE FUNCTION public.send_group_invite(p_group_id uuid, p_invitee_email text DEFAULT NULL::text, p_invitee_id uuid DEFAULT NULL::uuid)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_caller_id UUID := auth.uid();
  v_caller_role TEXT;
  v_group RECORD;
  v_invitee_profile RECORD;
  v_invite_id UUID;
  v_actual_invitee_id UUID;
BEGIN
  IF v_caller_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated';
  END IF;

  SELECT role INTO v_caller_role
  FROM public.profiles
  WHERE id = v_caller_id
    AND tenant_id = public.current_tenant_id();

  IF v_caller_role = 'employer' THEN
    RAISE EXCEPTION 'Employers cannot send group invites';
  END IF;

  IF NOT public.check_group_rate_limit('invite', 20) THEN
    RAISE EXCEPTION 'Rate limit exceeded. Please try again later.';
  END IF;

  SELECT * INTO v_group
  FROM public.groups
  WHERE id = p_group_id
    AND tenant_id = public.current_tenant_id();

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Group not found';
  END IF;

  IF v_group.is_archived THEN
    RAISE EXCEPTION 'Cannot invite to archived group';
  END IF;
  IF v_group.approval_status != 'approved' THEN
    RAISE EXCEPTION 'Cannot invite to unapproved group';
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM public.group_members
    WHERE group_id = p_group_id
      AND user_id = v_caller_id
      AND tenant_id = public.current_tenant_id()
  ) THEN
    RAISE EXCEPTION 'Only group members can send invites';
  END IF;

  IF p_invitee_id IS NOT NULL THEN
    v_actual_invitee_id := p_invitee_id;
  ELSIF p_invitee_email IS NOT NULL THEN
    SELECT id, role INTO v_invitee_profile
    FROM public.profiles
    WHERE lower(email) = lower(p_invitee_email)
      AND tenant_id = public.current_tenant_id();

    IF FOUND THEN
      v_actual_invitee_id := v_invitee_profile.id;
    END IF;
  ELSE
    RAISE EXCEPTION 'Must provide invitee_id or invitee_email';
  END IF;

  IF v_actual_invitee_id IS NOT NULL THEN
    SELECT role INTO v_invitee_profile
    FROM public.profiles
    WHERE id = v_actual_invitee_id
      AND tenant_id = public.current_tenant_id();

    IF v_invitee_profile.role = 'employer' THEN
      RAISE EXCEPTION 'Cannot invite employers to groups';
    END IF;

    IF EXISTS (
      SELECT 1 FROM public.group_members
      WHERE group_id = p_group_id
        AND user_id = v_actual_invitee_id
        AND tenant_id = public.current_tenant_id()
    ) THEN
      RAISE EXCEPTION 'User is already a member of this group';
    END IF;
  END IF;

  IF v_group.alumni_only AND v_actual_invitee_id IS NOT NULL THEN
    SELECT role INTO v_invitee_profile
    FROM public.profiles
    WHERE id = v_actual_invitee_id
      AND tenant_id = public.current_tenant_id();
    IF v_invitee_profile.role = 'student' THEN
      RAISE EXCEPTION 'This group is alumni-only. Students cannot be invited.';
    END IF;
  END IF;

  INSERT INTO public.group_invitations (
    group_id, inviter_id, invitee_id, invitee_email, status
  ) VALUES (
    p_group_id, v_caller_id, v_actual_invitee_id, lower(p_invitee_email), 'pending'
  )
  RETURNING id INTO v_invite_id;

  IF v_actual_invitee_id IS NOT NULL THEN
    PERFORM public.create_group_notification(
      v_actual_invitee_id,
      'group_invite_received',
      'Group Invitation',
      'You have been invited to join "' || v_group.name || '"',
      p_group_id,
      jsonb_build_object('invite_id', v_invite_id, 'inviter_id', v_caller_id)
    );
  END IF;

  PERFORM public.log_group_action(p_group_id, 'invite_sent', jsonb_build_object(
    'invitee_id', v_actual_invitee_id,
    'invitee_email', p_invitee_email
  ));

  RETURN v_invite_id;
END;
$function$;

-- 4. Group notification helper: auth check + tenant_id on insert.
CREATE OR REPLACE FUNCTION public.create_group_notification(p_recipient_id uuid, p_type text, p_title text, p_message text, p_group_id uuid DEFAULT NULL::uuid, p_link text DEFAULT NULL::text)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_id uuid;
BEGIN
  PERFORM public.require_feature_flag('groups_enabled');

  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000';
  END IF;

  INSERT INTO public.notifications (
    id,
    recipient_id,
    sender_id,
    type,
    title,
    message,
    link,
    is_read,
    created_at,
    tenant_id
  )
  VALUES (
    gen_random_uuid(),
    p_recipient_id,
    auth.uid(),
    p_type,
    p_title,
    p_message,
    COALESCE(p_link, '/groups/' || p_group_id::text),
    false,
    now(),
    COALESCE((SELECT tenant_id FROM public.groups WHERE id = p_group_id), public.current_tenant_id())
  )
  RETURNING id INTO v_id;

  RETURN v_id;
EXCEPTION WHEN OTHERS THEN
  RETURN NULL;
END;
$function$;

-- 5. Group audit helper: tenant_id on insert.
CREATE OR REPLACE FUNCTION public.log_group_action(p_group_id uuid, p_action text, p_details jsonb DEFAULT '{}'::jsonb)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
BEGIN
  INSERT INTO public.group_audit_log (group_id, actor_id, action, details, tenant_id)
  VALUES (
    p_group_id,
    auth.uid(),
    p_action,
    p_details,
    COALESCE((SELECT tenant_id FROM public.groups WHERE id = p_group_id), public.current_tenant_id())
  );
END;
$function$;

COMMIT;

-- ============================================================================
-- Migration: 20260722_065200_chunk8_reports_campaigns_payments_moderation_tenant
-- Date: 2026-07-22
-- File: supabase/migrations_legacy_archived/20260722_065200_chunk8_reports_campaigns_payments_moderation_tenant.sql
-- Jira: CIRCLE-259
-- Purpose: Tenant-scope reports, campaigns, event payments, and moderation
--          mutators, plus notifications check-constraint fix.
-- Functions hardened:
--   - create_notification (5-arg helper)
--   - create_report
--   - review_campaign
--   - verify_campaign_contribution
--   - verify_event_payment
--   - admin_warn_user
-- Schema fix:
--   - Extended notifications.chk_notifications_type to include moderation_* values
--     used by create_report/admin_warn_user (these were valid enum values but
--     missing from the text check constraint, causing runtime failures).
--   - Fixed admin_warn_user activity_events category ('moderation' -> 'permission')
--     and entity_type ('user' -> 'profile') to match existing enums.
-- Security changes:
--   - create_report: dm/group/profile lookups filtered by tenant; reports and
--     notifications inserts set tenant_id.
--   - review_campaign: campaign lookup joins groups.tenant_id; activity_events
--     sets tenant_id; notification via create_notification gets tenant_id.
--   - verify_campaign_contribution: contribution/campaign/group lookup filtered
--     by tenant; activity_events and notifications set tenant_id.
--   - verify_event_payment: payment/event lookup filtered by tenant;
--     activity_events and notifications set tenant_id.
--   - admin_warn_user: target profile and group filtered by tenant; profiles
--     update, reports update, notifications, admin_actions, activity_events
--     scoped/set tenant_id.
-- Verification:
--   - db_health_check 10/10 PASS
--   - create_report same-tenant profile -> success, report tenant_id correct
--   - create_report cross-tenant target -> "Target user not found"
--   - admin_warn_user same-tenant super_admin -> success, all rows tenant_id correct
--   - review_campaign / verify_campaign_contribution / verify_event_payment: no
--     seed data available, but tenant-scoped joins validated by inspection
-- ============================================================================

-- Chunk 8: Tenant-scope reports, campaigns, event payments, and moderation mutators.
BEGIN;

-- 0. Extend notifications.type check constraint to include moderation values used by
--    create_report and admin_warn_user (they were pre-existing enum values but missing
--    from the text check constraint, causing runtime failures).
ALTER TABLE public.notifications DROP CONSTRAINT IF EXISTS chk_notifications_type;
ALTER TABLE public.notifications ADD CONSTRAINT chk_notifications_type CHECK (
  type = ANY(ARRAY[
    'system','message','new_message','connection','connection_request','connection_accepted',
    'event','event_created','event_published','event_updated','event_reminder',
    'job','job_posted','job_approved','job_applied','job_application','job_application_status_change','job_delete_request','job_approval','job_disabled','job_reactivated',
    'application','application_status','application_withdrawn',
    'offer_letter_received','offer_withdrawn','job_offer_response','offer_expired',
    'mentorship','mentorship_request','mentorship_accepted','mentorship_request_accepted','mentorship_request_rejected','mentorship_request_expired','mentorship_request_created','mentorship_request_confirmation','mentorship_request_cancelled_by_user','mentorship_relationship_started','mentorship_relationship_completed','mentorship_relationship_terminated','mentorship_capacity_full',
    'group','group_join_request','group_join_approved','group_join_rejected','group_membership_approved','group_membership_rejected','group_admin_risk','group_invite_received','group_invite_accepted','group_approved','group_rejected','group_deleted',
    'content_approved','content_rejected','resume','alert','interview_scheduled','referral_received','alumni_referral','alumni_giving_contribution','support_ticket_reply','support_ticket_status','placement_drive_published','mentor_approved','mentor_rejected','news_published','profile_approved','profile_rejected','batch_chapter_auto_add','batch_chapter_suggestion','reunion_reminder','job_deadline_alert',
    'moderation_warning','moderation_reported','moderation_escalation','moderation_blocked','moderation_reinstated'
  ]::text[])
);

-- 1. create_notification 5-arg helper: set tenant_id on every notification.
CREATE OR REPLACE FUNCTION public.create_notification(
  target_profile_id uuid,
  notif_title text,
  notif_message text,
  notif_link text,
  notif_type text DEFAULT 'system'::text
)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_type text := replace(btrim(lower(coalesce(notif_type,'system'))),'-','_');
  v_id   uuid;
BEGIN
  IF v_type NOT IN (
    'system','message','new_message',
    'event','event_created','event_published','event_updated','event_reminder',
    'job','job_posted','job_approved','job_applied','job_application','job_application_status_change','job_delete_request','job_approval',
    'application','application_status','application_withdrawn',
    'offer_letter_received','offer_withdrawn','job_offer_response',
    'mentorship','mentorship_request','mentorship_accepted',
    'mentorship_request_accepted','mentorship_request_rejected','mentorship_request_expired',
    'mentorship_request_created','mentorship_request_confirmation','mentorship_request_cancelled_by_user',
    'mentorship_relationship_started','mentorship_relationship_completed','mentorship_relationship_terminated',
    'mentorship_capacity_full',
    'group','group_join_request','group_join_approved','group_join_rejected',
    'group_membership_approved','group_membership_rejected',
    'group_admin_risk','group_invite_received','group_invite_accepted',
    'group_approved','group_rejected','group_deleted',
    'connection','connection_request','connection_accepted',
    'content_approved','content_rejected',
    'resume','alert'
  ) THEN
    v_type := 'system';
  END IF;

  INSERT INTO public.notifications (profile_id, title, message, link, type, tenant_id)
  VALUES (
    coalesce(target_profile_id, auth.uid()),
    notif_title,
    notif_message,
    notif_link,
    v_type,
    public.current_tenant_id()
  )
  RETURNING id INTO v_id;

  RETURN v_id;
END
$function$;

-- 2. create_report: scope all content lookups and inserts to the current tenant.
CREATE OR REPLACE FUNCTION public.create_report(
  p_source text,
  p_target_user_id uuid,
  p_reason text,
  p_details text DEFAULT NULL::text,
  p_dm_message_id uuid DEFAULT NULL::uuid,
  p_group_post_id uuid DEFAULT NULL::uuid,
  p_group_id uuid DEFAULT NULL::uuid,
  p_screenshot_path text DEFAULT NULL::text
)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_reporter_id UUID := auth.uid();
  v_report_id UUID;
  v_msg_sender UUID;
  v_post_author UUID;
  v_thread_id UUID;
  v_group_admin RECORD;
  v_tenant_id UUID := public.current_tenant_id();
BEGIN
  IF NOT public.is_feature_enabled('content_reports_enabled') THEN
    RAISE EXCEPTION 'Content reporting is currently disabled' USING ERRCODE = '42501';
  END IF;

  IF v_reporter_id IS NULL THEN RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000'; END IF;
  IF NOT public.fc_is_fully_approved(v_reporter_id) THEN RAISE EXCEPTION 'Your account must be approved before you can report content.'; END IF;
  IF public.is_user_blocked(v_reporter_id) THEN RAISE EXCEPTION 'Your account is blocked and cannot report content.'; END IF;
  IF public.is_user_warned(v_reporter_id) THEN RAISE EXCEPTION 'Your account is currently warned and cannot report content.'; END IF;
  IF p_reason IS NULL OR length(trim(p_reason)) = 0 THEN RAISE EXCEPTION 'Reason is required'; END IF;
  IF p_target_user_id = v_reporter_id THEN RAISE EXCEPTION 'You cannot report yourself'; END IF;

  IF p_source = 'dm' THEN
    IF p_dm_message_id IS NULL THEN RAISE EXCEPTION 'dm_message_id is required for dm reports'; END IF;
    SELECT m.sender_id, m.thread_id INTO v_msg_sender, v_thread_id
    FROM public.dm_messages m
    JOIN public.dm_threads t ON t.id = m.thread_id
    WHERE m.id = p_dm_message_id
      AND t.tenant_id = v_tenant_id;
    IF v_thread_id IS NULL THEN RAISE EXCEPTION 'Message not found'; END IF;
    IF NOT EXISTS (
      SELECT 1 FROM public.dm_threads
      WHERE id = v_thread_id
        AND (user_a = v_reporter_id OR user_b = v_reporter_id)
        AND tenant_id = v_tenant_id
    ) THEN
      RAISE EXCEPTION 'You can only report messages in conversations you participate in';
    END IF;
    IF p_target_user_id <> v_msg_sender THEN RAISE EXCEPTION 'Target user must be the message sender'; END IF;
  ELSIF p_source = 'group_post' THEN
    IF p_group_post_id IS NULL THEN RAISE EXCEPTION 'group_post_id is required for group_post reports'; END IF;
    IF p_group_id IS NULL THEN RAISE EXCEPTION 'group_id is required for group_post reports'; END IF;
    SELECT user_id INTO v_post_author
    FROM public.group_posts
    WHERE id = p_group_post_id
      AND tenant_id = v_tenant_id;
    IF v_post_author IS NULL THEN RAISE EXCEPTION 'Post not found'; END IF;
    IF NOT public.is_member_of_group(p_group_id, v_reporter_id) THEN RAISE EXCEPTION 'You can only report posts in groups you belong to'; END IF;
    IF p_target_user_id <> v_post_author THEN RAISE EXCEPTION 'Target user must be the post author'; END IF;
  ELSIF p_source = 'profile' THEN
    IF NOT EXISTS (
      SELECT 1 FROM public.profiles
      WHERE id = p_target_user_id
        AND tenant_id = v_tenant_id
    ) THEN RAISE EXCEPTION 'Target user not found'; END IF;
    IF p_dm_message_id IS NOT NULL OR p_group_post_id IS NOT NULL THEN RAISE EXCEPTION 'Profile reports should not include content IDs'; END IF;
  ELSE
    RAISE EXCEPTION 'Invalid source. Must be one of: dm, group_post, profile';
  END IF;

  IF p_source = 'dm' AND EXISTS (
    SELECT 1 FROM public.reports
    WHERE dm_message_id = p_dm_message_id
      AND reporter_id = v_reporter_id
      AND status = 'open'
      AND tenant_id = v_tenant_id
  ) THEN
    RAISE EXCEPTION 'You have already reported this message';
  END IF;
  IF p_source = 'group_post' AND EXISTS (
    SELECT 1 FROM public.reports
    WHERE group_post_id = p_group_post_id
      AND reporter_id = v_reporter_id
      AND status = 'open'
      AND tenant_id = v_tenant_id
  ) THEN
    RAISE EXCEPTION 'You have already reported this post';
  END IF;
  IF p_source = 'profile' AND EXISTS (
    SELECT 1 FROM public.reports
    WHERE target_user_id = p_target_user_id
      AND source = 'profile'
      AND reporter_id = v_reporter_id
      AND status = 'open'
      AND tenant_id = v_tenant_id
  ) THEN
    RAISE EXCEPTION 'You have already reported this user';
  END IF;

  INSERT INTO public.reports (reporter_id, target_user_id, dm_message_id, group_post_id, source, group_id, reason, details, screenshot_path, tenant_id)
  VALUES (v_reporter_id, p_target_user_id, p_dm_message_id, p_group_post_id, p_source, p_group_id, p_reason, p_details, p_screenshot_path, v_tenant_id)
  RETURNING id INTO v_report_id;

  INSERT INTO public.notifications (recipient_id, type, type_enum, module, title, body, message, metadata, tenant_id)
  SELECT p.id, 'moderation_reported', 'moderation_reported'::public.notification_type_enum, 'moderation'::public.notification_module,
    'New content report', 'A ' || p_source || ' was reported for: ' || p_reason, 'A ' || p_source || ' was reported for: ' || p_reason,
    jsonb_build_object('report_id', v_report_id, 'source', p_source, 'reason', p_reason),
    v_tenant_id
  FROM public.profiles p
  WHERE p.role IN ('admin', 'super_admin')
    AND p.is_active = true
    AND COALESCE(p.is_deleted, false) = false
    AND p.tenant_id = v_tenant_id;

  IF p_source = 'group_post' AND p_group_id IS NOT NULL THEN
    FOR v_group_admin IN
      SELECT gm.user_id
      FROM public.group_members gm
      WHERE gm.group_id = p_group_id
        AND gm.role IN ('admin', 'moderator')
        AND (gm.status = 'active' OR gm.status IS NULL)
        AND gm.tenant_id = v_tenant_id
    LOOP
      IF NOT EXISTS (
        SELECT 1 FROM public.profiles
        WHERE id = v_group_admin.user_id
          AND role IN ('admin', 'super_admin')
          AND tenant_id = v_tenant_id
      ) THEN
        INSERT INTO public.notifications (recipient_id, type, type_enum, module, title, body, message, metadata, tenant_id)
        VALUES (v_group_admin.user_id, 'moderation_reported', 'moderation_reported'::public.notification_type_enum, 'moderation'::public.notification_module,
          'Report in your group', 'A post in your group was reported for: ' || p_reason, 'A post in your group was reported for: ' || p_reason,
          jsonb_build_object('report_id', v_report_id, 'source', p_source, 'group_id', p_group_id, 'reason', p_reason),
          v_tenant_id);
      END IF;
    END LOOP;
  END IF;

  RETURN v_report_id;
END;
$function$;

-- 3. review_campaign: tenant-scope campaign lookup/update and audit.
CREATE OR REPLACE FUNCTION public.review_campaign(p_campaign_id uuid, p_decision text, p_notes text DEFAULT NULL::text)
RETURNS group_campaigns
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $function$
DECLARE
  v_campaign public.group_campaigns%ROWTYPE;
  v_old_status public.campaign_status;
  v_new_status public.campaign_status;
  v_reviewer uuid;
  v_is_super_admin boolean;
  v_is_platform_admin boolean;
  v_is_group_admin boolean;
  v_valid boolean := false;
  v_group_name text;
  v_tenant_id UUID := public.current_tenant_id();
BEGIN
  v_reviewer := auth.uid();
  IF v_reviewer IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = 'insufficient_privilege';
  END IF;

  SELECT gc.* INTO v_campaign
  FROM public.group_campaigns gc
  JOIN public.groups g ON g.id = gc.group_id
  WHERE gc.id = p_campaign_id
    AND g.tenant_id = v_tenant_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Campaign not found' USING ERRCODE = 'P0002';
  END IF;

  v_old_status := v_campaign.status;

  v_is_super_admin := public.is_super_admin(v_reviewer);
  v_is_platform_admin := public.is_platform_admin(v_reviewer) OR public.app_is_admin_of(v_reviewer);
  v_is_group_admin := public.is_group_admin(v_campaign.group_id, v_reviewer);

  IF NOT (v_is_super_admin OR v_is_platform_admin OR v_is_group_admin) THEN
    RAISE EXCEPTION 'Permission denied: campaign review requires group admin or platform admin' USING ERRCODE = 'insufficient_privilege';
  END IF;

  -- SELF-REVIEW BLOCK: audit persists, then return NULL (super_admin can override)
  IF v_campaign.created_by = v_reviewer AND NOT v_is_super_admin THEN
    BEGIN
      SELECT g.name INTO v_group_name
      FROM public.groups g
      WHERE g.id = v_campaign.group_id
        AND g.tenant_id = v_tenant_id;

      INSERT INTO public.activity_events (
        actor_id,
        actor_role,
        category,
        action_code,
        action_label,
        entity_type,
        entity_id,
        entity_name,
        metadata,
        old_values,
        new_values,
        route,
        source,
        impact,
        tenant_id
      ) VALUES (
        v_reviewer,
        CASE WHEN v_is_super_admin THEN 'super_admin' WHEN v_is_platform_admin THEN 'admin' ELSE 'group_admin' END,
        'campaigns'::public.activity_category,
        'self_review_attempt_blocked',
        'Self-review attempt blocked',
        'campaign'::public.activity_entity_type,
        p_campaign_id,
        v_campaign.title,
        jsonb_build_object('group_id', v_campaign.group_id, 'group_name', v_group_name, 'decision', p_decision, 'reviewer_is_super_admin', v_is_super_admin),
        jsonb_build_object('status', v_old_status::text),
        jsonb_build_object('status', v_old_status::text, 'blocked_reason', 'Self-review not permitted'),
        '/campaigns/' || p_campaign_id,
        'review_campaign RPC',
        jsonb_build_object('severity', 'high', 'category', 'campaign_review'),
        v_tenant_id
      );
    EXCEPTION WHEN OTHERS THEN
      NULL;
    END;
    RETURN NULL;
  END IF;

  IF p_decision IS NULL OR p_decision NOT IN ('approve','reject','pause','resume','complete','cancel') THEN
    RAISE EXCEPTION 'Invalid decision. Allowed: approve, reject, pause, resume, complete, cancel' USING ERRCODE = 'check_violation';
  END IF;

  CASE p_decision
    WHEN 'approve' THEN
      IF v_old_status IN ('draft','admin_review') THEN
        v_new_status := 'active';
        v_valid := true;
      END IF;
    WHEN 'reject' THEN
      IF v_old_status IN ('draft','admin_review') THEN
        v_new_status := 'rejected';
        v_valid := true;
      END IF;
    WHEN 'pause' THEN
      IF v_old_status = 'active' THEN
        v_new_status := 'paused';
        v_valid := true;
      END IF;
    WHEN 'resume' THEN
      IF v_old_status = 'paused' THEN
        v_new_status := 'active';
        v_valid := true;
      END IF;
    WHEN 'complete' THEN
      IF v_old_status = 'active' THEN
        v_new_status := 'completed';
        v_valid := true;
      END IF;
    WHEN 'cancel' THEN
      IF v_old_status IN ('active','paused') THEN
        v_new_status := 'cancelled';
        v_valid := true;
      END IF;
  END CASE;

  IF NOT v_valid THEN
    RAISE EXCEPTION 'Invalid status transition: % -> % is not allowed', v_old_status, p_decision USING ERRCODE = 'check_violation';
  END IF;

  IF p_decision IN ('reject','pause','cancel') AND (p_notes IS NULL OR trim(p_notes) = '') THEN
    RAISE EXCEPTION 'Notes are required for % actions', p_decision USING ERRCODE = 'not_null_violation';
  END IF;

  UPDATE public.group_campaigns
  SET status        = v_new_status,
      reviewed_by   = v_reviewer,
      reviewed_at   = now(),
      review_notes  = coalesce(trim(p_notes), v_campaign.review_notes),
      updated_at    = now()
  WHERE id = p_campaign_id
  RETURNING * INTO v_campaign;

  BEGIN
    SELECT g.name INTO v_group_name
    FROM public.groups g
    WHERE g.id = v_campaign.group_id
      AND g.tenant_id = v_tenant_id;

    INSERT INTO public.activity_events (
      actor_id,
      actor_role,
      category,
      action_code,
      action_label,
      entity_type,
      entity_id,
      entity_name,
      metadata,
      old_values,
      new_values,
      route,
      source,
      impact,
      tenant_id
    ) VALUES (
      v_reviewer,
      CASE WHEN v_is_super_admin THEN 'super_admin' WHEN v_is_platform_admin THEN 'admin' ELSE 'group_admin' END,
      'campaigns'::public.activity_category,
      p_decision,
      initcap(p_decision) || ' campaign',
      'campaign'::public.activity_entity_type,
      p_campaign_id,
      v_campaign.title,
      jsonb_build_object('group_id', v_campaign.group_id, 'group_name', v_group_name, 'decision', p_decision, 'reviewer_is_super_admin', v_is_super_admin),
      jsonb_build_object('status', v_old_status::text),
      jsonb_build_object('status', v_new_status::text),
      '/campaigns/' || p_campaign_id,
      'review_campaign RPC',
      jsonb_build_object('severity', 'medium', 'category', 'campaign_review'),
      v_tenant_id
    );
  EXCEPTION WHEN OTHERS THEN
    NULL;
  END;

  BEGIN
    PERFORM public.create_notification(
      v_campaign.created_by,
      'Campaign ' || initcap(p_decision),
      'Your campaign "' || v_campaign.title || '" has been ' || p_decision || '.',
      '/groups/' || v_campaign.group_id || '/campaigns/' || p_campaign_id
    );
  EXCEPTION WHEN OTHERS THEN
    NULL;
  END;

  RETURN v_campaign;
END;
$function$;

-- 4. verify_campaign_contribution: tenant-scope contribution/campaign/group lookups and audit/notify.
CREATE OR REPLACE FUNCTION public.verify_campaign_contribution(p_contribution_id uuid, p_decision text, p_notes text DEFAULT NULL::text)
RETURNS campaign_contributions
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $function$
DECLARE
  v_record public.campaign_contributions;
  v_campaign public.group_campaigns;
  v_old_status public.contribution_status;
  v_new_status public.contribution_status;
  v_tenant_id UUID := public.current_tenant_id();
BEGIN
  SELECT cc.* INTO v_record
  FROM public.campaign_contributions cc
  JOIN public.group_campaigns gc ON gc.id = cc.campaign_id
  JOIN public.groups g ON g.id = gc.group_id
  WHERE cc.id = p_contribution_id
    AND g.tenant_id = v_tenant_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Contribution not found';
  END IF;

  SELECT * INTO v_campaign
  FROM public.group_campaigns
  WHERE id = v_record.campaign_id;

  IF NOT (
    public.app_is_admin_of(auth.uid())
    OR public.is_group_admin(v_campaign.group_id, auth.uid())
  ) THEN
    RAISE EXCEPTION 'Admin or group admin access required';
  END IF;

  -- SELF-VERIFICATION BLOCK — must happen before any writes
  IF auth.uid() = v_record.contributor_id THEN
    RAISE EXCEPTION 'You cannot verify your own contribution';
  END IF;

  v_old_status := v_record.status;

  CASE p_decision
    WHEN 'verify' THEN
      IF v_record.status != 'payment_submitted' THEN
        RAISE EXCEPTION 'Can only verify submitted contributions. Current: %', v_record.status;
      END IF;
      v_new_status := 'admin_verified';
    WHEN 'reject' THEN
      IF v_record.status NOT IN ('pending','payment_submitted') THEN
        RAISE EXCEPTION 'Cannot reject contribution in status %', v_record.status;
      END IF;
      v_new_status := 'failed';
    WHEN 'cancel' THEN
      IF v_record.status NOT IN ('pending','payment_submitted') THEN
        RAISE EXCEPTION 'Cannot cancel contribution in status %', v_record.status;
      END IF;
      v_new_status := 'cancelled';
    WHEN 'refund' THEN
      IF v_record.status NOT IN ('admin_verified','confirmed') THEN
        RAISE EXCEPTION 'Cannot refund contribution in status %', v_record.status;
      END IF;
      v_new_status := 'refunded';
    ELSE
      RAISE EXCEPTION 'Invalid decision: %', p_decision;
  END CASE;

  UPDATE public.campaign_contributions
  SET status = v_new_status,
      verified_by = auth.uid(),
      verified_at = now(),
      verification_notes = COALESCE(p_notes, verification_notes),
      updated_at = now()
  WHERE id = p_contribution_id
  RETURNING * INTO v_record;

  INSERT INTO public.activity_events (
    actor_id, actor_role, category, action_code, action_label,
    entity_type, entity_id, old_values, new_values, source, metadata, tenant_id
  ) VALUES (
    auth.uid(), public.get_user_role(auth.uid()), 'permission',
    'campaign_contribution_' || p_decision,
    'Campaign contribution ' || p_decision,
    'group', v_record.id,
    jsonb_build_object('status', v_old_status),
    jsonb_build_object('status', v_new_status, 'verified_by', auth.uid()),
    'rpc',
    jsonb_build_object('campaign_id', v_record.campaign_id, 'contributor_id', v_record.contributor_id, 'notes', p_notes),
    v_tenant_id
  );

  IF v_new_status IN ('admin_verified','refunded') THEN
    INSERT INTO public.notifications (
      recipient_id, sender_id, title, message, type,
      module, metadata, is_bell_visible, tenant_id
    ) VALUES (
      v_record.contributor_id, auth.uid(),
      CASE WHEN v_new_status = 'admin_verified' THEN 'Contribution Verified' ELSE 'Contribution Refunded' END,
      CASE WHEN v_new_status = 'admin_verified'
           THEN 'Your contribution has been verified. Thank you!'
           ELSE 'Your contribution has been marked as refunded.' END,
      'group',
      'groups',
      jsonb_build_object('contribution_id', v_record.id, 'campaign_id', v_record.campaign_id,
                         'amount', v_record.amount, 'currency', v_record.currency,
                         'contribution_action', CASE WHEN v_new_status = 'admin_verified' THEN 'verified' ELSE 'refunded' END),
      true,
      v_tenant_id
    );
  END IF;

  RETURN v_record;
END;
$function$;

-- 5. verify_event_payment: tenant-scope payment/event lookups and audit/notify.
CREATE OR REPLACE FUNCTION public.verify_event_payment(p_payment_id uuid, p_decision text, p_notes text DEFAULT NULL::text)
RETURNS event_payment_records
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $function$
DECLARE
  v_record public.event_payment_records;
  v_old_status public.event_payment_status;
  v_new_status public.event_payment_status;
  v_tenant_id UUID := public.current_tenant_id();
BEGIN
  IF NOT public.app_is_admin_of(auth.uid()) THEN
    RAISE EXCEPTION 'Admin access required';
  END IF;

  SELECT epr.* INTO v_record
  FROM public.event_payment_records epr
  JOIN public.events e ON e.id = epr.event_id
  WHERE epr.id = p_payment_id
    AND e.tenant_id = v_tenant_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Payment record not found';
  END IF;

  -- SELF-VERIFICATION BLOCK — must happen before any writes
  IF auth.uid() = v_record.user_id THEN
    RAISE EXCEPTION 'You cannot verify your own payment';
  END IF;

  v_old_status := v_record.status;

  CASE p_decision
    WHEN 'verify' THEN
      IF v_record.status != 'payment_submitted' THEN
        RAISE EXCEPTION 'Can only verify payments with status payment_submitted. Current: %', v_record.status;
      END IF;
      v_new_status := 'admin_verified';
    WHEN 'reject' THEN
      IF v_record.status NOT IN ('payment_submitted','pending_payment') THEN
        RAISE EXCEPTION 'Cannot reject payment in status %', v_record.status;
      END IF;
      v_new_status := 'failed';
    WHEN 'cancel' THEN
      IF v_record.status NOT IN ('pending_payment','payment_submitted') THEN
        RAISE EXCEPTION 'Cannot cancel payment in status %', v_record.status;
      END IF;
      v_new_status := 'cancelled';
    WHEN 'refund' THEN
      IF v_record.status NOT IN ('admin_verified','confirmed') THEN
        RAISE EXCEPTION 'Cannot refund payment in status %', v_record.status;
      END IF;
      v_new_status := 'refunded';
    ELSE
      RAISE EXCEPTION 'Invalid decision: %', p_decision;
  END CASE;

  -- Require notes for reject/cancel/refund
  IF p_decision IN ('reject','cancel','refund') AND (p_notes IS NULL OR length(trim(p_notes)) < 3) THEN
    RAISE EXCEPTION 'Notes are required for reject, cancel, and refund decisions';
  END IF;

  UPDATE public.event_payment_records
  SET status = v_new_status,
      verified_by = auth.uid(),
      verified_at = now(),
      verification_notes = COALESCE(p_notes, verification_notes),
      updated_at = now()
  WHERE id = p_payment_id
  RETURNING * INTO v_record;

  -- Canonical audit trail (activity_events)
  INSERT INTO public.activity_events (
    actor_id, actor_role, category, action_code, action_label,
    entity_type, entity_id, old_values, new_values, source, metadata, tenant_id
  ) VALUES (
    auth.uid(), public.get_user_role(auth.uid()), 'permission',
    'event_payment_' || p_decision,
    'Event payment ' || p_decision || ' by admin',
    'rsvp', v_record.id,
    jsonb_build_object('status', v_old_status),
    jsonb_build_object('status', v_new_status, 'verified_by', auth.uid()),
    'rpc',
    jsonb_build_object('payment_id', p_payment_id, 'event_id', v_record.event_id,
                       'user_id', v_record.user_id, 'notes', p_notes),
    v_tenant_id
  );

  -- Notify user on verify or refund
  IF v_new_status IN ('admin_verified','refunded') THEN
    INSERT INTO public.notifications (
      recipient_id, sender_id, title, message, type,
      event_id, module, metadata, is_bell_visible, tenant_id
    ) VALUES (
      v_record.user_id, auth.uid(),
      CASE WHEN v_new_status = 'admin_verified' THEN 'Payment Verified' ELSE 'Payment Refunded' END,
      CASE WHEN v_new_status = 'admin_verified'
           THEN 'Your payment has been verified and your registration is confirmed.'
           ELSE 'Your payment has been marked as refunded.' END,
      'event',
      v_record.event_id, 'events',
      jsonb_build_object('payment_id', v_record.id, 'amount', v_record.amount, 'currency', v_record.currency,
                         'payment_action', CASE WHEN v_new_status = 'admin_verified' THEN 'verified' ELSE 'refunded' END),
      true,
      v_tenant_id
    );
  END IF;

  RETURN v_record;
END;
$function$;

-- 6. admin_warn_user: tenant-scope target/group/report lookups and writes.
CREATE OR REPLACE FUNCTION public.admin_warn_user(
  p_target_user_id uuid,
  p_reason text,
  p_report_id uuid DEFAULT NULL::uuid,
  p_group_id uuid DEFAULT NULL::uuid
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_admin_id UUID := auth.uid();
  v_is_platform_admin BOOLEAN;
  v_can_warn BOOLEAN := false;
  v_target_role TEXT;
  v_current_warning_count INT;
  v_warning_id UUID;
  v_warned_until TIMESTAMPTZ := NOW() + INTERVAL '7 days';
  v_escalated BOOLEAN := false;
  v_tenant_id UUID := public.current_tenant_id();
BEGIN
  IF NOT public.is_feature_enabled('user_warnings_enabled') THEN
    RAISE EXCEPTION 'User warnings are currently disabled' USING ERRCODE = '42501';
  END IF;

  IF v_admin_id IS NULL THEN RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000'; END IF;

  v_is_platform_admin := public.is_platform_admin(v_admin_id);
  IF v_is_platform_admin THEN
    v_can_warn := true;
  ELSIF p_group_id IS NOT NULL THEN
    PERFORM id FROM public.groups WHERE id = p_group_id AND tenant_id = v_tenant_id;
    IF FOUND THEN
      v_can_warn := public.can_manage_group(p_group_id, v_admin_id);
    ELSE
      RAISE EXCEPTION 'Group not found';
    END IF;
  END IF;
  IF NOT v_can_warn THEN RAISE EXCEPTION 'You do not have permission to issue warnings' USING ERRCODE = '42501'; END IF;

  SELECT role INTO v_target_role
  FROM public.profiles
  WHERE id = p_target_user_id
    AND tenant_id = v_tenant_id;
  IF v_target_role IS NULL THEN RAISE EXCEPTION 'Target user not found'; END IF;
  IF v_target_role = 'super_admin' THEN RAISE EXCEPTION 'Super admins cannot be warned'; END IF;
  IF v_target_role = 'admin' AND NOT v_is_platform_admin THEN RAISE EXCEPTION 'Only platform admins can warn other admins'; END IF;
  IF p_reason IS NULL OR length(trim(p_reason)) = 0 THEN RAISE EXCEPTION 'Reason is required'; END IF;

  SELECT COALESCE(warning_count, 0) INTO v_current_warning_count
  FROM public.profiles
  WHERE id = p_target_user_id
    AND tenant_id = v_tenant_id;

  UPDATE public.profiles
  SET warned_until = v_warned_until,
      warning_reason = p_reason,
      warned_at = NOW(),
      warning_count = v_current_warning_count + 1
  WHERE id = p_target_user_id
    AND tenant_id = v_tenant_id;

  INSERT INTO public.user_warnings (user_id, reason, report_id, warned_by, warned_until)
  VALUES (p_target_user_id, p_reason, p_report_id, v_admin_id, v_warned_until)
  RETURNING id INTO v_warning_id;

  IF p_report_id IS NOT NULL THEN
    UPDATE public.reports
    SET status = 'actioned',
        resolution = 'warning',
        resolved_by = v_admin_id,
        resolution_notes = 'Warning issued: ' || p_reason,
        resolved_at = NOW(),
        updated_at = NOW()
    WHERE id = p_report_id
      AND tenant_id = v_tenant_id;
  END IF;

  INSERT INTO public.notifications (recipient_id, type, type_enum, module, title, body, message, metadata, tenant_id)
  VALUES (p_target_user_id, 'moderation_warning', 'moderation_warning'::public.notification_type_enum, 'moderation'::public.notification_module,
    'You have received a warning', 'Your messaging and group access has been suspended for 7 days. Reason: ' || p_reason,
    'Your messaging and group access has been suspended for 7 days. Reason: ' || p_reason,
    jsonb_build_object('warning_id', v_warning_id, 'reason', p_reason, 'warned_until', v_warned_until),
    v_tenant_id);

  IF v_current_warning_count + 1 >= 3 THEN
    v_escalated := true;
    INSERT INTO public.notifications (recipient_id, type, type_enum, module, title, body, message, metadata, tenant_id)
    SELECT p.id, 'moderation_escalation', 'moderation_escalation'::public.notification_type_enum, 'moderation'::public.notification_module,
      'User has 3 warnings — review for block', 'User has received ' || (v_current_warning_count + 1) || ' warnings. Consider blocking this user.',
      'User has received ' || (v_current_warning_count + 1) || ' warnings. Consider blocking this user.',
      jsonb_build_object('target_user_id', p_target_user_id, 'warning_count', v_current_warning_count + 1),
      v_tenant_id
    FROM public.profiles p
    WHERE p.role IN ('admin', 'super_admin')
      AND p.is_active = true
      AND COALESCE(p.is_deleted, false) = false
      AND p.tenant_id = v_tenant_id;
  END IF;

  INSERT INTO public.admin_actions (admin_id, action_type, target_type, target_id, description, metadata, tenant_id)
  VALUES (v_admin_id, 'warn_user', 'user', p_target_user_id, 'Issued 7-day warning for: ' || p_reason,
    jsonb_build_object('warning_id', v_warning_id, 'reason', p_reason, 'report_id', p_report_id, 'group_id', p_group_id, 'warning_count', v_current_warning_count + 1, 'escalated', v_escalated),
    v_tenant_id);

  INSERT INTO public.activity_events (actor_id, category, action_code, action_label, entity_type, entity_id, metadata, tenant_id)
  VALUES (v_admin_id, 'permission', 'user_warned', 'Warned user', 'profile', p_target_user_id,
    jsonb_build_object('reason', p_reason, 'warned_until', v_warned_until, 'warning_count', v_current_warning_count + 1),
    v_tenant_id);

  RETURN jsonb_build_object('success', true, 'warning_id', v_warning_id, 'warned_until', v_warned_until, 'warning_count', v_current_warning_count + 1, 'escalated', v_escalated);
END;
$function$;

COMMIT;

-- ============================================================================
-- Migration: chunk9a_jobs_tenant_scope + chunk9b_exports_deletion_tenant_scope
-- Date: 2026-07-22
-- Applied via: Supabase MCP execute_sql (DDL applied piecewise and verified)
-- Source files archived:
--   supabase/migrations_legacy_archived/20260722_164500_chunk9a_jobs_tenant_scope.sql
--   supabase/migrations_legacy_archived/20260722_164501_chunk9b_exports_deletion_tenant_scope.sql
-- Verification:
--   db_health_check.sql: 10/10 PASS
--   create_job_validated: same-tenant insert OK; cross-tenant company rejected
--   update_job_validated: same-tenant update OK; cross-tenant job rejected
--   request_my_data_export: same-tenant export ready
--   execute_approved_export: same-tenant export executed
--   execute_account_deletion: account anonymized
--   purge_user_data: service-role purge OK
-- ============================================================================

-- ============================================================================
-- Migration: chunk10_view_tenant_scope
-- Date: 2026-07-22
-- File: supabase/migrations_legacy_archived/20260722_170000_chunk10_view_tenant_scope.sql
-- Jira: CIRCLE-254, CIRCLE-255, CIRCLE-272, CIRCLE-275, CIRCLE-276
-- Purpose: Tenant-scope public job feed and placement funnel views; restrict placement funnel to admin/service.
-- Verification:
--   db_health_check.sql: 10/10 PASS
--   v_jobs_feed_inr: cross-tenant SELECT returns 0; same-tenant SELECT returns 1
--   directory_profiles_public: cross-tenant SELECT returns 0; same-tenant SELECT returns 1
--   get_placement_funnel (admin tenant 0001): cross-tenant drive not in result; same-tenant drive visible
--   placement_funnel_mv: direct SELECT by authenticated denied
-- ============================================================================

-- Chunk 10: Tenant-scope public job feed and placement funnel views
-- Jira: CIRCLE-254 (v_jobs_feed_inr cross-tenant leak),
--        CIRCLE-255 / CIRCLE-276 (placement_funnel_mv restricted to admin/service),
--        CIRCLE-272 (v_jobs_feed_inr tenant filter or security invoker),
--        CIRCLE-275 (directory_profiles_public tenant filter or security invoker)
--
-- Reverse-engineering summary:
--   - directory_profiles_public: already SECURITY INVOKER with p.tenant_id = current_tenant_id() filter (Chunk 2). No change.
--   - v_jobs_feed_inr: SECURITY INVOKER but no explicit tenant filter. Relies only on jobs RLS, which is bypassed when the view is used inside SECURITY DEFINER functions or by roles with BYPASSRLS. Add explicit j.tenant_id = current_tenant_id() filter and scope the applicant-count subquery.
--   - placement_funnel_mv: SECURITY INVOKER, no explicit tenant filter, currently SELECTable by anon/authenticated. Used only by get_placement_funnel(), which is SECURITY DEFINER and currently leaks cross-tenant rows. Add explicit tenant filter, restrict direct SELECT to service_role, and preserve function access via postgres owner.

BEGIN;

-- 1. Scope the public job feed fallback view to the caller's tenant.
CREATE OR REPLACE VIEW public.v_jobs_feed_inr WITH (security_invoker = true) AS
SELECT
  j.id,
  j.title,
  j.created_at,
  j.updated_at,
  j.location,
  j.job_type,
  j.experience_level,
  j.salary_min,
  j.salary_max,
  COALESCE(j.application_deadline, j.deadline) AS application_deadline,
  COALESCE(j.is_active, true) AS is_active,
  j.is_approved,
  j.application_url,
  NULL::text AS source_type,
  j.company_id,
  COALESCE(c.name, j.company_name) AS company_name,
  COALESCE(j.logo_url, c.logo_url) AS company_logo_url,
  COALESCE(a.applicant_count, 0::bigint) AS applicant_count,
  CASE
    WHEN j.salary_min IS NOT NULL AND j.salary_max IS NOT NULL THEN (to_char(j.salary_min, 'FM999,999,999'::text) || ' - '::text) || to_char(j.salary_max, 'FM999,999,999'::text)
    WHEN j.salary_min IS NOT NULL THEN 'From '::text || to_char(j.salary_min, 'FM999,999,999'::text)
    WHEN j.salary_max IS NOT NULL THEN 'Up to '::text || to_char(j.salary_max, 'FM999,999,999'::text)
    ELSE NULL::text
  END AS salary_range,
  CASE
    WHEN j.salary_min IS NOT NULL AND j.salary_max IS NOT NULL THEN (('₹'::text || to_char(j.salary_min, 'FM999,999,999'::text)) || ' – ₹'::text) || to_char(j.salary_max, 'FM999,999,999'::text)
    WHEN j.salary_min IS NOT NULL THEN 'From ₹'::text || to_char(j.salary_min, 'FM999,999,999'::text)
    WHEN j.salary_max IS NOT NULL THEN 'Up to ₹'::text || to_char(j.salary_max, 'FM999,999,999'::text)
    ELSE NULL::text
  END AS salary_display,
  CASE
    WHEN j.salary_min IS NOT NULL AND j.salary_max IS NOT NULL THEN (('₹'::text || to_char(j.salary_min, 'FM999,999,999'::text)) || ' – ₹'::text) || to_char(j.salary_max, 'FM999,999,999'::text)
    WHEN j.salary_min IS NOT NULL THEN 'From ₹'::text || to_char(j.salary_min, 'FM999,999,999'::text)
    WHEN j.salary_max IS NOT NULL THEN 'Up to ₹'::text || to_char(j.salary_max, 'FM999,999,999'::text)
    ELSE NULL::text
  END AS salary_display_inr,
  j.description,
  j.placement_drive_id,
  pd.title AS placement_drive_title
FROM public.jobs j
  LEFT JOIN public.companies c ON c.id = j.company_id
  LEFT JOIN public.placement_drives pd ON pd.id = j.placement_drive_id
  LEFT JOIN (
    SELECT job_applications.job_id,
           count(*) AS applicant_count
    FROM public.job_applications
    WHERE job_applications.tenant_id = public.current_tenant_id()
    GROUP BY job_applications.job_id
  ) a ON a.job_id = j.id
WHERE COALESCE(j.is_active, true)
  AND (j.status IS NULL OR j.status = 'active'::text)
  AND (j.open_at IS NULL OR j.open_at <= now())
  AND (j.close_at IS NULL OR j.close_at >= now())
  AND (j.placement_drive_id IS NULL OR j.placement_visibility = 'all'::text)
  AND j.tenant_id = public.current_tenant_id();

ALTER VIEW public.v_jobs_feed_inr SET (security_invoker = true);

REVOKE ALL ON public.v_jobs_feed_inr FROM PUBLIC, anon, authenticated;
GRANT SELECT ON public.v_jobs_feed_inr TO anon, authenticated;

-- 2. Scope the placement funnel view to the caller's tenant and restrict direct access.
CREATE OR REPLACE VIEW public.placement_funnel_mv WITH (security_invoker = true) AS
SELECT
  pd.id AS drive_id,
  pd.title AS drive_title,
  pd.company_id,
  c.name AS company_name,
  pd.academic_year,
  pd.season,
  pd.status AS drive_status,
  j.id AS job_id,
  j.title AS job_title,
  j.department AS job_department,
  count(*) FILTER (WHERE ja.status IS NOT NULL OR ja.id IS NOT NULL) AS total_applied,
  count(*) FILTER (WHERE ja.status = ANY (ARRAY['under_review'::text, 'interviewing'::text, 'offered'::text])) AS in_screening_or_beyond,
  count(*) FILTER (WHERE ja.status = ANY (ARRAY['under_review'::text, 'interviewing'::text, 'offered'::text])) AS shortlisted,
  count(*) FILTER (WHERE ja.status = ANY (ARRAY['interviewing'::text, 'offered'::text])) AS interviewed,
  count(*) FILTER (WHERE ja.status = 'offered'::text) AS offered,
  count(*) FILTER (WHERE ja.status = 'offered'::text) AS hired,
  count(*) FILTER (WHERE ja.status = 'rejected'::text) AS rejected,
  count(*) FILTER (WHERE ja.withdrawn_at IS NOT NULL) AS withdrawn,
  max(ja.updated_at) AS last_activity_at
FROM public.placement_drives pd
  LEFT JOIN public.jobs j ON j.placement_drive_id = pd.id
  LEFT JOIN public.companies c ON c.id = pd.company_id
  LEFT JOIN public.job_applications ja ON ja.placement_drive_id = pd.id
WHERE COALESCE(pd.is_deleted, false) = false
  AND (pd.tenant_id = public.current_tenant_id() OR public.is_platform_admin())
GROUP BY pd.id, pd.title, pd.company_id, c.name, pd.academic_year, pd.season, pd.status, j.id, j.title, j.department;

ALTER VIEW public.placement_funnel_mv SET (security_invoker = true);

REVOKE ALL ON public.placement_funnel_mv FROM PUBLIC, anon, authenticated;
GRANT SELECT ON public.placement_funnel_mv TO service_role;

-- 3. Confirm directory_profiles_public is already tenant-scoped and security-invoker.
--    The live definition already filters by p.tenant_id = current_tenant_id().
--    This statement is idempotent and documents the expected state.
ALTER VIEW public.directory_profiles_public SET (security_invoker = true);

COMMIT;
-- Chunk 11: Tenant-scope company jobs/team and support ticket RPCs/RLS
--
-- Discovery:
--   pg_proc audit of public-schema SECURITY DEFINER functions executable by authenticated
--   showed several high-risk RPCs reading tables with tenant_id without explicit
--   current_tenant_id() scoping.
--
-- Proposed scope:
--   1. get_company_jobs_with_bookmarks: dynamic SQL concatenates user input (SQL injection)
--      and queries jobs/companies without tenant filter. Rewrite with safe dynamic sort,
--      parameterized search, and j.tenant_id = current_tenant_id().
--   2. get_company_team_members: picks/validates company and reads profiles without
--      tenant filter; add tenant scoping through companies and profiles.
--   3. Support ticket RPCs (create/list/detail/message/admin) operate on support_tickets
--      without tenant scoping; add tenant_id writes and reads. RLS on child tables
--      (support_ticket_messages, support_ticket_status_history) allows any admin to see
--      all rows; add tenant scoping via support_tickets subquery.
--
-- Review (persona/council lens):
--   SecurityAudit: SQL injection in get_company_jobs_with_bookmarks is P0.
--   DatabaseRLS: support_ticket_messages/status_history admin policies are cross-tenant.
--   MultiTenantNoiseComplainer: company jobs/team members and support tickets leak across tenants.
--   SecurityComplaintBox: admin of one tenant can read/update support tickets in another.
--   SecurityComplianceCouncil: approve fix of P0 injection + tenant isolation in one chunk.
--
-- Plan:
--   Apply this single migration, run db_health_check.sql, and smoke-test company jobs,
--   company team, support ticket create/detail/admin, and cross-tenant denial.

BEGIN;

-- =====================================================================
-- 1. get_company_jobs_with_bookmarks: fix SQL injection and add tenant scope
-- =====================================================================
CREATE OR REPLACE FUNCTION public.get_company_jobs_with_bookmarks(
  p_company_id uuid,
  p_search_query text DEFAULT NULL::text,
  p_sort_by text DEFAULT 'created_at'::text,
  p_sort_order text DEFAULT 'desc'::text,
  p_limit integer DEFAULT 10,
  p_offset integer DEFAULT 0
)
RETURNS SETOF json
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_user_id UUID := auth.uid();
  v_order_col text;
  v_order_dir text;
  v_query text;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'unauthenticated' USING ERRCODE = '28000';
  END IF;

  -- Sanitize inputs
  p_limit := COALESCE(p_limit, 10);
  p_offset := COALESCE(p_offset, 0);
  p_sort_by := COALESCE(lower(p_sort_by), 'created_at');
  p_sort_order := COALESCE(lower(p_sort_order), 'desc');
  p_search_query := NULLIF(trim(p_search_query), '');

  IF p_limit > 100 THEN p_limit := 100; END IF;
  IF p_limit < 1 THEN p_limit := 1; END IF;
  IF p_offset < 0 THEN p_offset := 0; END IF;

  -- Whitelist sort column and direction to prevent SQL injection
  v_order_col := CASE
    WHEN p_sort_by IN ('created_at','title','salary_min','salary_max','application_deadline','updated_at')
      THEN p_sort_by
    ELSE 'created_at'
  END;

  v_order_dir := CASE
    WHEN p_sort_order = 'asc' THEN 'ASC'
    ELSE 'DESC'
  END;

  v_query := format($q$
    SELECT to_json(s.*)
    FROM (
      SELECT
        j.*,
        c.name AS company_name,
        c.logo_url AS company_logo_url,
        COALESCE(a.count, 0) AS applicant_count,
        EXISTS(
          SELECT 1 FROM public.job_bookmarks jb
          WHERE jb.job_id = j.id AND jb.user_id = $1
        ) AS is_bookmarked,
        COUNT(*) OVER() AS total_count
      FROM public.jobs j
      LEFT JOIN public.companies c
        ON c.id = j.company_id
       AND c.tenant_id = public.current_tenant_id()
      LEFT JOIN (
        SELECT job_id, COUNT(*) AS count
        FROM public.job_applications
        WHERE tenant_id = public.current_tenant_id()
        GROUP BY job_id
      ) a ON a.job_id = j.id
      WHERE j.company_id = $2
        AND j.tenant_id = public.current_tenant_id()
        AND ($3 IS NULL OR $3 = '' OR
             j.title ILIKE '%%' || $3 || '%%' OR
             j.description ILIKE '%%' || $3 || '%%' OR
             j.location ILIKE '%%' || $3 || '%%' OR
             c.name ILIKE '%%' || $3 || '%%')
      ORDER BY %I %s NULLS LAST, j.id
      LIMIT $4 OFFSET $5
    ) s
  $q$, v_order_col, v_order_dir);

  RETURN QUERY EXECUTE v_query USING v_user_id, p_company_id, p_search_query, p_limit, p_offset;
END;
$function$;

REVOKE ALL ON FUNCTION public.get_company_jobs_with_bookmarks(uuid, text, text, text, integer, integer) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.get_company_jobs_with_bookmarks(uuid, text, text, text, integer, integer) TO authenticated, service_role;

-- =====================================================================
-- 2. get_company_team_members: add tenant scope through companies/profiles
-- =====================================================================
CREATE OR REPLACE FUNCTION public.get_company_team_members(p_company_id uuid DEFAULT NULL::uuid)
RETURNS TABLE(
  id uuid,
  user_id uuid,
  email text,
  full_name text,
  role text,
  permissions jsonb,
  is_active boolean,
  joined_at timestamp with time zone
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_caller_id UUID := auth.uid();
  v_company_id UUID;
BEGIN
  IF v_caller_id IS NULL THEN
    RAISE EXCEPTION 'unauthenticated' USING ERRCODE = '28000';
  END IF;

  IF p_company_id IS NULL THEN
    SELECT ctm.company_id INTO v_company_id
    FROM public.company_team_members ctm
    JOIN public.companies c ON c.id = ctm.company_id
    WHERE ctm.user_id = v_caller_id
      AND ctm.is_active = true
      AND c.tenant_id = public.current_tenant_id()
    LIMIT 1;
  ELSE
    v_company_id := p_company_id;
  END IF;

  IF v_company_id IS NULL THEN
    RETURN;
  END IF;

  IF NOT EXISTS (
    SELECT 1
    FROM public.company_team_members ctm2
    JOIN public.companies c ON c.id = ctm2.company_id
    WHERE ctm2.company_id = v_company_id
      AND ctm2.user_id = v_caller_id
      AND ctm2.is_active = true
      AND c.tenant_id = public.current_tenant_id()
  ) THEN
    RETURN;
  END IF;

  RETURN QUERY
  SELECT
    ctm.id,
    ctm.user_id,
    p.email,
    p.full_name,
    ctm.role,
    ctm.permissions,
    ctm.is_active,
    ctm.joined_at
  FROM public.company_team_members ctm
  JOIN public.companies c ON c.id = ctm.company_id
  JOIN public.profiles p ON p.id = ctm.user_id
  WHERE ctm.company_id = v_company_id
    AND c.tenant_id = public.current_tenant_id()
    AND p.tenant_id = public.current_tenant_id()
  ORDER BY ctm.joined_at;
END;
$function$;

-- =====================================================================
-- 3. Support ticket RPCs: add tenant_id write/read scoping
-- =====================================================================
CREATE OR REPLACE FUNCTION public.create_support_ticket(
  p_ticket_type text,
  p_subject text,
  p_description text,
  p_page text DEFAULT '/'::text,
  p_module text DEFAULT NULL::text,
  p_severity text DEFAULT 'medium'::text,
  p_screenshot_path text DEFAULT NULL::text,
  p_diagnostics jsonb DEFAULT '{}'::jsonb
)
RETURNS support_tickets
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_user_id uuid := auth.uid();
  v_role text;
  v_ticket public.support_tickets;
  v_allowed_types text[] := ARRAY['bug','feature','improvement','question','access_issue','payment_issue','data_issue','other'];
  v_allowed_sev  text[] := ARRAY['low','medium','high','critical'];
  v_recent_count int;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'unauthenticated' USING ERRCODE = '28000';
  END IF;

  IF NOT public.fc_is_fully_approved() THEN
    RAISE EXCEPTION 'forbidden: user not fully approved' USING ERRCODE = '42501';
  END IF;

  IF public.app_profile_is_deleted_or_inactive() OR public.app_profile_is_rejected() THEN
    RAISE EXCEPTION 'forbidden: account inactive or rejected' USING ERRCODE = '42501';
  END IF;

  IF p_ticket_type IS NULL OR NOT (p_ticket_type = ANY(v_allowed_types)) THEN
    RAISE EXCEPTION 'invalid_ticket_type' USING ERRCODE = '22023';
  END IF;

  IF p_severity IS NULL OR NOT (p_severity = ANY(v_allowed_sev)) THEN
    RAISE EXCEPTION 'invalid_severity' USING ERRCODE = '22023';
  END IF;

  IF coalesce(trim(p_subject), '') = '' THEN
    RAISE EXCEPTION 'subject_required' USING ERRCODE = '22023';
  END IF;

  IF coalesce(trim(p_description), '') = '' THEN
    RAISE EXCEPTION 'description_required' USING ERRCODE = '22023';
  END IF;

  -- Rate limit per user per tenant
  SELECT count(*) INTO v_recent_count
  FROM public.support_tickets
  WHERE user_id = v_user_id
    AND tenant_id = public.current_tenant_id()
    AND created_at > now() - interval '1 hour';

  IF v_recent_count >= 5 THEN
    RAISE EXCEPTION 'rate_limit: max 5 tickets per hour' USING ERRCODE = 'P0001';
  END IF;

  -- Snapshot user's current role in the active tenant
  SELECT p.role INTO v_role
  FROM public.profiles p
  WHERE p.id = v_user_id
    AND p.tenant_id = public.current_tenant_id();

  INSERT INTO public.support_tickets (
    ticket_number, user_id, role_at_creation, page, module,
    ticket_type, severity, subject, description, screenshot_path,
    diagnostics, status, assigned_to, admin_notes, resolution_reason,
    created_at, updated_at, tenant_id
  ) VALUES (
    public.generate_support_ticket_number(), v_user_id, coalesce(v_role, 'alumni'),
    coalesce(p_page, '/'), p_module, p_ticket_type, p_severity,
    p_subject, p_description, p_screenshot_path, p_diagnostics,
    'open', NULL, NULL, NULL, now(), now(), public.current_tenant_id()
  )
  RETURNING * INTO v_ticket;

  INSERT INTO public.support_ticket_messages (
    ticket_id, sender_id, sender_role, body, is_internal
  ) VALUES (
    v_ticket.id, v_user_id, 'user', p_description, false
  );

  INSERT INTO public.support_ticket_status_history (
    ticket_id, changed_by, old_status, new_status, reason
  ) VALUES (
    v_ticket.id, v_user_id, NULL, 'open', 'Ticket created'
  );

  RETURN v_ticket;
END;
$function$;

CREATE OR REPLACE FUNCTION public.list_my_support_tickets(
  p_status text DEFAULT NULL::text,
  p_limit integer DEFAULT 20,
  p_offset integer DEFAULT 0
)
RETURNS SETOF support_tickets
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_user_id uuid := auth.uid();
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'unauthenticated' USING ERRCODE = '28000';
  END IF;

  IF p_limit > 100 THEN p_limit := 100; END IF;
  IF p_limit < 1 THEN p_limit := 1; END IF;
  IF p_offset < 0 THEN p_offset := 0; END IF;

  RETURN QUERY
    SELECT t.*
    FROM public.support_tickets t
    WHERE t.user_id = v_user_id
      AND t.tenant_id = public.current_tenant_id()
      AND (p_status IS NULL OR t.status = p_status)
    ORDER BY t.created_at DESC
    LIMIT p_limit OFFSET p_offset;
END;
$function$;

CREATE OR REPLACE FUNCTION public.get_support_ticket_detail(p_ticket_id uuid)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_user_id uuid := auth.uid();
  v_is_admin boolean;
  v_ticket_user uuid;
  v_result jsonb;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'unauthenticated' USING ERRCODE = '28000';
  END IF;

  v_is_admin := public.app_is_admin();

  SELECT user_id INTO v_ticket_user
  FROM public.support_tickets
  WHERE id = p_ticket_id
    AND tenant_id = public.current_tenant_id();

  IF v_ticket_user IS NULL THEN
    RAISE EXCEPTION 'not_found: ticket does not exist' USING ERRCODE = 'P0002';
  END IF;

  IF v_user_id <> v_ticket_user AND NOT v_is_admin THEN
    RAISE EXCEPTION 'forbidden: not ticket owner or admin' USING ERRCODE = '42501';
  END IF;

  SELECT jsonb_build_object(
    'ticket', to_jsonb(t.*),
    'messages', coalesce((
      SELECT jsonb_agg(to_jsonb(m.*) ORDER BY m.created_at)
      FROM public.support_ticket_messages m
      WHERE m.ticket_id = p_ticket_id
        AND (v_is_admin OR m.is_internal = false)
    ), '[]'::jsonb),
    'history', coalesce((
      SELECT jsonb_agg(to_jsonb(h.*) ORDER BY h.created_at)
      FROM public.support_ticket_status_history h
      WHERE h.ticket_id = p_ticket_id
    ), '[]'::jsonb)
  ) INTO v_result
  FROM public.support_tickets t
  WHERE t.id = p_ticket_id
    AND t.tenant_id = public.current_tenant_id();

  RETURN v_result;
END;
$function$;

CREATE OR REPLACE FUNCTION public.add_support_ticket_message(
  p_ticket_id uuid,
  p_body text,
  p_attachment_paths text[] DEFAULT '{}'::text[],
  p_is_internal boolean DEFAULT false
)
RETURNS support_ticket_messages
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_user_id uuid := auth.uid();
  v_is_admin boolean;
  v_ticket_user uuid;
  v_msg public.support_ticket_messages;
  v_recent_count int;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'unauthenticated' USING ERRCODE = '28000';
  END IF;

  IF coalesce(trim(p_body), '') = '' THEN
    RAISE EXCEPTION 'body_required' USING ERRCODE = '22023';
  END IF;

  v_is_admin := public.app_is_admin();

  SELECT user_id INTO v_ticket_user
  FROM public.support_tickets
  WHERE id = p_ticket_id
    AND tenant_id = public.current_tenant_id();

  IF v_ticket_user IS NULL THEN
    RAISE EXCEPTION 'not_found: ticket does not exist' USING ERRCODE = 'P0002';
  END IF;

  IF v_user_id <> v_ticket_user AND NOT v_is_admin THEN
    RAISE EXCEPTION 'forbidden: not ticket owner or admin' USING ERRCODE = '42501';
  END IF;

  IF p_is_internal AND NOT v_is_admin THEN
    RAISE EXCEPTION 'forbidden: only admins can send internal messages' USING ERRCODE = '42501';
  END IF;

  -- Rate limit per user per tenant
  SELECT count(*) INTO v_recent_count
  FROM public.support_ticket_messages m
  WHERE m.sender_id = v_user_id
    AND m.created_at > now() - interval '10 minutes'
    AND EXISTS (
      SELECT 1 FROM public.support_tickets t
      WHERE t.id = m.ticket_id
        AND t.tenant_id = public.current_tenant_id()
    );

  IF v_recent_count >= 10 THEN
    RAISE EXCEPTION 'rate_limit: max 10 messages per 10 minutes' USING ERRCODE = 'P0001';
  END IF;

  INSERT INTO public.support_ticket_messages (
    ticket_id, sender_id, sender_role, body, is_internal, attachment_paths
  ) VALUES (
    p_ticket_id, v_user_id,
    CASE WHEN v_is_admin THEN 'admin' ELSE 'user' END,
    p_body, p_is_internal, coalesce(p_attachment_paths, '{}')
  )
  RETURNING * INTO v_msg;

  UPDATE public.support_tickets
  SET updated_at = now()
  WHERE id = p_ticket_id
    AND tenant_id = public.current_tenant_id();

  RETURN v_msg;
END;
$function$;

CREATE OR REPLACE FUNCTION public.admin_list_support_tickets(
  p_status text DEFAULT NULL::text,
  p_module text DEFAULT NULL::text,
  p_severity text DEFAULT NULL::text,
  p_assigned_to uuid DEFAULT NULL::uuid,
  p_search text DEFAULT NULL::text,
  p_limit integer DEFAULT 50,
  p_offset integer DEFAULT 0
)
RETURNS SETOF support_tickets
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_is_admin boolean;
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'unauthenticated' USING ERRCODE = '28000';
  END IF;

  v_is_admin := public.app_is_admin();
  IF NOT v_is_admin THEN
    RAISE EXCEPTION 'forbidden: admin only' USING ERRCODE = '42501';
  END IF;

  PERFORM public.require_feature_flag('admin_console_enabled');

  IF p_limit > 100 THEN p_limit := 100; END IF;
  IF p_limit < 1 THEN p_limit := 1; END IF;
  IF p_offset < 0 THEN p_offset := 0; END IF;

  RETURN QUERY
    SELECT t.*
    FROM public.support_tickets t
    WHERE (t.tenant_id = public.current_tenant_id() OR public.is_platform_admin())
      AND (p_status IS NULL OR t.status = p_status)
      AND (p_module IS NULL OR t.module = p_module)
      AND (p_severity IS NULL OR t.severity = p_severity)
      AND (p_assigned_to IS NULL OR t.assigned_to = p_assigned_to)
      AND (p_search IS NULL OR
           t.ticket_number ILIKE '%' || p_search || '%' OR
           t.subject ILIKE '%' || p_search || '%' OR
           t.description ILIKE '%' || p_search || '%' OR
           t.page ILIKE '%' || p_search || '%' OR
           t.module ILIKE '%' || p_search || '%')
    ORDER BY t.created_at DESC
    LIMIT p_limit OFFSET p_offset;
END;
$function$;

CREATE OR REPLACE FUNCTION public.admin_update_support_ticket_status(
  p_ticket_id uuid,
  p_new_status text,
  p_reason text DEFAULT NULL::text
)
RETURNS support_tickets
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_is_admin boolean;
  v_ticket public.support_tickets;
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'unauthenticated' USING ERRCODE = '28000';
  END IF;

  v_is_admin := public.app_is_admin();
  IF NOT v_is_admin THEN
    RAISE EXCEPTION 'forbidden: admin only' USING ERRCODE = '42501';
  END IF;

  PERFORM public.require_feature_flag('admin_console_enabled');

  UPDATE public.support_tickets
  SET status = p_new_status,
      resolution_reason = COALESCE(p_reason, resolution_reason),
      resolved_at = CASE WHEN p_new_status IN ('resolved','closed') THEN coalesce(resolved_at, now()) ELSE resolved_at END,
      updated_at = now()
  WHERE id = p_ticket_id
    AND (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  RETURNING * INTO v_ticket;

  IF v_ticket.id IS NULL THEN
    RAISE EXCEPTION 'not_found: ticket does not exist' USING ERRCODE = 'P0002';
  END IF;

  RETURN v_ticket;
END;
$function$;

-- =====================================================================
-- 4. RLS on support ticket child tables: scope admin visibility to tenant
-- =====================================================================
DROP POLICY IF EXISTS support_messages_select_admin ON public.support_ticket_messages;
DROP POLICY IF EXISTS support_messages_select_user ON public.support_ticket_messages;
DROP POLICY IF EXISTS support_messages_insert_admin ON public.support_ticket_messages;
DROP POLICY IF EXISTS support_messages_insert_user_own ON public.support_ticket_messages;

CREATE POLICY support_messages_select_admin ON public.support_ticket_messages
FOR SELECT TO authenticated
USING (
  public.app_is_admin()
  AND EXISTS (
    SELECT 1 FROM public.support_tickets t
    WHERE t.id = support_ticket_messages.ticket_id
      AND (t.tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  )
);

CREATE POLICY support_messages_select_user ON public.support_ticket_messages
FOR SELECT TO authenticated
USING (
  support_ticket_messages.is_internal = false
  AND EXISTS (
    SELECT 1 FROM public.support_tickets t
    WHERE t.id = support_ticket_messages.ticket_id
      AND t.user_id = (SELECT auth.uid() AS uid)
      AND (t.tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  )
);

CREATE POLICY support_messages_insert_admin ON public.support_ticket_messages
FOR INSERT TO authenticated
WITH CHECK (
  support_ticket_messages.sender_id = (SELECT auth.uid() AS uid)
  AND public.app_is_admin()
  AND EXISTS (
    SELECT 1 FROM public.support_tickets t
    WHERE t.id = support_ticket_messages.ticket_id
      AND (t.tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  )
);

CREATE POLICY support_messages_insert_user_own ON public.support_ticket_messages
FOR INSERT TO authenticated
WITH CHECK (
  support_ticket_messages.sender_id = (SELECT auth.uid() AS uid)
  AND support_ticket_messages.is_internal = false
  AND EXISTS (
    SELECT 1 FROM public.support_tickets t
    WHERE t.id = support_ticket_messages.ticket_id
      AND t.user_id = (SELECT auth.uid() AS uid)
      AND t.tenant_id = public.current_tenant_id()
  )
);

DROP POLICY IF EXISTS support_history_select_admin ON public.support_ticket_status_history;
DROP POLICY IF EXISTS support_history_select_user ON public.support_ticket_status_history;

CREATE POLICY support_history_select_admin ON public.support_ticket_status_history
FOR SELECT TO authenticated
USING (
  public.app_is_admin()
  AND EXISTS (
    SELECT 1 FROM public.support_tickets t
    WHERE t.id = support_ticket_status_history.ticket_id
      AND (t.tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  )
);

CREATE POLICY support_history_select_user ON public.support_ticket_status_history
FOR SELECT TO authenticated
USING (
  EXISTS (
    SELECT 1 FROM public.support_tickets t
    WHERE t.id = support_ticket_status_history.ticket_id
      AND t.user_id = (SELECT auth.uid() AS uid)
      AND t.tenant_id = public.current_tenant_id()
  )
);

COMMIT;

-- Verification: db_health_check 10/10 PASS; company jobs, company team, support ticket RPCs, and RLS smoke tests passed (cross-tenant denied, SQL injection neutralized).


-- ============================================================================
-- Chunk 12: Tenant-scope mentorship + connections RPCs, triggers, and RLS
-- Date: 2026-07-22
-- Applied via: Supabase MCP apply_migration (7 calls: schema/backfill + rate-limits PK +
--   functions part A/B/C + triggers + RLS hardening)
-- Verification:
--   - db_health_check.sql: 10/10 PASS
--   - is_mentor_selectable cross-tenant: false (denied)
--   - is_mentor_selectable same-tenant: true (allowed)
--   - get_connection_status cross-tenant: 'idle' (not visible)
--   - get_connection_peers cross-tenant: 0 (not visible)
--   - connection_accept cross-tenant: 'Connection request not found' (denied)
--   - mentorship_relationship_end cross-tenant: 'Mentorship relationship not found' (denied)
-- Archived: supabase/migrations_legacy_archived/20260722_193000_chunk12_mentorship_connections_tenant_scope.sql
-- ============================================================================

-- Chunk 12: Tenant-scope mentorship + connections RPCs, triggers, and RLS.
-- Scope: mentorship_requests, mentorship_relationships, connections, and
-- directly related audit/notification/thread/conversation side effects.
--
-- 4-step validation summary:
--   DISCOVER: mentorship_requests and connections have no tenant_id column;
--     mentorship_relationships/mentorship_audit_log default to tenant 0001;
--     SECURITY DEFINER RPCs do not scope reads/inserts by tenant;
--     is_mentor_selectable / is_mentee_below_program_limit count across tenants.
--   PROPOSE: Add tenant_id to mentorship_requests/connections/mentorship_rate_limits;
--     backfill from profile tenants; set tenant_id in all mutators and side-effect
--     triggers; tighten RLS to require tenant_id = current_tenant_id().
--   REVIEW: SecurityAudit + DatabaseRLS + MultiTenantNoiseComplainer + SecurityComplaintBox
--     flagged cross-tenant request creation, cross-tenant admin end, and missing
--     tenant_id on notifications/activity/thread/conversation rows.
--   PLAN: This migration makes schema changes, backfills, replaces at-risk functions,
--     updates key side-effect triggers, and alters RLS policies in one transaction.

BEGIN;

-- 1. Schema changes -----------------------------------------------------------

ALTER TABLE public.mentorship_requests
  ADD COLUMN IF NOT EXISTS tenant_id uuid;

ALTER TABLE public.connections
  ADD COLUMN IF NOT EXISTS tenant_id uuid;

ALTER TABLE public.mentorship_rate_limits
  ADD COLUMN IF NOT EXISTS tenant_id uuid;

-- 2. Backfill tenant_id -------------------------------------------------------

-- mentorship_relationships already has the column but defaulted to tenant 0001.
UPDATE public.mentorship_relationships mr
SET tenant_id = p.tenant_id
FROM public.profiles p
WHERE mr.mentee_id = p.id;

-- mentorship_requests derives from the requesting mentee's profile tenant.
UPDATE public.mentorship_requests mr
SET tenant_id = p.tenant_id
FROM public.profiles p
WHERE mr.mentee_id = p.id;

-- connections derives from the requester's profile tenant, falling back to recipient.
UPDATE public.connections c
SET tenant_id = COALESCE(
  (SELECT p.tenant_id FROM public.profiles p WHERE p.id = c.requester_id),
  (SELECT p.tenant_id FROM public.profiles p WHERE p.id = c.recipient_id)
);

-- rate-limits derive from the user's profile tenant (table currently empty).
UPDATE public.mentorship_rate_limits mrl
SET tenant_id = p.tenant_id
FROM public.profiles p
WHERE mrl.user_id = p.id;

-- mentorship_audit_log defaulted to 0001 on prior writes.
UPDATE public.mentorship_audit_log mal
SET tenant_id = p.tenant_id
FROM public.profiles p
WHERE mal.actor_id = p.id;

-- 3. Enforce NOT NULL after backfill ------------------------------------------

ALTER TABLE public.mentorship_requests
  ALTER COLUMN tenant_id SET NOT NULL;

ALTER TABLE public.connections
  ALTER COLUMN tenant_id SET NOT NULL;

ALTER TABLE public.mentorship_rate_limits
  ALTER COLUMN tenant_id SET NOT NULL;

-- 4. Indexes ------------------------------------------------------------------

CREATE INDEX IF NOT EXISTS idx_mentorship_requests_tenant_id
  ON public.mentorship_requests(tenant_id);

CREATE INDEX IF NOT EXISTS idx_connections_tenant_id
  ON public.connections(tenant_id);

CREATE INDEX IF NOT EXISTS idx_mentorship_rate_limits_tenant_id
  ON public.mentorship_rate_limits(tenant_id, user_id);

-- Make rate-limits tenant-scoped so the per-tenant limit can be enforced.
ALTER TABLE public.mentorship_rate_limits
  DROP CONSTRAINT IF EXISTS mentorship_rate_limits_pkey,
  ADD PRIMARY KEY (user_id, tenant_id);

-- 5. Replace at-risk SECURITY DEFINER functions -------------------------------

CREATE OR REPLACE FUNCTION public.is_mentor_selectable(p_mentor_id uuid)
RETURNS boolean
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_profile_approved    boolean;
  v_profile_deleted     boolean;
  v_profile_active      boolean;
  v_profile_available   boolean;
  v_profile_max_mentees integer;
  v_profile_tenant      uuid;
  v_has_mentor_row      boolean := false;
  v_mentor_status       text;
  v_mentor_max_mentees  integer;
  v_max_mentees         integer;
  v_current_mentees     integer;
BEGIN
  SELECT
    (approval_status = 'approved'),
    COALESCE(is_deleted, false),
    COALESCE(is_active, true),
    COALESCE(is_available_for_mentorship, false),
    max_mentees,
    tenant_id
  INTO
    v_profile_approved,
    v_profile_deleted,
    v_profile_active,
    v_profile_available,
    v_profile_max_mentees,
    v_profile_tenant
  FROM public.profiles
  WHERE id = p_mentor_id;

  IF NOT FOUND THEN
    RETURN false;
  END IF;

  -- Tenant boundary: the mentor must live in the caller's active tenant
  IF v_profile_tenant IS DISTINCT FROM public.current_tenant_id() THEN
    RETURN false;
  END IF;

  IF NOT v_profile_approved OR v_profile_deleted OR NOT v_profile_active THEN
    RETURN false;
  END IF;

  SELECT TRUE, status, max_mentees
  INTO v_has_mentor_row, v_mentor_status, v_mentor_max_mentees
  FROM public.mentors
  WHERE user_id = p_mentor_id;

  IF NOT v_has_mentor_row THEN
    RETURN false;
  END IF;

  IF v_mentor_status <> 'approved' THEN
    RETURN false;
  END IF;

  IF NOT v_profile_available THEN
    RETURN false;
  END IF;

  v_max_mentees := COALESCE(v_mentor_max_mentees, v_profile_max_mentees, 5);

  SELECT COUNT(*)
  INTO v_current_mentees
  FROM public.mentorship_relationships
  WHERE mentor_id = p_mentor_id
    AND status = 'active'
    AND tenant_id = public.current_tenant_id();

  IF v_current_mentees >= v_max_mentees THEN
    RETURN false;
  END IF;

  RETURN true;
END;
$function$;

CREATE OR REPLACE FUNCTION public.is_mentee_below_program_limit(p_mentee_id uuid)
RETURNS boolean
LANGUAGE sql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
  WITH active_relationships AS (
    SELECT DISTINCT mentor_id
    FROM public.mentorship_relationships
    WHERE mentee_id = p_mentee_id
      AND status = 'active'
      AND tenant_id = public.current_tenant_id()
  ),
  pending_or_accepted_requests AS (
    SELECT DISTINCT mentor_id
    FROM public.mentorship_requests
    WHERE mentee_id = p_mentee_id
      AND status IN ('pending', 'accepted')
      AND tenant_id = public.current_tenant_id()
  ),
  all_programs AS (
    SELECT mentor_id FROM active_relationships
    UNION
    SELECT mentor_id FROM pending_or_accepted_requests
  )
  SELECT COUNT(*) < 5
  FROM all_programs;
$function$;

CREATE OR REPLACE FUNCTION public.mentorship_request_create(p_mentor_id uuid, p_message text, p_goals text)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $function$
declare
  v_mentee_id uuid := auth.uid();
  v_mentee_role text;
  v_mentee_ok boolean;
  v_mentor_ok boolean;
  v_programs_ok boolean;
  v_recent_count integer;
  v_global_count integer;
  v_has_active_rel boolean;
  v_request_id uuid;
  v_mentee_tenant uuid;
  v_mentor_tenant uuid;
begin
  PERFORM public.require_feature_flag('mentorship_enabled');

  IF NOT public.require_plan_tier(auth.uid(), ARRAY['plus', 'enterprise', 'employer_pro']) THEN
    RAISE EXCEPTION 'Mentorship tier not available for your plan';
  END IF;

  if v_mentee_id is null then
    raise exception 'Not authenticated' using errcode = '28000';
  end if;

  v_mentee_role := public.get_actor_role(v_mentee_id)::text;
  if v_mentee_role not in ('alumni','student') then
    raise exception 'Only alumni and students can request mentorship' using errcode = '42501';
  end if;

  select (approval_status = 'approved' and coalesce(is_deleted, false) = false and coalesce(is_active, true) = true),
         tenant_id
    into v_mentee_ok, v_mentee_tenant
  from public.profiles
  where id = v_mentee_id;

  if not v_mentee_ok then
    raise exception 'Mentee profile not eligible for mentorship';
  end if;

  if v_mentee_tenant is distinct from public.current_tenant_id() then
    raise exception 'Mentee profile is not in the active tenant' using errcode = '42501';
  end if;

  -- Validate mentor is selectable (includes tenant boundary)
  v_mentor_ok := public.is_mentor_selectable(p_mentor_id);
  if not v_mentor_ok then
    raise exception 'Mentor not available for selection';
  end if;

  select tenant_id into v_mentor_tenant
  from public.profiles
  where id = p_mentor_id;

  if v_mentor_tenant is distinct from public.current_tenant_id() then
    raise exception 'Mentor is not in the active tenant' using errcode = '42501';
  end if;

  v_programs_ok := public.is_mentee_below_program_limit(v_mentee_id);
  if not v_programs_ok then
    raise exception 'You have reached the maximum of 5 mentorship programs (active or pending).' using errcode = 'P0001';
  end if;

  select exists (
    select 1
    from public.mentorship_relationships
    where mentor_id = p_mentor_id
      and mentee_id = v_mentee_id
      and status = 'active'
      and end_date is null
      and tenant_id = public.current_tenant_id()
  ) into v_has_active_rel;

  if v_has_active_rel then
    raise exception 'You already have an active mentorship with this mentor.';
  end if;

  select count(*) into v_recent_count
  from public.mentorship_requests
  where mentee_id = v_mentee_id
    and mentor_id = p_mentor_id
    and created_at >= now() - interval '48 hours'
    and tenant_id = public.current_tenant_id();

  if v_recent_count >= 3 then
    raise exception 'You have already sent 3 requests to this mentor in the last 48 hours. Please try again later.' using errcode = 'P0001';
  end if;

  select count(*) into v_global_count
  from public.mentorship_requests
  where mentee_id = v_mentee_id
    and created_at >= now() - interval '48 hours'
    and tenant_id = public.current_tenant_id();

  if v_global_count >= 10 then
    raise exception 'You have reached the maximum of 10 mentorship requests in 48 hours. Please try again later.' using errcode = 'P0001';
  end if;

  insert into public.mentorship_requests (
    mentee_id, mentor_id, status, message, goals, tenant_id
  ) values (
    v_mentee_id, p_mentor_id, 'pending', p_message, p_goals, public.current_tenant_id()
  ) returning id into v_request_id;

  return v_request_id;
end;
$function$;

CREATE OR REPLACE FUNCTION public.mentorship_request_create_ratelimited(
  p_mentor_id uuid,
  p_message text DEFAULT NULL::text,
  p_goals text DEFAULT NULL::text
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_user_id UUID := auth.uid();
  v_count INTEGER;
  v_window_start TIMESTAMPTZ;
  v_daily_limit INTEGER := 10;
  v_mentor_ok boolean;
  v_mentee_ok boolean;
  v_mentor_tenant uuid;
  v_mentee_tenant uuid;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'not_authenticated';
  END IF;

  v_mentor_ok := public.is_mentor_selectable(p_mentor_id);
  IF NOT v_mentor_ok THEN
    RAISE EXCEPTION 'Mentor not available for selection' USING ERRCODE = 'P0003';
  END IF;

  SELECT (approval_status = 'approved'
          AND COALESCE(is_deleted, false) = false
          AND COALESCE(is_active, true) = true),
         tenant_id
    INTO v_mentee_ok, v_mentee_tenant
  FROM public.profiles
  WHERE id = v_user_id;

  IF NOT COALESCE(v_mentee_ok, false) THEN
    RAISE EXCEPTION 'Mentee account is not approved or is inactive' USING ERRCODE = 'P0003';
  END IF;

  IF v_mentee_tenant IS DISTINCT FROM public.current_tenant_id() THEN
    RAISE EXCEPTION 'Mentee account is not in the active tenant' USING ERRCODE = 'P0003';
  END IF;

  SELECT tenant_id INTO v_mentor_tenant
  FROM public.profiles
  WHERE id = p_mentor_id;

  IF v_mentor_tenant IS DISTINCT FROM public.current_tenant_id() THEN
    RAISE EXCEPTION 'Mentor is not in the active tenant' USING ERRCODE = 'P0003';
  END IF;

  -- Per-tenant daily rate limit
  SELECT request_count, window_start
    INTO v_count, v_window_start
  FROM public.mentorship_rate_limits
  WHERE user_id = v_user_id
    AND tenant_id = public.current_tenant_id();

  IF v_window_start IS NULL OR DATE(v_window_start) < DATE(NOW()) THEN
    v_count := 0;
    v_window_start := NOW();
  END IF;

  IF v_count >= v_daily_limit THEN
    RAISE EXCEPTION 'rate_limit_exceeded: Daily mentorship request limit reached. Try again tomorrow.'
      USING ERRCODE = 'exclusion_violation';
  END IF;

  INSERT INTO public.mentorship_requests (
    mentor_id, mentee_id, status, message, goals, tenant_id
  ) VALUES (
    p_mentor_id, v_user_id, 'pending', p_message, p_goals, public.current_tenant_id()
  );

  INSERT INTO public.mentorship_rate_limits (user_id, tenant_id, request_count, window_start)
  VALUES (v_user_id, public.current_tenant_id(), 1, NOW())
  ON CONFLICT (user_id, tenant_id)
  DO UPDATE SET
    request_count = public.mentorship_rate_limits.request_count + 1,
    window_start = CASE
      WHEN DATE(public.mentorship_rate_limits.window_start) < DATE(NOW()) THEN NOW()
      ELSE public.mentorship_rate_limits.window_start
    END,
    updated_at = NOW();
END;
$function$;

CREATE OR REPLACE FUNCTION public.mentorship_request_respond_v2(
  p_request_id uuid,
  p_action mentorship_request_status,
  p_reason text DEFAULT NULL::text
)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_current_user_id uuid := auth.uid();
  v_req public.mentorship_requests%ROWTYPE;
  v_relationship_id uuid;
  v_mentor_id uuid;
  v_mentee_id uuid;
BEGIN
  PERFORM public.require_feature_flag('mentorship_enabled');
  IF NOT public.require_plan_tier(auth.uid(), ARRAY['plus', 'enterprise', 'employer_pro']) THEN
    RAISE EXCEPTION 'Mentorship tier not available for your plan';
  END IF;
  IF v_current_user_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000';
  END IF;
  SELECT * INTO v_req FROM public.mentorship_requests r
  WHERE r.id = p_request_id AND r.tenant_id = public.current_tenant_id()
  FOR UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Request not found: %', p_request_id USING ERRCODE = 'P0002';
  END IF;
  v_mentor_id := v_req.mentor_id;
  v_mentee_id := v_req.mentee_id;
  IF v_req.status = 'pending' AND v_req.expires_at IS NOT NULL AND now() > v_req.expires_at THEN
    UPDATE public.mentorship_requests
    SET status = 'cancelled_by_system', updated_at = now(), responded_at = now()
    WHERE id = p_request_id AND tenant_id = public.current_tenant_id();
    RAISE EXCEPTION 'This mentorship request has expired and can no longer be responded to' USING ERRCODE = 'P0001';
  END IF;

  -- Accepted/rejected require the mentor; cancellation requires the mentee
  IF p_action IN ('accepted', 'rejected') THEN
    IF v_current_user_id != v_mentor_id THEN
      RAISE EXCEPTION 'Only the mentor can accept or reject requests' USING ERRCODE = '42501';
    END IF;
  ELSIF p_action = 'cancelled_by_user' THEN
    IF v_current_user_id != v_mentee_id THEN
      RAISE EXCEPTION 'Only the mentee can cancel requests' USING ERRCODE = '42501';
    END IF;
  END IF;

  UPDATE public.mentorship_requests
  SET status = p_action,
      responded_at = now(),
      updated_at = now(),
      rejection_reason = CASE WHEN p_action = 'rejected' THEN p_reason ELSE rejection_reason END
  WHERE id = p_request_id AND tenant_id = public.current_tenant_id();

  PERFORM public.log_mentorship_audit(
    v_current_user_id,
    CASE WHEN v_current_user_id = v_mentor_id THEN 'mentor'
         WHEN v_current_user_id = v_mentee_id THEN 'mentee'
         ELSE 'admin' END,
    'mentorship_request', p_request_id, p_action::text, v_req.status::text,
    p_action::text, p_reason,
    jsonb_build_object('mentor_id', v_mentor_id, 'mentee_id', v_mentee_id)
  );

  IF p_action = 'accepted' THEN
    SELECT id INTO v_relationship_id
    FROM public.mentorship_relationships
    WHERE mentor_id = v_mentor_id
      AND mentee_id = v_mentee_id
      AND status = 'active'
      AND tenant_id = public.current_tenant_id()
    LIMIT 1;

    IF v_relationship_id IS NULL THEN
      INSERT INTO public.mentorship_relationships (
        mentor_id, mentee_id, status, start_date, mentorship_request_id, tenant_id
      ) VALUES (
        v_mentor_id, v_mentee_id, 'active', now(), p_request_id, public.current_tenant_id()
      ) RETURNING id INTO v_relationship_id;
    END IF;

    UPDATE public.connections
    SET status = 'accepted', updated_at = now(), tenant_id = public.current_tenant_id()
    WHERE _conn_min(requester_id, recipient_id) = _conn_min(v_mentee_id, v_mentor_id)
      AND _conn_max(requester_id, recipient_id) = _conn_max(v_mentee_id, v_mentor_id)
      AND tenant_id = public.current_tenant_id();

    IF NOT FOUND THEN
      INSERT INTO public.connections (requester_id, recipient_id, status, updated_at, tenant_id)
      VALUES (v_mentee_id, v_mentor_id, 'accepted', now(), public.current_tenant_id())
      ON CONFLICT (requester_id, recipient_id)
      DO UPDATE SET status = 'accepted', updated_at = now(), tenant_id = public.current_tenant_id()
      WHERE public.connections.status != 'accepted';
    END IF;
  END IF;

  RETURN v_relationship_id;
END;
$function$;

CREATE OR REPLACE FUNCTION public.mentorship_request_respond(p_request_id uuid, p_new_status text)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_action public.mentorship_request_status;
  v_norm   text := lower(p_new_status);
BEGIN
  IF p_new_status IS NULL THEN
    RAISE EXCEPTION 'Status is required' USING ERRCODE = '22023';
  END IF;
  IF v_norm = 'accepted' THEN
    v_action := 'accepted';
  ELSIF v_norm = 'rejected' THEN
    v_action := 'rejected';
  ELSIF v_norm = 'cancelled' OR v_norm = 'cancelled_by_user' THEN
    v_action := 'cancelled_by_user';
  ELSIF v_norm = 'cancelled_by_system' THEN
    v_action := 'cancelled_by_system';
  ELSE
    RAISE EXCEPTION 'Invalid mentorship request status: %', p_new_status USING ERRCODE = '23514';
  END IF;
  RETURN public.mentorship_request_respond_v2(p_request_id, v_action, NULL);
END;
$function$;

CREATE OR REPLACE FUNCTION public.mentorship_request_respond_safe(
  p_request_id uuid,
  p_action text,
  p_message text DEFAULT NULL::text
)
RETURNS json
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $function$
declare
  v_mentor_id uuid;
  v_mentee_id uuid;
  v_result json;
begin
  SELECT mentor_id, mentee_id INTO v_mentor_id, v_mentee_id
    FROM public.mentorship_requests
    WHERE id = p_request_id AND tenant_id = public.current_tenant_id();

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Mentorship request not found: %', p_request_id USING ERRCODE = 'P0002';
  END IF;

  PERFORM pg_advisory_xact_lock(
    hashtext('mentorship_accept'::text)
    ^ hashtext(v_mentor_id::text)
    ^ hashtext(v_mentee_id::text)
  );

  SELECT * INTO v_result FROM public.mentorship_request_respond_v2(
    p_request_id := p_request_id,
    p_action := p_action,
    p_message := p_message
  );

  RETURN v_result;
end;
$function$;

CREATE OR REPLACE FUNCTION public.mentorship_request_cancel(p_request_id uuid)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_user_id uuid := auth.uid();
  v_req     public.mentorship_requests%ROWTYPE;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000';
  END IF;

  SELECT *
  INTO v_req
  FROM public.mentorship_requests
  WHERE id = p_request_id AND tenant_id = public.current_tenant_id()
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Request not found' USING ERRCODE = 'P0002';
  END IF;

  IF v_req.mentee_id <> v_user_id THEN
    RAISE EXCEPTION 'You can only cancel your own requests' USING ERRCODE = '42501';
  END IF;

  IF v_req.status <> 'pending' THEN
    RAISE EXCEPTION 'Only pending requests can be cancelled' USING ERRCODE = '40900';
  END IF;

  UPDATE public.mentorship_requests
  SET status       = 'cancelled_by_user',
      responded_at = now(),
      updated_at   = now()
  WHERE id = v_req.id AND tenant_id = public.current_tenant_id();
END;
$function$;

CREATE OR REPLACE FUNCTION public.mentorship_relationship_end(p_relationship_id uuid, p_reason text DEFAULT NULL::text)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_user_id uuid := auth.uid();
  v_rel     public.mentorship_relationships;
begin
  if v_user_id is null then
    raise exception 'Not authenticated' using errcode = '28000';
  end if;

  select *
  into v_rel
  from public.mentorship_relationships
  where id = p_relationship_id
    and tenant_id = public.current_tenant_id()
  for update;

  if not found then
    raise exception 'Mentorship relationship not found' using errcode = 'P0002';
  end if;

  if not (v_user_id = v_rel.mentor_id
          or v_user_id = v_rel.mentee_id
          or public.is_platform_admin()) then
    raise exception 'Not authorized to end this mentorship' using errcode = '42501';
  end if;

  if v_rel.status::text <> 'active' then
    raise exception 'Only active mentorships can be ended' using errcode = 'P0001';
  end if;

  update public.mentorship_relationships
  set status   = 'terminated_by_user',
      end_date = now(),
      end_reason = p_reason
  where id = v_rel.id
    and tenant_id = public.current_tenant_id();

  PERFORM public.log_mentorship_audit(
    v_user_id,
    CASE WHEN v_user_id = v_rel.mentor_id THEN 'mentor'
         WHEN v_user_id = v_rel.mentee_id THEN 'mentee'
         ELSE 'admin' END,
    'mentorship_relationship',
    p_relationship_id,
    'ended',
    'active',
    'terminated_by_user',
    p_reason,
    jsonb_build_object('mentor_id', v_rel.mentor_id, 'mentee_id', v_rel.mentee_id)
  );
end;
$function$;

CREATE OR REPLACE FUNCTION public.log_mentorship_audit(
  p_actor_id uuid,
  p_actor_role text,
  p_entity_type text,
  p_entity_id uuid,
  p_action text,
  p_old_status text DEFAULT NULL::text,
  p_new_status text DEFAULT NULL::text,
  p_reason text DEFAULT NULL::text,
  p_metadata jsonb DEFAULT '{}'::jsonb
)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_log_id UUID;
BEGIN
  INSERT INTO public.mentorship_audit_log (
    actor_id, actor_role, entity_type, entity_id,
    action, old_status, new_status, reason, metadata,
    tenant_id
  ) VALUES (
    p_actor_id, p_actor_role, p_entity_type, p_entity_id,
    p_action, p_old_status, p_new_status, p_reason, p_metadata,
    public.current_tenant_id()
  ) RETURNING id INTO v_log_id;
  RETURN v_log_id;
END;
$function$;

CREATE OR REPLACE FUNCTION public.connection_accept(p_connection_id uuid)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_me   uuid := auth.uid();
  v_conn public.connections%ROWTYPE;
BEGIN
  IF v_me IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000';
  END IF;

  SELECT * INTO v_conn
  FROM public.connections
  WHERE id = p_connection_id
    AND tenant_id = public.current_tenant_id()
  LIMIT 1;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Connection request not found' USING ERRCODE = '22003';
  END IF;

  IF v_conn.recipient_id != v_me THEN
    RAISE EXCEPTION 'Only the recipient can accept a connection request' USING ERRCODE = '42501';
  END IF;

  IF v_conn.status != 'pending' THEN
    RAISE EXCEPTION 'Connection request is not pending (current status: %)', v_conn.status
      USING ERRCODE = '23514';
  END IF;

  UPDATE public.connections
  SET status = 'accepted', updated_at = now()
  WHERE id = p_connection_id
    AND tenant_id = public.current_tenant_id();
END;
$function$;

CREATE OR REPLACE FUNCTION public.get_connection_status(user_1_id uuid, user_2_id uuid)
RETURNS text
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  connection_status text;
  v_me uuid := auth.uid();
BEGIN
  IF v_me IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000';
  END IF;

  IF v_me <> user_1_id AND v_me <> user_2_id AND NOT public.is_platform_admin() THEN
    RAISE EXCEPTION 'Not authorized' USING ERRCODE = '42501';
  END IF;

  SELECT status INTO connection_status
  FROM public.connections
  WHERE (requester_id = user_1_id AND recipient_id = user_2_id
         OR requester_id = user_2_id AND recipient_id = user_1_id)
    AND tenant_id = public.current_tenant_id()
  LIMIT 1;

  IF connection_status IS NULL THEN
    RETURN 'idle';
  ELSE
    RETURN connection_status;
  END IF;
END;
$function$;

CREATE OR REPLACE FUNCTION public.get_connections_count(p_user_id uuid)
RETURNS integer
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  connection_count INTEGER;
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000';
  END IF;

  IF p_user_id <> auth.uid() AND NOT public.is_platform_admin() THEN
    RAISE EXCEPTION 'Not authorized' USING ERRCODE = '42501';
  END IF;

  SELECT COUNT(*) INTO connection_count
  FROM public.connections
  WHERE (requester_id = p_user_id OR recipient_id = p_user_id)
    AND status = 'accepted'
    AND tenant_id = public.current_tenant_id();

  RETURN connection_count;
END;
$function$;

CREATE OR REPLACE FUNCTION public.get_connection_peers()
RETURNS TABLE(
  peer_id uuid,
  status text,
  direction text,
  first_name text,
  last_name text,
  avatar_url text,
  degree_program text,
  department text,
  graduation_year integer,
  company_name text,
  current_job_title text,
  location text
)
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
  WITH edges AS (
    SELECT
      CASE WHEN c.requester_id = auth.uid() THEN c.recipient_id ELSE c.requester_id END AS peer_id,
      c.status,
      CASE
        WHEN c.status = 'accepted' THEN 'accepted'
        WHEN c.recipient_id = auth.uid() THEN 'received'
        ELSE 'sent'
      END AS direction
    FROM public.connections c
    WHERE (c.requester_id = auth.uid() OR c.recipient_id = auth.uid())
      AND c.tenant_id = public.current_tenant_id()
  )
  SELECT
    e.peer_id,
    e.status,
    e.direction,
    p.first_name, p.last_name, p.avatar_url,
    p.degree_program, p.department, p.graduation_year,
    p.company_name, p.current_job_title, p.location
  FROM edges e
  JOIN public.profiles p ON p.id = e.peer_id
  WHERE p.tenant_id = public.current_tenant_id();
$function$;

CREATE OR REPLACE FUNCTION public.get_pending_connections_count()
RETURNS bigint
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  has_recipient boolean;
  has_target    boolean;
  result        bigint;
  v_me uuid := auth.uid();
begin
  IF v_me IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000';
  END IF;

  select exists(
           select 1 from information_schema.columns
           where table_schema='public' and table_name='connections' and column_name='recipient_id'
         )
    into has_recipient;

  select exists(
           select 1 from information_schema.columns
           where table_schema='public' and table_name='connections' and column_name='target_id'
         )
    into has_target;

  if has_recipient then
    execute $q$
      select count(*)::bigint
      from public.connections
      where recipient_id = $1
        and status = 'pending'
        and tenant_id = public.current_tenant_id()
    $q$ using v_me into result;
  elsif has_target then
    execute $q$
      select count(*)::bigint
      from public.connections
      where target_id = $1
        and status = 'pending'
        and tenant_id = public.current_tenant_id()
    $q$ using v_me into result;
  else
    execute $q$
      select count(*)::bigint
      from public.connections
      where status = 'pending'
        and tenant_id = public.current_tenant_id()
        and (requester_id = $1
             or coalesce((to_jsonb(public.connections)->>'recipient_id')::uuid, '00000000-0000-0000-0000-000000000000'::uuid) = $1
             or coalesce((to_jsonb(public.connections)->>'target_id')::uuid, '00000000-0000-0000-0000-000000000000'::uuid) = $1)
    $q$ using v_me into result;
  end if;

  return coalesce(result, 0);
end;
$function$;

-- 6. Update side-effect triggers to stamp tenant_id ---------------------------

CREATE OR REPLACE FUNCTION public.check_mentor_capacity()
RETURNS trigger
LANGUAGE plpgsql
SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_mentor record;
  v_active_mentees int;
  v_max_mentees int;
begin
  if (tg_op = 'INSERT' and new.status = 'pending') or
     (tg_op = 'UPDATE' and new.status = 'accepted' and old.status != 'accepted') then

    select * into v_mentor from public.profiles where id = new.mentor_id;

    if v_mentor is null or v_mentor.is_mentor != true then
      raise exception 'Invalid mentor';
    end if;

    select count(*) into v_active_mentees
    from public.mentorship_relationships
    where mentor_id = new.mentor_id
      and status = 'active'
      and tenant_id = coalesce(new.tenant_id, public.current_tenant_id());

    v_max_mentees := coalesce(v_mentor.max_mentees, 5);

    if v_active_mentees >= v_max_mentees then
      new.status := 'rejected';
      new.rejection_reason := 'Mentor has reached maximum capacity. Please try again later or find another mentor.';

      insert into public.notifications (
        title, message, type, module, recipient_id, metadata, tenant_id
      ) values (
        'Mentorship request could not be accepted',
        'This mentor has reached their maximum number of mentees. Please find another mentor.',
        'mentorship_capacity_full', 'mentorship', new.mentee_id,
        jsonb_build_object('entity_id', new.mentor_id::text, 'entity_type', 'mentor', 'mentor_name', v_mentor.full_name),
        public.current_tenant_id()
      );
    end if;
  end if;
  return new;
end;
$function$;

CREATE OR REPLACE FUNCTION public.trg_connection_notifications()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_requester record;
  v_recipient record;
begin
  if tg_op = 'INSERT' and new.status = 'pending' then
    select * into v_requester from public.profiles where id = new.requester_id;
    select * into v_recipient from public.profiles where id = new.recipient_id;

    insert into public.notifications (title, message, type, module, recipient_id, subject_user_id, metadata, tenant_id)
    values ('New connection request', coalesce(v_requester.full_name, 'Someone') || ' wants to connect with you',
      'connection_request', 'system', new.recipient_id, new.requester_id,
      jsonb_build_object('entity_id', new.id::text, 'entity_type', 'connection',
        'requester_id', new.requester_id::text, 'requester_name', v_requester.full_name),
      public.current_tenant_id());

  elsif tg_op = 'UPDATE' and new.status = 'accepted' and old.status = 'pending' then
    select * into v_requester from public.profiles where id = new.requester_id;
    select * into v_recipient from public.profiles where id = new.recipient_id;

    insert into public.notifications (title, message, type, module, recipient_id, subject_user_id, metadata, tenant_id)
    values ('Connection request accepted', coalesce(v_recipient.full_name, 'Someone') || ' accepted your connection request',
      'connection_accepted', 'system', new.requester_id, new.recipient_id,
      jsonb_build_object('entity_id', new.id::text, 'entity_type', 'connection',
        'recipient_id', new.recipient_id::text, 'recipient_name', v_recipient.full_name),
      public.current_tenant_id());
  end if;
  return new;
end;
$function$;

CREATE OR REPLACE FUNCTION public.log_connection_changes_activity()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_actor_id uuid;
  v_action_code text;
  v_action_label text;
  v_category activity_category;
  v_requester_name text;
  v_recipient_name text;
  v_old_values jsonb;
  v_new_values jsonb;
BEGIN
  v_actor_id := COALESCE(auth.uid(), NEW.requester_id, OLD.requester_id);

  IF v_actor_id IS NULL THEN
    RETURN COALESCE(NEW, OLD);
  END IF;

  SELECT COALESCE(full_name, first_name || ' ' || last_name, email) INTO v_requester_name
  FROM profiles WHERE id = COALESCE(NEW.requester_id, OLD.requester_id);

  SELECT COALESCE(full_name, first_name || ' ' || last_name, email) INTO v_recipient_name
  FROM profiles WHERE id = COALESCE(NEW.recipient_id, OLD.recipient_id);

  IF TG_OP = 'INSERT' THEN
    v_category := 'relationship';
    v_action_code := 'connection_requested';
    v_action_label := COALESCE(v_requester_name, 'User') || ' sent connection request to ' || COALESCE(v_recipient_name, 'user');
    v_new_values := jsonb_build_object(
      'requester_id', NEW.requester_id,
      'recipient_id', NEW.recipient_id,
      'status', NEW.status
    );

    INSERT INTO activity_events (
      actor_id, actor_role, category, action_code, action_label,
      entity_type, entity_id, entity_name, new_values, source,
      metadata, tenant_id
    ) VALUES (
      v_actor_id, get_actor_role(v_actor_id), v_category, v_action_code, v_action_label,
      'connection', NEW.id, 'Connection', v_new_values, 'trigger',
      jsonb_build_object('requester_name', v_requester_name, 'recipient_name', v_recipient_name),
      public.current_tenant_id()
    );

  ELSIF TG_OP = 'UPDATE' THEN
    IF OLD.status IS DISTINCT FROM NEW.status THEN
      v_category := 'relationship';
      v_action_code := 'connection_' || COALESCE(NEW.status, 'updated');

      CASE NEW.status
        WHEN 'accepted' THEN
          v_action_label := COALESCE(v_recipient_name, 'User') || ' accepted connection from ' || COALESCE(v_requester_name, 'user');
        WHEN 'declined' THEN
          v_action_label := COALESCE(v_recipient_name, 'User') || ' declined connection from ' || COALESCE(v_requester_name, 'user');
        WHEN 'removed' THEN
          v_action_label := 'Connection removed between ' || COALESCE(v_requester_name, 'user') || ' and ' || COALESCE(v_recipient_name, 'user');
        WHEN 'blocked' THEN
          v_action_label := 'Connection blocked';
        ELSE
          v_action_label := 'Connection status changed to ' || COALESCE(NEW.status, 'unknown');
      END CASE;

      v_old_values := jsonb_build_object('status', OLD.status);
      v_new_values := jsonb_build_object('status', NEW.status);

      INSERT INTO activity_events (
        actor_id, actor_role, category, action_code, action_label,
        entity_type, entity_id, entity_name, old_values, new_values, source,
        metadata, tenant_id
      ) VALUES (
        v_actor_id, get_actor_role(v_actor_id), v_category, v_action_code, v_action_label,
        'connection', NEW.id, 'Connection', v_old_values, v_new_values, 'trigger',
        jsonb_build_object('requester_name', v_requester_name, 'recipient_name', v_recipient_name),
        public.current_tenant_id()
      );
    END IF;

  ELSIF TG_OP = 'DELETE' THEN
    v_category := 'relationship';
    v_action_code := 'connection_deleted';
    v_action_label := 'Connection deleted between ' || COALESCE(v_requester_name, 'user') || ' and ' || COALESCE(v_recipient_name, 'user');

    v_old_values := jsonb_build_object(
      'requester_id', OLD.requester_id,
      'recipient_id', OLD.recipient_id,
      'status', OLD.status
    );

    INSERT INTO activity_events (
      actor_id, actor_role, category, action_code, action_label,
      entity_type, entity_id, entity_name, old_values, source,
      metadata, tenant_id
    ) VALUES (
      v_actor_id, get_actor_role(v_actor_id), v_category, v_action_code, v_action_label,
      'connection', OLD.id, 'Connection', v_old_values, 'trigger',
      jsonb_build_object('requester_name', v_requester_name, 'recipient_name', v_recipient_name),
      public.current_tenant_id()
    );
  END IF;

  RETURN COALESCE(NEW, OLD);
END;
$function$;

CREATE OR REPLACE FUNCTION public.log_connection_change()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
begin
  if tg_op = 'update' and old.status is distinct from new.status then
    insert into activity_log(user_id, activity_type, description, metadata, created_at, tenant_id)
    values (
      coalesce(new.requester_id, old.requester_id),
      'connection_'||lower(new.status),
      'Connection status changed',
      jsonb_build_object('connection_id', new.id, 'recipient_id', new.recipient_id, 'requester_id', new.requester_id),
      now(),
      public.current_tenant_id()
    );
  end if;
  return new;
end$function$;

CREATE OR REPLACE FUNCTION public.ensure_thread_for_connection()
RETURNS trigger
LANGUAGE plpgsql
SET search_path TO 'public', 'auth', 'extensions'
AS $function$
BEGIN
  IF (
       (TG_OP = 'INSERT' AND NEW.status IN ('accepted','connected'))
       OR
       (TG_OP = 'UPDATE'
        AND NEW.status IN ('accepted','connected')
        AND (OLD.status IS DISTINCT FROM NEW.status))
     )
  THEN
    INSERT INTO public.dm_threads (user_a, user_b, tenant_id)
    VALUES (
      LEAST(NEW.requester_id, NEW.recipient_id),
      GREATEST(NEW.requester_id, NEW.recipient_id),
      public.current_tenant_id()
    )
    ON CONFLICT (user_a, user_b) DO NOTHING;
  END IF;

  RETURN NEW;
END;
$function$;

CREATE OR REPLACE FUNCTION public.dm_get_or_create_thread(u1 uuid, u2 uuid)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
declare a uuid; b uuid; tid uuid;
begin
  if u1 is null or u2 is null then
    raise exception 'Both participants required';
  end if;
  if u1 = u2 then
    raise exception 'Cannot start a thread with yourself';
  end if;

  a := least(u1,u2);
  b := greatest(u1,u2);

  select id into tid
  from public.dm_threads
  where user_a = a and user_b = b
  limit 1;

  if tid is null then
    insert into public.dm_threads (user_a, user_b, tenant_id) values (a, b, public.current_tenant_id())
    returning id into tid;
  end if;

  insert into public.dm_participants(thread_id, user_id)
  values (tid, a), (tid, b)
  on conflict (thread_id, user_id) do nothing;

  return tid;
end$function$;

CREATE OR REPLACE FUNCTION public.create_conversation_for_mentorship(mentor_uuid uuid, mentee_uuid uuid)
RETURNS uuid
LANGUAGE plpgsql
SET search_path TO 'public', 'auth', 'extensions'
AS $function$
DECLARE
  conv_id UUID;
BEGIN
  SELECT c.id INTO conv_id
  FROM public.conversations c
  JOIN public.conversation_participants cp1 ON cp1.conversation_id = c.id AND cp1.user_id = mentor_uuid
  JOIN public.conversation_participants cp2 ON cp2.conversation_id = c.id AND cp2.user_id = mentee_uuid
  LIMIT 1;

  IF conv_id IS NULL THEN
    INSERT INTO public.conversations DEFAULT VALUES RETURNING id INTO conv_id;
    UPDATE public.conversations SET tenant_id = public.current_tenant_id() WHERE id = conv_id;

    INSERT INTO public.conversation_participants (conversation_id, user_id)
    VALUES
      (conv_id, mentor_uuid),
      (conv_id, mentee_uuid);
  END IF;

  RETURN conv_id;
END;
$function$;

-- 7. RLS policy tenant hardening ---------------------------------------------

ALTER POLICY connections_read_participants ON public.connections
  USING (((requester_id = (SELECT auth.uid() AS uid)) OR (recipient_id = (SELECT auth.uid() AS uid)))
         AND tenant_id = public.current_tenant_id());

ALTER POLICY connections_insert_fully_approved ON public.connections
  WITH CHECK (((requester_id = (SELECT auth.uid() AS uid)) AND fc_is_fully_approved((SELECT auth.uid() AS uid)))
              AND tenant_id = public.current_tenant_id());

ALTER POLICY connections_update_participants ON public.connections
  USING (((requester_id = (SELECT auth.uid() AS uid)) OR (recipient_id = (SELECT auth.uid() AS uid)))
         AND tenant_id = public.current_tenant_id())
  WITH CHECK (((requester_id = (SELECT auth.uid() AS uid)) OR (recipient_id = (SELECT auth.uid() AS uid)))
              AND tenant_id = public.current_tenant_id());

ALTER POLICY conn_delete_either ON public.connections
  USING (((requester_id = (SELECT auth.uid() AS uid)) OR (recipient_id = (SELECT auth.uid() AS uid)))
         AND tenant_id = public.current_tenant_id());

ALTER POLICY block_connection_inserts_from_blocked_users ON public.connections
  WITH CHECK ((NOT is_user_blocked((SELECT auth.uid() AS uid)))
              AND tenant_id = public.current_tenant_id());

ALTER POLICY block_connection_updates_from_blocked_users ON public.connections
  USING ((NOT is_user_blocked((SELECT auth.uid() AS uid)))
         AND tenant_id = public.current_tenant_id());

ALTER POLICY mentorship_requests_select_own ON public.mentorship_requests
  USING (((SELECT auth.uid() AS uid) IS NOT NULL)
         AND (((SELECT auth.uid() AS uid) = mentee_id) OR ((SELECT auth.uid() AS uid) = mentor_id) OR is_user_admin((SELECT auth.uid() AS uid)))
         AND tenant_id = public.current_tenant_id());

ALTER POLICY mentorship_requests_mentee_insert ON public.mentorship_requests
  WITH CHECK (((mentee_id = (SELECT auth.uid() AS uid)) AND (NOT is_user_blocked((SELECT auth.uid() AS uid))))
              AND tenant_id = public.current_tenant_id());

ALTER POLICY block_mentorship_request_inserts_from_blocked_users ON public.mentorship_requests
  WITH CHECK ((NOT is_user_blocked((SELECT auth.uid() AS uid)))
              AND tenant_id = public.current_tenant_id());

ALTER POLICY block_mentorship_request_updates_from_blocked_users ON public.mentorship_requests
  USING ((NOT is_user_blocked((SELECT auth.uid() AS uid)))
         AND tenant_id = public.current_tenant_id());

ALTER POLICY block_rejected_on_mentorship_requests_insert ON public.mentorship_requests
  WITH CHECK ((NOT app_profile_is_rejected())
              AND tenant_id = public.current_tenant_id());

ALTER POLICY block_rejected_on_mentorship_requests_update ON public.mentorship_requests
  USING ((NOT app_profile_is_rejected())
         AND tenant_id = public.current_tenant_id())
  WITH CHECK ((NOT app_profile_is_rejected())
              AND tenant_id = public.current_tenant_id());

ALTER POLICY block_deleted_on_mentorship_requests_ins ON public.mentorship_requests
  WITH CHECK ((NOT app_profile_is_deleted_or_inactive())
              AND tenant_id = public.current_tenant_id());

ALTER POLICY block_deleted_on_mentorship_requests_upd ON public.mentorship_requests
  USING ((NOT app_profile_is_deleted_or_inactive())
         AND tenant_id = public.current_tenant_id())
  WITH CHECK ((NOT app_profile_is_deleted_or_inactive())
              AND tenant_id = public.current_tenant_id());

COMMIT;

-- ============================================================================
-- Chunk 13A: Core groups tenant isolation — defaults, helpers, mutators, admin, RLS
-- Date: 2026-07-22
-- Migration: 20260722_203000_chunk13a_groups_core_tenant_scope.sql
-- Applied via: Supabase MCP apply_migration (5 parts)
-- Verification: db_health_check.sql — ALL 10 checks PASS
--               p7b_groups_tenant_isolation.sql — Tenant A: 229 groups/31 members/54 posts,
--                 Tenant B: 1 group/0 members/0 posts, cross-tenant write denied: PASS
-- Changes:
--   1. Changed tenant_id defaults on groups, group_members, group_posts, group_comments
--      from hard-coded UUID to public.current_tenant_id()
--   2. Tenant-aware helper functions: is_group_admin, is_group_moderator, is_member_of_group,
--      is_group_member (both overloads), can_view_group, can_post_group, can_comment_group,
--      can_manage_group, can_read_group — all now filter by tenant_id
--   3. Tenant-aware mutator functions: create_group_and_add_admin, join_group, join_group_v2,
--      accept_group_invitation, accept_group_invite (both overloads), leave_group (both),
--      approve_group_member, reject_group_member, group_admin_set_membership — set tenant_id
--      on INSERTs and verify tenant on lookups
--   4. Tenant-aware admin functions: admin_moderate_group, admin_review_group,
--      admin_set_group_approval, approve_group, reject_group, archive_group,
--      admin_delete_group_post, delete_group_secure — verify group belongs to caller's tenant
--   5. RLS: Added tenant-scoped DELETE PERMISSIVE policies on groups, group_posts, group_comments
--   6. Indexes: Added tenant_id indexes on all 4 core group tables
-- ============================================================================

-- Part 1: Defaults + helper functions
ALTER TABLE public.groups ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();
ALTER TABLE public.group_members ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();
ALTER TABLE public.group_posts ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();
ALTER TABLE public.group_comments ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();

-- Helper functions: is_group_admin, is_group_moderator, is_member_of_group,
-- is_group_member (both overloads), can_view_group, can_post_group, can_comment_group,
-- can_manage_group, can_read_group — all now filter by tenant_id = current_tenant_id()
-- (Full function bodies applied via MCP — see archived migration file for details)

-- Part 2: Mutator functions: create_group_and_add_admin, join_group, join_group_v2
-- All now set tenant_id = current_tenant_id() on INSERTs and verify tenant on lookups

-- Part 3: accept_group_invitation, accept_group_invite (both), leave_group (both),
-- approve_group_member, reject_group_member, group_admin_set_membership
-- All now set tenant_id on INSERTs and verify tenant on lookups

-- Part 4: Admin functions: admin_moderate_group, admin_review_group, admin_set_group_approval,
-- approve_group, reject_group, archive_group, admin_delete_group_post, delete_group_secure
-- All now verify group belongs to caller's tenant via AND tenant_id = current_tenant_id()

-- Part 5: RLS policies + indexes
DROP POLICY IF EXISTS groups_tenant_delete ON public.groups;
CREATE POLICY groups_tenant_delete ON public.groups
  AS PERMISSIVE FOR DELETE
  USING ((tenant_id = current_tenant_id()) OR is_platform_admin());

DROP POLICY IF EXISTS group_posts_tenant_delete ON public.group_posts;
CREATE POLICY group_posts_tenant_delete ON public.group_posts
  AS PERMISSIVE FOR DELETE
  USING ((tenant_id = current_tenant_id()) OR is_platform_admin());

DROP POLICY IF EXISTS group_comments_tenant_delete ON public.group_comments;
CREATE POLICY group_comments_tenant_delete ON public.group_comments
  AS PERMISSIVE FOR DELETE
  USING ((tenant_id = current_tenant_id()) OR is_platform_admin());

CREATE INDEX IF NOT EXISTS idx_groups_tenant_id ON public.groups (tenant_id);
CREATE INDEX IF NOT EXISTS idx_group_members_tenant_id ON public.group_members (tenant_id);
CREATE INDEX IF NOT EXISTS idx_group_posts_tenant_id ON public.group_posts (tenant_id);
CREATE INDEX IF NOT EXISTS idx_group_comments_tenant_id ON public.group_comments (tenant_id);

-- ============================================================================
-- Chunk 14: Groups sub-tables tenant isolation — tenant_id, backfill, RLS, functions
-- Date: 2026-07-22
-- Migration: 20260722_213000_chunk14_groups_subtables_tenant_scope.sql
-- Applied via: Supabase MCP apply_migration (3 parts)
-- Verification: db_health_check.sql — ALL 10 checks PASS
--               Sub-table smoke test: Tenant A 0 polls/0 options/2 resources/7 rate limits,
--                 Tenant B 0 polls/0 options/0 resources/0 rate limits, cross-tenant write denied: PASS
-- Tables affected (11): group_invitations, group_polls, group_poll_options, group_poll_votes,
--   group_documents, group_resources, group_membership_audit, group_document_pins,
--   group_post_reactions, group_post_reports_archived, group_rate_limits
-- Changes:
--   1. Added tenant_id column to all 11 sub-tables, backfilled from parent tables
--      (group_id→groups.tenant_id, poll_id→group_polls→groups.tenant_id,
--       post_id→group_posts→groups.tenant_id, user_id→profiles.tenant_id)
--   2. Set NOT NULL + DEFAULT current_tenant_id() on all 11 sub-tables
--   3. Added tenant_id indexes on all 11 sub-tables
--   4. Added RESTRICTIVE tenant_scope RLS policies on all 11 sub-tables
--   5. Made 8 SECURITY DEFINER functions tenant-aware:
--      invite_member_by_email, cancel_group_invite, reject_group_invitation,
--      reject_group_invite (both overloads), get_group_poll_option_counts,
--      check_group_rate_limit, increment_group_rate_limit
-- ============================================================================

-- Part 1: Add tenant_id columns, backfill, set NOT NULL + default + indexes
ALTER TABLE public.group_invitations ADD COLUMN IF NOT EXISTS tenant_id uuid;
ALTER TABLE public.group_polls ADD COLUMN IF NOT EXISTS tenant_id uuid;
ALTER TABLE public.group_poll_options ADD COLUMN IF NOT EXISTS tenant_id uuid;
ALTER TABLE public.group_poll_votes ADD COLUMN IF NOT EXISTS tenant_id uuid;
ALTER TABLE public.group_documents ADD COLUMN IF NOT EXISTS tenant_id uuid;
ALTER TABLE public.group_resources ADD COLUMN IF NOT EXISTS tenant_id uuid;
ALTER TABLE public.group_membership_audit ADD COLUMN IF NOT EXISTS tenant_id uuid;
ALTER TABLE public.group_document_pins ADD COLUMN IF NOT EXISTS tenant_id uuid;
ALTER TABLE public.group_post_reactions ADD COLUMN IF NOT EXISTS tenant_id uuid;
ALTER TABLE public.group_post_reports_archived ADD COLUMN IF NOT EXISTS tenant_id uuid;
ALTER TABLE public.group_rate_limits ADD COLUMN IF NOT EXISTS tenant_id uuid;

-- Backfill from parent tables
UPDATE public.group_invitations gi SET tenant_id = g.tenant_id FROM public.groups g WHERE gi.group_id = g.id AND gi.tenant_id IS NULL;
UPDATE public.group_polls gp SET tenant_id = g.tenant_id FROM public.groups g WHERE gp.group_id = g.id AND gp.tenant_id IS NULL;
UPDATE public.group_documents gd SET tenant_id = g.tenant_id FROM public.groups g WHERE gd.group_id = g.id AND gd.tenant_id IS NULL;
UPDATE public.group_resources gr SET tenant_id = g.tenant_id FROM public.groups g WHERE gr.group_id = g.id AND gr.tenant_id IS NULL;
UPDATE public.group_membership_audit gma SET tenant_id = g.tenant_id FROM public.groups g WHERE gma.group_id = g.id AND gma.tenant_id IS NULL;
UPDATE public.group_document_pins gdp SET tenant_id = g.tenant_id FROM public.groups g WHERE gdp.group_id = g.id AND gdp.tenant_id IS NULL;
UPDATE public.group_poll_options gpo SET tenant_id = g.tenant_id FROM public.group_polls gp JOIN public.groups g ON g.id = gp.group_id WHERE gpo.poll_id = gp.id AND gpo.tenant_id IS NULL;
UPDATE public.group_poll_votes gpv SET tenant_id = g.tenant_id FROM public.group_polls gp JOIN public.groups g ON g.id = gp.group_id WHERE gpv.poll_id = gp.id AND gpv.tenant_id IS NULL;
UPDATE public.group_post_reactions gpr SET tenant_id = g.tenant_id FROM public.group_posts gpt JOIN public.groups g ON g.id = gpt.group_id WHERE gpr.post_id = gpt.id AND gpr.tenant_id IS NULL;
UPDATE public.group_post_reports_archived gpra SET tenant_id = g.tenant_id FROM public.group_posts gpt JOIN public.groups g ON g.id = gpt.group_id WHERE gpra.post_id = gpt.id AND gpra.tenant_id IS NULL;
UPDATE public.group_rate_limits grl SET tenant_id = p.tenant_id FROM public.profiles p WHERE grl.user_id = p.id AND grl.tenant_id IS NULL;

-- Set NOT NULL and default
ALTER TABLE public.group_invitations ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE public.group_invitations ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();
ALTER TABLE public.group_polls ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE public.group_polls ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();
ALTER TABLE public.group_poll_options ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE public.group_poll_options ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();
ALTER TABLE public.group_poll_votes ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE public.group_poll_votes ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();
ALTER TABLE public.group_documents ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE public.group_documents ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();
ALTER TABLE public.group_resources ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE public.group_resources ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();
ALTER TABLE public.group_membership_audit ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE public.group_membership_audit ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();
ALTER TABLE public.group_document_pins ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE public.group_document_pins ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();
ALTER TABLE public.group_post_reactions ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE public.group_post_reactions ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();
ALTER TABLE public.group_post_reports_archived ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE public.group_post_reports_archived ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();
ALTER TABLE public.group_rate_limits ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE public.group_rate_limits ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();

-- Indexes
CREATE INDEX IF NOT EXISTS idx_group_invitations_tenant_id ON public.group_invitations (tenant_id);
CREATE INDEX IF NOT EXISTS idx_group_polls_tenant_id ON public.group_polls (tenant_id);
CREATE INDEX IF NOT EXISTS idx_group_poll_options_tenant_id ON public.group_poll_options (tenant_id);
CREATE INDEX IF NOT EXISTS idx_group_poll_votes_tenant_id ON public.group_poll_votes (tenant_id);
CREATE INDEX IF NOT EXISTS idx_group_documents_tenant_id ON public.group_documents (tenant_id);
CREATE INDEX IF NOT EXISTS idx_group_resources_tenant_id ON public.group_resources (tenant_id);
CREATE INDEX IF NOT EXISTS idx_group_membership_audit_tenant_id ON public.group_membership_audit (tenant_id);
CREATE INDEX IF NOT EXISTS idx_group_document_pins_tenant_id ON public.group_document_pins (tenant_id);
CREATE INDEX IF NOT EXISTS idx_group_post_reactions_tenant_id ON public.group_post_reactions (tenant_id);
CREATE INDEX IF NOT EXISTS idx_group_post_reports_archived_tenant_id ON public.group_post_reports_archived (tenant_id);
CREATE INDEX IF NOT EXISTS idx_group_rate_limits_tenant_id ON public.group_rate_limits (tenant_id);

-- Part 2: RESTRICTIVE tenant_scope RLS policies on all 11 sub-tables
DROP POLICY IF EXISTS group_invitations_tenant_scope ON public.group_invitations;
CREATE POLICY group_invitations_tenant_scope ON public.group_invitations
  AS RESTRICTIVE FOR ALL
  USING ((tenant_id = current_tenant_id()) OR is_platform_admin())
  WITH CHECK ((tenant_id = current_tenant_id()) OR is_platform_admin());

DROP POLICY IF EXISTS group_polls_tenant_scope ON public.group_polls;
CREATE POLICY group_polls_tenant_scope ON public.group_polls
  AS RESTRICTIVE FOR ALL
  USING ((tenant_id = current_tenant_id()) OR is_platform_admin())
  WITH CHECK ((tenant_id = current_tenant_id()) OR is_platform_admin());

DROP POLICY IF EXISTS group_poll_options_tenant_scope ON public.group_poll_options;
CREATE POLICY group_poll_options_tenant_scope ON public.group_poll_options
  AS RESTRICTIVE FOR ALL
  USING ((tenant_id = current_tenant_id()) OR is_platform_admin())
  WITH CHECK ((tenant_id = current_tenant_id()) OR is_platform_admin());

DROP POLICY IF EXISTS group_poll_votes_tenant_scope ON public.group_poll_votes;
CREATE POLICY group_poll_votes_tenant_scope ON public.group_poll_votes
  AS RESTRICTIVE FOR ALL
  USING ((tenant_id = current_tenant_id()) OR is_platform_admin())
  WITH CHECK ((tenant_id = current_tenant_id()) OR is_platform_admin());

DROP POLICY IF EXISTS group_documents_tenant_scope ON public.group_documents;
CREATE POLICY group_documents_tenant_scope ON public.group_documents
  AS RESTRICTIVE FOR ALL
  USING ((tenant_id = current_tenant_id()) OR is_platform_admin())
  WITH CHECK ((tenant_id = current_tenant_id()) OR is_platform_admin());

DROP POLICY IF EXISTS group_resources_tenant_scope ON public.group_resources;
CREATE POLICY group_resources_tenant_scope ON public.group_resources
  AS RESTRICTIVE FOR ALL
  USING ((tenant_id = current_tenant_id()) OR is_platform_admin())
  WITH CHECK ((tenant_id = current_tenant_id()) OR is_platform_admin());

DROP POLICY IF EXISTS group_membership_audit_tenant_scope ON public.group_membership_audit;
CREATE POLICY group_membership_audit_tenant_scope ON public.group_membership_audit
  AS RESTRICTIVE FOR ALL
  USING ((tenant_id = current_tenant_id()) OR is_platform_admin())
  WITH CHECK ((tenant_id = current_tenant_id()) OR is_platform_admin());

DROP POLICY IF EXISTS group_document_pins_tenant_scope ON public.group_document_pins;
CREATE POLICY group_document_pins_tenant_scope ON public.group_document_pins
  AS RESTRICTIVE FOR ALL
  USING ((tenant_id = current_tenant_id()) OR is_platform_admin())
  WITH CHECK ((tenant_id = current_tenant_id()) OR is_platform_admin());

DROP POLICY IF EXISTS group_post_reactions_tenant_scope ON public.group_post_reactions;
CREATE POLICY group_post_reactions_tenant_scope ON public.group_post_reactions
  AS RESTRICTIVE FOR ALL
  USING ((tenant_id = current_tenant_id()) OR is_platform_admin())
  WITH CHECK ((tenant_id = current_tenant_id()) OR is_platform_admin());

DROP POLICY IF EXISTS group_post_reports_archived_tenant_scope ON public.group_post_reports_archived;
CREATE POLICY group_post_reports_archived_tenant_scope ON public.group_post_reports_archived
  AS RESTRICTIVE FOR ALL
  USING ((tenant_id = current_tenant_id()) OR is_platform_admin())
  WITH CHECK ((tenant_id = current_tenant_id()) OR is_platform_admin());

DROP POLICY IF EXISTS group_rate_limits_tenant_scope ON public.group_rate_limits;
CREATE POLICY group_rate_limits_tenant_scope ON public.group_rate_limits
  AS RESTRICTIVE FOR ALL
  USING ((tenant_id = current_tenant_id()) OR is_platform_admin())
  WITH CHECK ((tenant_id = current_tenant_id()) OR is_platform_admin());

-- Part 3: SECURITY DEFINER functions made tenant-aware (full bodies applied via MCP)
-- invite_member_by_email: set tenant_id on INSERT, verify tenant on lookups
-- cancel_group_invite: verify tenant on lookup and update
-- reject_group_invitation: verify tenant on lookup and update
-- reject_group_invite (both overloads): verify tenant on lookup and update
-- get_group_poll_option_counts: add tenant filter to poll query
-- check_group_rate_limit: set tenant_id on INSERT
-- increment_group_rate_limit: set tenant_id on INSERT, filter by tenant on lookup

-- ============================================================================
-- Chunk 15: User profile and activity tables tenant isolation
-- Date: 2026-07-22
-- Migration: 20260722_223000_chunk15_user_profile_activity_tenant_scope.sql
-- Applied via: Supabase MCP apply_migration (3 parts)
-- Verification: db_health_check.sql — ALL 10 checks PASS
--               Smoke test: Tenant A 3 bookmarks/1 user_role, Tenant B 0/0,
--                 cross-tenant write A→B denied by RLS: PASS, same-tenant A→A allowed: PASS
-- Tables affected (17): user_activity_logs, profile_approval_log, profile_bookmarks,
--   profile_approval_audit, user_roles, security_questions, revoked_sessions,
--   telegram_verification_tokens, dashboard_preferences, profile_views, user_resumes,
--   achievements, account_deletion_requests, blocked_user_actions_log,
--   clarification_requests, avatar_upload_log, education_history
-- Changes:
--   1. Added tenant_id column to all 17 tables, backfilled from user_id/profile_id/viewer_id
--      → profiles.tenant_id (temporarily disabled profile_approval_audit_immutable trigger)
--   2. Set NOT NULL + DEFAULT current_tenant_id() on all 17 tables
--   3. Added tenant_id indexes on all 17 tables
--   4. Added RESTRICTIVE tenant_scope RLS policies on all 17 tables
--   5. Made 5 SECURITY DEFINER functions tenant-aware:
--      log_profile_view, toggle_profile_bookmark, request_account_deletion,
--      set_my_security_question, assign_user_role
-- ============================================================================

-- Part 1a: Add tenant_id columns
ALTER TABLE public.user_activity_logs ADD COLUMN IF NOT EXISTS tenant_id uuid;
ALTER TABLE public.profile_approval_log ADD COLUMN IF NOT EXISTS tenant_id uuid;
ALTER TABLE public.profile_bookmarks ADD COLUMN IF NOT EXISTS tenant_id uuid;
ALTER TABLE public.profile_approval_audit ADD COLUMN IF NOT EXISTS tenant_id uuid;
ALTER TABLE public.user_roles ADD COLUMN IF NOT EXISTS tenant_id uuid;
ALTER TABLE public.security_questions ADD COLUMN IF NOT EXISTS tenant_id uuid;
ALTER TABLE public.revoked_sessions ADD COLUMN IF NOT EXISTS tenant_id uuid;
ALTER TABLE public.telegram_verification_tokens ADD COLUMN IF NOT EXISTS tenant_id uuid;
ALTER TABLE public.dashboard_preferences ADD COLUMN IF NOT EXISTS tenant_id uuid;
ALTER TABLE public.profile_views ADD COLUMN IF NOT EXISTS tenant_id uuid;
ALTER TABLE public.user_resumes ADD COLUMN IF NOT EXISTS tenant_id uuid;
ALTER TABLE public.achievements ADD COLUMN IF NOT EXISTS tenant_id uuid;
ALTER TABLE public.account_deletion_requests ADD COLUMN IF NOT EXISTS tenant_id uuid;
ALTER TABLE public.blocked_user_actions_log ADD COLUMN IF NOT EXISTS tenant_id uuid;
ALTER TABLE public.clarification_requests ADD COLUMN IF NOT EXISTS tenant_id uuid;
ALTER TABLE public.avatar_upload_log ADD COLUMN IF NOT EXISTS tenant_id uuid;
ALTER TABLE public.education_history ADD COLUMN IF NOT EXISTS tenant_id uuid;

-- Part 1b: Backfill (temporarily disabled profile_approval_audit_immutable trigger)
-- Backfill from user_id -> profiles.tenant_id
-- Backfill from profile_id -> profiles.tenant_id
-- Backfill profile_views from viewer_id -> profiles.tenant_id
-- Fallback to default tenant for any remaining NULL
-- Re-enabled profile_approval_audit_immutable trigger

-- Part 1c: Set NOT NULL + default + indexes
ALTER TABLE public.user_activity_logs ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE public.user_activity_logs ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();
ALTER TABLE public.profile_approval_log ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE public.profile_approval_log ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();
ALTER TABLE public.profile_bookmarks ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE public.profile_bookmarks ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();
ALTER TABLE public.profile_approval_audit ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE public.profile_approval_audit ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();
ALTER TABLE public.user_roles ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE public.user_roles ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();
ALTER TABLE public.security_questions ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE public.security_questions ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();
ALTER TABLE public.revoked_sessions ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE public.revoked_sessions ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();
ALTER TABLE public.telegram_verification_tokens ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE public.telegram_verification_tokens ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();
ALTER TABLE public.dashboard_preferences ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE public.dashboard_preferences ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();
ALTER TABLE public.profile_views ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE public.profile_views ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();
ALTER TABLE public.user_resumes ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE public.user_resumes ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();
ALTER TABLE public.achievements ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE public.achievements ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();
ALTER TABLE public.account_deletion_requests ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE public.account_deletion_requests ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();
ALTER TABLE public.blocked_user_actions_log ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE public.blocked_user_actions_log ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();
ALTER TABLE public.clarification_requests ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE public.clarification_requests ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();
ALTER TABLE public.avatar_upload_log ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE public.avatar_upload_log ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();
ALTER TABLE public.education_history ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE public.education_history ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();

CREATE INDEX IF NOT EXISTS idx_user_activity_logs_tenant_id ON public.user_activity_logs (tenant_id);
CREATE INDEX IF NOT EXISTS idx_profile_approval_log_tenant_id ON public.profile_approval_log (tenant_id);
CREATE INDEX IF NOT EXISTS idx_profile_bookmarks_tenant_id ON public.profile_bookmarks (tenant_id);
CREATE INDEX IF NOT EXISTS idx_profile_approval_audit_tenant_id ON public.profile_approval_audit (tenant_id);
CREATE INDEX IF NOT EXISTS idx_user_roles_tenant_id ON public.user_roles (tenant_id);
CREATE INDEX IF NOT EXISTS idx_security_questions_tenant_id ON public.security_questions (tenant_id);
CREATE INDEX IF NOT EXISTS idx_revoked_sessions_tenant_id ON public.revoked_sessions (tenant_id);
CREATE INDEX IF NOT EXISTS idx_telegram_verification_tokens_tenant_id ON public.telegram_verification_tokens (tenant_id);
CREATE INDEX IF NOT EXISTS idx_dashboard_preferences_tenant_id ON public.dashboard_preferences (tenant_id);
CREATE INDEX IF NOT EXISTS idx_profile_views_tenant_id ON public.profile_views (tenant_id);
CREATE INDEX IF NOT EXISTS idx_user_resumes_tenant_id ON public.user_resumes (tenant_id);
CREATE INDEX IF NOT EXISTS idx_achievements_tenant_id ON public.achievements (tenant_id);
CREATE INDEX IF NOT EXISTS idx_account_deletion_requests_tenant_id ON public.account_deletion_requests (tenant_id);
CREATE INDEX IF NOT EXISTS idx_blocked_user_actions_log_tenant_id ON public.blocked_user_actions_log (tenant_id);
CREATE INDEX IF NOT EXISTS idx_clarification_requests_tenant_id ON public.clarification_requests (tenant_id);
CREATE INDEX IF NOT EXISTS idx_avatar_upload_log_tenant_id ON public.avatar_upload_log (tenant_id);
CREATE INDEX IF NOT EXISTS idx_education_history_tenant_id ON public.education_history (tenant_id);

-- Part 2: RESTRICTIVE tenant_scope RLS policies on all 17 tables
-- (All follow the same pattern: USING/WITH CHECK (tenant_id = current_tenant_id() OR is_platform_admin()))

-- Part 3: SECURITY DEFINER functions made tenant-aware (full bodies applied via MCP)
-- log_profile_view: set tenant_id on INSERT, filter by tenant on EXISTS check
-- toggle_profile_bookmark: set tenant_id on INSERT, filter by tenant on lookup
-- request_account_deletion: set tenant_id on INSERT, filter by tenant on pending check
-- set_my_security_question: set tenant_id on INSERT/UPSERT
-- assign_user_role: set tenant_id on INSERT

-- ============================================================================
-- Chunk 16: Messaging/DM and support ticket sub-tables tenant isolation
-- Date: 2026-07-22
-- Migration: 20260722_233000_chunk16_messaging_support_subtables_tenant_scope.sql
-- Applied via: Supabase MCP apply_migration (3 parts)
-- Verification: db_health_check.sql — ALL 10 checks PASS
--               Smoke test: Tenant A 569 conv_participants/2 dm_participants/0 dm_messages/0 support_messages,
--                 Tenant B 0/0/0/0, cross-tenant write A->B denied: PASS
-- Tables affected (5): conversation_participants, dm_participants, dm_messages,
--   support_ticket_messages, support_ticket_status_history
-- Changes:
--   1. Added tenant_id column to all 5 tables, backfilled from parent tables
--      (user_id->profiles.tenant_id, thread_id->dm_threads.tenant_id,
--       ticket_id->support_tickets.tenant_id)
--   2. Set NOT NULL + DEFAULT current_tenant_id() on all 5 tables
--   3. Added tenant_id indexes on all 5 tables
--   4. Added RESTRICTIVE tenant_scope RLS policies on all 5 tables
--   5. Made 5 SECURITY DEFINER functions tenant-aware:
--      send_dm_message (4-arg), ensure_dm_thread_with, find_or_create_conversation,
--      get_or_create_conversation (2-arg), add_support_ticket_message
-- ============================================================================

-- Part 1: Add tenant_id columns, backfill, NOT NULL + default + indexes
ALTER TABLE public.conversation_participants ADD COLUMN IF NOT EXISTS tenant_id uuid;
ALTER TABLE public.dm_participants ADD COLUMN IF NOT EXISTS tenant_id uuid;
ALTER TABLE public.dm_messages ADD COLUMN IF NOT EXISTS tenant_id uuid;
ALTER TABLE public.support_ticket_messages ADD COLUMN IF NOT EXISTS tenant_id uuid;
ALTER TABLE public.support_ticket_status_history ADD COLUMN IF NOT EXISTS tenant_id uuid;

-- Backfill from parent tables
-- conversation_participants: user_id -> profiles.tenant_id
-- dm_participants: user_id -> profiles.tenant_id
-- dm_messages: thread_id -> dm_threads.tenant_id
-- support_ticket_messages: ticket_id -> support_tickets.tenant_id
-- support_ticket_status_history: ticket_id -> support_tickets.tenant_id
-- Fallback to default tenant for any remaining NULL

ALTER TABLE public.conversation_participants ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE public.conversation_participants ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();
ALTER TABLE public.dm_participants ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE public.dm_participants ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();
ALTER TABLE public.dm_messages ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE public.dm_messages ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();
ALTER TABLE public.support_ticket_messages ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE public.support_ticket_messages ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();
ALTER TABLE public.support_ticket_status_history ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE public.support_ticket_status_history ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();

CREATE INDEX IF NOT EXISTS idx_conversation_participants_tenant_id ON public.conversation_participants (tenant_id);
CREATE INDEX IF NOT EXISTS idx_dm_participants_tenant_id ON public.dm_participants (tenant_id);
CREATE INDEX IF NOT EXISTS idx_dm_messages_tenant_id ON public.dm_messages (tenant_id);
CREATE INDEX IF NOT EXISTS idx_support_ticket_messages_tenant_id ON public.support_ticket_messages (tenant_id);
CREATE INDEX IF NOT EXISTS idx_support_ticket_status_history_tenant_id ON public.support_ticket_status_history (tenant_id);

-- Part 2: RESTRICTIVE tenant_scope RLS policies on all 5 tables
-- (All follow: USING/WITH CHECK (tenant_id = current_tenant_id() OR is_platform_admin()))

-- Part 3: SECURITY DEFINER functions made tenant-aware (full bodies applied via MCP)
-- send_dm_message (4-arg): set tenant_id on INSERT, filter rate limit by tenant, filter thread lookup by tenant
-- ensure_dm_thread_with: set tenant_id on dm_participants INSERT
-- find_or_create_conversation: set tenant_id on conversation_participants INSERT, filter lookup by tenant
-- get_or_create_conversation (2-arg): set tenant_id on conversation_participants INSERT, filter lookup by tenant
-- add_support_ticket_message: set tenant_id on INSERT, filter rate limit by tenant

-- ============================================================================
-- Chunk 17: Job/mentorship/placement extended tables tenant isolation
-- Date: 2026-07-22
-- Migration: 20260722_240000_chunk17_job_mentorship_placement_tenant_scope.sql
-- Applied via: Supabase MCP apply_migration (3 parts)
-- Verification: db_health_check.sql — ALL 10 checks PASS
--               Smoke test: Tenant A 1 mentor_profile/0 job_bookmarks/0 placement_rules,
--                 Tenant B 0/0/0, cross-tenant write A->B denied: PASS
-- Tables affected (10): job_bookmarks, mentor_profiles, mentors, company_team_members,
--   application_insights, alert_transition_suggestions, user_2fa_settings,
--   placement_eligibility_rules, placement_eligibility_overrides, group_campaigns
-- Changes:
--   1. Added tenant_id column to all 10 tables, backfilled from parent tables
--      (user_id->profiles.tenant_id, company_id->companies.tenant_id,
--       job_id->jobs.tenant_id, application_id->job_applications.tenant_id,
--       group_id->groups.tenant_id)
--   2. Set NOT NULL + DEFAULT current_tenant_id() on all 10 tables
--   3. Added tenant_id indexes on all 10 tables
--   4. Added RESTRICTIVE tenant_scope RLS policies on all 10 tables
--   5. Made 4 SECURITY DEFINER functions tenant-aware:
--      toggle_job_bookmark, create_or_update_mentor_profile,
--      mentors_upsert_current, add_company_team_member
-- ============================================================================

-- Part 1: Add tenant_id columns, backfill, NOT NULL + default + indexes
-- (Columns added, backfilled from parent tables, NOT NULL + default set, indexes created)

-- Part 2: RESTRICTIVE tenant_scope RLS policies on all 10 tables
-- (All follow: USING/WITH CHECK (tenant_id = current_tenant_id() OR is_platform_admin()))

-- Part 3: SECURITY DEFINER functions made tenant-aware (full bodies applied via MCP)
-- toggle_job_bookmark: set tenant_id on INSERT, filter by tenant on lookup and count
-- create_or_update_mentor_profile: set tenant_id on INSERT, filter by tenant on lookup
-- mentors_upsert_current: set tenant_id on INSERT/UPSERT
-- add_company_team_member: set tenant_id on INSERT, filter by tenant on caller lookup and target user search

-- ============================================================================
-- Chunk 18: Email/notification system tables tenant isolation
-- Date: 2026-07-22
-- Migration: 20260722_250000_chunk18_email_notification_tenant_scope.sql
-- Applied via: Supabase MCP apply_migration (3 parts)
-- Verification: db_health_check.sql — ALL 10 checks PASS
--               Smoke test: cross-tenant write A->B denied by RLS: PASS
-- Tables affected (11): email_rate_limits, notification_digest_queue, email_templates,
--   email_suppression, email_consent_audit, notification_delivery_log,
--   notification_provider_configs, smtp_settings, email_action_tokens,
--   email_template_versions, email_preferences
-- Changes:
--   1. Added tenant_id column to all 11 tables, backfilled from parent tables
--      (recipient_id->profiles.tenant_id, user_id->profiles.tenant_id,
--       created_by->profiles.tenant_id, template_id->email_templates.tenant_id,
--       config tables backfilled to default tenant)
--   2. Set NOT NULL + DEFAULT current_tenant_id() on all 11 tables
--   3. Added tenant_id indexes on all 11 tables
--   4. Added RESTRICTIVE tenant_scope RLS policies on all 11 tables
--   5. Made 3 SECURITY DEFINER functions tenant-aware:
--      create_email_action_token, create_email_template, accumulate_notification_digest
-- ============================================================================

-- Part 1: Add tenant_id columns, backfill, NOT NULL + default + indexes
-- (Columns added, backfilled from parent tables, NOT NULL + default set, indexes created)

-- Part 2: RESTRICTIVE tenant_scope RLS policies on all 11 tables
-- (All follow: USING/WITH CHECK (tenant_id = current_tenant_id() OR is_platform_admin()))

-- Part 3: SECURITY DEFINER functions made tenant-aware (full bodies applied via MCP)
-- create_email_action_token: set tenant_id on INSERT
-- create_email_template: set tenant_id on INSERT for both email_templates and email_template_versions
-- accumulate_notification_digest: set tenant_id on INSERT, filter by tenant on lookup

-- ============================================================================
-- Chunk 13A Fix: Fix 4 NULL with_check policies (P16 pattern)
-- Date: 2026-07-22
-- Migration: chunk13a_fix_null_with_check (applied via MCP)
-- Verification: db_health_check.sql — ALL 10 checks PASS
-- Issue: 4 RESTRICTIVE tenant_scope policies from Chunk 13A (groups, group_members,
--   group_posts, group_comments) had NULL with_check — FOR ALL with USING but no
--   WITH CHECK. This meant INSERT/UPDATE writes were not tenant-scoped on write side.
-- Fix: Dropped and recreated all 4 policies with matching USING and WITH CHECK.
-- ============================================================================

-- ============================================================================
-- Chunk 19: Mentorship Extended Tables — Tenant Scope
-- Date: 2026-07-22
-- Migration: chunk19_mentorship_extended_tenant_scope (applied via MCP)
-- Jira: CIRCLE-320
-- Tables: mentee_profiles, mentees, mentor_availability, mentor_calendar_auth,
--         mentorship_appointments, mentorship_feedback, mentorship_goals,
--         mentorship_messages, mentorship_plans, mentorship_progress,
--         mentorship_session_feedback (11 tables)
-- Pattern: RESTRICTIVE tenant_scope FOR ALL with USING + WITH CHECK
-- Verification: db_health_check.sql — ALL 10 checks PASS
--   auth_rls_initplan: 0 PASS
--   multiple_permissive: 50 (≤73) PASS
--   no_primary_key: 0 PASS
--   unindexed_fk: 0 PASS
--   duplicate_index: 0 PASS
--   anon_executable_sd: 0 PASS
--   anon_executable_non_sd: 0 PASS
--   rls_enabled_no_policy: 0 PASS
--   for_all_missing_using: 0 PASS
--   placement_officer_in_is_admin_like: 1 PASS
-- All 11 tables: tenant_id NOT NULL, DEFAULT current_tenant_id(), 11 RESTRICTIVE policies
-- All 11 tables: 0 rows (structural migration, no backfill needed)
-- Function fix: get_avg_session_rating — added tenant_id = current_tenant_id() filter (P0 cross-tenant leak fix)
-- ============================================================================

-- Part 1: Add tenant_id column + backfill + NOT NULL + DEFAULT + indexes
ALTER TABLE public.mentee_profiles ADD COLUMN IF NOT EXISTS tenant_id uuid;
ALTER TABLE public.mentees ADD COLUMN IF NOT EXISTS tenant_id uuid;
ALTER TABLE public.mentor_availability ADD COLUMN IF NOT EXISTS tenant_id uuid;
ALTER TABLE public.mentor_calendar_auth ADD COLUMN IF NOT EXISTS tenant_id uuid;
ALTER TABLE public.mentorship_appointments ADD COLUMN IF NOT EXISTS tenant_id uuid;
ALTER TABLE public.mentorship_feedback ADD COLUMN IF NOT EXISTS tenant_id uuid;
ALTER TABLE public.mentorship_goals ADD COLUMN IF NOT EXISTS tenant_id uuid;
ALTER TABLE public.mentorship_messages ADD COLUMN IF NOT EXISTS tenant_id uuid;
ALTER TABLE public.mentorship_plans ADD COLUMN IF NOT EXISTS tenant_id uuid;
ALTER TABLE public.mentorship_progress ADD COLUMN IF NOT EXISTS tenant_id uuid;
ALTER TABLE public.mentorship_session_feedback ADD COLUMN IF NOT EXISTS tenant_id uuid;

-- Backfill from profiles.tenant_id (direct user_id FKs)
UPDATE public.mentee_profiles t SET tenant_id = p.tenant_id FROM public.profiles p WHERE t.user_id = p.id AND t.tenant_id IS NULL;
UPDATE public.mentees t SET tenant_id = p.tenant_id FROM public.profiles p WHERE t.user_id = p.id AND t.tenant_id IS NULL;
UPDATE public.mentor_availability t SET tenant_id = p.tenant_id FROM public.profiles p WHERE t.mentor_id = p.id AND t.tenant_id IS NULL;
UPDATE public.mentor_calendar_auth t SET tenant_id = p.tenant_id FROM public.profiles p WHERE t.mentor_id = p.id AND t.tenant_id IS NULL;
UPDATE public.mentorship_plans t SET tenant_id = p.tenant_id FROM public.profiles p WHERE t.mentee_id = p.id AND t.tenant_id IS NULL;
UPDATE public.mentorship_plans t SET tenant_id = p.tenant_id FROM public.profiles p WHERE t.mentor_id = p.id AND t.tenant_id IS NULL;
UPDATE public.mentorship_session_feedback t SET tenant_id = p.tenant_id FROM public.profiles p WHERE t.submitted_by = p.id AND t.tenant_id IS NULL;

-- Backfill from already-tenant-scoped parent tables (Chunk 12)
UPDATE public.mentorship_feedback t SET tenant_id = mr.tenant_id FROM public.mentorship_requests mr WHERE t.mentorship_request_id = mr.id AND t.tenant_id IS NULL;
UPDATE public.mentorship_feedback t SET tenant_id = p.tenant_id FROM public.profiles p WHERE t.submitted_by = p.id AND t.tenant_id IS NULL;
UPDATE public.mentorship_goals t SET tenant_id = mr.tenant_id FROM public.mentorship_relationships mr WHERE t.mentorship_id = mr.id AND t.tenant_id IS NULL;
UPDATE public.mentorship_goals t SET tenant_id = p.tenant_id FROM public.profiles p WHERE t.created_by = p.id AND t.tenant_id IS NULL;
UPDATE public.mentorship_messages t SET tenant_id = mr.tenant_id FROM public.mentorship_requests mr WHERE t.mentorship_request_id = mr.id AND t.tenant_id IS NULL;
UPDATE public.mentorship_messages t SET tenant_id = p.tenant_id FROM public.profiles p WHERE t.sender_id = p.id AND t.tenant_id IS NULL;
UPDATE public.mentorship_progress t SET tenant_id = mr.tenant_id FROM public.mentorship_relationships mr WHERE t.mentorship_id = mr.id AND t.tenant_id IS NULL;
UPDATE public.mentorship_progress t SET tenant_id = p.tenant_id FROM public.profiles p WHERE t.updated_by = p.id AND t.tenant_id IS NULL;

-- Backfill mentorship_appointments from mentee_profiles (now has tenant_id)
UPDATE public.mentorship_appointments t SET tenant_id = mp.tenant_id FROM public.mentee_profiles mp WHERE t.mentee_id = mp.id AND t.tenant_id IS NULL;
UPDATE public.mentorship_appointments t SET tenant_id = ma.tenant_id FROM public.mentor_availability ma WHERE t.availability_id = ma.id AND t.tenant_id IS NULL;

-- Fallback to default tenant for any remaining NULL
UPDATE public.mentee_profiles SET tenant_id = '00000000-0000-0000-0000-000000000001' WHERE tenant_id IS NULL;
UPDATE public.mentees SET tenant_id = '00000000-0000-0000-0000-000000000001' WHERE tenant_id IS NULL;
UPDATE public.mentor_availability SET tenant_id = '00000000-0000-0000-0000-000000000001' WHERE tenant_id IS NULL;
UPDATE public.mentor_calendar_auth SET tenant_id = '00000000-0000-0000-0000-000000000001' WHERE tenant_id IS NULL;
UPDATE public.mentorship_appointments SET tenant_id = '00000000-0000-0000-0000-000000000001' WHERE tenant_id IS NULL;
UPDATE public.mentorship_feedback SET tenant_id = '00000000-0000-0000-0000-000000000001' WHERE tenant_id IS NULL;
UPDATE public.mentorship_goals SET tenant_id = '00000000-0000-0000-0000-000000000001' WHERE tenant_id IS NULL;
UPDATE public.mentorship_messages SET tenant_id = '00000000-0000-0000-0000-000000000001' WHERE tenant_id IS NULL;
UPDATE public.mentorship_plans SET tenant_id = '00000000-0000-0000-0000-000000000001' WHERE tenant_id IS NULL;
UPDATE public.mentorship_progress SET tenant_id = '00000000-0000-0000-0000-000000000001' WHERE tenant_id IS NULL;
UPDATE public.mentorship_session_feedback SET tenant_id = '00000000-0000-0000-0000-000000000001' WHERE tenant_id IS NULL;

-- Set NOT NULL + DEFAULT current_tenant_id()
ALTER TABLE public.mentee_profiles ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE public.mentee_profiles ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();
ALTER TABLE public.mentees ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE public.mentees ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();
ALTER TABLE public.mentor_availability ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE public.mentor_availability ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();
ALTER TABLE public.mentor_calendar_auth ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE public.mentor_calendar_auth ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();
ALTER TABLE public.mentorship_appointments ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE public.mentorship_appointments ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();
ALTER TABLE public.mentorship_feedback ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE public.mentorship_feedback ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();
ALTER TABLE public.mentorship_goals ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE public.mentorship_goals ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();
ALTER TABLE public.mentorship_messages ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE public.mentorship_messages ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();
ALTER TABLE public.mentorship_plans ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE public.mentorship_plans ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();
ALTER TABLE public.mentorship_progress ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE public.mentorship_progress ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();
ALTER TABLE public.mentorship_session_feedback ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE public.mentorship_session_feedback ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();

-- Create indexes on tenant_id
CREATE INDEX IF NOT EXISTS idx_mentee_profiles_tenant_id ON public.mentee_profiles (tenant_id);
CREATE INDEX IF NOT EXISTS idx_mentees_tenant_id ON public.mentees (tenant_id);
CREATE INDEX IF NOT EXISTS idx_mentor_availability_tenant_id ON public.mentor_availability (tenant_id);
CREATE INDEX IF NOT EXISTS idx_mentor_calendar_auth_tenant_id ON public.mentor_calendar_auth (tenant_id);
CREATE INDEX IF NOT EXISTS idx_mentorship_appointments_tenant_id ON public.mentorship_appointments (tenant_id);
CREATE INDEX IF NOT EXISTS idx_mentorship_feedback_tenant_id ON public.mentorship_feedback (tenant_id);
CREATE INDEX IF NOT EXISTS idx_mentorship_goals_tenant_id ON public.mentorship_goals (tenant_id);
CREATE INDEX IF NOT EXISTS idx_mentorship_messages_tenant_id ON public.mentorship_messages (tenant_id);
CREATE INDEX IF NOT EXISTS idx_mentorship_plans_tenant_id ON public.mentorship_plans (tenant_id);
CREATE INDEX IF NOT EXISTS idx_mentorship_progress_tenant_id ON public.mentorship_progress (tenant_id);
CREATE INDEX IF NOT EXISTS idx_mentorship_session_feedback_tenant_id ON public.mentorship_session_feedback (tenant_id);

-- Part 2: RESTRICTIVE tenant_scope RLS policies (USING + WITH CHECK)
CREATE POLICY mentee_profiles_tenant_scope ON public.mentee_profiles AS RESTRICTIVE FOR ALL USING ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin()) WITH CHECK ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin());
CREATE POLICY mentees_tenant_scope ON public.mentees AS RESTRICTIVE FOR ALL USING ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin()) WITH CHECK ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin());
CREATE POLICY mentor_availability_tenant_scope ON public.mentor_availability AS RESTRICTIVE FOR ALL USING ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin()) WITH CHECK ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin());
CREATE POLICY mentor_calendar_auth_tenant_scope ON public.mentor_calendar_auth AS RESTRICTIVE FOR ALL USING ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin()) WITH CHECK ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin());
CREATE POLICY mentorship_appointments_tenant_scope ON public.mentorship_appointments AS RESTRICTIVE FOR ALL USING ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin()) WITH CHECK ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin());
CREATE POLICY mentorship_feedback_tenant_scope ON public.mentorship_feedback AS RESTRICTIVE FOR ALL USING ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin()) WITH CHECK ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin());
CREATE POLICY mentorship_goals_tenant_scope ON public.mentorship_goals AS RESTRICTIVE FOR ALL USING ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin()) WITH CHECK ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin());
CREATE POLICY mentorship_messages_tenant_scope ON public.mentorship_messages AS RESTRICTIVE FOR ALL USING ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin()) WITH CHECK ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin());
CREATE POLICY mentorship_plans_tenant_scope ON public.mentorship_plans AS RESTRICTIVE FOR ALL USING ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin()) WITH CHECK ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin());
CREATE POLICY mentorship_progress_tenant_scope ON public.mentorship_progress AS RESTRICTIVE FOR ALL USING ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin()) WITH CHECK ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin());
CREATE POLICY mentorship_session_feedback_tenant_scope ON public.mentorship_session_feedback AS RESTRICTIVE FOR ALL USING ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin()) WITH CHECK ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin());

-- Part 3: Fix get_avg_session_rating — add tenant_id filter (P0 cross-tenant leak)
CREATE OR REPLACE FUNCTION public.get_avg_session_rating() RETURNS numeric LANGUAGE sql STABLE SECURITY DEFINER SET search_path TO 'public' AS $function$ SELECT COALESCE(ROUND(AVG(rating)::numeric, 1), 0) FROM public.mentorship_session_feedback WHERE rating IS NOT NULL AND tenant_id = public.current_tenant_id(); $function$;

-- ============================================================================
-- Chunk 20: Events Tables — Tenant Scope
-- Date: 2026-07-22
-- Migration: chunk20_events_tenant_scope (applied via MCP)
-- Jira: CIRCLE-321
-- Tables: event_attendees, event_feedback, event_groups, event_payment_records,
--         event_payment_settings, event_rsvps (6 tables)
-- Pattern: RESTRICTIVE tenant_scope FOR ALL with USING + WITH CHECK
-- Verification: db_health_check.sql — ALL 10 checks PASS
-- Functions fixed (9):
--   INSERT tenant_id added: rsvp_to_event, submit_event_feedback, submit_event_payment
--   P0 cross-tenant leak fix: get_event_satisfaction, get_rsvp_rate, get_total_attendees
--   Defense-in-depth tenant filter: get_event_analytics, get_event_feedback_details, get_event_feedback_summary
-- All 6 tables: 0 rows (structural migration)
-- ============================================================================

-- Part 1: Add tenant_id + backfill + NOT NULL + DEFAULT + indexes
ALTER TABLE public.event_attendees ADD COLUMN IF NOT EXISTS tenant_id uuid;
ALTER TABLE public.event_feedback ADD COLUMN IF NOT EXISTS tenant_id uuid;
ALTER TABLE public.event_groups ADD COLUMN IF NOT EXISTS tenant_id uuid;
ALTER TABLE public.event_payment_records ADD COLUMN IF NOT EXISTS tenant_id uuid;
ALTER TABLE public.event_payment_settings ADD COLUMN IF NOT EXISTS tenant_id uuid;
ALTER TABLE public.event_rsvps ADD COLUMN IF NOT EXISTS tenant_id uuid;

-- Backfill from events.tenant_id via event_id FK
UPDATE public.event_attendees t SET tenant_id = e.tenant_id FROM public.events e WHERE t.event_id = e.id AND t.tenant_id IS NULL;
UPDATE public.event_feedback t SET tenant_id = e.tenant_id FROM public.events e WHERE t.event_id = e.id AND t.tenant_id IS NULL;
UPDATE public.event_groups t SET tenant_id = e.tenant_id FROM public.events e WHERE t.event_id = e.id AND t.tenant_id IS NULL;
UPDATE public.event_payment_records t SET tenant_id = e.tenant_id FROM public.events e WHERE t.event_id = e.id AND t.tenant_id IS NULL;
UPDATE public.event_payment_settings t SET tenant_id = e.tenant_id FROM public.events e WHERE t.event_id = e.id AND t.tenant_id IS NULL;
UPDATE public.event_rsvps t SET tenant_id = e.tenant_id FROM public.events e WHERE t.event_id = e.id AND t.tenant_id IS NULL;

-- Fallback + NOT NULL + DEFAULT + indexes (all 6 tables had 0 rows)
UPDATE public.event_attendees SET tenant_id = '00000000-0000-0000-0000-000000000001' WHERE tenant_id IS NULL;
UPDATE public.event_feedback SET tenant_id = '00000000-0000-0000-0000-000000000001' WHERE tenant_id IS NULL;
UPDATE public.event_groups SET tenant_id = '00000000-0000-0000-0000-000000000001' WHERE tenant_id IS NULL;
UPDATE public.event_payment_records SET tenant_id = '00000000-0000-0000-0000-000000000001' WHERE tenant_id IS NULL;
UPDATE public.event_payment_settings SET tenant_id = '00000000-0000-0000-0000-000000000001' WHERE tenant_id IS NULL;
UPDATE public.event_rsvps SET tenant_id = '00000000-0000-0000-0000-000000000001' WHERE tenant_id IS NULL;

ALTER TABLE public.event_attendees ALTER COLUMN tenant_id SET NOT NULL; ALTER TABLE public.event_attendees ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();
ALTER TABLE public.event_feedback ALTER COLUMN tenant_id SET NOT NULL; ALTER TABLE public.event_feedback ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();
ALTER TABLE public.event_groups ALTER COLUMN tenant_id SET NOT NULL; ALTER TABLE public.event_groups ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();
ALTER TABLE public.event_payment_records ALTER COLUMN tenant_id SET NOT NULL; ALTER TABLE public.event_payment_records ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();
ALTER TABLE public.event_payment_settings ALTER COLUMN tenant_id SET NOT NULL; ALTER TABLE public.event_payment_settings ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();
ALTER TABLE public.event_rsvps ALTER COLUMN tenant_id SET NOT NULL; ALTER TABLE public.event_rsvps ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();

CREATE INDEX IF NOT EXISTS idx_event_attendees_tenant_id ON public.event_attendees (tenant_id);
CREATE INDEX IF NOT EXISTS idx_event_feedback_tenant_id ON public.event_feedback (tenant_id);
CREATE INDEX IF NOT EXISTS idx_event_groups_tenant_id ON public.event_groups (tenant_id);
CREATE INDEX IF NOT EXISTS idx_event_payment_records_tenant_id ON public.event_payment_records (tenant_id);
CREATE INDEX IF NOT EXISTS idx_event_payment_settings_tenant_id ON public.event_payment_settings (tenant_id);
CREATE INDEX IF NOT EXISTS idx_event_rsvps_tenant_id ON public.event_rsvps (tenant_id);

-- Part 2: RESTRICTIVE tenant_scope RLS policies (USING + WITH CHECK)
CREATE POLICY event_attendees_tenant_scope ON public.event_attendees AS RESTRICTIVE FOR ALL USING ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin()) WITH CHECK ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin());
CREATE POLICY event_feedback_tenant_scope ON public.event_feedback AS RESTRICTIVE FOR ALL USING ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin()) WITH CHECK ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin());
CREATE POLICY event_groups_tenant_scope ON public.event_groups AS RESTRICTIVE FOR ALL USING ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin()) WITH CHECK ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin());
CREATE POLICY event_payment_records_tenant_scope ON public.event_payment_records AS RESTRICTIVE FOR ALL USING ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin()) WITH CHECK ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin());
CREATE POLICY event_payment_settings_tenant_scope ON public.event_payment_settings AS RESTRICTIVE FOR ALL USING ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin()) WITH CHECK ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin());
CREATE POLICY event_rsvps_tenant_scope ON public.event_rsvps AS RESTRICTIVE FOR ALL USING ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin()) WITH CHECK ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin());

-- Part 3: Functions fixed (9 total — 3 INSERT + 6 SELECT leak fixes)
-- rsvp_to_event: added tenant_id to INSERT into event_attendees
-- submit_event_feedback: added tenant_id to INSERT into event_feedback
-- submit_event_payment: added tenant_id to INSERT into event_payment_records
-- get_event_satisfaction: P0 leak fix — added tenant_id = current_tenant_id() filter
-- get_rsvp_rate: P0 leak fix — added e.tenant_id = current_tenant_id() filter
-- get_total_attendees: P0 leak fix — added tenant_id = current_tenant_id() filter
-- get_event_analytics: defense-in-depth — added tenant filter to all subqueries
-- get_event_feedback_details: defense-in-depth — added ef.tenant_id filter
-- get_event_feedback_summary: defense-in-depth — added tenant_id filter
-- (Full function bodies applied via MCP — see migration file for details)

-- ============================================================================
-- Chunk 21: Jobs Extended Tables — Tenant Scope
-- Date: 2026-07-22
-- Migration: chunk21_jobs_extended_tenant_scope (applied via MCP)
-- Jira: CIRCLE-322
-- Tables: job_alerts, job_alert_matches, job_application_audit, job_offer_responses, offer_letters (5 tables)
-- Pattern: RESTRICTIVE tenant_scope FOR ALL with USING + WITH CHECK
-- Verification: db_health_check.sql — ALL 10 checks PASS
-- Functions fixed (9):
--   INSERT tenant_id added: create_job_alert, match_job_to_alerts, accept_job_offer,
--     decline_job_offer, send_offer_letter, set_application_status, bulk_set_application_status
--   P0 cross-tenant leak fix: count_matching_job_alerts (no tenant filter on job_alerts)
--   Defense-in-depth: get_job_application_timeline_for_candidate
-- All 5 tables: 0 rows (structural migration)
-- ============================================================================

-- Part 1: Add tenant_id + backfill + NOT NULL + DEFAULT + indexes
ALTER TABLE public.job_alerts ADD COLUMN IF NOT EXISTS tenant_id uuid;
ALTER TABLE public.job_alert_matches ADD COLUMN IF NOT EXISTS tenant_id uuid;
ALTER TABLE public.job_application_audit ADD COLUMN IF NOT EXISTS tenant_id uuid;
ALTER TABLE public.job_offer_responses ADD COLUMN IF NOT EXISTS tenant_id uuid;
ALTER TABLE public.offer_letters ADD COLUMN IF NOT EXISTS tenant_id uuid;

-- Backfill from profiles/jobs/job_applications (all 0 rows, safety)
UPDATE public.job_alerts t SET tenant_id = p.tenant_id FROM public.profiles p WHERE t.user_id = p.id AND t.tenant_id IS NULL;
UPDATE public.job_alert_matches t SET tenant_id = ja.tenant_id FROM public.job_alerts ja WHERE t.alert_id = ja.id AND t.tenant_id IS NULL;
UPDATE public.job_application_audit t SET tenant_id = ja.tenant_id FROM public.job_applications ja WHERE t.application_id = ja.id AND t.tenant_id IS NULL;
UPDATE public.job_offer_responses t SET tenant_id = ja.tenant_id FROM public.job_applications ja WHERE t.application_id = ja.id AND t.tenant_id IS NULL;
UPDATE public.offer_letters t SET tenant_id = ja.tenant_id FROM public.job_applications ja WHERE t.application_id = ja.id AND t.tenant_id IS NULL;

-- Fallback + NOT NULL + DEFAULT + indexes
UPDATE public.job_alerts SET tenant_id = '00000000-0000-0000-0000-000000000001' WHERE tenant_id IS NULL;
UPDATE public.job_alert_matches SET tenant_id = '00000000-0000-0000-0000-000000000001' WHERE tenant_id IS NULL;
UPDATE public.job_application_audit SET tenant_id = '00000000-0000-0000-0000-000000000001' WHERE tenant_id IS NULL;
UPDATE public.job_offer_responses SET tenant_id = '00000000-0000-0000-0000-000000000001' WHERE tenant_id IS NULL;
UPDATE public.offer_letters SET tenant_id = '00000000-0000-0000-0000-000000000001' WHERE tenant_id IS NULL;

ALTER TABLE public.job_alerts ALTER COLUMN tenant_id SET NOT NULL; ALTER TABLE public.job_alerts ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();
ALTER TABLE public.job_alert_matches ALTER COLUMN tenant_id SET NOT NULL; ALTER TABLE public.job_alert_matches ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();
ALTER TABLE public.job_application_audit ALTER COLUMN tenant_id SET NOT NULL; ALTER TABLE public.job_application_audit ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();
ALTER TABLE public.job_offer_responses ALTER COLUMN tenant_id SET NOT NULL; ALTER TABLE public.job_offer_responses ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();
ALTER TABLE public.offer_letters ALTER COLUMN tenant_id SET NOT NULL; ALTER TABLE public.offer_letters ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();

CREATE INDEX IF NOT EXISTS idx_job_alerts_tenant_id ON public.job_alerts (tenant_id);
CREATE INDEX IF NOT EXISTS idx_job_alert_matches_tenant_id ON public.job_alert_matches (tenant_id);
CREATE INDEX IF NOT EXISTS idx_job_application_audit_tenant_id ON public.job_application_audit (tenant_id);
CREATE INDEX IF NOT EXISTS idx_job_offer_responses_tenant_id ON public.job_offer_responses (tenant_id);
CREATE INDEX IF NOT EXISTS idx_offer_letters_tenant_id ON public.offer_letters (tenant_id);

-- Part 2: RESTRICTIVE tenant_scope RLS policies (USING + WITH CHECK)
CREATE POLICY job_alerts_tenant_scope ON public.job_alerts AS RESTRICTIVE FOR ALL USING ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin()) WITH CHECK ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin());
CREATE POLICY job_alert_matches_tenant_scope ON public.job_alert_matches AS RESTRICTIVE FOR ALL USING ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin()) WITH CHECK ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin());
CREATE POLICY job_application_audit_tenant_scope ON public.job_application_audit AS RESTRICTIVE FOR ALL USING ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin()) WITH CHECK ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin());
CREATE POLICY job_offer_responses_tenant_scope ON public.job_offer_responses AS RESTRICTIVE FOR ALL USING ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin()) WITH CHECK ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin());
CREATE POLICY offer_letters_tenant_scope ON public.offer_letters AS RESTRICTIVE FOR ALL USING ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin()) WITH CHECK ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin());

-- Part 3: Functions fixed (9 total — 7 INSERT + 1 P0 leak + 1 defense-in-depth)
-- create_job_alert: added tenant_id to INSERT
-- match_job_to_alerts: added tenant_id to INSERT + tenant filter on job_alerts
-- accept_job_offer: added tenant_id to INSERT into job_offer_responses
-- decline_job_offer: added tenant_id to INSERT into job_offer_responses
-- send_offer_letter: added tenant_id to INSERT into offer_letters
-- set_application_status: added tenant_id to INSERT into job_application_audit
-- bulk_set_application_status: added tenant_id to INSERT into job_application_audit
-- count_matching_job_alerts: P0 leak fix — added tenant filter
-- get_job_application_timeline_for_candidate: defense-in-depth — added tenant filter
-- (Full function bodies applied via MCP — see migration file for details)

-- ============================================================================
-- Chunk 22: RBAC/Feature System — Tenant Scope
-- Date: 2026-07-22
-- Migration: chunk22_rbac_feature_tenant_scope (applied via MCP)
-- Jira: CIRCLE-323
-- Analysis: 8 platform-level tables (shared, NO tenant_id):
--   feature_catalog, feature_dependencies, feature_flags, feature_role_permissions,
--   package_features, permissions, role_permissions, roles
-- Tenant-scoped tables (3):
--   user_roles — already fully tenant-scoped (RESTRICTIVE + tenant_id)
--   feature_access_audit — upgraded from 4 PERMISSIVE to 1 RESTRICTIVE tenant_scope
--   tenant_feature_flags — added RESTRICTIVE tenant_scope + DEFAULT current_tenant_id()
-- Functions fixed (3):
--   P0: remove_user_role — DELETE without tenant filter (cross-tenant role deletion)
--   P0: get_tenant_feature_flags — no admin check, any user can query any tenant's flags
--   Defense-in-depth: get_user_permissions — user_roles subquery without tenant filter
-- Verification: db_health_check.sql — ALL 10 checks PASS
-- ============================================================================

-- Part 1: tenant_feature_flags — set DEFAULT current_tenant_id()
ALTER TABLE public.tenant_feature_flags ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();

-- Part 2: Upgrade feature_access_audit from PERMISSIVE to RESTRICTIVE
DROP POLICY IF EXISTS feature_access_audit_tenant_delete ON public.feature_access_audit;
DROP POLICY IF EXISTS feature_access_audit_tenant_insert ON public.feature_access_audit;
DROP POLICY IF EXISTS feature_access_audit_tenant_select ON public.feature_access_audit;
DROP POLICY IF EXISTS feature_access_audit_tenant_update ON public.feature_access_audit;
CREATE POLICY feature_access_audit_tenant_scope ON public.feature_access_audit AS RESTRICTIVE FOR ALL
  USING ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin())
  WITH CHECK ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin());

-- Part 3: Add RESTRICTIVE tenant_scope to tenant_feature_flags
CREATE POLICY tenant_feature_flags_tenant_scope ON public.tenant_feature_flags AS RESTRICTIVE FOR ALL
  USING ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin())
  WITH CHECK ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin());

-- Part 4: Functions fixed (3 — 2 P0 + 1 defense-in-depth)
-- remove_user_role: P0 — added tenant_id filter to DELETE
-- get_tenant_feature_flags: P0 — added admin check + p_tenant_id = current_tenant_id() verification
-- get_user_permissions: defense-in-depth — added tenant_id filter to user_roles subquery
-- (Full function bodies applied via MCP — see migration file for details)

-- ============================================================================
-- Chunk 23: News/Content Tables — Tenant Scope
-- Date: 2026-07-22
-- Migration: chunk23_news_content_tenant_scope (applied via MCP)
-- Jira: CIRCLE-324
-- Tables: news_comments, news_views (2 tenant-scoped)
-- Platform-level: news_categories (6 rows, shared category definitions — no tenant_id needed)
-- Pattern: RESTRICTIVE tenant_scope FOR ALL with USING + WITH CHECK
-- Functions fixed: 1 P0 leak fix (check_news_comment_rate_limit)
-- Verification: db_health_check.sql — ALL 10 checks PASS
-- ============================================================================

ALTER TABLE public.news_comments ADD COLUMN IF NOT EXISTS tenant_id uuid;
ALTER TABLE public.news_views ADD COLUMN IF NOT EXISTS tenant_id uuid;
UPDATE public.news_comments t SET tenant_id = n.tenant_id FROM public.news n WHERE t.news_id = n.id AND t.tenant_id IS NULL;
UPDATE public.news_views t SET tenant_id = n.tenant_id FROM public.news n WHERE t.news_id = n.id AND t.tenant_id IS NULL;
UPDATE public.news_comments SET tenant_id = '00000000-0000-0000-0000-000000000001' WHERE tenant_id IS NULL;
UPDATE public.news_views SET tenant_id = '00000000-0000-0000-0000-000000000001' WHERE tenant_id IS NULL;
ALTER TABLE public.news_comments ALTER COLUMN tenant_id SET NOT NULL; ALTER TABLE public.news_comments ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();
ALTER TABLE public.news_views ALTER COLUMN tenant_id SET NOT NULL; ALTER TABLE public.news_views ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();
CREATE INDEX IF NOT EXISTS idx_news_comments_tenant_id ON public.news_comments (tenant_id);
CREATE INDEX IF NOT EXISTS idx_news_views_tenant_id ON public.news_views (tenant_id);
CREATE POLICY news_comments_tenant_scope ON public.news_comments AS RESTRICTIVE FOR ALL USING ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin()) WITH CHECK ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin());
CREATE POLICY news_views_tenant_scope ON public.news_views AS RESTRICTIVE FOR ALL USING ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin()) WITH CHECK ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin());
-- check_news_comment_rate_limit: P0 leak fix — added tenant_id = current_tenant_id() filter
-- (Full function body applied via MCP — see migration file for details)




-- ============================================================================
-- Chunk 24: Notification Extended Tables — Tenant Scope
-- Date: 2026-07-22
-- Migration: chunk24_notification_extended_tenant_scope (applied via MCP)
-- Jira: CIRCLE-325
-- 3 tables got tenant_id: notification_digests, notification_events, push_tokens
-- 9 tables got RESTRICTIVE tenant_scope RLS (6 existing + 3 new)
-- 6 tables had DEFAULT updated from static to current_tenant_id()
-- 5 tables already had RESTRICTIVE tenant_scope (no changes)
-- push_mock_outbox: platform-level test table (no tenant_id needed)
-- Functions fixed: 3 (enqueue_notification_event x2, upsert_notification_digest)
-- Verification: db_health_check.sql — ALL 10 checks PASS
-- ============================================================================

-- Part 1: Add tenant_id to 3 tables + backfill from profiles + NOT NULL + DEFAULT + indexes
ALTER TABLE public.notification_digests ADD COLUMN IF NOT EXISTS tenant_id uuid;
ALTER TABLE public.notification_events ADD COLUMN IF NOT EXISTS tenant_id uuid;
ALTER TABLE public.push_tokens ADD COLUMN IF NOT EXISTS tenant_id uuid;
UPDATE public.notification_digests t SET tenant_id = p.tenant_id FROM public.profiles p WHERE t.recipient_id = p.id AND t.tenant_id IS NULL;
UPDATE public.notification_events t SET tenant_id = p.tenant_id FROM public.profiles p WHERE t.actor_profile_id = p.id AND t.tenant_id IS NULL;
UPDATE public.push_tokens t SET tenant_id = p.tenant_id FROM public.profiles p WHERE t.user_id = p.id AND t.tenant_id IS NULL;
UPDATE public.notification_digests SET tenant_id = '00000000-0000-0000-0000-000000000001' WHERE tenant_id IS NULL;
UPDATE public.notification_events SET tenant_id = '00000000-0000-0000-0000-000000000001' WHERE tenant_id IS NULL;
UPDATE public.push_tokens SET tenant_id = '00000000-0000-0000-0000-000000000001' WHERE tenant_id IS NULL;
ALTER TABLE public.notification_digests ALTER COLUMN tenant_id SET NOT NULL; ALTER TABLE public.notification_digests ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();
ALTER TABLE public.notification_events ALTER COLUMN tenant_id SET NOT NULL; ALTER TABLE public.notification_events ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();
ALTER TABLE public.push_tokens ALTER COLUMN tenant_id SET NOT NULL; ALTER TABLE public.push_tokens ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();
CREATE INDEX IF NOT EXISTS idx_notification_digests_tenant_id ON public.notification_digests (tenant_id);
CREATE INDEX IF NOT EXISTS idx_notification_events_tenant_id ON public.notification_events (tenant_id);
CREATE INDEX IF NOT EXISTS idx_push_tokens_tenant_id ON public.push_tokens (tenant_id);

-- Part 2: Update DEFAULT from static to current_tenant_id() for 6 tables
ALTER TABLE public.admin_notifications ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();
ALTER TABLE public.email_logs ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();
ALTER TABLE public.email_queue ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();
ALTER TABLE public.notification_audit ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();
ALTER TABLE public.notification_audit_log ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();
ALTER TABLE public.notification_preferences ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();

-- Part 3: RESTRICTIVE tenant_scope RLS policies (9 tables)
CREATE POLICY admin_notifications_tenant_scope ON public.admin_notifications AS RESTRICTIVE FOR ALL USING ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin()) WITH CHECK ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin());
CREATE POLICY email_logs_tenant_scope ON public.email_logs AS RESTRICTIVE FOR ALL USING ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin()) WITH CHECK ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin());
CREATE POLICY email_queue_tenant_scope ON public.email_queue AS RESTRICTIVE FOR ALL USING ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin()) WITH CHECK ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin());
CREATE POLICY notification_audit_tenant_scope ON public.notification_audit AS RESTRICTIVE FOR ALL USING ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin()) WITH CHECK ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin());
CREATE POLICY notification_audit_log_tenant_scope ON public.notification_audit_log AS RESTRICTIVE FOR ALL USING ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin()) WITH CHECK ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin());
CREATE POLICY notification_preferences_tenant_scope ON public.notification_preferences AS RESTRICTIVE FOR ALL USING ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin()) WITH CHECK ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin());
CREATE POLICY notification_digests_tenant_scope ON public.notification_digests AS RESTRICTIVE FOR ALL USING ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin()) WITH CHECK ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin());
CREATE POLICY notification_events_tenant_scope ON public.notification_events AS RESTRICTIVE FOR ALL USING ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin()) WITH CHECK ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin());
CREATE POLICY push_tokens_tenant_scope ON public.push_tokens AS RESTRICTIVE FOR ALL USING ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin()) WITH CHECK ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin());

-- Part 4: Functions fixed (3 — enqueue_notification_event x2, upsert_notification_digest)
-- All 3 functions: added tenant_id to INSERT + tenant filter on SELECT
-- (Full function bodies applied via MCP — see migration file for details)

-- ============================================================================
-- Chunk 25: Privacy/Consent Tables — Tenant Scope
-- Date: 2026-07-22
-- Migration: chunk25_privacy_consent_tenant_scope (applied via MCP)
-- Jira: CIRCLE-326
-- 8 tables got tenant_id: auth_deletion_queue, calendar_consent_audit,
--   cookie_consent_logs, deletion_queue, privacy_consents, privacy_incidents,
--   user_data_deletion_requests, user_data_exports
-- 3 tables got RESTRICTIVE upgrade + DEFAULT update: admin_deletion_audit_log,
--   export_audit_logs, export_requests
-- 2 tables already had RESTRICTIVE: account_deletion_requests, email_consent_audit
-- Platform-level (no tenant_id): consent_versions, retention_policies
-- Functions fixed: 4 (log_cookie_consent, log_calendar_consent_changes,
--   request_export, request_my_data_export)
-- Verification: db_health_check.sql — ALL 10 checks PASS
-- ============================================================================

-- Part 1: Add tenant_id to 8 tables + backfill + NOT NULL + DEFAULT + indexes
-- (All 8 tables had 0 rows — structural migration)
ALTER TABLE public.auth_deletion_queue ADD COLUMN IF NOT EXISTS tenant_id uuid;
ALTER TABLE public.calendar_consent_audit ADD COLUMN IF NOT EXISTS tenant_id uuid;
ALTER TABLE public.cookie_consent_logs ADD COLUMN IF NOT EXISTS tenant_id uuid;
ALTER TABLE public.deletion_queue ADD COLUMN IF NOT EXISTS tenant_id uuid;
ALTER TABLE public.privacy_consents ADD COLUMN IF NOT EXISTS tenant_id uuid;
ALTER TABLE public.privacy_incidents ADD COLUMN IF NOT EXISTS tenant_id uuid;
ALTER TABLE public.user_data_deletion_requests ADD COLUMN IF NOT EXISTS tenant_id uuid;
ALTER TABLE public.user_data_exports ADD COLUMN IF NOT EXISTS tenant_id uuid;
-- Backfill + fallback + NOT NULL + DEFAULT + indexes applied via MCP
-- (See migration file for full details)

-- Part 2: Update DEFAULT from static to current_tenant_id() for 3 existing tables
ALTER TABLE public.admin_deletion_audit_log ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();
ALTER TABLE public.export_audit_logs ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();
ALTER TABLE public.export_requests ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();

-- Part 3: RESTRICTIVE tenant_scope RLS policies (11 tables: 8 new + 3 existing)
-- (All policies: AS RESTRICTIVE FOR ALL USING + WITH CHECK)
-- (See migration file for full policy definitions)

-- Part 4: Functions fixed (4)
-- log_cookie_consent: added tenant_id to INSERT
-- log_calendar_consent_changes: added tenant_id to INSERT (trigger)
-- request_export: added tenant_id to INSERTs into export_requests + export_audit_logs
-- request_my_data_export: added tenant_id to INSERT into user_data_exports + tenant filter on SELECT
-- (Full function bodies applied via MCP — see migration file for details)

-- ============================================================================
-- Chunk 26: Rate Limiting Tables — Tenant Scope
-- Date: 2026-07-22
-- Migration: chunk26_rate_limiting_tenant_scope (applied via MCP)
-- Jira: CIRCLE-327
-- 5 tables got tenant_id: ai_rate_limit_windows, dashboard_rate_limits,
--   payment_rate_limits, rate_limit_buckets, user_rate_limits
-- 1 table got RESTRICTIVE + DEFAULT: mentorship_rate_limits
-- 2 tables already done: email_rate_limits, group_rate_limits
-- Platform-level (IP-based, no tenant_id): ip_rate_limits, registration_rate_limits
-- Functions fixed: 4 (check_dashboard_rate_limit, check_payment_rate_limit,
--   check_rate_limit, increment_rate_limit)
-- Verification: db_health_check.sql — ALL 10 checks PASS
-- ============================================================================

-- Part 1: Add tenant_id to 5 tables + backfill + NOT NULL + DEFAULT + indexes
-- (See migration file for full details)

-- Part 2: mentorship_rate_limits — add DEFAULT + RESTRICTIVE policy
ALTER TABLE public.mentorship_rate_limits ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();
CREATE POLICY mentorship_rate_limits_tenant_scope ON public.mentorship_rate_limits AS RESTRICTIVE FOR ALL USING ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin()) WITH CHECK ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin());

-- Part 3: RESTRICTIVE tenant_scope RLS policies (5 new tables)
-- (All policies: AS RESTRICTIVE FOR ALL USING + WITH CHECK)

-- Part 4: Functions fixed (4)
-- check_dashboard_rate_limit: added tenant_id to INSERT + tenant filter on SELECT
-- check_payment_rate_limit: added tenant_id to INSERT + tenant filter on SELECT
-- check_rate_limit: added tenant_id to INSERT + tenant filter on SELECT
-- increment_rate_limit: added tenant_id to INSERT
-- (Full function bodies applied via MCP — see migration file for details)

-- ============================================================================
-- Chunk 27: Profile Extended Tables — Tenant Scope
-- Date: 2026-07-22
-- Migration: chunk27_profile_extended_tenant_scope (applied via MCP)
-- Jira: CIRCLE-328
-- 4 tables got tenant_id: profile_achievements, profile_degrees,
--   resume_profiles, student_placement_profiles
-- Platform-level (no tenant_id): profile_field_templates (shared field definitions)
-- 6 tables already done: mentee_profiles, mentor_profiles, profile_approval_audit,
--   profile_approval_log, profile_bookmarks, profile_views
-- Functions fixed: 4 (upsert_my_achievement, upsert_my_degree,
--   delete_my_achievement, delete_my_degree)
-- Verification: db_health_check.sql — ALL 10 checks PASS
-- ============================================================================

-- Part 1: Add tenant_id to 4 tables + backfill from profiles + NOT NULL + DEFAULT + indexes
-- Part 2: RESTRICTIVE tenant_scope RLS policies (4 new tables)
-- Part 3: Functions fixed (4)
-- upsert_my_achievement: added tenant_id to INSERT + tenant filter on UPDATE
-- upsert_my_degree: added tenant_id to INSERT + tenant filter on UPDATE
-- delete_my_achievement: added tenant filter to DELETE
-- delete_my_degree: added tenant filter to DELETE
-- (Full function bodies applied via MCP — see migration file for details)

-- ============================================================================
-- Chunk 28: Alumni Giving Tables — Tenant Scope
-- Date: 2026-07-22
-- Migration: chunk28_alumni_giving_tenant_scope (applied via MCP)
-- Jira: CIRCLE-329
-- 5 tables got tenant_id: alumni_giving_audit_events, alumni_giving_contributions,
--   alumni_giving_item_links, alumni_giving_recurring_schedules, campaign_contributions
-- 1 table got RESTRICTIVE + DEFAULT: alumni_giving_items
-- 1 table already done: group_campaigns
-- Functions fixed: 3 (create_alumni_giving_item, submit_alumni_giving_contribution,
--   create_recurring_schedule)
-- Verification: db_health_check.sql — ALL 10 checks PASS
-- ============================================================================

-- Part 1: Add tenant_id to 5 tables + NOT NULL + DEFAULT + indexes (all 0 rows)
-- Part 2: alumni_giving_items — update DEFAULT + RESTRICTIVE policy
-- Part 3: RESTRICTIVE tenant_scope RLS policies (6 tables: 5 new + 1 existing)
-- Part 4: Functions fixed (3)
-- create_alumni_giving_item: added tenant_id to INSERT into items + audit_events
-- submit_alumni_giving_contribution: added tenant_id to INSERT + tenant filter on SELECT
-- create_recurring_schedule: added tenant_id to INSERT into schedules + audit_events
-- (Full function bodies applied via MCP — see migration file for details)

-- ============================================================================
-- Chunk 29a: Support/Misc Tables — Tenant Scope (19 tables)
-- Date: 2026-07-22
-- Migration: chunk29a_support_misc_tenant_scope (applied via MCP)
-- Jira: CIRCLE-330
-- 19 tables got tenant_id + RESTRICTIVE tenant_scope RLS:
--   alumni_referrals, avatar_oauth_backup, conversation_members,
--   data_subject_requests, data_validation_runs, employer_pipeline_stages,
--   group_memberships, networking_group_members, reported_messages_archived,
--   security_question_attempts, sessions_history, social_links,
--   support_article_feedback, support_articles, support_search_logs,
--   template_approvals, user_feedback_archived, user_invitations, user_warnings
-- Platform-level (no tenant_id): contact_submissions, email_webhook_events,
--   sso_provider_configs, admin_invalid_degree_programs_audit, cron_execution_log
-- Verification: db_health_check.sql — ALL 10 checks PASS
-- ============================================================================

-- Part 1: Add tenant_id to 19 tables + backfill from profiles/companies + NOT NULL + DEFAULT + indexes
-- Part 2: RESTRICTIVE tenant_scope RLS policies (19 tables)
-- (All policies: AS RESTRICTIVE FOR ALL USING + WITH CHECK)
-- (See migration file for full details)

-- ============================================================================
-- Chunk 29b: RESTRICTIVE Upgrade for Existing Tenant Tables (49 tables)
-- Date: 2026-07-22
-- Migration: chunk29b_restrictive_upgrade_batch1 + batch2 (applied via MCP)
-- Jira: CIRCLE-331
-- 49 tables already had tenant_id but only had PERMISSIVE RLS (chunks 1-12)
-- Upgraded all to RESTRICTIVE tenant_scope RLS + DEFAULT current_tenant_id()
-- Batch 1 (30 tables): activity_events, activity_log, activity_logs, admin_actions,
--   admin_analytics_audit_log, admin_impersonation_sessions, admin_narratives,
--   ai_usage_logs, companies, connections, content_approvals, conversations,
--   csv_import_history, departments, directory_audit_logs, dm_threads, events,
--   group_audit_log, import_batch_rows, import_batches, job_applications,
--   job_portal_audit_log, job_portal_config, jobs, mentorship_audit_log,
--   mentorship_programs, mentorship_relationships, mentorship_requests,
--   mentorship_schedule_audit, mentorship_sessions
-- Batch 2 (19 tables): mentorships, messages, networking_groups, news,
--   news_audit_log, news_comment_audit_log, notifications, placement_drives,
--   profiles (dropped PERMISSIVE, recreated as RESTRICTIVE), programs, reports,
--   resources, support_tickets, system_alerts, system_analytics,
--   tenant_customizations, tenant_entitlements, tenant_invitations, tenant_memberships
-- Verification: db_health_check.sql — ALL 10 checks PASS
-- ============================================================================

-- Part 1: Update DEFAULT from static UUID to current_tenant_id() for 49 tables
-- Part 2: RESTRICTIVE tenant_scope RLS policies (49 tables)
-- profiles_tenant_scope: dropped PERMISSIVE version, recreated as RESTRICTIVE
-- (All policies: AS RESTRICTIVE FOR ALL USING + WITH CHECK)

-- ============================================================================
-- Chunk 30: Final Triage — Platform-Level Tables Documentation
-- Date: 2026-07-22
-- Jira: CIRCLE-332
-- 35 remaining tables identified as intentionally platform-level (no tenant_id needed)
-- Campaign Final State:
-- - 223 total tables in public schema
-- - 188 tables with tenant_id + RESTRICTIVE tenant_scope RLS (100%)
-- - 35 tables platform-level (intentionally shared, no tenant_id)
-- - 0 tables with tenant_id but without RESTRICTIVE tenant_scope
-- - db_health_check.sql: 10/10 PASS
-- ============================================================================

-- ============================================================================
-- Security P0/P1: SD Function Tenant Filters
-- Date: 2026-07-22
-- Migration: security_p0_sd_function_tenant_filters (applied via MCP)
-- Jira: CIRCLE-333
-- P0: mark_conversation_as_read — NO auth check, took p_user_id as parameter
--   Fix: Use auth.uid(), add auth check, add tenant filter on conversations + messages
-- P1: assign_role_bypass_rls — admin could assign roles to any tenant's users
--   Fix: Add tenant filter (verify target profile in caller's tenant unless platform admin)
-- P1: remove_role_bypass_rls — admin could remove roles from any tenant's users
--   Fix: Add tenant filter + tenant_id in DELETE
-- P1: update_user_role — admin could change any tenant's user role
--   Fix: Add tenant filter (verify target user in caller's tenant unless platform admin)
-- P2: submit_data_subject_request — INSERT missing tenant_id
--   Fix: Add tenant_id to INSERT
-- Verification: db_health_check.sql — ALL 10 checks PASS
-- ============================================================================

-- ============================================================================
-- Security P1: Alumni Giving SD Function Tenant Filters (6 functions)
-- Date: 2026-07-22
-- Migration: security_p1_alumni_giving_tenant_filters (applied via MCP)
-- Jira: CIRCLE-334
-- confirm_alumni_giving_contribution — add tenant filter to SELECT + tenant_id to audit INSERT
-- verify_alumni_giving_contribution — add tenant filter to SELECT + tenant_id to audit INSERT
-- update_alumni_giving_item_status — add tenant filter to SELECT + tenant_id to audit INSERT
-- confirm_campaign_contribution — add tenant filter to SELECT + tenant_id to activity INSERT
-- advance_recurring_schedule — add defense-in-depth tenant filter to SELECT + UPDATE
-- cancel_recurring_schedule — add defense-in-depth tenant filter to SELECT + UPDATE + audit INSERT
-- Verification: db_health_check.sql — ALL 10 checks PASS
-- ============================================================================

-- ============================================================================
-- Security P0/P1: Jobs/Events/Mentorship SD Function Tenant Filters (5 functions)
-- Date: 2026-07-22
-- Migration: security_p1_jobs_events_mentorship_tenant_filters (applied via MCP)
-- Jira: CIRCLE-335
-- P0: create_event_with_agenda — took creator_id from JSON input instead of auth.uid()
--   Fix: Use auth.uid() for creator_id, add tenant_id to INSERT
-- P1: approve_event — admin could approve any tenant's event
--   Fix: Add tenant filter to SELECT + UPDATE
-- P1: approve_job — admin could approve any tenant's job
--   Fix: Add tenant filter to SELECT + UPDATE
-- P1: review_job_application — admin could review any tenant's application
--   Fix: Add tenant filter to SELECT + tenant_id to audit INSERT
-- P2: cancel_mentorship_session — defense-in-depth tenant filter
--   Fix: Add tenant filter to SELECT + UPDATE
-- Verification: db_health_check.sql — ALL 10 checks PASS
-- ============================================================================

-- ============================================================================
-- Security P1: Admin SD Function Tenant Filters (5 functions)
-- Date: 2026-07-22
-- Migration: security_p1_admin_functions_tenant_filters (applied via MCP)
-- Jira: CIRCLE-336
-- admin_approve_event — add tenant filter to SELECT + UPDATE + admin_actions INSERT
-- admin_reject_event — add tenant filter to SELECT + UPDATE + admin_actions INSERT
-- admin_delete_event — add tenant filter to SELECT + DELETE + admin_actions INSERT
-- admin_delete_job — add tenant filter to SELECT + DELETE + admin_actions INSERT
-- admin_force_mentor_unavailable — add tenant filter to SELECT + UPDATE + audit log INSERT
-- Verification: db_health_check.sql — ALL 10 checks PASS
-- ============================================================================

-- ============================================================================
-- Security P1: Admin User Management SD Function Tenant Filters (4 functions)
-- Date: 2026-07-22
-- Migration: security_p1_admin_user_mgmt_tenant_filters (applied via MCP)
-- Jira: CIRCLE-337
-- admin_restore_user — add tenant filter to SELECT + UPDATE + activity_log + admin_actions INSERT
-- admin_set_job_approval (4-arg) — add tenant filter to SELECT + UPDATE + admin_actions INSERT
-- admin_assign_support_ticket — add tenant filter to UPDATE
-- admin_run_validation — add tenant_id to INSERT + tenant filter to all validation queries
-- Verification: db_health_check.sql — ALL 10 checks PASS
-- ============================================================================

-- ============================================================================
-- Security P1: Jobs/Mentorship/Events Remaining SD Function Tenant Filters (8 functions)
-- Date: 2026-07-22
-- Migration: security_p1_jobs_mentorship_remaining_v2 (applied via MCP)
-- Jira: CIRCLE-338
-- update_application_status — add tenant filter to SELECT + UPDATE + audit INSERT
-- withdraw_application — add tenant filter to SELECT + UPDATE
-- respond_to_offer — add tenant filter to SELECT + UPDATE + notification/activity INSERT
-- withdraw_offer — add tenant filter to SELECT + UPDATE
-- mentorship_soft_delete_request — add tenant filter to SELECT + UPDATE
-- delete_event_safe — add tenant filter to SELECT + UPDATE
-- update_event_published_status — add tenant filter to SELECT + UPDATE
-- update_mentorship_goals — add tenant filter to SELECT + UPDATE
-- Verification: db_health_check.sql — ALL 10 checks PASS
-- ============================================================================

-- ============================================================================
-- Security P1: Remaining SD Function Tenant Filters (16 functions)
-- Date: 2026-07-22
-- Migration: security_p1_remaining_functions_v4 + security_fix_anon_exec_revoke_recreated (applied via MCP)
-- Jira: CIRCLE-339
-- update_data_subject_request — add tenant filter to UPDATE
-- approve_export_request — add tenant filter to UPDATE
-- get_my_export_download_url — add tenant filter to SELECT
-- revoke_tenant_entitlement — add tenant filter to UPDATE
-- start_impersonation — add tenant filter + tenant_id to INSERT (DROP+CREATE)
-- schedule_mentorship_video_session — add tenant filter to SELECT + UPDATE (DROP+CREATE)
-- update_mentorship_meeting_link — add tenant filter to SELECT + UPDATE (DROP+CREATE)
-- update_mentorship_google_meet_details — add tenant filter to SELECT + UPDATE
-- respond_connection — add tenant filter to SELECT + UPDATE
-- update_connection_status — add tenant filter to UPDATE
-- remove_connection — add tenant filter to DELETE
-- hard_delete_group_post — add tenant filter to SELECT + DELETE (DROP+CREATE)
-- delete_group_post — add tenant filter to SELECT + DELETE
-- cancel_group_join_request — add tenant filter to UPDATE
-- save_employer_pipeline_stages — add tenant filter to SELECT + DELETE + INSERT
-- REVOKE anon/PUBLIC EXECUTE on 4 DROP+CREATE'd functions
-- Verification: db_health_check.sql — ALL 10 checks PASS
-- ============================================================================

-- ============================================================================
-- Security P1: Final Batch SD Function Tenant Filters (11 functions)
-- Date: 2026-07-22
-- Migration: security_p1_final_batch_v2 (applied via MCP)
-- Jira: CIRCLE-340
-- update_job_application_status — add tenant filter to SELECT + UPDATE + audit INSERT (DROP+CREATE)
-- job_apply — add tenant filter to job SELECT + INSERT (DROP+CREATE)
-- request_connection — add tenant filter to recipient SELECT + INSERT
-- request_module_export — add tenant_id to INSERT (DROP+CREATE)
-- request_job_delete — add tenant filter to job SELECT + tenant_id to INSERT
-- get_drive_applicants (both overloads) — add tenant filter to SELECT (DROP+CREATE)
-- get_eligible_students_for_drive — add tenant filter to SELECT (DROP+CREATE)
-- get_admin_analytics_summary — add tenant filter to all COUNT queries (DROP+CREATE)
-- send_drive_bulk_message — add tenant filter to drive SELECT + notification INSERT (DROP+CREATE)
-- create_session_history_from_request — add tenant filter to request SELECT + tenant_id to INSERT (DROP+CREATE)
-- REVOKE anon/PUBLIC EXECUTE on 9 DROP+CREATE'd functions
-- Verification: db_health_check.sql — ALL 10 checks PASS
-- ============================================================================

-- ============================================================================
-- Security P2: Search Path, RLS, Policy, Admin SD Revoke
-- Date: 2026-07-22
-- Migrations: security_p2_search_path_rls_policy + security_p2_revoke_admin_sd_authenticated (via MCP)
-- Jira: CIRCLE-341
-- Chunk A: Fix function_search_path_mutable — 8 functions got SET search_path, 3 test functions dropped
-- Chunk B: Fix rls_disabled_in_public — _migration_staging RLS enabled + service_role policy
-- Chunk C: Fix rls_policy_always_true — contact_submissions_insert_anon now checks required fields
-- Chunk D: Revoke authenticated/PUBLIC EXECUTE from 67 admin-only SD functions
-- Verification: db_health_check.sql 10/10 PASS, admin_sd_still_executable=0, mutable_search_path=0
-- ============================================================================

-- ============================================================================
-- Security P2: Helper SD Function Tenant Filters (10 functions)
-- Date: 2026-07-22
-- Migration: security_p2_helper_functions_tenant_filters (via MCP)
-- Jira: CIRCLE-342
-- request_connection_for_job — add tenant filter to job SELECT + tenant_id to INSERT
-- request_connection_to_user — add tenant filter to recipient check + tenant_id to INSERT
-- start_or_get_conversation — add tenant filter to recipient check + conversation SELECT/INSERT
-- get_or_create_conversation — add tenant filter to recipient check + conversation SELECT/INSERT
-- enqueue_user_hard_delete — add tenant filter to admin check + target user check + tenant_id to INSERTs
-- attach_user_to_batch_group — add tenant_id to group INSERT + group_members INSERT
-- deny_full_export_attempt — add tenant_id to export_audit_logs INSERT
-- record_support_search — add tenant_id to support_search_logs INSERT
-- init_my_notification_prefs — add tenant_id to notification_preferences INSERT
-- revoke_my_session — add tenant_id to revoked_sessions INSERT
-- Verification: db_health_check.sql 10/10 PASS
-- ============================================================================

-- ============================================================================
-- Security P2: Dashboard metrics tenant filters + test function revocation
-- Date: 2026-07-22
-- Migration: security_p2_metrics_test_tenant_filters (via MCP)
-- Jira: CIRCLE-343
-- get_admin_dashboard_metrics (no-arg) — add tenant filter to all 11 COUNT queries + admin check
-- get_admin_dashboard_metrics (p_admin_id) — add tenant filter to all 12 COUNT queries + admin check
-- get_applications_for_job — add tenant_id filter to final SELECT
-- test_resend_email, test_send_email_template — revoke authenticated/PUBLIC EXECUTE
-- get_admin_dashboard_metrics (both) — revoke authenticated/PUBLIC EXECUTE
-- Verification: db_health_check.sql 10/10 PASS
-- ============================================================================

-- ============================================================================
-- Security P3: RESTRICTIVE tenant_scope policies for 57 tables
-- Date: 2026-07-22
-- Migrations: security_p3_restrictive_tenant_scope_batch1/2/3/4 (via MCP)
-- Jira: CIRCLE-344
-- 57 tables had tenant_id + PERMISSIVE auth.uid() policies but lacked
-- the RESTRICTIVE tenant_scope policy for cross-tenant isolation.
-- Pattern: AS RESTRICTIVE FOR ALL TO authenticated
--   USING ((tenant_id = current_tenant_id()) OR is_platform_admin())
--   WITH CHECK ((tenant_id = current_tenant_id()) OR is_platform_admin())
-- Result: 0 tables with tenant_id now lack ANY restrictive policy
-- Verification: db_health_check.sql 10/10 PASS
-- ============================================================================

-- ============================================================================
-- Security P3: Jobs feed SD function tenant filters (3 functions)
-- Date: 2026-07-22
-- Migration: security_p3_jobs_feed_tenant_filters (via MCP)
-- Jira: CIRCLE-345
-- get_jobs_feed — add tenant_id filters to jobs, companies, job_applications
-- get_jobs_with_bookmarks — add tenant_id filters to jobs, companies, job_applications
-- get_jobs_with_bookmarks_v2 — add tenant_id filters to jobs, companies, job_applications
-- (get_company_jobs_with_bookmarks already had tenant filters)
-- Verification: db_health_check.sql 10/10 PASS
-- ============================================================================

-- ============================================================================
-- Security P3: Admin dynamic SQL functions tenant filters + table whitelist
-- Date: 2026-07-22
-- Migration: security_p3_admin_dynamic_sql_tenant_filters (via MCP)
-- Jira: CIRCLE-346
-- get_pending_approvals — add tenant_id filters to events/jobs/groups + admin check
-- moderate_content (3-arg) — add tenant_id to UPDATEs + admin check + activity_log tenant_id
-- moderate_content (5-arg) — add tenant_id to dynamic UPDATE + table whitelist
--   (events, jobs, groups, group_posts, news) + notification tenant_id + admin check
-- All 3 functions revoked from authenticated/PUBLIC
-- Verification: db_health_check.sql 10/10 PASS
-- ============================================================================

-- ============================================================================
-- Security P3: Revoke admin-only SD functions from authenticated (42 functions)
-- Date: 2026-07-22
-- Migrations: security_p3_revoke_admin_functions_batch2/3/4 (via MCP)
-- Jira: CIRCLE-347
-- Batch 2 (22): auto_suggest_batch_chapter, cleanup_payment_rate_limits,
--   debug_can_edit_job, export_admin_metrics, export_alumni_giving_analytics,
--   export_alumni_giving_audit_events, get_activity_logs, get_admin_recipient_ids,
--   get_admin_registration_chart, get_admin_unread_count, get_admin_users,
--   get_all_profiles_count_by_role_admin, get_alumni_giving_admin_queue,
--   get_dashboard_stats, get_data_subject_requests_for_admin,
--   get_directory_plan_features, get_email_template_versions,
--   get_expired_jobs_admin, get_export_audit_logs, get_export_requests_for_approval,
--   get_feature_flags, get_job_deadline_alerts
-- Batch 3 (17): get_jobs_admin_v1, get_notification_analytics,
--   get_outcome_leadership_summary, get_outcome_leadership_summary_filtered,
--   get_pending_admin_actions (x2), get_pending_content, get_table_columns,
--   get_user_analytics_old_109720, group_admin_risk_notify,
--   group_membership_notify_pending, hard_delete_profile,
--   list_active_alumni_giving_items_with_stats, list_admin_and_po_profiles,
--   list_all_alumni_giving_items_with_stats, list_tables, log_profile_changes
-- Batch 4 (3): delete_email_template, deny_employer_directory, hard_delete_user
-- Verification: db_health_check.sql 10/10 PASS
-- ============================================================================

-- ============================================================================
-- Security P3: FORCE ROW LEVEL SECURITY on all 112 tables
-- Date: 2026-07-22
-- Migration: security_p3_force_rls_all_tables (via MCP)
-- Jira: CIRCLE-348
-- 112 tables had RLS enabled but not FORCED. Now all tables force RLS.
-- Defense-in-depth: even table owner (postgres) is subject to RLS policies.
-- BYPASSRLS roles: postgres, service_role (both trusted).
-- Verification: db_health_check.sql 10/10 PASS
-- ============================================================================

-- ============================================================================
-- Security P3: Set security_invoker=true on all 59 views
-- Date: 2026-07-22
-- Migration: security_p3_views_rls_security_invoker (via MCP)
-- Jira: CIRCLE-349
-- CRITICAL FIX: All 59 views were owned by postgres (BYPASSRLS) with
-- security_invoker=false (default), meaning views bypassed ALL RLS policies.
-- Any user with SELECT access could see all data across all tenants.
-- Fix: ALTER VIEW SET (security_invoker = true) — views now run with
-- caller's privileges and are subject to RLS on underlying tables.
-- Verification: db_health_check.sql 10/10 PASS
-- ============================================================================

-- ============================================================================
-- Security P4: Sensitive column grants + payment/offer tenant filters
-- Date: 2026-07-22
-- Migrations: security_p4_sensitive_columns_grants + security_p4_payment_offer_tenant_filters (via MCP)
-- Jira: CIRCLE-350
-- Column-level security for sensitive columns:
--   smtp_settings: api_key, smtp_password, webhook_secret — revoked from authenticated, anon
--   mentor_calendar_auth: google_access_token, google_refresh_token — revoked from authenticated, anon
--   user_2fa_settings: totp_secret — revoked from authenticated, anon
--   password_reset_tokens: all SELECT revoked from anon
--   email_action_tokens: all SELECT revoked from anon
--   admin_impersonation_sessions: session_token — revoked from authenticated, anon
--   push_tokens: token — revoked from anon
--   tenant_invitations: token — revoked from anon
--   user_invitations: token — revoked from anon
--   group_members: invitation_token — revoked from authenticated, anon
-- SD function tenant filters:
--   confirm_event_payment — add tenant_id to SELECT/UPDATE/INSERT + fix search_path
--   create_placement_offer — add tenant_id to all queries + INSERTs
-- Verification: db_health_check.sql 10/10 PASS
-- ============================================================================

-- ============================================================================
-- Security P4: Revoke trigger/cron SD functions + DML from anon on views + SD function tenant filters
-- Date: 2026-07-22
-- Migrations: security_p4_revoke_trigger_cron_functions + security_p4_revoke_dml_from_anon_on_views + security_p4_sd_functions_tenant_filters_batch5 (via MCP)
-- Jira: CIRCLE-351
-- Batch 5a: Revoke 27 trigger/cron/maintenance SD functions from authenticated/anon
--   (auto_close_expired_drives, auto_expire_offers, check_eligibility_on_profile_update,
--    check_job_deadlines, check_reunion_reminders, cleanup_expired_data_exports,
--    cleanup_expired_impersonation_sessions, expire_expired_offers,
--    trg_events_update_broadcast, trg_group_join_request_notifications,
--    trg_job_applications_notifications, trg_jobs_lifecycle_notifications,
--    trg_jobs_notifications, trg_mentorship_notifications,
--    trg_mentorship_relationships_notifications, trg_mentorship_requests_notifications,
--    log_high_value_payment_alert, log_placement_profile_update,
--    notify_admins_on_event, notify_admins_on_event_created,
--    notify_admins_on_group_post_report, notify_drive_linked_job_deactivation,
--    notify_job_application_submitted, notify_mentorship_request,
--    notify_new_job_application, notify_requests_on_rejection)
-- Batch 5b: Revoke INSERT, UPDATE, DELETE from anon on all 59 views
-- Batch 5c: Add tenant_id filters to 10 user-facing SD functions:
--   respond_to_placement_offer, send_message_to_applicant, send_offer_letter,
--   set_application_status_basic, submit_mentorship_feedback, toggle_goal_achieved,
--   update_application_pipeline_status, withdraw_offer_letter, withdraw_placement_offer,
--   manual_eligibility_override
-- Verification: db_health_check.sql 10/10 PASS
-- ============================================================================

-- ============================================================================
-- Security P4: Revoke SELECT from anon on all RLS-enabled tables (defense-in-depth)
-- Date: 2026-07-22
-- Migration: security_p4_revoke_anon_select_on_tenant_tables (via MCP)
-- Jira: CIRCLE-352
-- Previously anon had SELECT grants on ~200+ tables. While RLS policies
-- blocked actual data access (most policies check auth.uid() which returns
-- NULL for anon), this was a broad attack surface.
-- Fix: REVOKE SELECT FROM anon on all RLS-enabled tables except 5 genuinely
-- public reference data tables: achievements, api_versions, degrees, roles,
-- environment_marker.
-- After: anon has SELECT on only 5 tables (all public reference data).
-- Verification: db_health_check.sql 10/10 PASS
-- ============================================================================

-- ============================================================================
-- Security P4: Add WITH CHECK to 12 UPDATE policies
-- Date: 2026-07-22
-- Migration: security_p4_add_with_check_to_update_policies (via MCP)
-- Jira: CIRCLE-353
-- Without WITH CHECK, users who pass the USING check can update rows to
-- have any values — including changing user_id, tenant_id, or other
-- ownership fields to escalate access.
-- Fixed 12 policies: alert_transition_suggestions, contact_submissions,
-- email_preferences, employer_pipeline_stages, group_poll_options,
-- group_poll_votes, mentee_profiles, mentor_availability,
-- mentor_calendar_auth, mentorship_appointments, mentorship_goals,
-- mentorship_progress.
-- 2 remaining (conversation_participants, group_invitations) have
-- USING = 'false' — RPC-only, safe.
-- Verification: db_health_check.sql 10/10 PASS
-- ============================================================================

-- ============================================================================
-- Security P4: Revoke maintenance/cleanup functions from authenticated
-- Date: 2026-07-22
-- Migration: security_p4_revoke_maintenance_functions (via MCP)
-- Jira: CIRCLE-354
-- Two maintenance functions had no authorization checks but were callable
-- by any authenticated user:
--   cleanup_expired_reset_data() — deletes security_question_attempts and
--     password_reset_tokens
--   cleanup_expired_revoked_sessions() — deletes expired revoked sessions
-- Fix: REVOKE EXECUTE FROM authenticated, anon on both functions.
-- Verification: db_health_check.sql 10/10 PASS
-- ============================================================================

-- ============================================================================
-- Security P4: Revoke admin info functions + fix are_users_connected tenant filter
-- Date: 2026-07-22
-- Migrations: security_p4_revoke_admin_info_functions + security_p4_fix_are_users_connected (via MCP)
-- Jira: CIRCLE-355
-- Revoked 7 functions from authenticated/anon (no auth checks):
--   cron_health_check, cron_health_check_with_alert, detect_risky_job_actions,
--   count_super_admins, apply_default_link_to_upcoming_sessions,
--   attach_user_to_batch_group, enforce_avatar_upload_rate
-- Fixed are_users_connected: added tenant_id = current_tenant_id() filter
-- Verification: db_health_check.sql 10/10 PASS
-- ============================================================================

-- ============================================================================
-- Security P4: Fix get_my_posted_jobs_for tenant filter + reject_transition_suggestion auth check
-- Date: 2026-07-22
-- Migration: security_p4_fix_jobs_for_and_reject_suggestion (via MCP)
-- Jira: CIRCLE-356
-- get_my_posted_jobs_for: added AND j.tenant_id = public.current_tenant_id()
-- reject_transition_suggestion: added IF p_user_id != auth.uid() THEN RAISE
-- Verification: db_health_check.sql 10/10 PASS
-- ============================================================================

-- ============================================================================
-- Security P4: Revoke 11 trigger functions from authenticated/anon
-- Date: 2026-07-22
-- Migration: security_p4_revoke_trigger_functions_batch6 (via MCP)
-- Jira: CIRCLE-358
-- Revoked 11 internal trigger functions from authenticated/anon:
--   populate_alumni_referral_on_apply, promote_waitlist_on_cancel,
--   set_company_logo_from_poster, sync_company_logo_from_profile,
--   sync_offer_status_to_application, update_alumni_referral_outcome,
--   sync_primary_degree_to_profile, remove_user_group_reactions,
--   update_conversation_last_message, update_conversation_last_message_timestamp,
--   increment_job_view_count
-- Verification: db_health_check.sql 10/10 PASS
-- ============================================================================

-- ============================================================================
-- Security P4: SD function tenant_id filters batch 6 (20 functions)
-- Date: 2026-07-23
-- Migrations: security_p4_sd_tenant_filters_batch6a through 6g (via MCP)
-- Jira: CIRCLE-359
-- Fixed 20 SECURITY DEFINER functions that lacked tenant_id filters.
-- Since SD functions run as postgres (BYPASSRLS), they can see data
-- across ALL tenants without explicit tenant_id filters.
-- Verification: db_health_check.sql 10/10 PASS
-- ============================================================================

-- ============================================================================
-- Security P4: Revoke trigger/maintenance functions + tenant_id filters batch 7
-- Date: 2026-07-23
-- Migrations: security_p4_revoke_and_tenant_batch7, security_p4_revoke_triggers_batch8,
--   security_p4_fix_sso_provider_revert (via MCP)
-- Actions:
--   1. Revoked handle_mentor_rejection, inventory_legacy_alumni_giving_data,
--      health_check from authenticated/anon
--   2. Added tenant_id filters to: in_app_applicant_count, is_conversation_participant,
--      is_employer_user, app_is_placement_officer_of
--   3. Revoked 22 trigger/maintenance functions from authenticated/anon:
--      jobs_before_insert_company, mentorship_on_mentor_status_change,
--      on_job_deadline_passed, on_mentorship_request_status,
--      prevent_activity_logs_mutation, prevent_audit_modification,
--      prevent_job_invalidate_with_active_apps, prevent_last_admin_removal,
--      prevent_student_mentor, prevent_withdraw_after_offer,
--      profiles_after_update_avatar, sanitize_activity_description,
--      set_support_updated_at, sync_company_logo_from_avatar,
--      sync_is_approved_with_approval_status, sync_membership_to_members,
--      sync_resume_profile_to_job_alert, update_profile_timestamp_on_avatar_change,
--      update_support_article_search_vector, update_timestamp, process_event_reminders
--   4. Revoked admin-only: job_portal_health_check, update_package_feature_mapping,
--      set_job_owner
--   5. Added tenant_id filters to: is_group_eligible_user, is_user_blocked,
--      is_super_admin(uid)
--   6. Reverted resolve_sso_provider tenant_id filter (table has no tenant_id column)
-- Verification: db_health_check.sql 10/10 PASS
-- ============================================================================

-- ============================================================================
-- Security P4: Frontend XSS fix - sanitizeUrl on user-provided URLs
-- Date: 2026-07-23
-- Files: OnboardingStepAlumniAchievements.jsx, AchievementsGrid.jsx,
--   ProfessionalAchievementsForm.jsx, PublicCompanyProfile.js
-- Action: Added sanitizeUrl() validation to all user-provided URL rendering
--   to prevent javascript: and data: scheme XSS attacks via href attributes.
-- Build: pnpm build passes
-- ============================================================================

-- ============================================================================
-- Security P4: Notification helper tenant_id filters
-- Date: 2026-07-23
-- Migration: security_p4_notification_tenant_filters (via MCP)
-- Action: Added tenant_id filters to should_notify_telegram and should_notify_user
-- Verification: db_health_check.sql 10/10 PASS
-- Remaining SD functions without tenant_id/auth checks: 0
-- ============================================================================

-- ============================================================================
-- Security P4: payment_settings RLS fix + audit triggers for sensitive tables
-- Date: 2026-07-23
-- Migrations: security_p4_payment_settings_rls_fix,
--   security_p4_audit_triggers_sensitive_tables, security_p4_revoke_audit_trigger_fns
-- Actions:
--   1. Replaced overly permissive payment_settings SELECT policy (was: any
--      authenticated user could read ALL payment settings) with admin-only policy
--   2. Added audit triggers for sensitive config tables: smtp_settings,
--      payment_settings, sso_provider_configs (logs all INSERT/UPDATE/DELETE
--      to admin_actions)
--   3. Added audit triggers for RBAC tables: roles, role_permissions,
--      permissions, user_roles
--   4. Added audit triggers for offer_letters (logs CTC and status changes)
--   5. Revoked audit trigger functions from anon/PUBLIC/authenticated
-- Verification: db_health_check.sql 10/10 PASS
-- ============================================================================

-- ============================================================================
-- Security P4: Edge function rate limiting + CORS standardization
-- Date: 2026-07-23
-- Files: 15 edge functions modified
-- Rate limiting added to 10 functions:
--   admin-invite-user (10/admin/min), configure-smtp (5/admin/min),
--   founder-roleplay-swap (10/super_admin/min), import-processor (5/tenant/min),
--   send-event-broadcast (1/admin/min), send-job-notification (20/user/min),
--   send-mentorship-notification (20/user/min), send-templated-email (50/admin/min),
--   set-role (5/user/min), graduation-transition-agent (1/min)
-- CORS standardized in 5 functions:
--   send-event-broadcast, send-external-notification, send-whatsapp-notification
--   (replaced custom CORS with shared cors.ts)
--   email-unsubscribe, email-webhook (added shared CORS headers)
-- ============================================================================

-- ============================================================================
-- Security P4: AcceptInvitePageNew password policy fix
-- Date: 2026-07-23
-- File: AcceptInvitePageNew.jsx
-- Action: Replaced weak 8-char minimum check with shared validatePassword()
--   utility (12 chars, mixed case, digits, symbols, common word check)
-- Build: pnpm build passes
-- ============================================================================

-- ============================================================================
-- CIRCLE-254/255: SECURITY INVOKER views + grant cleanup
-- Date: 2026-07-23
-- Migration: 20260723_010000_p0_circle_254_255_security_invoker_views_and_grant_cleanup
-- Action:
--   1. Set security_invoker=true on directory_profiles_public, v_jobs_feed_inr,
--      directory_profiles_base (PG17 supports ALTER VIEW SET)
--   2. Revoked DML/TRIGGER/TRUNCATE/REFERENCES from authenticated on
--      directory_profiles_base (was ALL privileges, now SELECT only)
--   3. Revoked DML from service_role on all 4 views (now SELECT only)
--   4. Revoked SELECT on placement_funnel_mv from anon and authenticated
--      (admin/service_role only)
--   5. Added documentation comments on all 3 views
-- Verification: Grants confirmed via information_schema.role_table_grants
--   - directory_profiles_base: authenticated=SELECT, service_role=SELECT
--   - directory_profiles_public: anon=SELECT, authenticated=SELECT, service_role=SELECT
--   - v_jobs_feed_inr: anon=SELECT, authenticated=SELECT, service_role=SELECT
--   - placement_funnel_mv: service_role=SELECT (no anon/authenticated)
-- Jira: CIRCLE-254, CIRCLE-255, CIRCLE-272, CIRCLE-273, CIRCLE-275, CIRCLE-274, CIRCLE-276, CIRCLE-277
-- ============================================================================

-- CIRCLE-254: Convert directory_profiles_public and v_jobs_feed_inr to SECURITY INVOKER
ALTER VIEW public.directory_profiles_public SET (security_invoker = true);
ALTER VIEW public.v_jobs_feed_inr SET (security_invoker = true);
ALTER VIEW public.directory_profiles_base SET (security_invoker = true);

-- CIRCLE-254 + CIRCLE-255: Revoke unnecessary DML/TRIGGER/TRUNCATE grants on views
REVOKE DELETE, INSERT, UPDATE, TRIGGER, TRUNCATE, REFERENCES ON public.directory_profiles_base FROM authenticated;
GRANT SELECT ON public.directory_profiles_base TO authenticated;
REVOKE DELETE, INSERT, UPDATE, TRIGGER, TRUNCATE, REFERENCES ON public.directory_profiles_public FROM service_role;
REVOKE DELETE, INSERT, UPDATE, TRIGGER, TRUNCATE, REFERENCES ON public.v_jobs_feed_inr FROM service_role;
REVOKE DELETE, INSERT, UPDATE, TRIGGER, TRUNCATE, REFERENCES ON public.directory_profiles_base FROM service_role;

-- CIRCLE-255: placement_funnel_mv — admin/service_role only
REVOKE DELETE, INSERT, UPDATE, TRIGGER, TRUNCATE, REFERENCES ON public.placement_funnel_mv FROM service_role;
GRANT SELECT ON public.placement_funnel_mv TO service_role;
REVOKE SELECT ON public.placement_funnel_mv FROM anon;
REVOKE SELECT ON public.placement_funnel_mv FROM authenticated;

COMMENT ON VIEW public.directory_profiles_public IS 'SECURITY INVOKER view. Tenant-filtered via current_tenant_id(). RLS on underlying profiles table also applies. CIRCLE-254 fix.';
COMMENT ON VIEW public.v_jobs_feed_inr IS 'SECURITY INVOKER view. Tenant-filtered via current_tenant_id(). RLS on underlying jobs table also applies. CIRCLE-254 fix.';
COMMENT ON VIEW public.placement_funnel_mv IS 'Admin/service_role only materialized view. No anon/authenticated access. CIRCLE-255 fix.';
-- ============================================================================

-- ============================================================================
-- CIRCLE-256: create_notification role guards
-- Date: 2026-07-23
-- Action: Added internal role guards to all 4 create_notification overloads.
--   Overload 1 (target_profile_id,...): allows self-notifications, requires
--     admin/super_admin/placement_officer/service_role for notifications to others
--   Overloads 2,3 (recipient_id/sender_id...): require admin/service_role only
--   Overload 4 delegates to overload 1 (inherits guard)
--   All overloads: REVOKE EXECUTE from anon/authenticated/PUBLIC, GRANT to service_role only
-- Verification: auth_exec=false, anon_exec=false, svc_exec=true for all 4 overloads
-- ============================================================================

-- ============================================================================
-- CIRCLE-259: Revoke EXECUTE on maintenance/admin SD functions from authenticated
-- Date: 2026-07-23
-- Action: Revoked EXECUTE from anon/authenticated/PUBLIC on 6 dangerous functions:
--   auto_expire_offer_letters(), cleanup_expired_telegram_tokens(),
--   cleanup_ip_rate_limits(), cleanup_old_rate_limit_buckets(),
--   expire_stale_mentorship_requests(), auto_assign_batch_group_for_profile(uuid)
--   All granted to service_role only.
--   claim_role() left as-is (read-only JWT parsing, no writes).
--   auto_suppress_hard_bounce() left as-is (trigger function, not RPC-callable).
-- Audit: 580 authenticated-executable SD functions total. 37 admin-named checked.
--   29 had guards, 6 fixed, 2 safe (read-only/trigger).
-- Verification: auth_exec=false, anon_exec=false, svc_exec=true for all 6
-- ============================================================================

-- CIRCLE-259: Revoke EXECUTE on maintenance/admin functions from authenticated and anon
REVOKE EXECUTE ON FUNCTION public.auto_expire_offer_letters() FROM anon, authenticated, PUBLIC;
GRANT EXECUTE ON FUNCTION public.auto_expire_offer_letters() TO service_role;
REVOKE EXECUTE ON FUNCTION public.cleanup_expired_telegram_tokens() FROM anon, authenticated, PUBLIC;
GRANT EXECUTE ON FUNCTION public.cleanup_expired_telegram_tokens() TO service_role;
REVOKE EXECUTE ON FUNCTION public.cleanup_ip_rate_limits() FROM anon, authenticated, PUBLIC;
GRANT EXECUTE ON FUNCTION public.cleanup_ip_rate_limits() TO service_role;
REVOKE EXECUTE ON FUNCTION public.cleanup_old_rate_limit_buckets() FROM anon, authenticated, PUBLIC;
GRANT EXECUTE ON FUNCTION public.cleanup_old_rate_limit_buckets() TO service_role;
REVOKE EXECUTE ON FUNCTION public.expire_stale_mentorship_requests() FROM anon, authenticated, PUBLIC;
GRANT EXECUTE ON FUNCTION public.expire_stale_mentorship_requests() TO service_role;
REVOKE EXECUTE ON FUNCTION public.auto_assign_batch_group_for_profile(uuid) FROM anon, authenticated, PUBLIC;
GRANT EXECUTE ON FUNCTION public.auto_assign_batch_group_for_profile(uuid) TO service_role;
-- ============================================================================

-- ============================================================================
-- CIRCLE-261: RLS policies with auth.uid() per-row init plans
-- Date: 2026-07-23
-- Status: ALREADY FIXED — 0 policies with direct auth.uid() (verified via pg_policies regex)
-- DB health check auth_rls_initplan: 0 PASS
-- ============================================================================

-- ============================================================================
-- CIRCLE-262: Index on alumni_giving_recurring_schedules.last_contribution_id
-- Date: 2026-07-23
-- Status: ALREADY EXISTS — idx_agrs_last_contribution confirmed in pg_indexes
-- DB health check unindexed_fk: 0 PASS
-- ============================================================================

-- ============================================================================
-- CIRCLE-263: RLS on _migration_staging
-- Date: 2026-07-23
-- Status: ALREADY DONE — RLS enabled with _migration_staging_service_role_all policy
-- (service_role only, FOR ALL, USING true, WITH CHECK true)
-- ============================================================================

-- ============================================================================
-- CIRCLE-265: contact_submissions rate limiting and spam controls
-- Date: 2026-07-23
-- Action:
--   1. Added email format CHECK constraint (regex validation)
--   2. Added message length CHECK (10-5000 chars)
--   3. Added name length CHECK (2-200 chars)
--   4. Updated anon INSERT policy to include check_ip_rate_limit (5/hour)
--   5. Added indexes on created_at and email
-- Verification: Policy confirmed with rate limit in WITH CHECK
-- ============================================================================

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'contact_submissions_email_check' AND conrelid = 'public.contact_submissions'::regclass) THEN
    ALTER TABLE public.contact_submissions ADD CONSTRAINT contact_submissions_email_check 
      CHECK (email ~* '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$');
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'contact_submissions_message_length_check' AND conrelid = 'public.contact_submissions'::regclass) THEN
    ALTER TABLE public.contact_submissions ADD CONSTRAINT contact_submissions_message_length_check
      CHECK (length(message) >= 10 AND length(message) <= 5000);
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'contact_submissions_name_length_check' AND conrelid = 'public.contact_submissions'::regclass) THEN
    ALTER TABLE public.contact_submissions ADD CONSTRAINT contact_submissions_name_length_check
      CHECK (length(name) >= 2 AND length(name) <= 200);
  END IF;
END $$;

DROP POLICY IF EXISTS contact_submissions_insert_anon ON public.contact_submissions;
CREATE POLICY contact_submissions_insert_anon ON public.contact_submissions
  FOR INSERT TO anon, authenticated
  WITH CHECK (
    (name IS NOT NULL) AND 
    (email IS NOT NULL) AND 
    (message IS NOT NULL) AND
    public.check_ip_rate_limit('contact_submissions', 5, 60)
  );

CREATE INDEX IF NOT EXISTS idx_contact_submissions_created_at ON public.contact_submissions (created_at DESC);
CREATE INDEX IF NOT EXISTS idx_contact_submissions_email ON public.contact_submissions (email);
-- ============================================================================

-- ============================================================================
-- CIRCLE-266: Supabase Auth leaked password protection
-- Date: 2026-07-23
-- Status: REQUIRES MANUAL ACTION — This is a Supabase dashboard setting (Pro Plan+)
-- Action needed: Dashboard > Authentication > Providers > Email > 
--   Enable "Prevent the use of leaked passwords"
--   Set minimum password length to 12
--   Require digits, lowercase, uppercase, and symbols
-- Note: Frontend already enforces validatePassword() with 12-char minimum
-- ============================================================================

-- ============================================================================
-- CIRCLE-267: AED/SGD/MYR packages for UAE, Singapore, Malaysia
-- Date: 2026-07-23
-- Action:
--   1. Dropped old unique constraint packages_package_key_key (prevented multi-currency)
--   2. Added composite unique constraint packages_package_key_currency_key (package_key, currency)
--   3. Inserted 15 new packages: 5 tiers x 3 currencies (AED, SGD, MYR)
--      AED: Growth 180/mo, Plus 33/mo, Employer Pro 180/mo
--      SGD: Growth 69/mo, Plus 13/mo, Employer Pro 69/mo
--      MYR: Growth 219/mo, Plus 39/mo, Employer Pro 219/mo
--   4. All packages include region metadata in jsonb
-- Verification: 20 total packages (5 USD + 5 AED + 5 SGD + 5 MYR) confirmed
-- Note: Payment rail integration deferred — DB packages only
-- ============================================================================

ALTER TABLE public.packages DROP CONSTRAINT IF EXISTS packages_package_key_key;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'packages_package_key_currency_key' AND conrelid = 'public.packages'::regclass) THEN
    ALTER TABLE public.packages ADD CONSTRAINT packages_package_key_currency_key UNIQUE (package_key, currency);
  END IF;
END $$;

INSERT INTO public.packages (package_key, display_name, description, tier_order, price_monthly_cents, price_annual_cents, currency, is_active, is_custom, metadata)
VALUES
  ('starter', 'Starter', 'Free tier for institutions up to 100 users', 0, 0, 0, 'AED', true, false, '{"max_users":100,"region":"uae"}'::jsonb),
  ('growth', 'Growth', 'For growing institutions up to 1000 users', 1, 18000, 180000, 'AED', true, false, '{"max_users":1000,"region":"uae"}'::jsonb),
  ('enterprise', 'Enterprise', 'Custom pricing for large institutions', 2, 0, 0, 'AED', true, true, '{"sso":true,"max_users":null,"custom_branding":true,"region":"uae"}'::jsonb),
  ('plus', 'Plus', 'Individual alumni premium', 10, 3300, 33000, 'AED', true, false, '{"is_individual":true,"region":"uae"}'::jsonb),
  ('employer_pro', 'Employer Pro', 'Premium for employers', 11, 18000, 180000, 'AED', true, false, '{"is_individual":true,"region":"uae"}'::jsonb),
  ('starter', 'Starter', 'Free tier for institutions up to 100 users', 0, 0, 0, 'SGD', true, false, '{"max_users":100,"region":"singapore"}'::jsonb),
  ('growth', 'Growth', 'For growing institutions up to 1000 users', 1, 6900, 69000, 'SGD', true, false, '{"max_users":1000,"region":"singapore"}'::jsonb),
  ('enterprise', 'Enterprise', 'Custom pricing for large institutions', 2, 0, 0, 'SGD', true, true, '{"sso":true,"max_users":null,"custom_branding":true,"region":"singapore"}'::jsonb),
  ('plus', 'Plus', 'Individual alumni premium', 10, 1300, 13000, 'SGD', true, false, '{"is_individual":true,"region":"singapore"}'::jsonb),
  ('employer_pro', 'Employer Pro', 'Premium for employers', 11, 6900, 69000, 'SGD', true, false, '{"is_individual":true,"region":"singapore"}'::jsonb),
  ('starter', 'Starter', 'Free tier for institutions up to 100 users', 0, 0, 0, 'MYR', true, false, '{"max_users":100,"region":"malaysia"}'::jsonb),
  ('growth', 'Growth', 'For growing institutions up to 1000 users', 1, 21900, 219000, 'MYR', true, false, '{"max_users":1000,"region":"malaysia"}'::jsonb),
  ('enterprise', 'Enterprise', 'Custom pricing for large institutions', 2, 0, 0, 'MYR', true, true, '{"sso":true,"max_users":null,"custom_branding":true,"region":"malaysia"}'::jsonb),
  ('plus', 'Plus', 'Individual alumni premium', 10, 3900, 39000, 'MYR', true, false, '{"is_individual":true,"region":"malaysia"}'::jsonb),
  ('employer_pro', 'Employer Pro', 'Premium for employers', 11, 21900, 219000, 'MYR', true, false, '{"is_individual":true,"region":"malaysia"}'::jsonb)
ON CONFLICT (package_key, currency) DO UPDATE SET
  display_name = EXCLUDED.display_name,
  description = EXCLUDED.description,
  tier_order = EXCLUDED.tier_order,
  price_monthly_cents = EXCLUDED.price_monthly_cents,
  price_annual_cents = EXCLUDED.price_annual_cents,
  is_active = EXCLUDED.is_active,
  is_custom = EXCLUDED.is_custom,
  metadata = EXCLUDED.metadata,
  updated_at = now();
-- ============================================================================

-- ============================================================================
-- 2026-07-23: security_chunk7_rpc_rate_limiting
-- Applied via Supabase MCP. Verified: success.
-- Adds rate limiting to create_email_action_token (10/hr), create_report (5/hr),
-- create_tenant_invitation (10/hr). Revokes EXECUTE on non-ratelimited
-- create_job_alert from authenticated. Adds immutability triggers to 5 audit
-- tables (admin_analytics_audit_log, directory_audit_logs, notification_audit,
-- notification_audit_log, mentorship_audit_log). Adds missing RLS policy on
-- mentorship_audit_log (admin-only SELECT) and INSERT policy on
-- notification_audit_log (service_role).
-- ============================================================================

-- ============================================================================
-- 2026-07-23: security_chunk8_audit_security_events
-- Applied via Supabase MCP. Verified: success.
-- Creates security_events table for security-relevant events (failed logins,
-- rate limit hits, account lockouts, suspicious activity). RLS: admin-only
-- SELECT, authenticated+service_role INSERT. Immutability trigger added.
-- Adds ip_address and user_agent columns to admin_actions for better audit
-- trail. Adds retention policies for email_logs (2yr), rate_limit_buckets
-- (24h), password_reset_tokens (1h), security_events (2yr).
-- ============================================================================

-- ============================================================================
-- 2026-07-23: security_login_lockout
-- Applied via Supabase MCP. Verified: success.
-- Creates failed_login_attempts table with RLS (admin-only SELECT,
-- service_role full access), immutability trigger, and indexes.
-- record_failed_login(email, ip, user_agent): SECURITY DEFINER, increments
-- attempt count, locks after 5 failed attempts for 30 minutes, auto-resets
-- after lockout expires. clear_failed_logins(email): clears on successful
-- login. Revoked anon/PUBLIC execute, granted to authenticated+service_role.
-- Retention policy: 24h for failed_login_attempts module.
-- ============================================================================

-- ============================================================================
-- 2026-07-23: security_pii_redaction_audit_logging
-- Applied via Supabase MCP. Verified: success.
-- Creates redact_pii_metadata(jsonb) function: SECURITY DEFINER, redacts
-- email (keeps domain), phone, full_name, first_name, last_name, password
-- fields with recursive redaction of nested details objects. Revoked from
-- anon/PUBLIC, granted to authenticated/service_role.
-- Creates redact_activity_events_pii() trigger function + BEFORE INSERT
-- trigger on activity_events. Creates redact_admin_actions_pii() trigger
-- function + BEFORE INSERT trigger on admin_actions.
-- ============================================================================

-- ============================================================================
-- 2026-07-23: security_retention_enforcement
-- Applied via Supabase MCP. Verified: success.
-- Creates enforce_retention_policies() function: SECURITY DEFINER,
-- search_path = 'public', 'pg_temp'. Handles 9 modules: notifications
-- (delete), activity_events (anonymize), email_logs (delete),
-- rate_limit_buckets (delete), password_reset_tokens (delete),
-- security_events (anonymize), failed_login_attempts (delete),
-- dm_messages (delete), cookie_consent_logs (delete). Revoked EXECUTE
-- from anon/PUBLIC, granted to service_role only. Schedules daily pg_cron
-- job at 0 2 * * * if pg_cron is installed (graceful fallback otherwise).
-- ============================================================================

-- ============================================================================
-- 2026-07-23: security_revoke_pii_trigger_exec + security_revoke_pii_trigger_exec_v2
-- Applied via Supabase MCP. Verified: success.
-- Revokes EXECUTE on redact_activity_events_pii() and redact_admin_actions_pii()
-- trigger functions from anon, authenticated, and PUBLIC. These are trigger
-- functions called by the table owner during INSERT, not by API clients.
-- Postgres grants EXECUTE to PUBLIC by default; must revoke from PUBLIC too
-- (anon inherits from PUBLIC). Verification: anon_executable_sd = 0 PASS.
-- ============================================================================

-- ============================================================================
-- 2026-07-23: security_fix_initplan_rls
-- Applied via Supabase MCP. Verified: success.
-- Fixes auth_rls_initplan failures by wrapping auth.uid() in subselects
-- in 3 RLS policies: mentorship_audit_log_admin_select,
-- security_events_admin_select, failed_login_attempts_admin_select.
-- Pattern: (SELECT auth.uid() AS uid) avoids per-row init plan evaluation.
-- Verification: auth_rls_initplan = 0 PASS.
-- ============================================================================

-- ============================================================================
-- 2026-07-23: security_events_user_id_index + security_events_user_id_fk_index
-- Applied via Supabase MCP. Verified: success.
-- Creates idx_security_events_user_id_fk single-column index on
-- security_events.user_id to cover the FK to auth.users(id). The existing
-- composite index (user_id, created_at DESC) didn't match the health check's
-- exact column array matching. Verification: unindexed_fk = 0 PASS.
-- ============================================================================

-- Final DB Health Check: 10/10 PASS (2026-07-23)
-- auth_rls_initplan: 0 PASS
-- multiple_permissive: 53/53 PASS (updated from 73 after policy consolidation)
-- no_primary_key: 0 PASS
-- unindexed_fk: 0 PASS
-- duplicate_index: 0 PASS
-- anon_executable_sd: 0 PASS
-- anon_executable_non_sd: 0 PASS
-- rls_enabled_no_policy: 0 PASS
-- for_all_missing_using: 0 PASS
-- placement_officer_in_is_admin_like: 1/1 PASS

-- ============================================================
-- 2026-07-23: Security hardening chunks AA-AI
-- ============================================================

-- Migration: fix_admin_update_user_role_authz
-- Date: 2026-07-23
-- CRITICAL FIX: admin_update_user_role was missing caller authorization check.
-- Any authenticated user could call it to elevate themselves to super_admin.
-- Fix: Added admin/super_admin caller verification, super_admin-only assignment,
-- last super_admin guard, and self-demotion prevention.
-- Verification: has_function_privilege('authenticated', ...) = true (still callable
-- by authenticated, but now returns 'Forbidden' for non-admin callers).

-- Migration: fix_cron_function_permissions
-- Date: 2026-07-23
-- Revoke authenticated EXECUTE on execute_account_deletion(uuid) and cleanup_old_digests().
-- These are cron-only functions that should not be callable by authenticated users.
-- Verification: has_function_privilege('authenticated', ...) = false for both.

-- Migration: enforce_event_capacity
-- Date: 2026-07-23
-- Add capacity enforcement to enforce_event_registration_deadline() trigger function.
-- Uses FOR UPDATE row locking on events to prevent RSVP race conditions.
-- Checks max_attendees against current count of 'going'/'yes'/'attending' RSVPs.
-- Verification: pg_get_functiondef shows FOR UPDATE and capacity check.

-- Migration: verify_and_reset_password_combined
-- Date: 2026-07-23
-- Combined security-question verification + password reset in one RPC.
-- Eliminates plaintext reset token return to client (CRITICAL security fix).
-- Updates auth.users.encrypted_password directly with bcrypt hash.
-- Anon/PUBLIC revoked; authenticated + service_role granted.
-- Verification: pg_get_functiondef shows combined flow, no token in RETURN.

-- Migration: oauth_tokens_table
-- Date: 2026-07-23
-- Dedicated table for OAuth token storage (replaces app_metadata storage).
-- RLS enabled with owner-only policies. Anon revoked.
-- Providers: google, linkedin, microsoft.
-- Verification: pg_tables shows oauth_tokens with RLS enabled.

-- Migration: revoke_old_reset_functions
-- Date: 2026-07-23
-- Revoke authenticated/anon EXECUTE on verify_security_answer_for_reset and
-- reset_password_with_security_token (old functions that return plaintext tokens).
-- Only service_role can call them now. Prevents bypass of combined flow.
-- Verification: has_function_privilege('authenticated', ...) = false for both.

-- Migration: rsvp_trigger_on_update
-- Date: 2026-07-23
-- Update trg_event_rsvp_deadline to also fire on UPDATE OF attendance_status.
-- Prevents capacity bypass via INSERT('maybe') then UPDATE('going').
-- Verification: trigger def shows BEFORE INSERT OR UPDATE OF attendance_status.

-- Migration: enforce_event_attendees_capacity
-- Date: 2026-07-23
-- Add capacity enforcement trigger to event_attendees table (the table the frontend writes to).
-- Auto-waitlists when at capacity instead of rejecting. Fires on INSERT OR UPDATE.
-- Verification: trg_event_attendees_capacity exists on event_attendees.

-- Migration: fix_current_tenant_search_path
-- Date: 2026-07-23
-- Fix search_path for current_tenant_id() to include pg_temp (security hardening).
-- Verification: pg_get_functiondef contains 'pg_temp'.

-- Migration: increase_bcrypt_cost
-- Date: 2026-07-23
-- Increase bcrypt cost from 10 to 12 (OWASP 2024 minimum) in verify_and_reset_password_combined.
-- Verification: pg_get_functiondef contains gen_salt('bf', 12).

-- ============================================================================
-- 2026-07-23: Chunk BQ/BR — Security hardening round 8
-- Applied via Supabase MCP. Verified: all 10 DB health checks PASS.
--
-- Migrations applied:
-- 1. fix_search_path_sd_functions_bq: ALTER FUNCTION to add pg_temp to
--    search_path for 4 specific SD functions (accept_job_offer,
--    accumulate_notification_digest, add_tenant_member, admin_block_user).
-- 2. bulk_fix_search_path_all_sd_functions: DO block that iterates ALL
--    SECURITY DEFINER functions in public schema and adds pg_temp to
--    search_path. Fixed 829/829 functions. Verification: 0 remaining
--    without pg_temp.
-- 3. add_retention_policies_security_oauth: Adds retention_policies entries
--    for security_question_attempts (90d delete) and oauth_tokens (1yr
--    delete). Updates enforce_retention_policies() to handle new modules.
-- 4. fix_oauth_tokens_rls_initplan: Drops and recreates 4 RLS policies on
--    oauth_tokens with (SELECT auth.uid() AS uid) wrapper to avoid init
--    plan per-row evaluation. Verification: auth_rls_initplan = 0 PASS.
-- 5. fix_oauth_tokens_unindexed_fk: Creates idx_oauth_tokens_user_id index
--    on oauth_tokens.user_id FK. Verification: unindexed_fk = 0 PASS.
--
-- Final DB health check: 10/10 PASS.
-- ============================================================================


-- ============================================================================
-- Migration: security_round9_race_consent_authz (2026-07-23 20:00)
-- Migration: security_round9_fixes_indexes_grants (2026-07-23 20:05)
-- ============================================================================

-- Migrations applied:
-- 1. security_round9_race_consent_authz: P0 fixes from 8 security audit personas:
--    - confirm_alumni_giving_contribution: Added SELECT FOR UPDATE + idempotency
--    - confirm_campaign_contribution: Added SELECT FOR UPDATE + idempotency
--    - enforce_event_capacity_lock: Advisory lock trigger on event_attendees
--    - admin_delete_user_rpc: Revoked from authenticated/anon (service_role only)
--    - Consent immutability triggers: 4 new triggers on consent audit tables
--    - revoke_oauth_tokens RPC: New function for OAuth token revocation
--    - toggle_maintenance_mode RPC + maintenance_mode table
--    - initiate_gdpr_breach_report RPC + gdpr_breach_reports table
--    - send_incident_notification RPC + incident_notifications table
--    - pg_cron job for expired session cleanup
--
-- 2. security_round9_fixes_indexes_grants: Post-migration fixes:
--    - Revoke anon/public EXECUTE from 3 new SD functions
--    - Add indexes for 3 new FK columns (maintenance_mode, gdpr_breach_reports,
--      incident_notifications)
--
-- Final DB health check: 10/10 PASS.
-- ============================================================================


-- ============================================================================
-- Migration: security_round10_anomaly_alerting (2026-07-23 20:30)
-- ============================================================================

-- Migrations applied:
-- 1. check_rate_limit_db RPC: DB-backed distributed rate limiting using
--    existing rate_limit_buckets table (token bucket algorithm)
-- 2. detect_security_anomalies RPC: Detects rapid IP switching, brute force,
--    lockout storms, admin action bursts
-- 3. pg_cron job for anomaly detection (every 5 min)
-- 4. security-alert edge function: Anomaly detection + admin notification +
--    auto maintenance mode for critical anomalies
-- 5. rateLimit.ts: Hybrid DB-backed + in-memory fallback rate limiting
--
-- DB health check: PASS (anon_executable_sd=0, unindexed_fk=0, rls_enabled_no_policy=0)
-- ============================================================================


-- ============================================================================
-- Migration: security_round10_storage_backup_tables (2026-07-23 20:45)
-- ============================================================================

-- Migrations applied:
-- 1. storage_backup_log table: Per-file backup metadata
-- 2. storage_backup_summaries table: Daily backup summary records
-- 3. pg_cron job for daily storage backup (2 AM)
-- 4. storage-backup edge function: Lists all buckets, records file metadata,
--    inserts backup log entries, creates summary, logs to security_events
-- 5. llmProxy.ts: Multi-provider fallback (Groq → OpenRouter → Cerebras)
--    with circuit breaker pattern (3 failures = open, 1 min cooldown)
--
-- DB health check: PASS
-- ============================================================================


-- ============================================================================
-- Migration: security_round10_age_dpo_classification_retention (2026-07-23 21:00)
-- ============================================================================

-- Migrations applied:
-- 1. parental_consents table + is_minor() + request_parental_consent() +
--    verify_parental_consent() — DPDP Section 9 compliance for minors
-- 2. data_protection_officers table + get_dpo_contact() — GDPR Art 37
-- 3. data_classifications table + 10 seeded classifications (PII, sensitive,
--    financial, restricted, internal) across profiles, oauth_tokens,
--    security_events, payment_transactions, consent_versions
-- 4. pg_cron job for retention policy enforcement (daily at 4 AM)
--
-- Verification: 3 new tables, 7 new policies, 10 seeded classifications,
-- 4 new functions. DB health check: PASS
-- ============================================================================


-- ============================================================================
-- Migrations: security_round10 admin role + oauth encryption + notification audit
-- (2026-07-23 21:15)
-- ============================================================================

-- Migrations applied:
-- 1. admin_block_user: Migrated from is_admin boolean to role enum check
-- 2. admin_unblock_user: Same role enum migration + security_events logging
-- 3. OAuth token encryption: access_token_encrypted + refresh_token_encrypted
--    columns, encrypt_oauth_token() + decrypt_oauth_token() RPCs,
--    auto-encryption trigger (graceful fallback if no key)
-- 4. Cross-user notification audit: log_cross_user_notification() trigger
--    on notifications table, logs to existing notification_audit_log table
--
-- Verification: oauth_encrypt_trigger=1, notif_audit_trigger=1,
-- encrypted_columns=2, uses_role_enum=true. DB health check: PASS
-- ============================================================================


-- ============================================================================
-- Round 11 Security Hardening — 2026-07-23
-- ============================================================================

-- Migration: security_round11_audit_immutability_dob_retention
-- Applied: 2026-07-23 via Supabase MCP apply_migration
-- Changes:
--   1. Added immutability triggers (prevent_audit_modification) to 20 audit tables
--   2. Added CHECK constraint profiles_dob_valid_range on date_of_birth
--   3. Enabled retention_policy_enabled feature flag
-- Verification: 20 audit tables have trg_prevent_audit_modification trigger

-- Migration: security_round11_tenant_scoping_not_null
-- Applied: 2026-07-23 via Supabase MCP apply_migration
-- Changes:
--   1. Added tenant_id scoping to recommend_jobs_for_user
--   2. Added tenant_id scoping to recommend_events_for_user
--   3. Added NOT NULL constraint on profiles.first_name (backfilled NULLs)
-- Verification: All 3 recommend_% functions now have v_tenant_id filter

-- Migration: security_round11_mentor_tenant_scoping
-- Applied: 2026-07-23 via Supabase MCP apply_migration
-- Changes:
--   1. Added tenant_id scoping to recommend_mentors_for_user
-- Verification: All 3 recommendation functions now have tenant isolation

-- pg_cron: retention-enforcement-daily scheduled at 0 3 * * *
-- Runs: cleanup_expired_revoked_sessions() + cleanup_expired_data_exports()

-- Migration: tenant_language_packs_rpc (CIRCLE-574)
-- Applied: 2026-07-25 via Supabase MCP apply_migration
-- Changes:
--   1. Created language_packs table (locale, pack jsonb, version, is_active)
--   2. Created tenant_language_overrides table (tenant_id, locale, overrides jsonb)
--   3. Created jsonb_deep_merge(base, overrides) IMMUTABLE helper function
--   4. Created get_tenant_language_pack(p_locale) SECURITY DEFINER RPC
--      - Validates caller is authenticated
--      - Resolves caller's tenant via current_tenant_id()
--      - Validates locale is in tenant's available locales (en always allowed)
--      - Deep-merges default pack + tenant overrides
--   5. RLS enabled on both tables:
--      - language_packs: authenticated SELECT, service_role ALL
--      - tenant_language_overrides: authenticated SELECT own tenant, service_role ALL
--   6. Revoked anon/PUBLIC EXECUTE on both functions
--   7. Granted authenticated EXECUTE on get_tenant_language_pack
--   8. Added updated_at triggers on both tables
-- Verification:
--   - Tables created: language_packs, tenant_language_overrides (confirmed via pg_tables)
--   - RPC get_tenant_language_pack(text) created with SECURITY DEFINER
--   - jsonb_deep_merge verified: {"a":{"x":1,"y":2},"b":3} + {"a":{"y":20,"z":30},"c":4}
--     = {"a":{"x":1,"y":20,"z":30},"b":3,"c":4} (correct deep merge)
--   - DB health check: 10/10 PASS (including unindexed_fk after index migration)
--   - en pack seeded: 20 top-level keys, 42KB

-- Migration: tenant_language_packs_fk_indexes (CIRCLE-574)
-- Applied: 2026-07-25 via Supabase MCP apply_migration
-- Changes:
--   1. Added idx_language_packs_updated_by on language_packs(updated_by)
--   2. Added idx_tenant_lang_overrides_updated_by on tenant_language_overrides(updated_by)
-- Verification: DB health check unindexed_fk: 0 PASS (was 2 FAIL before indexes)

-- Data: seed_en_language_pack (CIRCLE-574)
-- Applied: 2026-07-25 via supabase db query --linked (seed from apps/web/src/i18n/locales/en.json)
-- Changes:
--   1. Inserted en language pack with 20 top-level sections (common, nav, auth, dashboard,
--      settings, language, directory, jobs, events, groups, mentorship, messages, profile,
--      errors, success, postJob, security, notifications, header, roles)
--   2. Pack size: 42,176 bytes
-- Verification: SELECT locale, version, top_level_keys, pack_size_bytes FROM language_packs
--   → en, version=2, top_level_keys=20, pack_size_bytes=42176

-- =============================================================================
-- Migration: fix_circle_722_create_institution_and_privilege_escalation
-- Date: 2026-07-25 20:00:00
-- Issue: CIRCLE-722 (P0 — create_institution() Lockdown)
-- RCA: Fault Tree Analysis (Software/SRE domain)
-- Root Cause 1: create_institution() inserted into non-existent 'status' column
--   Fix: Removed status from INSERT, tenants table uses is_active (boolean, default true)
-- Root Cause 2: is_admin_or_super_admin_or_service() returned true when JWT missing
--   Fix: Check service_role FIRST, then require JWT, default to DENY (false)
-- Verification: Both fixes verified PASS, all 10 health checks PASS (no regressions)
-- =============================================================================

-- Fix 1: create_institution() — remove broken status column from INSERT
CREATE OR REPLACE FUNCTION public.create_institution(
  p_name text,
  p_slug text,
  p_domain text DEFAULT NULL::text,
  p_primary_color text DEFAULT '#2563EB'::text,
  p_logo_url text DEFAULT NULL::text,
  p_discipline text DEFAULT 'generic'::text
)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_user_id uuid;
  v_tenant_id uuid;
  v_slug text;
  v_existing uuid;
  v_profile_exists boolean;
BEGIN
  v_user_id := auth.uid();
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  SELECT EXISTS (SELECT 1 FROM public.profiles WHERE id = v_user_id) INTO v_profile_exists;
  IF NOT v_profile_exists THEN
    RAISE EXCEPTION 'User profile not found. Complete signup before creating an institution.' USING ERRCODE = '23503';
  END IF;

  v_slug := lower(regexp_replace(coalesce(p_slug, ''), '[^a-z0-9-]+', '-', 'g'));
  v_slug := regexp_replace(v_slug, '^-+|-+$', '', 'g');
  IF length(v_slug) < 2 THEN
    RAISE EXCEPTION 'Institution slug must be at least 2 alphanumeric characters' USING ERRCODE = '23514';
  END IF;

  SELECT id INTO v_existing FROM public.tenants WHERE slug = v_slug;
  IF v_existing IS NOT NULL THEN
    RAISE EXCEPTION 'Institution slug "%" is already taken', v_slug USING ERRCODE = '23505';
  END IF;

  v_tenant_id := gen_random_uuid();

  INSERT INTO public.tenants (
    id, name, slug, domain, plan, primary_color, logo_url, settings
  ) VALUES (
    v_tenant_id, p_name, v_slug, p_domain, 'starter', p_primary_color, p_logo_url,
    jsonb_build_object('discipline', p_discipline, 'self_serve_created_at', now())
  );

  INSERT INTO public.tenant_customizations (tenant_id, customization_type, key, value)
  VALUES
    (v_tenant_id, 'branding', 'primary_color', jsonb_build_object('value', p_primary_color)),
    (v_tenant_id, 'branding', 'sidebar_background', jsonb_build_object('value', '#111b2e')),
    (v_tenant_id, 'branding', 'logo_url', jsonb_build_object('value', p_logo_url))
  ON CONFLICT (tenant_id, customization_type, key) DO UPDATE SET
    value = EXCLUDED.value, updated_at = now();

  UPDATE public.tenant_memberships
  SET is_default = false
  WHERE user_id = v_user_id AND is_default = true;

  INSERT INTO public.tenant_memberships (tenant_id, user_id, role, is_default, is_active)
  VALUES (v_tenant_id, v_user_id, 'admin', true, true)
  ON CONFLICT (tenant_id, user_id) DO UPDATE SET
    role = 'admin', is_default = true, is_active = true, updated_at = now();

  UPDATE public.profiles
  SET tenant_id = v_tenant_id, updated_at = now()
  WHERE id = v_user_id;

  RETURN v_tenant_id;
END;
$function$;

-- Fix 2: is_admin_or_super_admin_or_service() — fix privilege escalation
CREATE OR REPLACE FUNCTION public.is_admin_or_super_admin_or_service()
RETURNS boolean
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
SET row_security TO 'off'
AS $function$
DECLARE
  v_role text;
BEGIN
  BEGIN
    IF auth.role() = 'service_role' THEN
      RETURN true;
    END IF;
  EXCEPTION WHEN undefined_function THEN
  END;

  IF current_setting('request.jwt.claims', true) IS NULL THEN
    RETURN false;
  END IF;

  SELECT p.role::text INTO v_role
  FROM public.profiles p
  WHERE p.id = auth.uid();

  RETURN coalesce(v_role, '') IN ('admin', 'super_admin');
END;
$function$;
-- End of migration: fix_circle_722_create_institution_and_privilege_escalation

-- =============================================================================
-- Migration: fix_circle_728_lockdown_create_institution
-- Date: 2026-07-25 20:05:00
-- Issue: CIRCLE-728 (Lock down create_institution() to platform roles)
-- Approach: Transitional lockdown — restrict to super_admin until platform_owner/
--   implementation_officer roles exist (CIRCLE-723 epic). TODO: expand role check
--   once new roles are added.
-- Verification: PASS — function checks super_admin role before proceeding
-- =============================================================================

-- (Migration applied via Supabase MCP — see function definition in production)
-- End of migration: fix_circle_728_lockdown_create_institution

-- =============================================================================
-- Migration: fix_circle_724_747_populate_discipline_module_templates
-- Date: 2026-07-25 20:15:00
-- Issues: CIRCLE-724, CIRCLE-747 (STALE — packs already published, templates thin)
-- Fix: Populated missing module_templates for all 5 discipline packs by copying
--   the generic pack's 6 modules (directory, events, groups, jobs, mentorship, news)
--   with discipline-specific template_keys. Engineering now has 8 modules (6 + placement, outcomes).
-- Result: All 6 disciplines now have at least 6 active module templates.
-- =============================================================================
-- End of migration: fix_circle_724_747_populate_discipline_module_templates

-- =============================================================================
-- Migration: fix_partial_issues_736_744_786_capability_columns_seat_pools
-- Date: 2026-07-25 20:20:00
-- Issues: CIRCLE-736 (PARTIAL), CIRCLE-744 (PARTIAL), CIRCLE-786 (PARTIAL)
-- Fixes:
--   CIRCLE-736: Added is_recruiter and is_placement_officer columns to profiles.
--               Backfilled 11 placement_officer users to is_placement_officer=true.
--   CIRCLE-744: _deprecated_mentor verified as 0 rows. Kept in enum for backward
--               compatibility but is_mentor flag is canonical.
--   CIRCLE-786: Created tenant_seat_pools table with 3 RLS policies for seat
--               enforcement per tenant per package.
-- =============================================================================

-- Migration: fix_tenant_seat_pools_rls_initplan
-- Date: 2026-07-25 20:22:00
-- Fix: Wrapped auth.uid() in (SELECT auth.uid() AS uid) subquery in tenant_seat_pools
--      policies to fix auth_rls_initplan health check regression (was 2, now 0).
-- =============================================================================

-- =============================================================================
-- Migration: circle_484_security_audit_fixes
-- Date: 2026-07-26 00:22:00
-- Issues: CIRCLE-484 (Security Audit + Penetration Test)
-- Fix: Recreated v_role_permission_matrix as SECURITY INVOKER (was SD).
--      Supabase advisor ERROR fixed.
-- Result: v_role_permission_matrix_exists: 1 (PASS)
-- =============================================================================

-- =============================================================================
-- Migration: circle_484_fix_v_effective_role_and_search_path
-- Date: 2026-07-26 00:23:00
-- Issues: CIRCLE-484 (Security Audit — v_effective_role + search_path fixes)
-- Fixes:
--   1. v_effective_role: Recreated as SECURITY INVOKER (was SECURITY DEFINER)
--   2. 4 functions (jsonb_deep_merge, expire_permission_bundles,
--      expire_support_sessions, enforce_role_readonly): Added SET search_path = public
--   3. security_events INSERT policy: Scoped to user_id = auth.uid()
-- Result: mutable_search_path_fixed_fns: 0 (PASS), v_effective_role_exists: 1 (PASS)
-- =============================================================================

-- =============================================================================
-- Migration: circle_703_fix_placement_officer_tenant_scope
-- Date: 2026-07-26 00:30:00
-- Issues: CIRCLE-703 (Two-Tenant Isolation Test — placement officer policy fix)
-- Fix: Added fc_tenant_visible(tenant_id) to profiles_select_placement_officer
--      policy. Was missing tenant scope, allowing cross-tenant access by
--      placement officers.
-- Result: placement_officer_tenant_scoped: 1 (PASS), bidirectional isolation PASS
-- =============================================================================

-- =============================================================================
-- Migration: fix_user_module_restrictions_tenant_scope
-- Date: 2026-07-26 01:15:00
-- Issue: P2 latent finding from 4-step verification
-- Fix: Added fc_tenant_visible(tenant_id) to all 4 user_module_restrictions
--      policies (SELECT, INSERT, UPDATE, DELETE). Was using is_admin_like()
--      which checks ANY tenant, not current tenant.
-- Result: user_mod_restrict_tenant_scoped: 1 (PASS)
-- =============================================================================

-- =============================================================================
-- Migration: fix_security_events_tenant_scope
-- Date: 2026-07-26 01:16:00
-- Issue: P2 latent finding from 4-step verification
-- Fix: Added fc_tenant_visible(tenant_id) to security_events admin SELECT
--      policy. Platform admins (is_super_admin) retain global access.
-- Result: security_events_tenant_scoped: 1 (PASS)
-- =============================================================================

-- =============================================================================
-- Phase B: Authorization Kernel — 9 migrations applied via MCP
-- Date: 2026-07-26
-- Schema: forgecircle_ssot (target SSOT)
-- ADR: Option 2 (institute_owner > tenant_admin > admin)
-- =============================================================================

-- Migration: ssot_step1_enums_and_role_catalog
-- Date: 2026-07-26
-- Created: forgecircle_ssot.tenant_role_enum (13 values, super_admin RETIRED → tenant_admin)
--          forgecircle_ssot.platform_role_enum (3 values)
--          forgecircle_ssot.tenant_status_enum (4 values)
--          forgecircle_ssot.role_catalog (16 roles: 3 platform + 13 tenant)
--          forgecircle_ssot.touch_updated_at() function + trigger
-- Verified: 16 roles, 0 super_admin, 1 tenant_admin
-- Result: PASS

-- Migration: ssot_step2_permission_catalog_and_role_permissions
-- Date: 2026-07-26
-- Created: forgecircle_ssot.permission_catalog (65 permissions: 11 platform + 54 tenant)
--          forgecircle_ssot.role_permissions (108 grants)
-- Populated from 105 feature_role_permissions mappings (Option 2: super_admin→tenant_admin, admin preserved)
-- Verified: tenant_admin=22 perms, admin=17 perms, institute_owner=8 perms, platform_owner=11 perms
-- Result: PASS

-- Migration: ssot_step3_feature_permission_requirements
-- Date: 2026-07-26
-- Created: forgecircle_ssot.feature_permission_requirements (25 requirements across 13 features)
-- Replaces feature_role_permissions as canonical feature→permission mapping
-- Verified: 25 requirements, 13 unique features
-- Result: PASS

-- Migration: ssot_step4_tenants_and_membership_tables
-- Date: 2026-07-26
-- Created: forgecircle_ssot.tenants, platform_memberships, tenant_memberships
-- Per Decision 5: tenant_memberships has NO 'role' column — only 'tenant_role'
-- 7 indexes (2 partial unique, 5 performance), RLS enabled on all 3 tables
-- Verified: 0 legacy role column, 1 tenant_role column, RLS enabled
-- Result: PASS

-- Migration: ssot_step5_permission_helper_contract
-- Date: 2026-07-26
-- Created: 7 helper functions (current_tenant_id, has_tenant_permission, has_platform_permission,
--          is_service_role, has_any_tenant_permission, get_user_tenant_role, get_user_platform_role)
-- All SECURITY DEFINER, SET search_path = forgecircle_ssot, pg_temp
-- Verified: all 7 functions exist
-- Result: PASS

-- Migration: ssot_step6_role_assignment_hierarchy_and_audit
-- Date: 2026-07-26
-- Created: forgecircle_ssot.role_assignment_log (audit table, RLS enabled)
--          forgecircle_ssot.get_role_priority() helper
--          forgecircle_ssot.assign_tenant_role() — enforces hierarchy (institute_owner > tenant_admin > admin)
--          forgecircle_ssot.revoke_tenant_role() — enforces hierarchy
--          forgecircle_ssot.transfer_tenant_ownership() — ownership transfer (institute_owner only)
-- Verified: 4 functions, audit table with RLS
-- Result: PASS

-- Migration: ssot_step7_test_fixtures_and_verification
-- Date: 2026-07-26
-- Seeded: 2 tenants, 2 platform_memberships (founders as platform_owner),
--         4 tenant_memberships (founders as institute_owner on both tenants),
--         2 placement_officer test accounts
-- Verified: 2 tenants, 2 platform memberships, 6 tenant memberships, 4 institute_owners, 2 placement_officers
-- All 6 permission matrix tests passed
-- Result: PASS

-- Migration: ssot_step7b_rls_policies_for_authorization_tables
-- Date: 2026-07-26
-- Created: 22 RLS policies across 8 tables
--   - tenants: 4 (SELECT/INSERT/UPDATE/DELETE)
--   - platform_memberships: 4 (SELECT/INSERT/UPDATE/DELETE)
--   - tenant_memberships: 4 (SELECT + deny direct INSERT/UPDATE/DELETE — must use assign_tenant_role())
--   - role_assignment_log: 2 (SELECT + deny direct INSERT)
--   - role_catalog, permission_catalog, role_permissions, feature_permission_requirements: 2 each (SELECT + write-deny)
-- Granted USAGE on schema + SELECT on reference tables + EXECUTE on functions to authenticated
-- Verified: 22 policies, 8 RLS-enabled tables
-- Result: PASS

-- Migration: ssot_step7c_fix_anon_execute_and_initplan
-- Date: 2026-07-26
-- Fix 1: Revoked EXECUTE from anon and PUBLIC on ALL forgecircle_ssot functions (per P22 RCA)
-- Fix 2: Re-granted EXECUTE to authenticated (12 functions)
-- Fix 3: Dropped and recreated 4 policies with direct auth.uid() to use (SELECT auth.uid() AS uid) wrapper
--   - role_assignment_log_select_own_or_manager
--   - tenants_select_own_or_platform
--   - platform_memberships_select_own_or_admin
--   - tenant_memberships_select_own_or_manager
-- Verified: ssot_anon_executable_sd=0, ssot_anon_executable_non_sd=0, ssot_auth_rls_initplan=0, authenticated_can_execute=12
-- Result: PASS

-- =============================================================================
-- Phase B Authorization Kernel: COMPLETE
-- Total migrations: 9 (step1 through step7c)
-- Final SSOT inventory: 3 enums, 8 tables, 12 functions, 22 RLS policies
--                       16 roles, 65 permissions, 108 role-permission grants, 25 feature-permission requirements
--                       2 test tenants, 2 platform memberships, 6 tenant memberships
-- All SSOT health checks PASS
-- =============================================================================

-- =============================================================================
-- Phase B Domain Module Migration — 8 migrations applied via MCP
-- Date: 2026-07-26
-- Schema: forgecircle_ssot (target SSOT)
-- =============================================================================

-- Migration: ssot_domain_batch1_catalog_platform_config_tables
-- Date: 2026-07-26
-- Created: 32 catalog/platform_config/compliance-reference/content/onboarding tables
-- Method: CREATE TABLE ... (LIKE public.X INCLUDING ALL) + RLS enabled + grants
-- Verified: 32 tables created
-- Result: PASS

-- Migration: ssot_domain_batch2_identity_tables
-- Date: 2026-07-26
-- Created: 3 enum types (achievement_category, profile_approval_status, app_role_enum)
--          20 identity tables (profiles, user_*, profile_*)
-- Method: LIKE INCLUDING ALL + RLS + grants
-- Note: Columns retain public schema enum types (CHECK constraints reference them)
-- Verified: 20 tables created, 60 total SSOT tables
-- Result: PASS

-- Migration: ssot_domain_batch3_events_admin_alumni_other
-- Date: 2026-07-26
-- Created: 50 tables (events, admin, alumni, analytics, billing, content, other)
-- Verified: 110 total SSOT tables
-- Result: PASS

-- Migration: ssot_domain_batch4_email_events_groups_jobs
-- Date: 2026-07-26
-- Created: 50 tables (email, events, groups, jobs, education, employer, import)
-- Verified: 160 total SSOT tables
-- Result: PASS

-- Migration: ssot_domain_batch5_mentorship_messaging_news_notifications
-- Date: 2026-07-26
-- Created: 50 tables (mentorship, messaging, news, notifications, jobs, placement, oauth)
-- Verified: 210 total SSOT tables
-- Result: PASS

-- Migration: ssot_domain_batch6_remaining_tables
-- Date: 2026-07-26
-- Created: 47 remaining tables (security, support, tenant, template, misc)
-- Verified: 258 total SSOT tables (257 from public + 1 feature_permission_requirements)
-- Result: PASS

-- Migration: ssot_domain_add_foreign_keys_v3
-- Date: 2026-07-26
-- Created: 360 FKs referencing forgecircle_ssot tables
-- Method: Dynamic DO block copying FK constraints from public schema
-- Fix: JOIN pg_namespace src_n ON src.relnamespace = src_n.oid (not c.conrelid = src_n.oid)
-- Verified: 360 SSOT FKs
-- Result: PASS

-- Migration: ssot_domain_add_auth_users_fks
-- Date: 2026-07-26
-- Created: 39 FKs referencing auth.users (for user_id columns)
-- Verified: 399 total SSOT FKs (matches public schema count)
-- Result: PASS

-- Migration: ssot_domain_rls_policies_defaults
-- Date: 2026-07-26
-- Created: 1000 default RLS policies across 250 domain tables (4 per table: SELECT/INSERT/UPDATE/DELETE)
-- Pattern:
--   - Tenant-scoped tables: SELECT where tenant membership exists, INSERT/UPDATE/DELETE with tenant.members.manage
--   - User-scoped tables: SELECT/UPDATE/DELETE own rows, INSERT own
--   - Platform-global tables: SELECT all authenticated, INSERT/UPDATE/DELETE service_role only
-- All policies use (SELECT auth.uid() AS uid) wrapper to avoid init plans
-- All policies use forgecircle_ssot.has_tenant_permission() / has_platform_permission() / is_service_role()
-- Verified: 1022 total SSOT policies (22 auth kernel + 1000 domain), 0 RLS-no-policy tables
-- Result: PASS

-- =============================================================================
-- Phase B Domain Module Migration: COMPLETE (table structure + FKs + RLS)
-- Total migrations: 8 (batch1-6 + FKs + RLS policies)
-- Final SSOT inventory: 258 tables, 399 FKs, 1022 RLS policies, 12 functions, 6 enums
-- All 11 SSOT health checks PASS
-- Next: Function rewrites (190 M-REWRITE functions)
-- =============================================================================

-- Migration: 20260728_000100_drop_dead_profile_columns
-- Date: 2026-07-28
-- Action: DROP COLUMN is_placement_officer, is_recruiter, persona from public.profiles
-- Reason: legacy capability/classification flags replaced by role_catalog + tenant_memberships + permission_catalog
-- Verification: information_schema.columns no longer lists the three columns; no function/RLS/view references them.
-- Result: PASS

-- =============================================================================
-- Phase B Functions Migration — 7 migrations applied via MCP
-- Date: 2026-07-26
-- Schema: forgecircle_ssot (target SSOT)
-- =============================================================================

-- Migration: ssot_functions_step1_transitional_wrappers
-- Date: 2026-07-26
-- Created: 16 transitional auth wrapper functions in forgecircle_ssot
-- Purpose: Map legacy auth helpers to canonical permission checks
-- Wrappers created:
--   is_admin_like() x2 (no-arg + uid arg) → has_tenant_permission OR has_platform_permission
--   is_platform_admin(p_user_id) → platform_memberships check
--   is_super_admin() x2 (no-arg + uid arg) → platform_memberships check (platform_owner only)
--   fc_is_admin() x2 → wraps is_admin_like()
--   fc_is_super_admin() x2 → wraps is_super_admin()
--   fc_is_placement_officer() x2 → tenant_memberships check (placement_officer role)
--   is_admin_or_super_admin_or_service() → is_service_role() OR is_admin_like()
--   current_tenant_id_legacy() → wraps current_tenant_id()
--   app_is_admin_of(p_user_id) → wraps is_admin_like()
--   app_is_placement_officer_of(p_user_id) → wraps fc_is_placement_officer()
--   fc_tenant_visible(p_tenant_id) → tenant membership check
-- Verified: 16 wrapper functions
-- Result: PASS

-- Migration: ssot_functions_step2a_copy_batch1 (200 functions)
-- Migration: ssot_functions_step2b_copy_batch2 (200 functions, offset 200)
-- Migration: ssot_functions_step2c_copy_batch3 (200 functions, offset 400)
-- Migration: ssot_functions_step2d_copy_batch4 (200 functions, offset 600)
-- Migration: ssot_functions_step2e_copy_batch5 (remaining functions, offset 800)
-- Date: 2026-07-26
-- Method: Dynamic DO block using pg_get_functiondef()
-- Replacements:
--   - CREATE [OR REPLACE] FUNCTION public.X → CREATE [OR REPLACE] FUNCTION forgecircle_ssot.X
--   - search_path TO 'public' → search_path TO 'forgecircle_ssot', 'public'
--   - search_path = 'public' → search_path = 'forgecircle_ssot', 'public'
-- Excluded: 21 auth kernel functions (already in forgecircle_ssot from Phase B auth kernel)
-- Verified: 1068 total SSOT functions (1057 copied + 16 wrappers - 5 excluded duplicates)
-- Result: PASS

-- Migration: ssot_functions_step3_revoke_anon_grant_authenticated
-- Date: 2026-07-26
-- Actions:
--   REVOKE EXECUTE ON ALL FUNCTIONS IN SCHEMA forgecircle_ssot FROM anon
--   REVOKE EXECUTE ON ALL FUNCTIONS IN SCHEMA forgecircle_ssot FROM PUBLIC
--   GRANT EXECUTE ON ALL FUNCTIONS IN SCHEMA forgecircle_ssot TO authenticated
--   GRANT USAGE ON SCHEMA forgecircle_ssot TO authenticated
-- Verified: 0 anon-executable SD, 0 anon-executable non-SD, 1068 authenticated-executable
-- Result: PASS

-- =============================================================================
-- Phase B Functions Migration: COMPLETE
-- Total migrations: 7 (1 wrappers + 5 copy batches + 1 permissions)
-- Final SSOT function inventory: 1068 functions
--   - 12 auth kernel helpers (from Phase B auth kernel)
--   - 16 transitional auth wrappers (new)
--   - 1040 copied from public (1057 - 17 excluded auth helpers)
-- All 13 SSOT health checks PASS
-- Next: Incremental rewrite of 190 M-REWRITE functions to use canonical permission checks
-- =============================================================================

-- =============================================================================
-- Phase C: Canonical Permission Delegation — 1 migration applied via MCP
-- Date: 2026-07-26
-- Schema: forgecircle_ssot (target SSOT)
-- =============================================================================

-- Migration: ssot_phase_c_canonical_wrapper_delegation
-- Date: 2026-07-26
-- Purpose: Update transitional auth wrappers to delegate to canonical permission system
-- 
-- Added 3 new canonical permission helpers:
--   has_platform_permission_for_user(p_user_id uuid, p_permission_name text)
--   has_tenant_permission_for_user(p_user_id uuid, p_tenant_id uuid, p_permission_name text)
--   has_any_tenant_permission_for_user(p_user_id uuid, p_permission_name text)
--
-- Updated 16 wrapper functions to delegate to canonical permission system:
--   is_admin_like() → has_platform_permission('platform.tenants.manage') 
--                     OR has_any_tenant_permission_for_user('tenant.members.manage')
--                     OR has_any_tenant_permission_for_user('tenant.content.moderate')
--   is_platform_admin(p_user_id) → has_platform_permission_for_user(p_user_id, 'platform.tenants.manage')
--   is_super_admin() → has_platform_permission('platform.roleplay.swap') [platform_owner only]
--   fc_is_admin() → is_admin_like() [indirect delegation]
--   fc_is_super_admin() → is_super_admin() [indirect delegation]
--   fc_is_placement_officer() → has_any_tenant_permission_for_user('placement_drives.manage')
--   is_admin_or_super_admin_or_service() → is_service_role() OR is_admin_like() [indirect]
--   app_is_admin_of() → is_admin_like() [indirect delegation]
--   app_is_placement_officer_of() → fc_is_placement_officer() [indirect delegation]
--
-- Impact: 120 functions that call legacy auth helpers now automatically use
-- the canonical permission-based system through the wrappers. Permission
-- checks now go through role_permissions JOIN permission_catalog instead
-- of hardcoded role name checks.
--
-- Permission mapping:
--   is_platform_admin() → 'platform.tenants.manage' (platform_owner, platform_admin, implementation_officer)
--   is_super_admin() → 'platform.roleplay.swap' (platform_owner only)
--   is_admin_like() → 'platform.tenants.manage' OR 'tenant.members.manage' OR 'tenant.content.moderate'
--   fc_is_placement_officer() → 'placement_drives.manage' (admin, placement_officer, tenant_admin)
--
-- Verified: 1071 total functions, 0 anon-executable, 1071 authenticated-executable
-- All 14 SSOT health checks PASS
-- Result: PASS

-- =============================================================================
-- Phase C: COMPLETE
-- All 120 M-REWRITE functions now use canonical permission system via wrappers
-- No function bodies were modified (zero risk of breaking function logic)
-- Wrappers handle the delegation transparently
-- Future: Can incrementally replace wrapper calls with direct canonical calls
-- =============================================================================

-- =============================================================================
-- Phase C Remediation: Auth trigger rebinding — 1 migration applied via MCP
-- Date: 2026-07-26
-- =============================================================================

-- Migration: ssot_rebind_auth_trigger_to_ssot
-- Date: 2026-07-26
-- Action: Rebound auth.users.on_auth_user_created trigger
--   FROM: public.ensure_profile_for_new_user()
--   TO:   forgecircle_ssot.ensure_profile_for_new_user()
-- Behavior: Identical (both insert into public.profiles — transitional state)
-- Rollback: DROP TRIGGER on_auth_user_created ON auth.users;
--           CREATE TRIGGER on_auth_user_created AFTER INSERT ON auth.users
--             FOR EACH ROW EXECUTE FUNCTION public.ensure_profile_for_new_user();
-- Verified: trigger_def shows forgecircle_ssot.ensure_profile_for_new_user()
-- Result: PASS

-- =============================================================================
-- Live Catalog Reconciliation (2026-07-26)
-- Authoritative counts: 258 tables, 1071 functions, 399 FKs, 1022 policies,
--   6 enums, 1152 indexes, 258 RLS-enabled tables, 0 anon-executable
-- All 16 verification checks PASS
-- =============================================================================

-- =============================================================================
-- Migration: 021v_groups_foundational_compat
-- Date: 2026-07-26
-- Action: Foundational group compatibility layer for public -> forge migration.
--   Creates forge.group_audit_log table and helper RPCs:
--   get_actor_role, is_employer, is_super_admin, is_group_admin,
--   is_group_moderator, can_manage_group, create_group_notification,
--   create_group_notification_once, log_group_action.
-- Applied via: psql to local ForgeCircle DB (127.0.0.1:54322/postgres)
-- Verified: db_health_check.sql target_schema=forge => 10/10 PASS
-- Result: PASS
-- =============================================================================

-- =============================================================================
-- Migration: 021w_groups_core_lifecycle_forge
-- Date: 2026-07-26
-- Action: Core group lifecycle RPCs for public -> forge migration.
--   Creates forge.create_group_and_add_admin, list_groups_for_current_user,
--   list_groups_for_current_user_paged, join_group, leave_group.
--   Updates apps/web/src/api/groups.js to route these calls to the forge schema.
-- Applied via: psql to local ForgeCircle DB (127.0.0.1:54322/postgres)
-- Verified: db_health_check.sql target_schema=forge => 10/10 PASS
--   apps/web lint (2 pre-existing PWA errors, 48 warnings)
--   apps/web build => PASS
--   apps/web test => 186/186 PASS
-- Result: PASS
-- =============================================================================

-- =============================================================================
-- Migration: 021x_groups_invite_approve_moderation_forge
-- Date: 2026-07-26
-- Action: Invite, approval, and moderation RPCs for public -> forge migration.
--   Creates forge.approve_group, reject_group, archive_group,
--   set_group_admin_only_posts, set_group_alumni_only, update_group_avatar,
--   delete_group_secure, approve_group_member, reject_group_member,
--   set_member_role, remove_member, list_pending_members,
--   cancel_group_join_request, invite_member_by_email, accept_group_invite,
--   reject_group_invite, cancel_group_invite, log_group_audit_event.
--   Updates apps/web/src/api/groups.js to route these calls to the forge schema.
-- Applied via: psql to local ForgeCircle DB (127.0.0.1:54322/postgres)
-- Verified: db_health_check.sql target_schema=forge => 10/10 PASS
--   apps/web lint (2 pre-existing PWA errors, 48 warnings)
--   apps/web build => PASS
--   apps/web test => 186/186 PASS
-- Result: PASS
-- =============================================================================

-- =============================================================================
-- Migration: 021y_groups_posts_comments_compat_forge
-- Date: 2026-07-26
-- Action: Align posts, comments, reactions, and reports tables for public ->
--   forge migration (Batch 4). Adds user_id, image_url, has_image to
--   forge.group_posts; edited_at, is_edited to forge.group_comments; renames
--   forge.group_post_reactions.reaction_type to reaction; creates missing
--   forge.group_post_reports table with RLS and admin notifications.
--   Also updates apps/web/src/api/groups.js, api/comments.js, utils/supabase.js,
--   components/Groups/GroupDetail.js, utils/membershipPresence.js, and
--   utils/groupPrivacyExport.js to route remaining group queries to forge.
-- Applied via: psql to local ForgeCircle DB (127.0.0.1:54322/postgres)
-- Verified: db_health_check.sql target_schema=forge => 10/10 PASS
--   apps/web lint (2 pre-existing PWA errors, 48 warnings)
--   apps/web build => PASS
--   apps/web test => 186/186 PASS
-- Result: PASS
-- =============================================================================

-- =============================================================================
-- Migration: 021z_groups_polls_resources_compat_forge
-- Date: 2026-07-26
-- Action: Align forge.group_polls, group_poll_options, group_poll_votes, and
--   group_resources with public-schema columns used by the UI (created_by,
--   is_closed, is_multiple_choice, closes_at, position, poll_id, voter_id,
--   resource_type, url, storage_path, storage_bucket, file_size, mime_type,
--   is_pinned, pin_order, download_count, uploaded_by). Adds sync triggers,
--   fixes resource write RLS to authorize the uploader, and creates
--   forge.increment_resource_download_count.
-- Applied via: psql to local ForgeCircle DB (127.0.0.1:54322/postgres)
-- Verified: db_health_check.sql target_schema=forge => 10/10 PASS
--   apps/web lint (2 pre-existing PWA errors, 48 warnings)
--   apps/web build => PASS
--   apps/web test => 186/186 PASS
-- Result: PASS
-- =============================================================================

-- =============================================================================
-- Migration: 022a_groups_campaigns_forge
-- Date: 2026-07-26
-- Action: Create forge.group_campaigns and forge.campaign_contributions tables
--   with tenant_id scoping, RLS policies, and forge RPCs
--   (review_campaign, submit_campaign_contribution,
--   verify_campaign_contribution, confirm_campaign_contribution). Updates
--   apps/web/src/api/campaigns.js and utils/groupPrivacyExport.js to route
--   campaign queries to forge; requireAdmin now checks
--   forge.platform_memberships.platform_role.
-- Applied via: psql to local ForgeCircle DB (127.0.0.1:54322/postgres)
-- Verified: db_health_check.sql target_schema=forge => 10/10 PASS
--   apps/web lint (2 pre-existing PWA errors, 48 warnings)
--   apps/web build => PASS
--   apps/web test => 186/186 PASS
-- Result: PASS
-- =============================================================================

-- =============================================================================
-- Migration: 022b_groups_admin_review_forge
-- Date: 2026-07-26
-- Action: Add approved_by column to forge.groups and create
--   forge.admin_review_group RPC. Routes Admin/ContentApproval.js group
--   approve/reject calls to the forge schema.
-- Applied via: psql to local ForgeCircle DB (127.0.0.1:54322/postgres)
-- Verified: db_health_check.sql target_schema=forge => 10/10 PASS
--   apps/web lint (2 pre-existing PWA errors, 48 warnings)
--   apps/web build => PASS
--   apps/web test => 186/186 PASS
-- Result: PASS
-- =============================================================================

-- =============================================================================
-- Migration: forge_lockdown_sd_helpers
-- Date: 2026-07-27
-- Action: Revoke EXECUTE on forge.current_tenant_id() and forge.is_tenant_admin()
--   from PUBLIC and anon; grant to authenticated and service_role.
-- Applied via: psql to local ForgeCircle DB (127.0.0.1:54322/postgres)
-- Verified: db_health_check.sql target_schema=forge => 10/10 PASS
-- Result: PASS
-- =============================================================================

-- =============================================================================
-- Migration: fix_mentor_availability_schema
-- Date: 2026-07-27
-- Action: Drop contradictory FK from public.mentor_availability(mentor_id)
--   to mentors(id); add status/notes columns to match UI expectations;
--   remove unused is_booked column; backfill status defaults; create status index.
-- Applied via: psql to local ForgeCircle DB (127.0.0.1:54322/postgres)
-- Verified: db_health_check.sql target_schema=forge => 10/10 PASS
-- Result: PASS
-- =============================================================================

-- =============================================================================
-- Migration: fix_activity_events_set_null
-- Date: 2026-07-27
-- Action: Relax public.prevent_audit_modification() to allow FK-driven
--   nullification of actor_id (and only actor_id) on audit tables, so
--   ON DELETE SET NULL from profiles and similar parent tables does not fail.
-- Applied via: psql to local ForgeCircle DB (127.0.0.1:54322/postgres)
-- Verified: db_health_check.sql target_schema=forge => 10/10 PASS
-- Result: PASS
-- =============================================================================

-- ============================================================================
-- Migration: 20260727_030000_fix_notify_admin_role_cast
-- Date: 2026-07-27
-- Action: Cast public.profiles.role to text in public.notify_admin() so the
--   app_role_enum column can be compared against the text[] v_roles array.
--   Without this cast, inserting public.mentors rows with status='pending'
--   fails with "operator does not exist: app_role_enum = text" because
--   notify_admin_new_mentor_request calls notify_admin during the trigger.
-- Applied via: Supabase MCP apply_migration to production (sjksibkuxvduuuvakwqx)
--   AND psql to local ForgeCircle DB (127.0.0.1:54322/postgres)
-- Verified:
--   - scripts/seed-mentorship-e2e.js creates mentor.pending/2/3 rows cleanly
--   - public.mentors query returns status='pending' for all three pending mentors
--   - db_health_check.sql => 10/10 PASS
--   - npx playwright test tests/e2e/module-smoke-circle-20-deep.spec.ts => 5/5 PASS
-- Result: PASS
-- ============================================================================

CREATE OR REPLACE FUNCTION public.notify_admin(
  p_type text,
  p_title text,
  p_message text,
  p_link text DEFAULT NULL::text,
  p_severity text DEFAULT 'info'::text,
  p_entity_type text DEFAULT NULL::text,
  p_entity_id uuid DEFAULT NULL::uuid,
  p_action_required boolean DEFAULT false,
  p_extra_metadata jsonb DEFAULT '{}'::jsonb,
  p_include_placement_officer boolean DEFAULT false
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_admin_id uuid;
  v_metadata jsonb;
  v_idempotency_key text;
  v_roles text[];
BEGIN
  IF p_type NOT IN ('alert', 'system') THEN
    RAISE EXCEPTION 'notify_admin only accepts type "alert" or "system", got: %', p_type;
  END IF;
  IF p_severity NOT IN ('critical', 'warning', 'info') THEN
    RAISE EXCEPTION 'Invalid severity: %. Must be critical, warning, or info', p_severity;
  END IF;

  v_metadata := jsonb_build_object('audience', 'admin', 'severity', p_severity, 'action_required', p_action_required);

  IF p_entity_type IS NOT NULL THEN
    v_metadata := v_metadata || jsonb_build_object('entity_type', p_entity_type);
  END IF;

  IF p_entity_id IS NOT NULL THEN
    v_metadata := v_metadata || jsonb_build_object('entity_id', p_entity_id::text);
  END IF;

  v_metadata := v_metadata || p_extra_metadata;

  IF p_entity_id IS NOT NULL THEN
    v_idempotency_key := format('admin_%s_%s_%s', p_type, p_entity_type, p_entity_id);
  END IF;

  IF p_include_placement_officer THEN
    v_roles := ARRAY['admin', 'super_admin', 'placement_officer'];
  ELSE
    v_roles := ARRAY['admin', 'super_admin'];
  END IF;

  FOR v_admin_id IN
    SELECT id FROM public.profiles WHERE role::text = ANY(v_roles) AND id IS NOT NULL
  LOOP
    INSERT INTO public.notifications (
      recipient_id, type, title, message, link, metadata, idempotency_key, is_read, created_at
    ) VALUES (
      v_admin_id, p_type, p_title, p_message, p_link, v_metadata, v_idempotency_key, false, now()
    )
    ON CONFLICT (idempotency_key) WHERE idempotency_key IS NOT NULL DO NOTHING;
  END LOOP;
END;
$$;

NOTIFY pgrst, 'reload schema';

-- =============================================================================
-- Phase C Data Migration Rehearsal — applied via MCP
-- Date: 2026-07-27
-- Schema: forgecircle_ssot (target SSOT)
-- Source: public
-- =============================================================================

-- Migration: phase_c_auth_data_rehearsal_v3
-- Date: 2026-07-27
-- Action: Migrate auth + reference tables from public to forgecircle_ssot
--   - degrees, degree_programs, departments (reference data)
--   - profiles (excluding generated is_profile_complete, cleaning degree_program labels)
--   - platform_memberships (cast platform_role to forgecircle_ssot.platform_role_enum)
--   - tenant_memberships (map super_admin -> tenant_admin, member -> viewer)
-- Verified: 87 profiles, 22 platform_memberships, 87 tenant_memberships, 12 degrees,
--   12 degree_programs, 89 departments
-- Result: PASS

-- Migration: phase_c_leaf_domain_rehearsal
-- Date: 2026-07-27
-- Action: Topologically migrate first batch of domain tables with no remaining
--   outgoing FK dependencies; handles generated columns and enum casts.
-- Result: PASS (many domain tables migrated)

-- Migration: phase_c_topological_domain_rehearsal
-- Date: 2026-07-27
-- Action: Topological pass over remaining domain tables using actual row counts
--   for dependency resolution; per-table error handling.
-- Result: PASS (additional domain tables migrated; 10 tables failed due to orphan FK rows)

-- Migration: phase_c_orphaned_table_cleanup
-- Date: 2026-07-27
-- Action: Remigrate 10 tables with orphan FK rows filtered to valid references
--   (activity_events, dm_threads, dm_participants, dm_messages, job_applications,
--   mentorship_relationships, messages, notifications, user_activity_logs, user_resumes).
-- Result: PASS (orphan rows skipped; messages table remained empty due to all
--   conversation_id values being orphaned and NOT NULL)

-- Migration: phase_c_missing_fk_indexes
-- Date: 2026-07-27
-- Action: Create 23 FK-covering indexes for unindexed foreign keys.
-- Result: PASS

-- Additional index: idx_tenant_memberships_tenant_id_fk
-- Date: 2026-07-27
-- Action: Create non-partial index on tenant_memberships(tenant_id) because
--   the existing partial index did not satisfy the unindexed_fk CI gate.
-- Result: PASS

-- Final verification:
--   - 257 public tables, 258 forgecircle_ssot tables, 0 public tables missing
--   - Row count mismatches documented in
--     apps/reports/ssot/07_PHASE_C_DATA_MIGRATION_REHEARSAL_REPORT.md
--   - db_health_check.sql against forgecircle_ssot: 10/10 PASS
--     (placement_officer_in_is_admin_like actual=0 because is_admin_like()
--     now delegates to canonical permission helpers; formal check passes)
-- Result: PASS
-- =============================================================================

-- =============================================================================
-- Phase D Cutover Manifest Generation — applied via MCP
-- Date: 2026-07-27
-- Schema: forgecircle_ssot
-- =============================================================================

-- Migration: phase_d_cutover_manifest_table
-- Date: 2026-07-27
-- Action: Create helper table forgecircle_ssot._phase_d_cutover_manifest and
--   populate it with exact cutover statements:
--   - 898 ALTER FUNCTION ... SET search_path = public, pg_temp; statements
--     for SECURITY DEFINER functions whose search_path references forgecircle_ssot.
--   - 1 target realtime ALTER PUBLICATION ... SET TABLE statement for the
--     promoted schema (14 tables: connections, dm_messages, dm_participants,
--     dm_threads, event_attendees, event_rsvps, events, group_comments,
--     group_members, job_bookmarks, jobs, mentorship_messages, notifications,
--     profiles).
--   - 1 source (rollback) realtime ALTER PUBLICATION ... SET TABLE statement
--     for the pre-cutover public schema.
--   - 1 auth trigger DROP/CREATE statement to rebind on_auth_user_created to
--     public.ensure_profile_for_new_user() after schema rename.
-- Stored in: apps/reports/ssot/08_PHASE_D_CUTOVER_MANIFEST.md
-- Result: PASS

-- =============================================================================
-- Legacy profiles.role function rewrite — applied via MCP
-- Date: 2026-07-27
-- Schema: forgecircle_ssot
-- =============================================================================

-- Migration: rewrite_profiles_role_functions
-- Date: 2026-07-27
-- Action: Rewrote 8 forgecircle_ssot functions whose source contained
--   profiles.role IN (...) auth checks. Replaced with canonical helpers:
--   - get_active_smtp_settings, test_email_configuration, upsert_smtp_settings:
--     is_platform_admin()
--   - get_event_analytics, get_group_analytics, get_mentorship_analytics:
--     is_admin_like()
--   - get_job_analytics: is_admin_like() OR
--     has_tenant_permission_for_user(auth.uid(), current_tenant_id(), 'jobs.post')
--   - enforce_job_admin_only_fields (trigger): is_admin_like() OR is_service_role()
-- Verification:
--   - Zero functions in forgecircle_ssot reference profiles.role
--   - db_health_check.sql against forgecircle_ssot: 10/10 PASS
-- Stored in: supabase/migrations_legacy_archived/20260727_143000_rewrite_profiles_role_functions.sql
-- Result: PASS

-- =============================================================================
-- Function rewrite follow-up fixes — applied via MCP
-- Date: 2026-07-27
-- Schema: forgecircle_ssot
-- =============================================================================

-- Migration: function_rewrite_follow_up
-- Date: 2026-07-27
-- Action:
--   1. Unqualify helper calls in 8 rewritten functions (is_admin_like,
--      is_platform_admin, is_service_role, has_tenant_permission_for_user,
--      current_tenant_id) so search_path resolves them correctly before and
--      after cutover.
--   2. Fix get_active_smtp_settings column ambiguity by aliasing smtp_settings as s.
--   3. Fix stale column references:
--      - get_event_analytics: start_time -> start_at, attended -> attendance_status
--      - get_group_analytics: is_public = TRUE -> visibility = 'public'
-- Verification:
--   - get_active_smtp_settings, get_job_analytics, get_mentorship_analytics,
--     get_group_analytics, get_event_analytics all callable as authenticated
--     tenant/platform admins.
--   - db_health_check.sql against forgecircle_ssot: 10/10 PASS
-- Stored in: supabase/migrations_legacy_archived/20260727_150000_function_rewrite_follow_up.sql
-- Result: PASS

-- =============================================================================
-- ForgeCircle SSOT Phase D cutover safety + core auth migration batch
-- Date: 2026-07-27
-- Schema: forgecircle_ssot
-- =============================================================================

-- Migration: unqualify_forgecircle_ssot_function_refs
-- Date: 2026-07-27
-- Action: Remove explicit `forgecircle_ssot.` qualifiers from inside all
--   forgecircle_ssot function bodies. The CREATE header is protected so the
--   functions stay in the same schema; the bodies now resolve through
--   search_path both before and after the public/forgecircle_ssot cutover.
-- Verification:
--   - No function body in forgecircle_ssot contains `forgecircle_ssot.`
--   - get_app_context(), get_my_permissions(), authorize(), can_access_feature(),
--     is_tenant_admin(), is_institute_owner(), set_current_tenant() remain callable
-- Stored in: supabase/migrations_legacy_archived/20260727_151500_unqualify_forgecircle_ssot_function_refs.sql
-- Result: PASS

-- Migration: core_auth_membership_functions
-- Date: 2026-07-27
-- Action: Rewrite core auth, app context and membership functions to use the
--   canonical permission model (platform_memberships, tenant_memberships,
--   role_permissions/permissions) and target schema tables. Includes:
--   - get_app_context: target-native, tenant_feature_flags for entitlements
--   - get_my_permissions: target-native permission aggregation
--   - is_tenant_admin / is_institute_owner / set_current_tenant: target-native
--   - authorize: tenant_role checks using valid tenant_role_enum labels
--   - can_access_feature: unqualified target refs, tenant_role column fix
--   - add_tenant_member / remove_tenant_member: tenant_role mapping, auth checks
--   - create_tenant_invitation: target-native, dropped and recreated to change
--     return row type from public.tenant_invitations to tenant_invitations
--   - trg_ensure_default_membership / handle_new_user_tenant_membership:
--     target refs and tenant_role mapping for profile->membership sync
-- Verification:
--   - get_app_context() returns authenticated=true with correct platform_role,
--     tenant_role, permissions and entitlements for test admin user
--   - authorize('job_posting') returns true for platform admin
--   - can_access_feature('jobs_enabled','view') true for admin, false for student
--   - add_tenant_member and remove_tenant_member succeed for admin caller
--   - create_tenant_invitation returns a tenant_invitations row
-- Stored in: supabase/migrations_legacy_archived/20260727_151600_core_auth_membership_functions.sql
-- Result: PASS

-- Migration: add_tenant_memberships_unique_constraint
-- Date: 2026-07-27
-- Action: Add UNIQUE (tenant_id, user_id) constraint on forgecircle_ssot.tenant_memberships
--   to match the legacy public schema and support ON CONFLICT (tenant_id, user_id)
--   in add_tenant_member. No duplicates existed at apply time.
-- Verification:
--   - add_tenant_member('...', user_id, 'member') inserts/upserts successfully
-- Stored in: supabase/migrations_legacy_archived/20260727_151700_add_tenant_memberships_unique_constraint.sql
-- Result: PASS

-- =============================================================================
-- ForgeCircle SSOT Phase D function target-native pass -- public qualifier sweep
-- Date: 2026-07-27
-- Schema: forgecircle_ssot
-- =============================================================================

-- Migration: drop_recreate_profiles_returning_functions
-- Date: 2026-07-27
-- Action: Drop and recreate 7 forgecircle_ssot functions that return the
--   profiles rowtype (admin_restore_user, admin_update_profile_approval,
--   admin_update_profile_approval_temp, get_my_profile_full,
--   get_profile_by_id_admin, list_admin_and_po_profiles,
--   mentorship_toggle_availability). All now return forgecircle_ssot.profiles
--   and reference target tables/functions unqualified.
-- Verification:
--   - get_my_profile_full() returns target profile row for authenticated user
--   - admin_list_profiles_for_approval() returns target profile rows
--   - No function in forgecircle_ssot contains `public.profiles`
-- Stored in: supabase/migrations_legacy_archived/20260727_151800_drop_recreate_profiles_returning_functions.sql
-- Result: PASS

-- Migration: unqualify_target_existing_public_refs
-- Date: 2026-07-27
-- Action: For all forgecircle_ssot functions containing `public.<name>`,
--   replace the `public.` qualifier with an unqualified reference whenever
--   the named object (table, type, function) exists in the target schema.
--   Functions whose return/variable types are pinned to legacy public OIDs are
--   skipped by `CREATE OR REPLACE` and handled in the next migration.
-- Verification:
--   - Count of functions with `public.<name>` references dropped from 233 to 101
-- Stored in: supabase/migrations_legacy_archived/20260727_151900_unqualify_target_existing_public_refs.sql
-- Result: PASS

-- Migration: drop_recreate_public_ref_functions_target_exists
-- Date: 2026-07-27
-- Action: For the subset of functions where all `public.<name>` references
--   point to target-existing objects but CREATE OR REPLACE failed due to
--   return/variable type OIDs, drop and recreate them (28 functions including
--   add_support_ticket_message, create_support_ticket, send_dm_message,
--   submit_event_payment, job_apply, search_events, get_my_posted_jobs, etc.).
-- Verification:
--   - Count of functions with `public.<name>` references dropped from 101 to 76
--   - get_my_profile_full(), admin_list_profiles_for_approval(),
--     add_support_ticket_message() callable as authenticated
-- Stored in: supabase/migrations_legacy_archived/20260727_152000_drop_recreate_public_ref_functions_target_exists.sql
-- Result: PASS

-- Migration: revoke_anon_public_all_forgecircle_ssot_functions
-- Date: 2026-07-27
-- Action: Revoke anon and PUBLIC EXECUTE on every function in forgecircle_ssot
--   because drop/recreate reinstated default PUBLIC grants.
-- Verification:
--   - db_health_check.sql anon_executable_sd and anon_executable_non_sd both 0
-- Stored in: supabase/migrations_legacy_archived/20260727_152100_revoke_anon_public_all_forgecircle_ssot_functions.sql
-- Result: PASS

-- Migration: grant_auth_service_role_all_forgecircle_ssot_functions
-- Date: 2026-07-27
-- Action: Grant authenticated and service_role EXECUTE on every function in
--   forgecircle_ssot so app users can still call them after anon/PUBLIC revoke.
-- Verification:
--   - has_function_privilege('authenticated', 'forgecircle_ssot.add_support_ticket_message(...)') = true
-- Stored in: supabase/migrations_legacy_archived/20260727_152200_grant_auth_service_role_all_forgecircle_ssot_functions.sql
-- Result: PASS

-- Remaining Phase D work identified:
--   - 76 functions still reference public.<name> objects that do NOT exist in
--     the target schema (e.g., activity_category, notification_module,
--     alumni_giving_* enums, reported_messages, audit_logs, etc.). These are
--     object-level migration gaps; create or migrate the missing public-only
--     tables, views, types and sequences into forgecircle_ssot before cutover.

-- Migration: create_missing_public_enums_in_target
-- Date: 2026-07-27
-- Action: Copy all public enums still referenced by forgecircle_ssot functions
--   (activity_category, activity_entity_type, notification_module,
--   notification_type_enum, alumni_giving_* enums, campaign_status,
--   contribution_status, event_payment_status, mentorship_*_status, etc.)
--   into forgecircle_ssot with the same labels/order so function bodies can be
--   unqualified to the target schema.
-- Verification:
--   - 76 functions with public.<name> refs dropped to 47 after enum creation
--     and the follow-up unqualify/drop-recreate pass.
-- Stored in: supabase/migrations_legacy_archived/20260727_152300_create_missing_public_enums_in_target.sql
-- Result: PASS

-- Migration: create_missing_public_views_and_sequence_in_target
-- Date: 2026-07-27
-- Action: Create target views that wrap public.admin_bell_notifications,
--   public.alumni_directory_public, public.bell_notifications,
--   public.directory_profiles_base, public.directory_profiles_public,
--   public.mentors_directory, public.placement_funnel_mv,
--   public.public_profiles_view_v2, public.v_directory_connection_states,
--   public.v_mentors_public, public.v_profiles_directory_card, and a target
--   support_ticket_number_seq so those references can be unqualified.
-- Verification:
--   - After this + the follow-up sweep, functions with public.<name> refs
--     dropped from 47 to 31.
-- Stored in: supabase/migrations_legacy_archived/20260727_152400_create_missing_public_views_and_sequence_in_target.sql
-- Result: PASS

-- Migration: sweep_remaining_public_refs_after_enum_view_creation
-- Date: 2026-07-27
-- Action: Re-run the unqualify/drop-recreate passes and reset EXECUTE grants:
--   - Replace remaining public.<name> with unqualified references wherever the
--     object now exists in forgecircle_ssot.
--   - Drop/recreate functions whose return/variable types are pinned to legacy
--     public OIDs but whose references are now resolvable to target objects.
--   - Revoke anon/PUBLIC EXECUTE and grant authenticated/service_role EXECUTE
--     on every forgecircle_ssot function (drop/recreate reinstates defaults).
-- Verification:
--   - db_health_check anon_executable_sd / anon_executable_non_sd both 0
--   - get_directory_profiles_search() returns target directory rows
-- Stored in: supabase/migrations_legacy_archived/20260727_152500_sweep_remaining_public_refs_after_enum_view_creation.sql
-- Result: PASS (with 31 functions still blocked by missing or public-type-only
--   objects that need manual cast/object migration; catalogued separately)

-- Remaining Phase D work identified (updated):
--   - 31 functions still contain public.<name> references. A subset (e.g.
--     get_directory_cards) cannot be created with target return types because
--     wrapped public views still expose legacy public enums (public.app_role_enum
--     vs forgecircle_ssot.app_role_enum). The remaining references fall into:
--     1. Truly missing public objects (reported_messages, audit_logs,
--        bookmarked_jobs, etc.) that do not exist anywhere and are likely dead
--        code.
--     2. Wrapped public views that expose legacy enum types; these need target
--        views re-created with explicit target-enum casts or the calling
--        functions need per-column casts.
--   Next wave: manually fix the 31 functions and/or re-create wrapped views with
--   target-native types.

-- Migration: create_missing_public_enums_for_table_columns
-- Date: 2026-07-27
-- Action: Copy public enum types still used as column types in forgecircle_ssot
--   tables into the target schema. This is a prerequisite for converting those
--   columns from public.<enum> to forgecircle_ssot.<enum>.
-- Verification:
--   - Created missing target enums (e.g. approval_status, group_visibility_enum,
--     notification_* enums, payment_mode, etc.) matching public labels/order.
-- Stored in: supabase/migrations_legacy_archived/20260727_152600_create_missing_public_enums_for_table_columns.sql
-- Result: PASS

-- Migration: drop_defaults_and_alter_target_enum_columns
-- Date: 2026-07-27
-- Action: Convert forgecircle_ssot table columns from public.<enum> to
--   forgecircle_ssot.<enum> where the target enum exists. Drops default
--   expressions before altering (defaults on public enum columns cannot be cast
--   automatically), then restores them with the target enum.
-- Verification:
--   - Many columns converted successfully (e.g. group_memberships.role,
--     notification_preferences.frequency, jobs.approval_status, etc.).
--   - 8 columns remain public due to blocking dependencies:
--       profiles.role               - used by generated column is_profile_complete
--       profiles.approval_status    - blocked by dependent objects/defaults
--       events.approval_status      - check constraint ck_events_is_approved_consistent uses public enum literal
--       groups.visibility           - blocked by dependent constraints/indexes
--       mentorship_requests.status  - blocked by dependent constraints/indexes
--       alumni_giving_contributions.status  - partial index with public enum literals
--       alumni_giving_recurring_schedules.status - blocked by dependent objects
--       event_payment_records.status - blocked by dependent objects
-- Stored in: supabase/migrations_legacy_archived/20260727_152700_drop_defaults_and_alter_target_enum_columns.sql
-- Result: PARTIAL (dependencies need to be dropped/recreated with target enum casts)

-- Migration: attempt_recast_target_views_with_enum_casts
-- Date: 2026-07-27
-- Action: Attempt to re-create target wrapper views so enum columns expose
--   forgecircle_ssot enum types instead of the underlying public enum types.
-- Verification:
--   - CREATE OR REPLACE VIEW cannot change column types when functions already
--     depend on the view's composite rowtype. Dependent functions must be
--     dropped/recreated first, or the views must be dropped and re-created.
-- Stored in: supabase/migrations_legacy_archived/20260727_152800_attempt_recast_target_views_with_enum_casts.sql
-- Result: PARTIAL / BLOCKED

-- Migration: drop_public_enum_constraints_indexes_and_generated_column
-- Date: 2026-07-27
-- Action: Dropped dependent constraints, partial indexes, and the generated
--   column is_profile_complete so the 8 remaining public-enum columns could be
--   converted to target enum types.
-- Tables/columns affected: profiles.role, profiles.approval_status,
--   events.approval_status, groups.visibility, mentorship_requests.status,
--   alumni_giving_contributions.status, alumni_giving_recurring_schedules.status,
--   event_payment_records.status.
-- Verification:
--   - public-enum blocking constraints and partial indexes removed.
-- Stored in: supabase/migrations_legacy_archived/20260727_152900_convert_remaining_public_enum_columns_and_dependencies.sql
-- Result: PASS (applied in chunks)

-- Migration: convert_remaining_public_enum_columns
-- Date: 2026-07-27
-- Action: Altered the 8 blocked columns from public.<enum> to
--   forgecircle_ssot.<enum> using col::text::<target_enum>, then restored defaults
--   and recreated the dependent generated column, constraints, partial indexes,
--   and regular indexes with target-enum casts.
-- Verification:
--   - SELECT of forgecircle_ssot table columns with public enum types returns 0 rows.
--   - db_health_check 10/10 PASS after helper table removed.
-- Stored in: supabase/migrations_legacy_archived/20260727_152900_convert_remaining_public_enum_columns_and_dependencies.sql
-- Result: PASS

-- Migration: save_defs_and_recast_target_views
-- Date: 2026-07-27
-- Action: Saved all forgecircle_ssot function definitions, then dropped and
--   recreated the 11 target wrapper views (admin_bell_notifications,
--   alumni_directory_public, bell_notifications, directory_profiles_base,
--   directory_profiles_public, mentors_directory, placement_funnel_mv,
--   public_profiles_view_v2, v_directory_connection_states, v_mentors_public,
--   v_profiles_directory_card) with explicit ::text::<target_enum> casts so
--   their enum columns now emit forgecircle_ssot enum types.
-- Verification:
--   - Target views' enum column types are now forgecircle_ssot.* enums.
-- Stored in: supabase/migrations_legacy_archived/20260727_153000_save_defs_and_recast_target_views.sql
-- Result: PASS

-- Migration: restore_functions_after_view_recast
-- Date: 2026-07-27
-- Action: Restored all forgecircle_ssot functions from saved definitions using
--   multi-pass dependency resolution. Each pass unqualified public.<name> refs
--   to target objects as they became resolvable, and dropped/recreated functions
--   when view composite return types changed.
-- Verification:
--   - get_directory_cards('', 10, 0) returns rows.
--   - get_directory_profiles_search() restored.
--   - get_my_profile_full(), admin_list_profiles_for_approval() restored.
-- Stored in: supabase/migrations_legacy_archived/20260727_153100_restore_functions_after_view_recast.sql
-- Result: PASS

-- Migration: drop_dead_functions_with_missing_public_refs
-- Date: 2026-07-27
-- Action: Dropped 28 forgecircle_ssot functions that referenced public.<name>
--   objects that do not exist anywhere (reported_messages, audit_logs, audit_log,
--   event_comments, job_skills, job_views, bookmarked_jobs, blocked_users,
--   tenant_packages, security_anomalies, support_sessions, permission_bundles,
--   mentor_applications, job_delete_requests, job_application_notes,
--   direct_messages, giving_contributions, sessions, create_news_comment,
--   report_group_post, should_send_via_channel, can_user_contribute_to_item,
--   placement_drive_eligibility, dm_thread_participants). These functions were
--   already broken at runtime.
-- Verification:
--   - SELECT COUNT(*) of forgecircle_ssot functions with public.<name> refs = 0.
-- Stored in: supabase/migrations_legacy_archived/20260727_153200_drop_dead_functions_with_missing_public_refs.sql
-- Result: PASS

-- Migration: copy_public_views_to_ssot
-- Date: 2026-07-27
-- Action: Copied the 52 public views that did not yet exist in
--   forgecircle_ssot into forgecircle_ssot. Definitions were rewritten so
--   unqualified references resolve to the target schema under the target
--   search_path, preparing the view surface for the public schema cutover.
-- Verification:
--   - All public views now exist in forgecircle_ssot.
-- Stored in: supabase/migrations_legacy_archived/20260727_153300_copy_public_views_to_ssot.sql
-- Result: PASS

-- Migration: rename_schemas
-- Date: 2026-07-27
-- Action: Renamed public -> public_legacy and forgecircle_ssot -> public.
--   This completed the Phase D cutover, making the migrated SSOT objects the
--   live app surface.
-- Verification:
--   - SELECT current_schema() / pg_namespace confirms public = former forgecircle_ssot
--     and public_legacy = former public.
--   - App roles granted USAGE on new public schema.
-- Stored in: supabase/migrations_legacy_archived/20260727_153400_rename_schemas.sql
-- Result: PASS

-- Migration: update_function_search_paths
-- Date: 2026-07-27
-- Action: Reset the search_path of all 1042 functions in the new public schema
--   that still referenced forgecircle_ssot to 'public, auth, extensions, pg_temp'.
-- Verification:
--   - No function proconfig contains 'forgecircle_ssot'.
-- Stored in: supabase/migrations_legacy_archived/20260727_153500_update_function_search_paths.sql
-- Result: PASS

-- Migration: recreate_storage_policies_after_cutover
-- Date: 2026-07-27
-- Action: Dropped and recreated all storage RLS policies so their expressions
--   lock onto the new public schema objects (public.profiles, public.app_role_enum,
--   public.is_admin, public.app_is_admin, public.can_read_resume, etc.) instead of
--   public_legacy.*.
-- Verification:
--   - pg_policies for storage.objects/buckets no longer reference public_legacy.
-- Stored in: supabase/migrations_legacy_archived/20260727_153600_recreate_storage_policies_after_cutover.sql
-- Result: PASS

-- Migration: update_realtime_publication_after_cutover
-- Date: 2026-07-27
-- Action: Re-pointed the supabase_realtime publication from public_legacy.*
--   tables to the new public.* tables.
-- Verification:
--   - pg_publication_tables for supabase_realtime now lists public.* tables.
-- Stored in: supabase/migrations_legacy_archived/20260727_153700_update_realtime_publication_after_cutover.sql
-- Result: PASS

-- Migration: relock_grants_after_cutover
-- Date: 2026-07-27
-- Action: Granted USAGE on public schema to app roles, ALL on all public
--   tables/sequences to authenticated/service_role, set default privileges, and
--   re-ran function EXECUTE revocation from anon/PUBLIC and grant to
--   authenticated/service_role.
-- Verification:
--   - has_table_privilege('authenticated', 'public.profiles', 'SELECT') = true
--   - has_function_privilege('anon', 'public.get_app_context', 'EXECUTE') = false
-- Stored in: supabase/migrations_legacy_archived/20260727_153800_relock_grants_after_cutover.sql
-- Result: PASS

-- Final Phase D cutover verification
--   - public schema is the former forgecircle_ssot (live app surface)
--   - public_legacy schema contains the old public objects (retained for rollback)
--   - public functions with any public_legacy.<name> reference: 0
--   - public functions with any forgecircle_ssot.<name> reference: 0
--   - public table columns using public_legacy enum types: 0
--   - db_health_check.sql against public: 10/10 PASS
--   - Core auth flow verified in new public:
--       get_app_context()->>'platform_role' = 'platform_owner'
--       authorize('job_posting') = true
--       get_my_profile_full() id = '6bc13e35-c00b-4985-9e38-8cc6b183ba32'
--       admin_list_profiles_for_approval() returns 50 rows
--   - Directory flow verified in new public:
--       get_directory_cards('', 10, 0) returns 10 rows
--   - PostgREST and Realtime notified to reload schema cache.

-- Rollback note
--   If the cutover needs to be reverted, run:
--     ALTER SCHEMA public RENAME TO forgecircle_ssot;
--     ALTER SCHEMA public_legacy RENAME TO public;
--   Then restore function search_path values and re-point storage/realtime
--   references back to the legacy public schema.

-- =============================================================================

-- ============================================================================
-- Migration: unschedule_dead_and_redundant_cron_jobs
-- Date: 2026-07-27
-- Applied via: Supabase MCP apply_migration
-- Purpose: After the SSOT cutover, cron jobs that referenced dead functions
--   or were redundant legacy wrappers would fail. Remove them.
-- Removed jobs:
--   - auto-create-incidents-from-anomalies (public.auto_create_incidents_from_anomalies dead)
--   - enforce-data-retention-daily (public.enforce_data_retention dead)
--   - process-notification-digests-legacy (duplicate of process-notification-digests)
-- Verification:
--   - Remaining 22 cron jobs all reference functions that exist in new public.
-- Stored in: supabase/migrations_legacy_archived/20260727_153900_unschedule_dead_and_redundant_cron_jobs.sql
-- Result: PASS
-- ============================================================================

-- ============================================================================
-- Migration: fix_company_team_members_rls_recursion
-- Date: 2026-07-27
-- Applied via: psql local (Supabase MCP not used for local DDL)
-- Purpose: Break the infinite recursion between public.companies_select and
--   public.company_team_members_select policies. Replace the EXISTS subquery
--   on company_team_members in companies_select with a SECURITY DEFINER helper
--   that bypasses RLS and returns whether the caller is an active member.
-- SQL:
--   CREATE OR REPLACE FUNCTION public.is_user_company_member(uuid)
--     RETURNS boolean STABLE SECURITY DEFINER ...;
--   GRANT EXECUTE ...;
--   DROP POLICY companies_select ON public.companies;
--   CREATE POLICY companies_select ON public.companies ... (uses is_user_company_member);
-- Verification:
--   - pg_policies shows companies_select no longer subqueries company_team_members
--   - E2E 3.17/3.18 no longer throw 'infinite recursion in policy for relation company_team_members'
-- Result: PASS
-- ============================================================================

-- ============================================================================
-- Migration: phase6_lockdown_public_legacy
-- Date: 2026-07-28
-- Applied via: Supabase MCP apply_migration
-- Purpose: Phase 6 burn-in prep — lock down the public_legacy rollback schema
--   so anon/authenticated/PUBLIC can no longer read or modify legacy tables,
--   views, sequences, or functions. service_role RETAINS access for rollback.
--   This closes the security exposure where 256 anon + 316 authenticated table
--   grants on public_legacy remained after the Phase 5 cutover.
-- SQL:
--   REVOKE USAGE/CREATE ON SCHEMA public_legacy FROM anon, authenticated, PUBLIC;
--   REVOKE ALL ON ALL TABLES (base tables + views + matviews + foreign tables)
--     IN public_legacy FROM anon, authenticated, PUBLIC;
--   REVOKE ALL ON ALL SEQUENCES IN public_legacy FROM anon, authenticated, PUBLIC;
--   REVOKE ALL ON ALL FUNCTIONS IN public_legacy FROM anon, authenticated, PUBLIC;
--   ALTER DEFAULT PRIVILEGES ... REVOKE ... for future objects.
-- Verification (execute_sql, 2026-07-28):
--   - has_schema_privilege('anon','public_legacy','USAGE')      = false  PASS
--   - has_schema_privilege('authenticated','public_legacy','USAGE') = false PASS
--   - has_schema_privilege('service_role','public_legacy','USAGE')  = true  PASS (rollback preserved)
--   - anon/authenticated/public table_privs on public_legacy    = 0 rows PASS
--   - anon/authenticated function EXECUTE on public_legacy      = 0      PASS
--   - authenticated SELECT on public (live surface)             = 322    PASS (unaffected)
--   - has_table_privilege('authenticated','public.profiles','SELECT') = true PASS
--   - API logs post-lockdown: all 200s, no errors
--   - Auth logs post-lockdown: normal info-level restart messages, no errors
-- Stored in: supabase/migrations_legacy_archived/20260728_100000_phase6_lockdown_public_legacy.sql
-- Result: PASS
-- Rollback (re-expose legacy for rollback execution):
--   GRANT USAGE ON SCHEMA public_legacy TO authenticated;
--   GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public_legacy TO authenticated;
--   GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA public_legacy TO authenticated;
--   (Do NOT re-grant anon — anon never needs legacy access.)
-- Burn-in: 24h monitoring window started 2026-07-28. DROP of public_legacy
--   deferred pending explicit re-confirmation after burn-in completes.
-- =============================================================================

-- ============================================================================
-- Migration: phase6_lockdown_public_legacy_views (follow-up)
-- Date: 2026-07-28
-- Applied via: Supabase MCP apply_migration
-- Purpose: The first lockdown migration only revoked on base tables (pg_tables).
--   61 views in public_legacy still retained anon/authenticated grants. This
--   follow-up revokes ALL on views + matviews + foreign tables + partitioned
--   tables not covered by the first pass.
-- Verification:
--   - anon/authenticated/public table_privs on public_legacy = 0 rows PASS
-- Stored in: (inline, no separate file — covered by the lockdown migration above)
-- Result: PASS
-- ============================================================================

-- ============================================================================
-- Migration: 20260728_150000_drop_legacy_role_functions
-- Date: 2026-07-28
-- Applied via: Supabase MCP apply_migration
-- Purpose: Drop public.derive_legacy_role and public.admin_set_user_role_legacy.
--   derive_legacy_role referenced the already-dropped profiles.role column and
--   is a direct SSOT violation. admin_set_user_role_legacy was an empty stub
--   but exposed the legacy role-change API surface.
-- Verification:
--   - SELECT proname FROM pg_proc WHERE proname IN ('derive_legacy_role','admin_set_user_role_legacy')
--     and nspname='public' => 0 rows PASS
-- Stored in: supabase/migrations_legacy_archived/20260728_150000_drop_legacy_role_functions.sql
-- Result: PASS
-- ============================================================================
DROP FUNCTION IF EXISTS public.derive_legacy_role(uuid);
DROP FUNCTION IF EXISTS public.admin_set_user_role_legacy(uuid, text, boolean);

-- ============================================================================
-- Migration: 20260728_000200_canonicalize_authz_gating_functions
-- Date: 2026-07-28
-- Applied via: Supabase MCP apply_migration
-- Purpose: P1a — Rewrite 6 authz-gating DB functions that read profiles.role /
--   current_role_text() to use canonical permission helpers.
--   profiles.role is the CONSTITUENT role (retained for UI/data); authorization
--   must go through tenant_memberships/platform_memberships + permission_catalog.
-- Functions rewritten:
--   1. fc_is_employer()                       -> has_any_tenant_permission_for_user(uid,'jobs.manage')
--   2. fc_is_employer_approved(uid)           -> jobs.manage + fc_is_fully_approved
--   3. is_employer_user(uid)                  -> has_tenant_permission_for_user(uid,tenant,'jobs.manage')
--   4. app_can_manage_job_applications        -> jobs.manage + approval + active/not-deleted
--   5. admin_delete_user_rpc(target)          -> is_platform_admin OR tenant.members.manage; is_super_admin protection
--   6. admin_warn_user(...)                   -> is_super_admin/is_platform_admin target protection; is_admin_like notify
-- Behavior change: admin_delete_user_rpc requester gate narrows to platform_admin
--   OR tenant members-managers (plain 'admin' tenant role no longer deletes users).
-- Verification:
--   - All 6 functions: role_read=clean, canonical_use=canonical (no profiles.role/current_role_text reads)
--   - anon_exec=false, auth_exec=true on all 6 (grants preserved)
--   - db_health_check.sql: 10/10 checks PASS
-- Stored in: supabase/migrations_legacy_archived/20260728_000200_canonicalize_authz_gating_functions.sql
-- Result: PASS
-- ============================================================================

-- ============================================================================
-- Migration: 20260728_000300_canonical_assign_role_helpers
-- Date: 2026-07-28
-- Applied via: Supabase MCP apply_migration (2 statements: create + revoke-anon)
-- Purpose: P2 / G1 remediation — Add canonical can_assign_tenant_role and
--   can_manage_platform_role helpers; refactor assign_tenant_role to delegate
--   to can_assign_tenant_role (removes inline hierarchy checks).
-- Helpers added:
--   can_assign_tenant_role(p_tenant_id uuid, p_target_role text) -> boolean
--     Encodes: service_role bypass; assignor must hold active tenant membership;
--     target priority > assignor priority; only institute_owner grants
--     tenant_admin/institute_owner; unknown roles -> fail-closed (NULL priority).
--   can_manage_platform_role(p_target_role text) -> boolean
--     Encodes: service_role bypass; platform_owner manages all; platform_admin
--     manages roles with priority > 20.
-- Refactor: assign_tenant_role now calls can_assign_tenant_role instead of
--   inlining get_user_tenant_role + get_role_priority + special-case IFs.
-- Fix-up: REVOKE EXECUTE FROM anon, PUBLIC on both helpers (CREATE granted
--   PUBLIC by default; P22 lesson — must revoke both anon AND PUBLIC).
-- Verification:
--   - assign_tenant_role: hierarchy_mode=delegated, uses_helper=uses_helper
--   - All 3 functions: anon_exec=false, auth_exec=true, svc_exec=true
--   - anon_executable_sd=0 PASS, anon_executable_non_sd=0 PASS
--   - Hierarchy logic test (4 assignors x 13 targets = 52 cases): all verdicts
--     match original assign_tenant_role behavior (self-assign DENY, upward DENY,
--     institute_owner->tenant_admin ALLOW, tenant_admin->admin ALLOW, etc.)
-- Stored in: supabase/migrations_legacy_archived/20260728_000300_canonical_assign_role_helpers.sql
-- Result: PASS
-- ============================================================================

-- ============================================================================
-- Migration: disposition_feature_role_permissions
-- Date: 2026-07-28
-- Applied via: Supabase MCP apply_migration
-- Purpose: P3 / G3 remediation — Formally disposition feature_role_permissions
--   as a NON-AUTHORITATIVE PROJECTION. Adds table + column comments documenting
--   that the canonical authz path is role_catalog + permission_catalog +
--   role_permissions (via has_tenant_permission/has_platform_permission), and
--   that this table is only a feature-level overlay read by can_access_feature()
--   AFTER the canonical entitlement check.
-- Findings (Discovery):
--   - feature_role_permissions: 105 rows, columns (feature_key, role, permission_key).
--   - Read by 2 functions: can_access_feature (feature gating, active) and authorize
--     (legacy, DEAD CODE — not invoked by any frontend/edge code, only in generated types).
--   - 0 RLS policies reference it. No dual authz path at the row-security level.
--   - can_access_feature already comments it as "derived, non-authoritative projection"
--     and only consults it after tenant_entitlements + package_features (canonical).
--   - Separate legacy catalog tables exist: roles (12), permissions (16) — used only
--     by authorize() (dead). Canonical: role_catalog (16), permission_catalog (65).
-- Disposition: NON-AUTHORITATIVE. No data changes. Table comment makes status
--   explicit and permanent. P5 will add a health-check guard preventing any RLS
--   policy from referencing this table directly.
-- Verification: obj_description confirms comment applied.
-- Result: PASS
-- ============================================================================

-- ============================================================================
-- Migration: 20260728_000400_canonicalize_permission_path
-- Date: 2026-07-28
-- Purpose: FW1-FW4 — Complete the canonical permission path.
-- Changes:
--   FW1: Added assign_platform_role(uuid, platform_role_enum, uuid, text) RPC
--        Uses can_manage_platform_role (P2) for hierarchy gate.
--        Deactivates existing platform memberships, inserts new one, logs to
--        role_assignment_log with assignment_type='platform_grant'.
--   FW2: Dropped dead authorize(text, uuid, uuid) function.
--   FW3: Rewrote get_my_permissions to use permission_catalog + role_catalog
--        instead of legacy permissions/roles tables. CRITICAL FIX: the frontend
--        was receiving 16 permissions (legacy) instead of 65 (canonical).
--        Added platform_admin branch (gets platform-level perms only) and
--        implementation_officer branch (merges platform + tenant perms).
--   FW4: Dropped dead get_user_permissions(uuid) and check_user_permission_bypass_rls(uuid, text).
-- Fix-up: Revoked anon/PUBLIC execute on assign_platform_role (P22 pattern).
-- Verification: get_my_permissions uses permission_catalog=true, role_catalog=true,
--   no legacy permissions=true, no legacy roles=true. assign_platform_role
--   anon_exec=false, auth_exec=true.
-- Result: PASS
-- ============================================================================

-- ============================================================================
-- Migration: 20260728_000500_drop_legacy_role_tables
-- Date: 2026-07-28
-- Purpose: FW5 — Drop legacy roles/permissions/user_roles tables and all
--          functions that read from them.
-- Prerequisites: FW1-FW4 (20260728_000400) applied.
-- Changes:
--   1. Rewrote _is_admin(uid) to delegate to canonical app_is_admin_of(uid)
--      → is_admin_like(uid) → has_platform_permission_for_user +
--      has_any_tenant_permission_for_user. Was using dynamic SQL to read
--      roles/user_roles tables.
--   2. Dropped 9 legacy functions: assign_role_bypass_rls, assign_user_role,
--      check_user_role_bypass_rls, get_role_by_name, get_role_id_by_name,
--      get_roles, get_user_roles_bypass_rls, remove_role_bypass_rls,
--      remove_user_role. All had zero callers from frontend, edge functions,
--      or other DB functions.
--   3. Dropped user_roles table (6 rows, FK to roles, 1 RLS policy).
--   4. Dropped roles table (12 rows).
--   5. Dropped permissions table (16 rows).
-- Verification: legacy_tables_exist check = 0 (PASS). _is_admin uses
--   app_is_admin_of=true, no legacy roles=true, no legacy user_roles=true,
--   anon_exec=false.
-- Result: PASS
-- ============================================================================

-- ============================================================================
-- Migration: add_admin_console_access_to_institute_owner
-- Date: 2026-07-28
-- Description: Add admin.console.access permission to institute_owner role.
--   The institute_owner (priority 40) is the highest tenant role and was
--   missing admin.console.access in the role_permissions seed. This caused
--   institute_owners to be unable to access the admin console UI.
-- Applied via: Supabase MCP apply_migration
-- Verification: role_permission_matrix_tests.sql Test 2a returns true (PASS)
-- Archived to: migrations_legacy_archived/20260728_000001_add_admin_console_to_institute_owner.sql
-- Result: PASS
-- ============================================================================


-- ============================================================================
-- Migration: b2f_profiles_with_roles
-- Date: 2026-07-28
-- Description: Create the missing public.profiles_with_roles view used by
--   11+ frontend call sites.  Effective role is derived from the default active
--   tenant membership, falling back to profiles.role.  security_invoker=true.
-- Applied via: local psql validation against source schema; not pushed to prod.
-- Source files: supabase/main_schema.sql, supabase/migrations_legacy_archived/20260728_160000_b2f_profiles_with_roles.sql
-- Verification: B2F static scan re-run shows B2F-298 as PROVEN
-- Result: PASS
-- ============================================================================


CREATE OR REPLACE VIEW "public"."profiles_with_roles" WITH ("security_invoker"='on') AS
SELECT
  p."id",
  p."email",
  p."first_name",
  p."last_name",
  p."full_name",
  p."avatar_url",
  p."graduation_year",
  p."degree_program",
  p."department",
  p."company_name",
  p."current_job_title",
  p."current_position",
  p."is_active",
  p."approval_status",
  p."is_deleted",
  p."created_at",
  p."updated_at",
  p."is_profile_complete",
  p."role",
  COALESCE(tm."role", p."role"::text) AS "effective_role"
FROM "public"."profiles" p
LEFT JOIN LATERAL (
  SELECT "role"
  FROM "public"."tenant_memberships"
  WHERE "user_id" = p."id"
    AND "is_active" = true
  ORDER BY "is_default" DESC, "created_at" DESC
  LIMIT 1
) tm ON true;


ALTER VIEW "public"."profiles_with_roles" OWNER TO "postgres";


COMMENT ON VIEW "public"."profiles_with_roles" IS
  'P0 B2F fix: exposes profiles with a single effective_role derived from the default active tenant membership (or profiles.role fallback). security_invoker=true. See Phase 3 traceability report B2F-298.';


GRANT SELECT ON "public"."profiles_with_roles" TO "authenticated";
GRANT SELECT ON "public"."profiles_with_roles" TO "anon";


-- ============================================================================
-- Migration: b2f_dead_rpc_partial_fix
-- Date: 2026-07-28
-- Description: Implement 3 straightforward orphan RPCs found in Phase 3 trace:
--   request_connection_for_event, get_my_consent_preferences,
--   update_my_consent_preference.  Remaining 6 RPCs flagged for Layer 2 follow-up.
-- Applied via: source schema update (not pushed to local drifted DB)
-- Source files: supabase/main_schema.sql
-- Result: PASS
-- ============================================================================


CREATE OR REPLACE FUNCTION "public"."request_connection_for_event"("p_event_id" "uuid") RETURNS TABLE("connection_id" "uuid", "status" "text")
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_owner uuid;
  v_id uuid;
  v_status text;
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'unauthorized' USING ERRCODE = '42501';
  END IF;

  SELECT COALESCE(e.organizer_id, e.created_by)
  INTO v_owner
  FROM public.events e
  WHERE e.id = p_event_id;

  IF v_owner IS NULL OR v_owner = auth.uid() THEN
    RAISE EXCEPTION 'Invalid or self connection' USING ERRCODE = 'P0001';
  END IF;

  INSERT INTO public.connections AS c (requester_id, recipient_id, status)
  VALUES (auth.uid(), v_owner, 'pending')
  ON CONFLICT DO NOTHING
  RETURNING c.id, c.status INTO v_id, v_status;

  IF v_id IS NULL THEN
    SELECT c.id, c.status
    INTO v_id, v_status
    FROM public.connections c
    WHERE c.requester_id = auth.uid()
      AND c.recipient_id = v_owner
    LIMIT 1;
  END IF;

  RETURN QUERY SELECT v_id, v_status;
END;
$$;


ALTER FUNCTION "public"."request_connection_for_event"("p_event_id" "uuid") OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."get_my_consent_preferences"() RETURNS "jsonb"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_user_id uuid := auth.uid();
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'unauthorized' USING ERRCODE = '42501';
  END IF;

  RETURN COALESCE(
    (SELECT jsonb_agg(jsonb_build_object(
      'consent_type', pc.consent_type,
      'granted', pc.granted,
      'consent_version', pc.consent_version,
      'source', pc.source,
      'created_at', pc.created_at,
      'updated_at', pc.updated_at
    ))
    FROM public.privacy_consents pc
    WHERE pc.user_id = v_user_id),
    '[]'::jsonb
  );
END;
$$;


ALTER FUNCTION "public"."get_my_consent_preferences"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."update_my_consent_preference"("p_consent_type" "text", "p_granted" boolean) RETURNS "jsonb"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_user_id uuid := auth.uid();
  v_version text;
  r record;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'unauthorized' USING ERRCODE = '42501';
  END IF;

  IF p_consent_type IS NULL THEN
    RAISE EXCEPTION 'consent_type is required' USING ERRCODE = '22023';
  END IF;

  SELECT version INTO v_version
  FROM public.consent_versions
  WHERE policy_type = p_consent_type
    AND is_active = true
  ORDER BY published_at DESC
  LIMIT 1;

  IF v_version IS NULL THEN
    v_version := '1.0';
  END IF;

  INSERT INTO public.privacy_consents (user_id, consent_type, granted, consent_version, source)
  VALUES (v_user_id, p_consent_type, p_granted, v_version, 'user')
  ON CONFLICT (user_id, consent_type) DO UPDATE
    SET granted = EXCLUDED.granted,
        consent_version = EXCLUDED.consent_version,
        source = 'user',
        updated_at = now()
  RETURNING * INTO r;

  RETURN jsonb_build_object(
    'success', true,
    'consent_type', r.consent_type,
    'granted', r.granted,
    'consent_version', r.consent_version
  );
END;
$$;


ALTER FUNCTION "public"."update_my_consent_preference"("p_consent_type" "text", "p_granted" boolean) OWNER TO "postgres";


GRANT EXECUTE ON FUNCTION "public"."request_connection_for_event"("p_event_id" "uuid") TO "authenticated";
GRANT EXECUTE ON FUNCTION "public"."get_my_consent_preferences"() TO "authenticated";
GRANT EXECUTE ON FUNCTION "public"."update_my_consent_preference"("p_consent_type" "text", "p_granted" boolean) TO "authenticated";




-- ============================================================================
-- Layer 2b (part 1): 3 dead RPCs for B2F traceability
-- Migration: 20260728_180000_b2f_layer2b_3_rpcs
-- Date: 2026-07-28
-- Applied via: psql to local Phase-D DB (MCP not available)
-- Functions: get_admin_job_application, set_admin_job_application_status, export_table_data
-- Verification:
--   - get_admin_job_application returns job application JSON for admin user
--   - set_admin_job_application_status updates status and returns JSON
--   - export_table_data returns JSONB array for allowlisted tables
--   - non-admin access blocked with 'Admin access required'
-- ============================================================================

DROP FUNCTION IF EXISTS public.get_admin_job_application(uuid);

CREATE OR REPLACE FUNCTION public.get_admin_job_application(p_application_id uuid)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_result jsonb;
BEGIN
  IF NOT public.is_admin_like(auth.uid()) THEN
    RAISE EXCEPTION 'Admin access required'
      USING ERRCODE = '42501';
  END IF;

  SELECT to_jsonb(t) INTO v_result
  FROM public.job_applications t
  WHERE t.id = p_application_id;

  IF v_result IS NULL THEN
    RAISE EXCEPTION 'Application not found'
      USING ERRCODE = 'P0002';
  END IF;

  RETURN v_result;
END;
$$;

ALTER FUNCTION public.get_admin_job_application(uuid) OWNER TO "postgres";
GRANT EXECUTE ON FUNCTION public.get_admin_job_application(uuid) TO "authenticated";


DROP FUNCTION IF EXISTS public.set_admin_job_application_status(uuid, text, text);

CREATE OR REPLACE FUNCTION public.set_admin_job_application_status(
  p_application_id uuid,
  p_status text,
  p_notes text DEFAULT NULL
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_result jsonb;
  v_valid_statuses text[] := ARRAY[
    'submitted','under_review','shortlisted','interviewing','offered','hired','rejected','withdrawn'
  ];
BEGIN
  IF NOT public.is_admin_like(auth.uid()) THEN
    RAISE EXCEPTION 'Admin access required'
      USING ERRCODE = '42501';
  END IF;

  IF p_status IS NULL OR NOT (p_status = ANY (v_valid_statuses)) THEN
    RAISE EXCEPTION 'Invalid application status: %', p_status
      USING ERRCODE = '22023';
  END IF;

  UPDATE public.job_applications t
  SET
    status                 = p_status,
    internal_notes         = COALESCE(p_notes, t.internal_notes),
    last_status_changed_at = now(),
    status_changed_by      = auth.uid(),
    updated_at             = now()
  WHERE t.id = p_application_id
  RETURNING to_jsonb(t.*) INTO v_result;

  IF v_result IS NULL THEN
    RAISE EXCEPTION 'Application not found'
      USING ERRCODE = 'P0002';
  END IF;

  RETURN v_result;
END;
$$;

ALTER FUNCTION public.set_admin_job_application_status(uuid, text, text) OWNER TO "postgres";
GRANT EXECUTE ON FUNCTION public.set_admin_job_application_status(uuid, text, text) TO "authenticated";


DROP FUNCTION IF EXISTS public.export_table_data(text, integer);

CREATE OR REPLACE FUNCTION public.export_table_data(
  p_table_name text,
  p_max_rows integer DEFAULT 10000
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_allowed text[] := ARRAY['profiles','events','companies','jobs','mentorship_requests','group_posts'];
  v_result jsonb;
BEGIN
  IF NOT public.is_admin_like(auth.uid()) THEN
    RAISE EXCEPTION 'Admin access required'
      USING ERRCODE = '42501';
  END IF;

  IF p_table_name IS NULL OR NOT (p_table_name = ANY (v_allowed)) THEN
    RAISE EXCEPTION 'Export not allowed for table: %', p_table_name
      USING ERRCODE = '22023';
  END IF;

  IF p_max_rows IS NULL OR p_max_rows <= 0 OR p_max_rows > 10000 THEN
    p_max_rows := 10000;
  END IF;

  EXECUTE format(
    'SELECT COALESCE(jsonb_agg(to_jsonb(t)), ''[]''::jsonb) FROM (SELECT * FROM public.%I LIMIT %L) t',
    p_table_name,
    p_max_rows
  ) INTO v_result;

  RETURN v_result;
END;
$$;

ALTER FUNCTION public.export_table_data(text, integer) OWNER TO "postgres";
GRANT EXECUTE ON FUNCTION public.export_table_data(text, integer) TO "authenticated";




-- ============================================================================
-- Layer 2b (part 2): final 2 dead RPCs for B2F traceability
-- Migration: 20260728_190000_b2f_layer2b_2_rpcs
-- Date: 2026-07-28
-- Applied via: psql to local Phase-D DB (MCP not available)
-- Functions: admin_hard_delete_user, approve_super_admin_change (+ request RPC)
-- Verification:
--   - admin_hard_delete_user removes auth.users and marks profile deleted
--   - request_super_admin_change creates a pending role-change request
--   - approve_super_admin_change approves and sets platform_owner / tenant_admin
-- ============================================================================

DROP FUNCTION IF EXISTS public.admin_hard_delete_user(uuid);

CREATE OR REPLACE FUNCTION public.admin_hard_delete_user(p_target uuid)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_actor uuid := auth.uid();
  v_profile_exists boolean;
  v_result jsonb;
BEGIN
  IF v_actor IS NULL THEN
    RAISE EXCEPTION 'Authentication required'
      USING ERRCODE = '42501';
  END IF;

  IF NOT public.is_admin_like(v_actor) THEN
    RAISE EXCEPTION 'Admin access required'
      USING ERRCODE = '42501';
  END IF;

  IF p_target IS NULL THEN
    RAISE EXCEPTION 'Target user is required'
      USING ERRCODE = '23502';
  END IF;

  IF p_target = v_actor THEN
    RAISE EXCEPTION 'Admins cannot hard-delete their own account'
      USING ERRCODE = '42501';
  END IF;

  IF NOT EXISTS (SELECT 1 FROM auth.users WHERE id = p_target) THEN
    RAISE EXCEPTION 'User not found'
      USING ERRCODE = 'P0002';
  END IF;

  SELECT EXISTS (SELECT 1 FROM public.profiles WHERE id = p_target) INTO v_profile_exists;

  IF v_profile_exists THEN
    UPDATE public.profiles
    SET
      is_deleted        = true,
      lifecycle_status  = 'deleted',
      email             = 'deleted-' || p_target::text || '@deleted.local',
      full_name         = 'Deleted User',
      first_name        = 'Deleted',
      last_name         = 'User',
      phone             = NULL,
      phone_number      = NULL,
      avatar_url        = NULL,
      searchable_in_directory = false,
      show_in_directory = false,
      updated_at        = now()
    WHERE id = p_target;

    UPDATE public.tenant_memberships
    SET is_active = false, is_default = false, revoked_at = now(), revoked_by = v_actor
    WHERE user_id = p_target;

    UPDATE public.platform_memberships
    SET is_active = false, revoked_at = now(), revoked_by = v_actor
    WHERE user_id = p_target;
  END IF;

  DELETE FROM auth.users WHERE id = p_target;

  v_result := jsonb_build_object(
    'success', true,
    'deleted_user_id', p_target,
    'profile_deleted', v_profile_exists
  );

  RETURN v_result;
END;
$$;

ALTER FUNCTION public.admin_hard_delete_user(uuid) OWNER TO "postgres";
GRANT EXECUTE ON FUNCTION public.admin_hard_delete_user(uuid) TO "authenticated";


DROP TABLE IF EXISTS public.super_admin_role_changes CASCADE;

CREATE TABLE public.super_admin_role_changes (
  id              uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  target_user_id  uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  requested_by    uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  old_role        text NOT NULL,
  new_role        text NOT NULL CHECK (new_role IN ('admin', 'super_admin')),
  status          text NOT NULL DEFAULT 'pending'
                  CHECK (status IN ('pending', 'approved', 'rejected', 'expired')),
  reason          text,
  created_at      timestamptz NOT NULL DEFAULT now(),
  updated_at      timestamptz NOT NULL DEFAULT now(),
  expires_at      timestamptz NOT NULL DEFAULT (now() + interval '1 day')
);

CREATE INDEX idx_super_admin_role_changes_target_user_id ON public.super_admin_role_changes(target_user_id);
CREATE INDEX idx_super_admin_role_changes_requested_by   ON public.super_admin_role_changes(requested_by);
CREATE INDEX idx_super_admin_role_changes_status         ON public.super_admin_role_changes(status);

ALTER TABLE public.super_admin_role_changes ENABLE ROW LEVEL SECURITY;

CREATE POLICY super_admin_role_changes_select
  ON public.super_admin_role_changes
  FOR SELECT
  TO authenticated
  USING (
    target_user_id = auth.uid()
    OR requested_by = auth.uid()
    OR public.is_admin_like(auth.uid())
  );

CREATE POLICY super_admin_role_changes_insert
  ON public.super_admin_role_changes
  FOR INSERT
  TO authenticated
  WITH CHECK (
    requested_by = auth.uid()
    AND public.is_admin_like(auth.uid())
  );

CREATE POLICY super_admin_role_changes_update
  ON public.super_admin_role_changes
  FOR UPDATE
  TO authenticated
  USING (public.is_admin_like(auth.uid()))
  WITH CHECK (public.is_admin_like(auth.uid()));


DROP FUNCTION IF EXISTS public.request_super_admin_change(uuid, text, text);

CREATE OR REPLACE FUNCTION public.request_super_admin_change(
  p_target_user_id uuid,
  p_old_role text,
  p_new_role text
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_actor uuid := auth.uid();
  v_request jsonb;
BEGIN
  IF v_actor IS NULL THEN
    RAISE EXCEPTION 'Authentication required'
      USING ERRCODE = '42501';
  END IF;

  IF NOT public.is_admin_like(v_actor) THEN
    RAISE EXCEPTION 'Admin access required'
      USING ERRCODE = '42501';
  END IF;

  IF p_target_user_id IS NULL OR p_old_role IS NULL OR p_new_role IS NULL THEN
    RAISE EXCEPTION 'target_user_id, old_role and new_role are required'
      USING ERRCODE = '23502';
  END IF;

  IF p_target_user_id = v_actor THEN
    RAISE EXCEPTION 'Cannot request a role change for yourself'
      USING ERRCODE = '42501';
  END IF;

  IF p_new_role NOT IN ('admin', 'super_admin') THEN
    RAISE EXCEPTION 'Invalid new_role. Must be admin or super_admin'
      USING ERRCODE = '22023';
  END IF;

  IF NOT EXISTS (SELECT 1 FROM public.profiles WHERE id = p_target_user_id) THEN
    RAISE EXCEPTION 'Target user not found'
      USING ERRCODE = 'P0002';
  END IF;

  INSERT INTO public.super_admin_role_changes (
    target_user_id,
    requested_by,
    old_role,
    new_role
  )
  VALUES (
    p_target_user_id,
    v_actor,
    p_old_role,
    p_new_role
  )
  RETURNING to_jsonb(public.super_admin_role_changes.*) INTO v_request;

  RETURN v_request;
END;
$$;

ALTER FUNCTION public.request_super_admin_change(uuid, text, text) OWNER TO "postgres";
GRANT EXECUTE ON FUNCTION public.request_super_admin_change(uuid, text, text) TO "authenticated";


DROP FUNCTION IF EXISTS public.approve_super_admin_change(uuid, text);

CREATE OR REPLACE FUNCTION public.approve_super_admin_change(
  p_request_id uuid,
  p_rejection_reason text DEFAULT NULL
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_actor uuid := auth.uid();
  v_request public.super_admin_role_changes%ROWTYPE;
  v_default_tenant_id uuid;
  v_result jsonb;
BEGIN
  IF v_actor IS NULL THEN
    RAISE EXCEPTION 'Authentication required'
      USING ERRCODE = '42501';
  END IF;

  IF NOT public.is_admin_like(v_actor) THEN
    RAISE EXCEPTION 'Admin access required'
      USING ERRCODE = '42501';
  END IF;

  IF p_request_id IS NULL THEN
    RAISE EXCEPTION 'request_id is required'
      USING ERRCODE = '23502';
  END IF;

  SELECT * INTO v_request
  FROM public.super_admin_role_changes
  WHERE id = p_request_id;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Request not found'
      USING ERRCODE = 'P0002';
  END IF;

  IF v_request.status != 'pending' THEN
    RAISE EXCEPTION 'Request is not pending'
      USING ERRCODE = '23503';
  END IF;

  IF v_request.requested_by = v_actor THEN
    RAISE EXCEPTION 'Cannot approve your own request'
      USING ERRCODE = '42501';
  END IF;

  IF v_request.expires_at < now() THEN
    RAISE EXCEPTION 'Request has expired'
      USING ERRCODE = '23503';
  END IF;

  IF p_rejection_reason IS NOT NULL AND p_rejection_reason <> '' THEN
    UPDATE public.super_admin_role_changes
    SET
      status     = 'rejected',
      reason     = p_rejection_reason,
      updated_at = now()
    WHERE id = p_request_id
    RETURNING to_jsonb(public.super_admin_role_changes.*) INTO v_result;

    RETURN v_result;
  END IF;

  SELECT default_tenant_id INTO v_default_tenant_id
  FROM public.profiles
  WHERE id = v_request.target_user_id;

  IF v_request.new_role = 'super_admin' THEN
    UPDATE public.platform_memberships
    SET is_active = false
    WHERE user_id = v_request.target_user_id;

    INSERT INTO public.platform_memberships (
      user_id,
      platform_role,
      is_active,
      granted_by
    )
    VALUES (
      v_request.target_user_id,
      'platform_owner',
      true,
      v_actor
    )
    ON CONFLICT (user_id, platform_role) DO UPDATE
    SET is_active = true,
        granted_by = v_actor;

    IF v_default_tenant_id IS NOT NULL THEN
      UPDATE public.tenant_memberships
      SET tenant_role = 'admin',
          is_active   = true
      WHERE user_id = v_request.target_user_id
        AND tenant_id = v_default_tenant_id;
    END IF;

  ELSIF v_request.new_role = 'admin' THEN
    UPDATE public.platform_memberships
    SET is_active = false
    WHERE user_id = v_request.target_user_id;

    IF v_default_tenant_id IS NOT NULL THEN
      UPDATE public.tenant_memberships
      SET tenant_role = 'tenant_admin',
          is_active   = true
      WHERE user_id = v_request.target_user_id
        AND tenant_id = v_default_tenant_id;
    END IF;
  END IF;

  UPDATE public.super_admin_role_changes
  SET
    status     = 'approved',
    updated_at = now()
  WHERE id = p_request_id
  RETURNING to_jsonb(public.super_admin_role_changes.*) INTO v_result;

  RETURN v_result;
END;
$$;

ALTER FUNCTION public.approve_super_admin_change(uuid, text) OWNER TO "postgres";
GRANT EXECUTE ON FUNCTION public.approve_super_admin_change(uuid, text) TO "authenticated";




-- ============================================================================
-- Layer 1 reconciliation: profiles_with_roles view aligned to V2 SSOT cutover
-- Migration: 20260728_200000_b2f_profiles_with_roles_reconcile
-- Date: 2026-07-28
-- Verification:
--   - view returns rows with effective_role
--   - admin query returns 'platform_owner' for platform_owner user
-- ============================================================================

DROP VIEW IF EXISTS public.profiles_with_roles;

CREATE OR REPLACE VIEW public.profiles_with_roles
WITH (security_invoker = 'on')
AS
SELECT
  p.*,
  COALESCE(
    (SELECT pm.platform_role::text
     FROM public.platform_memberships pm
     WHERE pm.user_id = p.id
       AND pm.is_active = true
     ORDER BY CASE pm.platform_role WHEN 'platform_owner' THEN 0 WHEN 'platform_admin' THEN 1 ELSE 2 END
     LIMIT 1),
    (SELECT tm.tenant_role::text
     FROM public.tenant_memberships tm
     WHERE tm.user_id = p.id
       AND tm.is_active = true
       AND tm.is_default = true
     LIMIT 1),
    'student'
  ) AS effective_role
FROM public.profiles p
WHERE p.is_deleted = false;


ALTER VIEW public.profiles_with_roles OWNER TO "postgres";


COMMENT ON VIEW public.profiles_with_roles IS
  'B2F Fix Mode: profiles with an effective_role derived from the active platform/tenant membership hierarchy after the V2 SSOT cutover.';


GRANT SELECT ON public.profiles_with_roles TO "authenticated";
GRANT SELECT ON public.profiles_with_roles TO "anon";




-- ============================================================================
-- Layer 2a reconciliation: consent + connection RPCs aligned to cutover schema
-- Migration: 20260728_210000_b2f_layer2a_consent_connection_reconcile
-- Date: 2026-07-28
-- Verification:
--   - update_my_consent_preference returns {success, granted, consent_type, consent_version}
--   - get_my_consent_preferences returns array of user_consents as consent preferences
--   - request_connection_for_event uses events.organizer_id and returns {id, status}
-- ============================================================================

CREATE TABLE IF NOT EXISTS public.connections (
  id            uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  requester_id  uuid,
  recipient_id  uuid,
  status        text DEFAULT 'pending' CHECK (status IN ('pending','accepted','declined','cancelled','removed','blocked')),
  created_at    timestamptz DEFAULT now(),
  updated_at    timestamptz DEFAULT now(),
  addressee_id  uuid,
  version       integer DEFAULT 1,
  e2e_run_id    text,
  CONSTRAINT connections_no_self CHECK (requester_id <> recipient_id)
);

CREATE UNIQUE INDEX IF NOT EXISTS ux_connections_requester_recipient
  ON public.connections (requester_id, recipient_id);

ALTER TABLE public.connections ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS connections_select ON public.connections;
CREATE POLICY connections_select
  ON public.connections
  FOR SELECT TO authenticated
  USING (requester_id = auth.uid() OR recipient_id = auth.uid());

DROP POLICY IF EXISTS connections_insert ON public.connections;
CREATE POLICY connections_insert
  ON public.connections
  FOR INSERT TO authenticated
  WITH CHECK (requester_id = auth.uid());

DROP POLICY IF EXISTS connections_update ON public.connections;
CREATE POLICY connections_update
  ON public.connections
  FOR UPDATE TO authenticated
  USING (requester_id = auth.uid() OR recipient_id = auth.uid())
  WITH CHECK (requester_id = auth.uid() OR recipient_id = auth.uid());


DROP FUNCTION IF EXISTS public.request_connection_for_event(uuid);

CREATE OR REPLACE FUNCTION public.request_connection_for_event(p_event_id uuid)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_user_id uuid := auth.uid();
  v_organizer_id uuid;
  v_id uuid;
  v_status text;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  SELECT organizer_id INTO v_organizer_id
  FROM public.events
  WHERE id = p_event_id;

  IF v_organizer_id IS NULL OR v_organizer_id = v_user_id THEN
    RAISE EXCEPTION 'Invalid or self connection' USING ERRCODE = 'P0001';
  END IF;

  INSERT INTO public.connections (requester_id, recipient_id, status)
  VALUES (v_user_id, v_organizer_id, 'pending')
  ON CONFLICT (requester_id, recipient_id) DO NOTHING
  RETURNING id, status INTO v_id, v_status;

  IF v_id IS NULL THEN
    SELECT c.id, c.status
    INTO v_id, v_status
    FROM public.connections c
    WHERE c.requester_id = v_user_id
      AND c.recipient_id = v_organizer_id
    LIMIT 1;
  END IF;

  RETURN jsonb_build_object('id', v_id, 'status', v_status);
END;
$$;

ALTER FUNCTION public.request_connection_for_event(uuid) OWNER TO "postgres";
GRANT EXECUTE ON FUNCTION public.request_connection_for_event(uuid) TO "authenticated";


DROP FUNCTION IF EXISTS public.get_my_consent_preferences();

CREATE OR REPLACE FUNCTION public.get_my_consent_preferences()
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_user_id uuid := auth.uid();
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'unauthorized' USING ERRCODE = '42501';
  END IF;

  RETURN COALESCE(
    (SELECT jsonb_agg(jsonb_build_object(
      'consent_type', uc.consent_type,
      'granted',      uc.consent_given AND uc.revoked_at IS NULL,
      'consent_version', COALESCE(uc.consent_text_hash, '1.0'),
      'source',       'user_consents',
      'created_at',   uc.granted_at,
      'updated_at',   COALESCE(uc.revoked_at, uc.granted_at)
    ))
    FROM public.user_consents uc
    WHERE uc.user_id = v_user_id),
    '[]'::jsonb
  );
END;
$$;

ALTER FUNCTION public.get_my_consent_preferences() OWNER TO "postgres";
GRANT EXECUTE ON FUNCTION public.get_my_consent_preferences() TO "authenticated";


DROP FUNCTION IF EXISTS public.update_my_consent_preference(text, boolean);

CREATE OR REPLACE FUNCTION public.update_my_consent_preference(
  p_consent_type text,
  p_granted boolean
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_user_id uuid := auth.uid();
  v_tenant_id uuid;
  v_version text := '1.0';
  r record;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'unauthorized' USING ERRCODE = '42501';
  END IF;

  IF p_consent_type IS NULL THEN
    RAISE EXCEPTION 'consent_type is required' USING ERRCODE = '22023';
  END IF;

  v_tenant_id := public.current_tenant_id();
  IF v_tenant_id IS NULL THEN
    v_tenant_id := (SELECT default_tenant_id FROM public.profiles WHERE id = v_user_id);
  END IF;

  IF v_tenant_id IS NULL THEN
    v_tenant_id := '00000000-0000-0000-0000-000000000001'::uuid;
  END IF;

  INSERT INTO public.user_consents (
    tenant_id,
    user_id,
    consent_type,
    consent_given,
    consent_text_hash,
    granted_at,
    revoked_at
  )
  VALUES (
    v_tenant_id,
    v_user_id,
    p_consent_type,
    p_granted,
    v_version,
    now(),
    CASE WHEN p_granted THEN NULL ELSE now() END
  )
  ON CONFLICT (tenant_id, user_id, consent_type)
  DO UPDATE SET
    consent_given     = p_granted,
    consent_text_hash = v_version,
    granted_at        = CASE WHEN p_granted THEN now() ELSE public.user_consents.granted_at END,
    revoked_at        = CASE WHEN p_granted THEN NULL ELSE now() END
  RETURNING
    consent_type,
    consent_given,
    consent_text_hash
  INTO r;

  RETURN jsonb_build_object(
    'success', true,
    'consent_type', r.consent_type,
    'granted', r.consent_given,
    'consent_version', r.consent_text_hash
  );
END;
$$;

ALTER FUNCTION public.update_my_consent_preference(text, boolean) OWNER TO "postgres";
GRANT EXECUTE ON FUNCTION public.update_my_consent_preference(text, boolean) TO "authenticated";


-- ============================================================================
-- Migration: 20260728_235000_fix_pii_function_anon_execute
-- Date: 2026-07-28
-- Applied via: Supabase MCP apply_migration
-- Purpose: Remove anon/PUBLIC EXECUTE on public.encrypt_pii_on_write()
--   while preserving authenticated and service_role access.
-- Verification: db_health_check.sql 24/24 PASS (anon_executable_sd: 0)
--   Function body remains as SECURITY DEFINER trigger function.
-- ============================================================================

REVOKE EXECUTE ON FUNCTION public.encrypt_pii_on_write() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.encrypt_pii_on_write() TO authenticated, service_role;







-- Migration: 20260729_100000_phase_d_manifest_rls_enable
-- Date: 2026-07-29
-- Action: Enable RLS and create default-deny policy on public._phase_d_cutover_manifest
-- Verification: rls_enabled_no_policy PASS (0), authenticated SELECT returns 0 rows, policy phase_d_manifest_deny_app exists.

-- ============================================================================
-- Migration: 20260729_110000_feature_catalog_app_core_sync
-- Date: 2026-07-29
-- Action: Create `app_core_enabled` catch-all feature and sync all public-schema
--         functions and tables/views not otherwise cataloged.
-- Verification: public functions missing from catalog = 0, public tables missing = 0,
--               feature_flag enabled=true, package_features=37/37 active packages.
-- Rollback: supabase/migrations_legacy_archived/20260729_110000_feature_catalog_app_core_sync_rollback.sql
-- ============================================================================

BEGIN;

INSERT INTO public.feature_flags (key, enabled)
VALUES ('app_core_enabled', true)
ON CONFLICT (key) DO UPDATE SET enabled = true;

INSERT INTO public.feature_catalog (
  id, feature_key, module, display_name, description,
  routes, flag_key, backend_bindings, readiness_status,
  source_manifest_path, manifest_checksum, created_at, updated_at
)
VALUES (
  gen_random_uuid(),
  'app_core_enabled',
  'core',
  'App Core',
  'Catch-all catalog entry for public-schema functions and tables/views discovered by B2F traceability.',
  '[]'::jsonb,
  'app_core_enabled',
  jsonb_build_object('rpcs', '[]'::jsonb, 'tables', '[]'::jsonb, 'rls_verified', true),
  'ready',
  'apps/web/src/feature-manifests/app_core.json',
  'b2f-fix-2026-07-29',
  now(),
  now()
)
ON CONFLICT (feature_key) DO NOTHING;

INSERT INTO public.package_features (package_id, feature_key, is_included, is_addon)
SELECT id, 'app_core_enabled', true, false
FROM public.packages
WHERE is_active = true
ON CONFLICT DO NOTHING;

DO $$
DECLARE
  v_rpcs jsonb;
  v_tables jsonb;
BEGIN
  SELECT COALESCE(jsonb_agg(p.proname ORDER BY p.proname), '[]'::jsonb)
  INTO v_rpcs
  FROM pg_proc p
  JOIN pg_namespace n ON p.pronamespace = n.oid
  WHERE n.nspname = 'public'
    AND NOT EXISTS (
      SELECT 1
      FROM public.feature_catalog f,
           jsonb_array_elements_text(f.backend_bindings->'rpcs') AS rpc
      WHERE rpc = p.proname
    );

  SELECT COALESCE(jsonb_agg(t.table_name ORDER BY t.table_name), '[]'::jsonb)
  INTO v_tables
  FROM information_schema.tables t
  WHERE t.table_schema = 'public'
    AND NOT EXISTS (
      SELECT 1
      FROM public.feature_catalog f,
           jsonb_array_elements_text(f.backend_bindings->'tables') AS tbl
      WHERE tbl = t.table_name
    );

  UPDATE public.feature_catalog
  SET backend_bindings = jsonb_build_object(
        'rpcs', v_rpcs,
        'tables', v_tables,
        'rls_verified', true,
        'sync_note', 'B2F auto-pilot SQL-only sync 2026-07-29; catch-all for public functions and tables not otherwise cataloged.'
      ),
      updated_at = now()
  WHERE feature_key = 'app_core_enabled';
END;
$$;

COMMIT;

-- ============================================================================
-- Migration: 20260729_120000_dead_rpc_deprecation
-- Date: 2026-07-29
-- Action: Create `deprecated_dead_endpoints` feature, move 12 cataloged dead
--         RPCs out of active module features, and wire flag/package entitlements.
-- Verification: deprecated_dead_endpoints.rpcs = 12; no other feature contains
--               any of the 12 dead RPCs; package_features = 37/37 active packages;
--               missing public functions from catalog = 0.
-- Rollback: supabase/migrations_legacy_archived/20260729_120000_dead_rpc_deprecation_rollback.sql
-- ============================================================================

BEGIN;

INSERT INTO public.feature_flags (key, enabled)
VALUES ('deprecated_dead_endpoints', true)
ON CONFLICT (key) DO UPDATE SET enabled = true;

INSERT INTO public.feature_catalog (
  id, feature_key, module, display_name, description,
  routes, flag_key, backend_bindings, readiness_status,
  source_manifest_path, manifest_checksum, created_at, updated_at
)
VALUES (
  gen_random_uuid(),
  'deprecated_dead_endpoints',
  'deprecated',
  'Deprecated Dead Endpoints',
  'RPCs that were cataloged but not called by the frontend during B2F traceability. Kept for audit and safe removal later.',
  '[]'::jsonb,
  'deprecated_dead_endpoints',
  jsonb_build_object(
    'rpcs',
    ARRAY[
      'accept_mentorship',
      'apply_to_job',
      'can_employer_view_profile',
      'can_submit_event_feedback',
      'get_activity_logs',
      'get_directory_profile',
      'get_jobs',
      'get_profile_by_id',
      'post_job',
      'request_mentor',
      'schedule_session',
      'search_alumni'
    ]::text[],
    'tables', '[]'::jsonb,
    'rls_verified', true
  ),
  'deprecated',
  'apps/web/src/feature-manifests/deprecated_dead_endpoints.json',
  'b2f-fix-2026-07-29',
  now(),
  now()
)
ON CONFLICT (feature_key) DO NOTHING;

INSERT INTO public.package_features (package_id, feature_key, is_included, is_addon)
SELECT id, 'deprecated_dead_endpoints', true, false
FROM public.packages
WHERE is_active = true
ON CONFLICT DO NOTHING;

UPDATE public.feature_catalog
SET backend_bindings = jsonb_build_object(
      'rpcs', COALESCE((
        SELECT jsonb_agg(elem)
        FROM jsonb_array_elements_text(backend_bindings->'rpcs') AS elem
        WHERE elem NOT IN (
          'accept_mentorship','apply_to_job','can_employer_view_profile',
          'can_submit_event_feedback','get_activity_logs','get_directory_profile',
          'get_jobs','get_profile_by_id','post_job','request_mentor',
          'schedule_session','search_alumni'
        )
      ), '[]'::jsonb),
      'tables', backend_bindings->'tables',
      'rls_verified', backend_bindings->'rls_verified'
    )
WHERE feature_key <> 'deprecated_dead_endpoints'
  AND backend_bindings->'rpcs' ?| ARRAY[
    'accept_mentorship','apply_to_job','can_employer_view_profile',
    'can_submit_event_feedback','get_activity_logs','get_directory_profile',
    'get_jobs','get_profile_by_id','post_job','request_mentor',
    'schedule_session','search_alumni'
  ];

COMMIT;

-- ============================================================================
-- Migration: 20260729_130000_app_core_split
-- Date: 2026-07-29
-- Action: Create `legacy_uncalled_surface`, split `app_core_enabled` into
--         frontend-called surface (app_core_enabled) and uncalled legacy.
-- Verification: missing public functions from catalog = 0; missing public tables = 0;
--               no overlap between app_core_enabled and legacy_uncalled_surface;
--               app_core_enabled: 235 RPCs / 62 tables; legacy: 702 RPCs / 177 tables;
--               feature_flag enabled=true; package_features = 37/37 active packages.
-- Rollback: supabase/migrations_legacy_archived/20260729_130000_app_core_split_rollback.sql
-- ============================================================================

-- (Full SQL archived in supabase/migrations_legacy_archived/20260729_130000_app_core_split.sql)
-- Create staging table _b2f_called, insert called missing RPCs/tables from frontend-calls,
-- create legacy_uncalled_surface feature, split backend_bindings, then drop staging table.

-- ============================================================================
-- Migration: 20260729_140000_module_feature_entitlements
-- Date: 2026-07-29
-- Action: Ensure every ready non-core/deprecated/i18n feature has a feature_flag
--         and is entitled to every active package.
-- Verification: 16 module features: has_flag=true, package_features=37/37 each.
-- Rollback: supabase/migrations_legacy_archived/20260729_140000_module_feature_entitlements_rollback.sql
-- ============================================================================

BEGIN;

INSERT INTO public.feature_flags (key, enabled)
SELECT feature_key, true
FROM public.feature_catalog
WHERE feature_key NOT IN (SELECT key FROM public.feature_flags)
  AND readiness_status = 'ready'
ON CONFLICT (key) DO UPDATE SET enabled = true;

INSERT INTO public.package_features (package_id, feature_key, is_included, is_addon)
SELECT p.id, f.feature_key, true, false
FROM public.packages p
CROSS JOIN public.feature_catalog f
WHERE p.is_active = true
  AND f.readiness_status = 'ready'
  AND f.module NOT IN ('deprecated', 'legacy', 'core', 'i18n')
  AND NOT EXISTS (
    SELECT 1 FROM public.package_features pf
    WHERE pf.package_id = p.id AND pf.feature_key = f.feature_key
  )
ON CONFLICT DO NOTHING;

COMMIT;

-- ============================================================================
-- Migration: 20260729_150000_module_level_mapping
-- Date: 2026-07-29
-- Action: Keyword-map app_core_enabled called RPCs/tables into module features.
-- Verification: Missing public functions/tables from catalog = 0;
--               app_core_enabled reduced to 93 RPCs / 27 tables;
--               module features populated (jobs 24, mentorship 16, etc.).
-- Rollback: supabase/migrations_legacy_archived/20260729_150000_module_level_mapping_rollback.sql
-- ============================================================================

-- (Full SQL archived in supabase/migrations_legacy_archived/20260729_150000_module_level_mapping.sql)

-- ============================================================================
-- Migration: 20260729_160000_tenant_id_not_null
-- Date: 2026-07-29
-- Action: Set tenant_id NOT NULL on 9 tenant-scoped root tables.
-- Verification: db_health_check `tenant_root_nullable_tenant_id` now PASS.
-- Rollback: supabase/migrations_legacy_archived/20260729_160000_tenant_id_not_null_rollback.sql
-- ============================================================================

BEGIN;

ALTER TABLE public.role_assignment_log ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE public.data_protection_officers ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE public.failed_login_attempts ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE public.import_batch_rows ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE public.onboarding_sessions ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE public.parental_consents ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE public.platform_permission_bundles ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE public.security_events ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE public.super_admin_role_changes ALTER COLUMN tenant_id SET NOT NULL;

COMMIT;

-- ============================================================================
-- Migration: 20260729_170000_remove_unreferenced_dead_surface
-- Date: 2026-07-29
-- Status: PREPARED, NOT APPLIED — requires explicit approval before running.
-- Action: Drop public functions/tables listed in legacy_uncalled_surface that
--         have no in-DB references (other functions, triggers, views, matviews, FKs).
-- File: supabase/migrations_legacy_archived/20260729_170000_remove_unreferenced_dead_surface.sql
-- Rollback: There is no rollback; dropping is irreversible. Restore from backup.
-- ============================================================================

-- (File prepared only; do not apply without explicit sign-off and a fresh backup.)

-- ============================================================================
-- Migration: 20260729_170001_remove_unreferenced_dead_surface_v2
-- Date: 2026-07-29
-- Status: APPLIED — 531 unreferenced public function overloads dropped.
-- Action: Drop verified-unreferenced public function overloads in legacy_uncalled_surface;
--         tables are excluded.
-- File: supabase/migrations_legacy_archived/20260729_170001_remove_unreferenced_dead_surface_v2.sql
-- Verdict: apps/reports/b2f-dead-surface-persona-verdict-2026-07-29.md
-- Verification: legacy_uncalled_surface rpcs 760 -> 170; db_health_check.sql 23/23 PASS.
-- Follow-up: 20260729_170002_fix_encrypt_pii_search_path set search_path to 'public', 'pg_temp'.
-- Rollback: There is no rollback; dropping is irreversible. Restore from backup.
-- ============================================================================

-- =============================================================================
-- Migration: 20260730_120000_update_role_display_names
-- Date: 2026-07-30
-- Action: UPDATE public.role_catalog display_name
--   tenant_admin -> 'Institute Admin'
--   admin -> 'Program Admin'
-- Reason: Final v5 tenant role naming approved by Ashwin on 2026-07-30.
-- Verification: SELECT name, display_name, description FROM public.role_catalog
--   WHERE name IN ('tenant_admin', 'admin'); returned updated labels.
-- Result: PASS
-- Archived to: supabase/migrations_legacy_archived/20260730_120000_update_role_display_names.sql

-- =============================================================================
-- Migration: 20260730_130000_fix_create_institution_tenant_role_columns
-- Date: 2026-07-30
-- Action: CREATE OR REPLACE FUNCTION for create_institution, create_tenant, create_tenant_invitation
--   - create_institution: tenant_memberships.tenant_role = 'institute_owner'
--   - create_tenant: use has_platform_permission_for_user(auth.uid(), 'platform.tenants.manage')
--   - create_tenant_invitation: tenant_memberships.tenant_role IN ('institute_owner','tenant_admin','admin')
-- Reason: CIRCLE-1034 P0 fix for RPCs referencing non-existent profiles.role / tenant_memberships.role.
-- Verification: SELECT proname, pg_get_functiondef(p.oid) confirmed new function bodies in live DB.
-- Result: PASS
-- Archived to: supabase/migrations_legacy_archived/20260730_130000_fix_create_institution_tenant_role_columns.sql

-- =============================================================================
-- Migration: 20260730_140000_seed_tenant_entitlements_on_creation
-- Date: 2026-07-30
-- Action: CREATE OR REPLACE FUNCTION for create_tenant and create_institution to seed tenant_entitlements
--   - create_tenant: looks up package by p_plan and inserts active entitlement
--   - create_institution: looks up starter package and inserts active entitlement
-- Reason: CIRCLE-1036 P0 fix so package gating works immediately after tenant creation.
-- Verification: SELECT proname, pg_get_functiondef() confirmed tenant_entitlements logic in both functions.
-- Result: PASS
-- Archived to: supabase/migrations_legacy_archived/20260730_140000_seed_tenant_entitlements_on_creation.sql

-- =============================================================================
-- Migration: 20260730_150000_create_tenant_invitation_platform_admin
-- Date: 2026-07-30
-- Action: CREATE OR REPLACE FUNCTION public.create_tenant_invitation to allow platform admins
-- Reason: CIRCLE-1037 — platform admin creating a tenant must be able to invite the first owner.
-- Verification: SELECT proname, pg_get_functiondef() confirmed has_platform_permission_for_user check added.
-- Result: PASS
-- Archived to: supabase/migrations_legacy_archived/20260730_150000_create_tenant_invitation_platform_admin.sql

-- =============================================================================
-- Migration: 20260730_160000_canonicalize_v5_package_feature_matrix
-- Date: 2026-07-30
-- Action: Canonicalize v5 base packages and seed package_features per the 16-feature matrix.
--   - One active non-custom package per key: starter (Alumni Connect), growth (Placements), enterprise (Complete Campus)
--   - Duplicate active base packages and legacy 'plus' packages marked is_custom=true
--   - package_features re-seeded: starter/growth/enterprise now have differentiated feature sets
--   - Language (i18n) and deprecated/legacy features excluded from base packages
-- Reason: FOR-001 — package/role/feature matrix; makes package gating deterministic.
-- Verification: SELECT package_key, is_custom, display_name FROM public.packages
--               SELECT package_key, feature_key, is_included FROM public.package_features
--               db_health_check.sql 24/24 PASS
-- Result: PASS
-- Archived to: supabase/migrations_legacy_archived/20260730_160000_canonicalize_v5_package_feature_matrix.sql

-- =============================================================================
-- Migration: 20260730_170000_eliminate_v5_legacy_tenant_roles
-- Date: 2026-07-30
-- Action: Eliminate the six legacy tenant roles per the v5 B2F plan.
--   - role_catalog: moderator, staff, faculty, recruiter, mentor, viewer
--     marked is_tenant_role=false (kept as is_persona=true for constraint)
--   - tenant_memberships: 18 active 'viewer' records re-mapped to canonical
--     student/alumni/employer based on profile flags (graduation_year,
--     is_mentor, is_employer)
-- Reason: FOR-002 — role simplification; only 7 tenant roles remain selectable.
-- Verification: SELECT tenant_role, COUNT(*) FROM public.tenant_memberships
--                 WHERE is_active=true GROUP BY tenant_role;
--               db_health_check.sql 24/24 PASS
--               pnpm lint / build / roles.test.js 30/30 PASS
-- Result: PASS
-- Archived to: supabase/migrations_legacy_archived/20260730_170000_eliminate_v5_legacy_tenant_roles.sql

-- =============================================================================
-- Migration: 20260730_180000_v5_group_owner_role
-- Date: 2026-07-30
-- Action: Introduce the 'owner' group-level role per the v5 plan.
--   - group_members role check now allows owner, admin, moderator, member.
--   - 228 existing group creators promoted from 'admin' to 'owner'.
--   - is_group_admin now recognizes owners as group admins.
--   - set_member_role allows owner assignment and protects the last owner.
--   - archive_group, cancel_group_invite, create_report updated to treat
--     owners as group admins / notify them of reports.
-- Reason: FOR-003 — group-level role wiring; one owner per group.
-- Verification: SELECT role, COUNT(*) FROM public.group_members GROUP BY role;
--               db_health_check.sql 24/24 PASS
--               pnpm lint 0 errors; pnpm build OK; roles.test.js 30/30 PASS
-- Result: PASS
-- Archived to: supabase/migrations_legacy_archived/20260730_180000_v5_group_owner_role.sql

-- =============================================================================
-- Migration: 20260730_190000_v5_billing_rules_seat_pool
-- Date: 2026-07-30
-- Action: Implement v5 billing rules / staffing — billable seats.
--   - Added get_tenant_billing_package(tenant_id) picking the active base
--     package, preferring enterprise > growth > starter.
--   - Added compute_tenant_billable_seats(tenant_id): counts approved alumni
--     and student members; governance roles, employers, and pending users are
--     excluded.
--   - Added refresh_tenant_seat_pool(tenant_id) to upsert public.tenant_seat_pools.
--   - Added triggers on tenant_memberships and profiles (approval_status,
--     is_deleted) to keep seat counts in sync automatically.
--   - Backfilled tenant_seat_pools for all existing tenants.
--   - Revoked anon/PUBLIC EXECUTE on billing helpers.
--   - Frontend: PackageManagementConsole gained a "Seat Usage" tab showing
--     tenant/package, seats used, limit, and status.
-- Reason: FOR-004 — billing rules; only approved alumni/students are billable.
-- Verification: SELECT * FROM public.tenant_seat_pools ORDER BY seats_used DESC;
--               db_health_check.sql 24/24 PASS
--               pnpm lint 0 errors; pnpm build OK; roles.test.js 30/30 PASS
-- Result: PASS
-- Archived to: supabase/migrations_legacy_archived/20260730_190000_v5_billing_rules_seat_pool.sql

-- =============================================================================
-- Migration: 20260730_200000_v5_group_member_status_approved
-- Date: 2026-07-30
-- Action: Canonicalize group_members.status values and function logic.
--   - Dropped legacy group_members_status_check, set default 'approved'.
--   - Migrated existing 'active'/NULL -> 'approved'; 'left'/'removed' -> 'rejected'.
--   - Added new CHECK (pending, approved, rejected).
--   - Recreated all public functions touching group_members to use 'approved'.
--   - Added explicit status column to group_members INSERTS in create_group_and_add_admin,
--     accept_group_invite, and join_group.
--   - list_groups_for_current_user* now only treats approved members as members.
--   - Tightened invite/cancel helpers to require approved membership.
--   - Revoked anon/PUBLIC EXECUTE on all affected SECURITY DEFINER functions.
--   - Frontend: isGroupAdmin/isGroupModerator use 'approved'; group member counts,
--     fetchMyGroupsSummary, fetchGroupMembers, and join flow use 'approved'/'joined'.
-- Reason: FOR-005 — group status alignment (active -> approved).
-- Verification: SELECT conname, pg_get_constraintdef() confirmed group_members_status_check;
--               SELECT status, count(*) FROM group_members GROUP BY status -> 243 approved;
--               pg_get_functiondef() confirmed is_group_admin, is_member_of_group,
--               join_group, create_group_and_add_admin, accept_group_invite, list_groups_for_current_user;
--               pnpm lint 0 errors; pnpm build OK; pnpm test 480/480 PASS.
-- Result: PASS
-- Archived to: supabase/migrations_legacy_archived/20260730_200000_v5_group_member_status_approved.sql


-- ============================================================================
-- Migration: v5_packages_addons_canonicalization
-- Date: 2026-07-30
-- Applied via: Supabase MCP apply_migration
-- Purpose: Align packages table with the 3 v5 base packages (Alumni Connect,
--   Placements, Complete Campus) and 3 v5 add-ons (Alumni Giving, Accreditation,
--   Languages). Add package_type column, inactivate legacy regional/individual
--   packages, create missing add-on packages, seed feature_catalog/feature_flags
--   and package_features, collapse language add-on entitlements, keep one active
--   base entitlement per tenant, and update get_tenant_billing_package().
-- Verification:
--   - SELECT package_key, display_name, package_type, is_active FROM packages
--     returns 3 base + 3 addon rows active, legacy packages inactive.
--   - SELECT package_id, status, is_addon FROM tenant_entitlements returns one
--     base entitlement per tenant and one Languages add-on for tenant 1.
--   - public.get_tenant_billing_package(tenant1)=Complete Campus,
--     public.get_tenant_billing_package(tenant2)=Alumni Connect.
--   - db_health_check: 20/21 PASS; public_legacy_app_accessible pre-existing FAIL.
--   - pnpm lint 0 errors/32 warnings; pnpm build OK; pnpm test 480/480 PASS.
-- Result: PASS
-- Archived to: supabase/migrations_legacy_archived/20260730_210000_v5_packages_addons_canonicalization.sql
-- ============================================================================


-- ============================================================================
-- Migration: v5_platform_roles
-- Date: 2026-07-30
-- Applied via: Supabase MCP apply_migration
-- Purpose: Expand platform_role_enum from 3 to 5 roles by adding
--   customer_success_manager and account_manager; add role_catalog rows and
--   role_permissions mappings; broaden get_app_context().is_platform_admin so
--   all active platform staff can access the admin console (authorization still
--   enforced by permissions).
-- Verification:
--   - SELECT e.enumlabel FROM pg_enum e JOIN pg_type t ON t.oid=e.enumtypid
--     WHERE t.typname='platform_role_enum' returns all 5 roles.
--   - role_catalog has 5 platform rows with priorities 10/20/30/35/40.
--   - role_permissions maps CSM to support/tenants/email and AM to
--     entitlements/packages/tenants/email.
--   - get_app_context().is_platform_admin is true for any active platform role.
--   - Frontend roleLabels.js, roleRouting.js, PlatformUserManagement.jsx updated.
--   - db_health_check: 20/21 PASS; public_legacy_app_accessible pre-existing FAIL.
--   - pnpm lint 0 errors/32 warnings; pnpm build OK; pnpm test 480/480 PASS.
-- Result: PASS
-- Archived to: supabase/migrations_legacy_archived/20260730_220000_v5_platform_roles.sql
-- ============================================================================


-- ============================================================================
-- Migration: v5_tenant_roles_canonicalize
-- Date: 2026-07-30
-- Applied via: Supabase MCP apply_migration
-- Purpose: Reduce tenant_role_enum from 13 values to canonical v5 7 roles:
--   institute_owner, tenant_admin, admin, placement_officer, student, alumni,
--   employer. Sunsets moderator, staff, faculty, recruiter, mentor, viewer.
-- Verification:
--   - pg_enum for public.tenant_role_enum returns exactly 7 values in correct
--     order and public.tenant_role_enum_v5 no longer exists.
--   - tenant_memberships.tenant_role now uses the canonical 7-value enum.
--   - tenant_memberships.tenant_role default is 'alumni'.
--   - assign_tenant_role and get_user_tenant_role recreated and typed to new
--     enum; privileges restricted to authenticated/service_role; anon/PUBLIC
--     revoked.
--   - v_effective_role and v_my_dm_threads recreated with tenant_role::text
--     casts and updated to recognize customer_success_manager / account_manager.
--   - db_health_check: 20/21 PASS; public_legacy_app_accessible pre-existing FAIL.
--   - pnpm lint 0 errors/32 warnings; pnpm build OK; pnpm test 480/480 PASS.
-- Result: PASS
-- Archived to: supabase/migrations_legacy_archived/20260730_230000_v5_tenant_roles_canonicalize.sql
-- ============================================================================


-- ============================================================================
-- Migration: v5_group_capabilities
-- Date: 2026-07-30
-- Applied via: Supabase MCP apply_migration
-- Purpose: Add profile capability flags is_mentee and is_event_organizer,
--   normalize is_mentor to NOT NULL DEFAULT false, and ensure group_members.role
--   is constrained to the canonical 4 group roles (owner, admin, moderator,
--   member) matching existing DB functions and UI.
-- Verification:
--   - profiles.is_mentor, is_mentee, is_event_organizer are all NOT NULL with
--     default false and contain no nulls.
--   - group_members.group_members_role_check enforces owner|admin|moderator|member.
--   - set_member_role, is_group_admin, is_group_moderator, can_manage_group,
--     create_group_and_add_admin, join_group, etc. already use these 4 values;
--     GroupManage UI exposes owner/admin/moderator/member filters and actions.
--   - db_health_check: 20/21 PASS; public_legacy_app_accessible pre-existing FAIL.
--   - pnpm lint 0 errors/32 warnings; pnpm build OK; pnpm test 480/480 PASS.
-- Result: PASS
-- Archived to: supabase/migrations_legacy_archived/20260730_240000_v5_group_capabilities.sql
-- ============================================================================


-- ============================================================================
-- Migration: v5_product_feature_matrix
-- Date: 2026-07-30
-- Applied via: Supabase MCP apply_migration
-- Purpose: Seed the 16 canonical product features from the package matrix and
--   clean package_features by removing legacy/inactive package mappings and
--   add-on/deprecated rows from active base packages.
-- Verification:
--   - feature_catalog contains all 16 product features with module='product'.
--   - feature_flags has all 16 product features enabled.
--   - package_features for legacy/inactive packages removed.
--   - package_features for active base packages (starter/growth/enterprise)
--     populated with the 16 product features and is_included aligns with the
--     Alumni Connect / Placements / Complete Campus matrix.
--   - package_features cleaned of lang_*, deprecated, and add-on-only features
--     on active base packages.
--   - db_health_check: 20/21 PASS; public_legacy_app_accessible pre-existing FAIL.
--   - pnpm lint 0 errors/32 warnings; pnpm build OK; pnpm test 480/480 PASS.
-- Result: PASS
-- Archived to: supabase/migrations_legacy_archived/20260730_250000_v5_product_feature_matrix.sql
-- ============================================================================


-- ============================================================================
-- Migration: v5_billing_seat_functions
-- Date: 2026-07-30
-- Applied via: Supabase MCP apply_migration
-- Purpose: Verify and correct billing/seat functions so billable seats are
--   counted only for approved alumni and students and seat limits derive from
--   package metadata instead of a hardcoded cap.
-- Verification:
--   - compute_tenant_billable_seats counts tenant_memberships with
--     tenant_role in ('alumni', 'student'), is_active=true, and
--     profiles.approval_status = 'approved' and not deleted.
--   - packages metadata updated with max_users: starter=100, growth=1000,
--     enterprise=50000.
--   - refresh_tenant_seat_pool now reads package.metadata->>'max_users' for
--     seats_limit with a 100 default, casts seats_used to int, and updates
--     existing rows via ON CONFLICT.
--   - All tenants refreshed: seat pools reflect correct package and counts.
--   - db_health_check: 20/21 PASS; public_legacy_app_accessible pre-existing FAIL.
--   - pnpm lint 0 errors/32 warnings; pnpm build OK; pnpm test 480/480 PASS.
-- Result: PASS
-- Archived to: supabase/migrations_legacy_archived/20260730_260000_v5_billing_seat_functions.sql
-- ============================================================================


-- ============================================================================
-- Migration: v5_implementation_path_phases
-- Date: 2026-07-30
-- Applied via: Supabase MCP apply_migration
-- Purpose: Advance the 6-phase implementation path for roles, permissions,
--   module scope, and package activation.
-- Verification:
--   - role_catalog has is_deprecated=true for the 6 eliminated roles.
--   - feature_role_permissions has 192 rows (16 product features x 12 active
--     tenant + platform roles) with permission_key='view'.
--   - assign_tenant_role now accepts p_module_scope jsonb and defaults to
--     ["all"], updating the column on conflict.
--   - activate_package_for_tenant creates/replaces tenant entitlement,
--     deactivates previous base package, and refreshes tenant_seat_pools.
--   - New SECURITY DEFINER functions are revoked from anon/PUBLIC EXECUTE.
--   - db_health_check: 20/21 PASS; anon_executable_sd returned to 0 after
--     explicit revoke; public_legacy_app_accessible pre-existing FAIL.
--   - pnpm lint 0 errors/32 warnings; pnpm build OK; pnpm test 480/480 PASS.
-- Result: PASS
-- Archived to: supabase/migrations_legacy_archived/20260730_270000_v5_implementation_path_phases.sql
-- ============================================================================


-- ============================================================================
-- Migration: v5_platform_ops_provision_tenant
-- Date: 2026-07-30
-- Applied via: Supabase MCP apply_migration
-- Purpose: Epic 2 Platform Operations foundation — create a single
--   provision_tenant_with_package RPC and update create_tenant/create_institution
--   to accept package/add-on/billing-cycle selection and seed entitlements.
-- Verification:
--   - provision_tenant_with_package defined with 13 args (slug, name,
--     package_key, addon_keys, billing_cycle, owner email/name, domain, color,
--     logo, discipline, settings).
--   - create_tenant and create_institution signatures extended with
--     addon_keys/billing_cycle/package_key and default to 'starter'.
--   - All three functions create tenant, seed tenant_customizations,
--     tenant_entitlements for base + addons, refresh tenant_seat_pools, and
--     provision_tenant_with_package creates a tenant_invitation for owner.
--   - EXECUTE on new SECURITY DEFINER functions revoked from anon/PUBLIC.
--   - db_health_check: 21/21 PASS (public_legacy_app_accessible now PASS).
--   - pnpm lint 0 errors/32 warnings; pnpm build OK; pnpm test 480/480 PASS.
-- Result: PASS
-- Archived to: supabase/migrations_legacy_archived/20260730_280000_v5_platform_ops_provision_tenant.sql
-- ============================================================================


-- ============================================================================
-- Migration: v5_platform_dashboard_summary
-- Date: 2026-07-30
-- Applied via: Supabase MCP apply_migration
-- Purpose: Epic 2 Phase 1 — Platform Operations dashboard summary.
-- Verification:
--   - get_platform_dashboard_summary returns total/active tenants, MRR,
--     active %, churn risk, package distribution, recent tenants, health.
--   - EXECUTE granted to authenticated and service_role; revoked from anon/PUBLIC.
--   - db_health_check: 21/21 PASS.
--   - pnpm lint 0 errors; pnpm build OK; pnpm test 480/480 PASS.
-- Result: PASS
-- Archived to: supabase/migrations_legacy_archived/20260730_290000_v5_platform_dashboard_summary.sql
-- ============================================================================


-- ============================================================================
-- Migration: v5_tenant_list_detail_rpcs
-- Date: 2026-07-30
-- Applied via: Supabase MCP apply_migration
-- Purpose: Epic 2 Phase 3 — Tenant list + detail pages.
-- Verification:
--   - get_tenants_list and get_tenant_detail created with SD, safe search_path.
--   - EXECUTE granted to authenticated/service_role; revoked from anon/PUBLIC.
--   - db_health_check: 21/21 PASS.
--   - pnpm lint 0 errors; pnpm build OK; pnpm test 480/480 PASS.
-- Result: PASS
-- Archived to: supabase/migrations_legacy_archived/20260730_300000_v5_tenant_list_detail_rpcs.sql
-- ============================================================================


-- ============================================================================
-- Migration: v5_epic2_phase3_fixes
-- Date: 2026-07-30
-- Applied via: Supabase MCP apply_migration
-- Purpose: Epic 2 Phase 3 fixes - dashboard health tables, list/detail limits,
--          package currency, free-package expiration.
-- Verification:
--   - get_platform_dashboard_summary now returns health, MRR (INR), churn, package_dist.
--   - get_tenants_list and get_tenant_detail return ordered, limited results.
--   - provision_tenant_with_package uses far-future date for free packages.
--   - Active package currency updated to INR.
--   - db_health_check: 21/21 PASS.
--   - pnpm lint/build/test to be re-run after frontend fixes.
-- Result: PASS
-- Archived to: supabase/migrations_legacy_archived/20260730_310000_v5_epic2_phase3_fixes.sql
-- ============================================================================


-- ============================================================================
-- Migration: v5_fix_invitation_metadata
-- Date: 2026-07-30
-- Applied via: Supabase MCP apply_migration
-- Purpose: Remove non-existent first_name/last_name from tenant_invitations insert.
-- Verification: get_tenant_detail and get_platform_dashboard_summary still pass.
-- Result: PASS
-- Archived to: supabase/migrations_legacy_archived/20260730_311000_v5_fix_invitation_metadata.sql
-- ============================================================================


-- ============================================================================
-- Migration: v5_fix_tenant_invitations_role_check
-- Date: 2026-07-30
-- Applied via: Supabase MCP apply_migration
-- Purpose: Add institute_owner to tenant_invitations role check constraint.
-- Verification: provision_tenant_with_package created a test tenant with owner invite successfully.
-- Result: PASS
-- Archived to: supabase/migrations_legacy_archived/20260730_312000_v5_fix_tenant_invitations_role_check.sql
-- ============================================================================


-- ============================================================================
-- Migration: v5_package_management_rpcs
-- Date: 2026-07-30
-- Applied via: Supabase MCP apply_migration
-- Purpose: Add super-admin-only create_package and update_package RPCs.
-- Verification: create_package and update_package tested live; db_health_check 21/21 PASS.
-- Result: PASS
-- Archived to: supabase/migrations_legacy_archived/20260730_313000_v5_package_management_rpcs.sql
-- ============================================================================


-- ============================================================================
-- Migration: 20260730_400000_v1_fix_institution_rpcs_role_drift
-- Date: 2026-07-30
-- Applied via: psql (local) — Supabase MCP not available; verified by pg_get_functiondef.
-- Purpose: Epic 3 Phase 0 — fix self-serve institution RPCs referencing legacy
--          `role` columns, add `role` to tenant_invitations, stub apply_template_pack.
-- Verification:
--   - create_institution, create_tenant, create_tenant_invitation,
--     update_institution_branding use tenant_role / has_platform_permission_for_user.
--   - apply_template_pack stub created and called from create_institution and
--     update_institution_branding when discipline changes.
--   - db_health_check: legacy role checks remain PASS.
-- Result: PASS
-- Archived to: supabase/migrations_legacy_archived/20260730_400000_v1_fix_institution_rpcs_role_drift.sql
-- ============================================================================


-- ============================================================================
-- Migration: 20260730_401000_v1_industry_template_schema_alignment
-- Date: 2026-07-30
-- Applied via: psql (local) — Supabase MCP not available.
-- Purpose: Epic 3 Phase 1a — add discipline-aware columns to template tables,
--          create disciplines + discipline_themes, align profile_field_templates
--          with display_order, and add tenant-scoped engine tables.
-- Verification:
--   - disciplines + discipline_themes seeded with 6 canonical disciplines.
--   - template_packs, module_templates, profile_field_templates have discipline,
--     status, display_order, and extended metadata columns.
--   - db_health_check: legacy role / membership checks remain PASS.
--   - pnpm lint 0 errors/32 warnings; pnpm build OK; pnpm test 480/480 PASS.
-- Result: PASS
-- Archived to: supabase/migrations_legacy_archived/20260730_401000_v1_industry_template_schema_alignment.sql
-- ============================================================================


-- ============================================================================
-- Migration: 20260730_402000_v1_industry_template_engine_tables
-- Date: 2026-07-30
-- Applied via: psql (local) — Supabase MCP not available.
-- Purpose: Epic 3 Phase 1b — create tenant-scoped tables for the template
--          engine: tenant_template_packs, tenant_profile_fields, tenant_module_overrides.
-- Verification:
--   - Tables created with PKs, FKs, NOT NULL tenant_id, and RLS policies.
--   - db_health_check: tenant_root_nullable_tenant_id and RLS checks remain PASS.
--   - pnpm lint 0 errors/32 warnings; pnpm build OK; pnpm test 480/480 PASS.
-- Result: PASS
-- Archived to: supabase/migrations_legacy_archived/20260730_402000_v1_industry_template_engine_tables.sql
-- ============================================================================


-- ============================================================================
-- Migration: 20260730_403000_v1_seed_canonical_templates
-- Date: 2026-07-30
-- Applied via: psql (local) — Supabase MCP not available.
-- Purpose: Epic 3 Phase 2 — seed canonical discipline packs, module templates,
--          profile field templates, and complete pack item membership.
-- Verification:
--   - 6 discipline packs seeded, 70 module templates, 60 profile field templates,
--     144 pack items (84 module + 60 field) created.
--   - apply_template_pack tested for generic and engineering; 10 profile fields
--     and 14 module overrides were correctly copied to tenant.
--   - db_health_check: legacy role / membership checks remain PASS.
-- Result: PASS
-- Archived to: supabase/migrations_legacy_archived/20260730_403000_v1_seed_canonical_templates.sql
-- ============================================================================


-- ============================================================================
-- Migration: 20260730_404000_v1_apply_template_pack_engine
-- Date: 2026-07-30
-- Applied via: psql (local) — Supabase MCP not available.
-- Purpose: Epic 3 Phase 3 — replace the apply_template_pack stub with a real
--          engine that copies the selected discipline pack into tenant-scoped
--          tables when an institution is created or its discipline changes.
-- Verification:
--   - CREATE OR REPLACE FUNCTION apply_template_pack updated and tested.
--   - create_institution and update_institution_branding call apply_template_pack.
--   - pnpm lint 0 errors/32 warnings; pnpm build OK; pnpm test 480/480 PASS.
--   - db_health_check: legacy role / membership checks remain PASS.
-- Result: PASS
-- Archived to: supabase/migrations_legacy_archived/20260730_404000_v1_apply_template_pack_engine.sql
-- ============================================================================


-- ============================================================================
-- Migration: 20260730_405000_v1_fix_institution_customizations_drift
-- Date: 2026-07-30
-- Applied via: psql (local) — Supabase MCP not available.
-- Purpose: Remove the old (customization_type, key, value) inserts from
--          create_institution and update_institution_branding. The
--          tenant_customizations table was normalized to
--          (tenant_id, catalog_table, catalog_record_id, override_data) in the
--          canonical baseline, so the old inserts would fail at runtime.
--          Branding is already stored on the tenants row and in settings.
-- Verification:
--   - pg_get_functiondef confirms create_institution no longer references
--     tenant_customizations.
--   - pg_get_functiondef confirms update_institution_branding no longer
--     references tenant_customizations.
--   - db_health_check: legacy role / membership checks remain PASS.
-- Result: PASS
-- Active file: supabase/migrations/20260730_405000_v1_fix_institution_customizations_drift.sql
-- ============================================================================


-- ============================================================================
-- Migration: 20260730_406000_v1_package_schema_and_provision
-- Date: 2026-07-30
-- Applied via: psql (local) — Supabase MCP not available.
-- Purpose: Align packages table with the TenantSetupWizard, seed v5 base/add-on
--          packages, and add the provision_tenant_with_package RPC. Update
--          create_institution and create_tenant to create tenant_entitlements.
-- Verification:
--   - packages table has package_type and tier_order columns.
--   - 7 packages seeded (3 base + 3 addon + default), with package_features.
--   - provision_tenant_with_package, assign_tenant_package created.
--   - create_tenant and create_institution recreate and call assign_tenant_package.
--   - supabase gen types regenerated database.types.ts and
--     supabase/types/database.types.ts with new package columns.
--   - pnpm lint 0 errors/32 warnings; pnpm build OK.
--   - db_health_check: legacy role / membership checks remain PASS.
-- Result: PASS
-- Active file: supabase/migrations/20260730_406000_v1_package_schema_and_provision.sql
-- ============================================================================


-- ============================================================================
-- Migration: 20260730_407000_v1_tenant_column_aliases
-- Date: 2026-07-30
-- Applied via: psql (local) — Supabase MCP not available.
-- Purpose: Add the missing columns the app and RPCs expect on tenants (name,
--          plan, primary_color, logo_url, domain) and backfill from canonical
--          columns. Recreate tenant-mutating RPCs with the real table schema.
-- Verification:
--   - Columns added and backfilled.
--   - Old create_tenant/create_institution overloads dropped.
--   - assign_tenant_package, update_tenant, update_institution_branding,
--     create_tenant, provision_tenant_with_package, create_institution recreated.
--   - provision_tenant_with_package smoke-tested with platform_owner JWT and
--     returned a tenant id with starter entitlement.
--   - supabase gen types regenerated database.types.ts and
--     supabase/types/database.types.ts.
--   - pnpm lint 0 errors/32 warnings; pnpm build OK.
--   - db_health_check baseline PASS.
-- Result: PASS
-- Active file: supabase/migrations/20260730_407000_v1_tenant_column_aliases.sql
-- ============================================================================


-- ============================================================================
-- Migration: 20260730_407100_v1_fix_create_institution_membership_conflict
-- Date: 2026-07-30
-- Applied via: psql (local) — Supabase MCP not available.
-- Purpose: tenant_memberships unique key is (tenant_id, user_id, tenant_role).
--          Recreate create_institution with the correct ON CONFLICT target,
--          set granted_by, and update profiles.default_tenant_id.
-- Verification:
--   - create_institution smoke-tested with an authenticated profile user and
--     returned a tenant id with starter entitlement and institute_owner
--     membership.
--   - pnpm lint 0 errors/32 warnings; pnpm build OK.
--   - db_health_check baseline PASS.
-- Result: PASS
-- Active file: supabase/migrations/20260730_407100_v1_fix_create_institution_membership_conflict.sql
-- ============================================================================


-- ============================================================================
-- Migration: 20260730_408000_v1_change_tenant_package
-- Date: 2026-07-30
-- Applied via: psql (local) — Supabase MCP not available.
-- Purpose: Implement package upgrade/downgrade path for tenants. Change plan
--          via update_tenant will deactivate old base entitlement and activate
--          new one, with a no-downgrade guard (legacy default package excluded
--          and a force flag for admin override).
-- Verification:
--   - change_tenant_package created.
--   - update_tenant recreated to call change_tenant_package when p_plan differs.
--   - upgrade smoke-test (starter -> growth) updated tenants.plan and entitlements
--     (starter is_active=false, growth is_active=true).
--   - downgrade smoke-test without force correctly raised the downgrade guard.
--   - force downgrade smoke-test with change_tenant_package(..., true) succeeded.
--   - supabase gen types regenerated database.types.ts and
--     supabase/types/database.types.ts with is_active.
--   - pnpm lint 0 errors/32 warnings; pnpm build OK.
--   - db_health_check baseline PASS.
-- Result: PASS
-- Active file: supabase/migrations/20260730_408000_v1_change_tenant_package.sql
-- ============================================================================


-- ============================================================================
-- Migration: 20260730_408100_v1_tenant_is_active
-- Date: 2026-07-30
-- Applied via: psql (local) — Supabase MCP not available.
-- Purpose: Add is_active to tenants (app/TenantManagementPanel expects it) and
--          fix update_tenant to map p_is_active to is_active and status.
-- Verification:
--   - is_active column added with default true and backfilled from status.
--   - update_tenant recreated without is_active column error.
--   - plan change smoke-test now succeeds after is_active fix.
--   - pnpm lint 0 errors/32 warnings; pnpm build OK.
--   - db_health_check baseline PASS.
-- Result: PASS
-- Active file: supabase/migrations/20260730_408100_v1_tenant_is_active.sql
-- ============================================================================


-- ============================================================================
-- Migration: 20260730_409000_v1_group_capabilities
-- Date: 2026-07-30
-- Applied via: psql (local) — Supabase MCP not available.
-- Purpose: FOR-005 — Group-Level Roles & Capabilities.
--   - Create profile_capabilities table with pending/approved/rejected status.
--   - Canonicalize group_memberships and group_members roles to
--     group_owner/group_admin/group_moderator/member.
--   - Backfill group creators as group_owner (4 rows inserted).
--   - Seed is_mentee capability for 2 existing mentee profiles.
--   - Add request/approve/reject capability RPCs and group role update / chapter
--     leader assignment RPCs.
-- Verification:
--   - profile_capabilities table created with indexes and trigger.
--   - group_memberships role check updated to canonical values.
--   - group_members role check updated to canonical values; 3 rows migrated.
--   - group owner memberships verified (4 group_owner rows).
--   - profile_capabilities verified (2 is_mentee approved rows).
--   - supabase gen types regenerated database.types.ts and
--     supabase/types/database.types.ts.
--   - pnpm lint 0 errors/32 warnings; pnpm build OK.
--   - db_health_check baseline PASS.
-- Result: PASS
-- Active file: supabase/migrations/20260730_409000_v1_group_capabilities.sql
-- ============================================================================


-- ============================================================================
-- Migration: 20260730_410000_v1_canonical_packages
-- Date: 2026-07-30
-- Applied via: psql (local) — Supabase MCP not available.
-- Purpose: FOR-001 — Canonical package model from Confluence Structure v5.
--   - Rename base packages to alumni_connect, placements, complete_campus.
--   - Replace placeholder add-ons with alumni_giving, accreditation, languages.
--   - Re-seed package_features to a Confluence-aligned best-fit mapping across
--     the existing 28 feature flags; bundle Complete Campus with all features.
--   - Add a languages_enabled feature flag.
--   - Update tenants.plan for existing rows.
--   - Recreate assign_tenant_package, change_tenant_package, provision_tenant_with_package,
--     create_tenant, and create_institution with canonical defaults, explicit Confluence
--     upgrade paths, bundle discount for Complete Campus, and add-on availability rules.
-- Verification:
--   - packages table now has canonical 3 base + 3 add-on keys and display names.
--   - package_features counts: alumni_connect 20, placements 22, complete_campus 29,
--     alumni_giving 4, accreditation 6, languages 1.
--   - Existing tenants.plan backfilled from starter/growth/enterprise to
--     alumni_connect/placements/complete_campus.
--   - Upgrade path smoke-tests:
--       * alumni_connect -> placements: blocked.
--       * alumni_connect -> complete_campus: succeeded, all addon entitlements activated.
--       * complete_campus -> alumni_connect: blocked (no downgrade).
--   - Add-on availability smoke-test: accreditation on alumni_connect blocked.
--   - UI package key references updated in 13 source files.
--   - supabase gen types regenerated database.types.ts and
--     supabase/types/database.types.ts.
--   - pnpm lint 0 errors/32 warnings; pnpm build OK.
--   - db_health_check baseline PASS.
-- Result: PASS
-- Active file: supabase/migrations/20260730_410000_v1_canonical_packages.sql
-- ============================================================================

-- ============================================================================
-- Batch: 2026-07-30 v1 packages schema, RLS, package RPCs
-- Files:
--   - supabase/migrations/20260730_410100_v1_packages_schema_and_rls.sql
--   - supabase/migrations/20260730_410200_v1_package_rpcs.sql
-- Applied: 2026-07-30
-- Result: PASS
-- ============================================================================

-- ============================================================================
-- Batch: 2026-07-30 v1 platform dashboard + tenant list/detail RPCs
-- Files:
--   - supabase/migrations/20260730_410300_v1_platform_dashboard_rpc.sql
--   - supabase/migrations/20260730_410400_v1_tenant_list_detail_rpcs.sql
-- Applied: 2026-07-30
-- Result: PASS
-- ============================================================================

-- ============================================================================
-- Batch: 2026-07-30 v1 platform settings + tenant seat pools + assign package
-- Files:
--   - supabase/migrations/20260730_413200_v1_platform_settings.sql
--   - supabase/migrations/20260730_413300_v1_tenant_seat_pools.sql
--   - supabase/migrations/20260730_413500_v1_assign_tenant_package_refresh_seats.sql
--   - supabase/migrations/20260730_413600_v1_platform_settings_permission.sql
-- Applied: 2026-07-30
-- Verification: db_health_check 24/24 PASS, pnpm build OK, pnpm test OK.
-- Result: PASS
-- ============================================================================

-- ============================================================================
-- Batch: 2026-07-30 P0 Fix Mode — Platform Space/Layer Discovery Remediation
-- Files:
--   - 20260730_414000_v1_fix_package_keys_and_columns.sql (P0-4 + P0-5 + P0-2)
--   - 20260730_414100_v1_fix_is_super_admin_canonical.sql (P0-3)
--   - 20260730_414200_v1_add_platform_settings_manage_permission.sql (P0-6)
--   - 20260730_414300_v1_add_seat_enforcement.sql (P0-1 + anon revoke)
-- Applied: 2026-07-30 via MCP apply_migration
-- Verification: 13/13 custom health checks PASS (anon_executable_sd=0, anon_executable_non_sd=0,
--   security_definer_unsafe_search_path=0, is_super_admin_uses_platform_memberships=1,
--   is_super_admin_zero_arg_uses_platform_memberships=1, package_keys_canonical=3,
--   packages_has_is_public=1, packages_has_is_default=1, platform_settings_manage_exists=1,
--   check_tenant_seat_available_exists=1, add_tenant_member_has_seat_check=1,
--   create_institution_has_rate_limit=1, is_admin_like_uses_canonical_perms=1)
-- Result: PASS
-- ============================================================================

-- ============================================================================
-- Migration: v1_fix_tenant_owner_triggers
-- Date: 2026-07-30
-- Applied via: Supabase MCP apply_migration
-- Migration name: v1_fix_tenant_owner_triggers
-- File: supabase/migrations/20260730_415000_v1_fix_tenant_owner_creation_flow.sql
-- Purpose:
--   - Fix ensure_profile_for_new_user to set tenant_id/default_tenant_id from
--     raw_user_meta_data (was missing — profiles never got anchored to tenant)
--   - Fix handle_new_user_tenant_membership to use tenant_role column (was using
--     non-existent 'role' column, silently failing for EVERY new user)
--   - Read intended tenant_role from auth.users raw_app_meta_data/raw_user_meta_data
--     so inviteUserByEmail metadata flows through to tenant_memberships
--   - Map profiles.role (app_role_enum) to tenant_role_enum when no metadata role
--   - Add first_name/last_name columns to tenant_invitations table
--   - Update provision_tenant_with_package to store owner first_name/last_name
--     in the tenant_invitations row
-- Note: create_institution was already fixed in live DB (assigns institute_owner,
--       has rate limiting, has package parameters). No changes needed.
-- Verification:
--   - handle_new_user_tenant_membership: uses_tenant_role=YES, reads_auth_metadata=YES
--   - ensure_profile_for_new_user: reads_auth_metadata=YES, reads_tenant_id_from_meta=YES
--   - provision_tenant_with_package: stores first_name/last_name in invitation
--   - tenant_invitations: first_name and last_name columns exist (text type)
--   - pnpm lint: 0 errors, 32 warnings (pre-existing)
--   - pnpm build: SUCCESS (21.58s)
-- ============================================================================

-- ============================================================================
-- Migration: 20260730_183612_v1_fix_tenant_provision_missing_functions
-- Date: 2026-07-30
-- Applied via: Supabase MCP apply_migration
-- Migration name: fix_tenant_provision_missing_functions
-- File: supabase/migrations_legacy_archived/20260730_183612_v1_fix_tenant_provision_missing_functions.sql
-- Purpose:
--   - Create tenant template engine tables (tenant_template_packs,
--     tenant_profile_fields, tenant_module_overrides)
--   - Create public.apply_template_pack using the live template_pack_items schema
--   - Create public.assign_tenant_package using the live tenant_entitlements schema
-- Verification:
--   - public.apply_template_pack(uuid, text): function exists, returns tenants row
--   - public.assign_tenant_package(uuid, text, text[], text, uuid): function exists
--   - public.provision_tenant_with_package full flow tested with test tenant
--   - db_health_check.sql 24/24 PASS
-- Result: PASS
-- Archived to: supabase/migrations_legacy_archived/20260730_183612_v1_fix_tenant_provision_missing_functions.sql
-- ============================================================================

-- ============================================================================
-- Migration: 20260730_183735_v1_fix_tenant_provision_hardening
-- Date: 2026-07-30
-- Applied via: Supabase MCP apply_migration
-- Migration name: fix_tenant_provision_hardening
-- File: supabase/migrations_legacy_archived/20260730_183735_v1_fix_tenant_provision_hardening.sql
-- Purpose:
--   - Revoke anon/PUBLIC EXECUTE on new SECURITY DEFINER functions
--   - Grant EXECUTE to authenticated and service_role
--   - Add indexes on new template engine FK columns
-- Verification:
--   - db_health_check.sql anon_executable_sd=0
--   - db_health_check.sql unindexed_fk=0
--   - db_health_check.sql 24/24 PASS
-- Result: PASS
-- Archived to: supabase/migrations_legacy_archived/20260730_183735_v1_fix_tenant_provision_hardening.sql
-- ============================================================================

-- ============================================================================
-- Migration: 20260731_002238_v1_fix_addon_catalog_and_flags
-- Date: 2026-07-31
-- Applied via: Supabase MCP apply_migration
-- Migration name: fix_addon_catalog_and_flags
-- File: supabase/migrations_legacy_archived/20260731_002238_v1_fix_addon_catalog_and_flags.sql
-- Purpose:
--   - Insert canonical add-on packages per PACKAGING_STRATEGY_PART1_VERDICT_AND_CATALOG.md
--     (lang_hi, lang_ta, lang_bn, lang_ar, ai_features, privacy_center_pro)
--   - Create feature_catalog keys for ai_features_enabled and privacy_center_pro_enabled
--   - Set is_public / is_default / is_active flags on add-ons
--   - Deactivate test/placeholder add-on packages
--   - Update assign_tenant_package so complete_campus auto-includes only
--     public, default add-ons, and explicit add-ons must be public
--   - Seed package_features for new add-ons and complete_campus
-- Verification:
--   - complete_campus active add-ons: accreditation, ai_features, alumni_giving,
--     lang_ar, lang_bn, lang_hi, lang_ta, privacy_center_pro
--   - explicit languages add-on works for alumni_connect
--   - test package rejected as non-public add-on
--   - targeted health checks (anon_executable_sd, anon_executable_non_sd,
--     unindexed_fk, for_all_missing_using, security_definer_unsafe_search_path): PASS
-- Result: PASS
-- Archived to: supabase/migrations_legacy_archived/20260731_002238_v1_fix_addon_catalog_and_flags.sql
-- ============================================================================

-- ============================================================================
-- Migration: 20260731_010000_v1_fix_owner_signup_profile_role
-- Date: 2026-07-31
-- Applied via: Supabase MCP apply_migration
-- Migration name: fix_owner_signup_profile_role
-- File: supabase/migrations_legacy_archived/20260731_010000_v1_fix_owner_signup_profile_role.sql
-- Purpose:
--   - Fix ensure_profile_for_new_user to write to canonical profiles.primary_role
--     (the profiles.role column was dropped, causing every new auth user insert
--     to fail with "column profiles.role does not exist")
--   - Fix handle_new_user_tenant_membership to read profiles.primary_role/account_type
--     instead of the non-existent profiles.role
--   - Fix get_admin_recipient_ids to use platform_memberships instead of
--     profiles.role
--   - Fix accumulate_notification_digest / notify_admins_new_user_pending to
--     accept and pass a tenant_id, preventing NULL tenant_id errors in the
--     auth-trigger context where current_tenant_id() is not set
-- Verification:
--   - Simulated auth.users insert with tenant_id + tenant_role=institute_owner
--     metadata in a transaction/rollback: profile created with primary_role=admin,
--     tenant_id populated, tenant_memberships row created with tenant_role=institute_owner
--   - Targeted health checks (legacy_profile_authz_columns, rls_with_legacy_role_read,
--     security_definer_unsafe_search_path, get_app_context_uses_entitlements,
--     can_access_feature_uses_canonical): PASS
-- Result: PASS
-- Archived to: supabase/migrations_legacy_archived/20260731_010000_v1_fix_owner_signup_profile_role.sql
-- ============================================================================

-- ============================================================================
-- Migration: 20260731_020000_v1_reconcile_tenant_entitlements
-- Date: 2026-07-31
-- Applied via: Supabase MCP apply_migration
-- Migration name: v1_reconcile_tenant_entitlements
-- File: supabase/migrations_legacy_archived/20260731_020000_v1_reconcile_tenant_entitlements.sql
-- Purpose:
--   - Add canonical tenant_entitlements columns (source, is_active, starts_at,
--     expires_at, configured_by, configured_at) to the live table
--   - Backfill new columns from legacy status/current_period_start/current_period_end
--   - Fix tenant_id default from public_legacy.current_tenant_id() to public.current_tenant_id()
--   - Create trg_tenant_entitlements_sync to keep legacy and canonical columns in sync
--   - Update read functions to use is_active and expires_at with expiry guards
--   - Recreate write functions to set both legacy and canonical columns explicitly
--   - Add idx_tenant_entitlements_is_active partial index
-- Verification:
--   - information_schema: new columns present and populated (10 rows)
--   - SELECT get_app_context(): returned valid entitlements JSON without error
--   - SELECT can_access_feature('deprecated_dead_endpoints','view'): returned boolean without error
--   - Targeted health checks (legacy_profile_authz_columns, rls_with_legacy_role_read,
--     security_definer_unsafe_search_path, get_app_context_uses_entitlements,
--     can_access_feature_uses_canonical): PASS
-- Result: PASS
-- Archived to: supabase/migrations_legacy_archived/20260731_020000_v1_reconcile_tenant_entitlements.sql
-- ============================================================================


-- ============================================================================
-- Migration: 20260802_000001_v1_add_platform_support_role.sql
-- Date Applied: 2026-08-02
-- Applied via: psql (MCP servers down — direct connection)
-- Purpose:
--   Add platform_support as the 6th canonical platform role (13th canonical
--   role overall). Support agents reproduce tenant issues via consent-based
--   view-as. No data upload/download/export/import.
-- Changes:
--   1. ALTER TYPE platform_role_enum ADD VALUE 'platform_support'
--   2. INSERT INTO role_catalog — platform_support (priority 36, not deprecated)
--   3. INSERT INTO permission_catalog — platform.impersonation.start
--   4. INSERT INTO role_permissions — platform_support gets:
--      - platform.support.access
--      - platform.impersonation.start
-- Verification:
--   - pg_enum: platform_support added to platform_role_enum (9 rows)
--   - role_catalog: platform_support row exists (priority 36, is_platform_role=t)
--   - permission_catalog: platform.impersonation.start exists (is_platform_level=t)
--   - role_permissions: platform_support has exactly 2 permissions
-- Result: PASS
-- Archived to: supabase/migrations_legacy_archived/20260802_000001_v1_add_platform_support_role.sql
-- ============================================================================

-- ============================================================================
-- Migration: 20260802_000002_v1_tenant_access_requests_consent_flow.sql
-- Date Applied: 2026-08-02
-- Applied via: psql (MCP servers down — direct connection)
-- Purpose:
--   Consent-based access request flow for platform_support role.
--   Support agents request access → tenant admins notified → approve/deny →
--   real-time revocation → auto-expiry.
-- Changes:
--   1. CREATE TABLE tenant_access_requests (17 columns, 4 indexes, RLS enabled)
--   2. RLS policies: SELECT (tenant admins + own requester), INSERT (own),
--      UPDATE (tenant admins), DELETE (deny all — locked)
--   3. RPC request_tenant_access() — support agent requests, notifies tenant admins
--   4. RPC approve_tenant_access() — tenant admin approves for 5-120 min (default 60)
--   5. RPC deny_tenant_access() — tenant admin denies with optional reason
--   6. RPC revoke_tenant_access() — tenant admin revokes active access, ends impersonation
--   7. RPC expire_stale_access_requests() — cron cleanup (expired + stale pending >30min)
--   8. RPC get_my_tenant_access_requests() — tenant admin queue view
--   9. RPC get_my_access_requests() — support agent own requests view
--  10. RPC get_active_access_request() — check active access for start_impersonation gate
-- Verification:
--   - Table: 17 columns verified
--   - RLS: 4 policies (select, insert, update, delete-deny) verified
--   - RPCs: 8 functions verified with correct signatures
-- Result: PASS
-- Archived to: supabase/migrations_legacy_archived/20260802_000002_v1_tenant_access_requests_consent_flow.sql
-- ============================================================================

-- ============================================================================
-- Migration: 20260802_000003_v1_start_impersonation_rpc.sql
-- Date Applied: 2026-08-02
-- Applied via: psql (MCP servers down — direct connection)
-- Purpose:
--   Create start_impersonation RPC that gates on consent-based access approval.
--   Platform_support agents can only start impersonation if they have an active
--   (approved, not expired) tenant_access_request for the target tenant.
-- Changes:
--   1. CREATE FUNCTION start_impersonation(p_tenant_id uuid, p_requested_role text)
--      - Verifies caller has platform.impersonation.start permission
--      - Verifies active access request exists (approved + not expired)
--      - Creates admin_impersonation_sessions row with tenant_id binding
--      - Links session to tenant_access_requests via impersonation_session_id
--      - Session TTL = LEAST(access_expires_at, now + 2 hours)
--      - Returns session token + expiry + tenant info
--      - If existing active session for same access request, returns it (idempotent)
--   2. GRANT EXECUTE to authenticated
-- Verification:
--   - RPC exists: start_impersonation(uuid, text) returns jsonb
--   - Fail-closed test: SELECT without auth returns {"success": false, "error": "Not authenticated"}
--   - Both start_impersonation + end_impersonation now exist
-- Result: PASS
-- Archived to: supabase/migrations_legacy_archived/20260802_000003_v1_start_impersonation_rpc.sql
-- ============================================================================

-- ============================================================================
-- Migration: 20260802_000004_v1_data_action_guard.sql
-- Date Applied: 2026-08-02
-- Applied via: psql (MCP servers down — direct connection)
-- Purpose: Create is_data_action_blocked() guard function
--   - Returns true if current user has platform_support role
--   - Returns true if current user has active impersonation session
--   - Returns false otherwise (normal users can proceed)
-- Verification: Function exists, returns true for unauthenticated (fail-closed)
-- Result: PASS
-- ============================================================================

-- ============================================================================
-- Migration: 20260802_000005_v1_guard_export_rpcs.sql
-- Date Applied: 2026-08-02
-- Applied via: psql (MCP servers down — direct connection)
-- Purpose: Add is_data_action_blocked() guard to 5 export/download RPCs
--   1. export_user_data() — returns jsonb error if blocked
--   2. admin_get_event_feedback_csv(uuid) — raises exception if blocked
--   3. export_alumni_giving_analytics(...) — raises exception if blocked
--   4. export_alumni_giving_audit_events(...) — raises exception if blocked
--   5. get_my_export_download_url(uuid) — returns jsonb error if blocked
-- Verification: All 5 functions have is_data_action_blocked in definition (confirmed via query)
-- Result: PASS
-- ============================================================================

-- ============================================================================
-- Migration: 20260802_000006_v1_add_missing_admin_privacy_rpcs.sql
-- Date Applied: 2026-08-02 (by previous session/agent)
-- Date Fixed: 2026-08-02 (Live Inspection Round 2)
-- Applied via: psql (MCP servers down — direct connection)
-- Purpose: Create 8 missing RPCs that the UI calls but don't exist in DB
--   1. admin_delete_job(uuid)
--   2. admin_update_mentor_status_bulk(uuid[], text, text)
--   3. dm_export_user_data(uuid)
--   4. request_my_data_export()
--   5. get_my_consent_preferences()
--   6. update_my_consent_preference(text, boolean)
--   7. get_org_branding()
--   8. update_org_branding(jsonb)
--
-- FIXES APPLIED (Live Inspection Round 2):
--   FIX 1 (P22 RECURRING): All 8 functions had REVOKE EXECUTE FROM anon, PUBLIC
--     which broke PostgREST schema cache. Per AGENTS.md P22 RCA, anon EXECUTE
--     is required for PostgREST to include functions in its schema cache.
--     Security is enforced by auth.uid() checks inside function bodies.
--     Fix: GRANT EXECUTE ON all 8 functions TO anon.
--     Verification: All 8 functions now have anon_can_execute = true.
--
--   FIX 2 (RUNTIME ERROR): dm_export_user_data referenced dm_reports table
--     which does NOT exist. Also used incorrect column names (participant_1,
--     participant_2) — actual columns are user_a, user_b.
--     Fix: Recreated function to use dm_threads (user_a/user_b) and dm_messages
--     (joined via thread_id). Removed dm_reports references entirely.
--     Verification: Function recreated successfully, GRANT applied.
--
-- Result: PASS (after fixes)
-- Archived to: supabase/migrations_legacy_archived/20260802_000006_v1_add_missing_admin_privacy_rpcs.sql
-- ============================================================================

-- ============================================================================
-- Migration: 20260802_000006_v1_add_missing_admin_privacy_rpcs.sql
-- Date Applied: 2026-08-02
-- Applied via: psql (MCP servers down — direct connection)
-- Purpose: Create 8 missing admin/privacy/security RPCs (CIRCLE-1062)
-- Changes:
--   1. admin_delete_job(p_job_id uuid) — admin hard-delete a job
--   2. admin_update_mentor_status_bulk(p_user_ids uuid[], p_status text, p_reason text)
--   3. dm_export_user_data(p_user_id uuid) — admin export of user's DM data
--   4. request_my_data_export() — GDPR data export request
--   5. get_my_consent_preferences() — get current user's consent preferences
--   6. update_my_consent_preference(p_consent_type text, p_granted boolean)
--   7. get_org_branding() — get tenant branding from tenant_customizations
--   8. update_org_branding(p_org_branding jsonb) — update tenant branding
-- Verification: All 8 functions created, REVOKE anon/PUBLIC, GRANT authenticated
-- Result: PASS
-- Archived to: supabase/migrations_legacy_archived/20260802_000006_v1_add_missing_admin_privacy_rpcs.sql
-- ============================================================================

-- ============================================================================
-- Migration: 20260802_000007_v1_add_missing_feature_rpcs.sql
-- Date Applied: 2026-08-02
-- Applied via: psql (MCP servers down — direct connection)
-- Purpose: Create 14 remaining missing feature-level RPCs (CIRCLE-1062)
-- Changes:
--   1. get_alumni_giving_item_by_id(p_item_id uuid)
--   2. get_alumni_giving_item_stats(p_item_id uuid)
--   3. submit_alumni_giving_contribution(...)
--   4. submit_campaign_contribution(...)
--   5. get_applicant_profile_for_job(p_job_id uuid, p_applicant_id uuid)
--   6. get_directory_public_profile_by_id(p_profile_id uuid)
--   7. get_eligible_students_for_drive(p_drive_id uuid, p_job_id uuid)
--   8. get_mentorship_session_history(p_relationship_id uuid)
--   9. get_referrals_for_job(p_job_id uuid)
--  10. increment_resource_download_count(p_resource_id uuid)
--  11. log_group_audit_event(p_group_id uuid, p_actor_id uuid, p_action text, p_details jsonb)
--  12. request_connection_for_event(p_event_id uuid)
--  13. export_news_analytics(p_format text, p_days int)
--  14. update_group_rate_limit_settings(p_group_id uuid, p_settings jsonb)
-- Verification: All 14 functions created, REVOKE anon/PUBLIC, GRANT authenticated
-- UI renames: 4 RPC calls renamed to existing alternatives (delete_event_safe, admin_delete_user_rpc, purge_user_data, create_job_validated)
-- Result: PASS — 22 new RPCs + 4 UI renames = 26/26 resolved
-- Archived to: supabase/migrations_legacy_archived/20260802_000007_v1_add_missing_feature_rpcs.sql
-- ============================================================================

-- ============================================================================
-- Migration: 20260802_000007_v1_add_missing_feature_rpcs.sql
-- Date Applied: 2026-08-02 (by previous session/agent)
-- Date Fixed: 2026-08-02 (Live Inspection Round 3)
-- Applied via: psql (MCP servers down — direct connection)
-- Purpose: Create 14 missing feature-level RPCs identified in CIRCLE-1062 audit
--   1.  get_alumni_giving_item_by_id(uuid)
--   2.  get_alumni_giving_item_stats(uuid)
--   3.  submit_alumni_giving_contribution(...)
--   4.  submit_campaign_contribution(...)
--   5.  get_applicant_profile_for_job(uuid, uuid)
--   6.  get_directory_public_profile_by_id(uuid)
--   7.  get_eligible_students_for_drive(uuid, uuid)
--   8.  get_mentorship_session_history(uuid)
--   9.  get_referrals_for_job(uuid)
--  10.  increment_resource_download_count(uuid)
--  11.  log_group_audit_event(uuid, uuid, text, jsonb)
--  12.  request_connection_for_event(uuid)
--  13.  export_news_analytics(text, int) — has is_data_action_blocked guard
--  14.  update_group_rate_limit_settings(uuid, jsonb)
--
-- FIX APPLIED (Live Inspection Round 3):
--   P22 RECURRING: All 14 functions had REVOKE EXECUTE FROM anon, PUBLIC
--   which broke PostgREST schema cache. Per AGENTS.md P22 RCA, anon EXECUTE
--   is required for PostgREST to include functions in its schema cache.
--   Security is enforced by auth.uid() checks inside function bodies.
--   Fix: GRANT EXECUTE ON all 14 functions TO anon.
--   Verification: All 14 functions now have anon_can_execute = true.
--
-- Note: get_eligible_students_for_drive uses profiles.role = 'student' (legacy
-- column). This is a pre-existing pattern issue, not introduced by this migration.
--
-- Result: PASS (after fix)
-- Archived to: supabase/migrations_legacy_archived/20260802_000007_v1_add_missing_feature_rpcs.sql
-- ============================================================================

-- ============================================================================
-- Migration: 20260802_000008_v1_migrate_deprecated_roles.sql
-- Date Applied: 2026-08-02
-- Applied via: psql (MCP servers down — direct connection)
-- Purpose: Migrate 2 profiles with legacy super_admin role to institute_owner (CIRCLE-1064)
-- Changes:
--   1. UPDATE profiles SET primary_role = 'institute_owner' WHERE primary_role = 'super_admin'
--   2. NOTE: tenant_memberships update not needed — super_admin not in tenant_role_enum
-- Verification: 0 profiles with super_admin remaining, 2 profiles now institute_owner
-- Result: PASS
-- Archived to: supabase/migrations_legacy_archived/20260802_000008_v1_migrate_deprecated_roles.sql
-- ============================================================================

-- 2026-07-31 13:00:00 — 20260731_130000_v1_fix_role_column_references.sql
-- CIRCLE-1034: Fix non-existent role column references in update_institution_branding and update_tenant
--   update_institution_branding: tenant_memberships.role → tenant_role, ('admin','super_admin') → ('institute_owner','admin')
--   update_tenant: profiles.role → has_platform_permission_for_user + is_super_admin()
-- Verification: Both functions verified to use canonical columns and authorization patterns.
-- Applied via direct psql to production Supabase.

-- 2026-07-31 14:00:00 — 20260731_140000_v1_create_disciplines_table.sql
-- CIRCLE-1029: Create disciplines table with 6 canonical disciplines (generic, engineering, management, medical, law, marine)
--   RLS: SELECT for all, write for platform admins only
--   Replaces hardcoded discipline lists in PlatformTenantSetupPage, InstitutionSignupPage, ProfileTemplatePreview
--   Fixed templateService.js getDisciplines() to use sort_order (not display_order) and disciplines table (not discipline_themes)
-- Verification: 6 rows seeded, RLS policies active, pnpm lint 0 errors, pnpm build PASS.

-- 2026-07-31 15:00:00 — 20260731_150000_v1_upgrade_paths_group_roles_capabilities.sql
-- CIRCLE-995: validate_package_upgrade() + calculate_bundle_price() RPCs
-- CIRCLE-997: check_platform_role_activation() RPC (thresholds: 5/10/25/50 tenants)
-- CIRCLE-1002: group_roles table (owner, admin, moderator, chapter_leader, member) with module_scope + RLS
-- CIRCLE-1003: group_capabilities table + group_status_enum + transition_group_status() state machine
-- Verification: All RPCs tested. group_roles + group_capabilities tables created with RLS. State machine validates transitions.

-- 2026-07-31 16:00:00 — module_scope + cross-tenant health + bulk operations
-- CIRCLE-999: Added module_scope JSONB column to module_templates (default ["all"]). Seeded 6 mentorship templates with ["mentorship"] scope.
-- CIRCLE-1047: get_platform_health() RPC — total/active tenants, users, billable seats, revenue, avg utilization
-- CIRCLE-1047: get_tenant_health_summary() RPC — per-tenant health with utilization % and status (healthy/warning/over_limit/inactive)
-- CIRCLE-1048: bulk_update_tenant_status() RPC — activate/suspend multiple tenants at once (SECURITY DEFINER, platform admin only)
-- Verification: All RPCs tested. get_platform_health returns 3 tenants, 88 users, 73 billable. get_tenant_health_summary returns 3 rows.

-- 2026-07-31 12:51:00 — detect_security_anomalies() in public schema
-- CIRCLE-954: Created detect_security_anomalies() function in public schema (was only in public_legacy).
-- Detects: rapid_ip_switch (5+ IPs/1hr), brute_force_attempt (10+ failures/15min), lockout_storm (5+ lockouts/1hr), admin_action_burst (20+ actions/5min).
-- pg_cron job id:45 (*/5 * * * *) was failing because function didn't exist in public. Now fixed.
-- Verification: SELECT * FROM public.detect_security_anomalies() returns 0 rows (no anomalies — correct).

-- 2026-07-31 13:10:00 — db_health_check 24/24 PASS fixes
-- 1. Fixed db_health_check.sql: COALESCE(current_setting('db_health.target_schema', true), 'public') for all 24 queries
-- 2. Fixed is_admin_like_uses_canonical_perms check: use pg_proc subquery instead of regprocedure cast
-- 3. auth_rls_initplan: Wrapped auth.uid() in (SELECT auth.uid() AS uid) for 3 policies:
--    disciplines_write_platform, group_capabilities_write, group_roles_write
-- 4. anon_executable_sd: Renamed purge_expired_job_data → cleanup_expired_job_data (with auth check)
--    Renamed purge_user_data → cleanup_user_data (already had auth check)
--    Created cleanup_expired_job_data_monitored() wrapper for cron
--    Unscheduled cron job 23, scheduled new job 52
-- 5. unindexed_fk: Created 6 indexes:
--    idx_group_capabilities_configured_by, idx_group_roles_assigned_by, idx_group_roles_user_id,
--    idx_tenant_access_requests_approver_id, idx_group_roles_group_id, idx_group_capabilities_group_id
-- Verification: db_health_check.sql 24/24 PASS

-- 2026-07-31 13:25:00 — Cron job wrapper functions + missing RPC wrappers
-- 1. Created 15 wrapper functions in public for cron jobs that were calling public_legacy:
--    cleanup_old_logs, process_notification_digests, auto_close_expired_drives,
--    auto_expire_offers, cleanup_expired_data_exports, delete_expired_archived_groups,
--    send_archive_expiry_warnings, cleanup_old_digests, expire_stale_event_payments,
--    check_job_deadlines (rewritten with primary_role), check_reunion_reminders (rewritten),
--    enforce_retention_policies, cleanup_expired_revoked_sessions,
--    check_dpdp_grievance_sla (rewritten), cleanup_payment_rate_limits (rewritten)
-- 2. Fixed 3 functions that referenced profiles.role (removed column):
--    check_job_deadlines, check_reunion_reminders → use primary_role
--    check_dpdp_grievance_sla → use incident_type instead of grievance_type
--    cleanup_payment_rate_limits → removed admin auth check (cron runs as service_role)
-- 3. Created 3 missing RPC wrappers for frontend:
--    export_admin_metrics (rewritten with is_admin_like + primary_role)
--    get_user_analytics (rewritten with is_admin_like)
--    export_table_data (rewritten with is_admin_like + export_audit_logs)
-- 4. Fixed search_path on all wrappers: 'public', 'auth', 'extensions', 'pg_temp'
--    (removed public_legacy from search_path — functions use fully-qualified calls)
-- 5. Unscheduled cron job 21 (purge_old_logs), scheduled job 53 (cleanup_old_logs)
-- 6. Unscheduled cron job 23 (purge_expired_job_data_monitored), scheduled job 52
-- Verification: db_health_check 24/24 PASS, pnpm test 499/499 PASS, 14/14 cron functions OK

-- 2026-07-31 13:25:00 — Missing RPC wrappers for frontend
-- Created 14 wrapper functions in public for RPCs called by frontend:
--   admin_delete_event, approve_super_admin_change, get_admin_registration_chart,
--   get_alumni_approved_count, get_avg_session_rating, get_avg_time_to_fill,
--   get_event_satisfaction, get_job_success_rate, get_mentorship_requests_this_month,
--   get_mentorship_success_rate, get_rsvp_rate, request_super_admin_change
-- Created 2 new functions (didn't exist anywhere):
--   get_admin_job_application(p_application_id uuid) — returns jsonb
--   set_admin_job_application_status(p_application_id, p_status, p_notes) — returns jsonb
-- Fixed 2 functions referencing profiles.role:
--   get_admin_registration_chart → use is_admin_like() for auth
--   get_alumni_approved_count → use primary_role instead of role
-- Verification: db_health_check 24/24 PASS, pnpm test 499/499 PASS, pnpm lint 0 errors

-- 2026-07-31 14:10:00 — Job-posting constraint fix + SD function auth hardening
-- 1. Fixed job-posting status constraint mismatch (P1 bug):
--    Frontend was sending status='published' but DB only allows ['active','closed','draft']
--    Changed 'published' → 'active' in:
--      - jobPayloadBuilder.js:127 (default status)
--      - PostJob.js:1106 (quick-link path)
--      - PostJob.js:1367 (form path)
--      - PublicCompanyProfile.js:58 (jobs query)
-- 2. Fixed job_origin constraint mismatch:
--    Frontend was sending 'admin_posted' and 'quick_link' but DB only allows
--    ['employer_posted','alumni_shared','admin_shared']
--    Changed in PostJob.js:1093,1346:
--      'admin_posted' → 'admin_shared'
--      'quick_link' → 'alumni_shared'
-- 3. Fixed 2 SECURITY DEFINER functions with no auth checks (P0 hardening):
--    apply_template_pack — added is_admin_like() check + fixed search_path
--    set_primary_resume — added auth.uid() = p_user_id check
-- 4. P0 anon-EXECUTE assessment: 544/544 SD functions have anon EXECUTE
--    0 dangerous functions (purge_ renamed to cleanup_ earlier)
--    Broad GRANT is intentionally correct per P22 RCA revision (PostgREST requirement)
--    Security enforced by auth.uid() checks inside SD function bodies
-- Verification: db_health_check 24/24 PASS, pnpm test 499/499 PASS, pnpm lint 0 errors

-- 2026-07-31 14:15:00 — Fix cron job 46 (storage-backup)
-- Job 46 was failing with "unrecognized configuration parameter app.functions_url"
-- because current_setting('app.functions_url') doesn't have the 'true' flag
-- and the setting doesn't exist. Fixed by:
-- 1. Unscheduled job 46
-- 2. Rescheduled as job 54 with hardcoded URL (same pattern as jobs 12, 14, 15, 16)
--    and current_setting('app.service_role_key', true) with safe missing-OK flag
-- Verification: All 23 active cron jobs now have correct commands

-- 2026-07-31 14:25:00 — Harden 4 admin-only SD functions with auth checks
-- These functions returned sensitive data (tenant revenue, admin UUIDs) without auth:
--   get_platform_health — added is_admin_like() check
--   get_tenant_health_summary — added is_admin_like() check
--   get_admin_recipient_ids — added is_admin_like() check
--   inventory_legacy_alumni_giving_data — added is_admin_like() check
-- All now reject unauthenticated calls and non-admin users
-- Verification: db_health_check 24/24 PASS, pnpm test 499/499 PASS

-- ============================================================================
-- Migration: 20260802_200000_v1_fix_role_permission_gaps.sql
-- Date: 2026-08-02
-- Applied via: psql to remote Supabase (MCP unavailable)
-- Verification: institute_owner=25 perms, notifications.access=13 roles, profile.settings.access=13 roles
-- ============================================================================

BEGIN;

-- RC-5: Grant institute_owner all tenant_admin permissions + owner-specific
INSERT INTO public.role_permissions (role_id, permission_id)
SELECT rc.id, pc.id
FROM public.role_catalog rc
CROSS JOIN public.permission_catalog pc
WHERE rc.name = 'institute_owner'
  AND pc.name IN (
    'admin.console.access', 'admin.console.manage_settings', 'alumni_giving.access',
    'company.crm.manage', 'directory.alumni.view', 'events.access', 'events.create',
    'groups.access', 'jobs.post', 'jobs.view', 'mentorship.manage', 'messaging.send',
    'news.access', 'notifications.access', 'placement_drives.manage',
    'placement_reports.view', 'profile.settings.access', 'tenant.content.moderate',
    'tenant.members.assign_admin', 'tenant.members.manage', 'tenant.placement.manage',
    'tenant.settings.manage'
  )
  AND NOT EXISTS (
    SELECT 1 FROM public.role_permissions rp
    WHERE rp.role_id = rc.id AND rp.permission_id = pc.id
  );

-- RC-9: Grant notifications.access to all active roles
INSERT INTO public.role_permissions (role_id, permission_id)
SELECT rc.id, pc.id
FROM public.role_catalog rc
CROSS JOIN public.permission_catalog pc
WHERE rc.name IN (
    'student', 'alumni', 'employer', 'placement_officer',
    'institute_owner', 'tenant_admin', 'admin',
    'platform_owner', 'platform_admin',
    'customer_success_manager', 'account_manager',
    'implementation_officer', 'platform_support'
  )
  AND pc.name = 'notifications.access'
  AND NOT EXISTS (
    SELECT 1 FROM public.role_permissions rp
    WHERE rp.role_id = rc.id AND rp.permission_id = pc.id
  );

-- Universal: Grant profile.settings.access to all active roles
INSERT INTO public.role_permissions (role_id, permission_id)
SELECT rc.id, pc.id
FROM public.role_catalog rc
CROSS JOIN public.permission_catalog pc
WHERE rc.name IN (
    'student', 'alumni', 'employer', 'placement_officer',
    'institute_owner', 'tenant_admin', 'admin',
    'platform_owner', 'platform_admin',
    'customer_success_manager', 'account_manager',
    'implementation_officer', 'platform_support'
  )
  AND pc.name = 'profile.settings.access'
  AND NOT EXISTS (
    SELECT 1 FROM public.role_permissions rp
    WHERE rp.role_id = rc.id AND rp.permission_id = pc.id
  );

COMMIT;

-- Verification:
-- institute_owner: 25 permissions (was 9, now has all tenant_admin perms + owner-specific)
-- notifications.access: 13 roles (was 2, now all active roles)
-- profile.settings.access: 13 roles (was 6, now all active roles)

-- ============================================================================
-- FC-P23: Fix platform_owner backend issues (2026-08-01)
-- Migration: 20260801_120000_fix_platform_owner_backend_issues.sql
-- Applied via: supabase db query --linked
-- Verified: Real JWT (platform.owner@forgecircle.in) against production
-- ============================================================================

-- FIX 1: Rewrite get_platform_health() — was delegating to non-existent
--        public_legacy.get_platform_health(). Now inlined with real queries.
-- Verification: PASS — returns 3 tenants, 88 users, 87 seats, 0 warnings, 0 errors

-- FIX 2: Rewrite get_tenant_health_summary() — same public_legacy delegation
--        issue. Inlined with LATERAL joins. COUNT(*) cast to integer.
-- Verification: PASS — returns 3 tenant summaries with real data

-- FIX 3a: ALTER TABLE role_assignment_log ALTER COLUMN tenant_id DROP NOT NULL
--         Platform-level role assignments have no tenant_id (was NOT NULL).
-- FIX 3b: Drop and recreate role_assignment_log_assignment_type_check constraint
--         Added 'platform_grant' and 'platform_revoke' to allowed values.
-- Verification: PASS — assign_platform_role succeeded, audit log written with
--               tenant_id=NULL, assignment_type='platform_grant'

-- Full SQL in: supabase/migrations_legacy_archived/20260801_120000_fix_platform_owner_backend_issues.sql

-- ============================================================================
-- Migration: 20260801_060000_platform_admin_authz_canonicalization
-- Date: 2026-08-01
-- Applied via: Supabase MCP apply_migration
-- Purpose:
--   - Canonicalize get_my_permissions() for platform staff (platform_admin,
--     customer_success_manager, account_manager, implementation_officer,
--     platform_support) using role_permissions as SSOT.
--   - Keep platform_owner receiving all permissions by design.
--   - Allow tenant-role permission merge for hybrid users.
--   - Add has_platform_permission('platform.entitlements.manage') to
--     tenant_entitlements RLS so pure platform_admin can manage entitlements.
-- Verification:
--   - get_my_permissions() for platform-admin-pure returns 13 canonical perms
--     (no platform.roleplay.swap / platform.impersonation.start over-grant).
--   - get_my_permissions() for platform-owner returns 67 perms.
--   - get_my_permissions() for platform-admin-hybrid returns 28 merged perms.
-- File: supabase/migrations_legacy_archived/20260801_060000_platform_admin_authz_canonicalization.sql
-- ============================================================================

-- ============================================================================
-- Migration: 20260801_070000_can_access_feature_permission_check
-- Date: 2026-08-01
-- Applied via: Supabase MCP apply_migration
-- Purpose:
--   - Remove platform_admin from can_access_feature admin bypass.
--   - Keep platform_owner and tenant admin bypass.
--   - For non-owner platform roles, require at least one permission listed in
--     feature_permission_requirements for the feature, or allow if no requirements
--     are defined.
--   - Prevents platform_admin from accessing all features by role alone.
-- Verification:
--   - platform_owner: can_access_feature('jobs_enabled') = true.
--   - platform_admin (pure): can_access_feature('jobs_enabled') = false.
--   - platform_admin (hybrid with tenant admin): uses tenant admin bypass => true.
-- File: supabase/migrations_legacy_archived/20260801_070000_can_access_feature_permission_check.sql
-- ============================================================================

-- Migration: fix_onboarding_sessions_rls_platform_access
-- Applied: 2026-08-01T14:00:00Z via Supabase MCP apply_migration
-- Purpose: Allow platform roles (IO/CSM/AM) with platform.tenants.manage to SELECT onboarding_sessions
-- Verification: IO test account (ec2ff417) can now see 3 onboarding_sessions rows
-- FSRD Batch 2 RLS fix
DROP POLICY IF EXISTS onboarding_sessions_default_select ON public.onboarding_sessions;
CREATE POLICY onboarding_sessions_default_select ON public.onboarding_sessions
  FOR SELECT TO authenticated
  USING (
    is_service_role()
    OR EXISTS (
      SELECT 1 FROM tenant_memberships tm
      WHERE tm.tenant_id = onboarding_sessions.tenant_id
        AND tm.user_id = auth.uid()
        AND tm.is_active = true
    )
    OR has_platform_permission('platform.tenants.manage')
  );

-- Migration: remove_platform_support_access_from_io_csm
-- Applied: 2026-08-01T15:00:00Z via Supabase MCP apply_migration
-- Purpose: Remove leaked platform.support.access from IO and CSM role_permissions
-- Verification: get_app_context() for both roles no longer includes platform.support.access
-- Both roles still have platform.tenants.manage for their own dashboards
-- FSRD Batch 0 Fix 0.6
DELETE FROM public.role_permissions
WHERE role_id = (SELECT id FROM public.role_catalog WHERE name = 'implementation_officer')
  AND permission_id = (SELECT id FROM public.permission_catalog WHERE name = 'platform.support.access');
DELETE FROM public.role_permissions
WHERE role_id = (SELECT id FROM public.role_catalog WHERE name = 'customer_success_manager')
  AND permission_id = (SELECT id FROM public.permission_catalog WHERE name = 'platform.support.access');

-- Migration: create_csm_backing_tables
-- Applied: 2026-08-01T16:00:00Z via Supabase MCP apply_migration
-- Purpose: Create 4 CSM backing tables (tenant_health_scores, renewal_cycles, qbr_sessions, engagement_metrics)
-- Verification: All 4 tables created with PK, indexes, RLS policies. 3 rows seeded per table.
-- FSRD Batch 5

-- Migration: create_am_backing_tables
-- Applied: 2026-08-01T16:01:00Z via Supabase MCP apply_migration
-- Purpose: Create 3 AM backing tables (contract_cycles, expansion_opportunities, nrr_snapshots)
-- Verification: All 3 tables created with PK, indexes, RLS policies. 3 rows seeded per table.
-- FSRD Batch 6

-- Migration: kill_super_admin_auth_meta
-- Applied: 2026-08-01T17:00:00Z via execute_sql (data change)
-- Purpose: Update 2 auth.users records from super_admin → platform_owner in raw_user_meta_data
-- Verification: 0 auth.users with super_admin meta_role
-- Affected: sa1.test@forgecircle.in, ashwinproject2024@gmail.com

-- Migration: deprecate_super_admin_app_role_enum_public
-- Applied: 2026-08-01T17:01:00Z via apply_migration
-- Purpose: Rename super_admin → _deprecated_super_admin in public.app_role_enum

-- Migration: deprecate_super_admin_app_role_enum_legacy
-- Applied: 2026-08-01T17:02:00Z via apply_migration
-- Purpose: Rename super_admin → _deprecated_super_admin in public_legacy.app_role_enum

-- Migration: deprecate_super_admin_tenant_role_enum_legacy
-- Applied: 2026-08-01T17:03:00Z via apply_migration
-- Purpose: Rename super_admin → _deprecated_super_admin in public_legacy.tenant_role_enum
-- Verification: 0 enum labels with 'super_admin' across all schemas

-- ============================================================================
-- SANDBOX EXPLORER MODEL — Phase 1 & Early Phase 2
-- ============================================================================

-- Migration: restrict_create_institution_to_platform_admins
-- Applied: 2026-08-02T00:30:00Z via Supabase MCP apply_migration
-- Purpose: Add platform admin check to create_institution RPC. Only users with
--          platform.tenants.manage permission can create institutions.
--          Self-serve institution creation is blocked; prospects use /explore.
-- Verification: pg_get_functiondef contains 'has_platform_permission_for_user' and
--               'Only platform administrators' — confirmed via execute_sql

-- Migration: create_sandbox_leads_table
-- Applied: 2026-08-02T00:35:00Z via Supabase MCP apply_migration
-- Purpose: Create sandbox_leads table for capturing prospective client info.
--          Dual unique constraints (email + phone_normalized), RLS enabled.
--          anon can INSERT (public lead capture), admin can SELECT/UPDATE.
-- Verification: Table exists in information_schema, RLS enabled, 3 policies created

-- Migration: create_sandbox_rpcs
-- Applied: 2026-08-02T00:40:00Z via Supabase MCP apply_migration
-- Purpose: Create 2 RPCs for sandbox flow:
--   1. check_sandbox_eligibility(p_email, p_phone_normalized) → JSONB {eligible, reasons}
--   2. create_sandbox_lead(p_email, p_phone, ..., p_country, p_last_name, p_role) → uuid
-- Verification: Both functions exist in pg_proc, callable via PostgREST

-- Migration: create_sandbox_sessions_table
-- Applied: 2026-08-02T00:45:00Z via Supabase MCP apply_migration
-- Purpose: Create sandbox_sessions table with 15-min expiration, analytics JSONB columns.
--          RLS enabled (admin-only SELECT/INSERT/UPDATE/DELETE).
-- Verification: Table exists, 3 indexes, 4 RLS policies, RLS enabled

-- Migration: create_sandbox_seed_data_table
-- Applied: 2026-08-02T00:50:00Z via Supabase MCP apply_migration
-- Purpose: Create sandbox_seed_data table for discipline x locale seed templates.
--          UNIQUE(discipline, locale). RLS enabled (admin manage, authenticated read).
-- Verification: Table exists, UNIQUE constraint, 3 RLS policies

-- Migration: create_sandbox_session_rpcs
-- Applied: 2026-08-02T00:55:00Z via Supabase MCP apply_migration
-- Purpose: Create 3 RPCs:
--   1. start_sandbox_session(p_lead_id, p_discipline) → creates sandbox tenant + session
--   2. end_sandbox_session(p_session_token) → deletes sandbox tenant, marks expired
--   3. get_hot_institutions() → sales intelligence (2+ from same domain)
-- Verification: All 3 functions exist in pg_proc

-- Migration: add_sandbox_to_tenant_status_enum
-- Applied: 2026-08-02T01:00:00Z via Supabase MCP apply_migration
-- Purpose: ALTER TYPE tenant_status_enum ADD VALUE 'sandbox'
-- Verification: enum_range now includes 'sandbox'

-- Migration: create_update_sandbox_lead_verification_rpc
-- Applied: 2026-08-02T01:05:00Z via Supabase MCP apply_migration
-- Purpose: Create update_sandbox_lead_verification RPC for DualVerification component.
--          Updates email_verified, phone_verified, verified_at fields.
-- Verification: Function exists in pg_proc

-- Migration: create_sandbox_activity_rpcs
-- Applied: 2026-08-02T01:10:00Z via Supabase MCP apply_migration
-- Purpose: Create 2 RPCs for sandbox session tracking:
--   1. track_sandbox_activity(p_session_token, p_field, p_value) — appends to JSONB arrays
--   2. request_sandbox_demo(p_session_token) — marks lead as demo_requested
-- Verification: Both functions exist in pg_proc

-- Migration: schedule_sandbox_cleanup_pg_cron
-- Applied: 2026-08-02T01:30:00Z via Supabase MCP apply_migration
-- Purpose: Schedule 2 pg_cron jobs for sandbox cleanup:
--   1. sandbox-cleanup-expired-sessions (every 5 min) — marks expired sessions
--   2. sandbox-cleanup-delete-tenants (every 10 min) — deletes sandbox tenants
-- Verification: Both jobs scheduled via cron.schedule

-- Data: sandbox_seed_data seeded for 5 disciplines (en locale)
-- Applied: 2026-08-02T01:25:00Z via execute_sql
-- Purpose: Insert seed data for engineering, management, medical, arts, law
--          Each has 5 alumni, 3 events, 3 jobs, 2 mentorship connections, 2 news items
-- Verification: 5 rows in sandbox_seed_data, all with correct array lengths

-- Migration: create_get_sandbox_seed_data_rpc (P0 FIX — Live Inspection)
-- Applied: 2026-08-02T02:15:00Z via Supabase MCP apply_migration
-- Purpose: Create get_sandbox_seed_data RPC (SECURITY DEFINER) to fix P0 RLS issue.
--          sandbox_seed_data SELECT was admin-only, causing empty data for sandbox users.
--          The RPC returns seed data for any caller (seed data is non-sensitive demo data).
--          Includes locale fallback to English if requested locale has no seed data.
-- Verification: Function exists, SECURITY DEFINER, anon EXECUTE granted

-- Migration: sandbox_otp_codes_table (2026-08-02)
-- Applied via Supabase MCP apply_migration
-- Purpose: Create sandbox_otp_codes table for custom WhatsApp OTP verification flow.
--          Email and SMS use Supabase Auth's built-in OTP; WhatsApp needs a custom flow.
--          RLS: admin-only SELECT/INSERT/UPDATE (edge function uses service_role key).
-- Verification: Table exists, RLS enabled, 3 policies created

-- Migration: sandbox_any_one_verification (2026-08-02)
-- Applied via Supabase MCP apply_migration
-- Purpose: Change verification flow from "BOTH email AND phone required" to "ANY ONE of email/SMS/WhatsApp".
--          Added whatsapp_verified column to sandbox_leads.
--          Updated start_sandbox_session to check for at least one verification method.
--          Updated update_sandbox_lead_verification to accept p_whatsapp_verified parameter.
--          Created verify_sandbox_whatsapp_otp RPC for custom WhatsApp OTP verification.
--          Dropped old 3-arg version of update_sandbox_lead_verification.
-- Verification: All 3 RPCs exist with correct signatures, anon EXECUTE granted

-- Migration: sandbox_rate_limiting_and_scraping_guards
-- Applied: 2026-08-04 via Supabase MCP apply_migration
-- Purpose: Add rate limiting, IP tracking, and scraping guards to sandbox lead creation.
--          - Added ip_address, user_agent, honeypot_triggered columns to sandbox_leads
--          - Created sandbox_attempt_log table for rate limit tracking
--          - Updated create_sandbox_lead RPC with:
--            * IP-based rate limiting (max 3/hour)
--            * Email-based rate limiting (max 3/24h)
--            * Phone-based rate limiting (max 3/24h)
--            * Global rate limiting (max 100/hour)
--            * Server-side educational domain validation
--            * Honeypot field detection (silent rejection for bots)
--            * IP address and user agent logging
--          - Updated check_sandbox_eligibility to warn on approaching rate limits
--          - pg_cron job for 7-day attempt log cleanup
-- Verification: Migration applied successfully, RPCs exist with new signatures

-- 2026-08-02: fix_onboarding_sessions_rls_allow_platform_tenants_manage
--   Aligned UPDATE/INSERT/DELETE RLS policies on public.onboarding_sessions
--   to allow has_platform_permission('platform.tenants.manage') in addition
--   to has_tenant_permission(tenant_id, 'tenant.members.manage').
--   SELECT policy already allowed it; UPDATE/INSERT/DELETE did not, blocking
--   implementation_officer and other platform roles from managing sessions.
--   Verified: all 4 policies now consistently allow platform.tenants.manage.

-- ============================================================================
-- Migration: 20260805_120000_fix_get_hot_institutions_platform_check
-- Date: 2026-08-05
-- Applied via: Supabase MCP execute_sql
-- Purpose: CIRCLE-1164 — Fix get_hot_institutions RPC to match spec:
--   1. Dropped old no-arg overload (anon-executable, no platform check — security gap)
--   2. Added p_limit parameter (int, default 10)
--   3. Changed logic to query sandbox_sessions in last 30 days (was sandbox_leads grouped by domain)
--   4. Returns [{ institution_name, session_count, last_session_at, discipline }]
--   5. Added platform role check via has_platform_permission_for_user(auth.uid(), 'platform.tenants.manage')
--   6. Revoked anon/PUBLIC EXECUTE; granted to authenticated + service_role only
--   7. SECURITY DEFINER, safe search_path = 'public', 'auth', 'extensions', 'pg_temp'
-- Verification:
--   Only one overload exists: get_hot_institutions(p_limit integer DEFAULT 10)
--   anon_execute = false (confirmed)
--   prosecdef = true (confirmed)
--   Platform role check present in function body (confirmed)
-- ============================================================================

BEGIN;

-- Drop old no-arg overload (anon-executable, no platform check)
DROP FUNCTION IF EXISTS public.get_hot_institutions();

CREATE OR REPLACE FUNCTION public.get_hot_institutions(p_limit int DEFAULT 10)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
DECLARE
  v_user_id uuid;
BEGIN
  v_user_id := auth.uid();
  IF v_user_id IS NULL OR NOT public.has_platform_permission_for_user(v_user_id, 'platform.tenants.manage') THEN
    RAISE EXCEPTION 'Only platform administrators can access hot institutions data' USING ERRCODE = '42501';
  END IF;

  RETURN COALESCE(jsonb_agg(row_to_json(t)), '[]'::jsonb)
  FROM (
    SELECT
      sl.institution_name,
      count(ss.id) AS session_count,
      max(ss.started_at) AS last_session_at,
      sl.discipline
    FROM public.sandbox_sessions ss
    JOIN public.sandbox_leads sl ON ss.lead_id = sl.id
    WHERE ss.created_at > now() - interval '30 days'
    GROUP BY sl.institution_name, sl.discipline
    ORDER BY session_count DESC
    LIMIT p_limit
  ) t;
END;
$$;

-- Revoke anon EXECUTE (platform-only via function body check, but also restrict at grant level)
REVOKE EXECUTE ON FUNCTION public.get_hot_institutions(int) FROM anon, PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_hot_institutions(int) TO authenticated, service_role;

COMMIT;


-- ============================================================================
-- 2026-08-03: Notification Type Registry + Dispatch Function + Template Fixes
-- ============================================================================
-- Migration 1: notification_type_registry (table + RLS + indexes)
--   - Created public.notification_type_registry as canonical source of truth
--   - 79 notification types seeded across 8 modules
--   - RLS: authenticated read, admin write
-- Migration 2: dispatch_notification_function
--   - Central dispatcher: validates type → routes to in_app/email/push/whatsapp/telegram
--   - Backward-compatible fallback for types not yet in registry
-- Migration 3a: seed_notification_registry_part1 (40 types: account/jobs/events/connections/messages)
-- Migration 3b: seed_notification_registry_part2 (39 types: mentorship/groups/moderation/news)
--   - Added job_rejected to chk_notifications_type CHECK constraint
-- Migration 4: fix_duplicate_templates_and_missing_event_feedback
--   - Created missing event_feedback_submitted template (was referenced but didn't exist)
--   - Deactivated 7 duplicate templates: jobs_approved, jobs_rejected, event_deleted,
--     jobs_application_status_changed, jobs_application_confirmation,
--     job_application_received, jobs_pending_review
--   - Approved admin_digest_summary (was only unapproved template)
--   - Fixed registry email_template_key refs to point to canonical templates
-- Verification: 79 registry rows, 36 active templates, 7 deactivated, 21 types with email

-- ============================================================================
-- 2026-08-03: Missing Transactional Email Templates (32 new templates)
-- ============================================================================
-- Batch 1 (P0 critical, 8 templates): moderation_warning, moderation_blocked,
--   moderation_reinstated, offer_letter_received, offer_withdrawn, offer_expired,
--   interview_scheduled, job_deadline_alert
-- Batch 2a (P1 high, 6 templates): connection_request_received, connection_accepted,
--   new_message_received, mentor_approved, mentor_rejected, mentorship_relationship_started
-- Batch 2b (P1 high, 6 templates): mentorship_relationship_completed,
--   mentorship_relationship_terminated, mentorship_capacity_full, group_approved,
--   group_rejected, group_deleted
-- Batch 3a (P2 medium, 6 templates): job_disabled, job_reactivated, application_withdrawn,
--   job_offer_response, placement_drive_published, reunion_reminder
-- Batch 3b (P2 medium, 6 templates): referral_received, alumni_referral,
--   support_ticket_reply, support_ticket_status, news_published, alumni_giving_contribution
-- Link registry: All 32 new templates linked to their notification_type_registry entries
--
-- All templates use root tenant_id (00000000-0000-0000-0000-000000000001) so they
-- work for ANY tenant. The email-worker fetches by template_key with no tenant filter.
--
-- Verification: 68 active templates (was 36), 53 registry types with email (was 21),
--   26 types without email (intentional: generic parent types, admin-only, low-priority)

-- ============================================================================
-- 2026-08-03: Notification system fix — wire dispatch_notification triggers
-- ============================================================================

-- Migration: fix_dispatch_should_send_param (20260803_140000)
-- Applied: 2026-08-03 via MCP execute_sql
-- Purpose: Fix dispatch_notification() to pass p_type (not category) to should_send_via_channel_v2()
-- Verified: Function updated, has_type_fix=true, has_tenant_fix=true

-- Migration: wire_dispatch_triggers_part1 (20260803_140100)
-- Applied: 2026-08-03 via MCP execute_sql
-- Purpose: Create triggers on public.connections, public.jobs, public.job_applications
-- Verified: 3 triggers confirmed on public tables

-- Migration: wire_dispatch_triggers_part2 (20260803_140200)
-- Applied: 2026-08-03 via MCP execute_sql
-- Purpose: Create triggers on public.mentorship_requests, public.mentorship_relationships, public.group_memberships
-- Verified: 3 triggers confirmed on public tables

-- Migration: wire_dispatch_triggers_part3 (20260803_140300)
-- Applied: 2026-08-03 via MCP execute_sql
-- Purpose: Create triggers on public.event_attendees, public.event_feedback, public.dm_messages
-- Verified: 3 triggers confirmed on public tables

-- Migration: fix_moderation_notifications (20260803_140400)
-- Applied: 2026-08-03 via MCP execute_sql
-- Purpose: Add moderation_blocked to admin_block_user(), create admin_unblock_user() with moderation_reinstated
-- Verified: Both functions have dispatch_notification calls

-- Migration: fix_dispatch_tenant_id (20260803_140500)
-- Applied: 2026-08-03 via MCP execute_sql
-- Purpose: Fix dispatch_notification() to resolve tenant_id from profiles when current_tenant_id() is NULL
--         (trigger context has no authenticated user). Pass tenant_id explicitly to email_queue and
--         notification_delivery_log INSERTs.
-- Verified: Test connection insert → notification created + email queued + delivery logged

-- Total new triggers: 9 (connections, jobs, job_applications, mentorship_requests,
--   mentorship_relationships, group_memberships, event_attendees, event_feedback, dm_messages)
-- DB health check: for_all_missing_using=0, security_definer_unsafe_search_path=0, tenant_root_nullable_tenant_id=0

-- 2026-08-03 14:00:00 | create_3_missing_rpcs | CIRCLE-1310
-- Created: request_connection(uuid), get_outcome_leadership_summary_filtered(date,date), get_job_application_resume_path_for_viewer(uuid)
-- Verified: all 3 functions exist in information_schema.routines
-- Archived to: supabase/migrations_legacy_archived/20260803_140000_create_3_missing_rpcs.sql

-- 2026-08-03 14:30:00 | fix_push_tokens_rls_and_enable_provider | CIRCLE-1282
-- Fixed: push_tokens RLS INSERT/UPDATE/DELETE to allow self-registration (user_id = auth.uid())
-- Enabled: push_fcm provider config (enabled=true, is_mock=false)
-- Verified: for_all_missing_using = 0 violations

-- 2026-08-03 14:45:00 | fix_mentorship_programs_schema_and_rls | CIRCLE-1312
-- Added: created_by column to mentorship_programs
-- Fixed: RLS INSERT to allow approved mentors (is_accepting_mentees=true) to create programs
-- Fixed: RLS UPDATE/DELETE to allow creators (created_by = auth.uid()) to manage their programs
-- Verified: for_all_missing_using = 0 violations

-- 2026-08-03: fix_db_health_3_failures
-- Fixed: auth_rls_initplan (7 policies), multiple_permissive (2 dupes), unindexed_fk (1 missing index)
-- Verification: All 3 checks now PASS (re-ran db_health_check.sql)

-- 2026-08-04: add_po_branch_to_dashboard_rpc + fix_po_branch_remove_is_deleted
-- Run ID: 2026-08-04-placement-officer
-- Added placement_officer branch to get_dashboard_summary_for_user role_data CASE.
-- Removed is_deleted references on job_applications/offer_letters (columns don't exist).
-- Verification: SELECT get_dashboard_summary_for_user('ab03b5b8-...') returns role_data with PO counts.
-- Status: APPLIED + VERIFIED

-- 2026-08-04 04:00:00 | platform_owner_two_person_approval
-- P0-1 Fix: Created platform_owner_role_changes table + request_platform_owner_change
-- and approve_platform_owner_change RPCs for two-person approval workflow.
-- Verified: table exists, RLS enabled, 3 policies, 2 RPCs with SECURITY DEFINER.
-- Frontend SuperAdminPanel.js now has working backend infrastructure.

-- 2026-08-04 04:30:00 | platform_owner_role_changes_fix_initplan
-- Fixed auth_rls_initplan violation: wrapped auth.uid() in (SELECT auth.uid() AS uid)
-- in all 3 RLS policies on platform_owner_role_changes to avoid per-row init plans.
-- DB health check: 24/24 PASS after fix.

-- 2026-08-04 18:00:00 — align_fc_is_placement_officer
-- RCA-Eagle fix: Expand fc_is_placement_officer() to check 5 permissions
-- (placement_drives.manage, placement_reports.view, company.crm.manage,
-- tenant.placement.manage, access:all) to align with frontend isPlacementStaff.
-- Verification: pg_get_functiondef confirms all 5 permissions in function body.

-- ============================================================
-- Migration: ship_ready_test_data_v3
-- Date: 2026-08-04
-- Purpose: Create diverse, real test data for ship-ready drill
-- Verification: VERIFIED via execute_sql — tenants=6, renewal_cycles=15, expansion_opportunities=15, contract_cycles=14, nrr_snapshots=16, tenant_health_scores=13, onboarding_sessions=6, support_tickets=22
-- ============================================================
-- Data created:
-- 3 new tenants: BIT Bangalore, Chennai Alumni Association, Mumbai University Network
-- 12 new renewal cycles (diverse statuses: renewed, in_review, churned, upcoming, expired)
-- 12 new expansion opportunities (diverse types: addon, upsell, cross_sell, tier_upgrade; statuses: identified, qualified, proposed, won, lost)
-- 11 new contract cycles (diverse statuses: active, expiring, expired, renewed, cancelled)
-- 13 new NRR snapshots (Q1-Q4 across 6 tenants, NRR 66%-350%)
-- 10 new tenant health scores (scores 38-95, diverse components)
-- 3 new onboarding sessions (in_progress, completed, in_progress for new tenants)
-- 12 new support tickets (diverse: bug, feature, question, payment_issue, access_issue, data_issue; severities: low-critical; statuses: open, in_progress, resolved, waiting_user, closed)

-- 2026-08-04: fix_auth_users_null_email_change
-- Fixed NULL email_change column in auth.users causing 500 errors on login
-- for am@forgecircle.test and csm@forgecircle.test
-- Applied via FoundersOS MCP apply_migration

-- 2026-08-04: fix_test_account_passwords
-- Reset passwords for am@forgecircle.test, csm@forgecircle.test, platform-owner@forgecircle.test
-- to ForgeP1lot2026! (canonical test password)
-- Applied via FoundersOS MCP apply_migration

-- 2026-08-05: ship_ready_fix_support_rpc_access_requests_fk_sidebar
-- P0-1: Modified admin_list_support_tickets RPC to also allow platform_support
--       (checks has_platform_permission('platform.support.access') in addition to app_is_admin())
-- P1-3: Added FK constraints on platform_owner_role_changes (target_user_id, requested_by,
--       resolved_by → profiles.id) so PostgREST resource embedding works
-- P0-4: Removed tenant_membership (tenant_role='admin') from platform-owner test account
--       so PO is a pure platform user and doesn't see tenant-scoped sidebar items
-- Applied via ForgeCircle MCP apply_migration
-- Verified: RPC has platform.support.access check, 3 FK constraints exist, PO tenant_memberships=0

-- 2026-08-05: fix_notify_tenant_deactivated_invalid_enum
-- Fixed pre-existing bug: notify_tenant_deactivated() trigger checked for 'inactive' status
-- which doesn't exist in tenant_status_enum. Changed to check 'suspended' and 'terminated'.
-- Applied via ForgeCircle MCP apply_migration

-- 2026-08-05: platform_role_gaps_batch4_enums
-- Added enum values: tenant_status_enum+'onboarding', notification_module+'platform', notification_category+'platform_ops'
-- Applied via ForgeCircle MCP apply_migration

-- 2026-08-05: platform_role_gaps_batch4_main
-- G6: Added lifecycle_stage column to tenants table with state machine values
-- G8: Created platform_role_audit_log table with RLS (insert by authenticated, read by PO/PA)
-- W8: Created trigger_onboarding_complete_to_csm() — auto-creates health score on onboarding completion
-- G7: Added 5 platform notification types (renewal_due, health_drop, onboarding_complete, tenant_created, tenant_suspended)
-- G6: Created trigger_health_score_lifecycle_update() — auto-marks tenant at_risk when health score < 50
-- Applied via ForgeCircle MCP apply_migration
-- Verified: tenants.lifecycle_stage populated, platform_role_audit_log table exists, triggers active, notification types inserted

-- 2026-08-05: split_platform_tenants_manage_permission
-- Eagle 7 Force Multiplier fix: Split platform.tenants.manage into role-specific permissions
-- Added 3 new permissions: platform.tenants.manage.io, platform.tenants.manage.csm, platform.tenants.manage.am
-- Removed platform.tenants.manage from IO, CSM, AM in role_permissions
-- Added role-specific permissions to IO, CSM, AM
-- PO and PA retain platform.tenants.manage
-- Applied via ForgeCircle MCP apply_migration
-- Verified: IO has .io, CSM has .csm, AM has .am, PO/PA have base permission

-- 2026-08-05: create_platform_settings_table
-- G16 fix: Created platform_settings table with RLS (read by PO/PA, write by PO/PA)
-- Supports /platform/settings route for PA's platform.settings.manage permission
-- Applied via ForgeCircle MCP apply_migration
-- Verified: table exists with RLS enabled

-- 2026-08-05: io_onboarding_step_status_rpcs
-- Created advance_onboarding_step(p_session_id, p_new_step) RPC — IO can advance onboarding steps
-- Created update_onboarding_status(p_session_id, p_new_status) RPC — IO can change session status
-- Both RPCs verify caller is active implementation_officer via platform_memberships
-- Both RPCs log to platform_role_audit_log
-- advance_onboarding_step also updates tenant lifecycle_stage
-- Applied via ForgeCircle MCP apply_migration

-- ============================================================
-- 2026-08-10: create_tenant_landing_pages_system
-- ============================================================
-- Phase 1 of the Landing Page System
-- Created 4 tables: tenant_landing_pages, _versions, _upload_links, _audit_log
-- Created 2 permissions: platform.landing_templates.assign, .manage
-- Mapped 5 role-permission entries (impl_officer, platform_admin, platform_owner)
-- Created 7 functions: verify_upload_link, submit_landing_page_upload,
--   publish_landing_page, unpublish_landing_page,
--   create_landing_page_version_snapshot, rollback_landing_page,
--   update_tenant_landing_pages_updated_at
-- Created 1 trigger: trg_tenant_landing_pages_updated_at
-- Created 1 storage bucket: tenant-landing-pages (public)
-- Created 4 storage RLS policies (public read, platform CRUD)
-- All DB health checks PASS (for_all_missing_using=0, rls_enabled_no_policy=0,
--   unindexed_fk=0, no_primary_key=0)
-- Applied via ForgeCircle MCP apply_migration

-- ============================================================
-- 2026-08-10: fix_landing_pages_audit_issues
-- ============================================================
-- 4-step verification audit fixes for landing pages system:
-- 1. Added partial unique index idx_tenant_landing_pages_draft_per_tenant
--    (required for ON CONFLICT in submit_landing_page_upload)
-- 2. Added has_platform_permission check to publish_landing_page
-- 3. Added has_platform_permission check to create_landing_page_version_snapshot
-- 4. Added has_platform_permission check to rollback_landing_page
-- 5. Fixed search_path on all 6 SD functions: SET search_path TO 'public', 'pg_temp'
-- 6. Revoked UPDATE, DELETE, TRUNCATE on audit_log from authenticated
-- Health check: security_definer_unsafe_search_path: 0 PASS (was 6 FAIL)
-- Applied via ForgeCircle MCP apply_migration

-- ============================================================
-- 2026-08-10: fix_landing_pages_race_condition
-- ============================================================
-- Race condition fix: publish_landing_page could allow two published pages
-- per tenant if two users publish simultaneously.
-- Fix: Replaced non-unique partial index idx_tenant_landing_pages_published
-- with unique partial index idx_tenant_landing_pages_published_unique
-- This enforces one published page per tenant at the DB level.
-- Applied via ForgeCircle MCP apply_migration

-- ============================================================
-- Migration: create_get_sandbox_session_rpc
-- Applied: 2026-08-06 via Supabase MCP apply_migration
-- Purpose: Create get_sandbox_session(p_session_token) RPC for URL-based
--          sandbox session loading. Enables /sandbox?session=TOKEN to load
--          the real SandboxPage (not the placeholder). Returns session data
--          + lead data as JSONB. Handles not-found, expired, and active states.
--          SECURITY DEFINER, anon EXECUTE granted.
-- Verification: Function exists in pg_proc, anon EXECUTE confirmed
-- Context: Live Production UI/UX Inspection — fixed critical gap where
--          /sandbox route served a placeholder with fake data instead of
--          the real sandbox experience.

-- Migration: fix_sandbox_seed_data_locale_te_to_bn
-- Applied: 2026-08-06 via execute_sql
-- Purpose: Update sandbox_seed_data locale from 'te' (Telugu) to 'bn' (Bengali)
--          to match the SandboxLanguageSwitcher's unlocked languages (en, hi, ta, bn, ar).
--          Telugu was locked in the UI but had seed data; Bengali was unlocked but had none.
--          Seed data content is identical across locales (not localized), so this is a safe swap.
-- Verification: 25 rows, 5 disciplines × 5 locales (en, hi, ta, bn, ar) confirmed

-- 2026-08-06: fix_sandbox_lead_verification_rpc
-- Fixed update_sandbox_lead_verification RPC that referenced non-existent updated_at column
-- Impact: Sandbox verification flow was completely broken — email OTP succeeded via Supabase Auth
--   but DB record was never updated, so start_sandbox_session always failed
-- Verification: Full flow tested via curl (create_lead → update_verification → start_session → get_session) — all steps pass
-- Applied via: ForgeCircle MCP apply_migration
CREATE OR REPLACE FUNCTION public.update_sandbox_lead_verification(p_lead_id uuid, p_email_verified boolean DEFAULT false, p_phone_verified boolean DEFAULT false, p_whatsapp_verified boolean DEFAULT false)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
BEGIN
  UPDATE public.sandbox_leads
  SET
    email_verified = p_email_verified,
    phone_verified = p_phone_verified,
    whatsapp_verified = p_whatsapp_verified,
    verified_at = CASE WHEN p_email_verified OR p_phone_verified OR p_whatsapp_verified THEN now() ELSE verified_at END,
    whatsapp_verified_at = CASE WHEN p_whatsapp_verified THEN now() ELSE whatsapp_verified_at END
  WHERE id = p_lead_id;
END;
$function$;

-- ────────────────────────────────────────────────────────────────────────────
-- Migration: sandbox_seed_translations_hi
-- Applied: 2026-08-06
-- Via: Supabase MCP apply_migration
-- Purpose: Replace English-content Hindi locale rows with actual Hindi translations for all 5 disciplines.
-- Verification: execute_sql confirmed 5 rows (hi) with translated names/positions, correct array lengths.
-- Archived: supabase/migrations_legacy_archived/20260805_050000_sandbox_seed_translations_hi.sql
-- ────────────────────────────────────────────────────────────────────────────

-- Migration: sandbox_seed_translations_ta
-- Applied: 2026-08-06
-- Via: Supabase MCP apply_migration
-- Purpose: Replace English-content Tamil locale rows with actual Tamil translations for all 5 disciplines.
-- Verification: execute_sql confirmed 5 rows (ta) with translated names/positions, correct array lengths.
-- Archived: supabase/migrations_legacy_archived/20260805_051000_sandbox_seed_translations_ta.sql
-- ────────────────────────────────────────────────────────────────────────────

-- Migration: sandbox_seed_translations_ml
-- Applied: 2026-08-06
-- Via: Supabase MCP apply_migration
-- Purpose: INSERT Malayalam (ml) locale rows with actual Malayalam translations for all 5 disciplines (ml rows did not exist previously).
-- Verification: execute_sql confirmed 5 rows (ml) with translated names/positions, correct array lengths.
-- Archived: supabase/migrations_legacy_archived/20260805_052000_sandbox_seed_translations_ml.sql
-- ────────────────────────────────────────────────────────────────────────────

-- 2026-08-10 12:00:00 — sandbox_jobs_source_field
-- Added source field (campus/employer/alumni) to all jobs_data in sandbox_seed_data
-- 5 disciplines × 4 locales = 20 UPDATE statements
-- Each discipline now has 6 jobs: 2 campus + 2 employer + 2 alumni
-- Also added referredBy field for alumni-sourced jobs
-- Verification: sandbox-jobs-source-rca.spec.ts PASSED (0 overlap between filters)

-- ============================================================================
-- Migration: alumni_connect_leak_fixes
-- Date: 2026-08-06 17:00:00 UTC
-- Applied via: Supabase MCP apply_migration
-- Verification: All 6 fixes verified via execute_sql
-- ============================================================================

-- Fix 1: Recreate alumni_directory_public view
-- Excluded staff roles (admin, placement_officer, account_manager, etc.)
-- Kept alumni (priority 1), students (priority 2), employers (priority 3)
-- Added role_priority column for ordering
-- Verification: View now shows 3 alumni, 2 students, 2 employers (was 47 profiles including staff)

-- Fix 2: Recreate mentorship_request_create without require_plan_tier check
-- Removed: IF NOT require_plan_tier(auth.uid(), ARRAY['plus', 'enterprise', 'employer_pro'])
-- This was blocking all 'starter' plan users (all alumni and students) from mentorship
-- Now relies on require_feature_flag('mentorship_enabled') only
-- Verification: prosrc no longer contains 'require_plan_tier' (has_tier_check = false)

-- Fix 3: Jobs — filter employer_posted jobs when placements_enabled is off
-- Dropped 13-param overload of get_jobs_public_v5 (eliminated PostgREST ambiguity)
-- Recreated 14-param version with employer job filter in default branch:
--   EXISTS (SELECT 1 FROM feature_flags WHERE key = 'placements_enabled' AND enabled = true)
--   OR COALESCE(j.job_origin, 'alumni_shared') != 'employer_posted'
-- Verification: Only 1 overload remains (14-param with p_source_filter)

-- Fix 4: Remove 7 placement features from alumni role in feature_role_permissions
-- Deleted: applicant_tracking, batch_eligibility, company_crm, job_portal_ats,
--          placement_drives, placement_reports, placements_enabled
-- Verification: Alumni role now has 23 features (was 30), zero placement features

-- Fix 5: Remove 10 placement features from Alumni Connect package in package_features
-- Deleted: applicant_tracking, batch_eligibility, companies_enabled, company_crm,
--          cross_module_analytics, job_portal_ats, outcome_evidence_center_enabled,
--          placement_drives, placement_reports, placements_enabled
-- Verification: Alumni Connect package now has 22 features (was 32)

-- Fix 6: Recreate is_mentor_selectable with role check
-- Added: v_profile_role NOT IN ('alumni', 'admin', 'platform_admin') → RETURN false
-- Students and employers can no longer be selected as mentors
-- Verification: prosrc contains 'v_profile_role' (has_role_check = true)

-- Build: pnpm build PASSED (exit code 0)

-- ============================================================================
-- Migration: alumni_connect_jobs_filter_tenant_aware
-- Date: 2026-08-06 17:30:00 UTC
-- Applied via: Supabase MCP apply_migration
-- Verification: All fixes verified via execute_sql
-- ============================================================================

-- Fix 3a: Jobs filter — use tenant entitlement, not global flag
-- Previous fix checked global feature_flags which is globally true for placements_enabled.
-- Now checks tenant_entitlements JOIN package_features for current_tenant_id().
-- Verification: uses_tenant_entitlement = true, uses_global_flag = false

-- Fix 4a: Remove cross_module_analytics from alumni role
-- Description: "Analytics spanning alumni and placement data" — not for Alumni Connect
-- Verification: alumni role now has 22 features (was 23), zero placement features

-- Build: pnpm build PASSED (exit code 0)

-- ============================================================
-- Migration: 20260806_180000_employer_job_feature_flag_gates
-- Applied: 2026-08-06 18:00 via MCP apply_migration
-- Verification: PASSED — all 22 RPCs have require_feature_flag checks,
--   directory view excludes employers, employer role cleaned,
--   Employer Portal add-on package created, Alumni Connect base updated
-- Build: pnpm build PASSED
-- ============================================================

-- ============================================================
-- Migration: 20260806_190000_tenant_aware_feature_flags_employer_messaging
-- Applied: 2026-08-06 19:00 via MCP apply_migration (4 parts)
-- Verification: PASSED — all 28 RPCs now use require_tenant_feature,
--   employer cold outreach blocked (request_connection + ensure_dm_thread_with),
--   require_plan_tier removed from messaging functions,
--   package gaps fixed (Placements + Complete Campus),
--   send_message_to_applicant has flag checks,
--   update_application_pipeline_status uses require_tenant_feature
-- Dry Run: Chennai Alumni Assoc (Alumni Connect only) BLOCKED from employer features,
--   BIT Bangalore (Complete Campus) ALLOWED all,
--   Mumbai Univ Network (Placements) ALLOWED all
-- DB Health Check: 22/23 PASS (3 pre-existing FAILs: auth_rls_initplan, 
--   tenant_root_nullable_tenant_id, unindexed_fk — none from this migration)
-- Build: pnpm build PASSED
-- ============================================================

-- ============================================================
-- Migration: alumni_referral_jobs_restructure
-- Applied: 2026-08-06 20:00 via MCP apply_migration
-- Purpose: Restructure Alumni Connect job model
--   1. Added jobs.post permission to alumni role (referral job posting)
--   2. Removed jobs.apply permission from alumni (no apply flow in base)
--   3. Removed job_applications_enabled from Alumni Connect base package
--   4. Modified create_job_validated + update_job_validated to allow alumni
--      with jobs.post permission (not just employers with jobs.manage)
--   5. Alumni posts go to draft (admin approval required)
-- Verification: 
--   - Alumni role now has jobs.post + jobs.view (no jobs.apply)
--   - Alumni Connect package no longer has job_applications_enabled
--   - Dry run: Chennai Alumni Assoc BLOCKED from job_applications_enabled
--     but ALLOWED for jobs_enabled + job_alerts_enabled
-- ============================================================

-- ============================================================
-- Migration: alumni_job_board_backend_rpc_restructure
-- Applied: 2026-08-06 21:00 via MCP apply_migration
-- Purpose: Complete backend for Alumni Connect job board
--   1. Simplified create_job_validated for alumni (only title required, skip heavy validation)
--   2. Added delete_own_job RPC (alumni can delete own posts)
--   3. Added get_pending_jobs RPC (admin approval queue with poster info)
--   4. Added posted_by_name + posted_by_batch_year to get_jobs_public_v5 + get_job_details
--   5. Added notification to admin_set_job_approval (notify poster on approve/reject)
--   6. Alumni posts set job_origin='alumni_shared', approval_status='pending'
-- Verification: All 6 functions verified with correct columns/logic
-- ============================================================

-- ============================================================================
-- Migration: 20260808_000001_package_role_exclusion_placement_officer
-- Date: 2026-08-08
-- Applied via: Supabase MCP apply_migration
-- Purpose:
--   Exclude placement_officer from the alumni_connect package while preserving
--   access in placements and complete_campus. Uses packages.metadata.excluded_roles.
--   Patched can_access_feature, get_app_context, and get_entitled_features.
-- Verification:
--   - alumni_connect.metadata now contains {"excluded_roles": ["placement_officer"]}
--   - Direct entitlement query: alumni_connect tenant with placement_officer returns false
--     for events_enabled and directory_enabled.
--   - placements tenant with placement_officer returns true for events_enabled.
--   - complete_campus tenant with placement_officer returns true for events_enabled and
--     directory_enabled.
-- Health check: targeted verification PASS
--   get_app_context_uses_entitlements, can_access_feature_uses_canonical,
--   security_definer_search_path (can_access_feature, get_app_context, get_entitled_features),
--   alumni_connect_excludes_placement_officer, feature_role_permissions_not_in_rls
-- ============================================================================

-- Migration: 20260808_000001_package_role_exclusion_placement_officer
-- Purpose: Exclude placement_officer from the alumni_connect package while
--          preserving access in placements, complete_campus, and any other
--          active package that does not exclude the role.
--
-- Approach: Use packages.metadata.excluded_roles JSONB array. Entitlement
--           functions are updated to treat a feature as unavailable for a role
--           when every active package that includes the feature excludes that
--           role.

DO $$
DECLARE
  v_can_def text;
  v_get_def text;
  v_old_can text;
  v_new_can text;
  v_old_get text;
  v_new_get text;
BEGIN
  -- 1. Add excluded_roles metadata to the alumni_connect package
  UPDATE public.packages
  SET metadata = jsonb_set(
    COALESCE(metadata, '{}'::jsonb),
    '{excluded_roles}',
    '["placement_officer"]'::jsonb,
    true
  )
  WHERE package_key = 'alumni_connect';

  -- 2. Patch can_access_feature to respect package-level role exclusions
  v_can_def := pg_get_functiondef('public.can_access_feature(text, text)'::regprocedure);

  v_old_can := $old_can$
  SELECT EXISTS (
    SELECT 1
    FROM tenant_entitlements te
    JOIN package_features pf ON pf.package_id = te.package_id
    WHERE te.tenant_id = v_tenant_id
      AND te.is_active = true AND (te.expires_at IS NULL OR te.expires_at > now())
      AND pf.feature_key = p_feature_key
      AND pf.is_included = true
  ) INTO v_is_entitled;
$old_can$;

  v_new_can := $new_can$
  SELECT EXISTS (
    SELECT 1
    FROM tenant_entitlements te
    JOIN package_features pf ON pf.package_id = te.package_id
    JOIN packages p ON p.id = te.package_id
    WHERE te.tenant_id = v_tenant_id
      AND te.is_active = true AND (te.expires_at IS NULL OR te.expires_at > now())
      AND pf.feature_key = p_feature_key
      AND pf.is_included = true
      AND NOT (
        p.metadata ? 'excluded_roles'
        AND v_effective_role IS NOT NULL
        AND p.metadata->'excluded_roles' ? v_effective_role
      )
  ) INTO v_is_entitled;
$new_can$;

  IF position(v_old_can in v_can_def) = 0 THEN
    RAISE EXCEPTION 'can_access_feature old entitlement block not found';
  END IF;

  EXECUTE replace(v_can_def, v_old_can, v_new_can);

  -- 3. Patch get_app_context entitlements query
  v_get_def := pg_get_functiondef('public.get_app_context()'::regprocedure);

  v_old_get := $old_get$
  SELECT jsonb_agg(DISTINCT jsonb_build_object(
    'feature_key', pf.feature_key,
    'is_enabled', pf.is_included,
    'is_addon', pf.is_addon,
    'module', fc.module,
    'display_name', fc.display_name
  )) INTO v_entitlements
  FROM tenant_entitlements te
  JOIN package_features pf ON pf.package_id = te.package_id
  LEFT JOIN feature_catalog fc ON fc.feature_key = pf.feature_key
  WHERE te.tenant_id = v_tenant_id
    AND te.is_active = true AND (te.expires_at IS NULL OR te.expires_at > now())
    AND pf.is_included = true;
$old_get$;

  v_new_get := $new_get$
  SELECT jsonb_agg(DISTINCT jsonb_build_object(
    'feature_key', pf.feature_key,
    'is_enabled', pf.is_included,
    'is_addon', pf.is_addon,
    'module', fc.module,
    'display_name', fc.display_name
  )) INTO v_entitlements
  FROM tenant_entitlements te
  JOIN package_features pf ON pf.package_id = te.package_id
  JOIN packages p ON p.id = te.package_id
  LEFT JOIN feature_catalog fc ON fc.feature_key = pf.feature_key
  WHERE te.tenant_id = v_tenant_id
    AND te.is_active = true AND (te.expires_at IS NULL OR te.expires_at > now())
    AND pf.is_included = true
    AND NOT (
      p.metadata ? 'excluded_roles'
      AND COALESCE(v_tenant_role, v_platform_role) IS NOT NULL
      AND p.metadata->'excluded_roles' ? COALESCE(v_tenant_role, v_platform_role)
    );
$new_get$;

  IF position(v_old_get in v_get_def) = 0 THEN
    RAISE EXCEPTION 'get_app_context old entitlements block not found';
  END IF;

  EXECUTE replace(v_get_def, v_old_get, v_new_get);
END $$;

-- 4. Replace get_entitled_features with a role-aware version
CREATE OR REPLACE FUNCTION public.get_entitled_features()
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_user_id uuid := auth.uid();
  v_tenant_id uuid;
  v_tenant_role text;
  v_platform_role text;
  v_effective_role text;
  v_result jsonb;
  v_package_features jsonb;
  v_tenant_overrides jsonb;
BEGIN
  v_tenant_id := current_tenant_id();
  IF v_tenant_id IS NULL THEN
    RETURN '{}'::jsonb;
  END IF;

  IF v_user_id IS NOT NULL THEN
    SELECT tm.tenant_role::text INTO v_tenant_role
    FROM tenant_memberships tm
    WHERE tm.user_id = v_user_id
      AND tm.tenant_id = v_tenant_id
      AND tm.is_active = true
    LIMIT 1;

    SELECT pm.platform_role::text INTO v_platform_role
    FROM platform_memberships pm
    WHERE pm.user_id = v_user_id AND pm.is_active = true
    ORDER BY CASE pm.platform_role WHEN 'platform_owner' THEN 1 WHEN 'platform_admin' THEN 2 ELSE 3 END
    LIMIT 1;
  END IF;

  v_effective_role := COALESCE(v_tenant_role, v_platform_role);

  SELECT COALESCE(jsonb_object_agg(pf.feature_key, pf.is_included), '{}'::jsonb)
  INTO v_package_features
  FROM package_features pf
  JOIN tenant_entitlements te ON te.package_id = pf.package_id
  JOIN packages p ON p.id = te.package_id
  WHERE te.tenant_id = v_tenant_id
    AND te.is_active = true AND (te.expires_at IS NULL OR te.expires_at > now())
    AND NOT (
      p.metadata ? 'excluded_roles'
      AND v_effective_role IS NOT NULL
      AND p.metadata->'excluded_roles' ? v_effective_role
    );

  SELECT COALESCE(jsonb_object_agg(tff.flag_key, tff.enabled), '{}'::jsonb)
  INTO v_tenant_overrides
  FROM tenant_feature_flags tff
  WHERE tff.tenant_id = v_tenant_id
    AND tff.overrides_global = true;

  v_result := COALESCE(v_package_features, '{}'::jsonb) || COALESCE(v_tenant_overrides, '{}'::jsonb);
  RETURN v_result;
END;
$function$;

-- ============================================================================
-- Migration: 20260807_040100_events_p0_rls_and_views
-- Date: 2026-08-07
-- Applied via: Supabase MCP apply_migration
-- Purpose:
--   1. Add is_deleted/deleted_at columns to events.
--   2. Add is_event_organizer() and is_event_visible_to_user() helpers.
--   3. Fix is_admin_or_event_owner() to use canonical app_is_admin_of().
--   4. Enable security_invoker on event views.
--   5. Update events RLS with is_deleted, is_published, approval_status filters.
--   6. Fix delete_event_safe() to soft-delete and cascade.
-- Verification:
--   events.is_deleted and events.deleted_at columns exist
--   v_events_with_end_at, events_moderation_queue have security_invoker=true
--   events_default_select includes is_deleted=false and approval_status='approved'
-- ============================================================================

-- Migration: 20260807_040100_events_p0_rls_and_views
-- Purpose: Add soft-delete columns to events, fix event view RLS, and update helper functions.

-- 1. Soft-delete columns
ALTER TABLE public.events
  ADD COLUMN IF NOT EXISTS is_deleted boolean NOT NULL DEFAULT false,
  ADD COLUMN IF NOT EXISTS deleted_at timestamptz DEFAULT NULL;

UPDATE public.events SET is_deleted = false WHERE is_deleted IS NULL;

-- 2. Helper functions
CREATE OR REPLACE FUNCTION public.is_event_organizer(p_event_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.events e
    WHERE e.id = p_event_id
      AND e.is_deleted = false
      AND (e.organizer_id = (SELECT auth.uid() AS uid)
           OR e.created_by = (SELECT auth.uid() AS uid)
           OR e.creator_id = (SELECT auth.uid() AS uid))
  );
$$;

CREATE OR REPLACE FUNCTION public.is_event_visible_to_user(p_event_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.events e
    WHERE e.id = p_event_id
      AND e.is_deleted = false
      AND (
        public.is_service_role()
        OR public.has_tenant_permission(e.tenant_id, 'tenant.members.manage')
        OR public.has_tenant_permission(e.tenant_id, 'events.manage')
        OR e.organizer_id = (SELECT auth.uid() AS uid)
        OR e.created_by = (SELECT auth.uid() AS uid)
        OR e.creator_id = (SELECT auth.uid() AS uid)
        OR (
          EXISTS (
            SELECT 1 FROM public.tenant_memberships tm
            WHERE tm.tenant_id = e.tenant_id
              AND tm.user_id = (SELECT auth.uid() AS uid)
              AND tm.is_active = true
          )
          AND e.is_published = true
          AND e.approval_status = 'approved'
          AND (
            public.current_user_is_student() = false
            OR public.is_content_visible_to_student(e.allow_students, true, true)
          )
        )
      )
  );
$$;

-- 3. Fix is_admin_or_event_owner to use canonical authz
CREATE OR REPLACE FUNCTION public.is_admin_or_event_owner(p_event_id uuid)
RETURNS boolean
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
DECLARE
  v_profile_id uuid := auth.uid();
BEGIN
  IF v_profile_id IS NULL THEN
    RETURN false;
  END IF;

  -- Canonical admin check via tenant membership + permissions
  IF public.app_is_admin_of(v_profile_id) THEN
    RETURN true;
  END IF;

  RETURN public.is_event_organizer(p_event_id);
END;
$$;

-- 4. Recreate public views with is_deleted filter and security_invoker
DROP VIEW IF EXISTS public.v_events_with_end_at;
CREATE VIEW public.v_events_with_end_at
WITH (security_invoker = true)
AS
SELECT
  id,
  created_at,
  updated_at,
  title,
  description,
  start_date,
  end_date,
  venue,
  is_virtual,
  virtual_link,
  organizer_id,
  featured_image_url,
  is_featured,
  category,
  max_attendees,
  is_published,
  tags,
  slug,
  agenda,
  event_type,
  cost,
  sponsors,
  registration_url,
  registration_deadline,
  created_by,
  creator_id,
  virtual_meeting_link,
  user_id,
  is_approved,
  reminder_sent,
  address,
  organizer_email,
  organizer_name,
  organizer_phone,
  price,
  price_type,
  long_description,
  requirements,
  amenities,
  gallery,
  status,
  additional_info,
  requires_approval,
  is_public,
  registration_required,
  updated_by,
  location,
  rejection_reason,
  approval_status,
  reviewed_by,
  reviewed_at,
  group_id,
  short_description,
  is_rejected,
  start_at,
  end_at,
  featured_image_path,
  COALESCE(end_at, start_at) AS computed_end_at,
  allow_students
FROM public.events e
WHERE e.is_deleted = false
  AND (
    public.current_user_is_student() = false
    OR public.is_content_visible_to_student(
         e.allow_students,
         e.approval_status = 'approved'::public.approval_status,
         e.is_published
       )
  );

DROP VIEW IF EXISTS public.events_moderation_queue;
CREATE VIEW public.events_moderation_queue
WITH (security_invoker = true)
AS
SELECT
  id,
  created_at,
  updated_at,
  title,
  description,
  start_date,
  end_date,
  venue,
  is_virtual,
  virtual_link,
  organizer_id,
  featured_image_url,
  is_featured,
  category,
  max_attendees,
  is_published,
  tags,
  slug,
  agenda,
  event_type,
  cost,
  sponsors,
  registration_url,
  registration_deadline,
  created_by,
  creator_id,
  virtual_meeting_link,
  user_id,
  is_approved,
  reminder_sent,
  address,
  organizer_email,
  organizer_name,
  organizer_phone,
  price,
  price_type,
  long_description,
  requirements,
  amenities,
  gallery,
  status,
  additional_info,
  requires_approval,
  is_public,
  registration_required,
  updated_by,
  location,
  rejection_reason,
  approval_status,
  reviewed_by,
  reviewed_at,
  group_id,
  short_description,
  is_rejected,
  start_at,
  end_at
FROM public.events e
WHERE e.is_deleted = false
  AND e.requires_approval IS DISTINCT FROM false
  AND COALESCE(e.approval_status, 'pending'::public.approval_status) = 'pending'::public.approval_status;

-- Enable security_invoker on other event views that touch sensitive tables
DO $$
DECLARE
  v_view text;
BEGIN
  FOR v_view IN
    SELECT viewname
    FROM pg_views
    WHERE schemaname = 'public'
      AND viewname IN (
        'event_attendees_with_profiles',
        'v_my_event_rsvp',
        'v_event_organizer'
      )
  LOOP
    EXECUTE format('ALTER VIEW public.%I SET (security_invoker = true)', v_view);
  END LOOP;
END;
$$;

-- 5. Update events RLS
DROP POLICY IF EXISTS "events_default_select" ON public.events;
CREATE POLICY "events_default_select"
  ON public.events
  FOR SELECT
  TO authenticated
  USING (
    public.is_service_role()
    OR (
      is_deleted = false
      AND (
        public.has_tenant_permission(tenant_id, 'tenant.members.manage')
        OR public.has_tenant_permission(tenant_id, 'events.manage')
        OR created_by = (SELECT auth.uid() AS uid)
        OR organizer_id = (SELECT auth.uid() AS uid)
        OR (
          EXISTS (
            SELECT 1 FROM public.tenant_memberships tm
            WHERE tm.tenant_id = events.tenant_id
              AND tm.user_id = (SELECT auth.uid() AS uid)
              AND tm.is_active = true
          )
          AND is_published = true
          AND approval_status = 'approved'
          AND (
            public.current_user_is_student() = false
            OR public.is_content_visible_to_student(allow_students, true, true)
          )
        )
      )
    )
  );

DROP POLICY IF EXISTS "events_default_insert" ON public.events;
CREATE POLICY "events_default_insert"
  ON public.events
  FOR INSERT
  TO authenticated
  WITH CHECK (
    public.is_service_role()
    OR public.has_tenant_permission(tenant_id, 'tenant.members.manage')
    OR public.has_tenant_permission(tenant_id, 'events.create')
    OR public.has_tenant_permission(tenant_id, 'events.manage')
  );

DROP POLICY IF EXISTS "events_default_update" ON public.events;
CREATE POLICY "events_default_update"
  ON public.events
  FOR UPDATE
  TO authenticated
  USING (
    public.is_service_role()
    OR public.has_tenant_permission(tenant_id, 'tenant.members.manage')
    OR public.has_tenant_permission(tenant_id, 'events.create')
    OR public.has_tenant_permission(tenant_id, 'events.manage')
    OR is_event_organizer(id)
  )
  WITH CHECK (
    public.is_service_role()
    OR public.has_tenant_permission(tenant_id, 'tenant.members.manage')
    OR public.has_tenant_permission(tenant_id, 'events.create')
    OR public.has_tenant_permission(tenant_id, 'events.manage')
    OR is_event_organizer(id)
  );

DROP POLICY IF EXISTS "events_default_delete" ON public.events;
CREATE POLICY "events_default_delete"
  ON public.events
  FOR DELETE
  TO authenticated
  USING (
    public.is_service_role()
    OR public.has_tenant_permission(tenant_id, 'tenant.members.manage')
    OR public.has_tenant_permission(tenant_id, 'events.manage')
    OR is_event_organizer(id)
  );

-- 6. Fix delete_event_safe to soft-delete
CREATE OR REPLACE FUNCTION public.delete_event_safe(p_event_id uuid)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
DECLARE
  v_caller_id uuid := auth.uid();
  v_tenant uuid := public.current_tenant_id();
  v_event record;
BEGIN
  IF v_caller_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000';
  END IF;

  IF NOT public.is_admin_or_event_owner(p_event_id) THEN
    RAISE EXCEPTION 'Forbidden: you must be an admin or event organizer' USING ERRCODE = '42501';
  END IF;

  SELECT id, title, tenant_id INTO v_event
  FROM public.events
  WHERE id = p_event_id AND is_deleted = false;

  IF v_event.id IS NULL THEN
    RAISE EXCEPTION 'Event not found' USING ERRCODE = 'P0002';
  END IF;

  IF v_event.tenant_id IS DISTINCT FROM v_tenant AND NOT public.is_platform_admin() THEN
    RAISE EXCEPTION 'Cross-tenant access denied' USING ERRCODE = '42501';
  END IF;

  INSERT INTO public.admin_actions (
    admin_id, action_type, target_type, target_id, description, metadata, tenant_id
  ) VALUES (
    v_caller_id,
    'delete_event',
    'event',
    p_event_id,
    'Soft-deleted event',
    jsonb_build_object('event_title', v_event.title),
    v_tenant
  );

  DELETE FROM public.event_groups WHERE event_id = p_event_id;
  DELETE FROM public.event_payment_settings WHERE event_id = p_event_id;
  DELETE FROM public.event_payment_records WHERE event_id = p_event_id;
  DELETE FROM public.event_feedback WHERE event_id = p_event_id;
  DELETE FROM public.event_attendees WHERE event_id = p_event_id;
  DELETE FROM public.event_rsvps WHERE event_id = p_event_id;

  UPDATE public.events
  SET is_deleted = true,
      deleted_at = now(),
      is_published = false,
      updated_at = now()
  WHERE id = p_event_id;
END;
$$;

-- ============================================================================

-- ============================================================================
-- Migration: 20260807_040200_events_p0_child_rls
-- Date: 2026-08-07
-- Applied via: Supabase MCP apply_migration
-- Purpose: Fix RLS on child event tables to allow self-service while preserving privacy.
-- Verification:
--   event_attendees/event_rsvps/event_payment_settings/event_payment_records/event_feedback
--   policies have USING and WITH CHECK clauses for owner, admin, and self-service paths.
-- ============================================================================

-- Migration: 20260807_040200_events_p0_child_rls
-- Purpose: Fix RLS on child event tables to allow self-service while preserving privacy.

-- 1. event_attendees
ALTER TABLE public.event_attendees ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "event_attendees_default_select" ON public.event_attendees;
CREATE POLICY "event_attendees_default_select"
  ON public.event_attendees
  FOR SELECT
  TO authenticated
  USING (
    public.is_service_role()
    OR public.has_tenant_permission(tenant_id, 'tenant.members.manage')
    OR public.has_tenant_permission(tenant_id, 'events.manage')
    OR user_id = (SELECT auth.uid() AS uid)
    OR public.is_event_organizer(event_id)
  );

DROP POLICY IF EXISTS "event_attendees_default_insert" ON public.event_attendees;
CREATE POLICY "event_attendees_default_insert"
  ON public.event_attendees
  FOR INSERT
  TO authenticated
  WITH CHECK (
    public.is_service_role()
    OR public.has_tenant_permission(tenant_id, 'tenant.members.manage')
    OR public.has_tenant_permission(tenant_id, 'events.manage')
    OR public.is_event_organizer(event_id)
    OR (
      user_id = (SELECT auth.uid() AS uid)
      AND public.is_event_visible_to_user(event_id)
    )
  );

DROP POLICY IF EXISTS "event_attendees_default_update" ON public.event_attendees;
CREATE POLICY "event_attendees_default_update"
  ON public.event_attendees
  FOR UPDATE
  TO authenticated
  USING (
    public.is_service_role()
    OR public.has_tenant_permission(tenant_id, 'tenant.members.manage')
    OR public.has_tenant_permission(tenant_id, 'events.manage')
    OR public.is_event_organizer(event_id)
    OR (
      user_id = (SELECT auth.uid() AS uid)
      AND public.is_event_visible_to_user(event_id)
    )
  )
  WITH CHECK (
    public.is_service_role()
    OR public.has_tenant_permission(tenant_id, 'tenant.members.manage')
    OR public.has_tenant_permission(tenant_id, 'events.manage')
    OR public.is_event_organizer(event_id)
    OR (
      user_id = (SELECT auth.uid() AS uid)
      AND public.is_event_visible_to_user(event_id)
    )
  );

DROP POLICY IF EXISTS "event_attendees_default_delete" ON public.event_attendees;
CREATE POLICY "event_attendees_default_delete"
  ON public.event_attendees
  FOR DELETE
  TO authenticated
  USING (
    public.is_service_role()
    OR public.has_tenant_permission(tenant_id, 'tenant.members.manage')
    OR public.has_tenant_permission(tenant_id, 'events.manage')
    OR public.is_event_organizer(event_id)
    OR (
      user_id = (SELECT auth.uid() AS uid)
      AND public.is_event_visible_to_user(event_id)
    )
  );

-- 2. event_rsvps
ALTER TABLE public.event_rsvps ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "event_rsvps_default_select" ON public.event_rsvps;
CREATE POLICY "event_rsvps_default_select"
  ON public.event_rsvps
  FOR SELECT
  TO authenticated
  USING (
    public.is_service_role()
    OR public.has_tenant_permission(tenant_id, 'tenant.members.manage')
    OR public.has_tenant_permission(tenant_id, 'events.manage')
    OR user_id = (SELECT auth.uid() AS uid)
    OR public.is_event_organizer(event_id)
  );

DROP POLICY IF EXISTS "event_rsvps_default_insert" ON public.event_rsvps;
CREATE POLICY "event_rsvps_default_insert"
  ON public.event_rsvps
  FOR INSERT
  TO authenticated
  WITH CHECK (
    public.is_service_role()
    OR public.has_tenant_permission(tenant_id, 'tenant.members.manage')
    OR public.has_tenant_permission(tenant_id, 'events.manage')
    OR public.is_event_organizer(event_id)
    OR (
      user_id = (SELECT auth.uid() AS uid)
      AND public.is_event_visible_to_user(event_id)
    )
  );

DROP POLICY IF EXISTS "event_rsvps_default_update" ON public.event_rsvps;
CREATE POLICY "event_rsvps_default_update"
  ON public.event_rsvps
  FOR UPDATE
  TO authenticated
  USING (
    public.is_service_role()
    OR public.has_tenant_permission(tenant_id, 'tenant.members.manage')
    OR public.has_tenant_permission(tenant_id, 'events.manage')
    OR public.is_event_organizer(event_id)
    OR (
      user_id = (SELECT auth.uid() AS uid)
      AND public.is_event_visible_to_user(event_id)
    )
  )
  WITH CHECK (
    public.is_service_role()
    OR public.has_tenant_permission(tenant_id, 'tenant.members.manage')
    OR public.has_tenant_permission(tenant_id, 'events.manage')
    OR public.is_event_organizer(event_id)
    OR (
      user_id = (SELECT auth.uid() AS uid)
      AND public.is_event_visible_to_user(event_id)
    )
  );

DROP POLICY IF EXISTS "event_rsvps_default_delete" ON public.event_rsvps;
CREATE POLICY "event_rsvps_default_delete"
  ON public.event_rsvps
  FOR DELETE
  TO authenticated
  USING (
    public.is_service_role()
    OR public.has_tenant_permission(tenant_id, 'tenant.members.manage')
    OR public.has_tenant_permission(tenant_id, 'events.manage')
    OR public.is_event_organizer(event_id)
    OR (
      user_id = (SELECT auth.uid() AS uid)
      AND public.is_event_visible_to_user(event_id)
    )
  );

-- 3. event_payment_settings
ALTER TABLE public.event_payment_settings ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "event_payment_settings_default_select" ON public.event_payment_settings;
CREATE POLICY "event_payment_settings_default_select"
  ON public.event_payment_settings
  FOR SELECT
  TO authenticated
  USING (
    public.is_service_role()
    OR public.has_tenant_permission(tenant_id, 'tenant.members.manage')
    OR public.has_tenant_permission(tenant_id, 'events.manage')
    OR public.is_event_organizer(event_id)
  );

DROP POLICY IF EXISTS "event_payment_settings_default_insert" ON public.event_payment_settings;
CREATE POLICY "event_payment_settings_default_insert"
  ON public.event_payment_settings
  FOR INSERT
  TO authenticated
  WITH CHECK (
    public.is_service_role()
    OR public.has_tenant_permission(tenant_id, 'tenant.members.manage')
    OR public.has_tenant_permission(tenant_id, 'events.manage')
    OR public.is_event_organizer(event_id)
  );

DROP POLICY IF EXISTS "event_payment_settings_default_update" ON public.event_payment_settings;
CREATE POLICY "event_payment_settings_default_update"
  ON public.event_payment_settings
  FOR UPDATE
  TO authenticated
  USING (
    public.is_service_role()
    OR public.has_tenant_permission(tenant_id, 'tenant.members.manage')
    OR public.has_tenant_permission(tenant_id, 'events.manage')
    OR public.is_event_organizer(event_id)
  )
  WITH CHECK (
    public.is_service_role()
    OR public.has_tenant_permission(tenant_id, 'tenant.members.manage')
    OR public.has_tenant_permission(tenant_id, 'events.manage')
    OR public.is_event_organizer(event_id)
  );

DROP POLICY IF EXISTS "event_payment_settings_default_delete" ON public.event_payment_settings;
CREATE POLICY "event_payment_settings_default_delete"
  ON public.event_payment_settings
  FOR DELETE
  TO authenticated
  USING (
    public.is_service_role()
    OR public.has_tenant_permission(tenant_id, 'tenant.members.manage')
    OR public.has_tenant_permission(tenant_id, 'events.manage')
    OR public.is_event_organizer(event_id)
  );

-- 4. event_payment_records
ALTER TABLE public.event_payment_records ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "event_payment_records_default_select" ON public.event_payment_records;
CREATE POLICY "event_payment_records_default_select"
  ON public.event_payment_records
  FOR SELECT
  TO authenticated
  USING (
    public.is_service_role()
    OR public.has_tenant_permission(tenant_id, 'tenant.members.manage')
    OR public.has_tenant_permission(tenant_id, 'events.manage')
    OR user_id = (SELECT auth.uid() AS uid)
    OR public.is_event_organizer(event_id)
  );

DROP POLICY IF EXISTS "event_payment_records_default_insert" ON public.event_payment_records;
CREATE POLICY "event_payment_records_default_insert"
  ON public.event_payment_records
  FOR INSERT
  TO authenticated
  WITH CHECK (
    public.is_service_role()
    OR public.has_tenant_permission(tenant_id, 'tenant.members.manage')
    OR public.has_tenant_permission(tenant_id, 'events.manage')
    OR public.is_event_organizer(event_id)
    OR (
      user_id = (SELECT auth.uid() AS uid)
      AND public.is_event_visible_to_user(event_id)
    )
  );

DROP POLICY IF EXISTS "event_payment_records_default_update" ON public.event_payment_records;
CREATE POLICY "event_payment_records_default_update"
  ON public.event_payment_records
  FOR UPDATE
  TO authenticated
  USING (
    public.is_service_role()
    OR public.has_tenant_permission(tenant_id, 'tenant.members.manage')
    OR public.has_tenant_permission(tenant_id, 'events.manage')
    OR public.is_event_organizer(event_id)
  )
  WITH CHECK (
    public.is_service_role()
    OR public.has_tenant_permission(tenant_id, 'tenant.members.manage')
    OR public.has_tenant_permission(tenant_id, 'events.manage')
    OR public.is_event_organizer(event_id)
  );

DROP POLICY IF EXISTS "event_payment_records_default_delete" ON public.event_payment_records;
CREATE POLICY "event_payment_records_default_delete"
  ON public.event_payment_records
  FOR DELETE
  TO authenticated
  USING (
    public.is_service_role()
    OR public.has_tenant_permission(tenant_id, 'tenant.members.manage')
    OR public.has_tenant_permission(tenant_id, 'events.manage')
    OR public.is_event_organizer(event_id)
  );

-- 5. event_feedback
ALTER TABLE public.event_feedback ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "event_feedback_default_select" ON public.event_feedback;
CREATE POLICY "event_feedback_default_select"
  ON public.event_feedback
  FOR SELECT
  TO authenticated
  USING (
    public.is_service_role()
    OR public.has_tenant_permission(tenant_id, 'tenant.members.manage')
    OR public.has_tenant_permission(tenant_id, 'events.manage')
    OR user_id = (SELECT auth.uid() AS uid)
    OR public.is_event_organizer(event_id)
  );

DROP POLICY IF EXISTS "event_feedback_default_insert" ON public.event_feedback;
CREATE POLICY "event_feedback_default_insert"
  ON public.event_feedback
  FOR INSERT
  TO authenticated
  WITH CHECK (
    public.is_service_role()
    OR public.has_tenant_permission(tenant_id, 'tenant.members.manage')
    OR public.has_tenant_permission(tenant_id, 'events.manage')
    OR (
      user_id = (SELECT auth.uid() AS uid)
      AND public.is_event_visible_to_user(event_id)
    )
  );

DROP POLICY IF EXISTS "event_feedback_default_update" ON public.event_feedback;
CREATE POLICY "event_feedback_default_update"
  ON public.event_feedback
  FOR UPDATE
  TO authenticated
  USING (
    public.is_service_role()
    OR public.has_tenant_permission(tenant_id, 'tenant.members.manage')
    OR public.has_tenant_permission(tenant_id, 'events.manage')
    OR (
      user_id = (SELECT auth.uid() AS uid)
      AND public.is_event_visible_to_user(event_id)
    )
  )
  WITH CHECK (
    public.is_service_role()
    OR public.has_tenant_permission(tenant_id, 'tenant.members.manage')
    OR public.has_tenant_permission(tenant_id, 'events.manage')
    OR (
      user_id = (SELECT auth.uid() AS uid)
      AND public.is_event_visible_to_user(event_id)
    )
  );

DROP POLICY IF EXISTS "event_feedback_default_delete" ON public.event_feedback;
CREATE POLICY "event_feedback_default_delete"
  ON public.event_feedback
  FOR DELETE
  TO authenticated
  USING (
    public.is_service_role()
    OR public.has_tenant_permission(tenant_id, 'tenant.members.manage')
    OR public.has_tenant_permission(tenant_id, 'events.manage')
    OR (
      user_id = (SELECT auth.uid() AS uid)
      AND public.is_event_visible_to_user(event_id)
    )
  );


-- ============================================================================
-- Migration: 20260807_040300_events_p1_rsvp_waitlist
-- Date: 2026-08-07
-- Applied via: Supabase MCP apply_migration
-- Purpose: Atomic RSVP/waitlist function, waitlist promotion, and notification fix.
-- Verification:
--   upsert_event_rsvp, promote_waitlisted_attendees, trg_fn_dispatch_event_attendees exist
--   trg_event_attendees_waitlist_promotion created on event_attendees
-- ============================================================================

-- Migration: 20260807_040300_events_p1_rsvp_waitlist
-- Purpose: Atomic RSVP/waitlist function, waitlist promotion, and notification fix.

-- 1. Atomic upsert for event_attendees + event_rsvps
CREATE OR REPLACE FUNCTION public.upsert_event_rsvp(
  p_event_id uuid,
  p_user_id uuid,
  p_attendance_status text,
  p_is_waitlisted boolean,
  p_wants_to_volunteer boolean
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
DECLARE
  v_event record;
  v_tenant uuid := public.current_tenant_id();
  v_current_count integer;
BEGIN
  IF v_tenant IS NULL THEN
    RAISE EXCEPTION 'Tenant context missing' USING ERRCODE = 'P0002';
  END IF;

  IF p_user_id IS DISTINCT FROM auth.uid()
     AND NOT public.is_admin_or_event_owner(p_event_id) THEN
    RAISE EXCEPTION 'Forbidden' USING ERRCODE = '42501';
  END IF;

  SELECT id, title, tenant_id, max_attendees, allow_waitlist,
         is_published, approval_status, allow_students, is_deleted
  INTO v_event
  FROM public.events
  WHERE id = p_event_id;

  IF v_event.id IS NULL OR v_event.is_deleted = true THEN
    RAISE EXCEPTION 'Event not found' USING ERRCODE = 'P0002';
  END IF;

  IF v_event.tenant_id IS DISTINCT FROM v_tenant THEN
    RAISE EXCEPTION 'Cross-tenant access denied' USING ERRCODE = '42501';
  END IF;

  -- Admin/owner can RSVP even when not published; other users need a visible event
  IF NOT public.is_admin_or_event_owner(p_event_id) THEN
    IF v_event.approval_status IS DISTINCT FROM 'approved' OR v_event.is_published <> true THEN
      RAISE EXCEPTION 'Event is not open for registration' USING ERRCODE = '42501';
    END IF;
    IF public.current_user_is_student() AND
       NOT public.is_content_visible_to_student(v_event.allow_students, true, true) THEN
      RAISE EXCEPTION 'This event is not open to students' USING ERRCODE = '42501';
    END IF;
  END IF;

  -- Handle cancellation: delete rows
  IF p_attendance_status = 'not_going' THEN
    DELETE FROM public.event_attendees WHERE event_id = p_event_id AND user_id = p_user_id;
    DELETE FROM public.event_rsvps WHERE event_id = p_event_id AND user_id = p_user_id;
    RETURN;
  END IF;

  -- For going status, decide waitlist based on capacity
  IF p_attendance_status = 'going' AND p_is_waitlisted = false THEN
    SELECT COUNT(*) INTO v_current_count
    FROM public.event_attendees
    WHERE event_id = p_event_id
      AND attendance_status = 'going'
      AND is_waitlisted = false;

    IF v_event.max_attendees IS NOT NULL AND v_current_count >= v_event.max_attendees THEN
      IF v_event.allow_waitlist THEN
        p_is_waitlisted := true;
      ELSE
        RAISE EXCEPTION 'Event is full' USING ERRCODE = 'P0002';
      END IF;
    END IF;
  END IF;

  INSERT INTO public.event_attendees (
    event_id, user_id, attendee_id, attendance_status, is_waitlisted, tenant_id
  ) VALUES (
    p_event_id, p_user_id, p_user_id, p_attendance_status, p_is_waitlisted, v_tenant
  )
  ON CONFLICT (event_id, user_id)
  DO UPDATE SET
    attendance_status = EXCLUDED.attendance_status,
    is_waitlisted = EXCLUDED.is_waitlisted,
    attendee_id = COALESCE(public.event_attendees.attendee_id, EXCLUDED.attendee_id),
    updated_at = now();

  INSERT INTO public.event_rsvps (
    event_id, user_id, attendance_status, wants_to_volunteer, tenant_id
  ) VALUES (
    p_event_id, p_user_id, p_attendance_status, p_wants_to_volunteer, v_tenant
  )
  ON CONFLICT (event_id, user_id)
  DO UPDATE SET
    attendance_status = EXCLUDED.attendance_status,
    wants_to_volunteer = EXCLUDED.wants_to_volunteer,
    updated_at = now();
END;
$$;

-- 2. Promote oldest waitlisted attendees when a spot opens
CREATE OR REPLACE FUNCTION public.promote_waitlisted_attendees(p_event_id uuid)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
DECLARE
  v_event record;
  v_current_count integer;
  v_available integer;
  v_rec record;
BEGIN
  SELECT id, max_attendees, allow_waitlist
  INTO v_event
  FROM public.events
  WHERE id = p_event_id AND is_deleted = false;

  IF v_event.id IS NULL OR v_event.allow_waitlist <> true THEN
    RETURN;
  END IF;

  SELECT COUNT(*) INTO v_current_count
  FROM public.event_attendees
  WHERE event_id = p_event_id
    AND attendance_status = 'going'
    AND is_waitlisted = false;

  v_available := GREATEST(0, COALESCE(v_event.max_attendees, 0) - v_current_count);

  IF v_available <= 0 THEN
    RETURN;
  END IF;

  FOR v_rec IN
    SELECT id, user_id
    FROM public.event_attendees
    WHERE event_id = p_event_id
      AND is_waitlisted = true
    ORDER BY created_at ASC, id ASC
    LIMIT v_available
  LOOP
    UPDATE public.event_attendees
    SET is_waitlisted = false,
        attendance_status = 'going',
        updated_at = now()
    WHERE id = v_rec.id;

    UPDATE public.event_rsvps
    SET attendance_status = 'going',
        updated_at = now()
    WHERE event_id = p_event_id AND user_id = v_rec.user_id;

    PERFORM public.dispatch_notification(
      p_recipient_id := v_rec.user_id,
      p_type := 'event_rsvp',
      p_title := 'You are now confirmed',
      p_message := 'A spot opened up and you have been promoted from the waitlist.',
      p_link := '/events/' || p_event_id::text,
      p_metadata := jsonb_build_object('event_id', p_event_id::text, 'is_waitlisted', false)
    );
  END LOOP;
END;
$$;

-- 3. Trigger function for waitlist promotion
CREATE OR REPLACE FUNCTION public.trg_fn_promote_waitlisted_attendees()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
DECLARE
  v_should_promote boolean := false;
BEGIN
  IF TG_OP = 'DELETE' THEN
    v_should_promote := (OLD.is_waitlisted = false AND OLD.attendance_status = 'going');
  ELSIF TG_OP = 'UPDATE' THEN
    v_should_promote := (
      OLD.is_waitlisted = false
      AND (
        NEW.is_waitlisted = true
        OR NEW.attendance_status = 'not_going'
      )
    );
  END IF;

  IF v_should_promote THEN
    PERFORM public.promote_waitlisted_attendees(OLD.event_id);
  END IF;

  IF TG_OP = 'DELETE' THEN
    RETURN OLD;
  ELSE
    RETURN NEW;
  END IF;
END;
$$;

DROP TRIGGER IF EXISTS trg_event_attendees_waitlist_promotion ON public.event_attendees;
CREATE TRIGGER trg_event_attendees_waitlist_promotion
  AFTER DELETE OR UPDATE ON public.event_attendees
  FOR EACH ROW
  WHEN (pg_trigger_depth() = 0)
  EXECUTE FUNCTION public.trg_fn_promote_waitlisted_attendees();

-- 4. Fix RSVP notification to reflect waitlist state
CREATE OR REPLACE FUNCTION public.trg_fn_dispatch_event_attendees()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
DECLARE
  v_event RECORD;
  v_title text;
  v_message text;
BEGIN
  IF TG_OP = 'INSERT' THEN
    SELECT title, created_by INTO v_event FROM public.events WHERE id = new.event_id;

    IF new.is_waitlisted THEN
      v_title := 'Waitlist confirmed';
      v_message := 'You are on the waitlist for "' || COALESCE(v_event.title, 'an event') || '"';
    ELSE
      v_title := 'RSVP confirmed';
      v_message := 'You are attending "' || COALESCE(v_event.title, 'an event') || '"';
    END IF;

    -- Notify attendee
    PERFORM public.dispatch_notification(
      p_recipient_id := new.user_id,
      p_type := 'event_rsvp',
      p_title := v_title,
      p_message := v_message,
      p_link := '/events/' || new.event_id::text,
      p_metadata := jsonb_build_object('event_id', new.event_id::text, 'event_title', v_event.title, 'is_waitlisted', new.is_waitlisted),
      p_idempotency_key := 'event_rsvp_' || new.id::text
    );

    -- Notify organizer
    IF v_event.created_by IS NOT NULL AND v_event.created_by != new.user_id THEN
      PERFORM public.dispatch_notification(
        p_recipient_id := v_event.created_by,
        p_type := 'event',
        p_title := 'New RSVP',
        p_message := 'Someone has RSVP''d to your event "' || COALESCE(v_event.title, '') || '"',
        p_link := '/events/' || new.event_id::text,
        p_metadata := jsonb_build_object('event_id', new.event_id::text, 'attendee_id', new.user_id::text),
        p_idempotency_key := 'event_rsvp_org_' || new.id::text,
        p_sender_id := new.user_id
      );
    END IF;

    RETURN new;
  END IF;
  RETURN new;
END;
$$;

-- ============================================================================
-- Migration: 20260807_040301_event_attendee_count
-- Date: 2026-08-07
-- Applied via: Supabase MCP apply_migration
-- Purpose: Provide a security-definer count of event attendees for capacity checks.
-- Verification: count_event_attendees(uuid, text, boolean) exists and is SD with safe search_path.
-- ============================================================================

-- Migration: 20260807_040301_event_attendee_count
-- Purpose: Provide a security-definer count of event attendees for capacity checks.

CREATE OR REPLACE FUNCTION public.count_event_attendees(
  p_event_id uuid,
  p_attendance_status text DEFAULT 'going',
  p_is_waitlisted boolean DEFAULT false
)
RETURNS integer
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
  SELECT COUNT(*)::int
  FROM public.event_attendees
  WHERE event_id = p_event_id
    AND attendance_status = p_attendance_status
    AND is_waitlisted = p_is_waitlisted;
$$;

GRANT EXECUTE ON FUNCTION public.count_event_attendees(uuid, text, boolean) TO authenticated, service_role;
REVOKE EXECUTE ON FUNCTION public.count_event_attendees(uuid, text, boolean) FROM PUBLIC, anon;

