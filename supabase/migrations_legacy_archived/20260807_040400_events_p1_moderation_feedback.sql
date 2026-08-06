-- Migration: 20260807_040400_events_p1_moderation_feedback
-- Purpose: Moderation consistency, re-approval on edit, feedback CSV fix, attendance counts, connection safety.

-- 1. Add missing notification types
INSERT INTO public.notification_type_registry (
  type, module, category, display_name, description, severity, audience,
  is_bell_worthy, is_bell_visible, default_link, email_template_key,
  default_channels, frontend_severity, toast_worthy, action_required, is_active
)
VALUES
  ('event_rsvp', 'events', 'events', 'RSVP Update', 'Event RSVP or waitlist update', 'P2_medium', 'user', true, true, NULL, 'events_rsvp_confirmation', ARRAY['in_app','email']::text[], 'info', true, false, true),
  ('event_feedback', 'events', 'events', 'Feedback Submitted', 'New feedback for an event you organize', 'P2_medium', 'user', true, true, NULL, 'event_feedback_submitted', ARRAY['in_app','email']::text[], 'info', true, false, true),
  ('event_rejected', 'events', 'events', 'Event Rejected', 'Your event was rejected by a moderator', 'P1_high', 'user', true, true, NULL, 'events_rejected', ARRAY['in_app','email']::text[], 'error', true, true, true),
  ('event_cancelled', 'events', 'events', 'Event Cancelled', 'An event you registered for was cancelled', 'P1_high', 'user', true, true, NULL, 'events_cancelled', ARRAY['in_app','email']::text[], 'error', true, false, true)
ON CONFLICT (type) DO UPDATE SET
  module = EXCLUDED.module,
  category = EXCLUDED.category,
  display_name = EXCLUDED.display_name,
  description = EXCLUDED.description,
  severity = EXCLUDED.severity,
  audience = EXCLUDED.audience,
  is_bell_worthy = EXCLUDED.is_bell_worthy,
  is_bell_visible = EXCLUDED.is_bell_visible,
  default_link = EXCLUDED.default_link,
  email_template_key = EXCLUDED.email_template_key,
  default_channels = EXCLUDED.default_channels,
  frontend_severity = EXCLUDED.frontend_severity,
  toast_worthy = EXCLUDED.toast_worthy,
  action_required = EXCLUDED.action_required,
  is_active = EXCLUDED.is_active;

-- 2. Fix update_event_safe to re-moderate approved events on non-admin edit
CREATE OR REPLACE FUNCTION public.update_event_safe(p_event_id uuid, p_event_data jsonb)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
DECLARE
  v_caller_id   uuid := auth.uid();
  v_caller_role text;
  v_event       record;
  v_old_title   text;
  v_old_approval_status public.approval_status;
  v_old_is_published boolean;
  v_is_admin    boolean;
  v_allow_students boolean;
BEGIN
  IF v_caller_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000';
  END IF;

  v_caller_role := public.app_role_of(v_caller_id);

  SELECT id, title, organizer_id, approval_status, is_published
  INTO v_event
  FROM public.events
  WHERE id = p_event_id
    AND tenant_id = public.current_tenant_id();

  IF v_event.id IS NULL THEN
    RAISE EXCEPTION 'Event not found' USING ERRCODE = 'P0002';
  END IF;

  v_is_admin := public.app_is_admin_of(v_caller_id)
             OR public.has_tenant_permission(public.current_tenant_id(), 'events.manage');

  IF NOT (
    v_is_admin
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
  v_old_approval_status := v_event.approval_status;
  v_old_is_published := v_event.is_published;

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
    is_published      = CASE
                          WHEN v_is_admin THEN COALESCE((p_event_data->>'is_published')::boolean, is_published)
                          WHEN v_old_approval_status = 'approved' AND v_old_is_published THEN false
                          ELSE COALESCE((p_event_data->>'is_published')::boolean, is_published)
                        END,
    approval_status   = CASE
                          WHEN v_is_admin THEN COALESCE((p_event_data->>'approval_status')::public.approval_status, v_old_approval_status)
                          WHEN v_old_approval_status = 'approved' AND v_old_is_published THEN 'pending'::public.approval_status
                          ELSE v_old_approval_status
                        END,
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
$$;

-- 3. Fix admin_approve_event to use canonical authz and notify organizer
CREATE OR REPLACE FUNCTION public.admin_approve_event(p_event_id uuid)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
DECLARE
  v_caller_id uuid := auth.uid();
  v_event record;
  v_tenant uuid := current_tenant_id();
BEGIN
  IF NOT public.check_admin_rate_limit('admin_approve_event', 30, 60) THEN
    RAISE EXCEPTION 'Rate limit exceeded for admin actions. Please slow down.' USING ERRCODE = '42901';
  END IF;
  PERFORM public.require_feature_flag('events_enabled');
  IF v_caller_id IS NULL THEN RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000'; END IF;

  IF NOT (public.app_is_admin_of(v_caller_id) OR public.has_tenant_permission(v_tenant, 'events.manage')) THEN
    RAISE EXCEPTION 'Only admins can approve events' USING ERRCODE = '42501';
  END IF;

  SELECT id, title, created_by, created_by, organizer_id, approval_status, is_published
  INTO v_event
  FROM public.events
  WHERE id = p_event_id AND (tenant_id = v_tenant OR public.is_platform_admin());

  IF v_event.id IS NULL THEN RAISE EXCEPTION 'Event not found' USING ERRCODE = 'P0002'; END IF;
  IF v_event.approval_status = 'approved' AND v_event.is_published THEN RAISE EXCEPTION 'Event is already approved' USING ERRCODE = '23514'; END IF;

  UPDATE public.events
  SET approval_status = 'approved',
      is_published = true,
      reviewed_by = v_caller_id,
      reviewed_at = now(),
      updated_at = now()
  WHERE id = p_event_id AND (tenant_id = v_tenant OR public.is_platform_admin());

  INSERT INTO public.admin_actions (admin_id, action_type, target_type, target_id, description, metadata, tenant_id)
  VALUES (v_caller_id, 'approve_event', 'event', p_event_id, 'Admin approved event',
    jsonb_build_object('event_title', v_event.title, 'created_by', v_event.created_by, 'previous_status', v_event.approval_status), v_tenant);

  IF v_event.created_by IS NOT NULL THEN
    PERFORM public.dispatch_notification(
      p_recipient_id := v_event.created_by,
      p_type := 'event_published',
      p_title := 'Event approved',
      p_message := 'Your event "' || COALESCE(v_event.title, '') || '" has been approved and is now live.',
      p_link := '/events/' || p_event_id::text,
      p_metadata := jsonb_build_object('event_id', p_event_id::text, 'event_title', v_event.title)
    );
  END IF;
END;
$$;

-- 4. Fix admin_reject_event to use canonical authz and notify organizer
CREATE OR REPLACE FUNCTION public.admin_reject_event(p_event_id uuid, p_reason text DEFAULT NULL::text)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
DECLARE
  v_caller_id uuid := auth.uid();
  v_event record;
  v_tenant uuid := current_tenant_id();
BEGIN
  IF NOT public.check_admin_rate_limit('admin_reject_event', 30, 60) THEN
    RAISE EXCEPTION 'Rate limit exceeded for admin actions. Please slow down.' USING ERRCODE = '42901';
  END IF;
  PERFORM public.require_feature_flag('events_enabled');
  IF v_caller_id IS NULL THEN RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000'; END IF;

  IF NOT (public.app_is_admin_of(v_caller_id) OR public.has_tenant_permission(v_tenant, 'events.manage')) THEN
    RAISE EXCEPTION 'Only admins can reject events' USING ERRCODE = '42501';
  END IF;

  SELECT id, title, created_by, created_by, organizer_id, approval_status
  INTO v_event
  FROM public.events
  WHERE id = p_event_id AND (tenant_id = v_tenant OR public.is_platform_admin());

  IF v_event.id IS NULL THEN RAISE EXCEPTION 'Event not found' USING ERRCODE = 'P0002'; END IF;
  IF v_event.approval_status = 'rejected' THEN RAISE EXCEPTION 'Event is already rejected' USING ERRCODE = '23514'; END IF;

  UPDATE public.events
  SET approval_status = 'rejected',
      rejection_reason = p_reason,
      is_published = false,
      reviewed_by = v_caller_id,
      reviewed_at = now(),
      updated_at = now()
  WHERE id = p_event_id AND (tenant_id = v_tenant OR public.is_platform_admin());

  INSERT INTO public.admin_actions (admin_id, action_type, target_type, target_id, description, metadata, tenant_id)
  VALUES (v_caller_id, 'reject_event', 'event', p_event_id, 'Admin rejected event',
    jsonb_build_object('event_title', v_event.title, 'created_by', v_event.created_by, 'previous_status', v_event.approval_status, 'rejection_reason', p_reason), v_tenant);

  IF v_event.created_by IS NOT NULL THEN
    PERFORM public.dispatch_notification(
      p_recipient_id := v_event.created_by,
      p_type := 'event_rejected',
      p_title := 'Event rejected',
      p_message := 'Your event "' || COALESCE(v_event.title, '') || '" was not approved. Reason: ' || COALESCE(p_reason, 'No reason provided.'),
      p_link := '/events/' || p_event_id::text,
      p_metadata := jsonb_build_object('event_id', p_event_id::text, 'event_title', v_event.title, 'rejection_reason', p_reason)
    );
  END IF;
END;
$$;

-- 5. Fix admin_get_event_feedback_csv to use real columns
CREATE OR REPLACE FUNCTION public.admin_get_event_feedback_csv(p_event_id uuid)
RETURNS text
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
DECLARE
  v_ok boolean;
  v_csv text;
  v_q char(1) := chr(34);
BEGIN
  IF public.is_data_action_blocked() THEN
    RAISE EXCEPTION 'Data export is blocked for support agents and during view-as mode' USING ERRCODE = '42501';
  END IF;

  v_ok := public.is_admin_or_event_owner(p_event_id);
  IF NOT v_ok THEN
    RAISE EXCEPTION 'Forbidden: You must be an admin or event organizer' USING ERRCODE = '42501';
  END IF;

  SELECT string_agg(
    coalesce(user_name, 'Anonymous') || ',' ||
    coalesce(rating::text, '') || ',' ||
    coalesce(v_q || replace(replace(feedback_text, v_q, v_q || v_q), E'\n', ' ') || v_q, '') || ',' ||
    coalesce(created_at::text, ''),
    E'\n'
  ) INTO v_csv
  FROM (
    SELECT
      u.first_name || ' ' || u.last_name AS user_name,
      COALESCE(ef.overall_rating, ef.rating) AS rating,
      COALESCE(ef.comments, ef.comment) AS feedback_text,
      ef.created_at
    FROM public.event_feedback ef
    JOIN public.profiles u ON u.id = ef.user_id
    WHERE ef.event_id = p_event_id
    ORDER BY ef.created_at DESC
  ) AS feedback_data;

  IF v_csv IS NULL THEN
    v_csv := 'No feedback found for this event';
  END IF;

  RETURN v_csv;
END;
$$;

-- 6. Fix get_event_attendance_counts to use event_attendees
CREATE OR REPLACE FUNCTION public.get_event_attendance_counts(p_event_ids uuid[])
RETURNS TABLE(event_id uuid, total_attendees integer)
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
  SELECT requested.id AS event_id,
         COALESCE(COUNT(a.id) FILTER (WHERE a.attendance_status = 'going' AND a.is_waitlisted = false), 0)::int AS total_attendees
  FROM UNNEST(p_event_ids) AS requested(id)
  JOIN public.events e ON e.id = requested.id AND e.tenant_id = public.current_tenant_id()
  LEFT JOIN public.event_attendees a ON a.event_id = requested.id
  WHERE public.is_event_visible_to_user(e.id)
     OR public.is_admin_or_event_owner(e.id)
  GROUP BY requested.id;
$$;

-- 7. Fix request_connection_for_event to verify event visibility
CREATE OR REPLACE FUNCTION public.request_connection_for_event(p_event_id uuid)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
DECLARE
  v_requester uuid := auth.uid();
  v_organizer uuid;
  v_event record;
  v_existing record;
  v_conn_id uuid;
  v_tenant uuid;
BEGIN
  IF v_requester IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not authenticated');
  END IF;

  SELECT id, created_by, organizer_id, tenant_id INTO v_event
  FROM public.events
  WHERE id = p_event_id AND is_deleted = false;

  IF v_event.id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Event not found');
  END IF;

  IF v_event.tenant_id IS DISTINCT FROM public.current_tenant_id() THEN
    RETURN jsonb_build_object('success', false, 'error', 'Cross-tenant access denied');
  END IF;

  IF NOT public.is_event_visible_to_user(p_event_id) AND NOT public.is_admin_or_event_owner(p_event_id) THEN
    RETURN jsonb_build_object('success', false, 'error', 'Event is not visible to you');
  END IF;

  v_organizer := COALESCE(v_event.organizer_id, v_event.created_by);

  IF v_organizer IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Event has no organizer');
  END IF;

  IF v_requester = v_organizer THEN
    RETURN jsonb_build_object('success', false, 'error', 'Cannot connect to yourself');
  END IF;

  SELECT * INTO v_existing FROM public.connections
  WHERE (requester_id = v_requester AND recipient_id = v_organizer)
     OR (requester_id = v_organizer AND recipient_id = v_requester)
  LIMIT 1;

  IF v_existing.id IS NOT NULL THEN
    RETURN jsonb_build_object('success', true, 'connection_id', v_existing.id, 'status', v_existing.status, 'message', 'Connection already exists');
  END IF;

  v_tenant := public.current_tenant_id();

  INSERT INTO public.connections (requester_id, recipient_id, status, created_at, tenant_id)
  VALUES (v_requester, v_organizer, 'pending', now(), v_tenant)
  RETURNING id INTO v_conn_id;

  RETURN jsonb_build_object('success', true, 'connection_id', v_conn_id, 'status', 'pending');
END;
$$;
