-- SEC-001 Patch: admin_update_profile_approval_temp guards
-- Do not apply without human approval

begin;

-- Overload 1: p_user_id, p_status, p_admin_id
-- Fix: UNSAFE_SPOOFABLE_GUARD - add auth.uid() == p_admin_id check
CREATE OR REPLACE FUNCTION public.admin_update_profile_approval_temp(
  p_user_id uuid, p_status text, p_admin_id uuid
)
RETURNS boolean
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE v_is_admin boolean;
BEGIN
  IF auth.uid() IS NULL THEN RAISE EXCEPTION 'not_authenticated'; END IF;
  IF auth.uid() <> p_admin_id THEN RAISE EXCEPTION 'unauthorized_admin_identity_mismatch'; END IF;
  SELECT EXISTS (SELECT 1 FROM public.profiles WHERE id = auth.uid() AND role IN ('admin','super_admin')) INTO v_is_admin;
  IF NOT v_is_admin THEN RAISE EXCEPTION 'admin_access_required'; END IF;
  UPDATE public.profiles SET approval_status = p_status::profile_approval_status, updated_at = now() WHERE id = p_user_id;
  RETURN FOUND;
END;
$function$;

-- Overload 2: p_profile_id, p_decision, p_notes
-- Fix: NO_GUARD_FOUND - add auth + admin check, remove hardcoded UUID
CREATE OR REPLACE FUNCTION public.admin_update_profile_approval_temp(
  p_profile_id uuid, p_decision text, p_notes text DEFAULT NULL::text
)
RETURNS profiles
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_admin_id uuid := auth.uid();
  v_old profiles; v_new profiles;
  v_new_approval_status profile_approval_status;
  v_new_alumni_status text;
BEGIN
  IF v_admin_id IS NULL THEN RAISE EXCEPTION 'not_authenticated' USING errcode = '28000'; END IF;
  IF NOT public.app_is_admin() THEN RAISE EXCEPTION 'admin_access_required' USING errcode = '42501'; END IF;
  SELECT * INTO v_old FROM public.profiles WHERE id = p_profile_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'Profile % not found', p_profile_id USING errcode = 'P0002'; END IF;
  IF p_decision = 'approve' THEN v_new_approval_status := 'approved'; v_new_alumni_status := 'approved';
  ELSIF p_decision = 'reject' THEN v_new_approval_status := 'rejected'; v_new_alumni_status := 'rejected';
  ELSE RAISE EXCEPTION 'Invalid decision: %', p_decision USING errcode = '22023'; END IF;
  UPDATE public.profiles p SET
    approval_status = v_new_approval_status,
    is_approved = (v_new_approval_status = 'approved'),
    alumni_verification_status = COALESCE(v_new_alumni_status, p.alumni_verification_status),
    verification_notes = COALESCE(p_notes, p.verification_notes),
    verification_reviewed_by = v_admin_id,
    verification_reviewed_at = now()
  WHERE p.id = p_profile_id RETURNING * INTO v_new;
  RETURN v_new;
END;
$function$;

commit;
