-- P0 Fix: Add rate limiting to DM message sending
-- Date: 2026-06-15
-- Issue: No rate limiting on send_dm_message allowed potential spam/DoS.
-- Fix: Add per-user per-thread minute limit (50/msg/min) and per-user hourly new thread limit (20/hr).

-- Table to track DM rate limits
CREATE TABLE IF NOT EXISTS public.dm_rate_limits (
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  thread_id UUID NOT NULL REFERENCES public.dm_threads(id) ON DELETE CASCADE,
  message_count INTEGER NOT NULL DEFAULT 0,
  window_start TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  PRIMARY KEY (user_id, thread_id)
);

-- Also track per-user new thread creation rate (separate table for clarity)
CREATE TABLE IF NOT EXISTS public.dm_thread_creation_limits (
  user_id UUID PRIMARY KEY REFERENCES public.profiles(id) ON DELETE CASCADE,
  thread_count INTEGER NOT NULL DEFAULT 0,
  window_start TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- RLS on dm_rate_limits
ALTER TABLE public.dm_rate_limits ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.dm_thread_creation_limits ENABLE ROW LEVEL SECURITY;

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname = 'public'
      AND tablename = 'dm_rate_limits'
      AND policyname = 'dm_rate_limits_self_select'
  ) THEN
    CREATE POLICY "dm_rate_limits_self_select"
      ON public.dm_rate_limits
      FOR SELECT
      TO authenticated
      USING (user_id = auth.uid());
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname = 'public'
      AND tablename = 'dm_thread_creation_limits'
      AND policyname = 'dm_thread_creation_limits_self_select'
  ) THEN
    CREATE POLICY "dm_thread_creation_limits_self_select"
      ON public.dm_thread_creation_limits
      FOR SELECT
      TO authenticated
      USING (user_id = auth.uid());
  END IF;
END
$$;

-- Alter send_dm_message to include rate limiting
CREATE OR REPLACE FUNCTION public.send_dm_message(
  p_thread_id UUID,
  p_body TEXT,
  p_client_id TEXT DEFAULT NULL,
  p_meta JSONB DEFAULT '{}'::JSONB
)
RETURNS public.dm_messages
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v         public.dm_messages;
  v_user_a  uuid;
  v_user_b  uuid;
  v_other   uuid;
  v_role    text;
  v_msg_count INTEGER;
  v_msg_window TIMESTAMPTZ;
  v_thread_count INTEGER;
  v_thread_window TIMESTAMPTZ;
  v_max_per_minute INTEGER := 50;
  v_max_threads_per_hour INTEGER := 20;
BEGIN
  -- Require authentication
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Not authenticated'
      USING ERRCODE = '28000';
  END IF;

  -- Load role
  SELECT role INTO v_role
  FROM public.profiles
  WHERE id = auth.uid();

  -- Block non-fully-approved users for messaging
  IF NOT public.fc_is_fully_approved(auth.uid()) THEN
    RAISE EXCEPTION 'User not approved for messaging';
  END IF;

  -- Validate thread exists and participants
  SELECT t.user_a, t.user_b
  INTO v_user_a, v_user_b
  FROM public.dm_threads t
  WHERE t.id = p_thread_id;

  IF v_user_a IS NULL THEN
    RAISE EXCEPTION 'Thread not found';
  END IF;

  -- The sender must be a participant
  IF auth.uid() NOT IN (v_user_a, v_user_b) THEN
    RAISE EXCEPTION 'Not a participant';
  END IF;

  -- Determine the other participant
  v_other := CASE
    WHEN auth.uid() = v_user_a THEN v_user_b
    ELSE v_user_a
  END;

  -- No active connection -> No messaging
  IF NOT public.are_connected(auth.uid(), v_other) THEN
    RAISE EXCEPTION 'Not connected';
  END IF;

  -- ============================================
  -- RATE LIMITING (P0 Security Fix)
  -- ============================================

  -- 1. Per-thread per-minute message limit
  SELECT message_count, window_start
    INTO v_msg_count, v_msg_window
  FROM public.dm_rate_limits
  WHERE user_id = auth.uid() AND thread_id = p_thread_id;

  IF v_msg_window IS NULL OR v_msg_window < NOW() - INTERVAL '1 minute' THEN
    v_msg_count := 0;
    v_msg_window := NOW();
  END IF;

  IF v_msg_count >= v_max_per_minute THEN
    RAISE EXCEPTION 'rate_limit_exceeded: Too many messages. Please slow down.'
      USING ERRCODE = 'exclusion_violation';
  END IF;

  -- 2. Per-user hourly new thread limit (only if this is the first message in thread)
  -- We check if the sender has sent any previous messages in this thread
  IF NOT EXISTS (
    SELECT 1 FROM public.dm_messages
    WHERE thread_id = p_thread_id AND sender_id = auth.uid()
    LIMIT 1
  ) THEN
    SELECT thread_count, window_start
      INTO v_thread_count, v_thread_window
    FROM public.dm_thread_creation_limits
    WHERE user_id = auth.uid();

    IF v_thread_window IS NULL OR v_thread_window < NOW() - INTERVAL '1 hour' THEN
      v_thread_count := 0;
      v_thread_window := NOW();
    END IF;

    IF v_thread_count >= v_max_threads_per_hour THEN
      RAISE EXCEPTION 'rate_limit_exceeded: Too many new conversations. Please try again later.'
        USING ERRCODE = 'exclusion_violation';
    END IF;

    -- Increment thread creation counter
    INSERT INTO public.dm_thread_creation_limits (user_id, thread_count, window_start)
    VALUES (auth.uid(), 1, NOW())
    ON CONFLICT (user_id)
    DO UPDATE SET
      thread_count = CASE
        WHEN public.dm_thread_creation_limits.window_start < NOW() - INTERVAL '1 hour' THEN 1
        ELSE public.dm_thread_creation_limits.thread_count + 1
      END,
      window_start = CASE
        WHEN public.dm_thread_creation_limits.window_start < NOW() - INTERVAL '1 hour' THEN NOW()
        ELSE public.dm_thread_creation_limits.window_start
      END,
      updated_at = NOW();
  END IF;

  -- Insert or update idempotent message
  INSERT INTO public.dm_messages (thread_id, sender_id, body, client_id, metadata)
  VALUES (p_thread_id, auth.uid(), p_body, p_client_id, p_meta)
  ON CONFLICT (thread_id, sender_id, client_id)
  DO UPDATE SET body = EXCLUDED.body, metadata = EXCLUDED.metadata
  RETURNING * INTO v;

  -- Increment per-thread message counter
  INSERT INTO public.dm_rate_limits (user_id, thread_id, message_count, window_start)
  VALUES (auth.uid(), p_thread_id, 1, NOW())
  ON CONFLICT (user_id, thread_id)
  DO UPDATE SET
    message_count = CASE
      WHEN public.dm_rate_limits.window_start < NOW() - INTERVAL '1 minute' THEN 1
      ELSE public.dm_rate_limits.message_count + 1
    END,
    window_start = CASE
      WHEN public.dm_rate_limits.window_start < NOW() - INTERVAL '1 minute' THEN NOW()
      ELSE public.dm_rate_limits.window_start
    END,
    updated_at = NOW();

  RETURN v;
END;
$$;

-- Also update the 2-argument wrapper
CREATE OR REPLACE FUNCTION public.send_dm_message(p_thread_id UUID, p_content TEXT)
RETURNS UUID
LANGUAGE plpgsql SECURITY DEFINER
SET search_path TO public, pg_temp
AS $$
DECLARE
  v public.dm_messages;
BEGIN
  v := public.send_dm_message(p_thread_id, p_content, NULL::text, '{}'::jsonb);
  RETURN v.id;
END;
$$;

-- Grants
GRANT EXECUTE ON FUNCTION public.send_dm_message(UUID, TEXT, TEXT, JSONB) TO authenticated;
GRANT EXECUTE ON FUNCTION public.send_dm_message(UUID, TEXT) TO authenticated;
