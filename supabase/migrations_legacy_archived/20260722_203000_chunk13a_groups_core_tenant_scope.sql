-- Chunk 13A: Core groups tenant isolation — defaults, helper functions, mutators, admin functions, triggers, RLS.
-- Scope: groups, group_members, group_posts, group_comments (core tables only; sub-tables deferred to Chunk 14).
--
-- Security audit findings addressed:
-- P0: create_group_and_add_admin INSERTs into groups without setting tenant_id (hard-coded default)
-- P0: join_group/accept_group_invite INSERTs into group_members without setting tenant_id
-- P1: Helper functions (is_group_admin, is_member_of_group, etc.) don't filter by tenant
-- P1: Admin functions (admin_moderate_group, etc.) don't verify group belongs to caller's tenant
-- P1: PERMISSIVE DELETE/UPDATE RLS policies don't check tenant_id

-- ==============================================================================
-- PART 1: Change tenant_id defaults from hard-coded UUID to current_tenant_id()
-- ==============================================================================

ALTER TABLE public.groups ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();
ALTER TABLE public.group_members ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();
ALTER TABLE public.group_posts ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();
ALTER TABLE public.group_comments ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();

-- ==============================================================================
-- PART 2: Tenant-aware helper functions
-- ==============================================================================

-- is_group_admin: add tenant filter to group_members lookup
CREATE OR REPLACE FUNCTION public.is_group_admin(p_group_id uuid, p_user_id uuid DEFAULT auth.uid())
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
  SELECT public.is_platform_admin(p_user_id)
      OR EXISTS (
        SELECT 1
        FROM public.group_members m
        WHERE m.group_id = p_group_id
          AND m.user_id  = p_user_id
          AND m.role     = 'admin'
          AND m.status   = 'active'
          AND m.tenant_id = public.current_tenant_id()
      );
$function$;

-- is_group_moderator: add tenant filter
CREATE OR REPLACE FUNCTION public.is_group_moderator(p_group_id uuid, p_user_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
  SELECT EXISTS (
    SELECT 1 FROM public.group_members gm
    WHERE gm.group_id = p_group_id
      AND gm.user_id = p_user_id
      AND gm.role = 'moderator'
      AND (gm.status = 'active' OR gm.status IS NULL)
      AND gm.tenant_id = public.current_tenant_id()
  );
$function$;

-- is_member_of_group: add tenant filter
CREATE OR REPLACE FUNCTION public.is_member_of_group(p_group_id uuid, p_user_id uuid DEFAULT auth.uid())
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
  SELECT EXISTS (
    SELECT 1 FROM public.group_members m
    WHERE m.group_id = p_group_id
      AND m.user_id = p_user_id
      AND m.status = 'active'
      AND m.tenant_id = public.current_tenant_id()
  );
$function$;

-- is_group_member(p_group_id): tenant-aware version
CREATE OR REPLACE FUNCTION public.is_group_member(p_group_id uuid)
RETURNS boolean
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
declare v_exists boolean;
begin
  select exists(
    select 1
    from public.group_members
    where group_id = p_group_id
      and user_id = auth.uid()
      and tenant_id = public.current_tenant_id()
  ) into v_exists;
  return v_exists;
end $function$;

-- is_group_member(p_user_id, p_group_id): tenant-aware version
CREATE OR REPLACE FUNCTION public.is_group_member(p_user_id uuid, p_group_id uuid)
RETURNS boolean
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
BEGIN
  RETURN EXISTS (
    SELECT 1
    FROM public.group_members gm
    WHERE gm.group_id = p_group_id
      AND gm.user_id  = p_user_id
      AND gm.tenant_id = public.current_tenant_id()
  );
END;
$function$;

-- can_view_group: add tenant filter via groups table
CREATE OR REPLACE FUNCTION public.can_view_group(p_group_id uuid, p_user_id uuid DEFAULT auth.uid())
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
  WITH g AS (SELECT * FROM public.groups WHERE id = p_group_id AND tenant_id = public.current_tenant_id())
  SELECT CASE
    WHEN public.is_platform_admin(p_user_id) THEN true
    WHEN EXISTS (SELECT 1 FROM g WHERE is_private = false AND COALESCE(is_archived,false)=false AND COALESCE(is_approved,true)=true) THEN true
    ELSE public.is_member_of_group(p_group_id, p_user_id)
  END;
$function$;

-- can_post_group: add tenant filter via groups table
CREATE OR REPLACE FUNCTION public.can_post_group(p_group_id uuid, p_user_id uuid DEFAULT auth.uid())
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
  SELECT CASE
    WHEN public.is_platform_admin(p_user_id) THEN true
    WHEN EXISTS (
      SELECT 1 FROM public.groups g
      WHERE g.id = p_group_id
        AND g.tenant_id = public.current_tenant_id()
        AND COALESCE(g.is_archived,false)=false
        AND COALESCE(g.is_admin_only_posts,false)=true
    ) THEN public.is_group_admin(p_group_id, p_user_id)
    ELSE public.is_member_of_group(p_group_id, p_user_id)
  END;
$function$;

-- can_comment_group: tenant-aware (delegates to is_member_of_group which is now tenant-aware)
CREATE OR REPLACE FUNCTION public.can_comment_group(p_group_id uuid, p_user_id uuid DEFAULT auth.uid())
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
  SELECT CASE
    WHEN public.is_platform_admin(p_user_id) THEN true
    ELSE public.is_member_of_group(p_group_id, p_user_id)
  END;
$function$;

-- can_manage_group: tenant-aware (delegates to tenant-aware helpers)
CREATE OR REPLACE FUNCTION public.can_manage_group(p_group_id uuid, p_user_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
  SELECT is_platform_admin(p_user_id) OR is_group_admin(p_group_id, p_user_id)
    OR is_group_moderator(p_group_id, p_user_id);
$function$;

-- can_read_group: tenant-aware via groups table
CREATE OR REPLACE FUNCTION public.can_read_group(p_group_id uuid, p_user_id uuid DEFAULT auth.uid())
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
  SELECT ( (SELECT NOT g.is_private FROM public.groups g WHERE g.id = p_group_id AND g.tenant_id = public.current_tenant_id())
           OR public.is_member_of_group(p_group_id, p_user_id) );
$function$;

-- ==============================================================================
-- PART 3: Tenant-aware mutator functions
-- ==============================================================================

-- create_group_and_add_admin: set tenant_id on INSERT into groups and group_members
CREATE OR REPLACE FUNCTION public.create_group_and_add_admin(group_description text, group_is_private boolean, group_name text, group_tags text[])
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_user_id  uuid := auth.uid();
  v_role     text;
  v_group_id uuid;
  v_admin    record;
  v_group_create_limit int;
  v_tenant_id uuid := public.current_tenant_id();
BEGIN
  PERFORM public.require_feature_flag('groups_enabled');

  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated'
      USING ERRCODE = '42501';
  END IF;

  v_role := app_role_of(v_user_id);

  v_group_create_limit := CASE
    WHEN v_role IN ('admin', 'super_admin') THEN 50
    ELSE 5
  END;

  PERFORM public.increment_group_rate_limit('group_create', v_group_create_limit, '1 day');

  IF v_role NOT IN ('alumni', 'admin', 'super_admin') THEN
    RAISE EXCEPTION 'Only alumni or admins can create groups'
      USING ERRCODE = '42501';
  END IF;

  IF NOT fc_is_fully_approved(v_user_id) OR app_profile_is_rejected() THEN
    RAISE EXCEPTION 'Profile is not approved to create groups'
      USING ERRCODE = '42501';
  END IF;

  INSERT INTO public.groups (
    name,
    description,
    is_private,
    tags,
    created_by,
    is_approved,
    approval_status,
    is_rejected,
    alumni_only,
    tenant_id
  )
  VALUES (
    trim(group_name),
    coalesce(trim(group_description), ''),
    coalesce(group_is_private, false),
    coalesce(group_tags, ARRAY[]::text[]),
    v_user_id,
    false,
    'pending'::approval_status,
    false,
    false,
    v_tenant_id
  )
  RETURNING id INTO v_group_id;

  FOR v_admin IN
    SELECT id
    FROM public.profiles
    WHERE role IN ('admin', 'super_admin')
      AND tenant_id = v_tenant_id
  LOOP
    PERFORM public.create_group_notification_once(
      'group',
      v_admin.id,
      v_group_id,
      v_user_id,
      'New group "' || COALESCE(trim(group_name), 'this group') || '" is pending approval.',
      'New group pending approval',
      '/admin/groups/' || v_group_id::text,
      300
    );
  END LOOP;

  INSERT INTO public.group_members (group_id, user_id, role, joined_at, tenant_id)
  VALUES (v_group_id, v_user_id, 'admin', now(), v_tenant_id)
  ON CONFLICT (group_id, user_id) DO UPDATE
    SET role      = EXCLUDED.role,
        joined_at = EXCLUDED.joined_at,
        tenant_id = EXCLUDED.tenant_id;

  RETURN v_group_id;
END;
$function$;

-- join_group: set tenant_id on INSERT, verify group belongs to caller's tenant
CREATE OR REPLACE FUNCTION public.join_group(p_group_id uuid)
RETURNS text
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_user_id uuid := auth.uid();
  v_role    text;
  v_group   public.groups%ROWTYPE;
  v_existing_status text;
  v_group_id uuid := p_group_id;
  v_tenant_id uuid := public.current_tenant_id();
begin
  PERFORM public.require_feature_flag('groups_enabled');

  if v_user_id is null then
    raise exception 'Not authenticated'
      using errcode = '42501';
  end if;

  perform public.increment_group_rate_limit('group_join', 5, '1 day');

  v_role := app_role_of(v_user_id);

  if v_role = 'employer' then
    raise exception 'Employers cannot join groups'
      using errcode = '42501';
  end if;

  if not fc_is_fully_approved(v_user_id) or app_profile_is_rejected() then
    raise exception 'Your profile must be approved before joining groups'
      using errcode = '42501';
  end if;

  select *
    into v_group
    from public.groups
   where id = v_group_id
     and tenant_id = v_tenant_id;

  if not found then
    raise exception 'Group not found'
      using errcode = 'P0001';
  end if;

  if v_group.is_archived then
    raise exception 'Group is archived and cannot be joined'
      using errcode = 'P0001';
  end if;

  if not (v_group.is_approved = true or v_group.approval_status = 'approved'::approval_status) then
    raise exception 'Group is not approved for joining'
      using errcode = 'P0001';
  end if;

  if v_group.alumni_only = true and v_role = 'student' then
    raise exception 'This group is for alumni only'
      using errcode = '42501';
  end if;

  select status
    into v_existing_status
    from public.group_members
   where group_id = v_group_id
     and user_id  = v_user_id
     and tenant_id = v_tenant_id;

  if v_existing_status = 'active' then
    raise exception 'You are already a member of this group'
      using errcode = 'P0001';
  end if;

  if v_group.is_private = true then
    insert into public.group_members (group_id, user_id, role, status, joined_at, tenant_id)
    values (v_group_id, v_user_id, 'member', 'pending', now(), v_tenant_id)
    on conflict (group_id, user_id) do update
      set status = 'pending', joined_at = now(), tenant_id = v_tenant_id;

    perform create_group_notification_once(
      'group_join_request',
      v_group.created_by,
      v_group_id,
      v_user_id,
      v_user_id::text || ' requested to join your group',
      'New join request',
      '/groups/' || v_group_id::text,
      300
    );

    return 'pending';
  else
    insert into public.group_members (group_id, user_id, role, status, joined_at, tenant_id)
    values (v_group_id, v_user_id, 'member', 'active', now(), v_tenant_id)
    on conflict (group_id, user_id) do update
      set status = 'active', joined_at = now(), tenant_id = v_tenant_id;

    return 'joined';
  end if;
end;
$function$;

-- join_group_v2: set tenant_id on INSERT, verify group belongs to caller's tenant
-- NOTE: Existing return type is text (not jsonb) — must match to avoid DROP/recreate.
CREATE OR REPLACE FUNCTION public.join_group_v2(p_group_id uuid)
RETURNS text
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_user_id uuid := auth.uid();
  v_role    text;
  v_group   public.groups%ROWTYPE;
  v_existing_status text;
  v_tenant_id uuid := public.current_tenant_id();
begin
  PERFORM public.require_feature_flag('groups_enabled');

  if v_user_id is null then
    raise exception 'Not authenticated' using errcode = '42501';
  end if;

  perform public.increment_group_rate_limit('group_join', 5, '1 day');

  v_role := app_role_of(v_user_id);

  if v_role = 'employer' then
    raise exception 'Employers cannot join groups' using errcode = '42501';
  end if;

  if not fc_is_fully_approved(v_user_id) or app_profile_is_rejected() then
    raise exception 'Your profile must be approved before joining groups' using errcode = '42501';
  end if;

  select * into v_group
    from public.groups
   where id = p_group_id
     and tenant_id = v_tenant_id;

  if not found then
    raise exception 'Group not found' using errcode = 'P0001';
  end if;

  if v_group.is_archived then
    raise exception 'Group is archived and cannot be joined' using errcode = 'P0001';
  end if;

  if not (v_group.is_approved = true or v_group.approval_status = 'approved'::approval_status) then
    raise exception 'Group is not approved for joining' using errcode = 'P0001';
  end if;

  if v_group.alumni_only = true and v_role = 'student' then
    raise exception 'This group is for alumni only' using errcode = '42501';
  end if;

  select status
    into v_existing_status
    from public.group_members
   where group_id = p_group_id
     and user_id  = v_user_id
     and tenant_id = v_tenant_id;

  if v_existing_status = 'active' then
    raise exception 'You are already a member of this group' using errcode = 'P0001';
  end if;

  if v_group.is_private = true then
    insert into public.group_members (group_id, user_id, role, status, joined_at, tenant_id)
    values (p_group_id, v_user_id, 'member', 'pending', now(), v_tenant_id)
    on conflict (group_id, user_id) do update
      set status = 'pending', joined_at = now(), tenant_id = v_tenant_id;

    perform create_group_notification_once(
      'group_join_request',
      v_group.created_by,
      p_group_id,
      v_user_id,
      v_user_id::text || ' requested to join your group',
      'New join request',
      '/groups/' || p_group_id::text,
      300
    );

    return 'pending';
  else
    insert into public.group_members (group_id, user_id, role, status, joined_at, tenant_id)
    values (p_group_id, v_user_id, 'member', 'active', now(), v_tenant_id)
    on conflict (group_id, user_id) do update
      set status = 'active', joined_at = now(), tenant_id = v_tenant_id;

    return 'joined';
  end if;
end;
$function$;

-- accept_group_invitation(p_group_id): set tenant_id, verify tenant
CREATE OR REPLACE FUNCTION public.accept_group_invitation(p_group_id uuid)
RETURNS text
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_user_id uuid := auth.uid();
  v_invitation group_invitations%rowtype;
  v_group      public.groups%ROWTYPE;
  v_tenant_id  uuid := public.current_tenant_id();
begin
  PERFORM public.require_feature_flag('groups_enabled');

  if v_user_id is null then
    raise exception 'Not authenticated';
  end if;

  select * into v_invitation
  from public.group_invitations
  where group_id = p_group_id
    and invitee_id = v_user_id
    and status = 'pending'
  order by created_at desc
  limit 1;

  if not found then
    raise exception 'No pending invitation found';
  end if;

  select * into v_group from public.groups
  where id = p_group_id
    and tenant_id = v_tenant_id;

  if not found or v_group.is_archived then
    raise exception 'Group is no longer available';
  end if;

  update public.group_invitations
  set status = 'accepted', responded_at = now()
  where id = v_invitation.id;

  insert into public.group_members (group_id, user_id, role, status, joined_at, tenant_id)
  values (p_group_id, v_user_id, 'member', 'active', now(), v_tenant_id)
  on conflict (group_id, user_id) do update
    set status = 'active', joined_at = now(), tenant_id = v_tenant_id;

  return 'accepted';
end;
$function$;

-- accept_group_invite(p_group_id): set tenant_id, verify tenant
CREATE OR REPLACE FUNCTION public.accept_group_invite(p_group_id uuid)
RETURNS text
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_caller_id uuid := auth.uid();
  v_invite    public.group_invitations%ROWTYPE;
  v_group     public.groups%ROWTYPE;
  v_tenant_id uuid := public.current_tenant_id();
BEGIN
  IF v_caller_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated';
  END IF;

  SELECT * INTO v_invite
  FROM public.group_invitations
  WHERE group_id = p_group_id
    AND invitee_id = v_caller_id
    AND status = 'pending'
  ORDER BY created_at DESC
  LIMIT 1;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'No pending invite found for this group';
  END IF;

  SELECT * INTO v_group FROM public.groups
  WHERE id = p_group_id
    AND tenant_id = v_tenant_id;

  IF NOT FOUND OR v_group.is_archived THEN
    RAISE EXCEPTION 'Group is no longer available';
  END IF;

  UPDATE public.group_invitations
  SET status = 'accepted', updated_at = now()
  WHERE id = v_invite.id;

  INSERT INTO public.group_members (group_id, user_id, role, tenant_id)
  VALUES (p_group_id, v_caller_id, 'member', v_tenant_id)
  ON CONFLICT (group_id, user_id) DO UPDATE
    SET tenant_id = v_tenant_id;

  PERFORM create_group_notification(
    v_invite.inviter_id,
    'group',
    'Invite accepted',
    'Your invitation to "' || v_group.name || '" was accepted.',
    p_group_id,
    '/groups/' || p_group_id::text
  );

  RETURN 'accepted';
END;
$function$;

-- accept_group_invite(p_invite_id, p_group_id): set tenant_id, verify tenant
CREATE OR REPLACE FUNCTION public.accept_group_invite(p_invite_id uuid DEFAULT NULL::uuid, p_group_id uuid DEFAULT NULL::uuid)
RETURNS text
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_caller_id UUID := auth.uid();
  v_invite RECORD;
  v_group RECORD;
  v_tenant_id uuid := public.current_tenant_id();
BEGIN
  IF v_caller_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated';
  END IF;

  IF p_invite_id IS NOT NULL THEN
    SELECT * INTO v_invite FROM public.group_invitations
    WHERE id = p_invite_id AND invitee_id = v_caller_id AND status = 'pending';
  ELSIF p_group_id IS NOT NULL THEN
    SELECT * INTO v_invite FROM public.group_invitations
    WHERE group_id = p_group_id AND invitee_id = v_caller_id AND status = 'pending'
    ORDER BY created_at DESC LIMIT 1;
  ELSE
    RAISE EXCEPTION 'Must provide invite_id or group_id';
  END IF;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'No pending invite found';
  END IF;

  IF v_invite.expires_at IS NOT NULL AND v_invite.expires_at < now() THEN
    UPDATE public.group_invitations SET status = 'expired', updated_at = now() WHERE id = v_invite.id;
    RAISE EXCEPTION 'This invite has expired';
  END IF;

  SELECT * INTO v_group FROM public.groups
  WHERE id = v_invite.group_id
    AND tenant_id = v_tenant_id;

  IF NOT FOUND OR v_group.is_archived THEN
    RAISE EXCEPTION 'Group is no longer available';
  END IF;

  UPDATE public.group_invitations
  SET status = 'accepted', updated_at = now()
  WHERE id = v_invite.id;

  INSERT INTO public.group_members (group_id, user_id, role, tenant_id)
  VALUES (v_invite.group_id, v_caller_id, 'member', v_tenant_id)
  ON CONFLICT (group_id, user_id) DO UPDATE
    SET tenant_id = v_tenant_id;

  PERFORM create_group_notification(
    v_invite.inviter_id,
    'group_invite_accepted',
    'Invite Accepted',
    'Your invitation to "' || v_group.name || '" was accepted',
    v_invite.group_id,
    jsonb_build_object('invitee_id', v_caller_id)
  );

  PERFORM log_group_action(v_invite.group_id, 'invite_accepted', jsonb_build_object(
    'invite_id', v_invite.id
  ));

  RETURN 'accepted';
END;
$function$;

-- leave_group(p_group_id, p_user_id): add tenant filter (returns jsonb to match existing signature)
CREATE OR REPLACE FUNCTION public.leave_group(p_group_id uuid, p_user_id uuid DEFAULT NULL::uuid)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_user_id uuid := COALESCE(p_user_id, auth.uid());
  v_tenant_id uuid := public.current_tenant_id();
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '42501';
  END IF;

  DELETE FROM public.group_members
  WHERE group_id = p_group_id
    AND user_id = v_user_id
    AND tenant_id = v_tenant_id;

  RETURN jsonb_build_object('success', true);
END;
$function$;

-- leave_group(p_group_id): add tenant filter
CREATE OR REPLACE FUNCTION public.leave_group(p_group_id uuid)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_user_id uuid := auth.uid();
  v_tenant_id uuid := public.current_tenant_id();
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '42501';
  END IF;

  DELETE FROM public.group_members
  WHERE group_id = p_group_id
    AND user_id = v_user_id
    AND tenant_id = v_tenant_id;
END;
$function$;

-- approve_group_member: verify tenant on group and member
CREATE OR REPLACE FUNCTION public.approve_group_member(p_group_id uuid, p_user_id uuid)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_group_name text;
  v_tenant_id uuid := public.current_tenant_id();
BEGIN
  IF NOT public.can_manage_group(p_group_id, auth.uid()) THEN
    RAISE EXCEPTION 'Not permitted' USING ERRCODE = '42501';
  END IF;

  IF NOT EXISTS (SELECT 1 FROM public.profiles WHERE id = p_user_id AND tenant_id = v_tenant_id) THEN
    RAISE EXCEPTION 'User not found' USING ERRCODE = '22023';
  END IF;

  IF public.is_employer(p_user_id) THEN
    RAISE EXCEPTION 'Employers cannot be group members' USING ERRCODE = '42501';
  END IF;

  SELECT name INTO v_group_name
  FROM public.groups
  WHERE id = p_group_id
    AND tenant_id = v_tenant_id;

  UPDATE public.group_members
  SET status = 'active'
  WHERE group_id = p_group_id
    AND user_id  = p_user_id
    AND status   = 'pending'
    AND tenant_id = v_tenant_id;

  IF FOUND THEN
    PERFORM create_group_notification_once(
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
$function$;

-- reject_group_member: verify tenant
CREATE OR REPLACE FUNCTION public.reject_group_member(p_group_id uuid, p_user_id uuid)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_group_name text;
  v_tenant_id uuid := public.current_tenant_id();
BEGIN
  IF NOT public.can_manage_group(p_group_id, auth.uid()) THEN
    RAISE EXCEPTION 'Not permitted' USING ERRCODE = '42501';
  END IF;

  SELECT name INTO v_group_name
  FROM public.groups
  WHERE id = p_group_id
    AND tenant_id = v_tenant_id;

  UPDATE public.group_members
  SET status = 'rejected'
  WHERE group_id = p_group_id
    AND user_id  = p_user_id
    AND status   = 'pending'
    AND tenant_id = v_tenant_id;

  IF FOUND THEN
    PERFORM create_group_notification_once(
      'group_membership_rejected',
      p_user_id,
      p_group_id,
      auth.uid(),
      'Your request to join "' || COALESCE(v_group_name, 'this group') || '" was declined.',
      'Join request declined',
      '/groups/' || p_group_id::text,
      NULL
    );
  END IF;
END;
$function$;

-- group_admin_set_membership: verify tenant
CREATE OR REPLACE FUNCTION public.group_admin_set_membership(p_group_id uuid, p_user_id uuid, p_status text, p_role text DEFAULT 'member'::text)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_tenant_id uuid := public.current_tenant_id();
BEGIN
  IF NOT public.can_manage_group(p_group_id, auth.uid()) THEN
    RAISE EXCEPTION 'Not permitted' USING ERRCODE = '42501';
  END IF;

  IF NOT EXISTS (SELECT 1 FROM public.profiles WHERE id = p_user_id AND tenant_id = v_tenant_id) THEN
    RAISE EXCEPTION 'User not found in this tenant' USING ERRCODE = '22023';
  END IF;

  UPDATE public.group_members
  SET status = p_status,
      role   = p_role
  WHERE group_id = p_group_id
    AND user_id  = p_user_id
    AND tenant_id = v_tenant_id;
END;
$function$;

-- ==============================================================================
-- PART 4: Tenant-aware admin functions
-- ==============================================================================

-- admin_moderate_group: verify group belongs to caller's tenant
CREATE OR REPLACE FUNCTION public.admin_moderate_group(p_group_id uuid, p_action text, p_reason text DEFAULT NULL::text)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_is_platform_admin boolean;
  v_is_super_admin    boolean;
  v_creator_id        uuid;
  v_group_name        text;
  v_tenant_id         uuid := public.current_tenant_id();
BEGIN
  PERFORM public.require_feature_flag('groups_enabled');

  v_is_platform_admin := public.is_platform_admin(auth.uid());
  v_is_super_admin    := public.fc_is_super_admin();

  IF NOT v_is_platform_admin THEN
    RAISE EXCEPTION 'Only admins can moderate groups' USING ERRCODE = '42501';
  END IF;

  SELECT created_by, name INTO v_creator_id, v_group_name
  FROM public.groups
  WHERE id = p_group_id
    AND tenant_id = v_tenant_id;

  IF v_creator_id IS NULL THEN
    RAISE EXCEPTION 'Group not found' USING ERRCODE = '22023';
  END IF;

  IF p_action = 'approve' THEN
    UPDATE public.groups
    SET is_approved = true,
        is_rejected = false,
        approval_status = 'approved'::public.approval_status,
        reviewed_by = auth.uid(),
        reviewed_at = now(),
        review_notes = NULL
    WHERE id = p_group_id AND tenant_id = v_tenant_id;

    PERFORM public.create_group_notification_once(
      'group_approved',
      v_creator_id,
      p_group_id,
      auth.uid(),
      format('Your group %s has been approved', v_group_name),
      'Group approved',
      '/groups/' || p_group_id::text,
      300
    );

  ELSIF p_action = 'reject' THEN
    UPDATE public.groups
    SET is_approved = false,
        is_rejected = true,
        approval_status = 'rejected'::public.approval_status,
        reviewed_by = auth.uid(),
        reviewed_at = now(),
        rejection_reason = p_reason,
        review_notes = p_reason
    WHERE id = p_group_id AND tenant_id = v_tenant_id;

    PERFORM public.create_group_notification_once(
      'group_rejected',
      v_creator_id,
      p_group_id,
      auth.uid(),
      COALESCE(p_reason, format('Your group %s has been rejected', v_group_name)),
      'Group rejected',
      '/groups/' || p_group_id::text,
      300
    );

  ELSIF p_action = 'archive' THEN
    UPDATE public.groups SET is_archived = true WHERE id = p_group_id AND tenant_id = v_tenant_id;

  ELSIF p_action = 'unarchive' THEN
    UPDATE public.groups SET is_archived = false WHERE id = p_group_id AND tenant_id = v_tenant_id;

  ELSIF p_action = 'delete' THEN
    IF NOT v_is_super_admin THEN
      RAISE EXCEPTION 'Only super_admin can delete groups' USING ERRCODE = '42501';
    END IF;

    DELETE FROM public.groups WHERE id = p_group_id AND tenant_id = v_tenant_id;

  ELSE
    RAISE EXCEPTION 'Unknown action %', p_action USING ERRCODE = '22023';
  END IF;
END;
$function$;

-- admin_review_group: verify tenant
CREATE OR REPLACE FUNCTION public.admin_review_group(p_group_id uuid, p_action text, p_notes text DEFAULT NULL::text)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_tenant_id uuid := public.current_tenant_id();
begin
  PERFORM public.require_feature_flag('groups_enabled');

  if not public.is_platform_admin(auth.uid()) then
    raise exception 'Not authorized';
  end if;

  if p_action = 'approve' then
    update public.groups
      set is_approved = true,
          is_rejected = false,
          approved_by = auth.uid(),
          review_notes = p_notes,
          updated_at = now()
    where id = p_group_id and tenant_id = v_tenant_id;

  elsif p_action = 'reject' then
    update public.groups
      set is_approved = false,
          is_rejected = true,
          approved_by = auth.uid(),
          rejection_reason = coalesce(p_notes,''),
          updated_at = now()
    where id = p_group_id and tenant_id = v_tenant_id;

  elsif p_action = 'reset' then
    update public.groups
      set is_approved = false,
          is_rejected = false,
          approved_by = null,
          review_notes = null,
          rejection_reason = null,
          updated_at = now()
    where id = p_group_id and tenant_id = v_tenant_id;
  else
    raise exception 'Invalid action';
  end if;
end;
$function$;

-- admin_set_group_approval: verify tenant
CREATE OR REPLACE FUNCTION public.admin_set_group_approval(p_group_id uuid, p_status text, p_reason text DEFAULT NULL::text)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_tenant_id uuid := public.current_tenant_id();
begin
  PERFORM public.require_feature_flag('groups_enabled');

  if not public.is_admin_like() then
    raise exception 'Only Admin/Super Admin can change approval status';
  end if;

  if p_status not in ('approved','rejected') then
    raise exception 'Invalid status (approved|rejected only)';
  end if;

  update public.groups g
     set approval_status  = p_status,
         is_approved      = (p_status = 'approved'),
         is_rejected      = (p_status = 'rejected'),
         rejection_reason = case when p_status='rejected' then coalesce(p_reason,'') else null end,
         reviewed_by      = auth.uid(),
         reviewed_at      = now()
   where g.id = p_group_id
     and g.tenant_id = v_tenant_id;
end;
$function$;

-- approve_group: verify tenant
CREATE OR REPLACE FUNCTION public.approve_group(p_group_id uuid)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_caller_id UUID := auth.uid();
  v_caller_role TEXT;
  v_group RECORD;
  v_tenant_id uuid := public.current_tenant_id();
BEGIN
  IF v_caller_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated';
  END IF;

  SELECT role INTO v_caller_role FROM public.profiles WHERE id = v_caller_id AND tenant_id = v_tenant_id;
  IF v_caller_role NOT IN ('admin', 'super_admin') THEN
    RAISE EXCEPTION 'Only site admins can approve groups';
  END IF;

  SELECT * INTO v_group FROM public.groups WHERE id = p_group_id AND tenant_id = v_tenant_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Group not found';
  END IF;

  UPDATE public.groups
  SET is_approved = true, approval_status = 'approved'
  WHERE id = p_group_id AND tenant_id = v_tenant_id;

  PERFORM create_group_notification(
    v_group.created_by,
    'group_approved',
    'Group Approved',
    'Your group "' || v_group.name || '" has been approved!',
    p_group_id,
    '{}'::jsonb
  );

  PERFORM log_group_action(p_group_id, 'group_approved', '{}'::jsonb);
END;
$function$;

-- reject_group: verify tenant
CREATE OR REPLACE FUNCTION public.reject_group(p_group_id uuid, p_reason text DEFAULT NULL::text)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_caller_id UUID := auth.uid();
  v_caller_role TEXT;
  v_group RECORD;
  v_tenant_id uuid := public.current_tenant_id();
BEGIN
  IF v_caller_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated';
  END IF;

  SELECT role INTO v_caller_role FROM public.profiles WHERE id = v_caller_id AND tenant_id = v_tenant_id;
  IF v_caller_role NOT IN ('admin', 'super_admin') THEN
    RAISE EXCEPTION 'Only site admins can reject groups';
  END IF;

  SELECT * INTO v_group FROM public.groups WHERE id = p_group_id AND tenant_id = v_tenant_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Group not found';
  END IF;

  UPDATE public.groups
  SET is_approved = false, is_rejected = true, approval_status = 'rejected',
      rejection_reason = p_reason
  WHERE id = p_group_id AND tenant_id = v_tenant_id;

  PERFORM create_group_notification(
    v_group.created_by,
    'group_rejected',
    'Group Rejected',
    'Your group "' || v_group.name || '" has been rejected. Reason: ' || COALESCE(p_reason, 'N/A'),
    p_group_id,
    '{}'::jsonb
  );

  PERFORM log_group_action(p_group_id, 'group_rejected', jsonb_build_object('reason', p_reason));
END;
$function$;

-- archive_group: verify tenant
CREATE OR REPLACE FUNCTION public.archive_group(p_group_id uuid, p_archived boolean DEFAULT true)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_user_id uuid := auth.uid();
  v_role_text text;
  v_is_platform_admin boolean := false;
  v_is_group_admin boolean := false;
  v_ttl_remaining int;
  v_tenant_id uuid := public.current_tenant_id();
BEGIN
  IF v_user_id IS NULL THEN RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '42501'; END IF;
  SELECT role::text INTO v_role_text FROM public.profiles WHERE id = v_user_id AND tenant_id = v_tenant_id;
  IF v_role_text IN ('admin', 'super_admin') THEN v_is_platform_admin := true; END IF;
  SELECT EXISTS (
    SELECT 1 FROM public.group_members gm WHERE gm.group_id = p_group_id
      AND gm.user_id = v_user_id AND gm.role = 'admin'
      AND (gm.status = 'active' OR gm.status IS NULL)
      AND gm.tenant_id = v_tenant_id
  ) INTO v_is_group_admin;
  IF NOT (v_is_platform_admin OR v_is_group_admin) THEN
    RAISE EXCEPTION 'Only site admins or group admins can archive/unarchive a group' USING ERRCODE = 'P0001';
  END IF;
  IF p_archived THEN
    SELECT COALESCE(archive_ttl_days, 30) INTO v_ttl_remaining FROM public.groups WHERE id = p_group_id AND tenant_id = v_tenant_id;
    UPDATE public.groups SET is_archived = true, archived_at = now(), archive_ttl_days = v_ttl_remaining,
      unarchived_at = null, updated_at = now() WHERE id = p_group_id AND tenant_id = v_tenant_id;
  ELSE
    SELECT GREATEST(0, archive_ttl_days - GREATEST(0, EXTRACT(DAY FROM (now() - archived_at))::int))
    INTO v_ttl_remaining FROM public.groups WHERE id = p_group_id AND tenant_id = v_tenant_id;
    UPDATE public.groups SET is_archived = false, archived_at = null, archive_ttl_days = v_ttl_remaining,
      unarchived_at = now(), updated_at = now() WHERE id = p_group_id AND tenant_id = v_tenant_id;
  END IF;
  BEGIN PERFORM log_group_action(p_group_id,
    CASE WHEN p_archived THEN 'group_archived' ELSE 'group_unarchived' END,
    jsonb_build_object('actor_id', v_user_id, 'ttl_remaining', v_ttl_remaining));
  EXCEPTION WHEN undefined_function THEN NULL; END;
END;
$function$;

-- admin_delete_group_post: verify tenant
CREATE OR REPLACE FUNCTION public.admin_delete_group_post(p_post_id uuid, p_admin_id uuid DEFAULT NULL::uuid)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_post record;
  v_group_id uuid;
  v_is_admin boolean;
  v_is_platform_admin boolean;
  v_tenant_id uuid := public.current_tenant_id();
begin
  PERFORM public.require_feature_flag('groups_enabled');

  if auth.uid() is null then
    return jsonb_build_object('success', false, 'error', 'Not authenticated');
  end if;

  if p_admin_id is not null and p_admin_id <> auth.uid() then
    return jsonb_build_object(
      'success', false,
      'error', 'Unauthorized: admin identity mismatch',
      'code', 'IDENTITY_MISMATCH'
    );
  end if;

  select * into v_post
  from public.group_posts
  where id = p_post_id
    and tenant_id = v_tenant_id;

  if v_post is null then
    return jsonb_build_object('success', false, 'error', 'Post not found');
  end if;

  v_group_id := v_post.group_id;

  select exists (
    select 1 from public.profiles
    where id = auth.uid()
      and role in ('admin', 'super_admin')
      and tenant_id = v_tenant_id
  ) into v_is_platform_admin;

  if v_is_platform_admin then
    v_is_admin := true;
  else
    select exists (
      select 1 from public.group_memberships
      where group_id = v_group_id
        and user_id = auth.uid()
        and role in ('owner', 'admin')
        and status = 'approved'
    ) into v_is_admin;
  end if;

  if not v_is_admin then
    return jsonb_build_object(
      'success', false,
      'error', 'Only platform admins or group admins can delete posts',
      'code', 'NOT_ADMIN'
    );
  end if;

  update public.group_posts
  set deleted_at = now(),
      deleted_by = auth.uid(),
      updated_at = now()
  where id = p_post_id
    and tenant_id = v_tenant_id;

  insert into public.activity_logs (
    user_id, action, entity_type, entity_id, metadata
  ) values (
    auth.uid(),
    'admin_deleted_post',
    'group_post',
    p_post_id,
    jsonb_build_object(
      'group_id', v_group_id,
      'original_author_id', v_post.user_id,
      'deleted_at', now(),
      'reason', 'Admin moderation'
    )
  );

  return jsonb_build_object(
    'success', true,
    'message', 'Post deleted by admin',
    'post_id', p_post_id,
    'group_id', v_group_id
  );
exception when others then
  return jsonb_build_object('success', false, 'error', sqlerrm);
end;
$function$;

-- delete_group_secure: verify tenant
CREATE OR REPLACE FUNCTION public.delete_group_secure(p_group_id uuid)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_caller_id   uuid := auth.uid();
  v_caller_role text;
  v_group       record;
  v_tenant_id   uuid := public.current_tenant_id();
BEGIN
  IF v_caller_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated';
  END IF;

  SELECT role INTO v_caller_role
  FROM public.profiles
  WHERE id = v_caller_id
    AND tenant_id = v_tenant_id;

  IF v_caller_role != 'super_admin' THEN
    RAISE EXCEPTION 'Only super admins can delete groups';
  END IF;

  SELECT * INTO v_group
  FROM public.groups
  WHERE id = p_group_id
    AND tenant_id = v_tenant_id;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Group not found';
  END IF;

  PERFORM public.log_group_action(
    p_group_id,
    'group_deleted',
    jsonb_build_object(
      'group_name', v_group.name,
      'member_count', (SELECT count(*) FROM public.group_members WHERE group_id = p_group_id AND tenant_id = v_tenant_id)
    )
  );

  DELETE FROM public.group_invitations WHERE group_id = p_group_id;
  DELETE FROM public.group_memberships WHERE group_id = p_group_id;
  DELETE FROM public.group_members     WHERE group_id = p_group_id AND tenant_id = v_tenant_id;
  DELETE FROM public.group_posts       WHERE group_id = p_group_id AND tenant_id = v_tenant_id;
  DELETE FROM public.groups            WHERE id       = p_group_id AND tenant_id = v_tenant_id;
END;
$function$;

-- ==============================================================================
-- PART 5: RLS policy hardening — add tenant_id to PERMISSIVE DELETE/UPDATE policies
-- ==============================================================================

-- groups: harden DELETE policy
DROP POLICY IF EXISTS groups_tenant_delete ON public.groups;
CREATE POLICY groups_tenant_delete ON public.groups
  AS PERMISSIVE FOR DELETE
  USING ((tenant_id = current_tenant_id()) OR is_platform_admin());

-- group_posts: harden DELETE policy
DROP POLICY IF EXISTS group_posts_tenant_delete ON public.group_posts;
CREATE POLICY group_posts_tenant_delete ON public.group_posts
  AS PERMISSIVE FOR DELETE
  USING ((tenant_id = current_tenant_id()) OR is_platform_admin());

-- group_comments: add tenant-scoped DELETE PERMISSIVE policy
DROP POLICY IF EXISTS group_comments_tenant_delete ON public.group_comments;
CREATE POLICY group_comments_tenant_delete ON public.group_comments
  AS PERMISSIVE FOR DELETE
  USING ((tenant_id = current_tenant_id()) OR is_platform_admin());

-- ==============================================================================
-- PART 6: Indexes for tenant_id on core group tables (if not already present)
-- ==============================================================================

CREATE INDEX IF NOT EXISTS idx_groups_tenant_id ON public.groups (tenant_id);
CREATE INDEX IF NOT EXISTS idx_group_members_tenant_id ON public.group_members (tenant_id);
CREATE INDEX IF NOT EXISTS idx_group_posts_tenant_id ON public.group_posts (tenant_id);
CREATE INDEX IF NOT EXISTS idx_group_comments_tenant_id ON public.group_comments (tenant_id);
