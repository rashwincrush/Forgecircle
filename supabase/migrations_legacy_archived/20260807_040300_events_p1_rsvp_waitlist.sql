-- Migration: 20260807_040300_events_p1_rsvp_waitlist
-- Purpose: Atomic RSVP/waitlist function, waitlist promotion, and notification fix.

-- 1. Atomic upsert for event_attendees + event_rsvps
CREATE OR REPLACE FUNCTION public.upsert_event_rsvp(
  p_event_id uuid,
  p_user_id uuid,
  p_attendance_status text,
  p_is_waitlisted boolean,
  p_wants_to_volunteer boolean
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
DECLARE
  v_event record;
  v_tenant uuid := public.current_tenant_id();
  v_current_count integer;
BEGIN
  IF v_tenant IS NULL THEN
    RAISE EXCEPTION 'Tenant context missing' USING ERRCODE = 'P0002';
  END IF;

  IF p_user_id IS DISTINCT FROM auth.uid()
     AND NOT public.is_admin_or_event_owner(p_event_id) THEN
    RAISE EXCEPTION 'Forbidden' USING ERRCODE = '42501';
  END IF;

  SELECT id, title, tenant_id, max_attendees, allow_waitlist,
         is_published, approval_status, allow_students, is_deleted
  INTO v_event
  FROM public.events
  WHERE id = p_event_id;

  IF v_event.id IS NULL OR v_event.is_deleted = true THEN
    RAISE EXCEPTION 'Event not found' USING ERRCODE = 'P0002';
  END IF;

  IF v_event.tenant_id IS DISTINCT FROM v_tenant THEN
    RAISE EXCEPTION 'Cross-tenant access denied' USING ERRCODE = '42501';
  END IF;

  -- Admin/owner can RSVP even when not published; other users need a visible event
  IF NOT public.is_admin_or_event_owner(p_event_id) THEN
    IF v_event.approval_status IS DISTINCT FROM 'approved' OR v_event.is_published <> true THEN
      RAISE EXCEPTION 'Event is not open for registration' USING ERRCODE = '42501';
    END IF;
    IF public.current_user_is_student() AND
       NOT public.is_content_visible_to_student(v_event.allow_students, true, true) THEN
      RAISE EXCEPTION 'This event is not open to students' USING ERRCODE = '42501';
    END IF;
  END IF;

  -- Handle cancellation: delete rows
  IF p_attendance_status = 'not_going' THEN
    DELETE FROM public.event_attendees WHERE event_id = p_event_id AND user_id = p_user_id;
    DELETE FROM public.event_rsvps WHERE event_id = p_event_id AND user_id = p_user_id;
    RETURN;
  END IF;

  -- For going status, decide waitlist based on capacity
  IF p_attendance_status = 'going' AND p_is_waitlisted = false THEN
    SELECT COUNT(*) INTO v_current_count
    FROM public.event_attendees
    WHERE event_id = p_event_id
      AND attendance_status = 'going'
      AND is_waitlisted = false;

    IF v_event.max_attendees IS NOT NULL AND v_current_count >= v_event.max_attendees THEN
      IF v_event.allow_waitlist THEN
        p_is_waitlisted := true;
      ELSE
        RAISE EXCEPTION 'Event is full' USING ERRCODE = 'P0002';
      END IF;
    END IF;
  END IF;

  INSERT INTO public.event_attendees (
    event_id, user_id, attendee_id, attendance_status, is_waitlisted, tenant_id
  ) VALUES (
    p_event_id, p_user_id, p_user_id, p_attendance_status, p_is_waitlisted, v_tenant
  )
  ON CONFLICT (event_id, user_id)
  DO UPDATE SET
    attendance_status = EXCLUDED.attendance_status,
    is_waitlisted = EXCLUDED.is_waitlisted,
    attendee_id = COALESCE(public.event_attendees.attendee_id, EXCLUDED.attendee_id),
    updated_at = now();

  INSERT INTO public.event_rsvps (
    event_id, user_id, attendance_status, wants_to_volunteer, tenant_id
  ) VALUES (
    p_event_id, p_user_id, p_attendance_status, p_wants_to_volunteer, v_tenant
  )
  ON CONFLICT (event_id, user_id)
  DO UPDATE SET
    attendance_status = EXCLUDED.attendance_status,
    wants_to_volunteer = EXCLUDED.wants_to_volunteer,
    updated_at = now();
END;
$$;

-- 2. Promote oldest waitlisted attendees when a spot opens
CREATE OR REPLACE FUNCTION public.promote_waitlisted_attendees(p_event_id uuid)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
DECLARE
  v_event record;
  v_current_count integer;
  v_available integer;
  v_rec record;
BEGIN
  SELECT id, max_attendees, allow_waitlist
  INTO v_event
  FROM public.events
  WHERE id = p_event_id AND is_deleted = false;

  IF v_event.id IS NULL OR v_event.allow_waitlist <> true THEN
    RETURN;
  END IF;

  SELECT COUNT(*) INTO v_current_count
  FROM public.event_attendees
  WHERE event_id = p_event_id
    AND attendance_status = 'going'
    AND is_waitlisted = false;

  v_available := GREATEST(0, COALESCE(v_event.max_attendees, 0) - v_current_count);

  IF v_available <= 0 THEN
    RETURN;
  END IF;

  FOR v_rec IN
    SELECT id, user_id
    FROM public.event_attendees
    WHERE event_id = p_event_id
      AND is_waitlisted = true
    ORDER BY created_at ASC, id ASC
    LIMIT v_available
  LOOP
    UPDATE public.event_attendees
    SET is_waitlisted = false,
        attendance_status = 'going',
        updated_at = now()
    WHERE id = v_rec.id;

    UPDATE public.event_rsvps
    SET attendance_status = 'going',
        updated_at = now()
    WHERE event_id = p_event_id AND user_id = v_rec.user_id;

    PERFORM public.dispatch_notification(
      p_recipient_id := v_rec.user_id,
      p_type := 'event_rsvp',
      p_title := 'You are now confirmed',
      p_message := 'A spot opened up and you have been promoted from the waitlist.',
      p_link := '/events/' || p_event_id::text,
      p_metadata := jsonb_build_object('event_id', p_event_id::text, 'is_waitlisted', false)
    );
  END LOOP;
END;
$$;

-- 3. Trigger function for waitlist promotion
CREATE OR REPLACE FUNCTION public.trg_fn_promote_waitlisted_attendees()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
DECLARE
  v_should_promote boolean := false;
BEGIN
  IF TG_OP = 'DELETE' THEN
    v_should_promote := (OLD.is_waitlisted = false AND OLD.attendance_status = 'going');
  ELSIF TG_OP = 'UPDATE' THEN
    v_should_promote := (
      OLD.is_waitlisted = false
      AND (
        NEW.is_waitlisted = true
        OR NEW.attendance_status = 'not_going'
      )
    );
  END IF;

  IF v_should_promote THEN
    PERFORM public.promote_waitlisted_attendees(OLD.event_id);
  END IF;

  IF TG_OP = 'DELETE' THEN
    RETURN OLD;
  ELSE
    RETURN NEW;
  END IF;
END;
$$;

DROP TRIGGER IF EXISTS trg_event_attendees_waitlist_promotion ON public.event_attendees;
CREATE TRIGGER trg_event_attendees_waitlist_promotion
  AFTER DELETE OR UPDATE ON public.event_attendees
  FOR EACH ROW
  WHEN (pg_trigger_depth() = 0)
  EXECUTE FUNCTION public.trg_fn_promote_waitlisted_attendees();

-- 4. Fix RSVP notification to reflect waitlist state
CREATE OR REPLACE FUNCTION public.trg_fn_dispatch_event_attendees()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
DECLARE
  v_event RECORD;
  v_title text;
  v_message text;
BEGIN
  IF TG_OP = 'INSERT' THEN
    SELECT title, created_by INTO v_event FROM public.events WHERE id = new.event_id;

    IF new.is_waitlisted THEN
      v_title := 'Waitlist confirmed';
      v_message := 'You are on the waitlist for "' || COALESCE(v_event.title, 'an event') || '"';
    ELSE
      v_title := 'RSVP confirmed';
      v_message := 'You are attending "' || COALESCE(v_event.title, 'an event') || '"';
    END IF;

    -- Notify attendee
    PERFORM public.dispatch_notification(
      p_recipient_id := new.user_id,
      p_type := 'event_rsvp',
      p_title := v_title,
      p_message := v_message,
      p_link := '/events/' || new.event_id::text,
      p_metadata := jsonb_build_object('event_id', new.event_id::text, 'event_title', v_event.title, 'is_waitlisted', new.is_waitlisted),
      p_idempotency_key := 'event_rsvp_' || new.id::text
    );

    -- Notify organizer
    IF v_event.created_by IS NOT NULL AND v_event.created_by != new.user_id THEN
      PERFORM public.dispatch_notification(
        p_recipient_id := v_event.created_by,
        p_type := 'event',
        p_title := 'New RSVP',
        p_message := 'Someone has RSVP''d to your event "' || COALESCE(v_event.title, '') || '"',
        p_link := '/events/' || new.event_id::text,
        p_metadata := jsonb_build_object('event_id', new.event_id::text, 'attendee_id', new.user_id::text),
        p_idempotency_key := 'event_rsvp_org_' || new.id::text,
        p_sender_id := new.user_id
      );
    END IF;

    RETURN new;
  END IF;
  RETURN new;
END;
$$;
