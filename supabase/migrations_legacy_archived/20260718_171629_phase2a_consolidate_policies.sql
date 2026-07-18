-- ============================================================
-- Consolidate INSERT/UPDATE policies for Wave 2A tables
-- Drop block_* and tenant_* INSERT/UPDATE policies, recreate as single
-- consolidated policy per command with AND logic.
-- ============================================================

DO $$
DECLARE
  r record;
  tables_to_fix text[] := ARRAY['groups','events','jobs','companies','job_applications','mentorships','mentorship_relationships','placement_drives'];
BEGIN
  FOR r IN
    SELECT tablename, policyname
    FROM pg_policies
    WHERE schemaname = 'public'
    AND tablename = ANY(tables_to_fix)
    AND cmd IN ('INSERT', 'UPDATE')
  LOOP
    EXECUTE format('DROP POLICY IF EXISTS %I ON public.%I', r.policyname, r.tablename);
  END LOOP;
END $$;

-- Also drop mentorship_sessions INSERT/UPDATE (handle separately)
DO $$
DECLARE
  r record;
BEGIN
  FOR r IN
    SELECT tablename, policyname
    FROM pg_policies
    WHERE schemaname = 'public'
    AND tablename = 'mentorship_sessions'
    AND cmd IN ('INSERT', 'UPDATE')
  LOOP
    EXECUTE format('DROP POLICY IF EXISTS %I ON public.%I', r.policyname, r.tablename);
  END LOOP;
END $$;

-- ============================================================
-- Recreate consolidated INSERT + UPDATE policies
-- ============================================================

-- GROUPS
CREATE POLICY groups_tenant_insert ON public.groups
  FOR INSERT TO authenticated
  WITH CHECK (tenant_id = public.current_tenant_id()
    AND COALESCE(NOT public.is_user_blocked(auth.uid()), true)
    AND COALESCE(NOT public.app_profile_is_rejected(), true));

CREATE POLICY groups_tenant_update ON public.groups
  FOR UPDATE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id()
    AND COALESCE(NOT public.is_user_blocked(auth.uid()), true)
    AND COALESCE(NOT public.app_profile_is_rejected(), true));

-- EVENTS
CREATE POLICY events_tenant_insert ON public.events
  FOR INSERT TO authenticated
  WITH CHECK (tenant_id = public.current_tenant_id()
    AND COALESCE(NOT public.is_user_blocked(auth.uid()), true)
    AND COALESCE(NOT public.app_profile_is_rejected(), true));

CREATE POLICY events_tenant_update ON public.events
  FOR UPDATE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id()
    AND COALESCE(NOT public.is_user_blocked(auth.uid()), true)
    AND COALESCE(NOT public.app_profile_is_rejected(), true));

-- JOBS
CREATE POLICY jobs_tenant_insert ON public.jobs
  FOR INSERT TO authenticated
  WITH CHECK (tenant_id = public.current_tenant_id()
    AND COALESCE(NOT public.is_user_blocked(auth.uid()), true)
    AND COALESCE(NOT public.app_profile_is_rejected(), true));

CREATE POLICY jobs_tenant_update ON public.jobs
  FOR UPDATE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id()
    AND COALESCE(NOT public.is_user_blocked(auth.uid()), true)
    AND COALESCE(NOT public.app_profile_is_rejected(), true));

-- COMPANIES
CREATE POLICY companies_tenant_insert ON public.companies
  FOR INSERT TO authenticated
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY companies_tenant_update ON public.companies
  FOR UPDATE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());

-- JOB_APPLICATIONS
CREATE POLICY job_applications_tenant_insert ON public.job_applications
  FOR INSERT TO authenticated
  WITH CHECK (tenant_id = public.current_tenant_id()
    AND COALESCE(NOT public.is_user_blocked(auth.uid()), true)
    AND COALESCE(NOT public.app_profile_is_rejected(), true));

CREATE POLICY job_applications_tenant_update ON public.job_applications
  FOR UPDATE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id()
    AND COALESCE(NOT public.is_user_blocked(auth.uid()), true)
    AND COALESCE(NOT public.app_profile_is_rejected(), true));

-- MENTORSHIPS
CREATE POLICY mentorships_tenant_insert ON public.mentorships
  FOR INSERT TO authenticated
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY mentorships_tenant_update ON public.mentorships
  FOR UPDATE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());

-- MENTORSHIP_RELATIONSHIPS
CREATE POLICY mentorship_relationships_tenant_insert ON public.mentorship_relationships
  FOR INSERT TO authenticated
  WITH CHECK (tenant_id = public.current_tenant_id()
    AND COALESCE(NOT public.app_profile_is_rejected(), true));

CREATE POLICY mentorship_relationships_tenant_update ON public.mentorship_relationships
  FOR UPDATE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id()
    AND COALESCE(NOT public.app_profile_is_rejected(), true));

-- MENTORSHIP_SESSIONS (deprecated - prevent all inserts)
CREATE POLICY prevent_inserts_on_deprecated_sessions ON public.mentorship_sessions
  FOR INSERT TO authenticated
  WITH CHECK (false);

CREATE POLICY mentorship_sessions_tenant_update ON public.mentorship_sessions
  FOR UPDATE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());

-- PLACEMENT_DRIVES
CREATE POLICY placement_drives_tenant_insert ON public.placement_drives
  FOR INSERT TO authenticated
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY placement_drives_tenant_update ON public.placement_drives
  FOR UPDATE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());
