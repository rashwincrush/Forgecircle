-- Migration: 20260810_000003_package_aware_student_audience_groups_rpc
-- Purpose: Fix P0 role-reference bugs in group create/approve/reject RPCs
--          and persist package-aware allow_students.

CREATE OR REPLACE FUNCTION public.create_group_and_add_admin(
  group_name text,
  group_description text,
  group_is_private boolean,
  group_tags text[],
  group_allow_students boolean DEFAULT NULL
)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_user_id  uuid := auth.uid();
  v_role     text;
  v_group_id uuid;
  v_admin    record;
  v_group_create_limit int;
  v_tenant_id uuid := public.current_tenant_id();
  v_allow_students boolean;
BEGIN
  PERFORM public.require_feature_flag('groups_enabled');

  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '42501';
  END IF;

  v_role := public.app_role_of(v_user_id);

  v_group_create_limit := CASE
    WHEN public.fc_is_admin() THEN 50
    ELSE 5
  END;

  PERFORM public.increment_group_rate_limit('group_create', v_group_create_limit, '1 day');

  IF NOT (public.fc_is_admin() OR v_role IN ('alumni','admin','super_admin')) THEN
    RAISE EXCEPTION 'Only alumni or admins can create groups' USING ERRCODE = '42501';
  END IF;

  IF NOT public.fc_is_fully_approved(v_user_id) OR public.app_profile_is_rejected() THEN
    RAISE EXCEPTION 'Profile is not approved to create groups' USING ERRCODE = '42501';
  END IF;

  v_allow_students := CASE
    WHEN NOT public.is_package_supporting_student_audience() THEN true
    ELSE COALESCE(group_allow_students, false)
  END;

  INSERT INTO public.groups (
    name, description, is_private, tags, created_by, is_approved, approval_status, is_rejected, alumni_only, allow_students, tenant_id
  ) VALUES (
    trim(group_name),
    coalesce(trim(group_description), ''),
    coalesce(group_is_private, false),
    coalesce(group_tags, ARRAY[]::text[]),
    v_user_id,
    false,
    'pending'::public.approval_status,
    false,
    false,
    v_allow_students,
    v_tenant_id
  )
  RETURNING id INTO v_group_id;

  -- Notify active admins using primary_role (the dropped `role` column is no longer available).
  FOR v_admin IN
    SELECT id FROM public.profiles
    WHERE primary_role IN ('admin','super_admin','institute_admin','institute_owner')
      AND is_active = true
      AND COALESCE(is_deleted, false) = false
      AND tenant_id = v_tenant_id
  LOOP
    PERFORM public.create_group_notification_once(
      'group', v_admin.id, v_group_id, v_user_id,
      'New group "' || COALESCE(trim(group_name), 'this group') || '" is pending approval.',
      'New group pending approval',
      '/admin/groups/' || v_group_id::text,
      300
    );
  END LOOP;

  INSERT INTO public.group_members (group_id, user_id, role, status, joined_at, tenant_id)
  VALUES (v_group_id, v_user_id, 'admin', 'approved', now(), v_tenant_id)
  ON CONFLICT (group_id, user_id) DO UPDATE
    SET role = EXCLUDED.role, status = 'approved', joined_at = EXCLUDED.joined_at, tenant_id = EXCLUDED.tenant_id;

  RETURN v_group_id;
END;
$function$;

CREATE OR REPLACE FUNCTION public.approve_group(p_group_id uuid)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_caller_id UUID := auth.uid();
  v_group RECORD;
  v_tenant_id uuid := public.current_tenant_id();
BEGIN
  IF v_caller_id IS NULL THEN RAISE EXCEPTION 'Not authenticated'; END IF;

  IF NOT public.fc_is_admin() THEN
    RAISE EXCEPTION 'Only site admins can approve groups';
  END IF;

  SELECT * INTO v_group FROM public.groups WHERE id = p_group_id AND tenant_id = v_tenant_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'Group not found'; END IF;

  UPDATE public.groups
  SET is_approved = true, approval_status = 'approved', reviewed_by = v_caller_id, reviewed_at = now()
  WHERE id = p_group_id AND tenant_id = v_tenant_id;

  PERFORM public.create_group_notification(v_group.created_by, 'group_approved', 'Group Approved',
    'Your group "' || v_group.name || '" has been approved!', p_group_id, '{}'::jsonb);
  PERFORM public.log_group_action(p_group_id, 'group_approved', '{}'::jsonb);
END;
$function$;

CREATE OR REPLACE FUNCTION public.reject_group(p_group_id uuid, p_reason text DEFAULT NULL::text)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_caller_id UUID := auth.uid();
  v_group RECORD;
  v_tenant_id uuid := public.current_tenant_id();
BEGIN
  IF v_caller_id IS NULL THEN RAISE EXCEPTION 'Not authenticated'; END IF;

  IF NOT public.fc_is_admin() THEN
    RAISE EXCEPTION 'Only site admins can reject groups';
  END IF;

  SELECT * INTO v_group FROM public.groups WHERE id = p_group_id AND tenant_id = v_tenant_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'Group not found'; END IF;

  UPDATE public.groups
  SET is_approved = false, is_rejected = true, approval_status = 'rejected', rejection_reason = p_reason, reviewed_by = v_caller_id, reviewed_at = now()
  WHERE id = p_group_id AND tenant_id = v_tenant_id;

  PERFORM public.create_group_notification(v_group.created_by, 'group_rejected', 'Group Rejected',
    'Your group "' || v_group.name || '" has been rejected. Reason: ' || COALESCE(p_reason, 'N/A'), p_group_id, '{}'::jsonb);
  PERFORM public.log_group_action(p_group_id, 'group_rejected', jsonb_build_object('reason', p_reason));
END;
$function$;
