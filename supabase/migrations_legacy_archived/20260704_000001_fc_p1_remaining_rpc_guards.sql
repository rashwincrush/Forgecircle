-- FC-P1: Remaining RPC feature-flag guards + news_commenting_enabled flag
-- Date: 2026-07-04
-- Branch: fix/p0-boundary-hardening-2026-07-03
-- Target: Non-production ForgeCircle Supabase
--
-- Closes remaining Batch 2/3 gaps:
--   1. get_user_conversations_v2 — add messaging_enabled guard
--   2. rsvp_to_event (2 overloads) — add events_enabled guard
--   3. Group posts/comments — add triggers blocking when groups_enabled is off
--   4. Add news_commenting_enabled feature flag (default true)

BEGIN;

-- 1. Add news_commenting_enabled feature flag (default ON per founder decision)
INSERT INTO public.feature_flags (key, enabled) VALUES
  ('news_commenting_enabled', true)
ON CONFLICT (key) DO NOTHING;

-- 2. Add messaging_enabled guard to get_user_conversations_v2
CREATE OR REPLACE FUNCTION public.get_user_conversations_v2(p_user_id uuid)
RETURNS TABLE(
  conversation_id uuid,
  last_message_at timestamp with time zone,
  created_at timestamp with time zone,
  participant_id uuid,
  participant_name text,
  participant_avatar text,
  is_online boolean,
  unread_count bigint
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
BEGIN
  PERFORM public.require_feature_flag('messaging_enabled');
  RETURN QUERY
  WITH user_conversations AS (
    SELECT cp.conversation_id
    FROM conversation_participants cp
    WHERE cp.user_id = p_user_id
  )
  SELECT
    c.id,
    c.last_message_at,
    c.created_at,
    other_participant.user_id,
    p.full_name,
    p.avatar_url,
    COALESCE(p.is_online, FALSE),
    (
      SELECT COUNT(*)
      FROM public.messages m
      WHERE m.conversation_id = c.id
        AND m.sender_id != p_user_id
        AND m.read_at IS NULL
    ) AS unread_count
  FROM conversations c
  JOIN user_conversations uc ON c.id = uc.conversation_id
  JOIN conversation_participants other_participant ON c.id = other_participant.conversation_id AND other_participant.user_id != p_user_id
  JOIN profiles p ON other_participant.user_id = p.id
  ORDER BY c.last_message_at DESC;
END;
$function$;

-- 3. Add events_enabled guard to rsvp_to_event (public-facing overload)
CREATE OR REPLACE FUNCTION public.rsvp_to_event(event_id uuid, response text DEFAULT 'going'::text)
RETURNS json
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_uid uuid := auth.uid();
  v_event_title text;
  v_capacity int;
  v_going_count int;
  v_allow_waitlist boolean := false;
  v_is_waitlisted boolean := false;
  v_attendee_id uuid;
begin
  PERFORM public.require_feature_flag('events_enabled');
  if v_uid is null then
    raise exception 'Not authenticated';
  end if;

  select
    coalesce(e.title, 'Event') as title,
    e.max_attendees,
    coalesce(e.allow_waitlist, false)
  into v_event_title, v_capacity, v_allow_waitlist
  from public.events e
  where e.id = event_id;

  if not found then
    raise exception 'Event not found';
  end if;

  select count(*)
    into v_going_count
  from public.event_attendees a
  where a.event_id = event_id
    and coalesce(a.is_waitlisted,false) = false
    and a.status in ('going','attending');

  if v_capacity is not null and v_going_count >= v_capacity then
    if v_allow_waitlist then
      v_is_waitlisted := true;
    else
      raise exception 'Event is full';
    end if;
  end if;

  insert into public.event_attendees (id, event_id, user_id, status, is_waitlisted)
  values (gen_random_uuid(), event_id, v_uid, response, v_is_waitlisted)
  on conflict (event_id, user_id) do update
    set status = excluded.status,
        is_waitlisted = excluded.is_waitlisted
  returning id into v_attendee_id;

  perform public.create_notification(
    v_uid,
    'event',
    case when v_is_waitlisted then 'Added to waitlist' else 'RSVP confirmed' end,
    v_event_title || case when v_is_waitlisted then ' — you are on the waitlist' else ' — see you there!' end,
    '/events/' || event_id::text,
    jsonb_build_object('event_id', event_id, 'attendee_id', v_attendee_id, 'status', response, 'waitlist', v_is_waitlisted)
  );

  return json_build_object(
    'attendee_id', v_attendee_id,
    'is_waitlisted', v_is_waitlisted
  );
end;
$function$;

-- 4. Add events_enabled guard to rsvp_to_event (admin/internal overload)
CREATE OR REPLACE FUNCTION public.rsvp_to_event(p_event_id uuid, p_attendee_id uuid, p_attendance_status_text text)
RETURNS void
LANGUAGE plpgsql
SET search_path TO 'public', 'auth', 'extensions'
AS $function$
BEGIN
  PERFORM public.require_feature_flag('events_enabled');
  INSERT INTO event_rsvps (event_id, user_id, attendance_status)
  VALUES (p_event_id, p_attendee_id, p_attendance_status_text)
  ON CONFLICT (event_id, user_id) DO
  UPDATE SET attendance_status = EXCLUDED.attendance_status;
END;
$function$;

-- 5. Add trigger function to block group_posts when groups_enabled is off
CREATE OR REPLACE FUNCTION public.trg_block_group_post_when_disabled()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM public.feature_flags WHERE key = 'groups_enabled' AND enabled = true) THEN
    RAISE EXCEPTION 'Groups feature is not enabled';
  END IF;
  RETURN NEW;
END;
$function$;

DROP TRIGGER IF EXISTS trg_block_group_post_when_disabled ON public.group_posts;
CREATE TRIGGER trg_block_group_post_when_disabled
  BEFORE INSERT ON public.group_posts
  FOR EACH ROW
  EXECUTE FUNCTION public.trg_block_group_post_when_disabled();

-- 6. Add trigger function to block group_comments when groups_enabled is off
CREATE OR REPLACE FUNCTION public.trg_block_group_comment_when_disabled()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM public.feature_flags WHERE key = 'groups_enabled' AND enabled = true) THEN
    RAISE EXCEPTION 'Groups feature is not enabled';
  END IF;
  RETURN NEW;
END;
$function$;

DROP TRIGGER IF EXISTS trg_block_group_comment_when_disabled ON public.group_comments;
CREATE TRIGGER trg_block_group_comment_when_disabled
  BEFORE INSERT ON public.group_comments
  FOR EACH ROW
  EXECUTE FUNCTION public.trg_block_group_comment_when_disabled();

COMMIT;
