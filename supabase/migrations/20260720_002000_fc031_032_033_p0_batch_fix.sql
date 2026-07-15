-- =============================================================================
-- FC-031 / FC-032 / FC-033 P0 Batch Fix
-- Date: 2026-07-20
-- Applied via: Supabase MCP apply_migration
-- =============================================================================
-- Fixes 3 confirmed P0 gaps from Batch 1 audit (FC-031 to FC-035):
--
-- P0-1 (FC-031): notify_event_reminders_24h() function missing.
--   notify_events_due_in_24h() calls it but the function does not exist
--   in the live DB, causing runtime errors when the cron job runs.
--   Fix: Create the function to send 24h reminder notifications to
--   event attendees who haven't received a reminder yet.
--
-- P0-2 (FC-032): is_member_of_group() does not filter by status.
--   Users with status='left' or status='removed' can still read private
--   groups, see member lists, and post. This is a private group leakage.
--   Fix: Add status = 'active' filter to is_member_of_group().
--   All dependent functions (can_read_group, can_post_group, can_view_group,
--   can_comment_group) inherit the fix automatically.
--
-- P0-3 (FC-033): No server-side rate limiting on send_dm_message().
--   Only client-side 10/min guard exists, easily bypassed.
--   Fix: Add server-side rate limit check (20 messages / 5 minutes per user)
--   using a counting window query on dm_messages.
-- =============================================================================

-- ============================================================================
-- P0-1 (FC-031): Create notify_event_reminders_24h() function
-- ============================================================================

CREATE OR REPLACE FUNCTION public.notify_event_reminders_24h(p_event_id uuid)
RETURNS integer
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = 'public', 'pg_temp'
AS $function$
DECLARE
  v_count int := 0;
  v_event_title text;
  v_recipient record;
BEGIN
  -- Get event title for the notification message
  SELECT e.title INTO v_event_title
  FROM public.events e
  WHERE e.id = p_event_id;

  IF v_event_title IS NULL THEN
    RETURN 0;
  END IF;

  -- Send reminder to each attendee who hasn't received the 1-day reminder yet
  FOR v_recipient IN
    SELECT ea.user_id
    FROM public.event_attendees ea
    WHERE ea.event_id = p_event_id
      AND ea.is_waitlisted = false
      AND ea.attendance_status NOT IN ('cancelled', 'no_show')
      AND ea.reminder_1day_sent_at IS NULL
  LOOP
    -- Create the notification
    PERFORM public.create_notification(
      v_recipient.user_id,
      'event_reminder',
      'Event reminder: ' || v_event_title,
      'Your event "' || v_event_title || '" starts in 24 hours.',
      '/events/' || p_event_id::text,
      '{}'::jsonb
    );

    -- Mark reminder as sent
    UPDATE public.event_attendees
    SET reminder_1day_sent_at = now()
    WHERE event_id = p_event_id
      AND user_id = v_recipient.user_id
      AND reminder_1day_sent_at IS NULL;

    v_count := v_count + 1;
  END LOOP;

  RETURN v_count;
END;
$function$;

REVOKE EXECUTE ON FUNCTION public.notify_event_reminders_24h(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.notify_event_reminders_24h(uuid) TO authenticated, service_role;

-- ============================================================================
-- P0-2 (FC-032): Fix is_member_of_group() to filter by status = 'active'
-- ============================================================================

CREATE OR REPLACE FUNCTION public.is_member_of_group(p_group_id uuid, p_user_id uuid DEFAULT auth.uid())
RETURNS boolean
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
  SELECT EXISTS (
    SELECT 1 FROM public.group_members m
    WHERE m.group_id = p_group_id
      AND m.user_id = p_user_id
      AND m.status = 'active'
  );
$function$;

REVOKE EXECUTE ON FUNCTION public.is_member_of_group(uuid, uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.is_member_of_group(uuid, uuid) TO authenticated, service_role;

-- ============================================================================
-- P0-3 (FC-033): Add server-side rate limiting to send_dm_message()
-- ============================================================================

CREATE OR REPLACE FUNCTION public.send_dm_message(p_thread_id uuid, p_body text, p_client_id text DEFAULT NULL, p_meta jsonb DEFAULT '{}'::jsonb)
RETURNS dm_messages
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v         public.dm_messages;
  v_user_a  uuid;
  v_user_b  uuid;
  v_other   uuid;
  v_role    text;
  v_recent_count int;
BEGIN
  -- FC-P0-1B: feature-flag + tier gate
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

  -- FC-033 P0: Server-side rate limit — max 20 messages per 5 minutes per user
  SELECT count(*) INTO v_recent_count
  FROM public.dm_messages
  WHERE sender_id = auth.uid()
    AND created_at > now() - interval '5 minutes';

  IF v_recent_count >= 20 THEN
    RAISE EXCEPTION 'Rate limit exceeded: maximum 20 messages per 5 minutes'
      USING ERRCODE = '42901';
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
$function$;

-- Keep the simpler overload in sync (it delegates to the main function)
CREATE OR REPLACE FUNCTION public.send_dm_message(p_thread_id uuid, p_content text)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v dm_messages;
BEGIN
  v := public.send_dm_message(p_thread_id, p_content, NULL::text, '{}'::jsonb);
  RETURN v.id;
END;
$function$;

REVOKE EXECUTE ON FUNCTION public.send_dm_message(uuid, text, text, jsonb) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.send_dm_message(uuid, text, text, jsonb) TO authenticated, service_role;

REVOKE EXECUTE ON FUNCTION public.send_dm_message(uuid, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.send_dm_message(uuid, text) TO authenticated, service_role;

-- =============================================================================
-- Verification queries (run after apply to confirm)
-- =============================================================================
-- 1. SELECT proname FROM pg_proc p JOIN pg_namespace n ON p.pronamespace = n.oid
--    WHERE n.nspname = 'public' AND proname = 'notify_event_reminders_24h';
--    Expected: 1 row
--
-- 2. SELECT pg_get_functiondef(p.oid) FROM pg_proc p JOIN pg_namespace n ON p.pronamespace = n.oid
--    WHERE n.nspname = 'public' AND proname = 'is_member_of_group';
--    Expected: contains "AND m.status = 'active'"
--
-- 3. SELECT pg_get_functiondef(p.oid) FROM pg_proc p JOIN pg_namespace n ON p.pronamespace = n.oid
--    WHERE n.nspname = 'public' AND proname = 'send_dm_message';
--    Expected: contains "Rate limit exceeded" and "42901"
