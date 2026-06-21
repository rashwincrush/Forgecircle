-- ============================================================================
-- MENTORSHIP BATCH 3A: Safe Session Cancellation RPC
-- Scope: Student/Mentee, Alumni/Mentee, Approved Mentor
-- Do NOT touch Super Admin UI.
-- ============================================================================
--
-- Creates a SECURITY DEFINER RPC for canceling scheduled mentorship sessions.
-- Enforces authorization, validates reason, logs to audit, and notifies
-- the other party.
--
-- This RPC is the ONLY safe way to cancel a session from the frontend.
-- Direct .update() on mentorship_requests is prohibited by Batch 1.

begin;

-- ============================================================================
-- 1. CANCEL MENTORSHIP SESSION RPC
-- ============================================================================

CREATE OR REPLACE FUNCTION public.cancel_mentorship_session(
  p_request_id UUID,
  p_reason TEXT DEFAULT NULL
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_user_id UUID := auth.uid();
  v_req RECORD;
  v_result JSONB;
  v_other_party_id UUID;
  v_is_mentor boolean;
  v_is_mentee boolean;
  v_is_admin boolean;
BEGIN
  -- 1. Authentication
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'not_authenticated'
      USING ERRCODE = '28000';
  END IF;

  -- 2. Load request
  SELECT mr.*
    INTO v_req
    FROM public.mentorship_requests mr
   WHERE mr.id = p_request_id;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'mentorship_request_not_found';
  END IF;

  -- 3. Authorization: must be mentor, mentee, or admin
  v_is_mentor := (v_user_id = v_req.mentor_id);
  v_is_mentee := (v_user_id = v_req.mentee_id);
  v_is_admin  := public.is_site_admin();

  IF NOT (v_is_mentor OR v_is_mentee OR v_is_admin) THEN
    RAISE EXCEPTION 'not_authorized'
      USING ERRCODE = '42501',
            MESSAGE = 'You are not a participant in this mentorship request.';
  END IF;

  -- 4. Validate session is actually scheduled
  IF v_req.is_video_session_scheduled IS NOT TRUE THEN
    RAISE EXCEPTION 'session_not_scheduled'
      USING ERRCODE = 'P0001',
            MESSAGE = 'This session is not currently scheduled.';
  END IF;

  -- 5. Validate reason (minimum 10 chars for audit quality)
  IF p_reason IS NULL OR length(trim(p_reason)) < 10 THEN
    RAISE EXCEPTION 'reason_required'
      USING ERRCODE = 'P0001',
            MESSAGE = 'Please provide a detailed reason (minimum 10 characters).';
  END IF;

  -- 6. Perform cancellation
  --    Keep scheduled_start_time / scheduled_end_time in the row for history;
  --    the scheduling audit trigger will capture the old values.
  UPDATE public.mentorship_requests
     SET is_video_session_scheduled = false,
         updated_at = now()
   WHERE id = p_request_id;

  -- 7. General mentorship audit log (explicit, for completeness)
  PERFORM public.log_mentorship_audit(
    v_user_id,
    CASE WHEN v_is_mentor THEN 'mentor'
         WHEN v_is_mentee THEN 'mentee'
         ELSE 'admin'
    END,
    'mentorship_session',
    p_request_id,
    'session_cancelled',
    NULL,
    NULL,
    p_reason,
    jsonb_build_object(
      'old_scheduled_start_time', v_req.scheduled_start_time,
      'old_scheduled_end_time',   v_req.scheduled_end_time,
      'old_meeting_url',          v_req.meeting_url,
      'other_party_id',           CASE WHEN v_is_mentor THEN v_req.mentee_id
                                        WHEN v_is_mentee THEN v_req.mentor_id
                                        ELSE NULL END
    )
  );

  -- 8. Notify the other party (defensive: swallow errors so cancel succeeds)
  BEGIN
    v_other_party_id := CASE
      WHEN v_is_mentor THEN v_req.mentee_id
      WHEN v_is_mentee THEN v_req.mentor_id
      ELSE NULL
    END;

    IF v_other_party_id IS NOT NULL THEN
      PERFORM public.create_notification(
        v_other_party_id,
        'mentorship_session_cancelled',
        'Mentorship Session Cancelled',
        COALESCE(
          'Your scheduled mentorship session has been cancelled. Reason: ' || p_reason,
          'Your scheduled mentorship session has been cancelled.'
        ),
        '/mentorship',
        jsonb_build_object(
          'request_id', p_request_id,
          'cancelled_by', v_user_id,
          'reason', p_reason
        )
      );
    END IF;
  EXCEPTION WHEN OTHERS THEN
    NULL;
  END;

  -- 9. Build result
  SELECT jsonb_build_object(
    'success', true,
    'mentorship_request_id', p_request_id,
    'message', 'Session cancelled successfully',
    'reason', p_reason
  ) INTO v_result;

  RETURN v_result;
END;
$$;

ALTER FUNCTION public.cancel_mentorship_session OWNER TO postgres;
GRANT EXECUTE ON FUNCTION public.cancel_mentorship_session TO authenticated;

-- ============================================================================
-- 2. DOCUMENTATION
-- ============================================================================

COMMENT ON FUNCTION public.cancel_mentorship_session IS
  'SECURITY DEFINER RPC to cancel a scheduled mentorship video session.
   Enforces: authentication, participant or admin authorization,
   session must be currently scheduled, reason required (min 10 chars).
   Writes to mentorship_schedule_audit (via trigger) + mentorship_audit_log.
   Sends notification to the other party.';

commit;
