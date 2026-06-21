-- ============================================================================
-- SECURITY FIX: Add auth.uid() check to admin_approve_user_with_notification
-- Description: Critical security fix - add authentication validation to 
--              admin_approve_user_with_notification SECURITY DEFINER function
-- Risk: HIGH - Privilege escalation without auth checks
-- Date: 2026-06-03
-- ============================================================================

-- Drop and recreate admin_approve_user_with_notification with auth check
DROP FUNCTION IF EXISTS public.admin_approve_user_with_notification(uuid, uuid, text);

CREATE OR REPLACE FUNCTION public.admin_approve_user_with_notification(p_user_id uuid, p_admin_id uuid, p_notes text DEFAULT NULL::text)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
declare
  v_caller_id uuid := auth.uid();
  v_is_admin boolean;
  v_result jsonb;
begin
  -- Validate authentication
  IF v_caller_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Authentication required');
  END IF;

  -- Ensure caller is the admin specified in the call
  IF v_caller_id != p_admin_id THEN
    RETURN jsonb_build_object('success', false, 'error', 'Unauthorized: admin_id must match caller');
  END IF;

  -- Verify caller is admin or super_admin
  SELECT role IN ('admin', 'super_admin') INTO v_is_admin
  FROM public.profiles
  WHERE id = v_caller_id;

  IF NOT v_is_admin THEN
    RETURN jsonb_build_object('success', false, 'error', 'Access denied: only admins can approve users');
  END IF;

  update public.profiles
  set alumni_verification_status = 'approved',
    approval_status = 'approved',
    verification_reviewed_by = p_admin_id,
    verification_reviewed_at = now(),
    verification_notes = coalesce(p_notes, verification_notes),
    is_approved = true,
    updated_at = now()
  where id = p_user_id;
  
  insert into public.profile_approval_audit (profile_id, admin_id, old_approval_status, new_approval_status,
    old_is_approved, new_is_approved, decision, notes)
  select p_user_id, p_admin_id, alumni_verification_status, 'approved', is_approved, true, 'approve', p_notes
  from public.profiles where id = p_user_id;
  
  return jsonb_build_object('success', true, 'user_id', p_user_id, 'approved_at', now());
exception when others then
  return jsonb_build_object('success', false, 'error', sqlerrm);
end;
$$;

-- Re-grant execute to authenticated
GRANT ALL ON FUNCTION public.admin_approve_user_with_notification(uuid, uuid, text) TO authenticated;
