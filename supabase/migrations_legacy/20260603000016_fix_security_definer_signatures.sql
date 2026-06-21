-- ============================================================================
-- CRITICAL FIX: Revert breaking signature changes from hardening migration
-- Description: Fixes breaking changes introduced in 20260603_harden_security_definer_functions
--              by restoring original function signatures while preserving auth checks
-- Risk: CRITICAL - Production breaking changes must be reverted
-- ============================================================================

begin;

-- ============================================================================
-- FIX 1: admin_restore_user - Restore original signature
-- ============================================================================
create or replace function public.admin_restore_user(
  target uuid,
  p_reason text default null
)
returns public.profiles
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  caller_id uuid := auth.uid();
  caller_is_admin boolean := public.app_is_admin();
  caller_is_super boolean := public.is_super_admin();
  v_old public.profiles;
  v_new public.profiles;
begin
  -- Auth check (preserved from hardening)
  if caller_id is null then
    raise exception 'unauthorized' using errcode = '42501';
  end if;

  if not caller_is_admin then
    raise exception 'Only admins can restore users' using errcode = '42501';
  end if;

  perform set_config('row_security', 'off', true);

  select * into v_old
  from public.profiles
  where id = target;

  if not found then
    raise exception 'Profile % not found', target using errcode = 'P0002';
  end if;

  if v_old.role = 'super_admin' and not caller_is_super then
    raise exception 'Only super_admin may restore a super_admin' using errcode = '42501';
  end if;

  if coalesce(v_old.is_deleted, false) = false then
    raise exception 'User is not deleted' using errcode = 'P0001';
  end if;

  update public.profiles p
  set
    is_deleted = false,
    is_active = true
  where p.id = target
  returning * into v_new;

  if v_new.is_active then
    insert into public.activity_log(
      description,
      activity_type,
      user_id,
      metadata
    )
    values (
      'Admin restored user',
      'admin_restore_user',
      caller_id,
      jsonb_build_object(
        'target_user_id', target,
        'old_is_deleted', v_old.is_deleted,
        'old_is_active', v_old.is_active,
        'new_is_deleted', v_new.is_deleted,
        'new_is_active', v_new.is_active,
        'reason', p_reason
      )
    );
  end if;

  insert into public.admin_actions(
    admin_id,
    action_type,
    target_type,
    target_id,
    description,
    metadata
  )
  values (
    caller_id,
    'restore_user',
    'profile',
    target,
    'Admin restored soft-deleted user',
    jsonb_build_object(
      'old', to_jsonb(v_old),
      'new', to_jsonb(v_new),
      'reason', p_reason
    )
  );

  return v_new;
end;
$$;

-- Preserve grants
revoke all on function public.admin_restore_user(uuid) from anon;
revoke all on function public.admin_restore_user(uuid, text) from anon;
grant execute on function public.admin_restore_user(uuid) to authenticated;
grant execute on function public.admin_restore_user(uuid, text) to authenticated;

-- ============================================================================
-- FIX 2: upsert_my_degree - Restore original signature
-- ============================================================================
drop function if exists public.upsert_my_degree(uuid, text, text, text, integer, boolean);

create or replace function public.upsert_my_degree(
  p_id uuid default null,
  p_degree_code text default null,
  p_institution_name text default null,
  p_graduation_year int default null,
  p_is_primary boolean default false
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_profile_id uuid := auth.uid();
  v_result_id uuid;
begin
  -- Auth check (preserved from hardening)
  if v_profile_id is null then
    raise exception 'Authentication required';
  end if;

  -- Validate degree_code
  if p_degree_code is null or trim(p_degree_code) = '' then
    raise exception 'Degree code is required' using errcode = 'check_violation';
  end if;
  
  -- Validate graduation_year if provided
  if p_graduation_year is not null and (p_graduation_year < 1900 or p_graduation_year > extract(year from now()) + 10) then
    raise exception 'Invalid graduation year' using errcode = 'check_violation';
  end if;
  
  if p_id is not null then
    -- Update existing
    update public.profile_degrees
    set degree_code = coalesce(p_degree_code, degree_code),
        institution_name = p_institution_name,
        graduation_year = p_graduation_year,
        is_primary = p_is_primary,
        updated_at = now()
    where id = p_id and profile_id = v_profile_id
    returning id into v_result_id;
    
    if v_result_id is null then
      raise exception 'Degree not found or not owned by you' using errcode = '42501';
    end if;
  else
    -- Insert new
    insert into public.profile_degrees (profile_id, degree_code, institution_name, graduation_year, is_primary)
    values (v_profile_id, trim(p_degree_code), p_institution_name, p_graduation_year, p_is_primary)
    returning id into v_result_id;
  end if;
  
  return jsonb_build_object('success', true, 'id', v_result_id);
end;
$$;

-- ============================================================================
-- FIX 3: Remove wrong function and fix admin_delete_user_rpc
-- ============================================================================
drop function if exists public.harden_admin_delete_user_rpc(uuid, text);

-- The actual admin_delete_user_rpc already exists and has auth checks
-- No changes needed to admin_delete_user_rpc - it was already secure

-- ============================================================================
-- FIX 4: verify_my_security_answer - Use correct data source
-- ============================================================================
drop function if exists public.verify_my_security_answer(text);

create or replace function public.verify_my_security_answer(
  p_answer_plaintext text
)
returns boolean
language plpgsql
security definer
set search_path = public
as $$
declare
  v_profile_id uuid := auth.uid();
  v_stored_hash text;
begin
  -- Auth check (preserved from hardening)
  if v_profile_id is null then
    raise exception 'Authentication required';
  end if;

  -- Get stored hash from security_questions table (correct data source)
  select answer_hash into v_stored_hash
  from public.security_questions
  where profile_id = v_profile_id;
  
  if v_stored_hash is null then
    -- No security question set, allow through (original behavior)
    return true;
  end if;
  
  -- Compare using crypt
  return v_stored_hash = crypt(lower(trim(p_answer_plaintext)), v_stored_hash);
end;
$$;

-- ============================================================================
-- CLEANUP: Remove unused functions created by hardening migration
-- ============================================================================
drop function if exists public.upsert_social_link(uuid, text, text);
drop function if exists public.user_block(uuid, text);
drop function if exists public.user_has_permission(uuid, text);
drop function if exists public.user_has_role(uuid, text);
drop function if exists public.whoami_role();

-- ============================================================================
-- FIX 5: Add proper role checks to mentorship scheduling SECURITY DEFINER functions
-- ============================================================================
-- Fix schedule_mentorship_video_session function
create or replace function public.schedule_mentorship_video_session(
  p_mentorship_request_id uuid,
  p_scheduled_start_time timestamptz,
  p_scheduled_end_time timestamptz,
  p_timezone text default 'Asia/Kolkata',
  p_meeting_url text default null,
  p_session_notes text default null,
  p_duration_minutes integer default 30
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_current_user_id uuid := auth.uid();
  v_mentorship_request record;
  v_mentor_email text;
  v_mentee_email text;
  v_result jsonb;
begin
  -- Validate inputs
  if p_mentorship_request_id is null then
    raise exception 'mentorship_request_id is required';
  end if;

  if p_scheduled_start_time is null then
    raise exception 'scheduled_start_time is required';
  end if;

  if p_scheduled_end_time is null then
    raise exception 'scheduled_end_time is required';
  end if;

  if p_scheduled_end_time <= p_scheduled_start_time then
    raise exception 'scheduled_end_time must be after scheduled_start_time';
  end if;

  -- Get mentorship request details
  select mr.*, 
         m.email as mentor_email,
         me.email as mentee_email
  into v_mentorship_request
  from public.mentorship_requests mr
  join public.profiles m on mr.mentor_id = m.id
  join public.profiles me on mr.mentee_id = me.id
  where mr.id = p_mentorship_request_id;

  if not found then
    raise exception 'mentorship_request_not_found';
  end if;

  -- Check if user is authorized (must be mentor or mentee or admin)
  if not (
    v_current_user_id = v_mentorship_request.mentor_id or
    v_current_user_id = v_mentorship_request.mentee_id or
    is_site_admin()
  ) then
    raise exception 'not_authorized' using errcode = '42501';
  end if;

  -- Check if mentorship request is approved
  if v_mentorship_request.status != 'approved' then
    raise exception 'mentorship_request_must_be_approved';
  end if;

  -- Update mentorship request with scheduling details
  update public.mentorship_requests
  set 
    scheduled_start_time = p_scheduled_start_time,
    scheduled_end_time = p_scheduled_end_time,
    is_video_session_scheduled = true,
    meeting_url = coalesce(p_meeting_url, meeting_url),
    session_notes = coalesce(p_session_notes, session_notes),
    duration_minutes = coalesce(p_duration_minutes, duration_minutes, 30),
    updated_at = now()
  where id = p_mentorship_request_id;

  -- Return success
  select jsonb_build_object(
    'success', true,
    'mentorship_request_id', p_mentorship_request_id,
    'mentor_email', v_mentorship_request.mentor_email,
    'mentee_email', v_mentorship_request.mentee_email,
    'scheduled_start_time', p_scheduled_start_time,
    'scheduled_end_time', p_scheduled_end_time,
    'timezone', p_timezone,
    'meeting_url', coalesce(p_meeting_url, v_mentorship_request.meeting_url),
    'message', 'Video session scheduled successfully'
  ) into v_result;

  return v_result;
end;
$$;

-- Fix update_mentorship_google_meet_details function
create or replace function public.update_mentorship_google_meet_details(
  p_mentorship_request_id uuid,
  p_google_meet_link text,
  p_google_calendar_event_id text
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_current_user_id uuid := auth.uid();
  v_mentorship_request record;
  v_result jsonb;
begin
  -- Validate inputs
  if p_mentorship_request_id is null then
    raise exception 'mentorship_request_id is required';
  end if;

  if p_google_meet_link is null then
    raise exception 'google_meet_link is required';
  end if;

  -- Get mentorship request details
  select * into v_mentorship_request
  from public.mentorship_requests
  where id = p_mentorship_request_id;

  if not found then
    raise exception 'mentorship_request_not_found';
  end if;

  -- Check if user is authorized (must be mentor or mentee or admin)
  if not (
    v_current_user_id = v_mentorship_request.mentor_id or
    v_current_user_id = v_mentorship_request.mentee_id or
    is_site_admin()
  ) then
    raise exception 'not_authorized' using errcode = '42501';
  end if;

  -- Update mentorship request with Google Meet details
  update public.mentorship_requests
  set 
    google_meet_link = p_google_meet_link,
    google_calendar_event_id = p_google_calendar_event_id,
    updated_at = now()
  where id = p_mentorship_request_id;

  -- Return success
  select jsonb_build_object(
    'success', true,
    'mentorship_request_id', p_mentorship_request_id,
    'google_meet_link', p_google_meet_link,
    'google_calendar_event_id', p_google_calendar_event_id,
    'message', 'Google Meet details updated successfully'
  ) into v_result;

  return v_result;
end;
$$;

-- Fix update_mentorship_meeting_link function
create or replace function public.update_mentorship_meeting_link(
  p_mentorship_request_id uuid,
  p_meeting_url text,
  p_session_notes text default null
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_current_user_id uuid := auth.uid();
  v_mentorship_request record;
  v_result jsonb;
begin
  -- Validate inputs
  if p_mentorship_request_id is null then
    raise exception 'mentorship_request_id is required';
  end if;

  if p_meeting_url is null then
    raise exception 'meeting_url is required';
  end if;

  -- Get mentorship request details
  select * into v_mentorship_request
  from public.mentorship_requests
  where id = p_mentorship_request_id;

  if not found then
    raise exception 'mentorship_request_not_found';
  end if;

  -- Check if user is authorized (must be mentor or mentee or admin)
  if not (
    v_current_user_id = v_mentorship_request.mentor_id or
    v_current_user_id = v_mentorship_request.mentee_id or
    is_site_admin()
  ) then
    raise exception 'not_authorized' using errcode = '42501';
  end if;

  -- Update mentorship request with meeting link
  update public.mentorship_requests
  set 
    meeting_url = p_meeting_url,
    session_notes = coalesce(p_session_notes, session_notes),
    updated_at = now()
  where id = p_mentorship_request_id;

  -- Return success
  select jsonb_build_object(
    'success', true,
    'mentorship_request_id', p_mentorship_request_id,
    'meeting_url', p_meeting_url,
    'message', 'Meeting link updated successfully'
  ) into v_result;

  return v_result;
end;
$$;

-- Grant execute permissions
grant execute on function public.schedule_mentorship_video_session(uuid, timestamptz, timestamptz, text, text, text, integer) to authenticated;
grant execute on function public.update_mentorship_google_meet_details(uuid, text, text) to authenticated;
grant execute on function public.update_mentorship_meeting_link to authenticated;

-- ============================================================================
-- VALIDATION QUERIES
-- ============================================================================
-- Run these to verify the fixes:
-- 
-- 1. Check function signatures:
-- SELECT proname, pg_get_function_arguments(oid) as args, prorettype::regtype as return_type
-- FROM pg_proc 
-- WHERE proname IN ('admin_restore_user', 'upsert_my_degree', 'verify_my_security_answer')
-- AND pronamespace = 'public'::regnamespace;
--
-- 2. Check for duplicate functions:
-- SELECT proname, count(*) 
-- FROM pg_proc 
-- WHERE proname LIKE '%admin_delete%' OR proname LIKE '%restore_user%'
-- GROUP BY proname HAVING count(*) > 1;
--
-- 3. Verify auth checks are present:
-- SELECT proname, prosecdef, prosrc 
-- FROM pg_proc 
-- WHERE proname IN ('admin_restore_user', 'upsert_my_degree', 'verify_my_security_answer')
-- AND prosecdef = true 
-- AND prosrc LIKE '%auth.uid()%';
-- ============================================================================

commit;
