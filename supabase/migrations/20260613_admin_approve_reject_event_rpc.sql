-- Migration: Add admin_approve_event and admin_reject_event RPCs
-- SECURITY DEFINER with admin/super_admin guard, state validation, and audit logging

CREATE OR REPLACE FUNCTION public.admin_approve_event(p_event_id uuid)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_caller_id uuid := auth.uid();
  v_caller_role text;
  v_event record;
BEGIN
  -- Must be authenticated
  IF v_caller_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated'
      USING ERRCODE = '28000';
  END IF;

  -- Only admin or super_admin can approve events
  SELECT role INTO v_caller_role
  FROM public.profiles
  WHERE id = v_caller_id;

  IF v_caller_role IS NULL OR v_caller_role NOT IN ('admin', 'super_admin') THEN
    RAISE EXCEPTION 'Only admins can approve events'
      USING ERRCODE = '42501';
  END IF;

  -- Verify event exists and is pending
  SELECT id, title, created_by, approval_status INTO v_event
  FROM public.events
  WHERE id = p_event_id;

  IF v_event.id IS NULL THEN
    RAISE EXCEPTION 'Event not found'
      USING ERRCODE = 'P0002';
  END IF;

  IF v_event.approval_status = 'approved' THEN
    RAISE EXCEPTION 'Event is already approved'
      USING ERRCODE = '23514';
  END IF;

  -- Update event approval status
  UPDATE public.events
  SET
    approval_status = 'approved',
    reviewed_by = v_caller_id,
    reviewed_at = now()
  WHERE id = p_event_id;

  -- Audit log
  INSERT INTO public.admin_actions (
    admin_id,
    action_type,
    target_type,
    target_id,
    description,
    metadata
  ) VALUES (
    v_caller_id,
    'approve_event',
    'event',
    p_event_id,
    'Admin approved event',
    jsonb_build_object(
      'event_title', v_event.title,
      'created_by', v_event.created_by,
      'previous_status', v_event.approval_status
    )
  );
END;
$$;

CREATE OR REPLACE FUNCTION public.admin_reject_event(
  p_event_id uuid,
  p_reason text DEFAULT NULL
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_caller_id uuid := auth.uid();
  v_caller_role text;
  v_event record;
BEGIN
  -- Must be authenticated
  IF v_caller_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated'
      USING ERRCODE = '28000';
  END IF;

  -- Only admin or super_admin can reject events
  SELECT role INTO v_caller_role
  FROM public.profiles
  WHERE id = v_caller_id;

  IF v_caller_role IS NULL OR v_caller_role NOT IN ('admin', 'super_admin') THEN
    RAISE EXCEPTION 'Only admins can reject events'
      USING ERRCODE = '42501';
  END IF;

  -- Verify event exists and is not already rejected
  SELECT id, title, created_by, approval_status INTO v_event
  FROM public.events
  WHERE id = p_event_id;

  IF v_event.id IS NULL THEN
    RAISE EXCEPTION 'Event not found'
      USING ERRCODE = 'P0002';
  END IF;

  IF v_event.approval_status = 'rejected' THEN
    RAISE EXCEPTION 'Event is already rejected'
      USING ERRCODE = '23514';
  END IF;

  -- Update event rejection status
  UPDATE public.events
  SET
    approval_status = 'rejected',
    rejection_reason = p_reason,
    reviewed_by = v_caller_id,
    reviewed_at = now()
  WHERE id = p_event_id;

  -- Audit log
  INSERT INTO public.admin_actions (
    admin_id,
    action_type,
    target_type,
    target_id,
    description,
    metadata
  ) VALUES (
    v_caller_id,
    'reject_event',
    'event',
    p_event_id,
    'Admin rejected event',
    jsonb_build_object(
      'event_title', v_event.title,
      'created_by', v_event.created_by,
      'previous_status', v_event.approval_status,
      'rejection_reason', p_reason
    )
  );
END;
$$;

-- Grant execute to authenticated users (RPC enforces admin check internally)
GRANT EXECUTE ON FUNCTION public.admin_approve_event(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.admin_reject_event(uuid, text) TO authenticated;

COMMENT ON FUNCTION public.admin_approve_event(uuid) IS
'Approve a pending event. Admin/super_admin only. Audits to admin_actions.';

COMMENT ON FUNCTION public.admin_reject_event(uuid, text) IS
'Reject an event with optional reason. Admin/super_admin only. Audits to admin_actions.';
