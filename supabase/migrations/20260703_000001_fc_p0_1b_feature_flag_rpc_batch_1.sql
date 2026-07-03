-- ============================================================================
-- FC-P0-1B Batch 1: Feature-flag/tier RPC enforcement for high-confidence bypasses
-- Description: Adds backend feature-flag and tier guards to the smallest set of
--              RPCs that mutate gated-module state without backend checks.
-- Risk: P0 - Direct RPC bypass of feature flags and tier gates
-- Date: 2026-07-03
-- ============================================================================

BEGIN;

-- ---------------------------------------------------------------------------
-- Helper: ensure guards are executable by authenticated users
-- ---------------------------------------------------------------------------
GRANT EXECUTE ON FUNCTION public.require_feature_flag(text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.require_plan_tier(uuid, text[]) TO authenticated;

-- ---------------------------------------------------------------------------
-- Groups Module: gate group creation/mutation behind groups_enabled flag
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.create_group_and_add_admin(
  group_description text,
  group_is_private boolean,
  group_name text,
  group_tags text[]
)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_user_id  uuid := auth.uid();
  v_role     text;
  v_group_id uuid;
  v_admin    record;
  v_group_create_limit int;
BEGIN
  -- FC-P0-1B: feature-flag gate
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
    alumni_only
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
    false
  )
  RETURNING id INTO v_group_id;

  FOR v_admin IN
    SELECT id
    FROM public.profiles
    WHERE role IN ('admin', 'super_admin')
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

  INSERT INTO public.group_members (group_id, user_id, role, joined_at)
  VALUES (v_group_id, v_user_id, 'admin', now())
  ON CONFLICT (group_id, user_id) DO UPDATE
    SET role      = EXCLUDED.role,
        joined_at = EXCLUDED.joined_at;

  RETURN v_group_id;
END;
$$;

CREATE OR REPLACE FUNCTION public.join_group(p_group_id uuid)
RETURNS text
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
declare
  v_user_id uuid := auth.uid();
  v_role    text;
  v_group   public.groups%ROWTYPE;
  v_existing_status text;
  v_group_id uuid := p_group_id;
begin
  -- FC-P0-1B: feature-flag gate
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
   where id = v_group_id;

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

  select status into v_existing_status
    from public.group_members
   where group_members.group_id = v_group_id
     and user_id = v_user_id;

  if found then
    if v_existing_status = 'active' then
      return 'active';
    elsif v_existing_status = 'pending' then
      return 'pending';
    end if;
  end if;

  if v_group.is_private then
    insert into public.group_members (group_id, user_id, role, status, joined_at)
    values (v_group_id, v_user_id, 'member', 'pending', now())
    on conflict (group_id, user_id) do update
      set status = 'pending',
          joined_at = now();

    return 'pending';
  end if;

  insert into public.group_members (group_id, user_id, role, status, joined_at)
  values (v_group_id, v_user_id, 'member', 'active', now())
  on conflict (group_id, user_id) do update
    set status = 'active',
        joined_at = excluded.joined_at;

  return 'active';
end;
$$;

CREATE OR REPLACE FUNCTION public.accept_group_invitation(p_group_id uuid)
RETURNS text
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
declare
  v_user_id uuid := auth.uid();
  v_invitation group_invitations%rowtype;
begin
  -- FC-P0-1B: feature-flag gate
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

  insert into public.group_members (group_id, user_id, role, status, joined_at)
  values (p_group_id, v_user_id, 'member', 'active', now())
  on conflict (group_id, user_id) do update
    set status = 'active', joined_at = now();

  update public.group_invitations
  set status = 'accepted', responded_at = now()
  where id = v_invitation.id;

  return 'accepted';
end;
$$;

-- ---------------------------------------------------------------------------
-- Messaging Module: gate DM mutations behind messaging_enabled flag + tier
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.send_dm_message(
  p_thread_id uuid,
  p_body text,
  p_client_id text DEFAULT NULL::text,
  p_meta jsonb DEFAULT '{}'::jsonb
)
RETURNS dm_messages
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v         public.dm_messages;
  v_user_a  uuid;
  v_user_b  uuid;
  v_other   uuid;
  v_role    text;
BEGIN
  -- FC-P0-1B: feature-flag + tier gate
  -- Frontend route uses the canonical `messaging_enabled` flag.
  PERFORM public.require_feature_flag('messaging_enabled');
  IF NOT public.require_plan_tier(auth.uid(), ARRAY['plus', 'enterprise', 'employer_pro']) THEN
    RAISE EXCEPTION 'Messaging tier not available for your plan';
  END IF;

  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Not authenticated'
      USING ERRCODE = '28000';
  END IF;

  SELECT role INTO v_role
  FROM public.profiles
  WHERE id = auth.uid();

  IF NOT public.fc_is_fully_approved(auth.uid()) THEN
    RAISE EXCEPTION 'User not approved for messaging';
  END IF;

  SELECT t.user_a, t.user_b
  INTO v_user_a, v_user_b
  FROM public.dm_threads t
  WHERE t.id = p_thread_id;

  IF v_user_a IS NULL THEN
    RAISE EXCEPTION 'Thread not found';
  END IF;

  IF auth.uid() NOT IN (v_user_a, v_user_b) THEN
    RAISE EXCEPTION 'Not a participant';
  END IF;

  v_other := CASE
    WHEN auth.uid() = v_user_a THEN v_user_b
    ELSE v_user_a
  END;

  IF NOT public.are_connected(auth.uid(), v_other) THEN
    RAISE EXCEPTION 'Not connected';
  END IF;

  INSERT INTO public.dm_messages (thread_id, sender_id, body, client_id, metadata)
  VALUES (p_thread_id, auth.uid(), p_body, p_client_id, p_meta)
  ON CONFLICT (thread_id, sender_id, client_id)
  DO UPDATE SET body = EXCLUDED.body, metadata = EXCLUDED.metadata
  RETURNING * INTO v;

  RETURN v;
END;
$$;

-- The 2-arg wrapper calls the 4-arg overload above, so it inherits the guard.
CREATE OR REPLACE FUNCTION public.send_dm_message(p_thread_id uuid, p_content text)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v dm_messages;
BEGIN
  v := public.send_dm_message(p_thread_id, p_content, NULL::text, '{}'::jsonb);
  RETURN v.id;
END;
$$;

CREATE OR REPLACE FUNCTION public.ensure_dm_thread_with(p_other uuid)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_me     uuid := auth.uid();
  v_thread uuid;
BEGIN
  -- FC-P0-1B: feature-flag + tier gate
  -- Frontend route uses the canonical `messaging_enabled` flag.
  PERFORM public.require_feature_flag('messaging_enabled');
  IF NOT public.require_plan_tier(auth.uid(), ARRAY['plus', 'enterprise', 'employer_pro']) THEN
    RAISE EXCEPTION 'Messaging tier not available for your plan';
  END IF;

  IF v_me IS NULL THEN
    RAISE EXCEPTION 'Not authenticated'
      USING ERRCODE = '28000';
  END IF;

  v_thread := public.get_or_create_dm_thread(v_me, p_other);

  INSERT INTO public.dm_participants(thread_id, user_id)
  VALUES (v_thread, v_me)
  ON CONFLICT (thread_id, user_id) DO NOTHING;

  INSERT INTO public.dm_participants(thread_id, user_id)
  VALUES (v_thread, p_other)
  ON CONFLICT (thread_id, user_id) DO NOTHING;

  RETURN v_thread;
END;
$$;

-- The 3-arg overload delegates to the 1-arg helper, so it inherits the guard.
CREATE OR REPLACE FUNCTION public.ensure_dm_thread_with(
  p_other_user_id uuid,
  p_context_type text,
  p_context_id uuid
)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_thread_id uuid;
BEGIN
  v_thread_id := public.ensure_dm_thread_with(p_other_user_id);
  RETURN v_thread_id;
END;
$$;

-- ---------------------------------------------------------------------------
-- Mentorship Module: gate request response behind mentorship_enabled flag + tier
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.mentorship_request_respond_v2(
  p_request_id uuid,
  p_action mentorship_request_status,
  p_reason text DEFAULT NULL::text
)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_current_user_id uuid := auth.uid();
  v_req             public.mentorship_requests%ROWTYPE;
  v_relationship_id uuid;
  v_mentor_id       uuid;
  v_mentee_id       uuid;
BEGIN
  -- FC-P0-1B: feature-flag + tier gate
  PERFORM public.require_feature_flag('mentorship_enabled');
  IF NOT public.require_plan_tier(auth.uid(), ARRAY['plus', 'enterprise', 'employer_pro']) THEN
    RAISE EXCEPTION 'Mentorship tier not available for your plan';
  END IF;

  IF v_current_user_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000';
  END IF;

  SELECT *
  INTO v_req
  FROM public.mentorship_requests r
  WHERE r.id = p_request_id
  LIMIT 1;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Request not found' USING ERRCODE = '22003';
  END IF;

  v_mentor_id := v_req.mentor_id;
  v_mentee_id := v_req.mentee_id;

  IF p_action = 'accepted' THEN
    IF v_current_user_id != v_mentor_id THEN
      RAISE EXCEPTION 'Only the mentor can accept requests' USING ERRCODE = '42501';
    END IF;
  ELSIF p_action = 'cancelled_by_user' THEN
    IF v_current_user_id != v_mentee_id THEN
      RAISE EXCEPTION 'Only the mentee can cancel requests' USING ERRCODE = '42501';
    END IF;
  END IF;

  UPDATE public.mentorship_requests
  SET status = p_action,
      responded_at = now(),
      updated_at = now(),
      rejection_reason = CASE
        WHEN p_action = 'rejected' THEN p_reason
        ELSE rejection_reason
      END
  WHERE id = p_request_id;

  PERFORM public.log_mentorship_audit(
    v_current_user_id,
    CASE WHEN v_current_user_id = v_mentor_id THEN 'mentor'
         WHEN v_current_user_id = v_mentee_id THEN 'mentee'
         ELSE 'admin' END,
    'mentorship_request',
    p_request_id,
    p_action::text,
    v_req.status::text,
    p_action::text,
    p_reason,
    jsonb_build_object('mentor_id', v_mentor_id, 'mentee_id', v_mentee_id)
  );

  IF p_action = 'accepted' THEN
    SELECT id INTO v_relationship_id
    FROM public.mentorship_relationships
    WHERE mentor_id = v_mentor_id
      AND mentee_id = v_mentee_id
      AND status = 'active'
    LIMIT 1;

    IF v_relationship_id IS NULL THEN
      INSERT INTO public.mentorship_relationships (
        mentor_id, mentee_id, status, start_date, mentorship_request_id
      ) VALUES (
        v_mentor_id, v_mentee_id, 'active', now(), p_request_id
      ) RETURNING id INTO v_relationship_id;
    END IF;

    INSERT INTO public.connections (requester_id, recipient_id, status, updated_at)
    VALUES (v_mentee_id, v_mentor_id, 'accepted', now())
    ON CONFLICT (requester_id, recipient_id)
    DO UPDATE SET status = 'accepted', updated_at = now()
    WHERE public.connections.status != 'accepted';

    INSERT INTO public.connections (requester_id, recipient_id, status, updated_at)
    VALUES (v_mentor_id, v_mentee_id, 'accepted', now())
    ON CONFLICT (requester_id, recipient_id)
    DO UPDATE SET status = 'accepted', updated_at = now()
    WHERE public.connections.status != 'accepted';
  END IF;

  RETURN v_relationship_id;
END;
$$;

COMMIT;
