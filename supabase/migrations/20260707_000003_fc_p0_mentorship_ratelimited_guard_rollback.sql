-- ============================================================================
-- ROLLBACK: FC-P0 mentorship ratelimited guard
-- Reverts to original function without is_mentor_selectable validation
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
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'not_authenticated';
  END IF;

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

  INSERT INTO public.mentorship_requests (
    mentor_id, mentee_id, status, message, goals
  ) VALUES (
    p_mentor_id, v_user_id, 'pending', p_message, p_goals
  );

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
