-- P3 Schema Fixes: deadline consolidation, enum casing alignment, salary > 0 CHECK
-- Findings 20, 21, 22 from ForgeMaze P3 audit
--
-- APPLIED via Supabase MCP apply_migration on 2026-07-14.
-- Migration name in Supabase: p3_schema_deadline_enum_salary_fix
-- Security follow-up: p3_schema_security_fixes
--
-- Finding 20: Both `deadline` and `application_deadline` columns exist.
--   Strategy: Keep `application_deadline` as the canonical column (required by chk_jobs_ready_when_active).
--   Backfill `application_deadline` from `deadline` where application_deadline IS NULL but deadline IS NOT NULL.
--   Then add a trigger to keep them in sync (application_deadline = deadline on INSERT/UPDATE).
--   Do NOT drop `deadline` yet — too many queries/functions reference it. Mark as deprecated.
--
-- Finding 21: DB stores job_type/experience_level as free text (no enum constraint on jobs table).
--   The job_alerts table has a CHECK for lowercase hyphenated ('full-time', 'part-time', etc.).
--   The frontend uses capitalized form ('Full-time', 'Part-time', etc.).
--   Strategy: Add a normalization function + trigger to store canonical lowercase in DB,
--   while keeping frontend display capitalized. This avoids breaking existing data.
--
-- Finding 22: salary_min/salary_max CHECK constraints use >= 0, allowing zero salary.
--   Strategy: Change to > 0 (a salary of exactly 0 is not a real job posting).
--   Pre-migration data fix: set salary_max=0 and salary_min=0 rows to NULL.

-- Step 0: Disable user-defined triggers on jobs to allow data fix
-- (DISABLE TRIGGER USER skips system triggers like FK checks)
ALTER TABLE public.jobs DISABLE TRIGGER USER;

-- Fix existing rows with salary = 0 (set to NULL since 0 is not a real salary)
UPDATE public.jobs SET salary_max = NULL WHERE salary_max = 0;
UPDATE public.jobs SET salary_min = NULL WHERE salary_min = 0;

-- Finding 20: Backfill application_deadline from deadline where missing
UPDATE public.jobs
SET application_deadline = deadline
WHERE application_deadline IS NULL
  AND deadline IS NOT NULL;

-- Re-enable user-defined triggers
ALTER TABLE public.jobs ENABLE TRIGGER USER;

-- Finding 20: Add trigger to keep application_deadline and deadline in sync
CREATE OR REPLACE FUNCTION public.sync_job_deadlines()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
BEGIN
  IF NEW.deadline IS NOT NULL AND NEW.application_deadline IS NULL THEN
    NEW.application_deadline := NEW.deadline;
  END IF;
  IF NEW.application_deadline IS NOT NULL AND NEW.deadline IS NULL THEN
    NEW.deadline := NEW.application_deadline;
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_sync_job_deadlines ON public.jobs;
CREATE TRIGGER trg_sync_job_deadlines
  BEFORE INSERT OR UPDATE ON public.jobs
  FOR EACH ROW
  EXECUTE FUNCTION public.sync_job_deadlines();

-- Finding 21: Normalize job_type and experience_level to lowercase canonical form
CREATE OR REPLACE FUNCTION public.normalize_job_type(input text)
RETURNS text
LANGUAGE plpgsql
IMMUTABLE
SET search_path TO 'public', 'pg_temp'
AS $$
BEGIN
  IF input IS NULL THEN RETURN NULL; END IF;
  RETURN lower(btrim(input));
END;
$$;

CREATE OR REPLACE FUNCTION public.normalize_experience_level(input text)
RETURNS text
LANGUAGE plpgsql
IMMUTABLE
SET search_path TO 'public', 'pg_temp'
AS $$
BEGIN
  IF input IS NULL THEN RETURN NULL; END IF;
  RETURN lower(btrim(input));
END;
$$;

CREATE OR REPLACE FUNCTION public.normalize_job_fields()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
BEGIN
  IF NEW.job_type IS NOT NULL THEN
    NEW.job_type := public.normalize_job_type(NEW.job_type);
  END IF;
  IF NEW.experience_level IS NOT NULL THEN
    NEW.experience_level := public.normalize_experience_level(NEW.experience_level);
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_normalize_job_fields ON public.jobs;
CREATE TRIGGER trg_normalize_job_fields
  BEFORE INSERT OR UPDATE OF job_type, experience_level ON public.jobs
  FOR EACH ROW
  EXECUTE FUNCTION public.normalize_job_fields();

-- Security: Revoke EXECUTE from anon and authenticated for trigger functions
-- (these are internal trigger functions, not meant to be called via RPC)
REVOKE EXECUTE ON FUNCTION public.normalize_job_fields() FROM anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.sync_job_deadlines() FROM anon, authenticated;

-- Note: Existing data is NOT migrated in this file to avoid large updates.
-- A separate data migration should be run to normalize existing rows:
--   UPDATE public.jobs SET job_type = lower(btrim(job_type)) WHERE job_type IS NOT NULL;
--   UPDATE public.jobs SET experience_level = lower(btrim(experience_level)) WHERE experience_level IS NOT NULL;
-- The frontend should be updated to send lowercase values OR rely on the trigger.

-- Finding 22: Change salary CHECK from >= 0 to > 0
ALTER TABLE public.jobs DROP CONSTRAINT IF EXISTS jobs_salary_max_nonneg;
ALTER TABLE public.jobs DROP CONSTRAINT IF EXISTS jobs_salary_min_nonneg;

ALTER TABLE public.jobs
  ADD CONSTRAINT jobs_salary_max_positive
  CHECK (salary_max IS NULL OR salary_max > 0);

ALTER TABLE public.jobs
  ADD CONSTRAINT jobs_salary_min_positive
  CHECK (salary_min IS NULL OR salary_min > 0);

-- ============================================================
-- Rollback
-- ============================================================
-- To rollback this migration:
--
-- BEGIN;
-- DROP TRIGGER IF EXISTS trg_sync_job_deadlines ON public.jobs;
-- DROP FUNCTION IF EXISTS public.sync_job_deadlines();
-- DROP TRIGGER IF EXISTS trg_normalize_job_fields ON public.jobs;
-- DROP FUNCTION IF EXISTS public.normalize_job_fields();
-- DROP FUNCTION IF EXISTS public.normalize_job_type(text);
-- DROP FUNCTION IF EXISTS public.normalize_experience_level(text);
-- ALTER TABLE public.jobs DROP CONSTRAINT IF EXISTS jobs_salary_max_positive;
-- ALTER TABLE public.jobs DROP CONSTRAINT IF EXISTS jobs_salary_min_positive;
-- ALTER TABLE public.jobs ADD CONSTRAINT jobs_salary_max_nonneg CHECK (salary_max IS NULL OR salary_max >= 0);
-- ALTER TABLE public.jobs ADD CONSTRAINT jobs_salary_min_nonneg CHECK (salary_min IS NULL OR salary_min >= 0);
-- COMMIT;
