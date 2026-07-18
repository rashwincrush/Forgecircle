-- Wave 2D: Config/catalog tenant roots (4 tables)
-- departments, job_portal_config, mentorship_programs, programs

-- ============================================================
-- departments
-- ============================================================
DO $$
DECLARE r record;
BEGIN
  FOR r IN SELECT policyname FROM pg_policies WHERE schemaname='public' AND tablename='departments' LOOP
    EXECUTE format('DROP POLICY IF EXISTS %I ON public.departments', r.policyname);
  END LOOP;
END $$;

CREATE POLICY departments_tenant_select ON public.departments
  FOR SELECT TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

CREATE POLICY departments_tenant_insert ON public.departments
  FOR INSERT TO authenticated
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY departments_tenant_update ON public.departments
  FOR UPDATE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY departments_tenant_delete ON public.departments
  FOR DELETE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- ============================================================
-- job_portal_config
-- ============================================================
DO $$
DECLARE r record;
BEGIN
  FOR r IN SELECT policyname FROM pg_policies WHERE schemaname='public' AND tablename='job_portal_config' LOOP
    EXECUTE format('DROP POLICY IF EXISTS %I ON public.job_portal_config', r.policyname);
  END LOOP;
END $$;

CREATE POLICY job_portal_config_tenant_select ON public.job_portal_config
  FOR SELECT TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

CREATE POLICY job_portal_config_tenant_insert ON public.job_portal_config
  FOR INSERT TO authenticated
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY job_portal_config_tenant_update ON public.job_portal_config
  FOR UPDATE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY job_portal_config_tenant_delete ON public.job_portal_config
  FOR DELETE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- ============================================================
-- mentorship_programs
-- ============================================================
DO $$
DECLARE r record;
BEGIN
  FOR r IN SELECT policyname FROM pg_policies WHERE schemaname='public' AND tablename='mentorship_programs' LOOP
    EXECUTE format('DROP POLICY IF EXISTS %I ON public.mentorship_programs', r.policyname);
  END LOOP;
END $$;

CREATE POLICY mentorship_programs_tenant_select ON public.mentorship_programs
  FOR SELECT TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

CREATE POLICY mentorship_programs_tenant_insert ON public.mentorship_programs
  FOR INSERT TO authenticated
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY mentorship_programs_tenant_update ON public.mentorship_programs
  FOR UPDATE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY mentorship_programs_tenant_delete ON public.mentorship_programs
  FOR DELETE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- ============================================================
-- programs
-- ============================================================
DO $$
DECLARE r record;
BEGIN
  FOR r IN SELECT policyname FROM pg_policies WHERE schemaname='public' AND tablename='programs' LOOP
    EXECUTE format('DROP POLICY IF EXISTS %I ON public.programs', r.policyname);
  END LOOP;
END $$;

CREATE POLICY programs_tenant_select ON public.programs
  FOR SELECT TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

CREATE POLICY programs_tenant_insert ON public.programs
  FOR INSERT TO authenticated
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY programs_tenant_update ON public.programs
  FOR UPDATE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY programs_tenant_delete ON public.programs
  FOR DELETE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());
