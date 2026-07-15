-- FC-006 P0: Recreate on_auth_user_created trigger on auth.users
--
-- Problem: The on_auth_user_created trigger was dropped and never recreated.
-- The ensure_profile_for_new_user() function existed but was orphaned (no trigger
-- called it). The old handle_new_user() function was renamed but the trigger
-- was never updated. New user registration via supabase.auth.signUp or
-- admin.inviteUserByEmail did NOT auto-create a profile row, causing a redirect
-- loop: ProtectedRoute -> /onboarding -> OnboardingWizard.fetchRole fails
-- (no profile row) -> blank screen.
--
-- Fix:
-- 1. Update ensure_profile_for_new_user() to handle ALL metadata fields passed
--    during registration (EnhancedRegister.js stage2 payload), not just first_name.
-- 2. Recreate the on_auth_user_created trigger on auth.users.
--
-- The function reads from NEW.raw_user_meta_data which contains the stage2
-- payload from EnhancedRegister.js:
--   first_name, last_name, phone, graduation_year, expected_graduation_year,
--   degree_code, department_id, company_name, current_job_title, location,
--   role, student_id, industry, company_size, company_website,
--   about, linkedin_url, facebook_id, website

CREATE OR REPLACE FUNCTION public.ensure_profile_for_new_user()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_meta jsonb := COALESCE(NEW.raw_user_meta_data, '{}'::jsonb);
  v_first_name text;
  v_last_name text;
  v_role text;
BEGIN
  -- Extract first_name: prefer explicit field, fall back to splitting full_name
  v_first_name := v_meta->>'first_name';
  v_last_name := v_meta->>'last_name';

  IF v_first_name IS NULL OR v_first_name = '' THEN
    v_first_name := split_part(
      COALESCE(
        v_meta->>'full_name',
        v_meta->>'display_name',
        NEW.email
      ),
      ' ',
      1
    );
  END IF;

  -- Extract role from metadata (sanitize_profile_role trigger will default to 'alumni' if NULL)
  v_role := v_meta->>'role';

  INSERT INTO public.profiles (
    id,
    email,
    first_name,
    last_name,
    phone,
    role,
    graduation_year,
    expected_graduation_year,
    degree_code,
    department_id,
    company_name,
    current_job_title,
    location,
    student_id,
    industry,
    company_size,
    company_website,
    about,
    linkedin_url,
    facebook_id,
    website
  )
  VALUES (
    NEW.id,
    NEW.email,
    v_first_name,
    v_last_name,
    v_meta->>'phone',
    v_role::app_role_enum,
    NULLIF(v_meta->>'graduation_year', '')::integer,
    NULLIF(v_meta->>'expected_graduation_year', '')::integer,
    v_meta->>'degree_code',
    NULLIF(v_meta->>'department_id', '')::uuid,
    v_meta->>'company_name',
    v_meta->>'current_job_title',
    v_meta->>'location',
    v_meta->>'student_id',
    v_meta->>'industry',
    v_meta->>'company_size',
    v_meta->>'company_website',
    v_meta->>'about',
    v_meta->>'linkedin_url',
    v_meta->>'facebook_id',
    v_meta->>'website'
  )
  ON CONFLICT (id) DO NOTHING;

  RETURN NEW;
END;
$function$;

-- Recreate the trigger on auth.users
DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW
  EXECUTE FUNCTION public.ensure_profile_for_new_user();
