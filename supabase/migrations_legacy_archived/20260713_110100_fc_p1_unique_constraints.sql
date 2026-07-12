-- ============================================================================
-- Migration: fc_p1_unique_constraints
-- Date: 2026-07-13
-- Purpose: Add unique constraints (partial unique indexes) to prevent duplicate
--          records across jobs, group_invitations, profiles, and job_applications.
--
-- Schema verification performed against baseline_schema.sql (20241207_000000):
--   - jobs.external_url              -> confirmed (line 11039, text, nullable)
--   - group_invitations.group_id     -> confirmed (line 42894, uuid, NOT NULL)
--   - group_invitations.invitee_id   -> confirmed (line 42896, uuid, nullable)
--   - group_invitations.status       -> confirmed (line 42898, text, NOT NULL)
--   - profiles.email                 -> confirmed (line 2617, text, NOT NULL)
--   - job_applications.job_id        -> confirmed (line 22745, uuid, nullable)
--   - job_applications.applicant_id  -> confirmed (line 22746, uuid, default auth.uid())
--
-- NOTE: The original request referenced group_invitations.user_id, but that
-- column does not exist. The correct column for the invitee is `invitee_id`.
-- This migration uses invitee_id to prevent duplicate pending invitations
-- for the same (group_id, invitee_id) pair.
-- ============================================================================

BEGIN;

-- ---------------------------------------------------------------------------
-- 1. jobs.external_url — partial unique index (only when external_url IS NOT NULL)
--    Prevents duplicate job postings from the same external URL.
-- ---------------------------------------------------------------------------
CREATE UNIQUE INDEX IF NOT EXISTS idx_jobs_external_url_unique
  ON public.jobs (external_url)
  WHERE external_url IS NOT NULL;

-- ---------------------------------------------------------------------------
-- 2. group_invitations — partial unique index on (group_id, invitee_id, status)
--    Prevents duplicate PENDING invitations for the same group + invitee.
--    Only applies when status = 'pending' so that accepted/rejected/expired
--    historical rows do not block re-inviting a user later.
--    NOTE: Uses invitee_id (not user_id) because user_id does not exist on
--    this table. invitee_id may be NULL when inviting by email only; those
--    rows are excluded from the index by PostgreSQL's partial-index NULL
--    handling only if invitee_id is NULL — to also guard email-based
--    invitations we add a companion partial index on (group_id, invitee_email).
-- ---------------------------------------------------------------------------
CREATE UNIQUE INDEX IF NOT EXISTS idx_group_invitations_unique
  ON public.group_invitations (group_id, invitee_id, status)
  WHERE status = 'pending' AND invitee_id IS NOT NULL;

CREATE UNIQUE INDEX IF NOT EXISTS idx_group_invitations_email_unique
  ON public.group_invitations (group_id, invitee_email, status)
  WHERE status = 'pending' AND invitee_email IS NOT NULL;

-- ---------------------------------------------------------------------------
-- 3. profiles.email — partial unique index (only when email IS NOT NULL)
--    Enforces email uniqueness at the DB level. email is NOT NULL per schema,
--    but the partial predicate is kept for safety against future schema changes.
-- ---------------------------------------------------------------------------
CREATE UNIQUE INDEX IF NOT EXISTS idx_profiles_email_unique
  ON public.profiles (email)
  WHERE email IS NOT NULL;

-- ---------------------------------------------------------------------------
-- 4. job_applications — unique index on (job_id, applicant_id)
--    Prevents a user from applying to the same job more than once.
-- ---------------------------------------------------------------------------
CREATE UNIQUE INDEX IF NOT EXISTS idx_job_applications_unique
  ON public.job_applications (job_id, applicant_id);

COMMIT;

-- ============================================================================
-- End of migration
-- ============================================================================
