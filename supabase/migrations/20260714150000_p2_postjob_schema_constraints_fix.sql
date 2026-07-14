-- ============================================================================
-- Migration: p2_postjob_schema_constraints_fix
-- Date: 2026-07-14
-- Findings: #65, #68, #69, #70, #72, #73, #98, #61
-- Applied via: Supabase MCP apply_migration (5 sub-migrations)
-- Verification: PASSED (all constraints added, 0 existing violations)
-- ============================================================================

-- Sub-migration 1: Normalize job_type casing
ALTER TABLE public.jobs DISABLE TRIGGER trg_guard_job_approval_fields;
UPDATE public.jobs SET job_type = 'Full-time' WHERE job_type = 'full-time';
ALTER TABLE public.jobs ENABLE TRIGGER trg_guard_job_approval_fields;

-- Sub-migration 2: Normalize experience_level casing
ALTER TABLE public.jobs DISABLE TRIGGER trg_guard_job_approval_fields;
UPDATE public.jobs SET experience_level = 'Entry' WHERE experience_level = 'entry';
ALTER TABLE public.jobs ENABLE TRIGGER trg_guard_job_approval_fields;

-- Sub-migration 3: Fix normalize functions to return proper case
CREATE OR REPLACE FUNCTION public.normalize_job_type(input text)
RETURNS text
LANGUAGE plpgsql
IMMUTABLE
SET search_path TO 'public', 'pg_temp'
AS $$
BEGIN
  IF input IS NULL THEN RETURN NULL; END IF;
  IF lower(btrim(input)) = 'full-time' THEN RETURN 'Full-time';
  ELSIF lower(btrim(input)) = 'part-time' THEN RETURN 'Part-time';
  ELSIF lower(btrim(input)) = 'contract' THEN RETURN 'Contract';
  ELSIF lower(btrim(input)) = 'internship' THEN RETURN 'Internship';
  ELSIF lower(btrim(input)) = 'temporary' THEN RETURN 'Temporary';
  END IF;
  RETURN btrim(input);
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
  IF lower(btrim(input)) = 'entry' THEN RETURN 'Entry';
  ELSIF lower(btrim(input)) = 'mid' THEN RETURN 'Mid';
  ELSIF lower(btrim(input)) = 'senior' THEN RETURN 'Senior';
  ELSIF lower(btrim(input)) = 'director+' THEN RETURN 'Director+';
  END IF;
  RETURN btrim(input);
END;
$$;

-- Sub-migration 4: Schema constraints
-- #65: Make company_name nullable for Quick Link posts
ALTER TABLE public.jobs ALTER COLUMN company_name DROP NOT NULL;

-- #69: job_type enum CHECK
ALTER TABLE public.jobs
  ADD CONSTRAINT jobs_job_type_enum
  CHECK (job_type IS NULL OR job_type = ANY (ARRAY['Full-time', 'Part-time', 'Contract', 'Internship', 'Temporary']));

-- #70: experience_level enum CHECK
ALTER TABLE public.jobs
  ADD CONSTRAINT jobs_experience_level_enum
  CHECK (experience_level IS NULL OR experience_level = ANY (ARRAY['Entry', 'Mid', 'Senior', 'Director+']));

-- #72: contact_phone format check
ALTER TABLE public.jobs
  ADD CONSTRAINT jobs_contact_phone_format
  CHECK (contact_phone IS NULL OR contact_phone = '' OR (char_length(contact_phone) BETWEEN 7 AND 20 AND contact_phone ~ '^[+]?[0-9 \-()]+$'));

-- #73: contact_email format check
ALTER TABLE public.jobs
  ADD CONSTRAINT jobs_contact_email_format
  CHECK (contact_email IS NULL OR contact_email = '' OR (contact_email ~* '^[A-Za-z0-9._%+\-]+@[A-Za-z0-9.\-]+\.[A-Za-z]{2,}$' AND char_length(contact_email) <= 254));

-- Sub-migration 5: Deadline validation trigger (#68, #98, #61)
CREATE OR REPLACE FUNCTION public.validate_job_deadlines()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
BEGIN
  -- #68: Deadline cannot be in the past (1 day grace)
  IF NEW.deadline IS NOT NULL AND NEW.deadline < now() - interval '1 day' THEN
    RAISE EXCEPTION 'Deadline cannot be more than 1 day in the past' USING ERRCODE = 'check_violation';
  END IF;
  IF NEW.application_deadline IS NOT NULL AND NEW.application_deadline < now() - interval '1 day' THEN
    RAISE EXCEPTION 'Application deadline cannot be more than 1 day in the past' USING ERRCODE = 'check_violation';
  END IF;

  -- #98: Deadline cannot be more than 5 years in the future
  IF NEW.deadline IS NOT NULL AND NEW.deadline > now() + interval '5 years' THEN
    RAISE EXCEPTION 'Deadline cannot be more than 5 years in the future' USING ERRCODE = 'check_violation';
  END IF;
  IF NEW.application_deadline IS NOT NULL AND NEW.application_deadline > now() + interval '5 years' THEN
    RAISE EXCEPTION 'Application deadline cannot be more than 5 years in the future' USING ERRCODE = 'check_violation';
  END IF;

  -- #61: Minimum posting period (INSERT only)
  IF TG_OP = 'INSERT' THEN
    IF NEW.deadline IS NOT NULL AND NEW.deadline < now() + interval '1 day' THEN
      RAISE EXCEPTION 'Deadline must be at least 1 day from now' USING ERRCODE = 'check_violation';
    END IF;
    IF NEW.application_deadline IS NOT NULL AND NEW.application_deadline < now() + interval '1 day' THEN
      RAISE EXCEPTION 'Application deadline must be at least 1 day from now' USING ERRCODE = 'check_violation';
    END IF;
  END IF;

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_validate_job_deadlines ON public.jobs;
CREATE TRIGGER trg_validate_job_deadlines
  BEFORE INSERT OR UPDATE OF deadline, application_deadline ON public.jobs
  FOR EACH ROW
  EXECUTE FUNCTION public.validate_job_deadlines();

REVOKE EXECUTE ON FUNCTION public.validate_job_deadlines() FROM anon, PUBLIC;
REVOKE EXECUTE ON FUNCTION public.normalize_job_fields() FROM anon, PUBLIC;
REVOKE EXECUTE ON FUNCTION public.sync_job_deadlines() FROM anon, PUBLIC;

-- Fix search_path on is_valid_drive_status_transition
CREATE OR REPLACE FUNCTION public.is_valid_drive_status_transition(p_old_status text, p_new_status text)
RETURNS boolean
LANGUAGE sql
IMMUTABLE
SET search_path TO 'public', 'pg_temp'
AS $$
  SELECT CASE
    WHEN p_old_status = p_new_status THEN true
    WHEN p_old_status = 'draft' AND p_new_status IN ('open', 'cancelled') THEN true
    WHEN p_old_status = 'open' AND p_new_status IN ('closed', 'cancelled') THEN true
    WHEN p_old_status = 'closed' AND p_new_status = 'cancelled' THEN true
    ELSE false
  END;
$$;
