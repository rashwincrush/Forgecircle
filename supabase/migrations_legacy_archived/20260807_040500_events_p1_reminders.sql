-- Migration: 20260807_040500_events_p1_reminders
-- Purpose: Fix broken event reminder function and helper.

-- Per-event reminder helper; caller must set current_tenant_id context
CREATE OR REPLACE FUNCTION public.notify_event_reminder(
  p_event_id uuid,
  p_reminder_type text
)
RETURNS integer
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
DECLARE
  v_count int := 0;
  v_event_title text;
  v_event record;
  v_recipient record;
  v_sent_column text;
  v_message text;
  v_link text;
  v_idempotency_prefix text;
BEGIN
  SELECT id, title, tenant_id
  INTO v_event
  FROM public.events
  WHERE id = p_event_id
    AND is_deleted = false
    AND is_published = true
    AND approval_status = 'approved';

  IF v_event.id IS NULL THEN
    RETURN 0;
  END IF;

  IF v_event.tenant_id IS DISTINCT FROM public.current_tenant_id() THEN
    RETURN 0;
  END IF;

  v_link := '/events/' || p_event_id::text;

  IF p_reminder_type = '24h' THEN
    v_message := 'Your event starts in 24 hours. Don''t forget to attend!';
    v_sent_column := 'reminder_1day_sent_at';
    v_idempotency_prefix := 'event_24h_reminder';
  ELSIF p_reminder_type = '1h' THEN
    v_message := 'Your event starts in about 1 hour. Get ready!';
    v_sent_column := 'reminder_1hour_sent_at';
    v_idempotency_prefix := 'event_1h_reminder';
  ELSE
    RETURN 0;
  END IF;

  FOR v_recipient IN
    SELECT ea.user_id
    FROM public.event_attendees ea
    WHERE ea.event_id = p_event_id
      AND ea.is_waitlisted = false
      AND ea.attendance_status NOT IN ('cancelled', 'no_show', 'not_going')
  LOOP
    PERFORM public.dispatch_notification(
      p_recipient_id := v_recipient.user_id,
      p_type := 'event_reminder',
      p_title := 'Event Reminder: ' || v_event.title,
      p_message := v_message,
      p_link := v_link,
      p_metadata := jsonb_build_object('entity_id', p_event_id::text, 'entity_type', 'event', 'reminder_type', p_reminder_type, 'event_title', v_event.title),
      p_idempotency_key := v_idempotency_prefix || '_' || p_event_id::text || '_' || v_recipient.user_id::text
    );

    EXECUTE format(
      'UPDATE public.event_attendees SET %I = now() WHERE event_id = $1 AND user_id = $2 AND %I IS NULL',
      v_sent_column, v_sent_column
    ) USING p_event_id, v_recipient.user_id;

    v_count := v_count + 1;
  END LOOP;

  RETURN v_count;
END;
$$;

-- Fix main reminder dispatcher to be tenant-aware, use event_attendees, and call dispatch_notification
CREATE OR REPLACE FUNCTION public.send_event_reminders()
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
DECLARE
  v_tenant record;
  v_event record;
  v_total_24h int := 0;
  v_total_1h int := 0;
BEGIN
  PERFORM public.require_feature_flag('events_enabled');
  PERFORM public.require_feature_flag('event_rsvps_enabled');
  PERFORM public.require_feature_flag('notifications_enabled');

  FOR v_tenant IN
    SELECT id FROM public.tenants WHERE is_active = true
  LOOP
    -- Set tenant context for all helper calls in this iteration
    PERFORM set_config('app.current_tenant_id', v_tenant.id::text, true);

    -- 24 hour reminders
    FOR v_event IN
      SELECT e.id, e.title
      FROM public.events e
      WHERE e.tenant_id = v_tenant.id
        AND e.is_deleted = false
        AND e.is_published = true
        AND e.approval_status = 'approved'
        AND e.start_date > now()
        AND e.start_date <= now() + interval '25 hours'
        AND e.start_date > now() + interval '23 hours'
    LOOP
      v_total_24h := v_total_24h + public.notify_event_reminder(v_event.id, '24h');
    END LOOP;

    -- 1 hour reminders
    FOR v_event IN
      SELECT e.id, e.title
      FROM public.events e
      WHERE e.tenant_id = v_tenant.id
        AND e.is_deleted = false
        AND e.is_published = true
        AND e.approval_status = 'approved'
        AND e.start_date > now()
        AND e.start_date <= now() + interval '2 hours'
        AND e.start_date > now() + interval '30 minutes'
    LOOP
      v_total_1h := v_total_1h + public.notify_event_reminder(v_event.id, '1h');
    END LOOP;
  END LOOP;

  RETURN jsonb_build_object(
    'success', true,
    'total_24h', v_total_24h,
    'total_1h', v_total_1h
  );
END;
$$;

-- Keep old per-event helper name for any edge callers
CREATE OR REPLACE FUNCTION public.notify_event_reminders_24h(p_event_id uuid)
RETURNS integer
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
DECLARE
  v_count int := 0;
  v_event record;
  v_recipient record;
BEGIN
  SELECT id, title, tenant_id
  INTO v_event
  FROM public.events
  WHERE id = p_event_id
    AND is_deleted = false
    AND is_published = true
    AND approval_status = 'approved';

  IF v_event.id IS NULL OR v_event.tenant_id IS DISTINCT FROM public.current_tenant_id() THEN
    RETURN 0;
  END IF;

  FOR v_recipient IN
    SELECT ea.user_id
    FROM public.event_attendees ea
    WHERE ea.event_id = p_event_id
      AND ea.is_waitlisted = false
      AND ea.attendance_status NOT IN ('cancelled', 'no_show', 'not_going')
      AND ea.reminder_1day_sent_at IS NULL
  LOOP
    PERFORM public.dispatch_notification(
      p_recipient_id := v_recipient.user_id,
      p_type := 'event_reminder',
      p_title := 'Event reminder: ' || v_event.title,
      p_message := 'Your event "' || v_event.title || '" starts in 24 hours.',
      p_link := '/events/' || p_event_id::text,
      p_metadata := jsonb_build_object('entity_id', p_event_id::text, 'entity_type', 'event', 'reminder_type', '24h'),
      p_idempotency_key := 'event_24h_reminder_' || p_event_id::text || '_' || v_recipient.user_id::text
    );

    UPDATE public.event_attendees
    SET reminder_1day_sent_at = now()
    WHERE event_id = p_event_id
      AND user_id = v_recipient.user_id
      AND reminder_1day_sent_at IS NULL;

    v_count := v_count + 1;
  END LOOP;

  RETURN v_count;
END;
$$;
