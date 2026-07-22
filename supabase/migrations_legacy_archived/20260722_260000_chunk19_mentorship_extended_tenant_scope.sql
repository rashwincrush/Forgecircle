-- Chunk 19: Mentorship Extended Tables — Tenant Scope
-- Tables: mentee_profiles, mentees, mentor_availability, mentor_calendar_auth,
--         mentorship_appointments, mentorship_feedback, mentorship_goals,
--         mentorship_messages, mentorship_plans, mentorship_progress,
--         mentorship_session_feedback (11 tables)
-- Pattern: RESTRICTIVE tenant_scope FOR ALL with USING + WITH CHECK
-- Jira: CIRCLE-320
-- Date: 2026-07-22

BEGIN;

-- ============================================================================
-- PART 1: Add tenant_id column + backfill + NOT NULL + DEFAULT + indexes
-- ============================================================================

-- Step 1a: Add tenant_id column (nullable first) to all 11 tables
ALTER TABLE public.mentee_profiles ADD COLUMN IF NOT EXISTS tenant_id uuid;
ALTER TABLE public.mentees ADD COLUMN IF NOT EXISTS tenant_id uuid;
ALTER TABLE public.mentor_availability ADD COLUMN IF NOT EXISTS tenant_id uuid;
ALTER TABLE public.mentor_calendar_auth ADD COLUMN IF NOT EXISTS tenant_id uuid;
ALTER TABLE public.mentorship_appointments ADD COLUMN IF NOT EXISTS tenant_id uuid;
ALTER TABLE public.mentorship_feedback ADD COLUMN IF NOT EXISTS tenant_id uuid;
ALTER TABLE public.mentorship_goals ADD COLUMN IF NOT EXISTS tenant_id uuid;
ALTER TABLE public.mentorship_messages ADD COLUMN IF NOT EXISTS tenant_id uuid;
ALTER TABLE public.mentorship_plans ADD COLUMN IF NOT EXISTS tenant_id uuid;
ALTER TABLE public.mentorship_progress ADD COLUMN IF NOT EXISTS tenant_id uuid;
ALTER TABLE public.mentorship_session_feedback ADD COLUMN IF NOT EXISTS tenant_id uuid;

-- Step 1b: Backfill from profiles.tenant_id (direct user_id FKs)
UPDATE public.mentee_profiles t SET tenant_id = p.tenant_id
FROM public.profiles p WHERE t.user_id = p.id AND t.tenant_id IS NULL;

UPDATE public.mentees t SET tenant_id = p.tenant_id
FROM public.profiles p WHERE t.user_id = p.id AND t.tenant_id IS NULL;

UPDATE public.mentor_availability t SET tenant_id = p.tenant_id
FROM public.profiles p WHERE t.mentor_id = p.id AND t.tenant_id IS NULL;

UPDATE public.mentor_calendar_auth t SET tenant_id = p.tenant_id
FROM public.profiles p WHERE t.mentor_id = p.id AND t.tenant_id IS NULL;

UPDATE public.mentorship_plans t SET tenant_id = p.tenant_id
FROM public.profiles p WHERE t.mentee_id = p.id AND t.tenant_id IS NULL;

UPDATE public.mentorship_plans t SET tenant_id = p.tenant_id
FROM public.profiles p WHERE t.mentor_id = p.id AND t.tenant_id IS NULL;

UPDATE public.mentorship_session_feedback t SET tenant_id = p.tenant_id
FROM public.profiles p WHERE t.submitted_by = p.id AND t.tenant_id IS NULL;

-- Step 1c: Backfill from already-tenant-scoped parent tables (Chunk 12)
-- mentorship_feedback → mentorship_requests.tenant_id
UPDATE public.mentorship_feedback t SET tenant_id = mr.tenant_id
FROM public.mentorship_requests mr WHERE t.mentorship_request_id = mr.id AND t.tenant_id IS NULL;

-- mentorship_feedback fallback: submitted_by → profiles.tenant_id
UPDATE public.mentorship_feedback t SET tenant_id = p.tenant_id
FROM public.profiles p WHERE t.submitted_by = p.id AND t.tenant_id IS NULL;

-- mentorship_goals → mentorship_relationships.tenant_id
UPDATE public.mentorship_goals t SET tenant_id = mr.tenant_id
FROM public.mentorship_relationships mr WHERE t.mentorship_id = mr.id AND t.tenant_id IS NULL;

-- mentorship_goals fallback: created_by → profiles.tenant_id
UPDATE public.mentorship_goals t SET tenant_id = p.tenant_id
FROM public.profiles p WHERE t.created_by = p.id AND t.tenant_id IS NULL;

-- mentorship_messages → mentorship_requests.tenant_id
UPDATE public.mentorship_messages t SET tenant_id = mr.tenant_id
FROM public.mentorship_requests mr WHERE t.mentorship_request_id = mr.id AND t.tenant_id IS NULL;

-- mentorship_messages fallback: sender_id → profiles.tenant_id
UPDATE public.mentorship_messages t SET tenant_id = p.tenant_id
FROM public.profiles p WHERE t.sender_id = p.id AND t.tenant_id IS NULL;

-- mentorship_progress → mentorship_relationships.tenant_id
UPDATE public.mentorship_progress t SET tenant_id = mr.tenant_id
FROM public.mentorship_relationships mr WHERE t.mentorship_id = mr.id AND t.tenant_id IS NULL;

-- mentorship_progress fallback: updated_by → profiles.tenant_id
UPDATE public.mentorship_progress t SET tenant_id = p.tenant_id
FROM public.profiles p WHERE t.updated_by = p.id AND t.tenant_id IS NULL;

-- Step 1d: Backfill mentorship_appointments from mentee_profiles (now has tenant_id)
UPDATE public.mentorship_appointments t SET tenant_id = mp.tenant_id
FROM public.mentee_profiles mp WHERE t.mentee_id = mp.id AND t.tenant_id IS NULL;

-- mentorship_appointments fallback: availability_id → mentor_availability (now has tenant_id)
UPDATE public.mentorship_appointments t SET tenant_id = ma.tenant_id
FROM public.mentor_availability ma WHERE t.availability_id = ma.id AND t.tenant_id IS NULL;

-- Step 1e: Fallback to default tenant for any remaining NULL
UPDATE public.mentee_profiles SET tenant_id = '00000000-0000-0000-0000-000000000001' WHERE tenant_id IS NULL;
UPDATE public.mentees SET tenant_id = '00000000-0000-0000-0000-000000000001' WHERE tenant_id IS NULL;
UPDATE public.mentor_availability SET tenant_id = '00000000-0000-0000-0000-000000000001' WHERE tenant_id IS NULL;
UPDATE public.mentor_calendar_auth SET tenant_id = '00000000-0000-0000-0000-000000000001' WHERE tenant_id IS NULL;
UPDATE public.mentorship_appointments SET tenant_id = '00000000-0000-0000-0000-000000000001' WHERE tenant_id IS NULL;
UPDATE public.mentorship_feedback SET tenant_id = '00000000-0000-0000-0000-000000000001' WHERE tenant_id IS NULL;
UPDATE public.mentorship_goals SET tenant_id = '00000000-0000-0000-0000-000000000001' WHERE tenant_id IS NULL;
UPDATE public.mentorship_messages SET tenant_id = '00000000-0000-0000-0000-000000000001' WHERE tenant_id IS NULL;
UPDATE public.mentorship_plans SET tenant_id = '00000000-0000-0000-0000-000000000001' WHERE tenant_id IS NULL;
UPDATE public.mentorship_progress SET tenant_id = '00000000-0000-0000-0000-000000000001' WHERE tenant_id IS NULL;
UPDATE public.mentorship_session_feedback SET tenant_id = '00000000-0000-0000-0000-000000000001' WHERE tenant_id IS NULL;

-- Step 1f: Set NOT NULL + DEFAULT current_tenant_id()
ALTER TABLE public.mentee_profiles ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE public.mentee_profiles ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();

ALTER TABLE public.mentees ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE public.mentees ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();

ALTER TABLE public.mentor_availability ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE public.mentor_availability ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();

ALTER TABLE public.mentor_calendar_auth ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE public.mentor_calendar_auth ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();

ALTER TABLE public.mentorship_appointments ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE public.mentorship_appointments ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();

ALTER TABLE public.mentorship_feedback ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE public.mentorship_feedback ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();

ALTER TABLE public.mentorship_goals ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE public.mentorship_goals ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();

ALTER TABLE public.mentorship_messages ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE public.mentorship_messages ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();

ALTER TABLE public.mentorship_plans ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE public.mentorship_plans ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();

ALTER TABLE public.mentorship_progress ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE public.mentorship_progress ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();

ALTER TABLE public.mentorship_session_feedback ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE public.mentorship_session_feedback ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();

-- Step 1g: Create indexes on tenant_id
CREATE INDEX IF NOT EXISTS idx_mentee_profiles_tenant_id ON public.mentee_profiles (tenant_id);
CREATE INDEX IF NOT EXISTS idx_mentees_tenant_id ON public.mentees (tenant_id);
CREATE INDEX IF NOT EXISTS idx_mentor_availability_tenant_id ON public.mentor_availability (tenant_id);
CREATE INDEX IF NOT EXISTS idx_mentor_calendar_auth_tenant_id ON public.mentor_calendar_auth (tenant_id);
CREATE INDEX IF NOT EXISTS idx_mentorship_appointments_tenant_id ON public.mentorship_appointments (tenant_id);
CREATE INDEX IF NOT EXISTS idx_mentorship_feedback_tenant_id ON public.mentorship_feedback (tenant_id);
CREATE INDEX IF NOT EXISTS idx_mentorship_goals_tenant_id ON public.mentorship_goals (tenant_id);
CREATE INDEX IF NOT EXISTS idx_mentorship_messages_tenant_id ON public.mentorship_messages (tenant_id);
CREATE INDEX IF NOT EXISTS idx_mentorship_plans_tenant_id ON public.mentorship_plans (tenant_id);
CREATE INDEX IF NOT EXISTS idx_mentorship_progress_tenant_id ON public.mentorship_progress (tenant_id);
CREATE INDEX IF NOT EXISTS idx_mentorship_session_feedback_tenant_id ON public.mentorship_session_feedback (tenant_id);

-- ============================================================================
-- PART 2: RESTRICTIVE tenant_scope RLS policies (USING + WITH CHECK)
-- ============================================================================

CREATE POLICY mentee_profiles_tenant_scope ON public.mentee_profiles
  AS RESTRICTIVE FOR ALL
  USING ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin())
  WITH CHECK ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin());

CREATE POLICY mentees_tenant_scope ON public.mentees
  AS RESTRICTIVE FOR ALL
  USING ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin())
  WITH CHECK ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin());

CREATE POLICY mentor_availability_tenant_scope ON public.mentor_availability
  AS RESTRICTIVE FOR ALL
  USING ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin())
  WITH CHECK ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin());

CREATE POLICY mentor_calendar_auth_tenant_scope ON public.mentor_calendar_auth
  AS RESTRICTIVE FOR ALL
  USING ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin())
  WITH CHECK ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin());

CREATE POLICY mentorship_appointments_tenant_scope ON public.mentorship_appointments
  AS RESTRICTIVE FOR ALL
  USING ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin())
  WITH CHECK ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin());

CREATE POLICY mentorship_feedback_tenant_scope ON public.mentorship_feedback
  AS RESTRICTIVE FOR ALL
  USING ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin())
  WITH CHECK ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin());

CREATE POLICY mentorship_goals_tenant_scope ON public.mentorship_goals
  AS RESTRICTIVE FOR ALL
  USING ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin())
  WITH CHECK ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin());

CREATE POLICY mentorship_messages_tenant_scope ON public.mentorship_messages
  AS RESTRICTIVE FOR ALL
  USING ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin())
  WITH CHECK ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin());

CREATE POLICY mentorship_plans_tenant_scope ON public.mentorship_plans
  AS RESTRICTIVE FOR ALL
  USING ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin())
  WITH CHECK ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin());

CREATE POLICY mentorship_progress_tenant_scope ON public.mentorship_progress
  AS RESTRICTIVE FOR ALL
  USING ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin())
  WITH CHECK ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin());

CREATE POLICY mentorship_session_feedback_tenant_scope ON public.mentorship_session_feedback
  AS RESTRICTIVE FOR ALL
  USING ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin())
  WITH CHECK ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin());

-- ============================================================================
-- PART 3: Fix get_avg_session_rating — add tenant_id filter (P0 cross-tenant leak)
-- ============================================================================

CREATE OR REPLACE FUNCTION public.get_avg_session_rating()
  RETURNS numeric
  LANGUAGE sql
  STABLE SECURITY DEFINER
  SET search_path TO 'public'
AS $function$
  SELECT COALESCE(ROUND(AVG(rating)::numeric, 1), 0)
  FROM public.mentorship_session_feedback
  WHERE rating IS NOT NULL
    AND tenant_id = public.current_tenant_id();
$function$;

COMMIT;
