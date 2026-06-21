-- P2 Fix: GDPR data export for messaging
-- Date: 2026-06-16
-- Issue: No self-service data export for DM conversations.
-- Fix: Add dm_export_user_data RPC that returns all threads, messages, and reports for a user.

CREATE OR REPLACE FUNCTION public.dm_export_user_data(
  p_user_id UUID DEFAULT NULL
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_user_id UUID := COALESCE(p_user_id, auth.uid());
  v_requester UUID := auth.uid();
  v_result JSONB;
BEGIN
  IF v_requester IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000';
  END IF;

  -- Users can only export their own data; admins can export any user's data
  IF v_user_id <> v_requester THEN
    IF NOT EXISTS (
      SELECT 1 FROM public.profiles
      WHERE id = v_requester AND role IN ('admin', 'super_admin')
    ) THEN
      RAISE EXCEPTION 'You can only export your own data';
    END IF;
  END IF;

  SELECT jsonb_build_object(
    'user_id', v_user_id,
    'exported_at', NOW(),
    'threads', COALESCE((
      SELECT jsonb_agg(jsonb_build_object(
        'thread_id', t.id,
        'user_a', t.user_a,
        'user_b', t.user_b,
        'created_at', t.created_at,
        'updated_at', t.updated_at
      ))
      FROM public.dm_threads t
      WHERE t.user_a = v_user_id OR t.user_b = v_user_id
    ), '[]'::jsonb),
    'messages', COALESCE((
      SELECT jsonb_agg(jsonb_build_object(
        'message_id', m.id,
        'thread_id', m.thread_id,
        'sender_id', m.sender_id,
        'body', m.body,
        'created_at', m.created_at,
        'read_at', m.read_at,
        'metadata', m.metadata
      ))
      FROM public.dm_messages m
      JOIN public.dm_threads t ON t.id = m.thread_id
      WHERE (t.user_a = v_user_id OR t.user_b = v_user_id)
        AND m.deleted_at IS NULL
    ), '[]'::jsonb),
    'reports_sent', COALESCE((
      SELECT jsonb_agg(jsonb_build_object(
        'report_id', r.id,
        'message_id', r.message_id,
        'reason', r.reason,
        'status', r.status,
        'created_at', r.created_at
      ))
      FROM public.reported_messages r
      WHERE r.reporter_id = v_user_id
    ), '[]'::jsonb),
    'reports_received', COALESCE((
      SELECT jsonb_agg(jsonb_build_object(
        'report_id', r.id,
        'message_id', r.message_id,
        'reason', r.reason,
        'status', r.status,
        'created_at', r.created_at
      ))
      FROM public.reported_messages r
      JOIN public.dm_messages m ON m.id = r.message_id
      WHERE m.sender_id = v_user_id
    ), '[]'::jsonb)
  ) INTO v_result;

  RETURN v_result;
END;
$$;

GRANT EXECUTE ON FUNCTION public.dm_export_user_data(UUID) TO authenticated;
