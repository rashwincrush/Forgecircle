-- ============================================================================
-- MENTORSHIP BATCH 7: Super Admin Audit Unification
-- Scope: Mentorship module — Admin/Super Admin mentor/mentee status actions
-- Do NOT touch user-role mentorship flows.
-- Do NOT remove profile_approval_audit writes.
-- ============================================================================
--
-- Adds unified audit logging to admin_update_mentor_status and
-- admin_update_mentee_status so that Super Admin mentorship actions
-- appear in mentorship_audit_log alongside user-initiated events.

begin;

-- ============================================================================
-- 1. admin_update_mentor_status — add audit logging
-- ============================================================================

CREATE OR REPLACE FUNCTION public.admin_update_mentor_status(
  p_user_id UUID,
  p_status TEXT
)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
declare
  v_current_user_id uuid := auth.uid();
  v_current_user_role text;
  v_target_role text;
  v_old_mentor_status text;
begin
  if p_user_id is null then
    raise exception 'p_user_id is required';
  end if;

  if p_status is null or p_status = '' then
    raise exception 'p_status is required';
  end if;

  if v_current_user_id is null then
    raise exception 'not_authenticated';
  end if;

  -- Get current user's role from profiles table
  select lower(role::text) into v_current_user_role
  from public.profiles
  where id = v_current_user_id;

  if v_current_user_role is null then
    raise exception 'profile_not_found';
  end if;

  -- Check if current user is admin or super_admin
  if v_current_user_role not in ('admin', 'super_admin') then
    raise exception 'not_authorized';
  end if;

  -- Get target user's role and old mentor_status
  select lower(role::text), lower(coalesce(mentor_status, ''))
  into v_target_role, v_old_mentor_status
  from public.profiles
  where id = p_user_id;

  if v_target_role is null then
    raise exception 'profile_not_found';
  end if;

  if v_target_role = 'student' then
    raise exception 'students_cannot_be_mentors';
  end if;

  -- Update profiles.mentor_status
  update public.profiles
     set mentor_status = lower(p_status),
         updated_at = now()
   where id = p_user_id;

  if not found then
    raise exception 'profile_not_found';
  end if;

  -- Also update mentors.status if the user has a mentors record
  update public.mentors
     set status = lower(p_status),
         updated_at = now()
   where user_id = p_user_id;

  -- Unified audit log (defensive: do not fail the update if audit fails)
  BEGIN
    PERFORM public.log_mentorship_audit(
      v_current_user_id,
      v_current_user_role,
      'mentor_profile',
      p_user_id,
      CASE lower(p_status)
        WHEN 'approved'  THEN 'mentor_approved'
        WHEN 'rejected'  THEN 'mentor_rejected'
        ELSE 'mentor_status_changed'
      END,
      v_old_mentor_status,
      lower(p_status),
      NULL,
      jsonb_build_object('target_user_id', p_user_id, 'target_role', v_target_role)
    );
  EXCEPTION WHEN OTHERS THEN
    NULL;
  END;
end;
$$;

-- ============================================================================
-- 2. admin_update_mentee_status — add audit logging
-- ============================================================================

CREATE OR REPLACE FUNCTION public.admin_update_mentee_status(
  p_user_id UUID,
  p_status TEXT
)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
declare
  v_role text := lower(coalesce(
    nullif(current_setting('request.jwt.claims', true), '')::jsonb -> 'app_metadata' ->> 'role',
    nullif(current_setting('request.jwt.claims', true), '')::jsonb ->> 'role',
    ''
  ));
  v_old_mentee_status text;
  v_admin_id uuid := auth.uid();
begin
  if p_user_id is null then
    raise exception 'p_user_id is required';
  end if;

  if p_status is null or p_status = '' then
    raise exception 'p_status is required';
  end if;

  if v_role not in ('admin', 'super_admin') then
    raise exception 'not_authorized';
  end if;

  -- Capture old mentee_status
  select lower(coalesce(mentee_status, ''))
  into v_old_mentee_status
  from public.profiles
  where id = p_user_id;

  update public.profiles
     set mentee_status = lower(p_status),
         updated_at = now()
   where id = p_user_id;

  if not found then
    raise exception 'profile_not_found';
  end if;

  -- Unified audit log (defensive: do not fail the update if audit fails)
  BEGIN
    PERFORM public.log_mentorship_audit(
      v_admin_id,
      v_role,
      'mentee_profile',
      p_user_id,
      CASE lower(p_status)
        WHEN 'approved'  THEN 'mentee_approved'
        WHEN 'rejected'  THEN 'mentee_rejected'
        ELSE 'mentee_status_changed'
      END,
      v_old_mentee_status,
      lower(p_status),
      NULL,
      jsonb_build_object('target_user_id', p_user_id)
    );
  EXCEPTION WHEN OTHERS THEN
    NULL;
  END;
end;
$$;

commit;
