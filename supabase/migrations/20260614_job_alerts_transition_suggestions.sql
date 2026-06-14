-- ============================================================================
-- MIGRATION: Job Alerts Transition Suggestions
-- Date: 2026-06-14
-- Purpose: Add missing alert_transition_suggestions table, RPCs, and RLS
--          that exist on production but were never captured in migrations.
-- Personas: @DatabaseRLS + @SecurityAudit + @SaaSArchitect
-- ============================================================================

-- ============================================================================
-- 1. alert_transition_suggestions TABLE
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

ALTER TABLE public.alert_transition_suggestions OWNER TO postgres;

-- ============================================================================
-- 2. FOREIGN KEYS
-- ============================================================================
ALTER TABLE ONLY public.alert_transition_suggestions
  ADD CONSTRAINT IF NOT EXISTS alert_transition_suggestions_alert_id_fkey
  FOREIGN KEY (alert_id) REFERENCES public.job_alerts(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.alert_transition_suggestions
  ADD CONSTRAINT IF NOT EXISTS alert_transition_suggestions_user_id_fkey
  FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;

-- ============================================================================
-- 3. INDEXES
-- ============================================================================
CREATE INDEX IF NOT EXISTS idx_transition_suggestions_alert_id
  ON public.alert_transition_suggestions USING btree (alert_id);

CREATE INDEX IF NOT EXISTS idx_transition_suggestions_status
  ON public.alert_transition_suggestions USING btree (status);

CREATE INDEX IF NOT EXISTS idx_transition_suggestions_user_id
  ON public.alert_transition_suggestions USING btree (user_id);

-- ============================================================================
-- 4. RLS
-- ============================================================================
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

-- ============================================================================
-- 5. RPC: get_pending_transition_suggestions
-- ============================================================================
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

ALTER FUNCTION public.get_pending_transition_suggestions(uuid) OWNER TO postgres;

-- ============================================================================
-- 6. RPC: reject_transition_suggestion
-- ============================================================================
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
  -- Validate authentication
  IF v_caller_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '28000';
  END IF;

  -- Ensure caller can only reject their own suggestions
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

ALTER FUNCTION public.reject_transition_suggestion(uuid, uuid) OWNER TO postgres;

-- ============================================================================
-- 7. GRANTS
-- ============================================================================
GRANT ALL ON TABLE public.alert_transition_suggestions TO anon;
GRANT ALL ON TABLE public.alert_transition_suggestions TO authenticated;
GRANT ALL ON TABLE public.alert_transition_suggestions TO service_role;

REVOKE ALL ON FUNCTION public.get_pending_transition_suggestions(uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.get_pending_transition_suggestions(uuid) TO authenticated;
GRANT ALL ON FUNCTION public.get_pending_transition_suggestions(uuid) TO service_role;

REVOKE ALL ON FUNCTION public.reject_transition_suggestion(uuid, uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.reject_transition_suggestion(uuid, uuid) TO authenticated;
GRANT ALL ON FUNCTION public.reject_transition_suggestion(uuid, uuid) TO service_role;

-- ============================================================================
-- 8. COMMENTS
-- ============================================================================
COMMENT ON TABLE public.alert_transition_suggestions IS
  'Stores AI-generated suggestions for graduating alumni to update their job alert preferences';
COMMENT ON FUNCTION public.get_pending_transition_suggestions(uuid) IS
  'Returns pending transition suggestions for a user with alert names';
COMMENT ON FUNCTION public.reject_transition_suggestion(uuid, uuid) IS
  'Marks a transition suggestion as rejected. Requires auth and ownership.';
