-- Chunk 7: Tenant-scope event creation/update, group invites, and group notification/audit helpers.
BEGIN;

-- 1. Event creation: ensure caller is admin in current tenant and set tenant_id.
CREATE OR REPLACE FUNCTION public.create_event_safe(p_event_data jsonb)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_caller_id   uuid := auth.uid();
  v_caller_role text;
  v_new_id      uuid;
  v_now         timestamptz := now();
  v_organizer_id uuid;
  v_creator_id   uuid;
  v_created_by   uuid;
  v_user_id      uuid;
BEGIN
  PERFORM public.require_feature_flag('events_enabled');

  IF v_caller_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000';
  END IF;

  SELECT role INTO v_caller_role
  FROM public.profiles
  WHERE id = v_caller_id
    AND tenant_id = public.current_tenant_id();

  IF v_caller_role IS NULL OR v_caller_role NOT IN ('admin', 'super_admin') THEN
    RAISE EXCEPTION 'Only admins can create events'
      USING ERRCODE = '42501';
  END IF;

  -- Validate any supplied user IDs belong to the current tenant; fall back to caller.
  v_organizer_id := COALESCE(NULLIF((p_event_data->>'organizer_id')::uuid, NULL), v_caller_id);
  v_organizer_id := COALESCE(
    (SELECT id FROM public.profiles WHERE id = v_organizer_id AND tenant_id = public.current_tenant_id()),
    v_caller_id
  );

  v_creator_id := COALESCE(NULLIF((p_event_data->>'creator_id')::uuid, NULL), v_caller_id);
  v_creator_id := COALESCE(
    (SELECT id FROM public.profiles WHERE id = v_creator_id AND tenant_id = public.current_tenant_id()),
    v_caller_id
  );

  v_created_by := COALESCE(NULLIF((p_event_data->>'created_by')::uuid, NULL), v_caller_id);
  v_created_by := COALESCE(
    (SELECT id FROM public.profiles WHERE id = v_created_by AND tenant_id = public.current_tenant_id()),
    v_caller_id
  );

  v_user_id := COALESCE(NULLIF((p_event_data->>'user_id')::uuid, NULL), v_caller_id);
  v_user_id := COALESCE(
    (SELECT id FROM public.profiles WHERE id = v_user_id AND tenant_id = public.current_tenant_id()),
    v_caller_id
  );

  INSERT INTO public.events (
    title, description, long_description, category, event_type, start_date, end_date,
    registration_deadline, venue, address, virtual_link, max_attendees, cost, price,
    has_cost, sponsor_info, tags, agenda, requirements, amenities, is_published,
    is_public, approval_status, organizer_id, creator_id, created_by, user_id,
    organizer_name, organizer_email, organizer_phone, allow_volunteering, allow_waitlist,
    featured_image_url, featured_image_path, created_at, updated_at, tenant_id
  ) VALUES (
    COALESCE(p_event_data->>'title', ''),
    COALESCE(p_event_data->>'description', ''),
    COALESCE(p_event_data->>'long_description', p_event_data->>'longDescription', null),
    COALESCE(p_event_data->>'category', 'networking'),
    COALESCE(p_event_data->>'event_type', p_event_data->>'type', 'in-person'),
    COALESCE((p_event_data->>'start_date')::timestamptz, v_now),
    COALESCE((p_event_data->>'end_date')::timestamptz, v_now),
    NULLIF((p_event_data->>'registration_deadline')::timestamptz, NULL),
    COALESCE(p_event_data->>'venue', ''),
    COALESCE(p_event_data->>'address', ''),
    COALESCE(p_event_data->>'virtual_link', p_event_data->>'virtualLink', null),
    NULLIF((p_event_data->>'max_attendees')::int, NULL),
    COALESCE(p_event_data->>'cost', '0'),
    NULLIF((p_event_data->>'price')::numeric, NULL),
    COALESCE((p_event_data->>'has_cost')::boolean, false),
    COALESCE(p_event_data->>'sponsor_info', p_event_data->>'sponsorInfo', null),
    CASE
      WHEN jsonb_typeof(p_event_data->'tags') = 'array' THEN
        ARRAY(SELECT jsonb_array_elements_text(p_event_data->'tags'))
      WHEN p_event_data->>'tags' IS NOT NULL THEN
        string_to_array(p_event_data->>'tags', ',')
      ELSE NULL
    END,
    CASE
      WHEN jsonb_typeof(p_event_data->'agenda') = 'array' THEN p_event_data->'agenda'
      WHEN p_event_data->>'agenda' IS NOT NULL THEN p_event_data->'agenda'
      ELSE NULL
    END,
    CASE
      WHEN jsonb_typeof(p_event_data->'requirements') = 'array' THEN
        ARRAY(SELECT jsonb_array_elements_text(p_event_data->'requirements'))
      ELSE NULL
    END,
    CASE
      WHEN jsonb_typeof(p_event_data->'amenities') = 'array' THEN
        ARRAY(SELECT jsonb_array_elements_text(p_event_data->'amenities'))
      ELSE NULL
    END,
    COALESCE((p_event_data->>'is_published')::boolean, true),
    COALESCE((p_event_data->>'is_public')::boolean, true),
    COALESCE((p_event_data->>'approval_status')::approval_status, 'pending'::approval_status),
    v_organizer_id,
    v_creator_id,
    v_created_by,
    v_user_id,
    COALESCE(p_event_data->>'organizer_name', ''),
    COALESCE(p_event_data->>'organizer_email', ''),
    COALESCE(p_event_data->>'organizer_phone', ''),
    COALESCE((p_event_data->>'allow_volunteering')::boolean, false),
    COALESCE((p_event_data->>'allow_waitlist')::boolean, false),
    NULLIF(p_event_data->>'featured_image_url', ''),
    NULLIF(p_event_data->>'featured_image_path', ''),
    v_now,
    v_now,
    public.current_tenant_id()
  )
  RETURNING id INTO v_new_id;

  INSERT INTO public.admin_actions (
    admin_id, action_type, target_type, target_id, description, metadata, tenant_id
  ) VALUES (
    v_caller_id,
    'create_event',
    'event',
    v_new_id,
    'Admin created event via RPC',
    jsonb_build_object(
      'title', p_event_data->>'title',
      'created_by_role', v_caller_role
    ),
    public.current_tenant_id()
  );

  RETURN jsonb_build_object('id', v_new_id);
END;
$function$;

-- 2. Event update: tenant-scoped read/write and tenant_id on audit.
CREATE OR REPLACE FUNCTION public.update_event_safe(p_event_id uuid, p_event_data jsonb)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_caller_id   uuid := auth.uid();
  v_caller_role text;
  v_event       record;
  v_old_title   text;
BEGIN
  IF v_caller_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000';
  END IF;

  SELECT role INTO v_caller_role
  FROM public.profiles
  WHERE id = v_caller_id
    AND tenant_id = public.current_tenant_id();

  SELECT id, title, organizer_id INTO v_event
  FROM public.events
  WHERE id = p_event_id
    AND tenant_id = public.current_tenant_id();

  IF v_event.id IS NULL THEN
    RAISE EXCEPTION 'Event not found' USING ERRCODE = 'P0002';
  END IF;

  v_old_title := v_event.title;

  IF v_caller_role NOT IN ('admin', 'super_admin')
     AND v_event.organizer_id IS DISTINCT FROM v_caller_id
  THEN
    RAISE EXCEPTION 'Only admins or the event organizer can update this event' USING ERRCODE = '42501';
  END IF;

  UPDATE public.events
  SET
    title             = COALESCE(p_event_data->>'title', title),
    description       = COALESCE(p_event_data->>'description', description),
    long_description  = COALESCE(p_event_data->>'long_description', p_event_data->>'longDescription', long_description),
    category          = COALESCE(p_event_data->>'category', category),
    event_type        = COALESCE(p_event_data->>'event_type', p_event_data->>'type', event_type),
    start_date        = COALESCE((p_event_data->>'start_date')::timestamptz, start_date),
    end_date          = COALESCE((p_event_data->>'end_date')::timestamptz, end_date),
    registration_deadline = COALESCE(NULLIF((p_event_data->>'registration_deadline')::timestamptz, NULL), registration_deadline),
    venue             = COALESCE(p_event_data->>'venue', venue),
    address           = COALESCE(p_event_data->>'address', address),
    virtual_link      = COALESCE(p_event_data->>'virtual_link', p_event_data->>'virtualLink', virtual_link),
    max_attendees     = COALESCE(NULLIF((p_event_data->>'max_attendees')::int, NULL), max_attendees),
    price             = COALESCE(NULLIF((p_event_data->>'price')::numeric, NULL), price),
    has_cost          = COALESCE((p_event_data->>'has_cost')::boolean, has_cost),
    sponsor_info      = COALESCE(p_event_data->>'sponsor_info', p_event_data->>'sponsorInfo', sponsor_info),
    tags              = CASE WHEN jsonb_typeof(p_event_data->'tags') = 'array' THEN ARRAY(SELECT jsonb_array_elements_text(p_event_data->'tags')) WHEN p_event_data->>'tags' IS NOT NULL THEN string_to_array(p_event_data->>'tags', ',') ELSE tags END,
    agenda            = CASE WHEN jsonb_typeof(p_event_data->'agenda') = 'array' THEN p_event_data->'agenda' WHEN p_event_data->>'agenda' IS NOT NULL THEN p_event_data->'agenda' ELSE agenda END,
    requirements      = CASE WHEN jsonb_typeof(p_event_data->'requirements') = 'array' THEN ARRAY(SELECT jsonb_array_elements_text(p_event_data->'requirements')) ELSE requirements END,
    amenities         = CASE WHEN jsonb_typeof(p_event_data->'amenities') = 'array' THEN ARRAY(SELECT jsonb_array_elements_text(p_event_data->'amenities')) ELSE amenities END,
    organizer_name    = COALESCE(p_event_data->>'organizer_name', p_event_data->>'organizerName', organizer_name),
    organizer_email   = COALESCE(p_event_data->>'organizer_email', p_event_data->>'organizerEmail', organizer_email),
    organizer_phone   = COALESCE(p_event_data->>'organizer_phone', p_event_data->>'organizerPhone', organizer_phone),
    allow_volunteering = COALESCE((p_event_data->>'allow_volunteering')::boolean, allow_volunteering),
    allow_waitlist    = COALESCE((p_event_data->>'allow_waitlist')::boolean, allow_waitlist),
    updated_at        = now(),
    updated_by        = v_caller_id
  WHERE id = p_event_id
    AND tenant_id = public.current_tenant_id();

  INSERT INTO public.admin_actions (admin_id, action_type, target_type, target_id, description, metadata, tenant_id)
  VALUES (
    v_caller_id, 'update_event', 'event', p_event_id,
    'Event updated via RPC',
    jsonb_build_object('old_title', v_old_title, 'updated_by_role', v_caller_role),
    public.current_tenant_id()
  );
END;
$function$;

-- 3. Group invite: tenant-scoped group and profile resolution.
CREATE OR REPLACE FUNCTION public.send_group_invite(p_group_id uuid, p_invitee_email text DEFAULT NULL::text, p_invitee_id uuid DEFAULT NULL::uuid)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_caller_id UUID := auth.uid();
  v_caller_role TEXT;
  v_group RECORD;
  v_invitee_profile RECORD;
  v_invite_id UUID;
  v_actual_invitee_id UUID;
BEGIN
  IF v_caller_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated';
  END IF;

  SELECT role INTO v_caller_role
  FROM public.profiles
  WHERE id = v_caller_id
    AND tenant_id = public.current_tenant_id();

  IF v_caller_role = 'employer' THEN
    RAISE EXCEPTION 'Employers cannot send group invites';
  END IF;

  IF NOT public.check_group_rate_limit('invite', 20) THEN
    RAISE EXCEPTION 'Rate limit exceeded. Please try again later.';
  END IF;

  SELECT * INTO v_group
  FROM public.groups
  WHERE id = p_group_id
    AND tenant_id = public.current_tenant_id();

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
    SELECT 1 FROM public.group_members
    WHERE group_id = p_group_id
      AND user_id = v_caller_id
      AND tenant_id = public.current_tenant_id()
  ) THEN
    RAISE EXCEPTION 'Only group members can send invites';
  END IF;

  IF p_invitee_id IS NOT NULL THEN
    v_actual_invitee_id := p_invitee_id;
  ELSIF p_invitee_email IS NOT NULL THEN
    SELECT id, role INTO v_invitee_profile
    FROM public.profiles
    WHERE lower(email) = lower(p_invitee_email)
      AND tenant_id = public.current_tenant_id();

    IF FOUND THEN
      v_actual_invitee_id := v_invitee_profile.id;
    END IF;
  ELSE
    RAISE EXCEPTION 'Must provide invitee_id or invitee_email';
  END IF;

  IF v_actual_invitee_id IS NOT NULL THEN
    SELECT role INTO v_invitee_profile
    FROM public.profiles
    WHERE id = v_actual_invitee_id
      AND tenant_id = public.current_tenant_id();

    IF v_invitee_profile.role = 'employer' THEN
      RAISE EXCEPTION 'Cannot invite employers to groups';
    END IF;

    IF EXISTS (
      SELECT 1 FROM public.group_members
      WHERE group_id = p_group_id
        AND user_id = v_actual_invitee_id
        AND tenant_id = public.current_tenant_id()
    ) THEN
      RAISE EXCEPTION 'User is already a member of this group';
    END IF;
  END IF;

  IF v_group.alumni_only AND v_actual_invitee_id IS NOT NULL THEN
    SELECT role INTO v_invitee_profile
    FROM public.profiles
    WHERE id = v_actual_invitee_id
      AND tenant_id = public.current_tenant_id();
    IF v_invitee_profile.role = 'student' THEN
      RAISE EXCEPTION 'This group is alumni-only. Students cannot be invited.';
    END IF;
  END IF;

  INSERT INTO public.group_invitations (
    group_id, inviter_id, invitee_id, invitee_email, status
  ) VALUES (
    p_group_id, v_caller_id, v_actual_invitee_id, lower(p_invitee_email), 'pending'
  )
  RETURNING id INTO v_invite_id;

  IF v_actual_invitee_id IS NOT NULL THEN
    PERFORM public.create_group_notification(
      v_actual_invitee_id,
      'group_invite_received',
      'Group Invitation',
      'You have been invited to join "' || v_group.name || '"',
      p_group_id,
      jsonb_build_object('invite_id', v_invite_id, 'inviter_id', v_caller_id)
    );
  END IF;

  PERFORM public.log_group_action(p_group_id, 'invite_sent', jsonb_build_object(
    'invitee_id', v_actual_invitee_id,
    'invitee_email', p_invitee_email
  ));

  RETURN v_invite_id;
END;
$function$;

-- 4. Group notification helper: auth check + tenant_id on insert.
CREATE OR REPLACE FUNCTION public.create_group_notification(p_recipient_id uuid, p_type text, p_title text, p_message text, p_group_id uuid DEFAULT NULL::uuid, p_link text DEFAULT NULL::text)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_id uuid;
BEGIN
  PERFORM public.require_feature_flag('groups_enabled');

  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000';
  END IF;

  INSERT INTO public.notifications (
    id,
    recipient_id,
    sender_id,
    type,
    title,
    message,
    link,
    is_read,
    created_at,
    tenant_id
  )
  VALUES (
    gen_random_uuid(),
    p_recipient_id,
    auth.uid(),
    p_type,
    p_title,
    p_message,
    COALESCE(p_link, '/groups/' || p_group_id::text),
    false,
    now(),
    COALESCE((SELECT tenant_id FROM public.groups WHERE id = p_group_id), public.current_tenant_id())
  )
  RETURNING id INTO v_id;

  RETURN v_id;
EXCEPTION WHEN OTHERS THEN
  RETURN NULL;
END;
$function$;

-- 5. Group audit helper: tenant_id on insert.
CREATE OR REPLACE FUNCTION public.log_group_action(p_group_id uuid, p_action text, p_details jsonb DEFAULT '{}'::jsonb)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
BEGIN
  INSERT INTO public.group_audit_log (group_id, actor_id, action, details, tenant_id)
  VALUES (
    p_group_id,
    auth.uid(),
    p_action,
    p_details,
    COALESCE((SELECT tenant_id FROM public.groups WHERE id = p_group_id), public.current_tenant_id())
  );
END;
$function$;

COMMIT;
