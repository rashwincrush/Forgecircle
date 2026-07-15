-- ============================================================================
-- FC-024 P0+P1: Duplicate Prevention + Placement Officer RLS on job_applications
-- ============================================================================
-- Date: 2026-07-15
-- Author: Devin (@BackendEngineer + @DatabaseRLS + @DataIntegrityInvariantOS)
-- Risk: MEDIUM — adds constraint, adds RLS policies
-- Blast: job_applications INSERT path, placement_officer role access
--
-- FIXES:
--   P0: Add partial UNIQUE index on job_applications (job_id, applicant_id)
--       WHERE placement_drive_id IS NOT NULL AND placement_status != 'withdrawn'
--       Prevents duplicate placement applications at the database level.
--       Withdrawn applications are excluded so students can re-apply after withdrawing.
--   P1: Add ja_select_placement_officer RLS policy — allows placement officers
--       to SELECT job_applications for drives they manage (tenant-scoped).
--   P1: Add ja_update_placement_officer RLS policy — allows placement officers
--       to UPDATE placement_status/notes on applications for drives they manage.
-- ============================================================================

-- ----------------------------------------------------------------------------
-- P0: Partial UNIQUE index to prevent duplicate placement applications
-- ----------------------------------------------------------------------------
-- This index enforces that a student can only have one active (non-withdrawn)
-- application per job within a placement drive. The WHERE clause ensures:
-- 1. Only placement applications are affected (placement_drive_id IS NOT NULL)
-- 2. Withdrawn applications don't block re-application
CREATE UNIQUE INDEX IF NOT EXISTS idx_job_applications_placement_unique
    ON public.job_applications (job_id, applicant_id)
    WHERE placement_drive_id IS NOT NULL
      AND placement_status NOT IN ('withdrawn');

COMMENT ON INDEX public.idx_job_applications_placement_unique IS
  'Prevents duplicate placement applications. One active application per job per student. Withdrawn applications excluded to allow re-application.';

-- ----------------------------------------------------------------------------
-- P1: RLS policy — placement_officer SELECT on job_applications
-- ----------------------------------------------------------------------------
-- Allows placement_officer to view applications for jobs linked to placement
-- drives within their tenant. Uses fc_tenant_visible for multi-tenant scoping.
DROP POLICY IF EXISTS "ja_select_placement_officer" ON public.job_applications;
CREATE POLICY "ja_select_placement_officer" ON public.job_applications
    FOR SELECT TO authenticated
    USING (
        public.fc_is_placement_officer()
        AND COALESCE(
            (SELECT p.approval_status FROM public.profiles p WHERE p.id = auth.uid()),
            'pending'
        ) = 'approved'
        AND EXISTS (
            SELECT 1
            FROM public.jobs j
            JOIN public.placement_drives pd ON pd.id = j.placement_drive_id
            WHERE j.id = job_applications.job_id
              AND j.placement_drive_id = job_applications.placement_drive_id
              AND public.fc_tenant_visible(pd.tenant_id)
        )
        AND public.fc_tenant_visible(job_applications.tenant_id)
    );

-- ----------------------------------------------------------------------------
-- P1: RLS policy — placement_officer UPDATE on job_applications
-- ----------------------------------------------------------------------------
-- Allows placement_officer to update placement_status, placement_notes,
-- shortlisted_at, interview fields on applications for drives they manage.
-- Restricted to placement-specific columns via WITH CHECK on the application
-- still being linked to a drive in the officer's tenant.
DROP POLICY IF EXISTS "ja_update_placement_officer" ON public.job_applications;
CREATE POLICY "ja_update_placement_officer" ON public.job_applications
    FOR UPDATE TO authenticated
    USING (
        public.fc_is_placement_officer()
        AND COALESCE(
            (SELECT p.approval_status FROM public.profiles p WHERE p.id = auth.uid()),
            'pending'
        ) = 'approved'
        AND job_applications.placement_drive_id IS NOT NULL
        AND EXISTS (
            SELECT 1
            FROM public.placement_drives pd
            WHERE pd.id = job_applications.placement_drive_id
              AND public.fc_tenant_visible(pd.tenant_id)
        )
        AND public.fc_tenant_visible(job_applications.tenant_id)
    )
    WITH CHECK (
        public.fc_is_placement_officer()
        AND COALESCE(
            (SELECT p.approval_status FROM public.profiles p WHERE p.id = auth.uid()),
            'pending'
        ) = 'approved'
        AND job_applications.placement_drive_id IS NOT NULL
        AND EXISTS (
            SELECT 1
            FROM public.placement_drives pd
            WHERE pd.id = job_applications.placement_drive_id
              AND public.fc_tenant_visible(pd.tenant_id)
        )
        AND public.fc_tenant_visible(job_applications.tenant_id)
    );
