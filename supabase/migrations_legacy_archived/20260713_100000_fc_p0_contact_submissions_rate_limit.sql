-- ============================================================================
-- Contact Submissions: Rate Limiting + Input Validation
-- Migration: 20260713_100000
-- Purpose:
--   1. Add ip_address column to track submitter origin (required for IP-based rate limiting)
--   2. Create check_contact_submission_rate_limit() function
--   3. Create BEFORE INSERT trigger calling the function
--   4. Add CHECK constraint for email format validation
--   5. Add length limit (5000 chars) on message field to prevent abuse
-- Depends on: 20260708_000004_contact_submissions_table.sql
-- ============================================================================

-- ----------------------------------------------------------------------------
-- Step 1: Add ip_address column
-- The original table has no IP column. Rate limiting by IP requires storing it.
-- Stored as inet for efficient comparison. Nullable because legacy rows / edge
-- cases (e.g. local dev) may not have a resolvable IP.
-- ----------------------------------------------------------------------------
ALTER TABLE public.contact_submissions
  ADD COLUMN IF NOT EXISTS ip_address inet;

-- Index to support fast rate-limit lookups by IP + time window
CREATE INDEX IF NOT EXISTS idx_contact_submissions_ip_created
  ON public.contact_submissions (ip_address, created_at DESC);

-- Index to support fast rate-limit lookups by email + time window
CREATE INDEX IF NOT EXISTS idx_contact_submissions_email_created
  ON public.contact_submissions (email, created_at DESC);

-- ----------------------------------------------------------------------------
-- Step 2: Rate-limit function
-- Rules:
--   - Same IP:  max 3 submissions in the last 1 hour
--   - Same email: max 2 submissions in the last 24 hours
-- Raises an exception (aborts the INSERT) if a limit is exceeded.
-- Returns true when the submission is allowed.
--
-- IP resolution strategy (in priority order):
--   1. x-forwarded-for header from request.headers (Supabase PostgREST setting)
--      - Takes the FIRST IP in the comma-separated list (original client)
--   2. inet_client_addr() (direct DB connection IP, fallback)
--   3. NULL if neither is available (only email-based limit applies)
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.check_contact_submission_rate_limit()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_client_ip  inet;
  v_ip_count   integer;
  v_email_count integer;
  v_headers    json;
  v_xff        text;
BEGIN
  -- ---- Resolve submitter IP ---------------------------------------------
  BEGIN
    v_headers := current_setting('request.headers', true)::json;
    v_xff     := v_headers->>'x-forwarded-for';
  EXCEPTION WHEN OTHERS THEN
    v_xff := NULL;
  END;

  IF v_xff IS NOT NULL AND v_xff <> '' THEN
    -- x-forwarded-for may contain a chain: "client, proxy1, proxy2"
    -- Take the first (leftmost) entry which is the original client.
    v_xff := split_part(v_xff, ',', 1);
    v_xff := btrim(v_xff);
    BEGIN
      v_client_ip := v_xff::inet;
    EXCEPTION WHEN OTHERS THEN
      v_client_ip := NULL;
    END;
  END IF;

  -- Fallback to direct connection IP if no forwarded header resolved
  IF v_client_ip IS NULL THEN
    BEGIN
      v_client_ip := inet_client_addr();
    EXCEPTION WHEN OTHERS THEN
      v_client_ip := NULL;
    END;
  END IF;

  -- Persist the resolved IP on the new row so future checks can use it
  NEW.ip_address := v_client_ip;

  -- ---- IP-based limit: max 3 per hour per IP ----------------------------
  IF v_client_ip IS NOT NULL THEN
    SELECT count(*) INTO v_ip_count
    FROM public.contact_submissions
    WHERE ip_address = v_client_ip
      AND created_at > now() - interval '1 hour';

    IF v_ip_count >= 3 THEN
      RAISE EXCEPTION 'Rate limit exceeded: too many submissions from this IP address. Please try again later.';
    END IF;
  END IF;

  -- ---- Email-based limit: max 2 per 24 hours per email ------------------
  IF NEW.email IS NOT NULL THEN
    SELECT count(*) INTO v_email_count
    FROM public.contact_submissions
    WHERE email = NEW.email
      AND created_at > now() - interval '24 hours';

    IF v_email_count >= 2 THEN
      RAISE EXCEPTION 'Rate limit exceeded: too many submissions from this email address. Please try again later.';
    END IF;
  END IF;

  RETURN NEW;
END;
$$;

-- ----------------------------------------------------------------------------
-- Step 3: BEFORE INSERT trigger calling the rate-limit function
-- Drop-first to keep the migration idempotent.
-- ----------------------------------------------------------------------------
DROP TRIGGER IF EXISTS trg_contact_submission_rate_limit ON public.contact_submissions;

CREATE TRIGGER trg_contact_submission_rate_limit
  BEFORE INSERT ON public.contact_submissions
  FOR EACH ROW
  EXECUTE FUNCTION public.check_contact_submission_rate_limit();

-- ----------------------------------------------------------------------------
-- Step 4: Email format CHECK constraint
-- Validates a basic RFC-ish email pattern. Drop-first so re-running is safe.
-- Only enforced when email is NOT NULL (email column is already NOT NULL,
-- but the guard keeps the regex from erroring on NULLs if constraints change).
-- ----------------------------------------------------------------------------
ALTER TABLE public.contact_submissions
  DROP CONSTRAINT IF EXISTS chk_contact_submissions_email_format;

ALTER TABLE public.contact_submissions
  ADD CONSTRAINT chk_contact_submissions_email_format
  CHECK (
    email IS NOT NULL
    AND email ~* '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$'
  );

-- ----------------------------------------------------------------------------
-- Step 5: Message length limit (max 5000 chars) to prevent abuse
-- Drop-first for idempotency.
-- ----------------------------------------------------------------------------
ALTER TABLE public.contact_submissions
  DROP CONSTRAINT IF EXISTS chk_contact_submissions_message_length;

ALTER TABLE public.contact_submissions
  ADD CONSTRAINT chk_contact_submissions_message_length
  CHECK (char_length(message) <= 5000);

-- ----------------------------------------------------------------------------
-- Comments for documentation
-- ----------------------------------------------------------------------------
COMMENT ON COLUMN public.contact_submissions.ip_address IS 'Resolved submitter IP (from x-forwarded-for or inet_client_addr). Used for IP-based rate limiting. Nullable.';
COMMENT ON FUNCTION public.check_contact_submission_rate_limit() IS 'BEFORE INSERT trigger fn: enforces max 3 submissions/IP/hour and max 2 submissions/email/24h on contact_submissions.';
