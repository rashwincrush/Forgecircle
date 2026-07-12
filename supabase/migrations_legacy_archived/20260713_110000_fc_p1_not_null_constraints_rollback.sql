-- ============================================================================
-- Rollback: FC-P1 NOT NULL Constraints on Critical Fields
-- Reverses: 20260713_110000_fc_p1_not_null_constraints.sql
-- Date: 2026-07-13 11:00:00
--
-- This rollback:
--   1. Drops the CHECK constraints on profiles (graduation_year, degree_program)
--   2. Removes the NOT NULL constraints on jobs.company_name and jobs.location
--
-- NOTE: Backfilled sentinel values ('Unknown', 1900) are NOT reverted to NULL
--       because we cannot distinguish them from legitimately-set values.
--       If you need to restore NULLs for specific rows, do so manually.
-- ============================================================================

BEGIN;

-- ----------------------------------------------------------------------------
-- 1. Drop CHECK constraint on profiles.graduation_year
-- ----------------------------------------------------------------------------
ALTER TABLE public.profiles
  DROP CONSTRAINT IF EXISTS chk_alumni_graduation_year;


-- ----------------------------------------------------------------------------
-- 2. Drop CHECK constraint on profiles.degree_program
-- ----------------------------------------------------------------------------
ALTER TABLE public.profiles
  DROP CONSTRAINT IF EXISTS chk_alumni_degree_program;


-- ----------------------------------------------------------------------------
-- 3. Remove NOT NULL on jobs.company_name
-- ----------------------------------------------------------------------------
ALTER TABLE public.jobs
  ALTER COLUMN company_name DROP NOT NULL;


-- ----------------------------------------------------------------------------
-- 4. Remove NOT NULL on jobs.location
-- ----------------------------------------------------------------------------
ALTER TABLE public.jobs
  ALTER COLUMN location DROP NOT NULL;


COMMIT;

-- ============================================================================
-- End of rollback
-- ============================================================================
