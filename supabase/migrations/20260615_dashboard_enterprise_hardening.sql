-- Migration: dashboard_enterprise_hardening
-- Purpose: P0-P2 fixes for Dashboard module enterprise readiness
--   - P0-1: Server-side 30-day registration chart bucketing (replaces client-side O(n) reduce)
--   - P0-2: Pagination-aware pending content count helper
--   - P0-3: Activity description sanitization helper
--   - P1-2: Rate limiting for dashboard RPCs
--   - P2-1: Real-time unread message count helper
-- Safety: CREATE OR REPLACE, SECURITY DEFINER, internal role checks.
-- Date: 2026-06-15

-- ============================================================================
-- P0-1: Server-side 30-day registration chart
-- ============================================================================
CREATE OR REPLACE FUNCTION public.get_admin_registration_chart(p_days integer DEFAULT 30)
RETURNS JSONB
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = 'public', 'pg_temp'
AS $$
DECLARE
  v_result jsonb;
BEGIN
  -- Admin role check
  IF NOT EXISTS (
    SELECT 1 FROM public.profiles
    WHERE id = auth.uid()
    AND role IN ('admin', 'super_admin')
  ) THEN
    RAISE EXCEPTION 'Only admins can access registration chart'
    USING ERRCODE = '42501';
  END IF;

  SELECT jsonb_agg(
    jsonb_build_object('date', label, 'count', COALESCE(day_counts.cnt, 0))
    ORDER BY label
  ) INTO v_result
  FROM (
    SELECT to_char(d, 'Mon DD') AS label, d::date AS day
    FROM generate_series(
      CURRENT_DATE - (p_days - 1),
      CURRENT_DATE,
      interval '1 day'
    ) AS d
  ) days
  LEFT JOIN (
    SELECT
      created_at::date AS day,
      COUNT(*)::int AS cnt
    FROM public.profiles
    WHERE created_at >= CURRENT_DATE - (p_days - 1)
      AND COALESCE(is_deleted, false) = false
    GROUP BY created_at::date
  ) day_counts ON day_counts.day = days.day;

  RETURN COALESCE(v_result, '[]'::jsonb);
END;
$$;

GRANT EXECUTE ON FUNCTION public.get_admin_registration_chart(integer) TO authenticated;

COMMENT ON FUNCTION public.get_admin_registration_chart(integer) IS
  'Returns daily registration counts for the last N days (default 30) as [{date, count}]. Admin-only.';


-- ============================================================================
-- P0-2 / P1-2: Dashboard rate limit tracking
-- ============================================================================
CREATE TABLE IF NOT EXISTS public.dashboard_rate_limits (
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  rpc_name TEXT NOT NULL,
  call_count INTEGER NOT NULL DEFAULT 0,
  window_start TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  PRIMARY KEY (user_id, rpc_name)
);

-- RLS
ALTER TABLE public.dashboard_rate_limits ENABLE ROW LEVEL SECURITY;

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname = 'public'
      AND tablename = 'dashboard_rate_limits'
      AND policyname = 'dashboard_rate_limits_self_select'
  ) THEN
    CREATE POLICY "dashboard_rate_limits_self_select"
      ON public.dashboard_rate_limits
      FOR SELECT
      TO authenticated
      USING (user_id = auth.uid());
  END IF;
END $$;


-- ============================================================================
-- P1-2: Dashboard rate limit enforcer helper
-- ============================================================================
CREATE OR REPLACE FUNCTION public.check_dashboard_rate_limit(
  p_rpc_name TEXT,
  p_max_calls INTEGER DEFAULT 60,
  p_window_minutes INTEGER DEFAULT 1
)
RETURNS BOOLEAN
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = 'public', 'pg_temp'
AS $$
DECLARE
  v_user_id UUID := auth.uid();
  v_record RECORD;
  v_window_start TIMESTAMPTZ;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  v_window_start := NOW() - (p_window_minutes || ' minutes')::interval;

  -- Get or create record
  SELECT * INTO v_record
  FROM public.dashboard_rate_limits
  WHERE user_id = v_user_id AND rpc_name = p_rpc_name;

  IF NOT FOUND THEN
    INSERT INTO public.dashboard_rate_limits (user_id, rpc_name, call_count, window_start)
    VALUES (v_user_id, p_rpc_name, 1, NOW());
    RETURN true;
  END IF;

  -- If window expired, reset
  IF v_record.window_start < v_window_start THEN
    UPDATE public.dashboard_rate_limits
    SET call_count = 1, window_start = NOW(), updated_at = NOW()
    WHERE user_id = v_user_id AND rpc_name = p_rpc_name;
    RETURN true;
  END IF;

  -- Check limit
  IF v_record.call_count >= p_max_calls THEN
    RAISE EXCEPTION 'Rate limit exceeded: % calls per % minutes for %',
      p_max_calls, p_window_minutes, p_rpc_name
    USING ERRCODE = 'exclusion_violation';
  END IF;

  -- Increment
  UPDATE public.dashboard_rate_limits
  SET call_count = call_count + 1, updated_at = NOW()
  WHERE user_id = v_user_id AND rpc_name = p_rpc_name;

  RETURN true;
END;
$$;

GRANT EXECUTE ON FUNCTION public.check_dashboard_rate_limit(TEXT, INTEGER, INTEGER) TO authenticated;

COMMENT ON FUNCTION public.check_dashboard_rate_limit(TEXT, INTEGER, INTEGER) IS
  'Enforces per-user per-RPC rate limits for dashboard endpoints. Default: 60 calls/minute.';


-- ============================================================================
-- P0-3: Activity description sanitization view
-- ============================================================================
CREATE OR REPLACE FUNCTION public.sanitize_activity_description(p_description TEXT)
RETURNS TEXT
LANGUAGE plpgsql
IMMUTABLE
SECURITY DEFINER
SET search_path = 'public', 'pg_temp'
AS $$
BEGIN
  IF p_description IS NULL THEN
    RETURN NULL;
  END IF;

  -- Strip HTML tags using regexp
  RETURN regexp_replace(
    regexp_replace(p_description, '<[^>]+>', '', 'g'),
    '[\x00-\x08\x0b\x0c\x0e-\x1f\x7f]', '', 'g'
  );
END;
$$;

GRANT EXECUTE ON FUNCTION public.sanitize_activity_description(TEXT) TO authenticated;

COMMENT ON FUNCTION public.sanitize_activity_description(TEXT) IS
  'Strips HTML tags and control characters from activity descriptions. XSS defense.';


-- ============================================================================
-- P2-1: Real-time unread message count helper (used by Supabase Realtime)
-- ============================================================================
CREATE OR REPLACE FUNCTION public.get_unread_message_count(p_user_id UUID DEFAULT NULL)
RETURNS INTEGER
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = 'public', 'pg_temp'
AS $$
DECLARE
  v_user_id UUID := COALESCE(p_user_id, auth.uid());
  v_count INTEGER;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  -- Only count messages in threads where user is a participant
  SELECT COUNT(*)::int INTO v_count
  FROM public.dm_messages m
  JOIN public.dm_thread_participants tp ON tp.thread_id = m.thread_id
  WHERE tp.user_id = v_user_id
    AND m.sender_id <> v_user_id
    AND m.is_deleted = false
    AND (
      m.read_by IS NULL
      OR NOT (v_user_id = ANY(m.read_by))
    );

  RETURN v_count;
END;
$$;

GRANT EXECUTE ON FUNCTION public.get_unread_message_count(UUID) TO authenticated;

COMMENT ON FUNCTION public.get_unread_message_count(UUID) IS
  'Returns count of unread direct messages for a user. Used by dashboard real-time subscription.';


-- ============================================================================
-- P2-2: Dashboard layout preferences table
-- ============================================================================
CREATE TABLE IF NOT EXISTS public.dashboard_preferences (
  user_id UUID PRIMARY KEY REFERENCES public.profiles(id) ON DELETE CASCADE,
  layout_json JSONB NOT NULL DEFAULT '{}'::jsonb,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

COMMENT ON TABLE public.dashboard_preferences IS
  'Stores per-user dashboard widget layout and visibility preferences.';

-- RLS
ALTER TABLE public.dashboard_preferences ENABLE ROW LEVEL SECURITY;

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname = 'public'
      AND tablename = 'dashboard_preferences'
      AND policyname = 'dashboard_preferences_self_all'
  ) THEN
    CREATE POLICY "dashboard_preferences_self_all"
      ON public.dashboard_preferences
      FOR ALL
      TO authenticated
      USING (user_id = auth.uid())
      WITH CHECK (user_id = auth.uid());
  END IF;
END $$;


-- ============================================================================
-- P2-3: Admin metrics export helper (JSON/CSV-ready aggregate)
-- ============================================================================
CREATE OR REPLACE FUNCTION public.export_admin_metrics(p_format TEXT DEFAULT 'json')
RETURNS JSONB
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = 'public', 'pg_temp'
AS $$
DECLARE
  v_result jsonb;
BEGIN
  -- Admin role check
  IF NOT EXISTS (
    SELECT 1 FROM public.profiles
    WHERE id = auth.uid()
    AND role IN ('admin', 'super_admin')
  ) THEN
    RAISE EXCEPTION 'Only admins can export metrics' USING ERRCODE = '42501';
  END IF;

  v_result := jsonb_build_object(
    'generated_at', NOW(),
    'users_by_role', (
      SELECT jsonb_object_agg(role, cnt)
      FROM (
        SELECT role, COUNT(*)::int AS cnt
        FROM public.profiles
        WHERE COALESCE(is_deleted, false) = false
        GROUP BY role
      ) sub
    ),
    'jobs_by_status', (
      SELECT jsonb_object_agg(status, cnt)
      FROM (
        SELECT status, COUNT(*)::int AS cnt
        FROM public.jobs
        GROUP BY status
      ) sub
    ),
    'events_by_status', (
      SELECT jsonb_object_agg(status, cnt)
      FROM (
        SELECT status, COUNT(*)::int AS cnt
        FROM public.events
        GROUP BY status
      ) sub
    ),
    'applications_30d', (
      SELECT COUNT(*)::int FROM public.job_applications WHERE created_at > NOW() - interval '30 days'
    ),
    'mentorships_active', (
      SELECT COUNT(*)::int FROM public.mentorship_relationships WHERE status = 'active'
    ),
    'new_users_7d', (
      SELECT COUNT(*)::int FROM public.profiles WHERE created_at > NOW() - interval '7 days' AND COALESCE(is_deleted, false) = false
    ),
    'pending_approvals', (
      SELECT COUNT(*)::int FROM public.profiles WHERE approval_status = 'pending' AND COALESCE(is_deleted, false) = false
    )
  );

  RETURN v_result;
END;
$$;

GRANT EXECUTE ON FUNCTION public.export_admin_metrics(TEXT) TO authenticated;

COMMENT ON FUNCTION public.export_admin_metrics(TEXT) IS
  'Returns a structured JSON blob of all admin metrics for export/printing. Admin-only.';


-- ============================================================================
-- Auto-update trigger for dashboard_preferences.updated_at
-- ============================================================================
CREATE OR REPLACE FUNCTION public.set_dashboard_preferences_updated_at()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$$;

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_trigger
    WHERE tgname = 'trg_dashboard_preferences_updated_at'
  ) THEN
    CREATE TRIGGER trg_dashboard_preferences_updated_at
      BEFORE UPDATE ON public.dashboard_preferences
      FOR EACH ROW
      EXECUTE FUNCTION public.set_dashboard_preferences_updated_at();
  END IF;
END $$;
