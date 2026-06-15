-- Migration: Events module enterprise hardening — RPCs for create/update + waitlist infrastructure
-- Date: 2026-06-15
-- Scope: Events module only

-- =============================================================================
-- 1. ADD allow_waitlist COLUMN TO events (if missing)
-- =============================================================================

ALTER TABLE public.events
ADD COLUMN IF NOT EXISTS allow_waitlist boolean DEFAULT false;

COMMENT ON COLUMN public.events.allow_waitlist IS
'When true and max_attendees is reached, new RSVPs are placed on a waitlist instead of rejected.';

-- =============================================================================
-- 2. CREATE create_event_safe RPC
-- SECURITY DEFINER: admin/super_admin only. Audits to admin_actions.
-- =============================================================================

CREATE OR REPLACE FUNCTION public.create_event_safe(p_event_data jsonb)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_caller_id   uuid := auth.uid();
  v_caller_role text;
  v_new_id      uuid;
  v_now         timestamptz := now();
BEGIN
  -- 1) Must be authenticated
  IF v_caller_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated'
      USING ERRCODE = '28000';
  END IF;

  -- 2) Only admin or super_admin may create events (matches frontend guards)
  SELECT role INTO v_caller_role
  FROM public.profiles
  WHERE id = v_caller_id;

  IF v_caller_role IS NULL OR v_caller_role NOT IN ('admin', 'super_admin') THEN
    RAISE EXCEPTION 'Only admins can create events'
      USING ERRCODE = '42501';
  END IF;

  -- 3) Insert the event with explicit field mapping from JSONB payload
  INSERT INTO public.events (
    title,
    description,
    long_description,
    category,
    event_type,
    start_date,
    end_date,
    registration_deadline,
    venue,
    address,
    virtual_link,
    max_attendees,
    cost,
    price,
    has_cost,
    sponsor_info,
    tags,
    agenda,
    requirements,
    amenities,
    is_published,
    is_public,
    approval_status,
    organizer_id,
    creator_id,
    created_by,
    user_id,
    organizer_name,
    organizer_email,
    organizer_phone,
    allow_volunteering,
    allow_waitlist,
    featured_image_url,
    featured_image_path,
    created_at,
    updated_at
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
      ELSE
        NULL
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
    COALESCE(NULLIF((p_event_data->>'organizer_id')::uuid, NULL), v_caller_id),
    COALESCE(NULLIF((p_event_data->>'creator_id')::uuid, NULL), v_caller_id),
    COALESCE(NULLIF((p_event_data->>'created_by')::uuid, NULL), v_caller_id),
    COALESCE(NULLIF((p_event_data->>'user_id')::uuid, NULL), v_caller_id),
    COALESCE(p_event_data->>'organizer_name', ''),
    COALESCE(p_event_data->>'organizer_email', ''),
    COALESCE(p_event_data->>'organizer_phone', ''),
    COALESCE((p_event_data->>'allow_volunteering')::boolean, false),
    COALESCE((p_event_data->>'allow_waitlist')::boolean, false),
    NULLIF(p_event_data->>'featured_image_url', ''),
    NULLIF(p_event_data->>'featured_image_path', ''),
    v_now,
    v_now
  )
  RETURNING id INTO v_new_id;

  -- 4) Audit log
  INSERT INTO public.admin_actions (
    admin_id,
    action_type,
    target_type,
    target_id,
    description,
    metadata
  ) VALUES (
    v_caller_id,
    'create_event',
    'event',
    v_new_id,
    'Admin created event via RPC',
    jsonb_build_object(
      'title', p_event_data->>'title',
      'created_by_role', v_caller_role
    )
  );

  -- 5) Return the new event id
  RETURN jsonb_build_object('id', v_new_id);
END;
$$;

GRANT EXECUTE ON FUNCTION public.create_event_safe(jsonb) TO authenticated;

COMMENT ON FUNCTION public.create_event_safe(jsonb) IS
'Create an event. Admin/super_admin only. Returns {id: uuid}. Audits to admin_actions.';

-- =============================================================================
-- 3. CREATE update_event_safe RPC
-- SECURITY DEFINER: admin/super_admin or event organizer. Audits to admin_actions.
-- =============================================================================

CREATE OR REPLACE FUNCTION public.update_event_safe(
  p_event_id uuid,
  p_event_data jsonb
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_caller_id   uuid := auth.uid();
  v_caller_role text;
  v_event       record;
  v_old_title   text;
BEGIN
  -- 1) Must be authenticated
  IF v_caller_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated'
      USING ERRCODE = '28000';
  END IF;

  -- 2) Get caller role
  SELECT role INTO v_caller_role
  FROM public.profiles
  WHERE id = v_caller_id;

  -- 3) Get event and verify it exists
  SELECT id, title, organizer_id INTO v_event
  FROM public.events
  WHERE id = p_event_id;

  IF v_event.id IS NULL THEN
    RAISE EXCEPTION 'Event not found'
      USING ERRCODE = 'P0002';
  END IF;

  v_old_title := v_event.title;

  -- 4) Authorize: admin, super_admin, or the event organizer
  IF v_caller_role NOT IN ('admin', 'super_admin')
     AND v_event.organizer_id IS DISTINCT FROM v_caller_id
  THEN
    RAISE EXCEPTION 'Only admins or the event organizer can update this event'
      USING ERRCODE = '42501';
  END IF;

  -- 5) Build dynamic update — only update fields present in p_event_data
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
    tags              = CASE
                          WHEN jsonb_typeof(p_event_data->'tags') = 'array' THEN ARRAY(SELECT jsonb_array_elements_text(p_event_data->'tags'))
                          WHEN p_event_data->>'tags' IS NOT NULL THEN string_to_array(p_event_data->>'tags', ',')
                          ELSE tags
                        END,
    agenda            = CASE
                          WHEN jsonb_typeof(p_event_data->'agenda') = 'array' THEN p_event_data->'agenda'
                          WHEN p_event_data->>'agenda' IS NOT NULL THEN p_event_data->'agenda'
                          ELSE agenda
                        END,
    requirements      = CASE
                          WHEN jsonb_typeof(p_event_data->'requirements') = 'array' THEN ARRAY(SELECT jsonb_array_elements_text(p_event_data->'requirements'))
                          ELSE requirements
                        END,
    amenities         = CASE
                          WHEN jsonb_typeof(p_event_data->'amenities') = 'array' THEN ARRAY(SELECT jsonb_array_elements_text(p_event_data->'amenities'))
                          ELSE amenities
                        END,
    organizer_name    = COALESCE(p_event_data->>'organizer_name', p_event_data->>'organizerName', organizer_name),
    organizer_email   = COALESCE(p_event_data->>'organizer_email', p_event_data->>'organizerEmail', organizer_email),
    organizer_phone   = COALESCE(p_event_data->>'organizer_phone', p_event_data->>'organizerPhone', organizer_phone),
    allow_volunteering = COALESCE((p_event_data->>'allow_volunteering')::boolean, allow_volunteering),
    allow_waitlist    = COALESCE((p_event_data->>'allow_waitlist')::boolean, allow_waitlist),
    updated_at        = now(),
    updated_by        = v_caller_id
  WHERE id = p_event_id;

  -- 6) Audit log
  INSERT INTO public.admin_actions (
    admin_id,
    action_type,
    target_type,
    target_id,
    description,
    metadata
  ) VALUES (
    v_caller_id,
    'update_event',
    'event',
    p_event_id,
    'Event updated via RPC',
    jsonb_build_object(
      'old_title', v_old_title,
      'updated_by_role', v_caller_role
    )
  );
END;
$$;

GRANT EXECUTE ON FUNCTION public.update_event_safe(uuid, jsonb) TO authenticated;

COMMENT ON FUNCTION public.update_event_safe(uuid, jsonb) IS
'Update an event. Allowed for admin, super_admin, or the event organizer. Audits to admin_actions.';

-- =============================================================================
-- 4. WAITLIST PROMOTION TRIGGER
-- When an attendee deletes their row (cancels), promote the first waitlisted
-- attendee to confirmed (FIFO by created_at).
-- =============================================================================

CREATE OR REPLACE FUNCTION public.promote_waitlist_on_cancel()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_next_user_id uuid;
  v_event_title  text;
BEGIN
  -- Only act on DELETE where the attendee was NOT waitlisted
  IF OLD.is_waitlisted = true THEN
    RETURN OLD;
  END IF;

  -- Find the earliest waitlisted attendee for this event
  SELECT ea.user_id, e.title
    INTO v_next_user_id, v_event_title
  FROM public.event_attendees ea
  JOIN public.events e ON e.id = ea.event_id
  WHERE ea.event_id = OLD.event_id
    AND ea.is_waitlisted = true
  ORDER BY ea.created_at ASC
  LIMIT 1;

  IF v_next_user_id IS NOT NULL THEN
    -- Promote them to confirmed
    UPDATE public.event_attendees
    SET is_waitlisted = false,
        attendance_status = 'going',
        updated_at = now()
    WHERE event_id = OLD.event_id
      AND user_id = v_next_user_id;

    -- Notify the promoted user
    PERFORM public.create_notification(
      v_next_user_id,
      'event',
      'Moved off waitlist',
      coalesce(v_event_title, 'An event') || ' — you have been moved from the waitlist to confirmed attendance.',
      '/events/' || OLD.event_id::text,
      jsonb_build_object('event_id', OLD.event_id, 'promoted_from_waitlist', true)
    );
  END IF;

  RETURN OLD;
END;
$$;

-- Drop existing trigger if present to allow idempotent re-runs
DROP TRIGGER IF EXISTS trg_promote_waitlist_on_cancel ON public.event_attendees;

CREATE TRIGGER trg_promote_waitlist_on_cancel
AFTER DELETE ON public.event_attendees
FOR EACH ROW
EXECUTE FUNCTION public.promote_waitlist_on_cancel();

COMMENT ON FUNCTION public.promote_waitlist_on_cancel() IS
'When a confirmed attendee cancels, promote the earliest waitlisted attendee to confirmed (FIFO).';
