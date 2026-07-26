-- 021x_groups_invite_approve_moderation_forge.sql
-- Invite, approval, and moderation RPCs for the public -> forge group migration.
-- Batch 3 of the groups subsystem migration.

SET search_path = forge, pg_temp;

-- -----------------------------------------------------------------------------
-- approve_group
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION forge.approve_group(p_group_id uuid)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = forge, pg_temp
AS $$
DECLARE
  v_caller_id uuid := auth.uid();
  v_group forge.groups%ROWTYPE;
BEGIN
  IF v_caller_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '42501';
  END IF;

  IF forge.app_role_of(v_caller_id) NOT IN ('admin', 'super_admin') THEN
    RAISE EXCEPTION 'Only site admins can approve groups' USING ERRCODE = '42501';
  END IF;

  SELECT * INTO v_group FROM forge.groups WHERE id = p_group_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Group not found' USING ERRCODE = 'P0001';
  END IF;

  UPDATE forge.groups
  SET is_approved = true, approval_status = 'approved'
  WHERE id = p_group_id;

  PERFORM forge.create_group_notification(
    v_group.created_by,
    'group_approved',
    'Group Approved',
    'Your group "' || v_group.name || '" has been approved!',
    p_group_id,
    NULL,
    '{}'::jsonb
  );

  PERFORM forge.log_group_action(p_group_id, 'group_approved', '{}'::jsonb);
END;
$$;

REVOKE ALL ON FUNCTION forge.approve_group(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION forge.approve_group(uuid) TO authenticated, service_role;

-- -----------------------------------------------------------------------------
-- reject_group
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION forge.reject_group(p_group_id uuid, p_reason text DEFAULT NULL::text)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = forge, pg_temp
AS $$
DECLARE
  v_caller_id uuid := auth.uid();
  v_group forge.groups%ROWTYPE;
BEGIN
  IF v_caller_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '42501';
  END IF;

  IF forge.app_role_of(v_caller_id) NOT IN ('admin', 'super_admin') THEN
    RAISE EXCEPTION 'Only site admins can reject groups' USING ERRCODE = '42501';
  END IF;

  SELECT * INTO v_group FROM forge.groups WHERE id = p_group_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Group not found' USING ERRCODE = 'P0001';
  END IF;

  UPDATE forge.groups
  SET is_approved = false, approval_status = 'rejected', rejection_reason = p_reason
  WHERE id = p_group_id;

  PERFORM forge.create_group_notification(
    v_group.created_by,
    'group_rejected',
    'Group Rejected',
    'Your group "' || v_group.name || '" was not approved.' || COALESCE(' Reason: ' || p_reason, ''),
    p_group_id,
    NULL,
    jsonb_build_object('reason', p_reason)
  );

  PERFORM forge.log_group_action(p_group_id, 'group_rejected', jsonb_build_object('reason', p_reason));
END;
$$;

REVOKE ALL ON FUNCTION forge.reject_group(uuid, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION forge.reject_group(uuid, text) TO authenticated, service_role;

-- -----------------------------------------------------------------------------
-- archive_group
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION forge.archive_group(p_group_id uuid, p_archived boolean DEFAULT true)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = forge, pg_temp
AS $$
DECLARE
  v_user_id uuid := auth.uid();
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '42501';
  END IF;

  IF NOT forge.is_group_admin(p_group_id, v_user_id) THEN
    RAISE EXCEPTION 'Only site admins or group admins can archive/unarchive a group' USING ERRCODE = 'P0001';
  END IF;

  IF p_archived THEN
    UPDATE forge.groups
    SET is_archived = true, archived_at = now(), updated_at = now()
    WHERE id = p_group_id;
  ELSE
    UPDATE forge.groups
    SET is_archived = false, archived_at = null, updated_at = now()
    WHERE id = p_group_id;
  END IF;

  PERFORM forge.log_group_action(
    p_group_id,
    CASE WHEN p_archived THEN 'group_archived' ELSE 'group_unarchived' END,
    jsonb_build_object('actor_id', v_user_id)
  );
END;
$$;

REVOKE ALL ON FUNCTION forge.archive_group(uuid, boolean) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION forge.archive_group(uuid, boolean) TO authenticated, service_role;

-- -----------------------------------------------------------------------------
-- set_group_admin_only_posts
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION forge.set_group_admin_only_posts(p_group_id uuid, p_on boolean)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = forge, pg_temp
AS $$
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '42501';
  END IF;

  IF NOT forge.can_manage_group(p_group_id, auth.uid()) THEN
    RAISE EXCEPTION 'Not authorized' USING ERRCODE = '42501';
  END IF;

  UPDATE forge.groups
  SET is_admin_only_posts = coalesce(p_on, false), updated_at = now()
  WHERE id = p_group_id;
END;
$$;

REVOKE ALL ON FUNCTION forge.set_group_admin_only_posts(uuid, boolean) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION forge.set_group_admin_only_posts(uuid, boolean) TO authenticated, service_role;

-- -----------------------------------------------------------------------------
-- set_group_alumni_only
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION forge.set_group_alumni_only(p_group_id uuid, p_on boolean)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = forge, pg_temp
AS $$
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '42501';
  END IF;

  IF NOT forge.can_manage_group(p_group_id, auth.uid()) THEN
    RAISE EXCEPTION 'Not authorized' USING ERRCODE = '42501';
  END IF;

  UPDATE forge.groups
  SET alumni_only = coalesce(p_on, false), updated_at = now()
  WHERE id = p_group_id;
END;
$$;

REVOKE ALL ON FUNCTION forge.set_group_alumni_only(uuid, boolean) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION forge.set_group_alumni_only(uuid, boolean) TO authenticated, service_role;

-- -----------------------------------------------------------------------------
-- update_group_avatar
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION forge.update_group_avatar(p_group_id uuid, p_url text)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = forge, pg_temp
AS $$
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '42501';
  END IF;

  IF NOT forge.can_manage_group(p_group_id, auth.uid()) THEN
    RAISE EXCEPTION 'Not authorized' USING ERRCODE = '42501';
  END IF;

  UPDATE forge.groups
  SET group_avatar_url = nullif(trim(p_url), ''),
      updated_at       = now()
  WHERE id = p_group_id;
END;
$$;

REVOKE ALL ON FUNCTION forge.update_group_avatar(uuid, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION forge.update_group_avatar(uuid, text) TO authenticated, service_role;

-- -----------------------------------------------------------------------------
-- delete_group_secure
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION forge.delete_group_secure(p_group_id uuid)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = forge, pg_temp
AS $$
DECLARE
  v_caller_id uuid := auth.uid();
  v_group forge.groups%ROWTYPE;
  v_member_count bigint;
BEGIN
  IF v_caller_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '42501';
  END IF;

  IF forge.app_role_of(v_caller_id) != 'super_admin' THEN
    RAISE EXCEPTION 'Only super admins can delete groups' USING ERRCODE = '42501';
  END IF;

  SELECT * INTO v_group FROM forge.groups WHERE id = p_group_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Group not found' USING ERRCODE = 'P0001';
  END IF;

  SELECT count(*) INTO v_member_count FROM forge.group_members WHERE group_id = p_group_id;

  PERFORM forge.log_group_action(
    p_group_id,
    'group_deleted',
    jsonb_build_object('group_name', v_group.name, 'member_count', v_member_count)
  );

  DELETE FROM forge.group_posts       WHERE group_id = p_group_id;
  DELETE FROM forge.group_polls       WHERE group_id = p_group_id;
  DELETE FROM forge.group_resources   WHERE group_id = p_group_id;
  DELETE FROM forge.group_documents   WHERE group_id = p_group_id;
  DELETE FROM forge.group_invitations WHERE group_id = p_group_id;
  DELETE FROM forge.group_memberships WHERE group_id = p_group_id;
  DELETE FROM forge.group_members     WHERE group_id = p_group_id;
  DELETE FROM forge.event_groups      WHERE group_id = p_group_id;
  DELETE FROM forge.groups            WHERE id       = p_group_id;
END;
$$;

REVOKE ALL ON FUNCTION forge.delete_group_secure(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION forge.delete_group_secure(uuid) TO authenticated, service_role;

-- -----------------------------------------------------------------------------
-- approve_group_member
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION forge.approve_group_member(p_group_id uuid, p_user_id uuid)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = forge, pg_temp
AS $$
DECLARE
  v_group_name text;
BEGIN
  IF NOT forge.can_manage_group(p_group_id, auth.uid()) THEN
    RAISE EXCEPTION 'Not permitted' USING ERRCODE = '42501';
  END IF;

  IF NOT EXISTS (SELECT 1 FROM forge.profiles WHERE id = p_user_id) THEN
    RAISE EXCEPTION 'User not found' USING ERRCODE = '22023';
  END IF;

  IF forge.is_employer(p_user_id) THEN
    RAISE EXCEPTION 'Employers cannot be group members' USING ERRCODE = '42501';
  END IF;

  SELECT name INTO v_group_name FROM forge.groups WHERE id = p_group_id;

  UPDATE forge.group_members
  SET status    = 'active',
      joined_at = now(),
      updated_at = now()
  WHERE group_id = p_group_id
    AND user_id  = p_user_id
    AND status   = 'pending';

  IF FOUND THEN
    PERFORM forge.create_group_notification_once(
      'group_membership_approved',
      p_user_id,
      p_group_id,
      auth.uid(),
      'Your request to join "' || COALESCE(v_group_name, 'this group') || '" has been approved.',
      'Join request approved',
      '/groups/' || p_group_id::text,
      NULL
    );
  END IF;
END;
$$;

REVOKE ALL ON FUNCTION forge.approve_group_member(uuid, uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION forge.approve_group_member(uuid, uuid) TO authenticated, service_role;

-- -----------------------------------------------------------------------------
-- reject_group_member
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION forge.reject_group_member(p_group_id uuid, p_user_id uuid)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = forge, pg_temp
AS $$
DECLARE
  v_group_name text;
BEGIN
  IF NOT forge.can_manage_group(p_group_id, auth.uid()) THEN
    RAISE EXCEPTION 'Not permitted' USING ERRCODE = '42501';
  END IF;

  SELECT name INTO v_group_name FROM forge.groups WHERE id = p_group_id;

  DELETE FROM forge.group_members
  WHERE group_id = p_group_id
    AND user_id  = p_user_id
    AND status   = 'pending';

  IF FOUND THEN
    PERFORM forge.create_group_notification_once(
      'group_membership_rejected',
      p_user_id,
      p_group_id,
      auth.uid(),
      'Your request to join "' || COALESCE(v_group_name, 'this group') || '" has been rejected.',
      'Join request rejected',
      '/groups/' || p_group_id::text,
      NULL
    );
  END IF;
END;
$$;

REVOKE ALL ON FUNCTION forge.reject_group_member(uuid, uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION forge.reject_group_member(uuid, uuid) TO authenticated, service_role;

-- -----------------------------------------------------------------------------
-- set_member_role
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION forge.set_member_role(p_group_id uuid, p_user_id uuid, p_role text)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = forge, pg_temp
AS $$
DECLARE
  v_caller_id uuid := auth.uid();
  v_old_role text;
  v_group_name text;
  v_admin_count bigint;
BEGIN
  IF v_caller_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '42501';
  END IF;

  IF NOT (forge.is_group_admin(p_group_id, v_caller_id) OR forge.is_platform_admin(v_caller_id)) THEN
    RAISE EXCEPTION 'Not authorized' USING ERRCODE = '42501';
  END IF;

  IF p_role NOT IN ('admin', 'moderator', 'member') THEN
    RAISE EXCEPTION 'Invalid group role: %', p_role USING ERRCODE = 'P0001';
  END IF;

  SELECT role INTO v_old_role FROM forge.group_members
  WHERE group_id = p_group_id AND user_id = p_user_id;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Target user is not a member' USING ERRCODE = 'P0001';
  END IF;

  IF v_old_role = 'admin' AND p_role <> 'admin' THEN
    SELECT count(*) INTO v_admin_count
    FROM forge.group_members
    WHERE group_id = p_group_id
      AND role = 'admin'
      AND status = 'active';

    IF v_admin_count <= 1 THEN
      RAISE EXCEPTION 'Cannot demote last admin' USING ERRCODE = 'P0001';
    END IF;
  END IF;

  UPDATE forge.group_members
  SET role = p_role, updated_at = now()
  WHERE group_id = p_group_id AND user_id = p_user_id;

  IF v_old_role <> 'admin' AND p_role = 'admin' THEN
    SELECT name INTO v_group_name FROM forge.groups WHERE id = p_group_id;
    PERFORM forge.create_group_notification_once(
      'group',
      p_user_id,
      p_group_id,
      v_caller_id,
      'You have been promoted to group admin for "' || COALESCE(v_group_name, 'this group') || '" .',
      'Promoted to group admin',
      '/groups/' || p_group_id::text || '/manage',
      300
    );
  END IF;

  IF v_old_role <> 'moderator' AND p_role = 'moderator' THEN
    SELECT name INTO v_group_name FROM forge.groups WHERE id = p_group_id;
    PERFORM forge.create_group_notification_once(
      'group',
      p_user_id,
      p_group_id,
      v_caller_id,
      'You have been appointed as moderator for "' || COALESCE(v_group_name, 'this group') || '" .',
      'Appointed moderator',
      '/groups/' || p_group_id::text,
      300
    );
  END IF;
END;
$$;

REVOKE ALL ON FUNCTION forge.set_member_role(uuid, uuid, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION forge.set_member_role(uuid, uuid, text) TO authenticated, service_role;

-- -----------------------------------------------------------------------------
-- remove_member
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION forge.remove_member(p_group_id uuid, p_user_id uuid)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = forge, pg_temp
AS $$
DECLARE
  v_group_name text;
  v_admin_count bigint;
  v_target_role text;
BEGIN
  IF NOT forge.can_manage_group(p_group_id, auth.uid()) THEN
    RAISE EXCEPTION 'Not permitted' USING ERRCODE = '42501';
  END IF;

  IF p_user_id = auth.uid() THEN
    RAISE EXCEPTION 'Use leave_group to remove yourself' USING ERRCODE = '22023';
  END IF;

  SELECT name INTO v_group_name FROM forge.groups WHERE id = p_group_id;

  -- Prevent removing the last active admin
  SELECT role INTO v_target_role FROM forge.group_members
  WHERE group_id = p_group_id AND user_id = p_user_id;

  IF v_target_role = 'admin' THEN
    SELECT count(*) INTO v_admin_count
    FROM forge.group_members
    WHERE group_id = p_group_id
      AND role = 'admin'
      AND status = 'active';

    IF v_admin_count <= 1 THEN
      RAISE EXCEPTION 'Cannot remove the last admin' USING ERRCODE = 'P0001';
    END IF;
  END IF;

  DELETE FROM forge.group_members
  WHERE group_id = p_group_id
    AND user_id  = p_user_id;

  IF FOUND THEN
    PERFORM forge.create_group_notification_once(
      'group_membership_rejected',
      p_user_id,
      p_group_id,
      auth.uid(),
      'Your membership in "' || COALESCE(v_group_name, 'this group') || '" has been removed by a group admin.',
      'Membership removed',
      '/groups/' || p_group_id::text,
      NULL
    );
  END IF;
END;
$$;

REVOKE ALL ON FUNCTION forge.remove_member(uuid, uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION forge.remove_member(uuid, uuid) TO authenticated, service_role;

-- -----------------------------------------------------------------------------
-- list_pending_members
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION forge.list_pending_members(p_group_id uuid)
RETURNS TABLE(user_id uuid, requested_at timestamptz, full_name text, avatar_url text)
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path = forge, pg_temp
AS $$
  SELECT
    m.user_id,
    m.created_at AS requested_at,
    p.full_name,
    p.avatar_url
  FROM forge.group_members m
  JOIN forge.profiles p ON p.id = m.user_id
  WHERE m.group_id = p_group_id
    AND m.status  = 'pending'
    AND forge.can_manage_group(p_group_id, auth.uid());
$$;

REVOKE ALL ON FUNCTION forge.list_pending_members(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION forge.list_pending_members(uuid) TO authenticated, service_role;

-- -----------------------------------------------------------------------------
-- cancel_group_join_request
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION forge.cancel_group_join_request(p_group_id uuid)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = forge, pg_temp
AS $$
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '42501';
  END IF;

  DELETE FROM forge.group_members
  WHERE group_id = p_group_id
    AND user_id  = auth.uid()
    AND status   = 'pending';
END;
$$;

REVOKE ALL ON FUNCTION forge.cancel_group_join_request(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION forge.cancel_group_join_request(uuid) TO authenticated, service_role;

-- -----------------------------------------------------------------------------
-- invite_member_by_email
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION forge.invite_member_by_email(p_group_id uuid, p_email text)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = forge, pg_temp
AS $$
DECLARE
  v_caller_id     uuid := auth.uid();
  v_group         forge.groups%ROWTYPE;
  v_invitee_prof  forge.profiles%ROWTYPE;
  v_invitation_id uuid;
  v_has_invitee   boolean := false;
  v_email_hash    text := md5(lower(coalesce(p_email, '')));
BEGIN
  IF v_caller_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '42501';
  END IF;

  PERFORM forge.increment_group_rate_limit('group_invite_global', 20, '1 day');
  PERFORM forge.increment_group_rate_limit('group_invite_group_' || p_group_id::text, 20, '1 day');
  PERFORM forge.increment_group_rate_limit('group_invite_email_' || v_email_hash, 3, '1 day');

  IF forge.app_role_of(v_caller_id) = 'employer' THEN
    RAISE EXCEPTION 'Employers cannot send group invites' USING ERRCODE = '42501';
  END IF;

  SELECT * INTO v_group FROM forge.groups WHERE id = p_group_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Group not found' USING ERRCODE = 'P0001';
  END IF;
  IF v_group.is_archived THEN
    RAISE EXCEPTION 'Cannot invite to archived group' USING ERRCODE = 'P0001';
  END IF;
  IF v_group.approval_status IS NOT NULL AND v_group.approval_status <> 'approved' THEN
    RAISE EXCEPTION 'Cannot invite to unapproved group' USING ERRCODE = 'P0001';
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM forge.group_members
    WHERE group_id = p_group_id AND user_id = v_caller_id
  ) THEN
    RAISE EXCEPTION 'Only group members can send invites' USING ERRCODE = '42501';
  END IF;

  SELECT * INTO v_invitee_prof
  FROM forge.profiles
  WHERE lower(email) = lower(p_email)
  LIMIT 1;
  v_has_invitee := FOUND;

  IF v_has_invitee AND forge.app_role_of(v_invitee_prof.id) = 'employer' THEN
    RAISE EXCEPTION 'Cannot invite employers to groups' USING ERRCODE = '42501';
  END IF;

  IF v_has_invitee AND v_group.alumni_only AND forge.app_role_of(v_invitee_prof.id) = 'student' THEN
    RAISE EXCEPTION 'This group is alumni-only. Students cannot be invited.' USING ERRCODE = '42501';
  END IF;

  IF v_has_invitee AND EXISTS (
    SELECT 1 FROM forge.group_members
    WHERE group_id = p_group_id AND user_id = v_invitee_prof.id AND status = 'active'
  ) THEN
    RAISE EXCEPTION 'User is already a member of this group' USING ERRCODE = 'P0001';
  END IF;

  INSERT INTO forge.group_invitations (
    group_id,
    email,
    invited_by,
    role,
    status
  )
  VALUES (
    p_group_id,
    lower(p_email),
    v_caller_id,
    'member',
    'pending'
  )
  ON CONFLICT (group_id, email)
  DO UPDATE SET
    status     = CASE WHEN forge.group_invitations.status IN ('rejected', 'revoked') THEN 'pending' ELSE forge.group_invitations.status END,
    updated_at = now()
  WHERE forge.group_invitations.status <> 'accepted'
  RETURNING id INTO v_invitation_id;

  IF v_has_invitee THEN
    PERFORM forge.notify_user(
      v_invitee_prof.id,
      'group_invite_received',
      'Group invitation',
      'You have been invited to join "' || v_group.name || '"',
      '/groups/' || p_group_id::text,
      jsonb_build_object(
        'group_id', p_group_id::text,
        'entity_type', 'group',
        'group_name', v_group.name,
        'inviter_id', v_caller_id::text,
        'audience', 'user'
      )
    );
  END IF;

  RETURN v_invitation_id;
END;
$$;

REVOKE ALL ON FUNCTION forge.invite_member_by_email(uuid, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION forge.invite_member_by_email(uuid, text) TO authenticated, service_role;

-- -----------------------------------------------------------------------------
-- accept_group_invite
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION forge.accept_group_invite(
  p_invite_id uuid DEFAULT NULL::uuid,
  p_group_id uuid DEFAULT NULL::uuid
)
RETURNS text
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = forge, pg_temp
AS $$
DECLARE
  v_caller_id   uuid := auth.uid();
  v_caller_email text;
  v_invite      forge.group_invitations%ROWTYPE;
  v_group       forge.groups%ROWTYPE;
BEGIN
  IF v_caller_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '42501';
  END IF;

  SELECT email INTO v_caller_email FROM forge.profiles WHERE id = v_caller_id;

  IF p_invite_id IS NOT NULL THEN
    SELECT * INTO v_invite
    FROM forge.group_invitations
    WHERE id = p_invite_id
      AND email = lower(v_caller_email)
      AND status = 'pending';
  ELSIF p_group_id IS NOT NULL THEN
    SELECT * INTO v_invite
    FROM forge.group_invitations
    WHERE group_id = p_group_id
      AND email = lower(v_caller_email)
      AND status = 'pending'
    ORDER BY created_at DESC
    LIMIT 1;
  ELSE
    RAISE EXCEPTION 'Must provide invite_id or group_id' USING ERRCODE = 'P0001';
  END IF;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'No pending invite found' USING ERRCODE = 'P0001';
  END IF;

  SELECT * INTO v_group FROM forge.groups WHERE id = v_invite.group_id;
  IF NOT FOUND OR v_group.is_archived THEN
    RAISE EXCEPTION 'Group is no longer available' USING ERRCODE = 'P0001';
  END IF;

  UPDATE forge.group_invitations
  SET status = 'accepted', updated_at = now()
  WHERE id = v_invite.id;

  INSERT INTO forge.group_members (group_id, user_id, role, status, joined_at, created_at, updated_at)
  VALUES (v_invite.group_id, v_caller_id, COALESCE(v_invite.role, 'member'), 'active', now(), now(), now())
  ON CONFLICT (group_id, user_id)
  DO UPDATE SET
    role      = EXCLUDED.role,
    status    = 'active',
    joined_at = now(),
    updated_at = now();

  PERFORM forge.create_group_notification(
    v_invite.invited_by,
    'group_invite_accepted',
    'Invite Accepted',
    'Your invitation to "' || v_group.name || '" was accepted',
    v_invite.group_id,
    '/groups/' || v_invite.group_id::text,
    jsonb_build_object('invitee_id', v_caller_id)
  );

  PERFORM forge.log_group_action(v_invite.group_id, 'invite_accepted', jsonb_build_object('invite_id', v_invite.id));

  RETURN 'accepted';
END;
$$;

REVOKE ALL ON FUNCTION forge.accept_group_invite(uuid, uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION forge.accept_group_invite(uuid, uuid) TO authenticated, service_role;

-- -----------------------------------------------------------------------------
-- reject_group_invite
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION forge.reject_group_invite(
  p_invite_id uuid DEFAULT NULL::uuid,
  p_group_id uuid DEFAULT NULL::uuid
)
RETURNS text
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = forge, pg_temp
AS $$
DECLARE
  v_caller_id   uuid := auth.uid();
  v_caller_email text;
  v_invite      forge.group_invitations%ROWTYPE;
BEGIN
  IF v_caller_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '42501';
  END IF;

  SELECT email INTO v_caller_email FROM forge.profiles WHERE id = v_caller_id;

  IF p_invite_id IS NOT NULL THEN
    SELECT * INTO v_invite
    FROM forge.group_invitations
    WHERE id = p_invite_id
      AND email = lower(v_caller_email)
      AND status = 'pending';
  ELSIF p_group_id IS NOT NULL THEN
    SELECT * INTO v_invite
    FROM forge.group_invitations
    WHERE group_id = p_group_id
      AND email = lower(v_caller_email)
      AND status = 'pending'
    ORDER BY created_at DESC
    LIMIT 1;
  ELSE
    RAISE EXCEPTION 'Must provide invite_id or group_id' USING ERRCODE = 'P0001';
  END IF;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'No pending invite found' USING ERRCODE = 'P0001';
  END IF;

  UPDATE forge.group_invitations
  SET status = 'rejected', updated_at = now()
  WHERE id = v_invite.id;

  PERFORM forge.log_group_action(v_invite.group_id, 'invite_rejected', jsonb_build_object('invite_id', v_invite.id));

  RETURN 'rejected';
END;
$$;

REVOKE ALL ON FUNCTION forge.reject_group_invite(uuid, uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION forge.reject_group_invite(uuid, uuid) TO authenticated, service_role;

-- -----------------------------------------------------------------------------
-- cancel_group_invite
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION forge.cancel_group_invite(p_invite_id uuid)
RETURNS text
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = forge, pg_temp
AS $$
DECLARE
  v_caller_id uuid := auth.uid();
  v_invite    forge.group_invitations%ROWTYPE;
BEGIN
  IF v_caller_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '42501';
  END IF;

  SELECT * INTO v_invite
  FROM forge.group_invitations
  WHERE id = p_invite_id
    AND status = 'pending';

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Invite not found or already processed' USING ERRCODE = 'P0001';
  END IF;

  IF v_invite.invited_by <> v_caller_id AND NOT forge.is_group_admin(v_invite.group_id, v_caller_id) THEN
    RAISE EXCEPTION 'Only the inviter or a group admin can cancel this invite' USING ERRCODE = '42501';
  END IF;

  UPDATE forge.group_invitations
  SET status = 'revoked', updated_at = now()
  WHERE id = p_invite_id;

  RETURN 'revoked';
END;
$$;

REVOKE ALL ON FUNCTION forge.cancel_group_invite(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION forge.cancel_group_invite(uuid) TO authenticated, service_role;

-- -----------------------------------------------------------------------------
-- log_group_audit_event
-- Compatibility shim used by resolveGroupReport until the reports table is
-- fully migrated. Wraps log_group_action and merges actor_id into details.
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION forge.log_group_audit_event(
  p_group_id uuid,
  p_actor_id uuid,
  p_action text,
  p_details jsonb DEFAULT '{}'::jsonb
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = forge, pg_temp
AS $$
BEGIN
  PERFORM forge.log_group_action(
    p_group_id,
    p_action,
    jsonb_build_object('actor_id', p_actor_id) || COALESCE(p_details, '{}'::jsonb)
  );
END;
$$;

REVOKE ALL ON FUNCTION forge.log_group_audit_event(uuid, uuid, text, jsonb) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION forge.log_group_audit_event(uuid, uuid, text, jsonb) TO authenticated, service_role;
