-- FC-012 Fix: Patch admin_update_profile_approval to write audit trail
-- Date: 2026-07-15
--
-- Previously the trigger log_profile_approval_change was a no-op with a false
-- comment claiming the RPC writes audit rows. This migration patches the RPC
-- to actually INSERT into profile_approval_audit and activity_log.
--
-- Applied via Supabase MCP on 2026-07-15. This file is the local tracking copy.

BEGIN;

CREATE OR REPLACE FUNCTION public.admin_update_profile_approval(
  p_profile_id uuid,
  p_decision text,
  p_notes text DEFAULT NULL
)
RETURNS public.profiles
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_admin_id uuid := auth.uid();
  v_old public.profiles;
  v_new public.profiles;
  v_new_approval_status public.profile_approval_status;
  v_new_alumni_status text;
BEGIN
  IF NOT public.app_is_admin() THEN
    RAISE EXCEPTION 'Only admins can update profile approval status' USING errcode = '42501';
  END IF;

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
  ELSIF p_decision IN ('block','deactivate') THEN
    v_new_approval_status := v_old.approval_status;
    v_new_alumni_status := v_old.alumni_verification_status;
  ELSIF p_decision IN ('unblock','reactivate') THEN
    v_new_approval_status := v_old.approval_status;
    v_new_alumni_status := v_old.alumni_verification_status;
  ELSE
    RAISE EXCEPTION 'Invalid decision: %, expected approve/reject/block/unblock/reactivate', p_decision USING errcode = '22023';
  END IF;

  UPDATE public.profiles p SET
    approval_status = v_new_approval_status,
    is_approved = (v_new_approval_status = 'approved'),
    alumni_verification_status = COALESCE(v_new_alumni_status, p.alumni_verification_status),
    is_active = CASE
      WHEN p_decision IN ('block','deactivate') THEN false
      WHEN p_decision IN ('unblock','reactivate') THEN true
      ELSE p.is_active
    END,
    approval_reason = CASE WHEN p_decision = 'reject' THEN p_notes ELSE p.approval_reason END,
    rejection_reason = CASE WHEN p_decision = 'reject' THEN p_notes ELSE p.rejection_reason END,
    rejected_by = CASE WHEN p_decision = 'reject' THEN v_admin_id ELSE p.rejected_by END,
    rejection_date = CASE WHEN p_decision = 'reject' THEN now() ELSE p.rejection_date END,
    verification_notes = COALESCE(p_notes, p.verification_notes),
    verification_reviewed_by = v_admin_id,
    verification_reviewed_at = now()
  WHERE p.id = p_profile_id
  RETURNING * INTO v_new;

  -- FC-012 FIX: Write audit row to profile_approval_audit
  INSERT INTO public.profile_approval_audit (
    profile_id, admin_id,
    old_approval_status, new_approval_status,
    old_is_approved, new_is_approved,
    old_alumni_verification_status, new_alumni_verification_status,
    decision, notes
  )
  VALUES (
    p_profile_id, v_admin_id,
    v_old.approval_status, v_new.approval_status,
    v_old.is_approved, v_new.is_approved,
    v_old.alumni_verification_status, v_new.alumni_verification_status,
    p_decision, p_notes
  );

  -- FC-012 FIX: Write to activity_log for traceability
  INSERT INTO public.activity_log (description, activity_type, user_id, metadata)
  VALUES (
    'Admin updated profile approval',
    'admin_update_profile_approval',
    v_admin_id,
    jsonb_build_object(
      'target_user_id', p_profile_id,
      'decision', p_decision,
      'old_approval_status', v_old.approval_status::text,
      'new_approval_status', v_new.approval_status::text,
      'notes', p_notes
    )
  );

  RETURN v_new;
END;
$$;

ALTER FUNCTION public.admin_update_profile_approval(uuid, text, text) OWNER TO postgres;

COMMENT ON FUNCTION public.admin_update_profile_approval(uuid, text, text) IS
  'Canonical function for profile approval: approve/reject/block/unblock/reactivate. Writes audit rows to profile_approval_audit and activity_log. Enforces all consistency rules. Use this for any admin-facing user approval action.';

COMMIT;
