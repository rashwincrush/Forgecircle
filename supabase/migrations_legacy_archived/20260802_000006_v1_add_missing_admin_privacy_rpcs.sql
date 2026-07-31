-- ============================================================================
-- Migration: 20260802_000006_v1_add_missing_admin_privacy_rpcs.sql
-- Purpose:
--   Create 8 missing RPCs that the UI calls but don't exist in the DB.
--   These are admin/privacy/security RPCs identified in CIRCLE-1062 audit.
--
--   All RPCs are SECURITY DEFINER with safe search_path and permission checks.
--   All are ADDITIVE ONLY — no drops, no deletes, no alters.
--
-- RPCs created:
--   1. admin_delete_job(p_job_id uuid) — admin hard-delete a job
--   2. admin_update_mentor_status_bulk(p_user_ids uuid[], p_status text, p_reason text)
--   3. dm_export_user_data(p_user_id uuid) — admin export of user's DM data
--   4. request_my_data_export() — GDPR data export request
--   5. get_my_consent_preferences() — get current user's consent preferences
--   6. update_my_consent_preference(p_consent_type text, p_granted boolean)
--   7. get_org_branding() — get tenant branding from tenant_customizations
--   8. update_org_branding(p_org_branding jsonb) — update tenant branding
--
-- Author: Devin (Live Inspection Playbook, CIRCLE-1062)
-- ============================================================================

-- 1. admin_delete_job — admin hard-delete a job posting
CREATE OR REPLACE FUNCTION public.admin_delete_job(p_job_id uuid)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '42501';
  END IF;
  IF NOT app_is_admin_of(auth.uid()) AND NOT is_platform_admin() THEN
    RAISE EXCEPTION 'Admin access required to delete jobs' USING ERRCODE = '42501';
  END IF;
  -- Data exfiltration guard
  IF is_data_action_blocked() THEN
    RAISE EXCEPTION 'Data actions blocked for support agents' USING ERRCODE = '42501';
  END IF;
  DELETE FROM jobs WHERE id = p_job_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Job not found' USING ERRCODE = 'P0002';
  END IF;
END;
$$;
REVOKE EXECUTE ON FUNCTION public.admin_delete_job FROM anon, PUBLIC;
GRANT EXECUTE ON FUNCTION public.admin_delete_job TO authenticated;

-- 2. admin_update_mentor_status_bulk — bulk update mentor status
CREATE OR REPLACE FUNCTION public.admin_update_mentor_status_bulk(
  p_user_ids uuid[],
  p_status text,
  p_reason text DEFAULT NULL
)
RETURNS TABLE(user_id uuid, success boolean, error text)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
DECLARE
  v_uid uuid;
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '42501';
  END IF;
  IF NOT app_is_admin_of(auth.uid()) AND NOT is_platform_admin() THEN
    RAISE EXCEPTION 'Admin access required' USING ERRCODE = '42501';
  END IF;

  FOREACH v_uid IN ARRAY p_user_ids
  LOOP
    BEGIN
      PERFORM admin_update_mentor_status(v_uid, p_status, p_reason);
      user_id := v_uid; success := true; error := NULL;
      RETURN NEXT;
    EXCEPTION WHEN OTHERS THEN
      user_id := v_uid; success := false; error := SQLERRM;
      RETURN NEXT;
    END;
  END LOOP;
END;
$$;
REVOKE EXECUTE ON FUNCTION public.admin_update_mentor_status_bulk FROM anon, PUBLIC;
GRANT EXECUTE ON FUNCTION public.admin_update_mentor_status_bulk TO authenticated;

-- 3. dm_export_user_data — admin export of a specific user's DM data
CREATE OR REPLACE FUNCTION public.dm_export_user_data(p_user_id uuid)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
DECLARE
  v_threads jsonb;
  v_messages jsonb;
  v_reports_sent jsonb;
  v_reports_received jsonb;
BEGIN
  IF auth.uid() IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not authenticated');
  END IF;
  -- Only admin or the user themselves can export
  IF auth.uid() != p_user_id AND NOT app_is_admin_of(auth.uid()) AND NOT is_platform_admin() THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not authorized to export this user data');
  END IF;
  IF is_data_action_blocked() THEN
    RETURN jsonb_build_object('success', false, 'error', 'Data export blocked for support agents');
  END IF;

  SELECT COALESCE(jsonb_agg(row_to_json(t)), '[]'::jsonb) INTO v_threads
  FROM (SELECT * FROM dm_threads WHERE participant_1 = p_user_id OR participant_2 = p_user_id) t;

  SELECT COALESCE(jsonb_agg(row_to_json(m)), '[]'::jsonb) INTO v_messages
  FROM (SELECT * FROM messages WHERE sender_id = p_user_id OR recipient_id = p_user_id) m;

  SELECT COALESCE(jsonb_agg(row_to_json(r)), '[]'::jsonb) INTO v_reports_sent
  FROM (SELECT * FROM dm_reports WHERE reporter_id = p_user_id) r;

  SELECT COALESCE(jsonb_agg(row_to_json(r)), '[]'::jsonb) INTO v_reports_received
  FROM (SELECT * FROM dm_reports WHERE reported_user_id = p_user_id) r;

  RETURN jsonb_build_object(
    'success', true,
    'threads', v_threads,
    'messages', v_messages,
    'reports_sent', v_reports_sent,
    'reports_received', v_reports_received
  );
END;
$$;
REVOKE EXECUTE ON FUNCTION public.dm_export_user_data FROM anon, PUBLIC;
GRANT EXECUTE ON FUNCTION public.dm_export_user_data TO authenticated;

-- 4. request_my_data_export — GDPR data export request
CREATE OR REPLACE FUNCTION public.request_my_data_export()
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
DECLARE
  v_user_id uuid := auth.uid();
  v_export_id uuid;
  v_existing record;
BEGIN
  IF v_user_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not authenticated');
  END IF;

  -- Check for existing pending export (prevent spam)
  SELECT * INTO v_existing FROM user_data_exports
  WHERE user_id = v_user_id AND status IN ('pending', 'processing')
    AND (expires_at IS NULL OR expires_at > now())
  ORDER BY requested_at DESC LIMIT 1;

  IF v_existing.id IS NOT NULL THEN
    RETURN jsonb_build_object('success', true, 'export_id', v_existing.id, 'status', v_existing.status, 'message', 'Export already in progress');
  END IF;

  INSERT INTO user_data_exports (user_id, requested_at, status, export_status)
  VALUES (v_user_id, now(), 'pending', 'pending')
  RETURNING id INTO v_export_id;

  RETURN jsonb_build_object('success', true, 'export_id', v_export_id, 'status', 'pending');
END;
$$;
REVOKE EXECUTE ON FUNCTION public.request_my_data_export FROM anon, PUBLIC;
GRANT EXECUTE ON FUNCTION public.request_my_data_export TO authenticated;

-- 5. get_my_consent_preferences — get current user's consent preferences
CREATE OR REPLACE FUNCTION public.get_my_consent_preferences()
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
DECLARE
  v_user_id uuid := auth.uid();
  v_consents jsonb;
BEGIN
  IF v_user_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not authenticated');
  END IF;

  SELECT COALESCE(jsonb_agg(row_to_json(c)), '[]'::jsonb) INTO v_consents
  FROM (
    SELECT DISTINCT ON (consent_type) consent_type, granted, consent_version, updated_at
    FROM privacy_consents
    WHERE user_id = v_user_id
    ORDER BY consent_type, updated_at DESC
  ) c;

  RETURN jsonb_build_object('success', true, 'consents', v_consents);
END;
$$;
REVOKE EXECUTE ON FUNCTION public.get_my_consent_preferences FROM anon, PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_my_consent_preferences TO authenticated;

-- 6. update_my_consent_preference — update a specific consent preference
CREATE OR REPLACE FUNCTION public.update_my_consent_preference(
  p_consent_type text,
  p_granted boolean
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
DECLARE
  v_user_id uuid := auth.uid();
  v_tenant uuid;
  v_consent_id uuid;
BEGIN
  IF v_user_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not authenticated');
  END IF;

  SELECT current_tenant_id() INTO v_tenant;

  INSERT INTO privacy_consents (user_id, consent_type, granted, consent_version, source, tenant_id)
  VALUES (v_user_id, p_consent_type, p_granted, 'v1', 'user_settings', v_tenant)
  RETURNING id INTO v_consent_id;

  RETURN jsonb_build_object('success', true, 'consent_id', v_consent_id);
END;
$$;
REVOKE EXECUTE ON FUNCTION public.update_my_consent_preference FROM anon, PUBLIC;
GRANT EXECUTE ON FUNCTION public.update_my_consent_preference TO authenticated;

-- 7. get_org_branding — get tenant branding from tenant_customizations
CREATE OR REPLACE FUNCTION public.get_org_branding()
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
DECLARE
  v_tenant uuid;
  v_branding jsonb;
BEGIN
  IF auth.uid() IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not authenticated');
  END IF;

  SELECT current_tenant_id() INTO v_tenant;

  SELECT COALESCE(jsonb_agg(jsonb_build_object(key, value)), '{}'::jsonb) INTO v_branding
  FROM tenant_customizations
  WHERE tenant_id = v_tenant AND customization_type = 'branding' AND is_active = true;

  RETURN jsonb_build_object('success', true, 'branding', v_branding);
END;
$$;
REVOKE EXECUTE ON FUNCTION public.get_org_branding FROM anon, PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_org_branding TO authenticated;

-- 8. update_org_branding — update tenant branding in tenant_customizations
CREATE OR REPLACE FUNCTION public.update_org_branding(p_org_branding jsonb)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
DECLARE
  v_tenant uuid;
  v_key text;
  v_value jsonb;
BEGIN
  IF auth.uid() IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not authenticated');
  END IF;
  IF NOT app_is_admin_of(auth.uid()) AND NOT is_platform_admin() THEN
    RETURN jsonb_build_object('success', false, 'error', 'Admin access required');
  END IF;

  SELECT current_tenant_id() INTO v_tenant;

  -- Upsert each key in the branding object
  FOR v_key, v_value IN SELECT * FROM jsonb_each(p_org_branding)
  LOOP
    INSERT INTO tenant_customizations (tenant_id, customization_type, key, value, is_active)
    VALUES (v_tenant, 'branding', v_key, v_value, true)
    ON CONFLICT (tenant_id, customization_type, key)
    DO UPDATE SET value = EXCLUDED.value, is_active = true, updated_at = now();
  END LOOP;

  RETURN jsonb_build_object('success', true);
END;
$$;
REVOKE EXECUTE ON FUNCTION public.update_org_branding FROM anon, PUBLIC;
GRANT EXECUTE ON FUNCTION public.update_org_branding TO authenticated;
