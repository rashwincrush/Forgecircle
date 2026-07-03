-- ============================================================================
-- FC-P0-1B: Fix mentorship_request_respond_v2 connection upsert
-- Description: Replaces the broken bidirectional connection inserts with a single
--              unordered-pair upsert that respects the uniq_connections_pair index.
-- Risk: P0 - Pre-existing bug surfaced during Batch 1 runtime verification:
--       accepting a mentorship request fails when connections table already has
--       the unordered pair (or the first insert creates it, causing the second
--       insert to violate the unique index).
-- Date: 2026-07-03
-- ============================================================================

BEGIN;

-- ---------------------------------------------------------------------------
-- Mentorship Module: fix connection upsert in mentorship_request_respond_v2
-- ---------------------------------------------------------------------------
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

    -- The connections table enforces one row per unordered pair via
    -- uniq_connections_pair. First try to update an existing row in either
    -- direction; if none exists, insert a new directed row.
    UPDATE public.connections
    SET status = 'accepted',
        updated_at = now()
    WHERE _conn_min(requester_id, recipient_id) = _conn_min(v_mentee_id, v_mentor_id)
      AND _conn_max(requester_id, recipient_id) = _conn_max(v_mentee_id, v_mentor_id);

    IF NOT FOUND THEN
      INSERT INTO public.connections (requester_id, recipient_id, status, updated_at)
      VALUES (v_mentee_id, v_mentor_id, 'accepted', now())
      ON CONFLICT (requester_id, recipient_id)
      DO UPDATE SET status = 'accepted', updated_at = now()
      WHERE public.connections.status != 'accepted';
    END IF;
  END IF;

  RETURN v_relationship_id;
END;
$$;

-- Re-apply EXECUTE grants so the replacement retains the same permissions
GRANT EXECUTE ON FUNCTION public.mentorship_request_respond_v2(uuid, mentorship_request_status, text) TO authenticated;

COMMIT;
