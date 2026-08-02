-- Migration: fix_role_refs_admin_rpcs
-- Replace profiles.role -> profiles.primary_role in 18 admin/user-management RPCs
-- Replace deprecated 'super_admin' -> 'platform_admin' in the same expressions

-- 1. admin_count_profiles_for_approval
CREATE OR REPLACE FUNCTION public.admin_count_profiles_for_approval(p_status text DEFAULT NULL::text, p_role text DEFAULT NULL::text, p_search text DEFAULT NULL::text)
 RETURNS integer
 LANGUAGE sql
 SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
  select count(*)::integer
  from profiles p
  where
    exists (
      select 1 from profiles
      where id = auth.uid()
      and primary_role in ('admin', 'platform_admin')
    )
    and (p_status is null or p.approval_status::text = p_status)
    and (
      p_role is null
      or (p_role = 'admin' and p.primary_role in ('admin', 'platform_admin'))
      or (p_role <> 'admin' and p.primary_role::text = p_role)
    )
    and (
      p_search is null
      or p.first_name ilike '%' || p_search || '%'
      or p.last_name  ilike '%' || p_search || '%'
      or (p.first_name || ' ' || p.last_name) ilike '%' || p_search || '%'
      or p.email      ilike '%' || p_search || '%'
    );
$function$;

-- 2. admin_list_profiles_for_approval
CREATE OR REPLACE FUNCTION public.admin_list_profiles_for_approval(p_status text DEFAULT NULL::text, p_role text DEFAULT NULL::text, p_search text DEFAULT NULL::text, p_limit integer DEFAULT 50, p_offset integer DEFAULT 0)
 RETURNS SETOF profiles
 LANGUAGE sql
 SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
  select p.*
  from profiles p
  where
    exists (
      select 1 from profiles
      where id = auth.uid()
      and primary_role in ('admin', 'platform_admin')
    )
    and (p_status is null or p.approval_status::text = p_status)
    and (
      p_role is null
      or (p_role = 'admin' and p.primary_role in ('admin', 'platform_admin'))
      or (p_role <> 'admin' and p.primary_role::text = p_role)
    )
    and (
      p_search is null
      or p.first_name ilike '%' || p_search || '%'
      or p.last_name  ilike '%' || p_search || '%'
      or (p.first_name || ' ' || p.last_name) ilike '%' || p_search || '%'
      or p.email      ilike '%' || p_search || '%'
    )
  order by p.created_at desc
  limit greatest(coalesce(p_limit, 50), 0)
  offset greatest(coalesce(p_offset, 0), 0);
$function$;

-- 3. admin_list_users_with_last_login
CREATE OR REPLACE FUNCTION public.admin_list_users_with_last_login(p_search text DEFAULT NULL::text, p_limit integer DEFAULT 50, p_offset integer DEFAULT 0)
 RETURNS TABLE(id uuid, email text, full_name text, role text, last_sign_in_at timestamp with time zone, created_at timestamp with time zone)
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM profiles p
    WHERE p.id = auth.uid()
      AND (p.is_admin = true OR p.primary_role IN ('admin','platform_admin'))
  ) THEN
    RAISE EXCEPTION 'not authorized' USING ERRCODE='42501';
  END IF;

  RETURN QUERY
  WITH base AS (
    SELECT
      p.id,
      p.email,
      p.full_name,
      COALESCE((p.primary_role)::text, CASE WHEN p.is_admin THEN 'admin' ELSE 'alumni' END) AS role,
      u.last_sign_in_at,
      u.created_at
    FROM profiles p
    JOIN auth.users u ON u.id = p.id
    WHERE
      p_search IS NULL
      OR p.email ILIKE '%' || p_search || '%'
      OR p.full_name ILIKE '%' || p_search || '%'
  )
  SELECT *
  FROM base
  ORDER BY COALESCE(base.last_sign_in_at, base.created_at) DESC
  LIMIT p_limit OFFSET p_offset;
END;
$function$;

-- 4. admin_resend_invitation
CREATE OR REPLACE FUNCTION public.admin_resend_invitation(p_invitation_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_admin_id uuid := auth.uid();
  v_invitation user_invitations;
  v_new_token text;
BEGIN
  IF NOT app_is_admin() THEN
    RAISE EXCEPTION 'Only admins can resend invitations' USING ERRCODE = '42501';
  END IF;

  SELECT * INTO v_invitation FROM user_invitations WHERE id = p_invitation_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Invitation not found' USING ERRCODE = 'P0002';
  END IF;

  IF v_invitation.status NOT IN ('pending', 'expired') THEN
    RAISE EXCEPTION 'Only pending or expired invitations can be resent (current: %)', v_invitation.status
      USING ERRCODE = 'P0001';
  END IF;

  -- Generate new token and reset expiry
  v_new_token := encode(gen_random_bytes(32), 'hex');

  UPDATE user_invitations
  SET token = v_new_token,
      status = 'pending',
      expires_at = now() + interval '7 days',
      updated_at = now()
  WHERE id = p_invitation_id
  RETURNING * INTO v_invitation;

  -- Log activity
  INSERT INTO activity_events (
    actor_id, actor_role, category, action_code, action_label,
    entity_type, entity_id, entity_name, metadata, source
  )
  SELECT
    v_admin_id,
    p.primary_role::text,
    'permission'::activity_category,
    'invitation_resent',
    'Admin resent invitation for ' || v_invitation.email,
    'profile'::activity_entity_type,
    v_invitation.id,
    v_invitation.email,
    jsonb_build_object(
      'invitee_email', v_invitation.email,
      'invited_role', v_invitation.role::text,
      'new_token', v_new_token
    ),
    'backend'
  FROM profiles p
  WHERE p.id = v_admin_id;

  RETURN jsonb_build_object(
    'id', v_invitation.id,
    'email', v_invitation.email,
    'role', v_invitation.role::text,
    'token', v_invitation.token,
    'status', v_invitation.status,
    'expires_at', v_invitation.expires_at
  );
END;
$function$;

-- 5. admin_revoke_invitation
CREATE OR REPLACE FUNCTION public.admin_revoke_invitation(p_invitation_id uuid, p_reason text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_admin_id uuid := auth.uid();
  v_invitation user_invitations;
BEGIN
  IF NOT app_is_admin() THEN
    RAISE EXCEPTION 'Only admins can revoke invitations' USING ERRCODE = '42501';
  END IF;

  SELECT * INTO v_invitation FROM user_invitations WHERE id = p_invitation_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Invitation not found' USING ERRCODE = 'P0002';
  END IF;

  IF v_invitation.status != 'pending' THEN
    RAISE EXCEPTION 'Only pending invitations can be revoked (current: %)', v_invitation.status
      USING ERRCODE = 'P0001';
  END IF;

  UPDATE user_invitations
  SET status = 'revoked', revoked_at = now(), revoked_by = v_admin_id,
      metadata = metadata || jsonb_build_object('revoke_reason', p_reason)
  WHERE id = p_invitation_id
  RETURNING * INTO v_invitation;

  -- Log activity
  INSERT INTO activity_events (
    actor_id, actor_role, category, action_code, action_label,
    entity_type, entity_id, entity_name, metadata, source
  )
  SELECT
    v_admin_id,
    p.primary_role::text,
    'permission'::activity_category,
    'invitation_revoked',
    'Admin revoked invitation for ' || v_invitation.email,
    'profile'::activity_entity_type,
    v_invitation.id,
    v_invitation.email,
    jsonb_build_object(
      'invitee_email', v_invitation.email,
      'invited_role', v_invitation.role::text,
      'reason', p_reason
    ),
    'backend'
  FROM profiles p
  WHERE p.id = v_admin_id;

  RETURN jsonb_build_object('id', v_invitation.id, 'status', v_invitation.status);
END;
$function$;

-- 6. admin_restore_user
CREATE OR REPLACE FUNCTION public.admin_restore_user(target uuid, p_reason text DEFAULT NULL::text)
 RETURNS profiles
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
declare
  caller_id uuid := auth.uid();
  caller_is_admin boolean := app_is_admin();
  caller_is_super boolean := is_super_admin();
  v_old profiles;
  v_new profiles;
  v_tenant uuid := current_tenant_id();
begin
  if caller_id is null then
    raise exception 'unauthorized' using errcode = '42501';
  end if;

  if not caller_is_admin then
    raise exception 'Only admins can restore users' using errcode = '42501';
  end if;

  perform set_config('row_security', 'off', true);

  select * into v_old
  from profiles
  where id = target
    and (tenant_id = v_tenant or is_platform_admin());

  if not found then
    raise exception 'Profile % not found', target using errcode = 'P0002';
  end if;

  if v_old.primary_role = 'platform_admin' and not caller_is_super then
    raise exception 'Only super_admin may restore a super_admin' using errcode = '42501';
  end if;

  if coalesce(v_old.is_deleted, false) = false then
    raise exception 'User is not deleted' using errcode = 'P0001';
  end if;

  update profiles p
  set
    is_deleted = false,
    is_active = true
  where p.id = target
    and (p.tenant_id = v_tenant or is_platform_admin())
  returning * into v_new;

  if v_new.is_active then
    insert into activity_log(
      description, activity_type, user_id, metadata, tenant_id
    ) values (
      'Admin restored user', 'admin_restore_user', caller_id,
      jsonb_build_object('target_user_id', target, 'old_is_deleted', v_old.is_deleted, 'old_is_active', v_old.is_active, 'new_is_deleted', v_new.is_deleted, 'new_is_active', v_new.is_active, 'reason', p_reason),
      v_tenant
    );
  end if;

  insert into admin_actions(
    admin_id, action_type, target_type, target_id, description, metadata, tenant_id
  ) values (
    caller_id, 'restore_user', 'profile', target,
    'Admin restored soft-deleted user',
    jsonb_build_object('old', to_jsonb(v_old), 'new', to_jsonb(v_new), 'reason', p_reason),
    v_tenant
  );

  return v_new;
end;
$function$;

-- 7. admin_soft_delete_user
CREATE OR REPLACE FUNCTION public.admin_soft_delete_user(target uuid, p_reason text DEFAULT NULL::text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$ DECLARE caller_id uuid := auth.uid(); caller_is_admin boolean := app_is_admin(); caller_is_super boolean := is_super_admin(); v_old profiles; v_super_admin_count integer; BEGIN IF NOT caller_is_admin THEN RAISE EXCEPTION 'Only admins can soft-delete users' USING ERRCODE = '42501'; END IF; IF caller_id = target THEN RAISE EXCEPTION 'You cannot soft-delete your own account' USING ERRCODE = 'P0001'; END IF; SELECT * INTO v_old FROM profiles WHERE id = target; IF NOT FOUND THEN RAISE EXCEPTION 'Profile % not found', target USING ERRCODE = 'P0002'; END IF; IF v_old.primary_role = 'platform_admin' THEN IF NOT caller_is_super THEN RAISE EXCEPTION 'Only super_admin may soft-delete a super_admin' USING ERRCODE = '42501'; END IF; SELECT COUNT(*) INTO v_super_admin_count FROM profiles WHERE primary_role = 'platform_admin' AND COALESCE(is_deleted, false) = false AND COALESCE(is_active, true) = true AND approval_status = 'approved'::profile_approval_status; IF v_super_admin_count = 1 THEN RAISE EXCEPTION 'Cannot soft-delete the last active approved super_admin' USING ERRCODE = 'P0001'; END IF; END IF; UPDATE profiles SET is_deleted = true, is_active = false WHERE id = target; INSERT INTO activity_log(description, activity_type, user_id, metadata) VALUES ('Admin soft-deleted user', 'admin_soft_delete_user', caller_id, jsonb_build_object('target_user_id', target, 'old_role', v_old.primary_role, 'reason', p_reason)); END; $function$;

-- 8. admin_toggle_active
CREATE OR REPLACE FUNCTION public.admin_toggle_active(p_user_id uuid, p_is_active boolean, p_reason text DEFAULT NULL::text)
 RETURNS profiles
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_admin_id uuid := auth.uid();
  v_old profiles;
  v_new profiles;
  v_super_admin_count integer;
BEGIN
  IF NOT app_is_admin() THEN
    RAISE EXCEPTION 'Only admins can toggle user activity' USING ERRCODE = '42501';
  END IF;
  SELECT * INTO v_old FROM profiles WHERE id = p_user_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Profile % not found', p_user_id USING ERRCODE = 'P0002';
  END IF;
  IF v_old.primary_role = 'platform_admin' AND p_is_active = false THEN
    SELECT COUNT(*) INTO v_super_admin_count FROM profiles
    WHERE primary_role = 'platform_admin'
      AND COALESCE(is_deleted, false) = false
      AND COALESCE(is_active, true) = true
      AND approval_status = 'approved'::profile_approval_status;
    IF v_super_admin_count = 1 THEN
      RAISE EXCEPTION 'Cannot deactivate the last active approved super_admin' USING ERRCODE = 'P0001';
    END IF;
  END IF;
  IF v_admin_id = p_user_id AND p_is_active = false THEN
    RAISE EXCEPTION 'You cannot deactivate your own account' USING ERRCODE = 'P0001';
  END IF;
  UPDATE profiles p SET is_active = p_is_active WHERE p.id = p_user_id RETURNING * INTO v_new;
  INSERT INTO activity_log(description, activity_type, user_id, metadata)
  VALUES ('Admin toggled user active status', 'admin_toggle_active', v_admin_id,
    jsonb_build_object('target_user_id', p_user_id, 'old_is_active', v_old.is_active, 'new_is_active', v_new.is_active, 'reason', p_reason));
  RETURN v_new;
END;
$function$;

-- 9. can_view_profile_avatar
CREATE OR REPLACE FUNCTION public.can_view_profile_avatar(p_user_id uuid)
 RETURNS boolean
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
declare
  v_me       uuid := auth.uid();
  v_is_admin boolean := false;
  v_target   profiles%rowtype;
begin
  if v_me is null then
    return false;
  end if;

  select exists (
    select 1
    from profiles p
    where p.id = v_me
      and p.primary_role in ('admin','platform_admin')
  ) into v_is_admin;

  select * into v_target
  from profiles
  where id = p_user_id;

  if not found then
    return false;
  end if;

  if v_target.tenant_id is distinct from current_tenant_id() then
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

-- 10. create_report
CREATE OR REPLACE FUNCTION public.create_report(p_source text, p_target_user_id uuid, p_reason text, p_details text DEFAULT NULL::text, p_dm_message_id uuid DEFAULT NULL::uuid, p_group_post_id uuid DEFAULT NULL::uuid, p_group_id uuid DEFAULT NULL::uuid, p_screenshot_path text DEFAULT NULL::text)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_reporter_id UUID := auth.uid();
  v_report_id UUID;
  v_msg_sender UUID;
  v_post_author UUID;
  v_thread_id UUID;
  v_group_admin RECORD;
  v_tenant_id UUID := current_tenant_id();
BEGIN
  IF NOT is_feature_enabled('content_reports_enabled') THEN
    RAISE EXCEPTION 'Content reporting is currently disabled' USING ERRCODE = '42501';
  END IF;
  IF v_reporter_id IS NULL THEN RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000'; END IF;
  IF NOT fc_is_fully_approved(v_reporter_id) THEN RAISE EXCEPTION 'Your account must be approved before you can report content.'; END IF;
  IF is_user_blocked(v_reporter_id) THEN RAISE EXCEPTION 'Your account is blocked and cannot report content.'; END IF;
  IF is_user_warned(v_reporter_id) THEN RAISE EXCEPTION 'Your account is currently warned and cannot report content.'; END IF;
  IF p_reason IS NULL OR length(trim(p_reason)) = 0 THEN RAISE EXCEPTION 'Reason is required'; END IF;
  IF p_target_user_id = v_reporter_id THEN RAISE EXCEPTION 'You cannot report yourself'; END IF;
  IF NOT check_ip_rate_limit('create_report_' || v_reporter_id::text, 5, 60) THEN
    RAISE EXCEPTION 'Rate limit exceeded for report creation' USING ERRCODE = '42901';
  END IF;

  IF p_source = 'dm' THEN
    IF p_dm_message_id IS NULL THEN RAISE EXCEPTION 'dm_message_id is required for dm reports'; END IF;
    SELECT m.sender_id, m.thread_id INTO v_msg_sender, v_thread_id
    FROM dm_messages m JOIN dm_threads t ON t.id = m.thread_id
    WHERE m.id = p_dm_message_id AND t.tenant_id = v_tenant_id;
    IF v_thread_id IS NULL THEN RAISE EXCEPTION 'Message not found'; END IF;
    IF NOT EXISTS (SELECT 1 FROM dm_threads WHERE id = v_thread_id AND (user_a = v_reporter_id OR user_b = v_reporter_id) AND tenant_id = v_tenant_id) THEN
      RAISE EXCEPTION 'You can only report messages in conversations you participate in';
    END IF;
    IF p_target_user_id <> v_msg_sender THEN RAISE EXCEPTION 'Target user must be the message sender'; END IF;
  ELSIF p_source = 'group_post' THEN
    IF p_group_post_id IS NULL THEN RAISE EXCEPTION 'group_post_id is required for group_post reports'; END IF;
    IF p_group_id IS NULL THEN RAISE EXCEPTION 'group_id is required for group_post reports'; END IF;
    SELECT user_id INTO v_post_author FROM group_posts WHERE id = p_group_post_id AND tenant_id = v_tenant_id;
    IF v_post_author IS NULL THEN RAISE EXCEPTION 'Post not found'; END IF;
    IF NOT is_member_of_group(p_group_id, v_reporter_id) THEN RAISE EXCEPTION 'You can only report posts in groups you belong to'; END IF;
    IF p_target_user_id <> v_post_author THEN RAISE EXCEPTION 'Target user must be the post author'; END IF;
  ELSIF p_source = 'profile' THEN
    IF NOT EXISTS (SELECT 1 FROM profiles WHERE id = p_target_user_id AND tenant_id = v_tenant_id) THEN RAISE EXCEPTION 'Target user not found'; END IF;
    IF p_dm_message_id IS NOT NULL OR p_group_post_id IS NOT NULL THEN RAISE EXCEPTION 'Profile reports should not include content IDs'; END IF;
  ELSE
    RAISE EXCEPTION 'Invalid source. Must be one of: dm, group_post, profile';
  END IF;

  IF p_source = 'dm' AND EXISTS (SELECT 1 FROM reports WHERE dm_message_id = p_dm_message_id AND reporter_id = v_reporter_id AND status = 'open' AND tenant_id = v_tenant_id) THEN
    RAISE EXCEPTION 'You have already reported this message';
  END IF;
  IF p_source = 'group_post' AND EXISTS (SELECT 1 FROM reports WHERE group_post_id = p_group_post_id AND reporter_id = v_reporter_id AND status = 'open' AND tenant_id = v_tenant_id) THEN
    RAISE EXCEPTION 'You have already reported this post';
  END IF;
  IF p_source = 'profile' AND EXISTS (SELECT 1 FROM reports WHERE target_user_id = p_target_user_id AND source = 'profile' AND reporter_id = v_reporter_id AND status = 'open' AND tenant_id = v_tenant_id) THEN
    RAISE EXCEPTION 'You have already reported this user';
  END IF;

  INSERT INTO reports (reporter_id, target_user_id, dm_message_id, group_post_id, source, group_id, reason, details, screenshot_path, tenant_id)
  VALUES (v_reporter_id, p_target_user_id, p_dm_message_id, p_group_post_id, p_source, p_group_id, p_reason, p_details, p_screenshot_path, v_tenant_id)
  RETURNING id INTO v_report_id;

  INSERT INTO notifications (recipient_id, type, type_enum, module, title, body, message, metadata, tenant_id)
  SELECT p.id, 'moderation_reported', 'moderation_reported'::notification_type_enum, 'moderation'::notification_module,
    'New content report', 'A ' || p_source || ' was reported for: ' || p_reason, 'A ' || p_source || ' was reported for: ' || p_reason,
    jsonb_build_object('report_id', v_report_id, 'source', p_source, 'reason', p_reason), v_tenant_id
  FROM profiles p WHERE p.primary_role IN ('admin', 'platform_admin') AND p.is_active = true AND COALESCE(p.is_deleted, false) = false AND p.tenant_id = v_tenant_id;

  IF p_source = 'group_post' AND p_group_id IS NOT NULL THEN
    FOR v_group_admin IN SELECT gm.user_id FROM group_members gm WHERE gm.group_id = p_group_id AND gm.role IN ('owner', 'admin', 'moderator') AND (gm.status = 'approved' OR gm.status IS NULL) AND gm.tenant_id = v_tenant_id LOOP
      IF NOT EXISTS (SELECT 1 FROM profiles WHERE id = v_group_admin.user_id AND primary_role IN ('admin', 'platform_admin') AND tenant_id = v_tenant_id) THEN
        INSERT INTO notifications (recipient_id, type, type_enum, module, title, body, message, metadata, tenant_id)
        VALUES (v_group_admin.user_id, 'moderation_reported', 'moderation_reported'::notification_type_enum, 'moderation'::notification_module,
          'Report in your group', 'A post in your group was reported for: ' || p_reason, 'A post in your group was reported for: ' || p_reason,
          jsonb_build_object('report_id', v_report_id, 'source', p_source, 'group_id', p_group_id, 'reason', p_reason), v_tenant_id);
      END IF;
    END LOOP;
  END IF;
  RETURN v_report_id;
END;
$function$;

-- 11. create_support_ticket
CREATE OR REPLACE FUNCTION public.create_support_ticket(p_ticket_type text, p_subject text, p_description text, p_page text DEFAULT '/'::text, p_module text DEFAULT NULL::text, p_severity text DEFAULT 'medium'::text, p_screenshot_path text DEFAULT NULL::text, p_diagnostics jsonb DEFAULT '{}'::jsonb)
 RETURNS support_tickets
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_user_id uuid := auth.uid();
  v_role text;
  v_ticket support_tickets;
  v_allowed_types text[] := ARRAY['bug','feature','improvement','question','access_issue','payment_issue','data_issue','other'];
  v_allowed_sev  text[] := ARRAY['low','medium','high','critical'];
  v_recent_count int;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'unauthenticated' USING ERRCODE = '28000';
  END IF;

  IF NOT fc_is_fully_approved() THEN
    RAISE EXCEPTION 'forbidden: user not fully approved' USING ERRCODE = '42501';
  END IF;

  IF app_profile_is_deleted_or_inactive() OR app_profile_is_rejected() THEN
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
  FROM support_tickets
  WHERE user_id = v_user_id
    AND tenant_id = current_tenant_id()
    AND created_at > now() - interval '1 hour';

  IF v_recent_count >= 5 THEN
    RAISE EXCEPTION 'rate_limit: max 5 tickets per hour' USING ERRCODE = 'P0001';
  END IF;

  -- Snapshot user's current role in the active tenant
  SELECT p.primary_role INTO v_role
  FROM profiles p
  WHERE p.id = v_user_id
    AND p.tenant_id = current_tenant_id();

  INSERT INTO support_tickets (
    ticket_number, user_id, role_at_creation, page, module,
    ticket_type, severity, subject, description, screenshot_path,
    diagnostics, status, assigned_to, admin_notes, resolution_reason,
    created_at, updated_at, tenant_id
  ) VALUES (
    generate_support_ticket_number(), v_user_id, coalesce(v_role, 'alumni'),
    coalesce(p_page, '/'), p_module, p_ticket_type, p_severity,
    p_subject, p_description, p_screenshot_path, p_diagnostics,
    'open', NULL, NULL, NULL, now(), now(), current_tenant_id()
  )
  RETURNING * INTO v_ticket;

  INSERT INTO support_ticket_messages (
    ticket_id, sender_id, sender_role, body, is_internal
  ) VALUES (
    v_ticket.id, v_user_id, 'user', p_description, false
  );

  INSERT INTO support_ticket_status_history (
    ticket_id, changed_by, old_status, new_status, reason
  ) VALUES (
    v_ticket.id, v_user_id, NULL, 'open', 'Ticket created'
  );

  RETURN v_ticket;
END;
$function$;

-- 12. ensure_employer_company
CREATE OR REPLACE FUNCTION public.ensure_employer_company()
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_actor_id  uuid;
  v_company_id uuid;
  v_name       text;
  v_logo       text;
  v_email      text;
  v_role       text;
BEGIN
  v_actor_id := auth.uid();

  IF v_actor_id IS NULL THEN
    RAISE EXCEPTION 'ensure_employer_company() requires an authenticated user (auth.uid() is null).';
  END IF;

  -- P1 fix: verify caller is an employer before creating/updating company
  SELECT p.primary_role::text INTO v_role FROM profiles p WHERE p.id = v_actor_id;
  IF v_role IS NULL OR v_role <> 'employer' THEN
    RAISE EXCEPTION 'ensure_employer_company() requires employer role. Caller role: %', COALESCE(v_role, 'null');
  END IF;

  SELECT p.company_name, p.avatar_url, p.email
  INTO v_name, v_logo, v_email
  FROM profiles p
  WHERE p.id = v_actor_id;

  SELECT id INTO v_company_id FROM companies WHERE created_by = v_actor_id ORDER BY created_at LIMIT 1;

  IF v_company_id IS NULL THEN
    IF v_name IS NULL OR btrim(v_name) = '' THEN
      IF v_email IS NOT NULL AND btrim(v_email) <> '' THEN
        v_name := split_part(v_email, '@', 1);
      ELSE
        RAISE EXCEPTION 'Cannot determine company name: profile.company_name is null and profile.email is null for user %', v_actor_id;
      END IF;
    END IF;

    IF v_name IS NULL OR btrim(v_name) = '' THEN
      RAISE EXCEPTION 'Company name cannot be null or empty for user %', v_actor_id;
    END IF;

    INSERT INTO companies(name, logo_url, created_by)
    VALUES (v_name, v_logo, v_actor_id)
    RETURNING id INTO v_company_id;
  ELSE
    IF v_logo IS NOT NULL AND btrim(v_logo) <> '' THEN
      UPDATE companies SET logo_url = COALESCE(logo_url, v_logo) WHERE id = v_company_id;
    END IF;
  END IF;

  RETURN v_company_id;
END;
$function$;

-- 13. get_profile_by_id_admin
CREATE OR REPLACE FUNCTION public.get_profile_by_id_admin(p_user_id uuid)
 RETURNS SETOF profiles
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
  SELECT p.* FROM profiles p
  WHERE p.id = p_user_id
    AND EXISTS (
      SELECT 1 FROM profiles admin_p
      WHERE admin_p.id = auth.uid()
        AND admin_p.primary_role IN ('admin', 'platform_admin')
    );
$function$;

-- 14. list_admin_and_po_profiles
CREATE OR REPLACE FUNCTION public.list_admin_and_po_profiles()
 RETURNS SETOF profiles
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
  SELECT p.* FROM profiles p
  WHERE p.primary_role IN ('admin', 'platform_admin', 'placement_officer')
    AND p.is_deleted = false
    AND EXISTS (
      SELECT 1 FROM profiles caller
      WHERE caller.id = auth.uid()
        AND caller.primary_role IN ('admin', 'platform_admin')
    )
  ORDER BY p.full_name;
$function$;

-- 15. lookup_profiles_by_email
CREATE OR REPLACE FUNCTION public.lookup_profiles_by_email(p_emails text[])
 RETURNS TABLE(id uuid, full_name text, role text)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
  SELECT p.id, p.full_name, p.primary_role::text
  FROM profiles p
  WHERE p.email = ANY(p_emails)
    AND p.tenant_id = current_tenant_id()
    AND p.is_deleted = false
    AND p.is_active = true
    AND p.approval_status = 'approved';
$function$;

-- 16. invite_member_by_email
CREATE OR REPLACE FUNCTION public.invite_member_by_email(p_group_id uuid, p_email text)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
declare
  v_caller_id     uuid := auth.uid();
  v_caller_role   text;
  v_group         groups%rowtype;
  v_invitee_prof  profiles%rowtype;
  v_invitation_id uuid;
  v_has_invitee   boolean := false;
  v_email_hash    text := md5(lower(coalesce(p_email, '')));
  v_tenant_id     uuid := current_tenant_id();
begin
  if v_caller_id is null then raise exception 'Not authenticated'; end if;

  perform increment_group_rate_limit('group_invite_global', 20, '1 day');
  perform increment_group_rate_limit('group_invite_group_' || p_group_id::text, 20, '1 day');
  perform increment_group_rate_limit('group_invite_email_' || v_email_hash, 3, '1 day');

  select primary_role into v_caller_role from profiles where id = v_caller_id and tenant_id = v_tenant_id;
  if v_caller_role = 'employer' then raise exception 'Employers cannot send group invites'; end if;

  select * into v_group from groups where id = p_group_id and tenant_id = v_tenant_id;
  if not found then raise exception 'Group not found'; end if;
  if v_group.is_archived then raise exception 'Cannot invite to archived group'; end if;
  if v_group.approval_status is not null and v_group.approval_status <> 'approved' then
    raise exception 'Cannot invite to unapproved group';
  end if;

  if not exists (
    select 1 from group_members
    where group_id = p_group_id and user_id = v_caller_id and tenant_id = v_tenant_id
      and (status = 'approved' or status is null)
  ) then
    raise exception 'Only group members can send invites';
  end if;

  select * into v_invitee_prof
  from profiles
  where lower(email) = lower(p_email) and tenant_id = v_tenant_id
  limit 1;
  v_has_invitee := found;

  if v_has_invitee and v_invitee_prof.primary_role = 'employer' then
    raise exception 'Cannot invite employers to groups';
  end if;

  if v_has_invitee and v_group.alumni_only and v_invitee_prof.primary_role = 'student' then
    raise exception 'This group is alumni-only. Students cannot be invited.';
  end if;

  if v_has_invitee and exists (
    select 1 from group_members
    where group_id = p_group_id and user_id = v_invitee_prof.id and tenant_id = v_tenant_id
      and (status = 'approved' or status is null)
  ) then
    raise exception 'User is already a member of this group';
  end if;

  insert into group_invitations (
    group_id, inviter_id, invitee_id, invitee_email, status, tenant_id
  ) values (
    p_group_id, v_caller_id, case when v_has_invitee then v_invitee_prof.id else null end,
    lower(p_email), 'pending', v_tenant_id
  )
  on conflict (group_id, invitee_id)
    where invitee_id is not null and status = 'pending'
  do update set updated_at = now(), tenant_id = v_tenant_id
  returning id into v_invitation_id;

  if v_has_invitee then
    perform notify_validated(
      v_invitee_prof.id, 'group_invite_received', 'Group invitation',
      'You have been invited to join \"' || v_group.name || '\"',
      '/groups/' || p_group_id::text,
      jsonb_build_object('group_id', p_group_id::text, 'entity_type', 'group',
        'group_name', v_group.name, 'inviter_id', v_caller_id::text, 'audience', 'user')
    );
  end if;

  return v_invitation_id;
end;
$function$;

-- 17. record_support_search
CREATE OR REPLACE FUNCTION public.record_support_search(p_query text, p_page text DEFAULT NULL::text, p_module text DEFAULT NULL::text, p_results_count integer DEFAULT 0, p_clicked_article_id uuid DEFAULT NULL::uuid)
 RETURNS support_search_logs
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_user_id uuid := auth.uid();
  v_role text;
  v_redacted text;
  v_hash text;
  v_log support_search_logs;
  v_tenant uuid := current_tenant_id();
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'unauthenticated' USING ERRCODE = '28000';
  END IF;

  v_redacted := regexp_replace(
    left(coalesce(p_query, ''), 500),
    '[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\\.[a-zA-Z]{2,}',
    '[REDACTED_EMAIL]',
    'g'
  );

  v_hash := md5(lower(trim(coalesce(p_query, ''))));

  SELECT p.primary_role INTO v_role
  FROM profiles p
  WHERE p.id = v_user_id
    AND p.tenant_id = v_tenant;

  INSERT INTO support_search_logs (
    user_id, role_at_search, page, module,
    query_redacted, query_hash, results_count, clicked_article_id, tenant_id
  ) VALUES (
    v_user_id, v_role, p_page, p_module,
    v_redacted, v_hash, p_results_count, p_clicked_article_id, v_tenant
  )
  RETURNING * INTO v_log;

  RETURN v_log;
END;
$function$;

-- 18. search_support_articles
CREATE OR REPLACE FUNCTION public.search_support_articles(p_query text, p_module text DEFAULT NULL::text, p_limit integer DEFAULT 10)
 RETURNS TABLE(id uuid, slug text, title text, module text, snippet text, rank real)
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_user_id uuid := auth.uid();
  v_role text;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'unauthenticated' USING ERRCODE = '28000';
  END IF;

  IF p_limit > 50 THEN p_limit := 50; END IF;
  IF p_limit < 1 THEN p_limit := 1; END IF;

  -- Get user's role for allowed_roles filtering
  SELECT p.primary_role INTO v_role
  FROM profiles p
  WHERE p.id = v_user_id;

  RETURN QUERY
    SELECT
      a.id,
      a.slug,
      a.title,
      a.module,
      left(a.content, 200) AS snippet,
      coalesce(ts_rank(a.search_vector, plainto_tsquery('english', p_query)), 0)::real AS rank
    FROM support_articles a
    WHERE a.is_published = true
      AND (p_module IS NULL OR a.module = p_module)
      AND (a.allowed_roles = '{}' OR v_role = ANY(a.allowed_roles))
      AND (
        a.search_vector @@ plainto_tsquery('english', p_query)
        OR a.title ILIKE '%' || p_query || '%'
        OR a.content ILIKE '%' || p_query || '%'
      )
    ORDER BY rank DESC, a.sort_order ASC, a.created_at DESC
    LIMIT p_limit;
END;
$function$;
