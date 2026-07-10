-- ============================================================================
-- FC-P0: Fix mentorship_request_create_ratelimited bypassing is_mentor_selectable
-- Finding: #7
-- Risk: ratelimited variant inserts mentorship requests without validating
--       that the mentor is selectable (approved, active, available, capacity)
-- Fix: Add is_mentor_selectable() + mentee approval check before INSERT
-- Safety: Additive validation. No existing valid requests are affected.
-- ============================================================================

BEGIN;

CREATE OR REPLACE FUNCTION public.mentorship_request_create_ratelimited(
  p_mentor_id uuid,
  p_message text DEFAULT NULL,
  p_goals text DEFAULT NULL
) RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_user_id UUID := auth.uid();
  v_count INTEGER;
  v_window_start TIMESTAMPTZ;
  v_daily_limit INTEGER := 10;
  v_mentor_ok boolean;
  v_mentee_ok boolean;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'not_authenticated';
  END IF;

  -- FC-P0: Validate mentor is selectable (was missing entirely)
  v_mentor_ok := public.is_mentor_selectable(p_mentor_id);
  IF NOT v_mentor_ok THEN
    RAISE EXCEPTION 'Mentor not available for selection'
      USING ERRCODE = 'P0003';
  END IF;

  -- FC-P0: Validate mentee is approved, active, not deleted
  SELECT (approval_status = 'approved'
          AND COALESCE(is_deleted, false) = false
          AND COALESCE(is_active, true) = true)
    INTO v_mentee_ok
  FROM public.profiles
  WHERE id = v_user_id;

  IF NOT COALESCE(v_mentee_ok, false) THEN
    RAISE EXCEPTION 'Mentee account is not approved or is inactive'
      USING ERRCODE = 'P0003';
  END IF;

  -- Rate limit: get or create rate limit record
  SELECT request_count, window_start
    INTO v_count, v_window_start
  FROM public.mentorship_rate_limits
  WHERE user_id = v_user_id;

  -- Reset window if it's a new day
  IF v_window_start IS NULL OR DATE(v_window_start) < DATE(NOW()) THEN
    v_count := 0;
    v_window_start := NOW();
  END IF;

  -- Check limit
  IF v_count >= v_daily_limit THEN
    RAISE EXCEPTION 'rate_limit_exceeded: Daily mentorship request limit reached. Try again tomorrow.'
      USING ERRCODE = 'exclusion_violation';
  END IF;

  -- Insert the request
  INSERT INTO public.mentorship_requests (
    mentor_id, mentee_id, status, message, goals
  ) VALUES (
    p_mentor_id, v_user_id, 'pending', p_message, p_goals
  );

  -- Increment counter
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

COMMIT;
