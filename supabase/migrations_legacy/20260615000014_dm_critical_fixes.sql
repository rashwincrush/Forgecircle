-- P0 CRITICAL FIXES: Reverse Engineering Findings
-- Date: 2026-06-15
-- Issue: Multiple critical vulnerabilities found in deep reverse engineering audit.
-- Fix: Race conditions, missing FKs, missing indexes, approval checks, blocked user checks.

-- ============================================================================
-- 1. FIX RACE CONDITION IN RATE LIMITING (V4)
-- Use advisory locks to make rate limit check+increment atomic
-- ============================================================================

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
  v_lock_key BIGINT;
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

  -- Blocked users cannot send messages
  IF public.is_user_blocked(auth.uid()) THEN
    RAISE EXCEPTION 'User is blocked from messaging';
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
  -- RATE LIMITING (Atomic with advisory locks)
  -- ============================================

  -- Compute advisory lock key from user_id + thread_id hash
  v_lock_key := ('x' || substr(md5(auth.uid()::text || p_thread_id::text), 1, 16))::bit(64)::bigint;

  -- Acquire advisory lock for this user+thread (prevents concurrent race)
  PERFORM pg_advisory_lock(v_lock_key);

  BEGIN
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
      PERFORM pg_advisory_unlock(v_lock_key);
      RAISE EXCEPTION 'rate_limit_exceeded: Too many messages. Please slow down.'
        USING ERRCODE = 'exclusion_violation';
    END IF;

    -- 2. Per-user hourly new thread limit (only if first message in thread)
    IF NOT EXISTS (
      SELECT 1 FROM public.dm_messages
      WHERE thread_id = p_thread_id AND sender_id = auth.uid()
      LIMIT 1
    ) THEN
      -- Use separate advisory lock for thread creation rate
      PERFORM pg_advisory_lock(('x' || substr(md5(auth.uid()::text || 'thread_creation'), 1, 16))::bit(64)::bigint);

      SELECT thread_count, window_start
        INTO v_thread_count, v_thread_window
      FROM public.dm_thread_creation_limits
      WHERE user_id = auth.uid();

      IF v_thread_window IS NULL OR v_thread_window < NOW() - INTERVAL '1 hour' THEN
        v_thread_count := 0;
        v_thread_window := NOW();
      END IF;

      IF v_thread_count >= v_max_threads_per_hour THEN
        PERFORM pg_advisory_unlock(('x' || substr(md5(auth.uid()::text || 'thread_creation'), 1, 16))::bit(64)::bigint);
        PERFORM pg_advisory_unlock(v_lock_key);
        RAISE EXCEPTION 'rate_limit_exceeded: Too many new conversations. Please try again later.'
          USING ERRCODE = 'exclusion_violation';
      END IF;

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

      PERFORM pg_advisory_unlock(('x' || substr(md5(auth.uid()::text || 'thread_creation'), 1, 16))::bit(64)::bigint);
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

    -- Release advisory lock
    PERFORM pg_advisory_unlock(v_lock_key);
  EXCEPTION WHEN OTHERS THEN
    PERFORM pg_advisory_unlock(v_lock_key);
    PERFORM pg_advisory_unlock(('x' || substr(md5(auth.uid()::text || 'thread_creation'), 1, 16))::bit(64)::bigint);
    RAISE;
  END;

  RETURN v;
END;
$$;

-- ============================================================================
-- 2. ADD MISSING FOREIGN KEY CONSTRAINTS (V1)
-- ============================================================================

-- dm_participants.user_id -> profiles.id
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM information_schema.table_constraints
    WHERE constraint_name = 'dm_participants_user_id_fkey'
      AND table_name = 'dm_participants'
  ) THEN
    ALTER TABLE public.dm_participants DROP CONSTRAINT IF EXISTS dm_participants_user_id_fkey, ADD CONSTRAINT dm_participants_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;
  END IF;
END
$$;

-- ============================================================================
-- 3. ADD MISSING INDEXES (V2, V3)
-- ============================================================================

-- Index on dm_threads.user_a (only user_b was indexed!)
CREATE INDEX IF NOT EXISTS idx_dm_threads_user_a ON public.dm_threads(user_a);

-- Index on dm_participants.thread_id (only user_id was indexed!)
CREATE INDEX IF NOT EXISTS idx_dm_participants_thread_id ON public.dm_participants(thread_id);

-- ============================================================================
-- 4. ADD APPROVAL CHECK TO report_dm_message RPC (V5)
-- ============================================================================

CREATE OR REPLACE FUNCTION public.report_dm_message(
  p_message_id UUID,
  p_reason TEXT,
  p_details TEXT DEFAULT NULL
)
RETURNS UUID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_reporter_id UUID := auth.uid();
  v_thread_id UUID;
  v_message_sender UUID;
  v_report_id UUID;
BEGIN
  IF v_reporter_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000';
  END IF;

  -- Approval check: unapproved users should not report messages
  IF NOT public.fc_is_fully_approved(v_reporter_id) THEN
    RAISE EXCEPTION 'Your account must be approved before you can report messages.';
  END IF;

  -- Blocked users cannot report messages
  IF public.is_user_blocked(v_reporter_id) THEN
    RAISE EXCEPTION 'Your account is blocked and cannot report messages.';
  END IF;

  -- Validate reason
  IF p_reason IS NULL OR length(trim(p_reason)) = 0 THEN
    RAISE EXCEPTION 'Reason is required';
  END IF;

  SELECT thread_id, sender_id
    INTO v_thread_id, v_message_sender
  FROM public.dm_messages
  WHERE id = p_message_id;

  IF v_thread_id IS NULL THEN
    RAISE EXCEPTION 'Message not found';
  END IF;

  -- Verify reporter is a participant in the thread
  IF NOT EXISTS (
    SELECT 1 FROM public.dm_threads
    WHERE id = v_thread_id
      AND (user_a = v_reporter_id OR user_b = v_reporter_id)
  ) THEN
    RAISE EXCEPTION 'You can only report messages in conversations you participate in';
  END IF;

  -- Prevent self-reporting
  IF v_message_sender = v_reporter_id THEN
    RAISE EXCEPTION 'You cannot report your own messages';
  END IF;

  -- Prevent duplicate open reports
  IF EXISTS (
    SELECT 1 FROM public.reported_messages
    WHERE message_id = p_message_id
      AND reporter_id = v_reporter_id
      AND status = 'open'
  ) THEN
    RAISE EXCEPTION 'You have already reported this message';
  END IF;

  INSERT INTO public.reported_messages (
    reporter_id, message_id, thread_id, reason, details
  ) VALUES (
    v_reporter_id, p_message_id, v_thread_id, p_reason, p_details
  )
  RETURNING id INTO v_report_id;

  RETURN v_report_id;
END;
$$;

-- ============================================================================
-- 5. FIX connection_accept RPC TO ONLY ALLOW RECIPIENT (V8)
-- ============================================================================

CREATE OR REPLACE FUNCTION public.connection_accept(p_connection_id UUID)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
BEGIN
  UPDATE public.connections
  SET status = 'accepted', updated_at = NOW()
  WHERE id = p_connection_id
    AND recipient_id = auth.uid()  -- ONLY recipient can accept
    AND status = 'pending';
END;
$$;

-- ============================================================================
-- 6. ADD BLOCKED USER CHECK TO dm_messages INSERT POLICY (V14)
-- ============================================================================

DO $$
BEGIN
  DROP POLICY IF EXISTS "dm_messages_insert" ON public.dm_messages;

  CREATE POLICY "dm_messages_insert"
    ON public.dm_messages
    FOR INSERT
    TO authenticated
    WITH CHECK (
      public.fc_is_fully_approved(auth.uid())
      AND NOT public.is_user_blocked(auth.uid())
      AND EXISTS (
        SELECT 1 FROM public.dm_participants p
        WHERE p.thread_id = dm_messages.thread_id
          AND p.user_id = auth.uid()
      )
      AND public.are_connected(
        auth.uid(),
        (SELECT CASE
          WHEN t.user_a = auth.uid() THEN t.user_b
          ELSE t.user_a
        END
        FROM public.dm_threads t
        WHERE t.id = dm_messages.thread_id)
      )
    );
END
$$;

-- ============================================================================
-- 7. ADD APPROVAL CHECK TO dm_threads INSERT POLICY (V9)
-- ============================================================================

DO $$
BEGIN
  DROP POLICY IF EXISTS "dm_threads_insert_participants_or_admin" ON public.dm_threads;

  CREATE POLICY "dm_threads_insert_participants_or_admin"
    ON public.dm_threads
    FOR INSERT
    TO authenticated
    WITH CHECK (
      public.fc_is_fully_approved(auth.uid())
      AND NOT public.is_user_blocked(auth.uid())
      AND (
        auth.uid() = user_a
        OR auth.uid() = user_b
        OR public._is_admin(auth.uid())
      )
    );
END
$$;

-- ============================================================================
-- 8. ADD SOFT-DELETE FILTER TO ALL DM MESSAGE QUERIES IN RPCS (V6)
-- ============================================================================

-- Update fetchThreadMessages to exclude deleted messages (already done via RLS,
-- but explicit filter in RPCs is defense in depth)
-- The existing fetchThreadMessages in dm_messages_select_participant already filters
-- deleted_at IS NULL. This is sufficient for SELECT.
-- For completeness, ensure dm_mark_thread_read also respects soft-delete.

CREATE OR REPLACE FUNCTION public.dm_mark_thread_read(
  p_thread_id UUID,
  p_user_id UUID
)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
BEGIN
  UPDATE public.dm_messages
  SET read_at = NOW()
  WHERE thread_id = p_thread_id
    AND sender_id != p_user_id
    AND read_at IS NULL
    AND deleted_at IS NULL;  -- NEW: don't mark deleted messages as read
END;
$$;

GRANT EXECUTE ON FUNCTION public.dm_mark_thread_read(UUID, UUID) TO authenticated;

-- ============================================================================
-- 9. ADD AUDIT TRAIL FOR MESSAGE DELETION (V11)
-- ============================================================================

CREATE OR REPLACE FUNCTION public.trg_dm_messages_soft_delete_audit()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
BEGIN
  IF NEW.deleted_at IS NOT NULL AND OLD.deleted_at IS NULL THEN
    NEW.deleted_by = COALESCE(NEW.deleted_by, auth.uid());
  END IF;
  RETURN NEW;
END;
$$;

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_trigger
    WHERE tgname = 'trg_dm_messages_soft_delete_audit'
      AND tgrelid = 'public.dm_messages'::regclass
  ) THEN
    CREATE TRIGGER trg_dm_messages_soft_delete_audit
      BEFORE UPDATE ON public.dm_messages
      FOR EACH ROW
      WHEN (NEW.deleted_at IS NOT NULL AND OLD.deleted_at IS NULL)
      EXECUTE FUNCTION public.trg_dm_messages_soft_delete_audit();
  END IF;
END
$$;
