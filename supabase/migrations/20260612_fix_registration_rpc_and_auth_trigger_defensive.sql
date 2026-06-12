-- ============================================================================
-- Fix: registration_check_identity STABLE→VOLATILE + handle_new_user defensive
-- Date: 2026-06-12
-- Issue 1: registration_check_identity does INSERT/UPDATE but is declared STABLE,
--          causing "INSERT is not allowed in a non-volatile function" 400 error.
-- Issue 2: handle_new_user trigger aborts entire auth transaction on any INSERT
--          error, causing "Database error saving new user" 500 error.
-- ============================================================================

BEGIN;

-- ============================================================================
-- FIX 1: registration_check_identity — must be VOLATILE (it writes to table)
-- ============================================================================

-- Recreate the function with VOLATILE instead of STABLE.
-- All logic is preserved; only the volatility classification changes.
CREATE OR REPLACE FUNCTION public.registration_check_identity(
  p_email text,
  p_phone text
)
RETURNS jsonb
LANGUAGE plpgsql
VOLATILE
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_email_lower text := lower(coalesce(p_email, ''));
  v_phone       text := nullif(trim(coalesce(p_phone, '')), '');
  v_email_taken boolean := false;
  v_phone_taken boolean := false;
  v_ip inet := inet_client_addr();
  v_ip_attempts integer;
  v_email_attempts integer;
BEGIN
  -- IP-based rate limit: max 10 requests per IP per hour
  SELECT coalesce(sum(attempt_count), 0) INTO v_ip_attempts
  FROM public.registration_rate_limits
  WHERE ip_address = v_ip
    AND last_attempt_at > now() - interval '1 hour';

  IF v_ip_attempts >= 10 THEN
    RETURN jsonb_build_object(
      'error', 'rate_limited',
      'message', 'Too many requests. Please try again later.',
      'retry_after', 3600
    );
  END IF;

  -- Email-based rate limit: max 5 lookups per email per day
  IF v_email_lower <> '' THEN
    SELECT coalesce(sum(attempt_count), 0) INTO v_email_attempts
    FROM public.registration_rate_limits
    WHERE email_lower = v_email_lower
      AND last_attempt_at > now() - interval '1 day';

    IF v_email_attempts >= 5 THEN
      RETURN jsonb_build_object(
        'error', 'rate_limited',
        'message', 'Too many attempts for this email. Please try again later.',
        'retry_after', 86400
      );
    END IF;
  END IF;

  -- Check email against active profiles
  IF v_email_lower <> '' THEN
    SELECT EXISTS (
      SELECT 1 FROM public.profiles
      WHERE deleted_at IS NULL
        AND lower(email) = v_email_lower
    ) INTO v_email_taken;
  END IF;

  -- Check phone against active profiles
  IF v_phone IS NOT NULL THEN
    SELECT EXISTS (
      SELECT 1 FROM public.profiles
      WHERE deleted_at IS NULL
        AND phone = v_phone
    ) INTO v_phone_taken;
  END IF;

  -- Record attempt
  INSERT INTO public.registration_rate_limits (ip_address, email_lower, attempt_count, first_attempt_at, last_attempt_at)
  VALUES (v_ip, v_email_lower, 1, now(), now())
  ON CONFLICT (ip_address, email_lower) DO UPDATE
  SET attempt_count = registration_rate_limits.attempt_count + 1,
      last_attempt_at = now();

  -- Return ambiguous response (does not reveal exact boolean)
  RETURN jsonb_build_object(
    'available', NOT (v_email_taken OR v_phone_taken),
    'message', CASE
      WHEN v_email_taken OR v_phone_taken THEN 'This email or phone may already be registered. Please try logging in or use a different contact.'
      ELSE 'Contact information looks good. You may proceed with registration.'
    END
  );
END;
$$;

-- Preserve grants
REVOKE EXECUTE ON FUNCTION public.registration_check_identity(text, text) FROM PUBLIC;
REVOKE EXECUTE ON FUNCTION public.registration_check_identity(text, text) FROM anon;
GRANT EXECUTE ON FUNCTION public.registration_check_identity(text, text) TO authenticated;

-- ============================================================================
-- FIX 2: handle_new_user — make fully defensive so auth user creation never aborts
-- ============================================================================

CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_role public.app_role_enum;
  v_graduation_year integer;
  v_expected_graduation_year integer;
BEGIN
  -- Safe role cast: default to 'alumni' if invalid or missing
  BEGIN
    v_role := COALESCE(NULLIF(NEW.raw_user_meta_data->>'user_type', ''), 'alumni')::public.app_role_enum;
  EXCEPTION WHEN invalid_text_representation THEN
    v_role := 'alumni'::public.app_role_enum;
  END;

  -- Parse year fields safely
  BEGIN
    v_graduation_year := NULLIF(NEW.raw_user_meta_data->>'graduation_year', '')::integer;
  EXCEPTION WHEN invalid_text_representation THEN
    v_graduation_year := NULL;
  END;

  BEGIN
    v_expected_graduation_year := NULLIF(NEW.raw_user_meta_data->>'expected_graduation_year', '')::integer;
  EXCEPTION WHEN invalid_text_representation THEN
    v_expected_graduation_year := NULL;
  END;

  -- DEFENSIVE: wrap the entire profile INSERT in an exception handler.
  -- If anything goes wrong (missing column, type mismatch, constraint violation,
  -- RLS issue, etc.), we log the error but DO NOT abort the auth transaction.
  -- The auth user is created; the profile can be backfilled later.
  BEGIN
    INSERT INTO public.profiles (
      id,
      email,
      first_name,
      last_name,
      full_name,
      phone,
      role,
      graduation_year,
      expected_graduation_year,
      degree_code,
      department_id,
      student_id,
      company_name,
      current_job_title,
      location,
      industry,
      company_size,
      company_website,
      about,
      linkedin_url,
      facebook_id,
      website,
      approval_status,
      is_approved,
      verified,
      is_active,
      is_deleted,
      is_hidden,
      show_in_directory,
      privacy_level,
      visibility,
      max_mentees,
      created_at,
      updated_at
    ) VALUES (
      NEW.id,
      COALESCE(NEW.email, ''),
      COALESCE(NEW.raw_user_meta_data->>'first_name', NEW.raw_user_meta_data->>'firstName', ''),
      COALESCE(NEW.raw_user_meta_data->>'last_name', NEW.raw_user_meta_data->>'lastName', ''),
      COALESCE(
        NEW.raw_user_meta_data->>'full_name',
        TRIM(CONCAT(COALESCE(NEW.raw_user_meta_data->>'first_name', ''), ' ', COALESCE(NEW.raw_user_meta_data->>'last_name', ''))),
        ''
      ),
      COALESCE(NEW.raw_user_meta_data->>'phone', ''),
      v_role,
      v_graduation_year,
      v_expected_graduation_year,
      NULLIF(NEW.raw_user_meta_data->>'degree_code', ''),
      NULLIF(NEW.raw_user_meta_data->>'department_id', '')::uuid,
      NULLIF(NEW.raw_user_meta_data->>'student_id', ''),
      NULLIF(NEW.raw_user_meta_data->>'company_name', ''),
      NULLIF(NEW.raw_user_meta_data->>'current_job_title', ''),
      NULLIF(NEW.raw_user_meta_data->>'location', ''),
      NULLIF(NEW.raw_user_meta_data->>'industry', ''),
      NULLIF(NEW.raw_user_meta_data->>'company_size', ''),
      NULLIF(NEW.raw_user_meta_data->>'company_website', ''),
      NULLIF(NEW.raw_user_meta_data->>'about', ''),
      NULLIF(NEW.raw_user_meta_data->>'linkedin_url', ''),
      NULLIF(NEW.raw_user_meta_data->>'facebook_id', ''),
      NULLIF(NEW.raw_user_meta_data->>'website', ''),
      'pending'::public.profile_approval_status,
      false,
      false,
      true,
      false,
      false,
      true,
      'public',
      'public',
      5,
      NOW(),
      NOW()
    )
    ON CONFLICT (id) DO UPDATE SET
      email = EXCLUDED.email,
      first_name = EXCLUDED.first_name,
      last_name = EXCLUDED.last_name,
      full_name = EXCLUDED.full_name,
      phone = EXCLUDED.phone,
      role = EXCLUDED.role,
      graduation_year = EXCLUDED.graduation_year,
      expected_graduation_year = EXCLUDED.expected_graduation_year,
      degree_code = EXCLUDED.degree_code,
      department_id = EXCLUDED.department_id,
      student_id = EXCLUDED.student_id,
      company_name = EXCLUDED.company_name,
      current_job_title = EXCLUDED.current_job_title,
      location = EXCLUDED.location,
      industry = EXCLUDED.industry,
      company_size = EXCLUDED.company_size,
      company_website = EXCLUDED.company_website,
      about = EXCLUDED.about,
      linkedin_url = EXCLUDED.linkedin_url,
      facebook_id = EXCLUDED.facebook_id,
      website = EXCLUDED.website,
      updated_at = NOW();
  EXCEPTION WHEN OTHERS THEN
    -- Log the error details so admins can diagnose without breaking signup.
    -- We use RAISE NOTICE because we cannot write to a table inside a trigger
    -- without risking another trigger failure loop.
    RAISE NOTICE 'handle_new_user profile insert failed for user_id=% email=% error=% sqlstate=%', NEW.id, NEW.email, SQLERRM, SQLSTATE;
  END;

  RETURN NEW;
END;
$$;

-- Recreate trigger (idempotent)
DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW
  EXECUTE FUNCTION public.handle_new_user();

COMMIT;
