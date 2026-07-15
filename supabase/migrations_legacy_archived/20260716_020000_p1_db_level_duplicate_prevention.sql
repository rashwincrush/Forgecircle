-- ============================================================================
-- P1 SECURITY: DB-level duplicate prevention. Ashwin must push via Supabase MCP
-- apply_migration, then archive to migrations_legacy_archived/.
-- ============================================================================
-- Date:    2026-07-16
-- Personas: @DatabaseRLS + @SecurityAudit
-- Fixes:   P1-2 — Alumni referral duplicate prevention (app-only TOCTOU race)
--          P1-4 — Placement drive application duplicate prevention (RPC-only TOCTOU race)
-- Risk:    LOW — additive unique indexes only; no data changes, no source edits
-- Blast:   alumni_referrals INSERT path, job_applications INSERT path
--
-- CONTEXT:
--   P1-2: createAlumniReferral() in jobs.js checks for existing referrals on
--         (job_id, shared_by_profile_id, applicant_id) before inserting. Two
--         concurrent requests can both pass the check and create duplicate rows.
--         No DB-level UNIQUE constraint exists on alumni_referrals.
--
--   P1-4: apply_to_placement_drive_secure() RPC checks for duplicate applications
--         on (placement_drive_id, applicant_id) before inserting. Two concurrent
--         requests can both pass the check and create duplicate rows.
--         No DB-level UNIQUE constraint exists for drive-scoped applications.
--         (Existing UNIQUE on (job_id, applicant_id) does not cover drive-level
--         uniqueness when a drive has multiple jobs.)
--
-- SOLUTION:
--   Add partial UNIQUE indexes that enforce uniqueness at the DB level, making
--   concurrent duplicate inserts fail atomically regardless of app/RPC timing.
-- ============================================================================

-- ----------------------------------------------------------------------------
-- P1-2: Alumni referrals — one referral per (job, referrer, applicant)
-- ----------------------------------------------------------------------------
-- Columns: job_id (uuid NOT NULL), shared_by_profile_id (uuid NOT NULL),
--          applicant_id (uuid NULLABLE)
-- Partial index excludes rows where applicant_id is NULL (email-only referrals
-- that haven't been matched to a profile yet).
CREATE UNIQUE INDEX IF NOT EXISTS uq_alumni_referrals_job_referrer_applicant
  ON public.alumni_referrals (job_id, shared_by_profile_id, applicant_id)
  WHERE applicant_id IS NOT NULL;

-- ----------------------------------------------------------------------------
-- P1-4: Placement drive applications — one active application per (drive, applicant)
-- ----------------------------------------------------------------------------
-- Table:  job_applications
-- Columns: placement_drive_id (uuid NULLABLE), applicant_id (uuid)
--          placement_status (text — includes 'withdrawn')
-- Partial index:
--   1. Excludes rows where placement_drive_id IS NULL (regular job applications
--      that are not tied to a placement drive — already covered by the existing
--      UNIQUE constraint on (job_id, applicant_id)).
--   2. Excludes withdrawn applications so a student can re-apply after withdrawing.
CREATE UNIQUE INDEX IF NOT EXISTS uq_job_applications_drive_applicant_active
  ON public.job_applications (placement_drive_id, applicant_id)
  WHERE placement_drive_id IS NOT NULL
    AND placement_status <> 'withdrawn';

-- ============================================================================
-- ROLLBACK (run manually if needed):
--
-- DROP INDEX IF EXISTS public.uq_alumni_referrals_job_referrer_applicant;
-- DROP INDEX IF EXISTS public.uq_job_applications_drive_applicant_active;
-- ============================================================================
