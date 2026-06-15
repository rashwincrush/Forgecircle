-- ============================================================================
-- MENTORSHIP ENTERPRISE HARDENING
-- 1. admin_update_mentor_status: accept p_reason + log it
-- 2. mentors table: auto-updated_at trigger
-- ============================================================================

-- 1. Update admin_update_mentor_status to accept optional reason and include in audit
CREATE OR REPLACE FUNCTION public.admin_update_mentor_status(
  p_user_id UUID,
  p_status TEXT,
  p_reason TEXT DEFAULT NULL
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
      p_reason,
      jsonb_build_object('target_user_id', p_user_id, 'target_role', v_target_role, 'admin_reason', p_reason)
    );
  EXCEPTION WHEN OTHERS THEN
    NULL;
  END;
end;
$$;

COMMENT ON FUNCTION public.admin_update_mentor_status IS
  'Admin-only mentor status update with optional rejection reason and audit logging.';

-- 2. Auto-updated_at trigger for mentors table
CREATE OR REPLACE FUNCTION public.set_mentors_updated_at()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_set_mentors_updated_at ON public.mentors;
CREATE TRIGGER trg_set_mentors_updated_at
  BEFORE UPDATE ON public.mentors
  FOR EACH ROW
  EXECUTE FUNCTION public.set_mentors_updated_at();

-- 3. Grant execute on updated function signature
GRANT EXECUTE ON FUNCTION public.admin_update_mentor_status(UUID, TEXT, TEXT) TO authenticated;

-- ============================================================================
-- End: Mentorship Admin Reason + Auto Timestamp Trigger
-- ============================================================================
