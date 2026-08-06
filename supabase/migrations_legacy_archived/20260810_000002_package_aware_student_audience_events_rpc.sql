-- Migration: 20260810_000002_package_aware_student_audience_events_rpc
-- Purpose: Fix P0 role-reference bugs in create_event_safe / update_event_safe
--          and persist package-aware allow_students.

CREATE OR REPLACE FUNCTION public.create_event_safe(p_event_data jsonb)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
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
  v_approval_status public.approval_status;
  v_allow_students boolean;
BEGIN
  PERFORM public.require_feature_flag('events_enabled');

  IF v_caller_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000';
  END IF;

  IF NOT public.fc_is_fully_approved(v_caller_id) THEN
    RAISE EXCEPTION 'Your account must be approved before you can create events' USING ERRCODE = '42501';
  END IF;

  IF NOT (public.fc_is_admin() OR public.has_tenant_permission(public.current_tenant_id(), 'events.create')) THEN
    RAISE EXCEPTION 'You do not have permission to create events' USING ERRCODE = '42501';
  END IF;

  v_caller_role := public.app_role_of(v_caller_id);

  v_allow_students := CASE
    WHEN NOT public.is_package_supporting_student_audience() THEN true
    ELSE COALESCE((p_event_data->>'allow_students')::boolean, false)
  END;

  v_approval_status := CASE
    WHEN public.fc_is_admin() OR v_caller_role IN ('admin','super_admin') THEN 'approved'::public.approval_status
    ELSE 'pending'::public.approval_status
  END;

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
    featured_image_url, featured_image_path, allow_students, created_at, updated_at, tenant_id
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
      WHEN p_event_data->'agenda' IS NOT NULL THEN p_event_data->'agenda'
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
    v_approval_status,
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
    v_allow_students,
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
    'Event created via RPC',
    jsonb_build_object(
      'title', p_event_data->>'title',
      'created_by_role', v_caller_role,
      'allow_students', v_allow_students
    ),
    public.current_tenant_id()
  );

  RETURN jsonb_build_object('id', v_new_id);
END;
$function$;

CREATE OR REPLACE FUNCTION public.update_event_safe(p_event_id uuid, p_event_data jsonb)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_caller_id   uuid := auth.uid();
  v_caller_role text;
  v_event       record;
  v_old_title   text;
  v_allow_students boolean;
BEGIN
  IF v_caller_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000';
  END IF;

  v_caller_role := public.app_role_of(v_caller_id);

  SELECT id, title, organizer_id INTO v_event
  FROM public.events
  WHERE id = p_event_id
    AND tenant_id = public.current_tenant_id();

  IF v_event.id IS NULL THEN
    RAISE EXCEPTION 'Event not found' USING ERRCODE = 'P0002';
  END IF;

  IF NOT (
    public.fc_is_admin()
    OR public.has_tenant_permission(public.current_tenant_id(), 'events.create')
    OR v_event.organizer_id = v_caller_id
  ) THEN
    RAISE EXCEPTION 'Only admins, the event organizer, or users with events.create permission can update this event' USING ERRCODE = '42501';
  END IF;

  v_allow_students := CASE
    WHEN public.is_package_supporting_student_audience() THEN
      COALESCE((p_event_data->>'allow_students')::boolean, (SELECT allow_students FROM public.events WHERE id = p_event_id))
    ELSE true
  END;

  v_old_title := v_event.title;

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
    agenda            = CASE WHEN jsonb_typeof(p_event_data->'agenda') = 'array' THEN p_event_data->'agenda' WHEN p_event_data->'agenda' IS NOT NULL THEN p_event_data->'agenda' ELSE agenda END,
    requirements      = CASE WHEN jsonb_typeof(p_event_data->'requirements') = 'array' THEN ARRAY(SELECT jsonb_array_elements_text(p_event_data->'requirements')) ELSE requirements END,
    amenities         = CASE WHEN jsonb_typeof(p_event_data->'amenities') = 'array' THEN ARRAY(SELECT jsonb_array_elements_text(p_event_data->'amenities')) ELSE amenities END,
    is_published      = COALESCE((p_event_data->>'is_published')::boolean, is_published),
    is_public         = COALESCE((p_event_data->>'is_public')::boolean, is_public),
    allow_students    = v_allow_students,
    allow_volunteering = COALESCE((p_event_data->>'allow_volunteering')::boolean, allow_volunteering),
    allow_waitlist    = COALESCE((p_event_data->>'allow_waitlist')::boolean, allow_waitlist),
    organizer_name    = COALESCE(p_event_data->>'organizer_name', p_event_data->>'organizerName', organizer_name),
    organizer_email   = COALESCE(p_event_data->>'organizer_email', p_event_data->>'organizerEmail', organizer_email),
    organizer_phone   = COALESCE(p_event_data->>'organizer_phone', p_event_data->>'organizerPhone', organizer_phone),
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
