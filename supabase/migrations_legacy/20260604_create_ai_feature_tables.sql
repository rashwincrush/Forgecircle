-- ============================================
-- AI USAGE LOGS
-- Tracks every Groq API call across all 6 features
-- Used for: analytics, rate limiting, billing, compliance
-- ============================================
CREATE TABLE IF NOT EXISTS ai_usage_logs (
  id uuid DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id uuid REFERENCES auth.users(id) ON DELETE CASCADE,
  college_id uuid,
  feature text NOT NULL,
  action text,
  model_used text,
  status text DEFAULT 'success',
  input_tokens int,
  output_tokens int,
  error_message text,
  metadata jsonb DEFAULT '{}',
  created_at timestamptz DEFAULT now()
);

ALTER TABLE ai_usage_logs ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users see own AI logs" ON ai_usage_logs
  FOR SELECT USING (
    auth.uid() = user_id OR EXISTS (
      SELECT 1 FROM profiles
      WHERE profiles.id = auth.uid()
      AND profiles.role IN ('admin', 'super_admin')
    )
  );

CREATE POLICY "Edge functions insert AI logs" ON ai_usage_logs
  FOR INSERT WITH CHECK (true);

-- ============================================
-- MENTORSHIP PLANS
-- Stores AI-generated 12-week plans from find-mentor-match
-- ============================================
CREATE TABLE IF NOT EXISTS mentorship_plans (
  id uuid DEFAULT gen_random_uuid() PRIMARY KEY,
  mentee_id uuid REFERENCES auth.users(id) ON DELETE CASCADE NOT NULL,
  mentor_id uuid REFERENCES auth.users(id) ON DELETE CASCADE NOT NULL,
  college_id uuid,
  plan_json jsonb NOT NULL,
  status text DEFAULT 'pending_acceptance',
  accepted_at timestamptz,
  completed_at timestamptz,
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now(),
  CONSTRAINT valid_plan_status CHECK (
    status IN ('pending_acceptance', 'active', 'completed', 'declined')
  )
);

ALTER TABLE mentorship_plans ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users see their mentorship plans" ON mentorship_plans
  FOR SELECT USING (
    auth.uid() = mentee_id OR auth.uid() = mentor_id
  );

CREATE POLICY "Edge functions insert mentorship plans" ON mentorship_plans
  FOR INSERT WITH CHECK (true);

CREATE POLICY "Edge functions update mentorship plans" ON mentorship_plans
  FOR UPDATE USING (true);

-- ============================================
-- ADMIN NARRATIVES
-- Caches daily AI-generated briefing for admin dashboard
-- Refreshed every 24 hours. One row per college.
-- ============================================
CREATE TABLE IF NOT EXISTS admin_narratives (
  id uuid DEFAULT gen_random_uuid() PRIMARY KEY,
  college_id uuid NOT NULL UNIQUE,
  admin_id uuid REFERENCES auth.users(id),
  narrative_json jsonb NOT NULL,
  generated_at timestamptz DEFAULT now(),
  expires_at timestamptz DEFAULT (now() + interval '24 hours'),
  created_at timestamptz DEFAULT now()
);

ALTER TABLE admin_narratives ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Admins see college narratives" ON admin_narratives
  FOR SELECT USING (
    EXISTS (
      SELECT 1 FROM profiles
      WHERE profiles.id = auth.uid()
      AND profiles.role IN ('admin', 'super_admin')
    )
  );

CREATE POLICY "Edge functions upsert narratives" ON admin_narratives
  FOR ALL WITH CHECK (true);

-- ============================================
-- PROFILE COLUMNS
-- Add AI-related fields to profiles table
-- ============================================
ALTER TABLE profiles ADD COLUMN IF NOT EXISTS digest_preference text DEFAULT 'weekly';
ALTER TABLE profiles ADD COLUMN IF NOT EXISTS profile_completion_percentage int DEFAULT 0;
ALTER TABLE profiles ADD COLUMN IF NOT EXISTS ai_profile_generated boolean DEFAULT false;

-- Constraint on digest_preference
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM information_schema.table_constraints
    WHERE constraint_name = 'valid_digest_preference'
  ) THEN
    ALTER TABLE profiles DROP CONSTRAINT IF EXISTS valid_digest_preference, ADD CONSTRAINT valid_digest_preference CHECK (digest_preference IN ('daily', 'weekly', 'never'));
  END IF;
END $$;
