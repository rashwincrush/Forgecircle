-- ============================================================
-- Migration: Fix calculate_profile_completeness_score — remove non-existent columns
-- Date: 2026-08-03
-- Eagle: Blocker Resolver (Eagle 3) — follow-up fix #4
-- Bug: v_profile.years_experience and v_profile.skills don't exist in profiles
-- ============================================================

CREATE OR REPLACE FUNCTION public.calculate_profile_completeness_score(p_user_id uuid DEFAULT NULL::uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
    v_profile record;
    v_score integer := 0;
    v_filled text[] := ARRAY[]::text[];
    v_missing text[] := ARRAY[]::text[];
    v_suggestions jsonb := '[]'::jsonb;
    v_skills_count integer := 0;
    v_skills jsonb;
    v_profile_id uuid := COALESCE(p_user_id, auth.uid());
BEGIN
    IF v_profile_id IS NULL THEN
        RETURN jsonb_build_object('score', 0, 'filled', '[]'::jsonb, 'missing', '[]'::jsonb, 'suggestions', '[]'::jsonb);
    END IF;

    SELECT p.* INTO v_profile
    FROM public.profiles p
    WHERE p.id = v_profile_id;

    IF NOT FOUND THEN
        RETURN jsonb_build_object('score', 0, 'error', 'Profile not found');
    END IF;

    -- Get skills from resume_profiles (not profiles)
    SELECT rp.skills INTO v_skills
    FROM public.resume_profiles rp
    WHERE rp.user_id = v_profile_id
    LIMIT 1;

    -- Name (10 points)
    IF v_profile.first_name IS NOT NULL AND v_profile.first_name != '' AND
       v_profile.last_name IS NOT NULL AND v_profile.last_name != '' THEN
        v_score := v_score + 10;
        v_filled := array_append(v_filled, 'name');
    ELSE
        v_missing := array_append(v_missing, 'name');
        v_suggestions := v_suggestions || jsonb_build_object('field', 'name', 'label', 'Add your first and last name', 'points', 10, 'action', 'profile');
    END IF;

    -- Avatar (5 points)
    IF v_profile.avatar_url IS NOT NULL AND v_profile.avatar_url != '' THEN
        v_score := v_score + 5;
        v_filled := array_append(v_filled, 'avatar');
    ELSE
        v_missing := array_append(v_missing, 'avatar');
        v_suggestions := v_suggestions || jsonb_build_object('field', 'avatar', 'label', 'Upload a profile photo', 'points', 5, 'action', 'profile');
    END IF;

    -- Graduation year (5 points)
    IF v_profile.graduation_year IS NOT NULL THEN
        v_score := v_score + 5;
        v_filled := array_append(v_filled, 'graduation_year');
    ELSE
        v_missing := array_append(v_missing, 'graduation_year');
        v_suggestions := v_suggestions || jsonb_build_object('field', 'graduation_year', 'label', 'Add your graduation year', 'points', 5, 'action', 'profile');
    END IF;

    -- Department (5 points)
    IF v_profile.department IS NOT NULL AND v_profile.department != '' THEN
        v_score := v_score + 5;
        v_filled := array_append(v_filled, 'department');
    ELSE
        v_missing := array_append(v_missing, 'department');
        v_suggestions := v_suggestions || jsonb_build_object('field', 'department', 'label', 'Add your department', 'points', 5, 'action', 'profile');
    END IF;

    -- Degree program (5 points)
    IF v_profile.degree_program IS NOT NULL AND v_profile.degree_program != '' THEN
        v_score := v_score + 5;
        v_filled := array_append(v_filled, 'degree_program');
    ELSE
        v_missing := array_append(v_missing, 'degree_program');
        v_suggestions := v_suggestions || jsonb_build_object('field', 'degree_program', 'label', 'Add your degree program', 'points', 5, 'action', 'profile');
    END IF;

    -- Headline (10 points)
    IF v_profile.headline IS NOT NULL AND v_profile.headline != '' THEN
        v_score := v_score + 10;
        v_filled := array_append(v_filled, 'headline');
    ELSE
        v_missing := array_append(v_missing, 'headline');
        v_suggestions := v_suggestions || jsonb_build_object('field', 'headline', 'label', 'Add a professional headline', 'points', 10, 'action', 'profile');
    END IF;

    -- Bio (10 points)
    IF v_profile.bio IS NOT NULL AND v_profile.bio != '' THEN
        v_score := v_score + 10;
        v_filled := array_append(v_filled, 'bio');
    ELSE
        v_missing := array_append(v_missing, 'bio');
        v_suggestions := v_suggestions || jsonb_build_object('field', 'bio', 'label', 'Write a short bio', 'points', 10, 'action', 'profile');
    END IF;

    -- Current job title (5 points)
    IF v_profile.current_job_title IS NOT NULL AND v_profile.current_job_title != '' THEN
        v_score := v_score + 5;
        v_filled := array_append(v_filled, 'current_job_title');
    ELSE
        v_missing := array_append(v_missing, 'current_job_title');
        v_suggestions := v_suggestions || jsonb_build_object('field', 'current_job_title', 'label', 'Add your current job title', 'points', 5, 'action', 'profile');
    END IF;

    -- Company name (5 points)
    IF v_profile.company_name IS NOT NULL AND v_profile.company_name != '' THEN
        v_score := v_score + 5;
        v_filled := array_append(v_filled, 'company_name');
    ELSE
        v_missing := array_append(v_missing, 'company_name');
        v_suggestions := v_suggestions || jsonb_build_object('field', 'company_name', 'label', 'Add your company name', 'points', 5, 'action', 'profile');
    END IF;

    -- Industry (5 points)
    IF v_profile.industry IS NOT NULL AND v_profile.industry != '' THEN
        v_score := v_score + 5;
        v_filled := array_append(v_filled, 'industry');
    ELSE
        v_missing := array_append(v_missing, 'industry');
        v_suggestions := v_suggestions || jsonb_build_object('field', 'industry', 'label', 'Add your industry', 'points', 5, 'action', 'profile');
    END IF;

    -- Location (5 points)
    IF v_profile.location IS NOT NULL AND v_profile.location != '' THEN
        v_score := v_score + 5;
        v_filled := array_append(v_filled, 'location');
    ELSE
        v_missing := array_append(v_missing, 'location');
        v_suggestions := v_suggestions || jsonb_build_object('field', 'location', 'label', 'Add your location', 'points', 5, 'action', 'profile');
    END IF;

    -- Skills (15 points) — from resume_profiles
    v_skills_count := COALESCE(
        CASE
            WHEN v_skills IS NOT NULL AND jsonb_typeof(v_skills) = 'array' THEN
                jsonb_array_length(v_skills)
            ELSE 0
        END, 0);

    IF v_skills_count >= 3 THEN
        v_score := v_score + 15;
        v_filled := array_append(v_filled, 'skills');
    ELSIF v_skills_count >= 1 THEN
        v_score := v_score + 5;
        v_filled := array_append(v_filled, 'skills_partial');
        v_suggestions := v_suggestions || jsonb_build_object('field', 'skills', 'label', 'Add ' || (3 - v_skills_count) || ' more skills to reach 15 points', 'points', 10, 'action', 'skills');
    ELSE
        v_missing := array_append(v_missing, 'skills');
        v_suggestions := v_suggestions || jsonb_build_object('field', 'skills', 'label', 'Add at least 3 skills', 'points', 15, 'action', 'skills');
    END IF;

    -- Phone (5 points)
    IF v_profile.phone IS NOT NULL AND v_profile.phone != '' THEN
        v_score := v_score + 5;
        v_filled := array_append(v_filled, 'phone');
    ELSE
        v_missing := array_append(v_missing, 'phone');
        v_suggestions := v_suggestions || jsonb_build_object('field', 'phone', 'label', 'Add your phone number', 'points', 5, 'action', 'profile');
    END IF;

    -- LinkedIn (5 points)
    IF v_profile.linkedin_url IS NOT NULL AND v_profile.linkedin_url != '' THEN
        v_score := v_score + 5;
        v_filled := array_append(v_filled, 'linkedin');
    ELSE
        v_missing := array_append(v_missing, 'linkedin');
        v_suggestions := v_suggestions || jsonb_build_object('field', 'linkedin', 'label', 'Connect your LinkedIn profile', 'points', 5, 'action', 'profile');
    END IF;

    -- Cap at 100
    v_score := least(100, v_score);

    RETURN jsonb_build_object(
        'score', v_score,
        'filled', to_jsonb(v_filled),
        'missing', to_jsonb(v_missing),
        'suggestions', v_suggestions
    );
END;
$function$;
