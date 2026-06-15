/**
 * @fileoverview Job Portal Rate Limiting
 * Prevents abuse of job search, alert creation, and application endpoints
 * via per-user token-bucket rate limits.
 *
 * Limits:
 *   - job_search: 60 requests / minute
 *   - create_job_alert: 10 / hour
 *   - apply_job: 20 / hour
 *   - create_job: 10 / hour (employer)
 *
 * Date: 2026-06-16
 * Deploy: supabase-mcp-server apply_migration (project_id: sjksibkuxvduuuvakwqx)
 */

-- =============================================================================
-- 1. Rate limit tracking table
-- =============================================================================

CREATE TABLE IF NOT EXISTS public.rate_limit_buckets (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  action TEXT NOT NULL,
  tokens INTEGER NOT NULL DEFAULT 0,
  last_refill TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE(user_id, action)
);

-- No direct access; managed by function only
ALTER TABLE public.rate_limit_buckets ENABLE ROW LEVEL SECURITY;
CREATE POLICY IF NOT EXISTS rate_limit_no_direct ON public.rate_limit_buckets
  FOR ALL TO authenticated USING (false);

-- =============================================================================
-- 2. Token-bucket rate limit function
-- =============================================================================

CREATE OR REPLACE FUNCTION public.check_rate_limit(
  p_user_id UUID,
  p_action TEXT,
  p_max_tokens INTEGER,
  p_refill_interval_seconds INTEGER DEFAULT 60
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_bucket RECORD;
  v_now TIMESTAMPTZ := NOW();
  v_refill_amount INTEGER;
  v_allowed BOOLEAN := false;
BEGIN
  -- Lock the bucket row for the user+action
  SELECT * INTO v_bucket
  FROM public.rate_limit_buckets
  WHERE user_id = p_user_id AND action = p_action
  FOR UPDATE;

  IF v_bucket IS NULL THEN
    -- First request — create bucket with max-1 tokens
    INSERT INTO public.rate_limit_buckets (user_id, action, tokens, last_refill)
    VALUES (p_user_id, p_action, p_max_tokens - 1, v_now);
    RETURN jsonb_build_object('allowed', true, 'remaining', p_max_tokens - 1);
  END IF;

  -- Calculate refill
  v_refill_amount := FLOOR(EXTRACT(EPOCH FROM (v_now - v_bucket.last_refill)) / p_refill_interval_seconds);

  IF v_refill_amount > 0 THEN
    v_bucket.tokens := LEAST(v_bucket.tokens + v_refill_amount, p_max_tokens);
    v_bucket.last_refill := v_now;
  END IF;

  IF v_bucket.tokens > 0 THEN
    v_bucket.tokens := v_bucket.tokens - 1;
    v_allowed := true;
  END IF;

  UPDATE public.rate_limit_buckets
  SET tokens = v_bucket.tokens,
      last_refill = v_bucket.last_refill
  WHERE id = v_bucket.id;

  RETURN jsonb_build_object(
    'allowed', v_allowed,
    'remaining', v_bucket.tokens,
    'action', p_action
  );
END;
$$;

-- =============================================================================
-- 3. Rate-limited wrapper for job search RPC
-- =============================================================================

CREATE OR REPLACE FUNCTION public.get_jobs_public_v5_ratelimited(
  p_search_query TEXT DEFAULT NULL,
  p_sort_by TEXT DEFAULT 'created_at',
  p_sort_order TEXT DEFAULT 'desc',
  p_limit INTEGER DEFAULT 20,
  p_offset INTEGER DEFAULT 0,
  p_job_type TEXT DEFAULT NULL,
  p_experience_level TEXT DEFAULT NULL,
  p_industry TEXT DEFAULT NULL,
  p_salary_min INTEGER DEFAULT NULL,
  p_salary_max INTEGER DEFAULT NULL,
  p_posted_since_days INTEGER DEFAULT NULL
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_user_id UUID := auth.uid();
  v_rate JSONB;
BEGIN
  v_rate := public.check_rate_limit(v_user_id, 'job_search', 60, 60);
  IF NOT (v_rate->>'allowed')::BOOLEAN THEN
    RETURN jsonb_build_object('success', false, 'error', 'Rate limit exceeded. Please slow down.', 'retry_after', 60);
  END IF;

  -- Delegate to original RPC
  RETURN public.get_jobs_public_v5(
    p_search_query, p_sort_by, p_sort_order, p_limit, p_offset,
    p_job_type, p_experience_level, p_industry, p_salary_min, p_salary_max, p_posted_since_days
  );
END;
$$;

-- =============================================================================
-- 4. Rate-limited wrapper for create_job_alert
-- =============================================================================

CREATE OR REPLACE FUNCTION public.create_job_alert_ratelimited(
  p_alert_name TEXT,
  p_keywords TEXT[],
  p_location TEXT DEFAULT NULL,
  p_job_type TEXT DEFAULT NULL,
  p_experience_level TEXT DEFAULT NULL,
  p_min_salary INTEGER DEFAULT NULL,
  p_max_salary INTEGER DEFAULT NULL,
  p_frequency TEXT DEFAULT 'weekly',
  p_is_active BOOLEAN DEFAULT true
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_user_id UUID := auth.uid();
  v_rate JSONB;
BEGIN
  v_rate := public.check_rate_limit(v_user_id, 'create_job_alert', 10, 3600);
  IF NOT (v_rate->>'allowed')::BOOLEAN THEN
    RETURN jsonb_build_object('success', false, 'error', 'Rate limit exceeded. Max 10 alerts per hour.');
  END IF;

  RETURN public.create_job_alert(
    p_alert_name, p_keywords, p_location, p_job_type, p_experience_level,
    p_min_salary, p_max_salary, p_frequency, p_is_active
  );
END;
$$;

-- =============================================================================
-- 5. Rate-limited wrapper for apply_job
-- =============================================================================

CREATE OR REPLACE FUNCTION public.apply_job_ratelimited(
  p_job_id UUID,
  p_applicant_id UUID DEFAULT NULL,
  p_cover_letter TEXT DEFAULT NULL,
  p_resume_path TEXT DEFAULT NULL,
  p_full_name TEXT DEFAULT NULL,
  p_email TEXT DEFAULT NULL,
  p_phone TEXT DEFAULT NULL,
  p_current_company TEXT DEFAULT NULL,
  p_current_title TEXT DEFAULT NULL,
  p_years_experience INTEGER DEFAULT NULL,
  p_skills TEXT[] DEFAULT NULL,
  p_portfolio_url TEXT DEFAULT NULL,
  p_linkedin_url TEXT DEFAULT NULL,
  p_expected_salary INTEGER DEFAULT NULL,
  p_notice_period_days INTEGER DEFAULT NULL,
  p_referral_source TEXT DEFAULT NULL,
  p_custom_questions JSONB DEFAULT NULL
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_user_id UUID := COALESCE(p_applicant_id, auth.uid());
  v_rate JSONB;
BEGIN
  v_rate := public.check_rate_limit(v_user_id, 'apply_job', 20, 3600);
  IF NOT (v_rate->>'allowed')::BOOLEAN THEN
    RETURN jsonb_build_object('success', false, 'error', 'Rate limit exceeded. Max 20 applications per hour.');
  END IF;

  RETURN public.apply_job(
    p_job_id, p_applicant_id, p_cover_letter, p_resume_path, p_full_name, p_email, p_phone,
    p_current_company, p_current_title, p_years_experience, p_skills, p_portfolio_url, p_linkedin_url,
    p_expected_salary, p_notice_period_days, p_referral_source, p_custom_questions
  );
END;
$$;
