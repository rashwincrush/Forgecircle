-- ────────────────────────────────────────────────────────────────────────────
-- Migration: Alumni Profile UI Enhancements
-- Date: 2026-07-08
-- Purpose: Add cover_image to directory_profiles_public view
--          and description to get_profile_achievements RPC
-- ────────────────────────────────────────────────────────────────────────────

-- 1. Add cover_image to directory_profiles_public view
--    The profiles table already has a cover_image column; the view just needs
--    to project it so the AlumniProfile page can render a cover banner.
CREATE OR REPLACE VIEW public.directory_profiles_public AS
SELECT
    dp.id,
    dp.first_name,
    dp.last_name,
    dp.full_name,
    dp.graduation_year,
    dp.degree_program,
    dp.department,
    dp.current_job_title,
    dp.company_name,
    dp.location,
    dp.location_city,
    dp.location_country,
    dp.avatar_url,
    dp.role,
    NULL::public.profile_approval_status AS approval_status,
    NULL::boolean AS is_active,
    NULL::boolean AS is_deleted,
    NULL::boolean AS show_in_directory,
    COALESCE(p.graduation_year, p.expected_graduation_year, p.batch_year) AS batch_year,
    p.about,
    p.education,
    p.work_experience,
    p.skills,
    p.achievements,
    p.interests,
    p.languages,
    p.degree_code,
    p.department_id,
    p.cover_image,
    p.is_verified,
    p.created_at,
    p.updated_at
FROM (public.directory_profiles_base dp
    JOIN public.profiles p ON (p.id = dp.id))
WHERE (
    COALESCE(dp.is_deleted, false) = false
    AND COALESCE(dp.is_active, true) = true
    AND COALESCE(dp.show_in_directory, true) = true
    AND dp.approval_status = 'approved'::public.profile_approval_status
    AND dp.role <> 'employer'::public.app_role_enum
);

ALTER VIEW public.directory_profiles_public OWNER TO postgres;

-- 2. Add description to get_profile_achievements RPC
--    The profile_achievements table has a description column; the RPC was not
--    returning it, so the AchievementCard component could never display it.
CREATE OR REPLACE FUNCTION public.get_profile_achievements(p_profile_id uuid)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
BEGIN
  RETURN (
    SELECT COALESCE(jsonb_agg(
      jsonb_build_object(
        'id', pa.id,
        'category', pa.category,
        'title', pa.title,
        'organization', pa.organization,
        'issuer', pa.issuer,
        'year', pa.year,
        'url', pa.url,
        'description', pa.description,
        'date_awarded', pa.date_awarded
      ) ORDER BY pa.year DESC NULLS LAST, pa.created_at DESC
    ), '[]'::jsonb)
    FROM public.profile_achievements pa
    WHERE pa.profile_id = p_profile_id
  );
END;
$$;

ALTER FUNCTION public.get_profile_achievements(uuid) OWNER TO postgres;
