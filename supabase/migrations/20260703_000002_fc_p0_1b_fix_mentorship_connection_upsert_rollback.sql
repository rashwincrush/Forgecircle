-- ============================================================================
-- FC-P0-1B: Rollback mentorship connection upsert fix
-- Description: Restores the original mentorship_request_respond_v2 definition
--              from the Batch 1 migration (with feature-flag/tier guards but
--              the bidirectional connection insert behavior).
-- ============================================================================

BEGIN;

CREATE OR REPLACE FUNCTION public.mentorship_request_respond_v2(
  p_request_id uuid,
  p_action mentorship_request_status,
  p_reason text DEFAULT NULL::text
)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_current_user_id uuid := auth.uid();
  v_req             public.mentorship_requests%ROWTYPE;
  v_relationship_id uuid;
  v_mentor_id       uuid;
  v_mentee_id       uuid;
BEGIN
  -- FC-P0-1B: feature-flag + tier gate
  PERFORM public.require_feature_flag('mentorship_enabled');
  IF NOT public.require_plan_tier(auth.uid(), ARRAY['plus', 'enterprise', 'employer_pro']) THEN
    RAISE EXCEPTION 'Mentorship tier not available for your plan';
  END IF;

  IF v_current_user_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000';
  END IF;

  SELECT *
  INTO v_req
  FROM public.mentorship_requests r
  WHERE r.id = p_request_id
  LIMIT 1;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Request not found' USING ERRCODE = '22003';
  END IF;

  v_mentor_id := v_req.mentor_id;
  v_mentee_id := v_req.mentee_id;

  IF p_action = 'accepted' THEN
    IF v_current_user_id != v_mentor_id THEN
      RAISE EXCEPTION 'Only the mentor can accept requests' USING ERRCODE = '42501';
    END IF;
  ELSIF p_action = 'cancelled_by_user' THEN
    IF v_current_user_id != v_mentee_id THEN
      RAISE EXCEPTION 'Only the mentee can cancel requests' USING ERRCODE = '42501';
    END IF;
  END IF;

  UPDATE public.mentorship_requests
  SET status = p_action,
      responded_at = now(),
      updated_at = now(),
      rejection_reason = CASE
        WHEN p_action = 'rejected' THEN p_reason
        ELSE rejection_reason
      END
  WHERE id = p_request_id;

  PERFORM public.log_mentorship_audit(
    v_current_user_id,
    CASE WHEN v_current_user_id = v_mentor_id THEN 'mentor'
         WHEN v_current_user_id = v_mentee_id THEN 'mentee'
         ELSE 'admin' END,
    'mentorship_request',
    p_request_id,
    p_action::text,
    v_req.status::text,
    p_action::text,
    p_reason,
    jsonb_build_object('mentor_id', v_mentor_id, 'mentee_id', v_mentee_id)
  );

  IF p_action = 'accepted' THEN
    SELECT id INTO v_relationship_id
    FROM public.mentorship_relationships
    WHERE mentor_id = v_mentor_id
      AND mentee_id = v_mentee_id
      AND status = 'active'
    LIMIT 1;

    IF v_relationship_id IS NULL THEN
      INSERT INTO public.mentorship_relationships (
        mentor_id, mentee_id, status, start_date, mentorship_request_id
      ) VALUES (
        v_mentor_id, v_mentee_id, 'active', now(), p_request_id
      ) RETURNING id INTO v_relationship_id;
    END IF;

    INSERT INTO public.connections (requester_id, recipient_id, status, updated_at)
    VALUES (v_mentee_id, v_mentor_id, 'accepted', now())
    ON CONFLICT (requester_id, recipient_id)
    DO UPDATE SET status = 'accepted', updated_at = now()
    WHERE public.connections.status != 'accepted';

    INSERT INTO public.connections (requester_id, recipient_id, status, updated_at)
    VALUES (v_mentor_id, v_mentee_id, 'accepted', now())
    ON CONFLICT (requester_id, recipient_id)
    DO UPDATE SET status = 'accepted', updated_at = now()
    WHERE public.connections.status != 'accepted';
  END IF;

  RETURN v_relationship_id;
END;
$$;

GRANT EXECUTE ON FUNCTION public.mentorship_request_respond_v2(uuid, mentorship_request_status, text) TO authenticated;

COMMIT;
