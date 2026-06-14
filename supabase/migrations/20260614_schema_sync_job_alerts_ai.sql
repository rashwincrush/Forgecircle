-- ============================================================================
-- SCHEMA SYNC PATCH: Job Alerts + AI Features
-- Date: 2026-06-14
-- Purpose: Supplement schema.sql with objects that exist in migrations
--          and production but are missing from the canonical dump.
-- HOW TO USE: Run this after all prior migrations to ensure schema completeness.
-- ============================================================================

-- ============================================================================
-- 1. ai_usage_logs (if created by old 20260525 migration with wrong columns)
-- ============================================================================
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM information_schema.tables
    WHERE table_schema = 'public' AND table_name = 'ai_usage_logs'
  ) THEN
    CREATE TABLE public.ai_usage_logs (
      id uuid DEFAULT gen_random_uuid() PRIMARY KEY,
      user_id uuid,
      feature text NOT NULL,
      action text,
      model_used text,
      status text DEFAULT 'success',
      input_tokens integer,
      output_tokens integer,
      metadata jsonb DEFAULT '{}',
      created_at timestamptz DEFAULT now()
    );
  END IF;
END $$;

ALTER TABLE public.ai_usage_logs ENABLE ROW LEVEL SECURITY;

CREATE POLICY IF NOT EXISTS "Users see own AI logs"
  ON public.ai_usage_logs FOR SELECT
  USING (
    auth.uid() = user_id OR EXISTS (
      SELECT 1 FROM profiles
      WHERE profiles.id = auth.uid()
      AND profiles.role IN ('admin', 'super_admin')
    )
  );

CREATE POLICY IF NOT EXISTS "ai_usage_logs_own_insert"
  ON public.ai_usage_logs FOR INSERT
  WITH CHECK (auth.uid() = user_id);

CREATE POLICY IF NOT EXISTS "ai_usage_logs_own_select"
  ON public.ai_usage_logs FOR SELECT
  USING (auth.uid() = user_id);

CREATE POLICY IF NOT EXISTS "service_role_insert_ai_logs"
  ON public.ai_usage_logs FOR INSERT TO service_role
  WITH CHECK (true);

CREATE INDEX IF NOT EXISTS idx_ai_usage_logs_user_id ON public.ai_usage_logs(user_id);
CREATE INDEX IF NOT EXISTS idx_ai_usage_logs_feature ON public.ai_usage_logs(feature);
CREATE INDEX IF NOT EXISTS idx_ai_usage_logs_created_at ON public.ai_usage_logs(created_at DESC);

GRANT ALL ON TABLE public.ai_usage_logs TO authenticated;
GRANT ALL ON TABLE public.ai_usage_logs TO service_role;

-- ============================================================================
-- 2. get_alert_performance_stats RPC
-- ============================================================================
CREATE OR REPLACE FUNCTION public.get_alert_performance_stats(p_user_id UUID)
RETURNS TABLE (
  alert_id UUID,
  total_jobs BIGINT,
  jobs_this_week BIGINT,
  avg_match_score NUMERIC
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  RETURN QUERY
  SELECT 
    ja.id AS alert_id,
    COUNT(j.id)::BIGINT AS total_jobs,
    COUNT(CASE WHEN j.created_at >= NOW() - INTERVAL '7 days' THEN 1 END)::BIGINT AS jobs_this_week,
    ROUND(AVG(
      CASE 
        WHEN j.id IS NOT NULL THEN 
          COALESCE(
            (
              SELECT COUNT(*) * 20
              FROM UNNEST(ja.keywords) AS alert_keyword
              WHERE alert_keyword ILIKE ANY(
                SELECT '%' || keyword || '%'
                FROM UNNEST(
                  ARRAY[
                    COALESCE(j.title, ''),
                    COALESCE(j.description, ''),
                    COALESCE(j.company_name, ''),
                    COALESCE(j.industry, '')
                  ]
                ) AS keyword
                WHERE keyword != ''
              )
            ),
            0
          )
        ELSE 0
      END
    ), 0)::NUMERIC AS avg_match_score
  FROM job_alerts ja
  LEFT JOIN jobs j ON (
    (ja.keywords IS NULL OR ja.keywords = '{}' OR 
     EXISTS (
       SELECT 1 FROM UNNEST(ja.keywords) k
       WHERE j.title ILIKE '%' || k || '%'
          OR j.description ILIKE '%' || k || '%'
     )
    )
    AND (ja.location IS NULL OR ja.location = '' OR 
         j.location ILIKE '%' || ja.location || '%'
    )
    AND (ja.job_type IS NULL OR ja.job_type = '' OR 
         j.job_type = ja.job_type
    )
    AND j.status = 'approved'
    AND j.is_active = true
    AND j.created_at >= ja.created_at
  )
  WHERE ja.user_id = p_user_id
    AND ja.is_active = true
  GROUP BY ja.id;
END;
$$;

GRANT EXECUTE ON FUNCTION public.get_alert_performance_stats(UUID) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_alert_performance_stats(UUID) TO service_role;

-- ============================================================================
-- 3. alert_transition_suggestions (full DDL)
-- ============================================================================
CREATE TABLE IF NOT EXISTS public.alert_transition_suggestions (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    alert_id uuid NOT NULL,
    current_keywords text[] DEFAULT '{}'::text[],
    current_experience_level text,
    current_min_salary numeric,
    current_max_salary numeric,
    suggested_keywords text[] DEFAULT '{}'::text[],
    suggested_experience_level text NOT NULL,
    suggested_min_salary numeric NOT NULL,
    suggested_max_salary numeric NOT NULL,
    reasoning text,
    status text DEFAULT 'pending'::text NOT NULL,
    created_at timestamp with time zone DEFAULT now(),
    responded_at timestamp with time zone,
    CONSTRAINT alert_transition_suggestions_pkey PRIMARY KEY (id),
    CONSTRAINT alert_transition_suggestions_status_check CHECK (
      status = ANY (ARRAY['pending'::text, 'accepted'::text, 'rejected'::text])
    )
);

ALTER TABLE ONLY public.alert_transition_suggestions
  ADD CONSTRAINT IF NOT EXISTS alert_transition_suggestions_alert_id_fkey
  FOREIGN KEY (alert_id) REFERENCES public.job_alerts(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.alert_transition_suggestions
  ADD CONSTRAINT IF NOT EXISTS alert_transition_suggestions_user_id_fkey
  FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;

CREATE INDEX IF NOT EXISTS idx_transition_suggestions_alert_id
  ON public.alert_transition_suggestions USING btree (alert_id);
CREATE INDEX IF NOT EXISTS idx_transition_suggestions_status
  ON public.alert_transition_suggestions USING btree (status);
CREATE INDEX IF NOT EXISTS idx_transition_suggestions_user_id
  ON public.alert_transition_suggestions USING btree (user_id);

ALTER TABLE public.alert_transition_suggestions ENABLE ROW LEVEL SECURITY;

CREATE POLICY IF NOT EXISTS "Users can view own transition suggestions"
  ON public.alert_transition_suggestions FOR SELECT TO authenticated
  USING (user_id = (SELECT auth.uid()));

CREATE POLICY IF NOT EXISTS "Users can update own pending suggestions"
  ON public.alert_transition_suggestions FOR UPDATE TO authenticated
  USING (
    (user_id = (SELECT auth.uid()))
    AND (status = 'pending'::text)
  );

CREATE POLICY IF NOT EXISTS "Service role can insert suggestions"
  ON public.alert_transition_suggestions FOR INSERT TO service_role
  WITH CHECK (true);

GRANT ALL ON TABLE public.alert_transition_suggestions TO authenticated;
GRANT ALL ON TABLE public.alert_transition_suggestions TO service_role;

-- ============================================================================
-- 4. Transition Suggestion RPCs
-- ============================================================================

-- get_pending_transition_suggestions
CREATE OR REPLACE FUNCTION public.get_pending_transition_suggestions(p_user_id uuid)
RETURNS TABLE (
  suggestion_id uuid,
  alert_id uuid,
  alert_name text,
  current_keywords text[],
  suggested_keywords text[],
  current_experience_level text,
  suggested_experience_level text,
  current_min_salary numeric,
  current_max_salary numeric,
  suggested_min_salary numeric,
  suggested_max_salary numeric,
  reasoning text,
  created_at timestamptz
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
BEGIN
  RETURN QUERY
  SELECT
    ats.id AS suggestion_id,
    ats.alert_id,
    ja.alert_name,
    ats.current_keywords,
    ats.suggested_keywords,
    ats.current_experience_level,
    ats.suggested_experience_level,
    ats.current_min_salary,
    ats.current_max_salary,
    ats.suggested_min_salary,
    ats.suggested_max_salary,
    ats.reasoning,
    ats.created_at
  FROM alert_transition_suggestions ats
  JOIN job_alerts ja ON ja.id = ats.alert_id
  WHERE ats.user_id = p_user_id
    AND ats.status = 'pending'
  ORDER BY ats.created_at DESC;
END;
$$;

GRANT EXECUTE ON FUNCTION public.get_pending_transition_suggestions(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_pending_transition_suggestions(uuid) TO service_role;

-- accept_transition_suggestion (hardened version)
CREATE OR REPLACE FUNCTION public.accept_transition_suggestion(
  p_suggestion_id uuid,
  p_user_id uuid
)
RETURNS boolean
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_suggestion RECORD;
  v_caller_id uuid := auth.uid();
BEGIN
  IF v_caller_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '28000';
  END IF;

  IF v_caller_id != p_user_id THEN
    RAISE EXCEPTION 'Unauthorized: can only accept your own suggestions' USING ERRCODE = '42501';
  END IF;

  SELECT * INTO v_suggestion
  FROM alert_transition_suggestions
  WHERE id = p_suggestion_id
    AND user_id = p_user_id
    AND status = 'pending';

  IF NOT FOUND THEN
    RETURN FALSE;
  END IF;

  UPDATE job_alerts
  SET
    keywords = v_suggestion.suggested_keywords,
    experience_level = v_suggestion.suggested_experience_level,
    min_salary = v_suggestion.suggested_min_salary,
    max_salary = v_suggestion.suggested_max_salary,
    updated_at = NOW()
  WHERE id = v_suggestion.alert_id
    AND user_id = p_user_id;

  UPDATE alert_transition_suggestions
  SET
    status = 'accepted',
    responded_at = NOW()
  WHERE id = p_suggestion_id;

  RETURN TRUE;
END;
$$;

GRANT EXECUTE ON FUNCTION public.accept_transition_suggestion(uuid, uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.accept_transition_suggestion(uuid, uuid) TO service_role;

-- reject_transition_suggestion (hardened version)
CREATE OR REPLACE FUNCTION public.reject_transition_suggestion(
  p_suggestion_id uuid,
  p_user_id uuid
)
RETURNS boolean
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_caller_id uuid := auth.uid();
BEGIN
  IF v_caller_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '28000';
  END IF;

  IF v_caller_id != p_user_id THEN
    RAISE EXCEPTION 'Unauthorized: can only reject your own suggestions' USING ERRCODE = '42501';
  END IF;

  UPDATE alert_transition_suggestions
  SET
    status = 'rejected',
    responded_at = NOW()
  WHERE id = p_suggestion_id
    AND user_id = p_user_id
    AND status = 'pending';

  RETURN FOUND;
END;
$$;

GRANT EXECUTE ON FUNCTION public.reject_transition_suggestion(uuid, uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.reject_transition_suggestion(uuid, uuid) TO service_role;
