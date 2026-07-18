-- ============================================================
-- PHASE 2A: Tenant-scoped RLS for Core Business Root Tables
-- Tables: groups, events, jobs, companies, job_applications,
--         mentorships, mentorship_relationships, mentorship_sessions,
--         placement_drives
-- Strategy: Drop old permissive policies, create tenant-scoped policies.
--           Keep block_* security policies (additive, don't conflict).
-- ============================================================

-- Helper: drop policy if exists
DO $$
DECLARE
  r record;
  tables_to_clean text[] := ARRAY['groups','events','jobs','companies','job_applications','mentorships','mentorship_relationships','mentorship_sessions','placement_drives'];
  policies_to_keep text[] := ARRAY['block_%'];
BEGIN
  FOR r IN
    SELECT tablename, policyname
    FROM pg_policies
    WHERE schemaname = 'public'
    AND tablename = ANY(tables_to_clean)
    AND policyname NOT LIKE 'block_%'
  LOOP
    EXECUTE format('DROP POLICY IF EXISTS %I ON public.%I', r.policyname, r.tablename);
  END LOOP;
END $$;

-- ============================================================
-- GROUPS
-- ============================================================
CREATE POLICY groups_tenant_select ON public.groups
  FOR SELECT TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

CREATE POLICY groups_tenant_insert ON public.groups
  FOR INSERT TO authenticated
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY groups_tenant_update ON public.groups
  FOR UPDATE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY groups_tenant_delete ON public.groups
  FOR DELETE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- ============================================================
-- EVENTS
-- ============================================================
CREATE POLICY events_tenant_select ON public.events
  FOR SELECT TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

CREATE POLICY events_tenant_insert ON public.events
  FOR INSERT TO authenticated
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY events_tenant_update ON public.events
  FOR UPDATE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY events_tenant_delete ON public.events
  FOR DELETE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- ============================================================
-- JOBS
-- ============================================================
CREATE POLICY jobs_tenant_select ON public.jobs
  FOR SELECT TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

CREATE POLICY jobs_tenant_insert ON public.jobs
  FOR INSERT TO authenticated
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY jobs_tenant_update ON public.jobs
  FOR UPDATE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY jobs_tenant_delete ON public.jobs
  FOR DELETE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- ============================================================
-- COMPANIES
-- ============================================================
CREATE POLICY companies_tenant_select ON public.companies
  FOR SELECT TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

CREATE POLICY companies_tenant_insert ON public.companies
  FOR INSERT TO authenticated
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY companies_tenant_update ON public.companies
  FOR UPDATE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY companies_tenant_delete ON public.companies
  FOR DELETE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- ============================================================
-- JOB_APPLICATIONS
-- ============================================================
CREATE POLICY job_applications_tenant_select ON public.job_applications
  FOR SELECT TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

CREATE POLICY job_applications_tenant_insert ON public.job_applications
  FOR INSERT TO authenticated
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY job_applications_tenant_update ON public.job_applications
  FOR UPDATE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY job_applications_tenant_delete ON public.job_applications
  FOR DELETE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- ============================================================
-- MENTORSHIPS
-- ============================================================
CREATE POLICY mentorships_tenant_select ON public.mentorships
  FOR SELECT TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

CREATE POLICY mentorships_tenant_insert ON public.mentorships
  FOR INSERT TO authenticated
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY mentorships_tenant_update ON public.mentorships
  FOR UPDATE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY mentorships_tenant_delete ON public.mentorships
  FOR DELETE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- ============================================================
-- MENTORSHIP_RELATIONSHIPS
-- ============================================================
CREATE POLICY mentorship_relationships_tenant_select ON public.mentorship_relationships
  FOR SELECT TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

CREATE POLICY mentorship_relationships_tenant_insert ON public.mentorship_relationships
  FOR INSERT TO authenticated
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY mentorship_relationships_tenant_update ON public.mentorship_relationships
  FOR UPDATE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY mentorship_relationships_tenant_delete ON public.mentorship_relationships
  FOR DELETE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- ============================================================
-- MENTORSHIP_SESSIONS (deprecated table - keep prevent_inserts policy)
-- Note: prevent_inserts_on_deprecated_sessions was dropped by the DO block.
-- Recreate it to maintain the deprecated-table invariant.
-- ============================================================
CREATE POLICY mentorship_sessions_tenant_select ON public.mentorship_sessions
  FOR SELECT TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

CREATE POLICY prevent_inserts_on_deprecated_sessions ON public.mentorship_sessions
  FOR INSERT TO authenticated
  WITH CHECK (false);

CREATE POLICY mentorship_sessions_tenant_update ON public.mentorship_sessions
  FOR UPDATE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY mentorship_sessions_tenant_delete ON public.mentorship_sessions
  FOR DELETE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- ============================================================
-- PLACEMENT_DRIVES
-- ============================================================
CREATE POLICY placement_drives_tenant_select ON public.placement_drives
  FOR SELECT TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

CREATE POLICY placement_drives_tenant_insert ON public.placement_drives
  FOR INSERT TO authenticated
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY placement_drives_tenant_update ON public.placement_drives
  FOR UPDATE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY placement_drives_tenant_delete ON public.placement_drives
  FOR DELETE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());
