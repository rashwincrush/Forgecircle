-- ============================================================================
-- MENTORSHIP GDPR DATA EXPORT RPC
-- Returns all mentorship-related data for a user (self-service or admin).
-- ============================================================================

CREATE OR REPLACE FUNCTION public.mentorship_export_user_data(
  p_user_id UUID DEFAULT NULL
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_target_id UUID := COALESCE(p_user_id, auth.uid());
  v_is_admin BOOLEAN := public.is_site_admin();
BEGIN
  -- Users can only export their own data; admins can export any user's data
  IF p_user_id IS DISTINCT FROM auth.uid() AND NOT v_is_admin THEN
    RAISE EXCEPTION 'Permission denied';
  END IF;

  RETURN jsonb_build_object(
    'user_id', v_target_id,
    'exported_at', now(),
    'requests_sent',
      COALESCE(
        (SELECT jsonb_agg(row_to_json(r.*) ORDER BY r.created_at DESC)
         FROM public.mentorship_requests r
         WHERE r.mentee_id = v_target_id
           AND r.is_deleted = FALSE),
        '[]'::jsonb
      ),
    'requests_received',
      COALESCE(
        (SELECT jsonb_agg(row_to_json(r.*) ORDER BY r.created_at DESC)
         FROM public.mentorship_requests r
         WHERE r.mentor_id = v_target_id
           AND r.is_deleted = FALSE),
        '[]'::jsonb
      ),
    'relationships',
      COALESCE(
        (SELECT jsonb_agg(row_to_json(rel.*) ORDER BY rel.created_at DESC)
         FROM public.mentorship_relationships rel
         WHERE rel.mentee_id = v_target_id OR rel.mentor_id = v_target_id),
        '[]'::jsonb
      ),
    'sessions',
      COALESCE(
        (SELECT jsonb_agg(row_to_json(s.*) ORDER BY s.scheduled_start_time DESC)
         FROM public.sessions_history s
         WHERE s.mentee_id = v_target_id OR s.mentor_id = v_target_id),
        '[]'::jsonb
      ),
    'audit_trail',
      COALESCE(
        (SELECT jsonb_agg(row_to_json(a.*) ORDER BY a.created_at DESC)
         FROM public.mentorship_audit_log a
         WHERE a.actor_id = v_target_id OR a.entity_id = v_target_id),
        '[]'::jsonb
      )
  );
END;
$$;

COMMENT ON FUNCTION public.mentorship_export_user_data IS
  'GDPR Data Subject Access Request export for mentorship data. Users see their own data; admins see any user.';

GRANT EXECUTE ON FUNCTION public.mentorship_export_user_data(UUID) TO authenticated;

-- ============================================================================
-- End: Mentorship GDPR Export RPC
-- ============================================================================
