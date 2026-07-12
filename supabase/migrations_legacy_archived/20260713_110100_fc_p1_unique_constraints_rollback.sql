-- ============================================================================
-- Rollback: fc_p1_unique_constraints
-- Date: 2026-07-13
-- Purpose: Remove the unique indexes added by
--          20260713_110100_fc_p1_unique_constraints.sql
--
-- This rollback drops all five indexes created by the forward migration.
-- It is safe to run multiple times (uses IF EXISTS).
-- ============================================================================

BEGIN;

-- 1. jobs.external_url unique index
DROP INDEX IF EXISTS public.idx_jobs_external_url_unique;

-- 2. group_invitations unique indexes (invitee_id + email variants)
DROP INDEX IF EXISTS public.idx_group_invitations_unique;
DROP INDEX IF EXISTS public.idx_group_invitations_email_unique;

-- 3. profiles.email unique index
DROP INDEX IF EXISTS public.idx_profiles_email_unique;

-- 4. job_applications unique index
DROP INDEX IF EXISTS public.idx_job_applications_unique;

COMMIT;

-- ============================================================================
-- End of rollback
-- ============================================================================
