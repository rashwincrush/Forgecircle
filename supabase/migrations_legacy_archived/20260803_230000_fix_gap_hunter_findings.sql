-- ============================================================
-- Migration: Fix profile completeness score weights (95→100) + FK
-- Date: 2026-08-03
-- Eagle: Blocker Resolver (Eagle 3) — Gap Hunter GAP-8 + GAP-10
-- ============================================================

-- Fix GAP-8: Adjust headline from 10 to 15 points so total = 100
CREATE OR REPLACE FUNCTION public.calculate_profile_completeness_score(p_user_id uuid DEFAULT NULL::uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
    v_score integer := 0;
    v_filled text[] := ARRAY[]::text[];
    v_missing text[] := ARRAY[]::text[];
    v_suggestions jsonb := '[]'::jsonb;
    v_skills_count integer := 0;
    v_skills jsonb;
    v_profile_id uuid := COALESCE(p_user_id, auth.uid());
    v_first_name text; v_last_name text; v_avatar_url text; v_graduation_year integer;
    v_department text; v_degree_program text; v_headline text; v_bio text;
    v_current_job_title text; v_company_name text; v_industry text; v_location text;
    v_phone text; v_linkedin_url text;
BEGIN
    IF v_profile_id IS NULL THEN
        RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
    END IF;
    IF p_user_id IS NOT NULL AND p_user_id IS DISTINCT FROM auth.uid() AND NOT public.is_admin_like(auth.uid()) THEN
        RAISE EXCEPTION 'Access denied' USING ERRCODE = '42501';
    END IF;

    SELECT p.first_name, p.last_name, p.avatar_url, p.graduation_year,
           p.department, p.degree_program, p.headline, p.bio,
           p.current_job_title, p.company_name, p.industry, p.location,
           p.phone, p.linkedin_url
    INTO v_first_name, v_last_name, v_avatar_url, v_graduation_year,
         v_department, v_degree_program, v_headline, v_bio,
         v_current_job_title, v_company_name, v_industry, v_location,
         v_phone, v_linkedin_url
    FROM public.profiles p
    WHERE p.id = v_profile_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Profile not found' USING ERRCODE = 'P0001';
    END IF;

    SELECT rp.skills INTO v_skills
    FROM public.resume_profiles rp
    WHERE rp.user_id = v_profile_id
    LIMIT 1;

    -- Name (10 points)
    IF v_first_name IS NOT NULL AND v_first_name != '' AND v_last_name IS NOT NULL AND v_last_name != '' THEN
        v_score := v_score + 10; v_filled := array_append(v_filled, 'name');
    ELSE
        v_missing := array_append(v_missing, 'name');
        v_suggestions := v_suggestions || jsonb_build_object('field', 'name', 'label', 'Add your first and last name', 'points', 10, 'action', 'profile');
    END IF;

    -- Avatar (5 points)
    IF v_avatar_url IS NOT NULL AND v_avatar_url != '' THEN
        v_score := v_score + 5; v_filled := array_append(v_filled, 'avatar');
    ELSE
        v_missing := array_append(v_missing, 'avatar');
        v_suggestions := v_suggestions || jsonb_build_object('field', 'avatar', 'label', 'Upload a profile photo', 'points', 5, 'action', 'profile');
    END IF;

    -- Graduation year (5 points)
    IF v_graduation_year IS NOT NULL THEN
        v_score := v_score + 5; v_filled := array_append(v_filled, 'graduation_year');
    ELSE
        v_missing := array_append(v_missing, 'graduation_year');
        v_suggestions := v_suggestions || jsonb_build_object('field', 'graduation_year', 'label', 'Add your graduation year', 'points', 5, 'action', 'profile');
    END IF;

    -- Department (5 points)
    IF v_department IS NOT NULL AND v_department != '' THEN
        v_score := v_score + 5; v_filled := array_append(v_filled, 'department');
    ELSE
        v_missing := array_append(v_missing, 'department');
        v_suggestions := v_suggestions || jsonb_build_object('field', 'department', 'label', 'Add your department', 'points', 5, 'action', 'profile');
    END IF;

    -- Degree program (5 points)
    IF v_degree_program IS NOT NULL AND v_degree_program != '' THEN
        v_score := v_score + 5; v_filled := array_append(v_filled, 'degree_program');
    ELSE
        v_missing := array_append(v_missing, 'degree_program');
        v_suggestions := v_suggestions || jsonb_build_object('field', 'degree_program', 'label', 'Add your degree program', 'points', 5, 'action', 'profile');
    END IF;

    -- Headline (15 points — bumped from 10 to reach 100 total)
    IF v_headline IS NOT NULL AND v_headline != '' THEN
        v_score := v_score + 15; v_filled := array_append(v_filled, 'headline');
    ELSE
        v_missing := array_append(v_missing, 'headline');
        v_suggestions := v_suggestions || jsonb_build_object('field', 'headline', 'label', 'Add a professional headline', 'points', 15, 'action', 'profile');
    END IF;

    -- Bio (10 points)
    IF v_bio IS NOT NULL AND v_bio != '' THEN
        v_score := v_score + 10; v_filled := array_append(v_filled, 'bio');
    ELSE
        v_missing := array_append(v_missing, 'bio');
        v_suggestions := v_suggestions || jsonb_build_object('field', 'bio', 'label', 'Write a short bio', 'points', 10, 'action', 'profile');
    END IF;

    -- Current job title (5 points)
    IF v_current_job_title IS NOT NULL AND v_current_job_title != '' THEN
        v_score := v_score + 5; v_filled := array_append(v_filled, 'current_job_title');
    ELSE
        v_missing := array_append(v_missing, 'current_job_title');
        v_suggestions := v_suggestions || jsonb_build_object('field', 'current_job_title', 'label', 'Add your current job title', 'points', 5, 'action', 'profile');
    END IF;

    -- Company name (5 points)
    IF v_company_name IS NOT NULL AND v_company_name != '' THEN
        v_score := v_score + 5; v_filled := array_append(v_filled, 'company_name');
    ELSE
        v_missing := array_append(v_missing, 'company_name');
        v_suggestions := v_suggestions || jsonb_build_object('field', 'company_name', 'label', 'Add your company name', 'points', 5, 'action', 'profile');
    END IF;

    -- Industry (5 points)
    IF v_industry IS NOT NULL AND v_industry != '' THEN
        v_score := v_score + 5; v_filled := array_append(v_filled, 'industry');
    ELSE
        v_missing := array_append(v_missing, 'industry');
        v_suggestions := v_suggestions || jsonb_build_object('field', 'industry', 'label', 'Add your industry', 'points', 5, 'action', 'profile');
    END IF;

    -- Location (5 points)
    IF v_location IS NOT NULL AND v_location != '' THEN
        v_score := v_score + 5; v_filled := array_append(v_filled, 'location');
    ELSE
        v_missing := array_append(v_missing, 'location');
        v_suggestions := v_suggestions || jsonb_build_object('field', 'location', 'label', 'Add your location', 'points', 5, 'action', 'profile');
    END IF;

    -- Skills (15 points) — from resume_profiles
    v_skills_count := COALESCE(
        CASE WHEN v_skills IS NOT NULL AND jsonb_typeof(v_skills) = 'array' THEN jsonb_array_length(v_skills) ELSE 0 END, 0);

    IF v_skills_count >= 3 THEN
        v_score := v_score + 15; v_filled := array_append(v_filled, 'skills');
    ELSIF v_skills_count >= 1 THEN
        v_score := v_score + 5; v_filled := array_append(v_filled, 'skills_partial');
        v_suggestions := v_suggestions || jsonb_build_object('field', 'skills', 'label', 'Add ' || (3 - v_skills_count) || ' more skills to reach 15 points', 'points', 10, 'action', 'skills');
    ELSE
        v_missing := array_append(v_missing, 'skills');
        v_suggestions := v_suggestions || jsonb_build_object('field', 'skills', 'label', 'Add at least 3 skills', 'points', 15, 'action', 'skills');
    END IF;

    -- Phone (5 points)
    IF v_phone IS NOT NULL AND v_phone != '' THEN
        v_score := v_score + 5; v_filled := array_append(v_filled, 'phone');
    ELSE
        v_missing := array_append(v_missing, 'phone');
        v_suggestions := v_suggestions || jsonb_build_object('field', 'phone', 'label', 'Add your phone number', 'points', 5, 'action', 'profile');
    END IF;

    -- LinkedIn (5 points)
    IF v_linkedin_url IS NOT NULL AND v_linkedin_url != '' THEN
        v_score := v_score + 5; v_filled := array_append(v_filled, 'linkedin');
    ELSE
        v_missing := array_append(v_missing, 'linkedin');
        v_suggestions := v_suggestions || jsonb_build_object('field', 'linkedin', 'label', 'Connect your LinkedIn profile', 'points', 5, 'action', 'profile');
    END IF;

    v_score := least(100, v_score);

    RETURN jsonb_build_object(
        'score', v_score,
        'filled', to_jsonb(v_filled),
        'missing', to_jsonb(v_missing),
        'suggestions', v_suggestions
    );
END;
$function$;

-- Fix GAP-10: Add FK constraint on privacy_preferences.tenant_id
ALTER TABLE public.privacy_preferences
  DROP CONSTRAINT IF EXISTS privacy_preferences_tenant_id_fkey;
ALTER TABLE public.privacy_preferences
  ADD CONSTRAINT privacy_preferences_tenant_id_fkey
  FOREIGN KEY (tenant_id) REFERENCES public.tenants(id) ON DELETE CASCADE;

ALTER TABLE public.privacy_preferences
  DROP CONSTRAINT IF EXISTS privacy_preferences_user_id_fkey;
ALTER TABLE public.privacy_preferences
  ADD CONSTRAINT privacy_preferences_user_id_fkey
  FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;

NOTIFY pgrst, 'reload schema';
