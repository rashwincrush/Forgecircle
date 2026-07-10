-- Rollback for 20260704_000001_fc_p1_remaining_rpc_guards.sql
-- Reverts: news_commenting_enabled flag, RPC guards, group post/comment triggers

BEGIN;

-- Remove triggers
DROP TRIGGER IF EXISTS trg_block_group_comment_when_disabled ON public.group_comments;
DROP TRIGGER IF EXISTS trg_block_group_post_when_disabled ON public.group_posts;
DROP FUNCTION IF EXISTS public.trg_block_group_comment_when_disabled();
DROP FUNCTION IF EXISTS public.trg_block_group_post_when_disabled();

-- Revert rsvp_to_event (admin overload) — remove guard
CREATE OR REPLACE FUNCTION public.rsvp_to_event(p_event_id uuid, p_attendee_id uuid, p_attendance_status_text text)
RETURNS void
LANGUAGE plpgsql
SET search_path TO 'public', 'auth', 'extensions'
AS $function$
BEGIN
  INSERT INTO event_rsvps (event_id, user_id, attendance_status)
  VALUES (p_event_id, p_attendee_id, p_attendance_status_text)
  ON CONFLICT (event_id, user_id) DO
  UPDATE SET attendance_status = EXCLUDED.attendance_status;
END;
$function$;

-- Revert rsvp_to_event (public overload) — remove guard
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

-- Revert get_user_conversations_v2 — remove guard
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

-- Remove news_commenting_enabled flag
DELETE FROM public.feature_flags WHERE key = 'news_commenting_enabled';

COMMIT;
