-- ============================================================================
-- Migration: FC-P1 NOT NULL Constraints on Critical Fields
-- Date: 2026-07-13 11:00:00
-- Purpose: Add NOT NULL constraints to critical fields that are currently
--          nullable but should be required for job cards and directory sorting.
--
-- Targets:
--   1. jobs.company_name      -> SET NOT NULL (backfill 'Unknown')
--   2. jobs.location          -> SET NOT NULL (backfill 'Unknown')
--   3. profiles.graduation_year -> CHECK constraint (alumni/student only)
--   4. profiles.degree_program  -> CHECK constraint (alumni/student only)
--
-- Strategy:
--   - For unconditional NOT NULL: backfill NULLs with a default, then
--     ALTER COLUMN ... SET NOT NULL.
--   - For conditional (role-scoped) requirements: backfill NULLs only for
--     alumni/student rows, then add a CHECK constraint that enforces
--     NOT NULL for those roles while leaving other roles nullable.
--
-- Verified column names against baseline schema
-- (20241207_000000_baseline_schema.sql):
--   jobs.company_name        text      (line 11021)
--   jobs.location            text      (line 11022)
--   profiles.graduation_year integer   (line 2622)
--   profiles.degree_program  text      (line 2661)
--   profiles.role            app_role_enum NOT NULL DEFAULT 'alumni' (line 2657)
--
-- Notes:
--   - jobs.company_name has CHECK (char_length <= 23); 'Unknown' (7 chars) is safe.
--   - profiles.graduation_year is integer; sentinel 1900 used for unknown.
--   - All statements are idempotent-safe via DO blocks / IF EXISTS guards.
-- ============================================================================

BEGIN;

-- ----------------------------------------------------------------------------
-- 1. jobs.company_name  ->  NOT NULL
-- ----------------------------------------------------------------------------

-- 1a. Backfill any NULL company_name values with 'Unknown'.
UPDATE public.jobs
   SET company_name = 'Unknown'
 WHERE company_name IS NULL;

-- 1b. Verify no NULLs remain before applying the constraint.
DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM public.jobs WHERE company_name IS NULL) THEN
    RAISE EXCEPTION 'Cannot set jobs.company_name NOT NULL: NULL values still present';
  END IF;
END $$;

-- 1c. Apply the NOT NULL constraint.
ALTER TABLE public.jobs
  ALTER COLUMN company_name SET NOT NULL;


-- ----------------------------------------------------------------------------
-- 2. jobs.location  ->  NOT NULL
-- ----------------------------------------------------------------------------

-- 2a. Backfill any NULL location values with 'Unknown'.
UPDATE public.jobs
   SET location = 'Unknown'
 WHERE location IS NULL;

-- 2b. Verify no NULLs remain before applying the constraint.
DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM public.jobs WHERE location IS NULL) THEN
    RAISE EXCEPTION 'Cannot set jobs.location NOT NULL: NULL values still present';
  END IF;
END $$;

-- 2c. Apply the NOT NULL constraint.
ALTER TABLE public.jobs
  ALTER COLUMN location SET NOT NULL;


-- ----------------------------------------------------------------------------
-- 3. profiles.graduation_year  ->  CHECK (alumni/student must be NOT NULL)
-- ----------------------------------------------------------------------------

-- 3a. Backfill NULL graduation_year for alumni/student rows only.
--     Sentinel value 1900 marks "unknown" and sorts to the bottom of
--     descending directory sorts without breaking the integer column.
UPDATE public.profiles
   SET graduation_year = 1900
 WHERE graduation_year IS NULL
   AND role IN ('alumni', 'student');

-- 3b. Verify no alumni/student rows have NULL graduation_year.
DO $$
BEGIN
  IF EXISTS (
    SELECT 1
      FROM public.profiles
     WHERE role IN ('alumni', 'student')
       AND graduation_year IS NULL
  ) THEN
    RAISE EXCEPTION
      'Cannot add chk_alumni_graduation_year: alumni/student rows with NULL graduation_year still present';
  END IF;
END $$;

-- 3c. Add the conditional CHECK constraint (drop first if exists for idempotency).
ALTER TABLE public.profiles DROP CONSTRAINT IF EXISTS chk_alumni_graduation_year;

ALTER TABLE public.profiles
  ADD CONSTRAINT chk_alumni_graduation_year
  CHECK (role NOT IN ('alumni', 'student') OR graduation_year IS NOT NULL);


-- ----------------------------------------------------------------------------
-- 4. profiles.degree_program  ->  CHECK (alumni/student must be NOT NULL)
-- ----------------------------------------------------------------------------

-- 4a. Backfill NULL degree_program for alumni/student rows only.
UPDATE public.profiles
   SET degree_program = 'Unknown'
 WHERE degree_program IS NULL
   AND role IN ('alumni', 'student');

-- 4b. Verify no alumni/student rows have NULL degree_program.
DO $$
BEGIN
  IF EXISTS (
    SELECT 1
      FROM public.profiles
     WHERE role IN ('alumni', 'student')
       AND degree_program IS NULL
  ) THEN
    RAISE EXCEPTION
      'Cannot add chk_alumni_degree_program: alumni/student rows with NULL degree_program still present';
  END IF;
END $$;

-- 4c. Add the conditional CHECK constraint (drop first if exists for idempotency).
ALTER TABLE public.profiles DROP CONSTRAINT IF EXISTS chk_alumni_degree_program;

ALTER TABLE public.profiles
  ADD CONSTRAINT chk_alumni_degree_program
  CHECK (role NOT IN ('alumni', 'student') OR degree_program IS NOT NULL);


COMMIT;

-- ============================================================================
-- End of migration
-- ============================================================================
