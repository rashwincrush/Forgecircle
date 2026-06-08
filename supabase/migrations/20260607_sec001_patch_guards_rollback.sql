-- ============================================================================
-- ROLLBACK: SEC-001 Patch -- admin_update_profile_approval_temp Guards
-- Description: Restore the two overloads to their PRE-PATCH state.
--              WARNING: This restores the UNSAFE_SPOOFABLE_GUARD and
--              NO_GUARD_FOUND vulnerabilities. Only use if the patched
--              functions cause workflow breakage.
-- Risk: CRITICAL -- Restores unauthenticated profile approval access
-- Approval Required: YES -- Human approval required
-- ============================================================================

begin;

-- ============================================================================
-- OVERLOAD 1 ROLLBACK: Restore UNSAFE_SPOOFABLE_GUARD version
-- ============================================================================

CREATE OR REPLACE FUNCTION public.admin_update_profile_approval_temp(
  p_user_id uuid,
  p_status text,
  p_admin_id uuid
)
RETURNS boolean
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_is_admin boolean;
BEGIN
  SELECT EXISTS (
    SELECT 1 FROM public.profiles
    WHERE id = p_admin_id
      AND role IN ('admin', 'super_admin')
  ) INTO v_is_admin;

  IF NOT v_is_admin THEN
    RAISE EXCEPTION 'Unauthorized: Admin access required';
  END IF;

  UPDATE public.profiles
  SET approval_status = p_status::profile_approval_status,
      updated_at = now()
  WHERE id = p_user_id;

  RETURN FOUND;
END;
$function$;

-- ============================================================================
-- OVERLOAD 2 ROLLBACK: Restore NO_GUARD_FOUND version
-- ============================================================================

CREATE OR REPLACE FUNCTION public.admin_update_profile_approval_temp(
  p_profile_id uuid,
  p_decision text,
  p_notes text DEFAULT NULL::text
)
RETURNS profiles
LANGUAGE plpgsql
SECURITY DEFINER
AS $function$
DECLARE
  v_old profiles;
  v_new profiles;
  v_new_approval_status profile_approval_status;
  v_new_alumni_status text;
BEGIN
  SELECT * INTO v_old FROM public.profiles WHERE id = p_profile_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Profile % not found', p_profile_id USING errcode = 'P0002';
  END IF;

  IF p_decision = 'approve' THEN
    v_new_approval_status := 'approved';
    v_new_alumni_status := 'approved';
  ELSIF p_decision = 'reject' THEN
    v_new_approval_status := 'rejected';
    v_new_alumni_status := 'rejected';
  ELSE
    RAISE EXCEPTION 'Invalid decision: %', p_decision USING errcode = '22023';
  END IF;

  UPDATE public.profiles p
  SET approval_status = v_new_approval_status,
      is_approved = (v_new_approval_status = 'approved'),
      alumni_verification_status = COALESCE(v_new_alumni_status, p.alumni_verification_status),
      verification_notes = COALESCE(p_notes, p.verification_notes),
      verification_reviewed_by = '9909883e-737a-4144-be21-2f07d1cd1535',
      verification_reviewed_at = now()
  WHERE p.id = p_profile_id
  RETURNING * INTO v_new;

  RETURN v_new;
END;
$function$;

commit;
