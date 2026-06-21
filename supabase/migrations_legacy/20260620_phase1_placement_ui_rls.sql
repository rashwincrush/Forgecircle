-- FADOS V4 Phase 1 — Placement Lite UI RLS hardening
-- Adds admin-only policies needed for Company CRM and Placement Drive job linking.

-- ---------------------------------------------------------------------------
-- 1. Admin SELECT on companies for CRM view
-- ---------------------------------------------------------------------------
CREATE POLICY companies_admin_crm_select
  ON public.companies
  FOR SELECT
  TO authenticated
  USING (
    (SELECT p.role FROM public.profiles p WHERE p.id = auth.uid()::uuid) = ANY (ARRAY['admin'::public.app_role_enum, 'super_admin'::public.app_role_enum])
  );

-- ---------------------------------------------------------------------------
-- 2. Admin UPDATE on companies for CRM fields
-- ---------------------------------------------------------------------------
CREATE POLICY companies_admin_crm_update
  ON public.companies
  FOR UPDATE
  TO authenticated
  USING (
    (SELECT p.role FROM public.profiles p WHERE p.id = auth.uid()::uuid) = ANY (ARRAY['admin'::public.app_role_enum, 'super_admin'::public.app_role_enum])
  )
  WITH CHECK (
    (SELECT p.role FROM public.profiles p WHERE p.id = auth.uid()::uuid) = ANY (ARRAY['admin'::public.app_role_enum, 'super_admin'::public.app_role_enum])
  );

-- ---------------------------------------------------------------------------
-- 3. Admin UPDATE on jobs.placement_drive_id for linking jobs to drives
-- ---------------------------------------------------------------------------
CREATE POLICY jobs_admin_placement_drive_update
  ON public.jobs
  FOR UPDATE
  TO authenticated
  USING (
    (SELECT p.role FROM public.profiles p WHERE p.id = auth.uid()::uuid) = ANY (ARRAY['admin'::public.app_role_enum, 'super_admin'::public.app_role_enum])
  )
  WITH CHECK (
    (SELECT p.role FROM public.profiles p WHERE p.id = auth.uid()::uuid) = ANY (ARRAY['admin'::public.app_role_enum, 'super_admin'::public.app_role_enum])
  );
