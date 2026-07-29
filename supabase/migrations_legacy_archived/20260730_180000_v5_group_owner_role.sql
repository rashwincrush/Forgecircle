BEGIN;

-- 1. Allow 'owner' as a group member role.
ALTER TABLE public.group_members
  DROP CONSTRAINT IF EXISTS group_members_role_check;

ALTER TABLE public.group_members
  ADD CONSTRAINT group_members_role_check
  CHECK (role = ANY (ARRAY['owner'::text, 'admin'::text, 'moderator'::text, 'member'::text]));

-- 2. Promote existing group creators from 'admin' to 'owner'.
UPDATE public.group_members gm
SET role = 'owner',
    updated_at = now()
FROM public.groups g
WHERE gm.group_id = g.id
  AND gm.user_id = g.created_by
  AND gm.role = 'admin';

-- 3. group admin check now includes owners.
CREATE OR REPLACE FUNCTION public.is_group_admin(p_group_id uuid, p_user_id uuid DEFAULT auth.uid())
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
  SELECT is_platform_admin(p_user_id)
      OR EXISTS (
        SELECT 1
        FROM group_members m
        WHERE m.group_id = p_group_id
          AND m.user_id  = p_user_id
          AND m.role     IN ('owner', 'admin')
          AND m.status   = 'active'
          AND m.tenant_id = current_tenant_id()
      );
$$;

-- 4. set_member_role allows owner and protects the last owner.
CREATE OR REPLACE FUNCTION public.set_member_role(p_group_id uuid, p_user_id uuid, p_role text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
DECLARE
  v_caller_id   uuid := auth.uid();
  v_is_owner    boolean := false;
  v_is_admin    boolean := false;
  v_old_role    text;
  v_group_name  text;
  v_owner_count bigint;
  v_tenant      uuid := current_tenant_id();
BEGIN
  IF v_caller_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '42501';
  END IF;

  v_is_owner := is_platform_admin(v_caller_id) OR EXISTS (
    SELECT 1 FROM group_members
    WHERE group_id = p_group_id AND user_id = v_caller_id
      AND role = 'owner' AND (status = 'active' OR status IS NULL) AND tenant_id = v_tenant
  );

  v_is_admin := is_group_admin(p_group_id, v_caller_id) OR is_platform_admin(v_caller_id);

  IF p_role = 'owner' AND NOT v_is_owner THEN
    RAISE EXCEPTION 'Only group owners can assign the owner role' USING ERRCODE = '42501';
  END IF;

  IF NOT v_is_admin THEN
    RAISE EXCEPTION 'Not authorized' USING ERRCODE = '42501';
  END IF;

  IF p_role NOT IN ('owner', 'admin', 'moderator', 'member') THEN
    RAISE EXCEPTION 'Invalid group role: %', p_role USING ERRCODE = 'P0001';
  END IF;

  SELECT role INTO v_old_role FROM group_members
  WHERE group_id = p_group_id AND user_id = p_user_id AND tenant_id = v_tenant;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Target user is not a member' USING ERRCODE = 'P0001';
  END IF;

  IF v_old_role = 'owner' AND p_role <> 'owner' THEN
    SELECT COUNT(*) INTO v_owner_count FROM group_members
    WHERE group_id = p_group_id AND role = 'owner'
      AND (status = 'active' OR status IS NULL) AND tenant_id = v_tenant;
    IF v_owner_count <= 1 THEN
      RAISE EXCEPTION 'Cannot demote the last owner' USING ERRCODE = 'P0001';
    END IF;
  END IF;

  UPDATE group_members
  SET role = p_role, updated_at = now()
  WHERE group_id = p_group_id AND user_id = p_user_id AND tenant_id = v_tenant;

  IF v_old_role <> 'owner' AND p_role = 'owner' THEN
    SELECT name INTO v_group_name FROM groups WHERE id = p_group_id AND tenant_id = v_tenant;
    PERFORM create_group_notification_once('group', p_user_id, p_group_id, v_caller_id,
      'You have been promoted to group owner for "' || COALESCE(v_group_name, 'this group') || '" .',
      'Promoted to group owner', '/groups/' || p_group_id::text || '/manage', 300);
  ELSIF v_old_role <> 'admin' AND p_role = 'admin' THEN
    SELECT name INTO v_group_name FROM groups WHERE id = p_group_id AND tenant_id = v_tenant;
    PERFORM create_group_notification_once('group', p_user_id, p_group_id, v_caller_id,
      'You have been promoted to group admin for "' || COALESCE(v_group_name, 'this group') || '" .',
      'Promoted to group admin', '/groups/' || p_group_id::text || '/manage', 300);
  END IF;

  IF v_old_role <> 'moderator' AND p_role = 'moderator' THEN
    SELECT name INTO v_group_name FROM groups WHERE id = p_group_id AND tenant_id = v_tenant;
    PERFORM create_group_notification_once('group', p_user_id, p_group_id, v_caller_id,
      'You have been appointed as moderator for "' || COALESCE(v_group_name, 'this group') || '" .',
      'Appointed moderator', '/groups/' || p_group_id::text, 300);
  END IF;
END;
$$;

-- 5. archive_group recognizes owners.
CREATE OR REPLACE FUNCTION public.archive_group(p_group_id uuid, p_archived boolean DEFAULT true)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
DECLARE
  v_user_id uuid := auth.uid(); v_role_text text;
  v_is_platform_admin boolean := false; v_is_group_admin boolean := false; v_ttl_remaining int;
  v_tenant_id uuid := current_tenant_id();
BEGIN
  IF v_user_id IS NULL THEN RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '42501'; END IF;
  SELECT role::text INTO v_role_text FROM profiles WHERE id = v_user_id AND tenant_id = v_tenant_id;
  IF v_role_text IN ('admin', 'super_admin') THEN v_is_platform_admin := true; END IF;
  SELECT EXISTS (
    SELECT 1 FROM group_members gm WHERE gm.group_id = p_group_id
      AND gm.user_id = v_user_id AND gm.role IN ('owner', 'admin')
      AND (gm.status = 'active' OR gm.status IS NULL) AND gm.tenant_id = v_tenant_id
  ) INTO v_is_group_admin;
  IF NOT (v_is_platform_admin OR v_is_group_admin) THEN
    RAISE EXCEPTION 'Only site admins or group admins can archive/unarchive a group' USING ERRCODE = 'P0001';
  END IF;
  IF p_archived THEN
    SELECT COALESCE(archive_ttl_days, 30) INTO v_ttl_remaining FROM groups WHERE id = p_group_id AND tenant_id = v_tenant_id;
    UPDATE groups SET is_archived = true, archived_at = now(), archive_ttl_days = v_ttl_remaining,
      unarchived_at = null, updated_at = now() WHERE id = p_group_id AND tenant_id = v_tenant_id;
  ELSE
    SELECT GREATEST(0, archive_ttl_days - GREATEST(0, EXTRACT(DAY FROM (now() - archived_at))::int))
    INTO v_ttl_remaining FROM groups WHERE id = p_group_id AND tenant_id = v_tenant_id;
    UPDATE groups SET is_archived = false, archived_at = null, archive_ttl_days = v_ttl_remaining,
      unarchived_at = now(), updated_at = now() WHERE id = p_group_id AND tenant_id = v_tenant_id;
  END IF;
  BEGIN PERFORM log_group_action(p_group_id, CASE WHEN p_archived THEN 'group_archived' ELSE 'group_unarchived' END,
    jsonb_build_object('actor_id', v_user_id, 'ttl_remaining', v_ttl_remaining));
  EXCEPTION WHEN undefined_function THEN NULL; END;
END;
$$;

-- 6. cancel_group_invite recognizes owners.
CREATE OR REPLACE FUNCTION public.cancel_group_invite(p_invite_id uuid)
 RETURNS text
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
DECLARE
  v_caller_id uuid := auth.uid();
  v_invite    group_invitations%ROWTYPE;
  v_tenant_id uuid := current_tenant_id();
BEGIN
  IF v_caller_id IS NULL THEN RAISE EXCEPTION 'Not authenticated'; END IF;

  SELECT * INTO v_invite FROM group_invitations
  WHERE id = p_invite_id AND status = 'pending' AND tenant_id = v_tenant_id;

  IF NOT FOUND THEN RAISE EXCEPTION 'Invite not found or already processed'; END IF;

  IF v_invite.inviter_id <> v_caller_id THEN
    IF NOT EXISTS (
      SELECT 1 FROM group_members
      WHERE group_id = v_invite.group_id AND user_id = v_caller_id
        AND role IN ('owner', 'admin') AND tenant_id = v_tenant_id
    ) THEN
      RAISE EXCEPTION 'Only the inviter or a group admin can cancel this invite';
    END IF;
  END IF;

  UPDATE group_invitations SET status = 'cancelled', updated_at = now()
  WHERE id = p_invite_id AND tenant_id = v_tenant_id;

  RETURN 'cancelled';
END;
$$;

-- 7. create_report notifies owners as well as admins/moderators.
CREATE OR REPLACE FUNCTION public.create_report(p_source text, p_target_user_id uuid, p_reason text, p_details text DEFAULT NULL::text, p_dm_message_id uuid DEFAULT NULL::uuid, p_group_post_id uuid DEFAULT NULL::uuid, p_group_id uuid DEFAULT NULL::uuid, p_screenshot_path text DEFAULT NULL::text)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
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
  FROM profiles p WHERE p.role IN ('admin', 'super_admin') AND p.is_active = true AND COALESCE(p.is_deleted, false) = false AND p.tenant_id = v_tenant_id;

  IF p_source = 'group_post' AND p_group_id IS NOT NULL THEN
    FOR v_group_admin IN SELECT gm.user_id FROM group_members gm WHERE gm.group_id = p_group_id AND gm.role IN ('owner', 'admin', 'moderator') AND (gm.status = 'active' OR gm.status IS NULL) AND gm.tenant_id = v_tenant_id LOOP
      IF NOT EXISTS (SELECT 1 FROM profiles WHERE id = v_group_admin.user_id AND role IN ('admin', 'super_admin') AND tenant_id = v_tenant_id) THEN
        INSERT INTO notifications (recipient_id, type, type_enum, module, title, body, message, metadata, tenant_id)
        VALUES (v_group_admin.user_id, 'moderation_reported', 'moderation_reported'::notification_type_enum, 'moderation'::notification_module,
          'Report in your group', 'A post in your group was reported for: ' || p_reason, 'A post in your group was reported for: ' || p_reason,
          jsonb_build_object('report_id', v_report_id, 'source', p_source, 'group_id', p_group_id, 'reason', p_reason), v_tenant_id);
      END IF;
    END LOOP;
  END IF;
  RETURN v_report_id;
END;
$$;

COMMIT;
