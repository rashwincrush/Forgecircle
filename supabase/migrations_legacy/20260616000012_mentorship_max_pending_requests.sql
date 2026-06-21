-- ============================================================================
-- P2 Fix: Enforce max 5 pending mentorship requests per mentee in backend RPC
-- Date: 2026-06-16
-- Issue: Frontend-only enforcement of MAX_PENDING_REQUESTS = 5 allows race
--        conditions and API bypass. This migration adds backend enforcement.
-- ============================================================================

BEGIN;

-- ============================================================================
-- 1. Add pending request count check to the canonical create RPC
-- ============================================================================

CREATE OR REPLACE FUNCTION public.mentorship_request_create_ratelimited(
  p_mentor_id UUID,
  p_message TEXT DEFAULT NULL,
  p_goals TEXT DEFAULT NULL
)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_user_id UUID := auth.uid();
  v_count INTEGER;
  v_window_start TIMESTAMPTZ;
  v_daily_limit INTEGER := 10;
  v_pending_count INTEGER;
  v_max_pending INTEGER := 5;
BEGIN
  -- 1. Authentication
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'not_authenticated';
  END IF;

  -- 2. Check max pending requests (NEW)
  SELECT COUNT(*) INTO v_pending_count
  FROM public.mentorship_requests
  WHERE mentee_id = v_user_id
    AND status = 'pending';

  IF v_pending_count >= v_max_pending THEN
    RAISE EXCEPTION 'max_pending_requests_exceeded: You can have at most % pending mentorship requests. Cancel an existing request before sending a new one.', v_max_pending
      USING ERRCODE = 'exclusion_violation';
  END IF;

  -- 3. Rate limiting (existing)
  SELECT request_count, window_start
    INTO v_count, v_window_start
  FROM public.mentorship_rate_limits
  WHERE user_id = v_user_id;

  IF v_window_start IS NULL OR DATE(v_window_start) < DATE(NOW()) THEN
    v_count := 0;
    v_window_start := NOW();
  END IF;

  IF v_count >= v_daily_limit THEN
    RAISE EXCEPTION 'rate_limit_exceeded: Daily mentorship request limit reached. Try again tomorrow.'
      USING ERRCODE = 'exclusion_violation';
  END IF;

  -- 4. Prevent duplicate request to same mentor (NEW — safety layer)
  IF EXISTS (
    SELECT 1 FROM public.mentorship_requests
    WHERE mentor_id = p_mentor_id
      AND mentee_id = v_user_id
      AND status IN ('pending', 'accepted')
  ) THEN
    RAISE EXCEPTION 'duplicate_request: You already have an active or pending request with this mentor.'
      USING ERRCODE = 'unique_violation';
  END IF;

  -- 5. Create request
  INSERT INTO public.mentorship_requests (
    mentor_id, mentee_id, status, message, goals
  ) VALUES (
    p_mentor_id, v_user_id, 'pending', p_message, p_goals
  );

  -- 6. Increment rate limit counter
  INSERT INTO public.mentorship_rate_limits (user_id, request_count, window_start)
  VALUES (v_user_id, 1, NOW())
  ON CONFLICT (user_id)
  DO UPDATE SET
    request_count = public.mentorship_rate_limits.request_count + 1,
    window_start = CASE
      WHEN DATE(public.mentorship_rate_limits.window_start) < DATE(NOW()) THEN NOW()
      ELSE public.mentorship_rate_limits.window_start
    END,
    updated_at = NOW();
END;
$$;

-- Grant execute
GRANT EXECUTE ON FUNCTION public.mentorship_request_create_ratelimited(UUID, TEXT, TEXT) TO authenticated;

COMMIT;
