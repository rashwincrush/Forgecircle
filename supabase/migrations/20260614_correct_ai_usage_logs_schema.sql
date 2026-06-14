-- ============================================================================
-- CORRECTIVE MIGRATION: ai_usage_logs schema alignment
-- Date: 2026-06-14
-- Risk: MEDIUM — alters column names and adds/drops columns.
-- Guard: All changes are wrapped in IF EXISTS / IF NOT EXISTS checks.
-- Purpose: Align ai_usage_logs with production schema and Edge Function writes.
-- ============================================================================

DO $$
BEGIN
  -- 1. Rename feature_name -> feature (if old column exists)
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_name = 'ai_usage_logs' AND column_name = 'feature_name'
  ) THEN
    ALTER TABLE public.ai_usage_logs RENAME COLUMN feature_name TO feature;
  END IF;

  -- 2. Add feature column if neither feature nor feature_name exists
  IF NOT EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_name = 'ai_usage_logs' AND column_name = 'feature'
  ) THEN
    ALTER TABLE public.ai_usage_logs ADD COLUMN feature text NOT NULL DEFAULT 'ai-job-post-assistant';
  END IF;

  -- 3. Add status (if missing)
  IF NOT EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_name = 'ai_usage_logs' AND column_name = 'status'
  ) THEN
    ALTER TABLE public.ai_usage_logs ADD COLUMN status text DEFAULT 'success';
  END IF;

  -- 4. Add metadata (if missing)
  IF NOT EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_name = 'ai_usage_logs' AND column_name = 'metadata'
  ) THEN
    ALTER TABLE public.ai_usage_logs ADD COLUMN metadata jsonb DEFAULT '{}';
  END IF;

  -- 5. Add college_id (if missing)
  IF NOT EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_name = 'ai_usage_logs' AND column_name = 'college_id'
  ) THEN
    ALTER TABLE public.ai_usage_logs ADD COLUMN college_id uuid;
  END IF;

  -- 6. Add input_tokens (if missing)
  IF NOT EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_name = 'ai_usage_logs' AND column_name = 'input_tokens'
  ) THEN
    ALTER TABLE public.ai_usage_logs ADD COLUMN input_tokens integer;
  END IF;

  -- 7. Add output_tokens (if missing)
  IF NOT EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_name = 'ai_usage_logs' AND column_name = 'output_tokens'
  ) THEN
    ALTER TABLE public.ai_usage_logs ADD COLUMN output_tokens integer;
  END IF;

  -- 8. Add error_message (if missing)
  IF NOT EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_name = 'ai_usage_logs' AND column_name = 'error_message'
  ) THEN
    ALTER TABLE public.ai_usage_logs ADD COLUMN error_message text;
  END IF;
END $$;

-- ============================================================================
-- INDEXES: fix names to match new column
-- ============================================================================
DROP INDEX IF EXISTS idx_ai_usage_logs_feature_name;
CREATE INDEX IF NOT EXISTS idx_ai_usage_logs_feature ON public.ai_usage_logs(feature);

-- ============================================================================
-- RLS POLICY: Edge functions need to insert without user_id check
-- ============================================================================
DROP POLICY IF EXISTS "Edge functions insert AI logs" ON public.ai_usage_logs;
CREATE POLICY "Edge functions insert AI logs"
  ON public.ai_usage_logs FOR INSERT TO service_role
  WITH CHECK (true);

-- ============================================================================
-- GRANT: Ensure service_role can write
-- ============================================================================
GRANT ALL ON TABLE public.ai_usage_logs TO service_role;
