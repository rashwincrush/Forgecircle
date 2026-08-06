-- P0 directory RPC security fix v2
-- Corrects get_directory_public_profile_by_id to use only columns that exist in profiles.

CREATE OR REPLACE FUNCTION public.get_directory_public_profile_by_id(p_profile_id uuid)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_profile record;
BEGIN
  IF auth.uid() IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not authenticated');
  END IF;

  SELECT
    id,
    first_name,
    last_name,
    full_name,
    headline,
    COALESCE(about, bio, '') AS about,
    avatar_url,
    cover_image,
    location,
    location_city,
    location_country,
    graduation_year,
    expected_graduation_year,
    degree_program,
    degree,
    degree_code,
    department,
    department_id,
    current_job_title,
    current_position,
    company_name,
    current_company,
    batch_year,
    batch,
    education,
    work_experience,
    experience,
    skills,
    achievements,
    interests,
    languages,
    social_links,
    is_verified,
    is_mentor,
    is_available_for_mentorship,
    mentor_topics,
    mentorship_topics,
    created_at,
    updated_at,
    plan
  INTO v_profile
  FROM public.profiles
  WHERE id = p_profile_id
    AND tenant_id = public.current_tenant_id()
    AND COALESCE(is_deleted, false) = false
    AND COALESCE(is_active, true) = true
    AND COALESCE(show_in_directory, true) = true
    AND approval_status = 'approved'::public.profile_approval_status
    AND COALESCE(primary_role, '') <> 'employer';

  IF v_profile.id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Profile not found or not publicly visible');
  END IF;

  RETURN jsonb_build_object('success', true, 'profile', row_to_json(v_profile));
END;
$function$;
