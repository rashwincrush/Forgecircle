-- CIRCLE-30 Admin Console Backend & Permissions — Local Compatibility Patch
-- Minimal stubs for missing admin tables and RPCs so the admin console frontend
-- can load without 400/404 RPC errors. Applies to local dev DB only.

BEGIN;

-- Feature flag
INSERT INTO public.feature_flags (key, enabled, description)
VALUES ('admin_console_enabled', true, '')
ON CONFLICT (key) DO UPDATE SET enabled = true;

-- ============================================================================
-- 1. Missing admin tables (manifest-required + audit tables used by stubs)
-- ============================================================================
CREATE TABLE IF NOT EXISTS public.admin_actions (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    admin_id uuid,
    action_type text NOT NULL,
    target_type text NOT NULL,
    target_id uuid,
    description text,
    metadata jsonb DEFAULT '{}'::jsonb,
    created_at timestamp with time zone DEFAULT now(),
    tenant_id uuid DEFAULT '00000000-0000-0000-0000-000000000001'::uuid NOT NULL,
    scope_type text DEFAULT 'tenant'::text NOT NULL,
    PRIMARY KEY (id)
);

CREATE TABLE IF NOT EXISTS public.admin_analytics_audit_log (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    admin_id uuid NOT NULL,
    function_name text NOT NULL,
    parameters jsonb NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid DEFAULT '00000000-0000-0000-0000-000000000001'::uuid NOT NULL,
    scope_type text DEFAULT 'tenant'::text NOT NULL,
    PRIMARY KEY (id)
);

CREATE TABLE IF NOT EXISTS public.admin_deletion_audit_log (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    actor_id uuid NOT NULL,
    target_user_id uuid NOT NULL,
    deletion_type text NOT NULL,
    reason text,
    context jsonb,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid DEFAULT '00000000-0000-0000-0000-000000000001'::uuid NOT NULL,
    scope_type text DEFAULT 'tenant'::text NOT NULL,
    PRIMARY KEY (id),
    CONSTRAINT admin_deletion_audit_log_deletion_type_check CHECK (deletion_type = ANY(ARRAY['soft_delete','purge','auth_delete']))
);

CREATE TABLE IF NOT EXISTS public.admin_impersonation_sessions (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    admin_id uuid NOT NULL,
    target_user_id uuid NOT NULL,
    session_token text DEFAULT encode(extensions.gen_random_bytes(32), 'hex'),
    started_at timestamp with time zone DEFAULT now(),
    expires_at timestamp with time zone DEFAULT (now() + '02:00:00'::interval),
    ended_at timestamp with time zone,
    ip_address text,
    user_agent text,
    metadata jsonb DEFAULT '{}'::jsonb,
    tenant_id uuid DEFAULT '00000000-0000-0000-0000-000000000001'::uuid NOT NULL,
    scope_type text DEFAULT 'tenant'::text NOT NULL,
    PRIMARY KEY (id)
);

CREATE TABLE IF NOT EXISTS public.admin_narratives (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    admin_id uuid,
    narrative_json jsonb,
    generated_at timestamp with time zone DEFAULT now(),
    expires_at timestamp with time zone,
    college_id uuid,
    tenant_id uuid DEFAULT '00000000-0000-0000-0000-000000000001'::uuid NOT NULL,
    PRIMARY KEY (id)
);

CREATE TABLE IF NOT EXISTS public.user_invitations (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    email text NOT NULL,
    role public.app_role_enum NOT NULL,
    inviter_id uuid NOT NULL,
    token text DEFAULT encode(extensions.gen_random_bytes(32), 'hex') NOT NULL,
    status text DEFAULT 'pending'::text NOT NULL,
    first_name text,
    last_name text,
    department_id uuid,
    metadata jsonb DEFAULT '{}'::jsonb,
    expires_at timestamp with time zone DEFAULT (now() + '7 days'::interval) NOT NULL,
    accepted_at timestamp with time zone,
    revoked_at timestamp with time zone,
    revoked_by uuid,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    PRIMARY KEY (id),
    CONSTRAINT user_invitations_status_check CHECK (status = ANY(ARRAY['pending','accepted','revoked','expired']))
);

CREATE TABLE IF NOT EXISTS public.reports (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    reporter_id uuid NOT NULL,
    target_user_id uuid NOT NULL,
    dm_message_id uuid,
    group_post_id uuid,
    source text NOT NULL,
    group_id uuid,
    reason text NOT NULL,
    details text,
    screenshot_path text,
    status text DEFAULT 'open'::text NOT NULL,
    resolution text,
    resolved_by uuid,
    resolution_notes text,
    resolved_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid DEFAULT '00000000-0000-0000-0000-000000000001'::uuid NOT NULL,
    PRIMARY KEY (id),
    CONSTRAINT reports_source_check CHECK (source = ANY(ARRAY['dm','group_post','profile'])),
    CONSTRAINT reports_status_check CHECK (status = ANY(ARRAY['open','reviewing','actioned','dismissed'])),
    CONSTRAINT reports_resolution_check CHECK (resolution IS NULL OR resolution = ANY(ARRAY['warning','blocked','dismissed']))
);

-- ============================================================================
-- 2. Indexes for common filters
-- ============================================================================
CREATE INDEX IF NOT EXISTS idx_admin_actions_admin_id ON public.admin_actions USING btree (admin_id);
CREATE INDEX IF NOT EXISTS idx_admin_actions_target_id ON public.admin_actions USING btree (target_id);
CREATE INDEX IF NOT EXISTS idx_admin_actions_created_at ON public.admin_actions USING btree (created_at DESC);
CREATE INDEX IF NOT EXISTS idx_admin_deletion_audit_target ON public.admin_deletion_audit_log USING btree (target_user_id);
CREATE INDEX IF NOT EXISTS idx_user_invitations_status ON public.user_invitations USING btree (status);
CREATE INDEX IF NOT EXISTS idx_user_invitations_email ON public.user_invitations USING btree (email);
CREATE INDEX IF NOT EXISTS idx_reports_status ON public.reports USING btree (status);
CREATE INDEX IF NOT EXISTS idx_reports_target ON public.reports USING btree (target_user_id);

-- ============================================================================
-- 3. Admin RPC stubs
-- ============================================================================
CREATE OR REPLACE FUNCTION public.admin_list_users_with_last_login(
  p_search text DEFAULT NULL,
  p_limit integer DEFAULT 50,
  p_offset integer DEFAULT 0
) RETURNS TABLE(id uuid, email text, full_name text, role text, last_sign_in_at timestamp with time zone, created_at timestamp with time zone)
LANGUAGE plpgsql
STABLE SECURITY DEFINER
SET search_path = 'public', 'auth', 'pg_temp'
AS $$
BEGIN
  IF NOT public.app_is_admin() THEN
    RAISE EXCEPTION 'admin only' USING ERRCODE = '42501';
  END IF;
  RETURN QUERY
    SELECT u.id, u.email::text, p.full_name, p.role, u.last_sign_in_at, u.created_at
    FROM auth.users u
    LEFT JOIN public.profiles p ON p.id = u.id
    WHERE (p_search IS NULL OR u.email ILIKE '%' || p_search || '%' OR p.full_name ILIKE '%' || p_search || '%')
    ORDER BY u.created_at DESC
    LIMIT p_limit OFFSET p_offset;
END;
$$;

CREATE OR REPLACE FUNCTION public.admin_toggle_active(
  p_user_id uuid,
  p_is_active boolean,
  p_reason text DEFAULT NULL
) RETURNS public.profiles
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = 'public', 'pg_temp'
AS $$
DECLARE
  v_admin_id uuid := auth.uid();
  v_profile public.profiles;
BEGIN
  IF v_admin_id IS NULL THEN RAISE EXCEPTION 'unauthenticated' USING ERRCODE = '28000'; END IF;
  IF NOT public.app_is_admin() THEN RAISE EXCEPTION 'admin only' USING ERRCODE = '42501'; END IF;
  UPDATE public.profiles
  SET is_active = p_is_active,
      updated_at = now()
  WHERE id = p_user_id
  RETURNING * INTO v_profile;
  IF NOT FOUND THEN RAISE EXCEPTION 'not_found' USING ERRCODE = 'P0002'; END IF;
  INSERT INTO public.admin_actions (admin_id, action_type, target_type, target_id, description, metadata)
  VALUES (v_admin_id, 'toggle_active', 'profile', p_user_id, 'Toggled user active status', jsonb_build_object('is_active', p_is_active, 'reason', p_reason));
  RETURN v_profile;
END;
$$;

CREATE OR REPLACE FUNCTION public.admin_soft_delete_user(
  target uuid,
  p_reason text DEFAULT NULL
) RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = 'public', 'pg_temp'
AS $$
DECLARE
  v_admin_id uuid := auth.uid();
BEGIN
  IF v_admin_id IS NULL THEN RAISE EXCEPTION 'unauthenticated' USING ERRCODE = '28000'; END IF;
  IF NOT public.app_is_admin() THEN RAISE EXCEPTION 'admin only' USING ERRCODE = '42501'; END IF;
  UPDATE public.profiles
  SET is_deleted = true, is_active = false, updated_at = now()
  WHERE id = target;
  IF NOT FOUND THEN RAISE EXCEPTION 'not_found' USING ERRCODE = 'P0002'; END IF;
  INSERT INTO public.admin_deletion_audit_log (actor_id, target_user_id, deletion_type, reason, context)
  VALUES (v_admin_id, target, 'soft_delete', p_reason, '{}'::jsonb);
END;
$$;

CREATE OR REPLACE FUNCTION public.admin_purge_user_data(
  p_target_user_id uuid,
  p_reason text DEFAULT NULL
) RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = 'public', 'pg_temp'
AS $$
DECLARE
  v_admin_id uuid := auth.uid();
BEGIN
  IF v_admin_id IS NULL THEN RAISE EXCEPTION 'unauthenticated' USING ERRCODE = '28000'; END IF;
  IF NOT public.app_is_admin() THEN RAISE EXCEPTION 'admin only' USING ERRCODE = '42501'; END IF;
  UPDATE public.profiles
  SET email = 'purged-' || p_target_user_id || '@deleted.local',
      full_name = 'Deleted User',
      avatar_url = NULL,
      phone = NULL,
      phone_number = NULL,
      is_deleted = true,
      is_active = false,
      updated_at = now()
  WHERE id = p_target_user_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'not_found' USING ERRCODE = 'P0002'; END IF;
  INSERT INTO public.admin_deletion_audit_log (actor_id, target_user_id, deletion_type, reason, context)
  VALUES (v_admin_id, p_target_user_id, 'purge', p_reason, '{}'::jsonb);
END;
$$;

CREATE OR REPLACE FUNCTION public.admin_create_invitation(
  p_email text,
  p_role public.app_role_enum,
  p_first_name text DEFAULT NULL,
  p_last_name text DEFAULT NULL,
  p_department_id uuid DEFAULT NULL,
  p_metadata jsonb DEFAULT '{}'::jsonb,
  p_expires_days integer DEFAULT 7
) RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = 'public', 'pg_temp'
AS $$
DECLARE
  v_admin_id uuid := auth.uid();
  v_invitation public.user_invitations;
BEGIN
  IF v_admin_id IS NULL THEN RAISE EXCEPTION 'unauthenticated' USING ERRCODE = '28000'; END IF;
  IF NOT public.app_is_admin() THEN RAISE EXCEPTION 'admin only' USING ERRCODE = '42501'; END IF;
  INSERT INTO public.user_invitations (
    email, role, inviter_id, token, status, first_name, last_name, department_id, metadata, expires_at
  ) VALUES (
    lower(trim(p_email)), p_role, v_admin_id, encode(gen_random_bytes(32), 'hex'), 'pending',
    p_first_name, p_last_name, p_department_id, p_metadata,
    now() + (p_expires_days || ' days')::interval
  ) RETURNING * INTO v_invitation;
  RETURN jsonb_build_object('success', true, 'invitation', to_jsonb(v_invitation));
END;
$$;

CREATE OR REPLACE FUNCTION public.admin_list_invitations(
  p_status text DEFAULT NULL,
  p_role text DEFAULT NULL,
  p_limit integer DEFAULT 50,
  p_offset integer DEFAULT 0
) RETURNS jsonb
LANGUAGE plpgsql
STABLE SECURITY DEFINER
SET search_path = 'public', 'pg_temp'
AS $$
DECLARE
  v_total integer;
  v_invitations jsonb;
BEGIN
  IF NOT public.app_is_admin() THEN RAISE EXCEPTION 'admin only' USING ERRCODE = '42501'; END IF;
  SELECT count(*) INTO v_total
  FROM public.user_invitations
  WHERE (p_status IS NULL OR status = p_status) AND (p_role IS NULL OR role::text = p_role);

  SELECT COALESCE(jsonb_agg(to_jsonb(i) ORDER BY i.created_at DESC), '[]'::jsonb)
  INTO v_invitations
  FROM (
    SELECT *
    FROM public.user_invitations
    WHERE (p_status IS NULL OR status = p_status) AND (p_role IS NULL OR role::text = p_role)
    ORDER BY created_at DESC
    LIMIT p_limit OFFSET p_offset
  ) i;

  RETURN jsonb_build_object('total', v_total, 'invitations', v_invitations);
END;
$$;

CREATE OR REPLACE FUNCTION public.admin_warn_user(
  p_target_user_id uuid,
  p_reason text,
  p_report_id uuid DEFAULT NULL,
  p_group_id uuid DEFAULT NULL
) RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = 'public', 'pg_temp'
AS $$
DECLARE
  v_admin_id uuid := auth.uid();
BEGIN
  IF v_admin_id IS NULL THEN RAISE EXCEPTION 'unauthenticated' USING ERRCODE = '28000'; END IF;
  IF NOT public.app_is_admin() THEN RAISE EXCEPTION 'admin only' USING ERRCODE = '42501'; END IF;
  IF p_reason IS NULL OR length(trim(p_reason)) = 0 THEN RAISE EXCEPTION 'reason required' USING ERRCODE = '22023'; END IF;
  UPDATE public.profiles
  SET warned_until = now() + interval '7 days',
      warning_reason = p_reason,
      updated_at = now()
  WHERE id = p_target_user_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'not_found' USING ERRCODE = 'P0002'; END IF;
  IF p_report_id IS NOT NULL THEN
    UPDATE public.reports
    SET status = 'actioned', resolution = 'warning', resolved_by = v_admin_id,
        resolution_notes = 'Warning issued: ' || p_reason, resolved_at = now(), updated_at = now()
    WHERE id = p_report_id;
  END IF;
  INSERT INTO public.admin_actions (admin_id, action_type, target_type, target_id, description, metadata)
  VALUES (v_admin_id, 'warn_user', 'profile', p_target_user_id, p_reason, jsonb_build_object('report_id', p_report_id, 'group_id', p_group_id));
  RETURN jsonb_build_object('success', true, 'warned_user_id', p_target_user_id, 'reason', p_reason);
END;
$$;

CREATE OR REPLACE FUNCTION public.admin_block_user(
  target_user_id uuid,
  reason text DEFAULT 'Policy violation'::text
) RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = 'public', 'pg_temp'
AS $$
DECLARE
  v_admin_id uuid := auth.uid();
  v_result jsonb;
BEGIN
  IF v_admin_id IS NULL THEN RAISE EXCEPTION 'unauthenticated' USING ERRCODE = '28000'; END IF;
  IF NOT public.app_is_admin() THEN RAISE EXCEPTION 'admin only' USING ERRCODE = '42501'; END IF;
  UPDATE public.profiles
  SET is_active = false, blocked_at = now(), blocked_reason = reason, updated_at = now()
  WHERE id = target_user_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'not_found' USING ERRCODE = 'P0002'; END IF;
  v_result := jsonb_build_object('user_id', target_user_id, 'blocked_at', now(), 'blocked_by', v_admin_id, 'reason', reason);
  INSERT INTO public.admin_actions (admin_id, action_type, target_type, target_id, description, metadata)
  VALUES (v_admin_id, 'block_user', 'profile', target_user_id, 'User blocked', v_result);
  RETURN v_result;
END;
$$;

CREATE OR REPLACE FUNCTION public.admin_list_reports(
  p_status text DEFAULT NULL,
  p_source text DEFAULT NULL,
  p_group_id uuid DEFAULT NULL,
  p_target_user_id uuid DEFAULT NULL,
  p_limit integer DEFAULT 50,
  p_offset integer DEFAULT 0
) RETURNS TABLE(
  id uuid, reporter_id uuid, target_user_id uuid, reporter_name text, target_name text,
  dm_message_id uuid, group_post_id uuid, source text, group_id uuid, group_name text,
  reason text, details text, status text, resolution text, resolved_by uuid,
  resolution_notes text, resolved_at timestamp with time zone, created_at timestamp with time zone
)
LANGUAGE plpgsql
STABLE SECURITY DEFINER
SET search_path = 'public', 'pg_temp'
AS $$
BEGIN
  IF NOT public.app_is_admin() THEN RAISE EXCEPTION 'admin only' USING ERRCODE = '42501'; END IF;
  RETURN QUERY
    SELECT r.id, r.reporter_id, r.target_user_id,
           rp.full_name, tp.full_name,
           r.dm_message_id, r.group_post_id, r.source, r.group_id, NULL::text,
           r.reason, r.details, r.status, r.resolution, r.resolved_by,
           r.resolution_notes, r.resolved_at, r.created_at
    FROM public.reports r
    LEFT JOIN public.profiles rp ON rp.id = r.reporter_id
    LEFT JOIN public.profiles tp ON tp.id = r.target_user_id
    WHERE (p_status IS NULL OR r.status = p_status)
      AND (p_source IS NULL OR r.source = p_source)
      AND (p_group_id IS NULL OR r.group_id = p_group_id)
      AND (p_target_user_id IS NULL OR r.target_user_id = p_target_user_id)
    ORDER BY r.created_at DESC
    LIMIT p_limit OFFSET p_offset;
END;
$$;

CREATE OR REPLACE FUNCTION public.admin_resolve_report(
  p_report_id uuid,
  p_resolution text,
  p_notes text DEFAULT NULL
) RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = 'public', 'pg_temp'
AS $$
DECLARE
  v_admin_id uuid := auth.uid();
BEGIN
  IF v_admin_id IS NULL THEN RAISE EXCEPTION 'unauthenticated' USING ERRCODE = '28000'; END IF;
  IF NOT public.app_is_admin() THEN RAISE EXCEPTION 'admin only' USING ERRCODE = '42501'; END IF;
  IF p_resolution IS NULL OR p_resolution NOT IN ('warning','blocked','dismissed') THEN
    RAISE EXCEPTION 'invalid resolution' USING ERRCODE = '22023';
  END IF;
  UPDATE public.reports
  SET status = CASE WHEN p_resolution = 'dismissed' THEN 'dismissed' ELSE 'actioned' END,
      resolution = p_resolution,
      resolution_notes = p_notes,
      resolved_by = v_admin_id,
      resolved_at = now(),
      updated_at = now()
  WHERE id = p_report_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'not_found' USING ERRCODE = 'P0002'; END IF;
  INSERT INTO public.admin_actions (admin_id, action_type, target_type, target_id, description, metadata)
  VALUES (v_admin_id, 'resolve_report', 'report', p_report_id, p_notes, jsonb_build_object('resolution', p_resolution));
END;
$$;

CREATE OR REPLACE FUNCTION public.get_activity_logs(
  p_limit integer DEFAULT 100,
  p_offset integer DEFAULT 0,
  p_user_id uuid DEFAULT NULL,
  p_category text DEFAULT NULL,
  p_entity_type text DEFAULT NULL,
  p_action_code text DEFAULT NULL,
  p_from_date timestamp with time zone DEFAULT NULL,
  p_to_date timestamp with time zone DEFAULT NULL,
  p_search text DEFAULT NULL
) RETURNS TABLE(
  id uuid, user_id uuid, category text, action text, action_label text, resource_type text,
  resource_id uuid, entity_name text, metadata jsonb, old_values jsonb, new_values jsonb,
  route text, source text, impact jsonb, created_at timestamp with time zone, log_source text,
  actor_display_name text, actor_email text, actor_avatar_url text, total_count bigint
)
LANGUAGE plpgsql
STABLE SECURITY DEFINER
SET search_path = 'public', 'pg_temp'
AS $$
BEGIN
  IF NOT public.app_is_admin() THEN RAISE EXCEPTION 'admin only' USING ERRCODE = '42501'; END IF;
  RETURN QUERY
    SELECT NULL::uuid, NULL::uuid, NULL::text, NULL::text, NULL::text, NULL::text,
           NULL::uuid, NULL::text, NULL::jsonb, NULL::jsonb, NULL::jsonb,
           NULL::text, NULL::text, NULL::jsonb, NULL::timestamp with time zone, NULL::text,
           NULL::text, NULL::text, NULL::text, 0::bigint
    WHERE false;
END;
$$;

-- ============================================================================
-- 4. Grants
-- ============================================================================
REVOKE ALL ON FUNCTION public.admin_list_users_with_last_login(text, integer, integer) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.admin_list_users_with_last_login(text, integer, integer) TO authenticated;
GRANT EXECUTE ON FUNCTION public.admin_list_users_with_last_login(text, integer, integer) TO service_role;

REVOKE ALL ON FUNCTION public.admin_toggle_active(uuid, boolean, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.admin_toggle_active(uuid, boolean, text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.admin_toggle_active(uuid, boolean, text) TO service_role;

REVOKE ALL ON FUNCTION public.admin_soft_delete_user(uuid, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.admin_soft_delete_user(uuid, text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.admin_soft_delete_user(uuid, text) TO service_role;

REVOKE ALL ON FUNCTION public.admin_purge_user_data(uuid, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.admin_purge_user_data(uuid, text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.admin_purge_user_data(uuid, text) TO service_role;

REVOKE ALL ON FUNCTION public.admin_create_invitation(text, public.app_role_enum, text, text, uuid, jsonb, integer) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.admin_create_invitation(text, public.app_role_enum, text, text, uuid, jsonb, integer) TO authenticated;
GRANT EXECUTE ON FUNCTION public.admin_create_invitation(text, public.app_role_enum, text, text, uuid, jsonb, integer) TO service_role;

REVOKE ALL ON FUNCTION public.admin_list_invitations(text, text, integer, integer) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.admin_list_invitations(text, text, integer, integer) TO authenticated;
GRANT EXECUTE ON FUNCTION public.admin_list_invitations(text, text, integer, integer) TO service_role;

REVOKE ALL ON FUNCTION public.admin_warn_user(uuid, text, uuid, uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.admin_warn_user(uuid, text, uuid, uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.admin_warn_user(uuid, text, uuid, uuid) TO service_role;

REVOKE ALL ON FUNCTION public.admin_block_user(uuid, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.admin_block_user(uuid, text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.admin_block_user(uuid, text) TO service_role;

REVOKE ALL ON FUNCTION public.admin_list_reports(text, text, uuid, uuid, integer, integer) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.admin_list_reports(text, text, uuid, uuid, integer, integer) TO authenticated;
GRANT EXECUTE ON FUNCTION public.admin_list_reports(text, text, uuid, uuid, integer, integer) TO service_role;

REVOKE ALL ON FUNCTION public.admin_resolve_report(uuid, text, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.admin_resolve_report(uuid, text, text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.admin_resolve_report(uuid, text, text) TO service_role;

REVOKE ALL ON FUNCTION public.get_activity_logs(integer, integer, uuid, text, text, text, timestamp with time zone, timestamp with time zone, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_activity_logs(integer, integer, uuid, text, text, text, timestamp with time zone, timestamp with time zone, text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_activity_logs(integer, integer, uuid, text, text, text, timestamp with time zone, timestamp with time zone, text) TO service_role;

COMMIT;
