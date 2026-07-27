-- Migration: function_rewrite_follow_up
-- Date: 2026-07-27
-- Purpose: Follow-up fixes to the profiles.role function rewrite:
--   1. Unqualify helper calls (is_admin_like, is_platform_admin, is_service_role,
--      has_tenant_permission_for_user, current_tenant_id) so they resolve through
--      search_path both before and after the schema cutover.
--   2. Fix get_active_smtp_settings column ambiguity (alias smtp_settings as s).
--   3. Fix stale column references discovered during testing:
--      - get_event_analytics: start_time -> start_at, attended -> attendance_status
--      - get_group_analytics: is_public = TRUE -> visibility = 'public'

-- 1. Unqualify helper calls in the 8 rewritten functions
DO $$
DECLARE
  rec record;
  v_def text;
BEGIN
  FOR rec IN
    SELECT p.oid AS fn_oid
    FROM pg_proc p
    JOIN pg_namespace n ON p.pronamespace = n.oid
    WHERE n.nspname = 'forgecircle_ssot'
      AND p.proname IN (
        'get_active_smtp_settings','get_event_analytics','get_group_analytics',
        'get_job_analytics','get_mentorship_analytics','test_email_configuration',
        'upsert_smtp_settings','enforce_job_admin_only_fields'
      )
  LOOP
    v_def := pg_get_functiondef(rec.fn_oid);
    v_def := regexp_replace(
      v_def,
      'forgecircle_ssot[.](is_admin_like|is_platform_admin|is_service_role|has_tenant_permission_for_user|current_tenant_id)[[:>:]]',
      '\1',
      'g'
    );
    v_def := regexp_replace(
      v_def,
      'public[.]current_tenant_id[(][)]',
      'current_tenant_id()',
      'g'
    );
    EXECUTE v_def;
  END LOOP;
END $$;

-- 2. Fix get_active_smtp_settings table alias ambiguity
CREATE OR REPLACE FUNCTION forgecircle_ssot.get_active_smtp_settings()
RETURNS TABLE(id uuid, provider_name text, smtp_host text, smtp_port integer, smtp_username text, from_email text, from_name text, reply_to_email text, daily_limit integer, rate_limit_per_second integer, is_active boolean)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'forgecircle_ssot', 'public', 'pg_temp'
AS $function$
BEGIN
  IF NOT is_platform_admin() THEN
    RAISE EXCEPTION 'Unauthorized: Admin access required';
  END IF;

  RETURN QUERY
  SELECT
    s.id,
    s.provider_name,
    s.smtp_host,
    s.smtp_port,
    s.smtp_username,
    s.from_email,
    s.from_name,
    s.reply_to_email,
    s.daily_limit,
    s.rate_limit_per_second,
    s.is_active
  FROM smtp_settings s
  WHERE s.is_active = TRUE
  LIMIT 1;
END;
$function$;

-- 3. Fix get_event_analytics and get_group_analytics stale column references
DO $$
DECLARE
  v_def text;
  v_oid oid;
BEGIN
  -- get_event_analytics
  SELECT p.oid INTO v_oid FROM pg_proc p JOIN pg_namespace n ON p.pronamespace = n.oid WHERE n.nspname = 'forgecircle_ssot' AND p.proname = 'get_event_analytics';
  v_def := pg_get_functiondef(v_oid);
  v_def := regexp_replace(v_def, 'start_time', 'start_at', 'g');
  v_def := regexp_replace(v_def, 'attended = TRUE', 'attendance_status = ''attended''', 'g');
  EXECUTE v_def;

  -- get_group_analytics
  SELECT p.oid INTO v_oid FROM pg_proc p JOIN pg_namespace n ON p.pronamespace = n.oid WHERE n.nspname = 'forgecircle_ssot' AND p.proname = 'get_group_analytics';
  v_def := pg_get_functiondef(v_oid);
  v_def := regexp_replace(v_def, 'is_public = TRUE', 'visibility = ''public''', 'g');
  EXECUTE v_def;
END $$;
