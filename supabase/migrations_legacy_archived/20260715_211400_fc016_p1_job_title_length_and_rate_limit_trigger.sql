-- =============================================================================
-- FC-016 P1: Job title length constraint + server-side rate limit trigger
-- =============================================================================
-- PURPOSE:
--   Closes the gap where PostJob.js and EditJob.js bypass the
--   create_job_validated / update_job_validated RPCs with direct table writes.
--   The RPCs enforce title length (<=200) and rate limit (10 jobs/day) but
--   the direct insert/update paths bypass them.
--
--   This migration moves both checks to the DB layer so they are
--   unbypassable regardless of write path (RPC, direct insert, future API).
--
-- FINDINGS ADDRESSED:
--   FC-016-P1-1: PostJob.js bypasses create_job_validated RPC
--   FC-016-P1-2: Server-side rate limit bypassable via direct insert
--   FC-016-P2-2: Title length (200 chars) not enforced at DB level
--
-- PRE-FLIGHT VERIFIED:
--   - 0 existing rows violate title > 200 (confirmed via execute_sql)
--   - jobs_contact_email_format constraint already exists (not duplicated)
--   - check_job_posting_rate_limit() function exists (SECURITY DEFINER)
--   - No existing trigger named trg_job_rate_limit on jobs table
-- =============================================================================

-- 1. Title length constraint (<=200 chars after trim)
--    Closes FC-016-P2-2: title length was only enforced in the bypassed RPC
ALTER TABLE public.jobs
  ADD CONSTRAINT jobs_title_max_200
  CHECK (char_length(btrim(title)) <= 200);

-- 2. Rate limit enforcement function
--    Calls the existing check_job_posting_rate_limit() (SECURITY DEFINER)
--    which counts jobs created by auth.uid() in the last 24 hours.
--    Closes FC-016-P1-2: rate limit was only enforced in the bypassed RPC
CREATE OR REPLACE FUNCTION public.enforce_job_posting_rate_limit()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
BEGIN
  -- Only enforce for authenticated users (service_role bypasses via SET ROLE)
  IF auth.uid() IS NOT NULL THEN
    IF NOT check_job_posting_rate_limit() THEN
      RAISE EXCEPTION 'Rate limit exceeded. Maximum 10 jobs per day.'
        USING ERRCODE = 'P0001';
    END IF;
  END IF;
  RETURN NEW;
END;
$$;

ALTER FUNCTION public.enforce_job_posting_rate_limit() OWNER TO postgres;

-- 3. BEFORE INSERT trigger to enforce rate limit on all insert paths
CREATE TRIGGER trg_job_rate_limit
  BEFORE INSERT ON public.jobs
  FOR EACH ROW
  EXECUTE FUNCTION public.enforce_job_posting_rate_limit();
