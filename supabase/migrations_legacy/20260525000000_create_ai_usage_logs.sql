-- ============================================================================
-- Table: ai_usage_logs
-- Description: Logs AI feature usage for analytics and monitoring
-- ============================================================================

CREATE TABLE IF NOT EXISTS public.ai_usage_logs (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  feature TEXT NOT NULL DEFAULT 'ai-job-post-assistant',
  user_id UUID REFERENCES auth.users(id) ON DELETE SET NULL,
  action TEXT,
  input_length INTEGER,
  fields_extracted INTEGER,
  missing_fields_count INTEGER,
  readiness_status TEXT,
  latency_ms INTEGER,
  model_used TEXT,
  created_at TIMESTAMPTZ DEFAULT now()
);

-- Create indexes for common queries
CREATE INDEX IF NOT EXISTS idx_ai_usage_logs_user_id ON public.ai_usage_logs(user_id);
CREATE INDEX IF NOT EXISTS idx_ai_usage_logs_feature ON public.ai_usage_logs(feature);
CREATE INDEX IF NOT EXISTS idx_ai_usage_logs_created_at ON public.ai_usage_logs(created_at DESC);

-- Enable RLS
ALTER TABLE public.ai_usage_logs ENABLE ROW LEVEL SECURITY;

-- Policy: Users can only see their own logs
CREATE POLICY "Users can view own AI logs"
  ON public.ai_usage_logs FOR SELECT
  TO authenticated
  USING (auth.uid() = user_id);

-- Policy: Users can insert their own logs
CREATE POLICY "Users can insert own AI logs"
  ON public.ai_usage_logs FOR INSERT
  TO authenticated
  WITH CHECK (auth.uid() = user_id);

-- Policy: Admins can view all logs
CREATE POLICY "Admins can view all AI logs"
  ON public.ai_usage_logs FOR SELECT
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM public.profiles
      WHERE id = auth.uid() AND (is_admin = true OR role IN ('admin', 'super_admin'))
    )
  );

-- Add columns that may not exist if the table was created by an earlier migration
ALTER TABLE public.ai_usage_logs ADD COLUMN IF NOT EXISTS fields_extracted INTEGER;
ALTER TABLE public.ai_usage_logs ADD COLUMN IF NOT EXISTS missing_fields_count INTEGER;
ALTER TABLE public.ai_usage_logs ADD COLUMN IF NOT EXISTS readiness_status TEXT;
ALTER TABLE public.ai_usage_logs ADD COLUMN IF NOT EXISTS latency_ms INTEGER;

-- Add comment for documentation
COMMENT ON TABLE public.ai_usage_logs IS 'Logs AI feature usage for analytics and monitoring';
COMMENT ON COLUMN public.ai_usage_logs.feature IS 'Name of the AI feature (e.g., ai-job-post-assistant)';
COMMENT ON COLUMN public.ai_usage_logs.action IS 'Action performed (e.g., extract, polish, check)';
COMMENT ON COLUMN public.ai_usage_logs.input_length IS 'Length of input text in characters';
COMMENT ON COLUMN public.ai_usage_logs.fields_extracted IS 'Number of fields successfully extracted';
COMMENT ON COLUMN public.ai_usage_logs.missing_fields_count IS 'Number of fields marked as missing';
COMMENT ON COLUMN public.ai_usage_logs.readiness_status IS 'Overall readiness status from AI';
COMMENT ON COLUMN public.ai_usage_logs.latency_ms IS 'Request latency in milliseconds';
COMMENT ON COLUMN public.ai_usage_logs.model_used IS 'AI model used for the request';
