BEGIN;

-- 1. Drop the legacy status check so we can migrate values freely.
ALTER TABLE public.group_members
  DROP CONSTRAINT IF EXISTS group_members_status_check;

-- 2. Set the default for new group members to 'approved'.
ALTER TABLE public.group_members
  ALTER COLUMN status SET DEFAULT 'approved';

-- 3. Migrate existing data. Active and NULL members are treated as approved;
--    legacy 'left' and 'removed' become 'rejected'; unknown values fall back.
UPDATE public.group_members
SET status = CASE
  WHEN status = 'active' OR status IS NULL THEN 'approved'
  WHEN status = 'pending' THEN 'pending'
  WHEN status = 'rejected' THEN 'rejected'
  WHEN status IN ('left', 'removed') THEN 'rejected'
  ELSE 'rejected'
END;

-- 4. Canonical group member statuses: pending, approved, rejected.
ALTER TABLE public.group_members
  ADD CONSTRAINT group_members_status_check
  CHECK (status IS NULL OR status = ANY (ARRAY['pending'::text, 'approved'::text, 'rejected'::text]));

-- 3. Recreate every public function that touches group_members and status,
--    canonicalizing 'active' to 'approved' and making sure inserts/updates
--    set an explicit status.
DO $$
DECLARE
  r record;
  v_def text;
  v_newdef text;
BEGIN
  FOR r IN
    SELECT p.oid, p.proname, pg_get_functiondef(p.oid) AS def
    FROM pg_proc p
    JOIN pg_namespace n ON n.oid = p.pronamespace
    WHERE n.nspname = 'public'
      AND p.prokind = 'f'
      AND (
        pg_get_functiondef(p.oid) ~ 'group_members'
        OR pg_get_functiondef(p.oid) ~ 'is_group_admin'
        OR pg_get_functiondef(p.oid) ~ 'is_group_moderator'
        OR pg_get_functiondef(p.oid) ~ 'is_member_of_group'
      )
  LOOP
    v_def := r.def;
    v_newdef := v_def;

    -- Only touch functions whose body actually concerns group membership status.
    IF v_newdef !~ 'group_members' THEN
      CONTINUE;
    END IF;

    -- Canonicalize active -> approved in comparisons and assignments.
    v_newdef := regexp_replace(v_newdef, 'status\s*=\s*''active''', 'status = ''approved''', 'g');

    -- join_group: public join should result in approved status.
    v_newdef := replace(v_newdef, '''member'', ''active'', now()', '''member'', ''approved'', now()');
    v_newdef := replace(v_newdef, 'do update set status = ''active'', joined_at', 'do update set status = ''approved'', joined_at');
    v_newdef := replace(v_newdef, 'do update set status = ''active'' , joined_at', 'do update set status = ''approved'' , joined_at');

    -- create_group_and_add_admin: creator starts as approved.
    v_newdef := replace(v_newdef,
      'INSERT INTO group_members (group_id, user_id, role, joined_at, tenant_id)',
      'INSERT INTO group_members (group_id, user_id, role, status, joined_at, tenant_id)');
    v_newdef := replace(v_newdef,
      'VALUES (v_group_id, v_user_id, ''admin'', now(), v_tenant_id)',
      'VALUES (v_group_id, v_user_id, ''admin'', ''approved'', now(), v_tenant_id)');
    v_newdef := replace(v_newdef,
      'SET role = EXCLUDED.role, joined_at = EXCLUDED.joined_at, tenant_id = EXCLUDED.tenant_id',
      'SET role = EXCLUDED.role, status = ''approved'', joined_at = EXCLUDED.joined_at, tenant_id = EXCLUDED.tenant_id');

    -- accept_group_invite: accepted invitees are approved members.
    v_newdef := replace(v_newdef,
      'INSERT INTO group_members (group_id, user_id, role, tenant_id)',
      'INSERT INTO group_members (group_id, user_id, role, status, tenant_id)');
    v_newdef := replace(v_newdef,
      'VALUES (p_group_id, v_caller_id, ''member'', v_tenant_id)',
      'VALUES (p_group_id, v_caller_id, ''member'', ''approved'', v_tenant_id)');
    v_newdef := replace(v_newdef,
      'VALUES (v_invite.group_id, v_caller_id, ''member'', v_tenant_id)',
      'VALUES (v_invite.group_id, v_caller_id, ''member'', ''approved'', v_tenant_id)');
    v_newdef := replace(v_newdef,
      'ON CONFLICT (group_id, user_id) DO UPDATE SET tenant_id = v_tenant_id',
      'ON CONFLICT (group_id, user_id) DO UPDATE SET status = ''approved'', tenant_id = v_tenant_id');

    -- list_groups_for_current_user*: only count approved members as "members".
    v_newdef := regexp_replace(v_newdef,
      'AND\s+gm\.user_id\s*=\s*auth\.uid\(\)\s*',
      'AND gm.user_id  = auth.uid() AND (gm.status = ''approved'' OR gm.status IS NULL) ', 'g');

    -- list_pending_members already filters status = 'pending'.
    -- reject_group_member already sets status = 'rejected'.

    EXECUTE v_newdef;
  END LOOP;
END;
$$;

-- 4. Lock down the recreated SECURITY DEFINER group helpers from anon/PUBLIC.
REVOKE EXECUTE ON FUNCTION public.approve_group_member(uuid, uuid) FROM anon, PUBLIC;
REVOKE EXECUTE ON FUNCTION public.archive_group(uuid, boolean) FROM anon, PUBLIC;
REVOKE EXECUTE ON FUNCTION public.cancel_group_invite(uuid) FROM anon, PUBLIC;
REVOKE EXECUTE ON FUNCTION public.create_group_and_add_admin(text, boolean, text, text[]) FROM anon, PUBLIC;
REVOKE EXECUTE ON FUNCTION public.create_report(text, uuid, text, text, uuid, uuid, uuid, text) FROM anon, PUBLIC;
REVOKE EXECUTE ON FUNCTION public.is_group_admin(uuid, uuid) FROM anon, PUBLIC;
REVOKE EXECUTE ON FUNCTION public.is_group_moderator(uuid, uuid) FROM anon, PUBLIC;
REVOKE EXECUTE ON FUNCTION public.is_member_of_group(uuid, uuid) FROM anon, PUBLIC;
REVOKE EXECUTE ON FUNCTION public.join_group(uuid) FROM anon, PUBLIC;
REVOKE EXECUTE ON FUNCTION public.reject_group_member(uuid, uuid) FROM anon, PUBLIC;
REVOKE EXECUTE ON FUNCTION public.set_member_role(uuid, uuid, text) FROM anon, PUBLIC;
REVOKE EXECUTE ON FUNCTION public.accept_group_invite(uuid) FROM anon, PUBLIC;
REVOKE EXECUTE ON FUNCTION public.accept_group_invite(uuid, uuid) FROM anon, PUBLIC;

-- 5. Tighten invite/cancel helpers so only approved members can send/cancel invites.
CREATE OR REPLACE FUNCTION public.invite_member_by_email(p_group_id uuid, p_email text)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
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

  select role into v_caller_role from profiles where id = v_caller_id and tenant_id = v_tenant_id;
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

  if v_has_invitee and v_invitee_prof.role = 'employer' then
    raise exception 'Cannot invite employers to groups';
  end if;

  if v_has_invitee and v_group.alumni_only and v_invitee_prof.role = 'student' then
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
$$;

CREATE OR REPLACE FUNCTION public.send_group_invite(p_group_id uuid, p_invitee_email text DEFAULT NULL::text, p_invitee_id uuid DEFAULT NULL::uuid)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
DECLARE
  v_caller_id UUID := auth.uid();
  v_caller_tenant_role TEXT;
  v_group RECORD;
  v_invitee_tenant_role TEXT;
  v_invite_id UUID;
  v_actual_invitee_id UUID;
BEGIN
  IF v_caller_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated';
  END IF;

  SELECT tm.tenant_role::text INTO v_caller_tenant_role
  FROM tenant_memberships tm
  WHERE tm.user_id = v_caller_id
    AND tm.tenant_id = current_tenant_id()
    AND tm.is_active = true;

  IF v_caller_tenant_role = 'employer' THEN
    RAISE EXCEPTION 'Employers cannot send group invites';
  END IF;

  IF NOT check_group_rate_limit('invite', 20) THEN
    RAISE EXCEPTION 'Rate limit exceeded. Please try again later.';
  END IF;

  SELECT * INTO v_group
  FROM groups
  WHERE id = p_group_id
    AND tenant_id = current_tenant_id();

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
    SELECT 1 FROM group_members
    WHERE group_id = p_group_id
      AND user_id = v_caller_id
      AND tenant_id = current_tenant_id()
      AND (status = 'approved' OR status IS NULL)
  ) THEN
    RAISE EXCEPTION 'Only group members can send invites';
  END IF;

  IF p_invitee_id IS NOT NULL THEN
    v_actual_invitee_id := p_invitee_id;
  ELSIF p_invitee_email IS NOT NULL THEN
    SELECT id INTO v_actual_invitee_id
    FROM profiles
    WHERE lower(email) = lower(p_invitee_email)
      AND tenant_id = current_tenant_id();
  ELSE
    RAISE EXCEPTION 'Must provide invitee_id or invitee_email';
  END IF;

  IF v_actual_invitee_id IS NOT NULL THEN
    SELECT tm.tenant_role::text INTO v_invitee_tenant_role
    FROM tenant_memberships tm
    WHERE tm.user_id = v_actual_invitee_id
      AND tm.tenant_id = current_tenant_id()
      AND tm.is_active = true;

    IF v_invitee_tenant_role = 'employer' THEN
      RAISE EXCEPTION 'Cannot invite employers to groups';
    END IF;

    IF EXISTS (
      SELECT 1 FROM group_members
      WHERE group_id = p_group_id
        AND user_id = v_actual_invitee_id
        AND tenant_id = current_tenant_id()
        AND (status = 'approved' OR status IS NULL)
    ) THEN
      RAISE EXCEPTION 'User is already a member of this group';
    END IF;
  END IF;

  IF v_group.alumni_only AND v_actual_invitee_id IS NOT NULL THEN
    IF v_invitee_tenant_role = 'student' THEN
      RAISE EXCEPTION 'This group is alumni-only. Students cannot be invited.';
    END IF;
  END IF;

  INSERT INTO group_invitations (
    group_id, inviter_id, invitee_id, invitee_email, status
  ) VALUES (
    p_group_id, v_caller_id, v_actual_invitee_id, lower(p_invitee_email), 'pending'
  )
  RETURNING id INTO v_invite_id;

  IF v_actual_invitee_id IS NOT NULL THEN
    PERFORM create_group_notification(
      v_actual_invitee_id,
      'group_invite_received',
      'Group Invitation',
      'You have been invited to join \"' || v_group.name || '\"',
      p_group_id,
      jsonb_build_object('invite_id', v_invite_id, 'inviter_id', v_caller_id)
    );
  END IF;

  RETURN v_invite_id;
END;
$$;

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
        AND (status = 'approved' OR status IS NULL)
    ) THEN
      RAISE EXCEPTION 'Only the inviter or a group admin can cancel this invite';
    END IF;
  END IF;

  UPDATE group_invitations SET status = 'cancelled', updated_at = now()
  WHERE id = p_invite_id AND tenant_id = v_tenant_id;

  RETURN 'cancelled';
END;
$$;

REVOKE EXECUTE ON FUNCTION public.invite_member_by_email(uuid, text) FROM anon, PUBLIC;
REVOKE EXECUTE ON FUNCTION public.send_group_invite(uuid, text, uuid) FROM anon, PUBLIC;
REVOKE EXECUTE ON FUNCTION public.cancel_group_invite(uuid) FROM anon, PUBLIC;

COMMIT;
