-- ============================================================================
-- FC-P1: Add global per-user rate limit to mentorship_request_create
-- Finding: #10
-- Risk: Per-mentor limit (3/48h) only. User can spam 3 requests to 10
--        different mentors = 30 requests in 48 hours.
-- Fix: Add a global per-user limit of 10 requests per 48 hours across all
--        mentors, in addition to the existing per-mentor limit.
-- Safety: Additive. Only adds a new check. Existing valid requests unaffected.
-- Base: Uses the latest version from 20260703_000003 (P0-1B batch 2) which
--       already has feature flag + tier gate.
-- ============================================================================

BEGIN;

CREATE OR REPLACE FUNCTION public.mentorship_request_create(
  p_mentor_id uuid,
  p_message text,
  p_goals text
)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $$
declare
  v_mentee_id uuid := auth.uid();
  v_mentee_role text;
  v_mentee_ok boolean;
  v_mentor_ok boolean;
  v_programs_ok boolean;
  v_recent_count integer;
  v_global_count integer;  -- FC-P1: global rate limit counter
  v_has_active_rel boolean;
  v_request_id uuid;
begin
  -- FC-P0-1B: feature-flag + tier gate
  PERFORM public.require_feature_flag('mentorship_enabled');

  -- FC-P0-1B: tier gate
  IF NOT public.require_plan_tier(auth.uid(), ARRAY['plus', 'enterprise', 'employer_pro']) THEN
    RAISE EXCEPTION 'Mentorship tier not available for your plan';
  END IF;

  if v_mentee_id is null then
    raise exception 'Not authenticated' using errcode = '28000';
  end if;

  v_mentee_role := public.get_actor_role(v_mentee_id)::text;
  if v_mentee_role not in ('alumni','student') then
    raise exception 'Only alumni and students can request mentorship' using errcode = '42501';
  end if;

  select (approval_status = 'approved' and coalesce(is_deleted, false) = false and coalesce(is_active, true) = true)
    into v_mentee_ok
  from public.profiles
  where id = v_mentee_id;

  if not v_mentee_ok then
    raise exception 'Mentee profile not eligible for mentorship';
  end if;

  v_programs_ok := public.is_mentee_below_program_limit(v_mentee_id);
  if not v_programs_ok then
    raise exception 'You have reached the maximum of 5 mentorship programs (active or pending).' using errcode = 'P0001';
  end if;

  v_mentor_ok := public.is_mentor_selectable(p_mentor_id);
  if not v_mentor_ok then
    raise exception 'Mentor not available for selection';
  end if;

  select exists (
    select 1
    from public.mentorship_relationships
    where mentor_id = p_mentor_id
      and mentee_id = v_mentee_id
      and status = 'active'
      and end_date is null
  ) into v_has_active_rel;

  if v_has_active_rel then
    raise exception 'You already have an active mentorship with this mentor.';
  end if;

  -- Per-mentor rate limit: max 3 requests in 48 hours to this mentor
  select count(*) into v_recent_count
  from public.mentorship_requests
  where mentee_id = v_mentee_id
    and mentor_id = p_mentor_id
    and created_at >= now() - interval '48 hours';

  if v_recent_count >= 3 then
    raise exception 'You have already sent 3 requests to this mentor in the last 48 hours. Please try again later.' using errcode = 'P0001';
  end if;

  -- FC-P1: Global per-user rate limit: max 10 requests in 48 hours across all mentors
  select count(*) into v_global_count
  from public.mentorship_requests
  where mentee_id = v_mentee_id
    and created_at >= now() - interval '48 hours';

  if v_global_count >= 10 then
    raise exception 'You have reached the maximum of 10 mentorship requests in 48 hours. Please try again later.' using errcode = 'P0001';
  end if;

  insert into public.mentorship_requests (
    mentee_id, mentor_id, status, message, goals
  ) values (
    v_mentee_id, p_mentor_id, 'pending', p_message, p_goals
  ) returning id into v_request_id;

  return v_request_id;
end;
$$;

GRANT EXECUTE ON FUNCTION public.mentorship_request_create(uuid, text, text) TO authenticated;

COMMIT;
