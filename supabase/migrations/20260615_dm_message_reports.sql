-- P1 Fix: Add message reporting system for content moderation
-- Date: 2026-06-15
-- Issue: No user reporting mechanism for inappropriate messages.
-- Fix: Create reported_messages table with RLS + admin oversight.

-- ============================================================================
-- TABLE: reported_messages
-- ============================================================================
CREATE TABLE IF NOT EXISTS public.reported_messages (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  reporter_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  message_id UUID NOT NULL REFERENCES public.dm_messages(id) ON DELETE CASCADE,
  thread_id UUID NOT NULL REFERENCES public.dm_threads(id) ON DELETE CASCADE,
  reason TEXT NOT NULL,
  details TEXT,
  status TEXT NOT NULL DEFAULT 'open' CHECK (status IN ('open', 'under_review', 'resolved', 'dismissed')),
  resolved_by UUID REFERENCES public.profiles(id) ON DELETE SET NULL,
  resolution_notes TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  resolved_at TIMESTAMPTZ
);

-- Index for admin queries
CREATE INDEX IF NOT EXISTS idx_reported_messages_status ON public.reported_messages(status);
CREATE INDEX IF NOT EXISTS idx_reported_messages_reporter ON public.reported_messages(reporter_id);
CREATE INDEX IF NOT EXISTS idx_reported_messages_message ON public.reported_messages(message_id);
CREATE INDEX IF NOT EXISTS idx_reported_messages_created ON public.reported_messages(created_at DESC);

-- ============================================================================
-- RLS POLICIES
-- ============================================================================
ALTER TABLE public.reported_messages ENABLE ROW LEVEL SECURITY;

-- Reporter can insert their own reports
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname = 'public'
      AND tablename = 'reported_messages'
      AND policyname = 'reported_messages_insert_reporter'
  ) THEN
    CREATE POLICY "reported_messages_insert_reporter"
      ON public.reported_messages
      FOR INSERT
      TO authenticated
      WITH CHECK (reporter_id = auth.uid());
  END IF;
END
$$;

-- Reporter can view their own reports
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname = 'public'
      AND tablename = 'reported_messages'
      AND policyname = 'reported_messages_select_reporter'
  ) THEN
    CREATE POLICY "reported_messages_select_reporter"
      ON public.reported_messages
      FOR SELECT
      TO authenticated
      USING (reporter_id = auth.uid());
  END IF;
END
$$;

-- Admins can view ALL reports (admin-only)
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname = 'public'
      AND tablename = 'reported_messages'
      AND policyname = 'reported_messages_select_admin'
  ) THEN
    CREATE POLICY "reported_messages_select_admin"
      ON public.reported_messages
      FOR SELECT
      TO authenticated
      USING (
        EXISTS (
          SELECT 1 FROM public.profiles
          WHERE id = auth.uid()
            AND role IN ('admin', 'super_admin')
        )
      );
  END IF;
END
$$;

-- Admins can update reports (resolve/dismiss)
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname = 'public'
      AND tablename = 'reported_messages'
      AND policyname = 'reported_messages_update_admin'
  ) THEN
    CREATE POLICY "reported_messages_update_admin"
      ON public.reported_messages
      FOR UPDATE
      TO authenticated
      USING (
        EXISTS (
          SELECT 1 FROM public.profiles
          WHERE id = auth.uid()
            AND role IN ('admin', 'super_admin')
        )
      )
      WITH CHECK (
        EXISTS (
          SELECT 1 FROM public.profiles
          WHERE id = auth.uid()
            AND role IN ('admin', 'super_admin')
        )
      );
  END IF;
END
$$;

-- ============================================================================
-- RPC: report_dm_message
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

  -- Get thread_id and sender from message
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

GRANT EXECUTE ON FUNCTION public.report_dm_message(UUID, TEXT, TEXT) TO authenticated;

-- ============================================================================
-- RPC: admin_resolve_message_report (for admin moderation)
-- ============================================================================
CREATE OR REPLACE FUNCTION public.admin_resolve_message_report(
  p_report_id UUID,
  p_status TEXT,
  p_notes TEXT DEFAULT NULL
)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_admin_id UUID := auth.uid();
  v_valid_statuses TEXT[] := ARRAY['under_review', 'resolved', 'dismissed'];
BEGIN
  IF v_admin_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000';
  END IF;

  -- Verify admin role
  IF NOT EXISTS (
    SELECT 1 FROM public.profiles
    WHERE id = v_admin_id
      AND role IN ('admin', 'super_admin')
  ) THEN
    RAISE EXCEPTION 'Admin access required';
  END IF;

  IF NOT (p_status = ANY(v_valid_statuses)) THEN
    RAISE EXCEPTION 'Invalid status. Must be one of: under_review, resolved, dismissed';
  END IF;

  UPDATE public.reported_messages
  SET
    status = p_status,
    resolved_by = v_admin_id,
    resolution_notes = p_notes,
    resolved_at = NOW(),
    updated_at = NOW()
  WHERE id = p_report_id;
END;
$$;

GRANT EXECUTE ON FUNCTION public.admin_resolve_message_report(UUID, TEXT, TEXT) TO authenticated;
