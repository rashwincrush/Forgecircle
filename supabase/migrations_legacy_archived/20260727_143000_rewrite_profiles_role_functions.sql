-- Migration: rewrite_profiles_role_functions
-- Date: 2026-07-27
-- Purpose: Remove legacy profiles.role auth checks from forgecircle_ssot functions
--   that still reference the old auth model. Replaced with canonical helpers:
--   - is_admin_like()
--   - is_platform_admin()
--   - is_service_role()
--   - has_tenant_permission_for_user(..., 'jobs.post')

DO $$
DECLARE
  rec record;
  v_def text;
  v_condition text;
BEGIN
  FOR rec IN
    SELECT p.oid AS fn_oid, p.proname AS fn_name
    FROM pg_proc p
    JOIN pg_namespace n ON p.pronamespace = n.oid
    WHERE n.nspname = 'forgecircle_ssot'
      AND p.proname IN (
        'get_active_smtp_settings',
        'get_event_analytics',
        'get_group_analytics',
        'get_job_analytics',
        'get_mentorship_analytics',
        'test_email_configuration',
        'upsert_smtp_settings'
      )
  LOOP
    v_condition := CASE rec.fn_name
      WHEN 'get_active_smtp_settings' THEN 'NOT forgecircle_ssot.is_platform_admin()'
      WHEN 'get_event_analytics' THEN 'NOT forgecircle_ssot.is_admin_like()'
      WHEN 'get_group_analytics' THEN 'NOT forgecircle_ssot.is_admin_like()'
      WHEN 'get_job_analytics' THEN 'NOT (forgecircle_ssot.is_admin_like() OR forgecircle_ssot.has_tenant_permission_for_user(auth.uid(), forgecircle_ssot.current_tenant_id(), ''jobs.post''))'
      WHEN 'get_mentorship_analytics' THEN 'NOT forgecircle_ssot.is_admin_like()'
      WHEN 'test_email_configuration' THEN 'NOT forgecircle_ssot.is_platform_admin()'
      WHEN 'upsert_smtp_settings' THEN 'NOT forgecircle_ssot.is_platform_admin()'
    END;

    v_def := pg_get_functiondef(rec.fn_oid);

    v_def := regexp_replace(
      v_def,
      'IF NOT EXISTS \(\s*SELECT 1 FROM profiles\s+WHERE profiles\.id = auth\.uid\(\)\s+AND profiles\.role IN \([^)]+\)\s*\) THEN',
      'IF ' || v_condition || ' THEN',
      'g'
    );

    EXECUTE v_def;
  END LOOP;
END $$;

-- Trigger function: enforce_job_admin_only_fields
CREATE OR REPLACE FUNCTION forgecircle_ssot.enforce_job_admin_only_fields()
RETURNS trigger
LANGUAGE plpgsql
SET search_path TO 'forgecircle_ssot', 'public', 'auth', 'extensions'
AS $function$
BEGIN
  -- Allow admin-like users and service role
  IF forgecircle_ssot.is_admin_like() OR forgecircle_ssot.is_service_role() THEN
    RETURN NEW;
  END IF;

  -- Approval-related fields must not be changed by non-admins
  IF NEW.is_approved IS DISTINCT FROM OLD.is_approved
     OR NEW.is_rejected IS DISTINCT FROM OLD.is_rejected
  THEN
     RAISE EXCEPTION 'modifying admin-only job approval fields requires admin privileges'
       USING ERRCODE = '42501';
  END IF;

  RETURN NEW;
END
$function$;
