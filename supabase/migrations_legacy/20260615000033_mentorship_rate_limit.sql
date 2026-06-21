-- P2 Fix: Add rate limiting to mentorship request creation
-- Date: 2026-06-14
-- Issue: No rate limiting on mentorship_request_create allowed potential spam/DoS.
-- Fix: Add per-user daily request limit (default: 10 requests per day).

-- Table to track rate limits
CREATE TABLE IF NOT EXISTS public.mentorship_rate_limits (
  user_id UUID PRIMARY KEY REFERENCES public.profiles(id) ON DELETE CASCADE,
  request_count INTEGER NOT NULL DEFAULT 0,
  window_start TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- RLS on rate_limits
ALTER TABLE public.mentorship_rate_limits ENABLE ROW LEVEL SECURITY;

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname = 'public'
      AND tablename = 'mentorship_rate_limits'
      AND policyname = 'rate_limits_self_select'
  ) THEN
    CREATE POLICY "rate_limits_self_select"
      ON public.mentorship_rate_limits
      FOR SELECT
      TO authenticated
      USING (user_id = auth.uid());
  END IF;
END
$$;

-- Grant execute on helper

-- Create or replace the mentorship_request_create RPC with rate limiting
-- NOTE: This assumes the RPC is currently unwrapped. If it's wrapped in a
--       different migration, that migration must be updated instead.
--       For safety, we create a wrapper that checks the rate limit first.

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
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'not_authenticated';
  END IF;

  -- Get or create rate limit record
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

  -- Inline the request creation logic (original RPC does not exist as standalone)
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

-- Grant execute
GRANT EXECUTE ON FUNCTION public.mentorship_request_create_ratelimited(UUID, TEXT, TEXT) TO authenticated;
