-- P1 Fix: Message retention policy for DM messages
-- Date: 2026-06-15
-- Issue: Messages retained indefinitely. No cleanup for old/deleted content.
-- Fix: Add auto-cleanup for messages deleted > 30 days ago. Add RLS to exclude soft-deleted.

-- ============================================================================
-- 1. Ensure dm_messages RLS excludes soft-deleted messages from normal reads
-- ============================================================================

DO $$
BEGIN
  -- Update existing SELECT policies on dm_messages to exclude deleted_at
  IF EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname = 'public'
      AND tablename = 'dm_messages'
      AND policyname = 'dm_messages_select_participant'
  ) THEN
    -- We can't ALTER a policy's USING expression, so we drop and recreate
    DROP POLICY IF EXISTS "dm_messages_select_participant" ON public.dm_messages;

    CREATE POLICY "dm_messages_select_participant"
      ON public.dm_messages
      FOR SELECT
      TO authenticated
      USING (
        EXISTS (
          SELECT 1 FROM public.dm_threads
          WHERE id = dm_messages.thread_id
            AND (user_a = auth.uid() OR user_b = auth.uid())
        )
        AND deleted_at IS NULL
      );
  END IF;
END
$$;

-- ============================================================================
-- 2. Create retention cleanup function (manual or scheduled invocation)
-- ============================================================================

CREATE OR REPLACE FUNCTION public.cleanup_deleted_dm_messages(
  p_retention_days INTEGER DEFAULT 30
)
RETURNS INTEGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_deleted_count INTEGER;
BEGIN
  -- Hard-delete messages that were soft-deleted more than N days ago
  DELETE FROM public.dm_messages
  WHERE deleted_at IS NOT NULL
    AND deleted_at < NOW() - (p_retention_days || ' days')::INTERVAL;

  GET DIAGNOSTICS v_deleted_count = ROW_COUNT;
  RETURN v_deleted_count;
END;
$$;

GRANT EXECUTE ON FUNCTION public.cleanup_deleted_dm_messages(INTEGER) TO authenticated;

-- ============================================================================
-- 3. Add a view for admin audit of message activity (without exposing content)
-- ============================================================================

CREATE OR REPLACE VIEW public.v_dm_message_audit AS
SELECT
  m.id AS message_id,
  m.thread_id,
  m.sender_id,
  m.created_at,
  m.deleted_at,
  m.deleted_by,
  m.read_at,
  LENGTH(m.body) AS body_length,
  CASE WHEN m.metadata ? 'attachment_url' THEN TRUE ELSE FALSE END AS has_attachment,
  t.user_a,
  t.user_b
FROM public.dm_messages m
JOIN public.dm_threads t ON t.id = m.thread_id
WHERE m.deleted_at IS NULL;

-- RLS on views is tricky; we use a policy on the underlying table for content protection
-- This view is intended for admin RPC consumption only

COMMENT ON VIEW public.v_dm_message_audit IS 'Admin audit view for message metadata (no content exposed directly)';

-- ============================================================================
-- 4. Update send_dm_message to properly set deleted_at to NULL on insert
-- ============================================================================

-- The existing INSERT already does not set deleted_at, so it defaults to NULL.
-- This is already correct.

-- ============================================================================
-- 5. Add index for deleted_at to speed up cleanup queries
-- ============================================================================

CREATE INDEX IF NOT EXISTS idx_dm_messages_deleted_at ON public.dm_messages(deleted_at)
WHERE deleted_at IS NOT NULL;
