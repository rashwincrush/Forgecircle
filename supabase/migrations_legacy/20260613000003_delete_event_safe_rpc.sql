-- Migration: Add delete_event_safe RPC for organizer or admin deletion
-- SECURITY DEFINER with organizer + admin/super_admin guard and audit logging

CREATE OR REPLACE FUNCTION public.delete_event_safe(p_event_id uuid)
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

  -- Get caller role
  SELECT role INTO v_caller_role
  FROM public.profiles
  WHERE id = v_caller_id;

  -- Get event with organizer_id
  SELECT id, title, created_by, organizer_id INTO v_event
  FROM public.events
  WHERE id = p_event_id;

  IF v_event.id IS NULL THEN
    RAISE EXCEPTION 'Event not found'
      USING ERRCODE = 'P0002';
  END IF;

  -- Authorize: admin, super_admin, or organizer
  IF v_caller_role NOT IN ('admin', 'super_admin')
     AND v_event.organizer_id IS DISTINCT FROM v_caller_id
  THEN
    RAISE EXCEPTION 'Only admins or the event organizer can delete this event'
      USING ERRCODE = '42501';
  END IF;

  -- Log the deletion in admin_actions before deleting
  INSERT INTO public.admin_actions (
    admin_id,
    action_type,
    target_type,
    target_id,
    description,
    metadata
  ) VALUES (
    v_caller_id,
    'delete_event',
    'event',
    p_event_id,
    'Event deleted by organizer or admin',
    jsonb_build_object(
      'event_title', v_event.title,
      'created_by', v_event.created_by,
      'organizer_id', v_event.organizer_id,
      'deleted_by_role', v_caller_role
    )
  );

  -- Delete related data (cascade should handle most, but be explicit)
  DELETE FROM public.event_rsvps WHERE event_id = p_event_id;
  DELETE FROM public.event_attendees WHERE event_id = p_event_id;
  DELETE FROM public.event_groups WHERE event_id = p_event_id;

  BEGIN
    DELETE FROM public.event_feedback WHERE event_id = p_event_id;
  EXCEPTION WHEN undefined_table THEN
    NULL;
  END;

  BEGIN
    DELETE FROM public.event_comments WHERE event_id = p_event_id;
  EXCEPTION WHEN undefined_table THEN
    NULL;
  END;

  -- Delete payment records if table exists
  BEGIN
    DELETE FROM public.event_payment_records WHERE event_id = p_event_id;
  EXCEPTION WHEN undefined_table THEN
    NULL;
  END;

  -- Delete payment settings if table exists
  BEGIN
    DELETE FROM public.event_payment_settings WHERE event_id = p_event_id;
  EXCEPTION WHEN undefined_table THEN
    NULL;
  END;

  -- Finally delete the event itself
  DELETE FROM public.events WHERE id = p_event_id;
END;
$$;

-- Grant execute to authenticated users (RPC enforces organizer/admin check internally)
GRANT EXECUTE ON FUNCTION public.delete_event_safe(uuid) TO authenticated;

COMMENT ON FUNCTION public.delete_event_safe(uuid) IS
'Delete an event. Allowed for the event organizer, admin, or super_admin. Audits to admin_actions.';
