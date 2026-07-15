-- ============================================================================
-- ROLLBACK: P1 DB-level duplicate prevention
-- Drops the unique indexes added in 20260716_020000_p1_db_level_duplicate_prevention.sql
-- ============================================================================
-- Date:    2026-07-16
-- Personas: @DatabaseRLS + @SecurityAudit
-- Risk:    LOW — drops additive indexes only; no data loss
-- ============================================================================

-- P1-2: Drop alumni referrals unique index
DROP INDEX IF EXISTS public.uq_alumni_referrals_job_referrer_applicant;

-- P1-4: Drop placement drive applications unique index
DROP INDEX IF EXISTS public.uq_job_applications_drive_applicant_active;
