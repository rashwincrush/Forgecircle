-- ============================================================================
-- MENTORSHIP BULK ADMIN OPERATIONS
-- Provides bulk approve / reject / force-unavailable for mentor applicants.
-- ============================================================================

CREATE OR REPLACE FUNCTION public.admin_update_mentor_status_bulk(
  p_user_ids UUID[],
  p_status TEXT,
  p_reason TEXT DEFAULT NULL
)
RETURNS TABLE(user_id UUID, success BOOLEAN, message TEXT)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_current_user_id UUID := auth.uid();
  v_current_user_role TEXT;
  v_uid UUID;
  v_old_status TEXT;
  v_target_role TEXT;
  v_count INT := 0;
BEGIN
  IF p_user_ids IS NULL OR array_length(p_user_ids, 1) IS NULL THEN
    RETURN;
  END IF;

  IF p_status IS NULL OR p_status = '' THEN
    RETURN;
  END IF;

  IF v_current_user_id IS NULL THEN
    RETURN QUERY SELECT NULL::UUID, FALSE, 'not_authenticated'::TEXT;
    RETURN;
  END IF;

  SELECT lower(role::text) INTO v_current_user_role
  FROM public.profiles
  WHERE id = v_current_user_id;

  IF v_current_user_role NOT IN ('admin', 'super_admin') THEN
    RETURN QUERY SELECT NULL::UUID, FALSE, 'not_authorized'::TEXT;
    RETURN;
  END IF;

  FOREACH v_uid IN ARRAY p_user_ids
  LOOP
    BEGIN
      SELECT lower(role::text), lower(coalesce(mentor_status, ''))
      INTO v_target_role, v_old_status
      FROM public.profiles
      WHERE id = v_uid;

      IF v_target_role IS NULL THEN
        RETURN QUERY SELECT v_uid, FALSE, 'profile_not_found'::TEXT;
        CONTINUE;
      END IF;

      IF v_target_role = 'student' THEN
        RETURN QUERY SELECT v_uid, FALSE, 'students_cannot_be_mentors'::TEXT;
        CONTINUE;
      END IF;

      UPDATE public.profiles
         SET mentor_status = lower(p_status),
             updated_at = now()
       WHERE id = v_uid;

      UPDATE public.mentors
         SET status = lower(p_status),
             updated_at = now()
       WHERE user_id = v_uid;

      -- Audit log (defensive)
      BEGIN
        PERFORM public.log_mentorship_audit(
          v_current_user_id,
          v_current_user_role,
          'mentor_profile',
          v_uid,
          CASE lower(p_status)
            WHEN 'approved'  THEN 'mentor_approved'
            WHEN 'rejected'  THEN 'mentor_rejected'
            ELSE 'mentor_status_changed'
          END,
          v_old_status,
          lower(p_status),
          p_reason,
          jsonb_build_object('target_user_id', v_uid, 'target_role', v_target_role, 'bulk_operation', true, 'admin_reason', p_reason)
        );
      EXCEPTION WHEN OTHERS THEN
        NULL;
      END;

      RETURN QUERY SELECT v_uid, TRUE, 'updated'::TEXT;
      v_count := v_count + 1;
    EXCEPTION WHEN OTHERS THEN
      RETURN QUERY SELECT v_uid, FALSE, SQLERRM::TEXT;
    END;
  END LOOP;

  RETURN;
END;
$$;

COMMENT ON FUNCTION public.admin_update_mentor_status_bulk IS
  'Admin-only bulk mentor status update with optional rejection reason and per-row audit logging.';

GRANT EXECUTE ON FUNCTION public.admin_update_mentor_status_bulk(UUID[], TEXT, TEXT) TO authenticated;

-- ============================================================================
-- End: Mentorship Bulk Admin Operations
-- ============================================================================
