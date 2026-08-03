-- ============================================================================
-- Migration: wire_dispatch_triggers_part3
-- Created: 2026-08-03
-- Purpose: Create triggers on public.event_attendees, public.event_feedback,
--          and public.dm_messages that call dispatch_notification().
-- ============================================================================

-- Event attendees (INSERT → RSVP confirmation + organizer notification)
CREATE OR REPLACE FUNCTION public.trg_fn_dispatch_event_attendees()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
DECLARE
  v_event RECORD;
BEGIN
  IF TG_OP = 'INSERT' THEN
    SELECT title, created_by INTO v_event FROM public.events WHERE id = new.event_id;
    PERFORM public.dispatch_notification(
      p_recipient_id := new.user_id,
      p_type := 'event_rsvp',
      p_title := 'RSVP confirmed',
      p_message := 'You are attending "' || COALESCE(v_event.title, 'an event') || '"',
      p_link := '/events/' || new.event_id::text,
      p_metadata := jsonb_build_object('event_id', new.event_id::text, 'event_title', v_event.title),
      p_idempotency_key := 'event_rsvp_' || new.id::text
    );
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
  END IF;
  RETURN new;
END;
$$;

DROP TRIGGER IF EXISTS trg_dispatch_event_attendees ON public.event_attendees;
CREATE TRIGGER trg_dispatch_event_attendees
  AFTER INSERT ON public.event_attendees
  FOR EACH ROW EXECUTE FUNCTION public.trg_fn_dispatch_event_attendees();

-- Event feedback (INSERT → notify organizer)
CREATE OR REPLACE FUNCTION public.trg_fn_dispatch_event_feedback()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
DECLARE
  v_event RECORD;
BEGIN
  SELECT title, created_by INTO v_event FROM public.events WHERE id = new.event_id;
  IF v_event.created_by IS NOT NULL THEN
    PERFORM public.dispatch_notification(
      p_recipient_id := v_event.created_by,
      p_type := 'event_feedback',
      p_title := 'New event feedback',
      p_message := 'Feedback received for "' || COALESCE(v_event.title, 'your event') || '"',
      p_link := '/events/' || new.event_id::text,
      p_metadata := jsonb_build_object('event_id', new.event_id::text, 'feedback_id', new.id::text, 'user_id', new.user_id::text, 'event_title', v_event.title),
      p_idempotency_key := 'event_feedback_' || new.id::text,
      p_sender_id := new.user_id
    );
  END IF;
  RETURN new;
END;
$$;

DROP TRIGGER IF EXISTS trg_dispatch_event_feedback ON public.event_feedback;
CREATE TRIGGER trg_dispatch_event_feedback
  AFTER INSERT ON public.event_feedback
  FOR EACH ROW EXECUTE FUNCTION public.trg_fn_dispatch_event_feedback();

-- DM messages (INSERT → notify other participant)
CREATE OR REPLACE FUNCTION public.trg_fn_dispatch_dm_messages()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
DECLARE
  v_thread RECORD;
  v_recipient_id UUID;
  v_sender_name TEXT;
BEGIN
  SELECT user_a, user_b INTO v_thread FROM public.dm_threads WHERE id = new.thread_id;
  v_recipient_id := CASE WHEN v_thread.user_a = new.sender_id THEN v_thread.user_b ELSE v_thread.user_a END;
  SELECT COALESCE(first_name || ' ' || last_name, email) INTO v_sender_name FROM public.profiles WHERE id = new.sender_id;
  PERFORM public.dispatch_notification(
    p_recipient_id := v_recipient_id,
    p_type := 'new_message',
    p_title := 'New message',
    p_message := COALESCE(v_sender_name, 'Someone') || ' sent you a message',
    p_link := '/messages/' || new.thread_id::text,
    p_metadata := jsonb_build_object('thread_id', new.thread_id::text, 'message_id', new.id::text, 'sender_id', new.sender_id::text, 'sender_name', v_sender_name),
    p_idempotency_key := 'dm_' || new.id::text,
    p_sender_id := new.sender_id
  );
  RETURN new;
END;
$$;

DROP TRIGGER IF EXISTS trg_dispatch_dm_messages ON public.dm_messages;
CREATE TRIGGER trg_dispatch_dm_messages
  AFTER INSERT ON public.dm_messages
  FOR EACH ROW EXECUTE FUNCTION public.trg_fn_dispatch_dm_messages();
