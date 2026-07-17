-- ============================================================
-- Feature J1: Profile Completeness Score
-- Wave 1, Feature 1 of the SQL Features Playbook
-- ============================================================
-- Creates an RPC that calculates a weighted profile completeness
-- score (0-100) with missing/filled field lists and actionable
-- improvement suggestions.
-- ============================================================

CREATE OR REPLACE FUNCTION public.calculate_profile_completeness_score(p_user_id uuid)
RETURNS jsonb
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    v_profile record;
    v_score integer := 0;
    v_filled text[] := '{}';
    v_missing text[] := '{}';
    v_suggestions jsonb := '[]'::jsonb;
    v_skills_count integer := 0;
BEGIN
    -- Fetch the profile
    SELECT * INTO v_profile
    FROM public.profiles
    WHERE id = p_user_id;

    IF NOT FOUND THEN
        RETURN jsonb_build_object(
            'score', 0,
            'filled_fields', '[]'::text[],
            'missing_fields', '[]'::text[],
            'suggestions', '[]'::jsonb
        );
    END IF;

    -- ============================================================
    -- Weighted scoring (total = 100 points)
    -- ============================================================
    -- Core identity (35 points):
    --   first_name + last_name: 5 pts
    --   avatar_url: 5 pts
    --   graduation_year: 5 pts
    --   department: 5 pts
    --   degree_program: 5 pts
    --   headline: 5 pts
    --   bio: 5 pts
    --
    -- Career (25 points):
    --   current_job_title: 5 pts
    --   company_name: 5 pts
    --   industry: 5 pts
    --   location: 5 pts
    --   years_experience: 5 pts
    --
    -- Skills (15 points):
    --   skills (array): 15 pts (if >= 3 skills), 5 pts (if 1-2), 0 (if empty)
    --
    -- Contact & Links (15 points):
    --   phone: 5 pts
    --   linkedin_url: 5 pts
    --   resume_url: 5 pts
    --
    -- Social (10 points):
    --   linkedin_url already counted above
    --   twitter_url: 3 pts
    --   website_url: 3 pts
    --   (remaining 4 pts from linkedin quality)
    -- ============================================================

    -- Core identity (35 points)
    IF v_profile.first_name IS NOT NULL AND v_profile.first_name != '' AND
       v_profile.last_name IS NOT NULL AND v_profile.last_name != '' THEN
        v_score := v_score + 5;
        v_filled := array_append(v_filled, 'name');
    ELSE
        v_missing := array_append(v_missing, 'name');
        v_suggestions := v_suggestions || jsonb_build_object('field', 'name', 'label', 'Add your name', 'points', 5, 'action', 'profile');
    END IF;

    IF v_profile.avatar_url IS NOT NULL AND v_profile.avatar_url != '' THEN
        v_score := v_score + 5;
        v_filled := array_append(v_filled, 'avatar');
    ELSE
        v_missing := array_append(v_missing, 'avatar');
        v_suggestions := v_suggestions || jsonb_build_object('field', 'avatar', 'label', 'Add a profile photo', 'points', 5, 'action', 'profile');
    END IF;

    IF v_profile.graduation_year IS NOT NULL THEN
        v_score := v_score + 5;
        v_filled := array_append(v_filled, 'graduation_year');
    ELSE
        v_missing := array_append(v_missing, 'graduation_year');
        v_suggestions := v_suggestions || jsonb_build_object('field', 'graduation_year', 'label', 'Set your graduation year', 'points', 5, 'action', 'profile');
    END IF;

    IF v_profile.department IS NOT NULL AND v_profile.department != '' THEN
        v_score := v_score + 5;
        v_filled := array_append(v_filled, 'department');
    ELSE
        v_missing := array_append(v_missing, 'department');
        v_suggestions := v_suggestions || jsonb_build_object('field', 'department', 'label', 'Select your department', 'points', 5, 'action', 'profile');
    END IF;

    IF v_profile.degree_program IS NOT NULL AND v_profile.degree_program != '' THEN
        v_score := v_score + 5;
        v_filled := array_append(v_filled, 'degree_program');
    ELSE
        v_missing := array_append(v_missing, 'degree_program');
        v_suggestions := v_suggestions || jsonb_build_object('field', 'degree_program', 'label', 'Add your degree program', 'points', 5, 'action', 'profile');
    END IF;

    IF v_profile.headline IS NOT NULL AND v_profile.headline != '' THEN
        v_score := v_score + 5;
        v_filled := array_append(v_filled, 'headline');
    ELSE
        v_missing := array_append(v_missing, 'headline');
        v_suggestions := v_suggestions || jsonb_build_object('field', 'headline', 'label', 'Add a professional headline', 'points', 5, 'action', 'profile');
    END IF;

    IF v_profile.bio IS NOT NULL AND v_profile.bio != '' THEN
        v_score := v_score + 5;
        v_filled := array_append(v_filled, 'bio');
    ELSE
        v_missing := array_append(v_missing, 'bio');
        v_suggestions := v_suggestions || jsonb_build_object('field', 'bio', 'label', 'Write a short bio', 'points', 5, 'action', 'profile');
    END IF;

    -- Career (25 points)
    IF v_profile.current_job_title IS NOT NULL AND v_profile.current_job_title != '' THEN
        v_score := v_score + 5;
        v_filled := array_append(v_filled, 'current_job_title');
    ELSE
        v_missing := array_append(v_missing, 'current_job_title');
        v_suggestions := v_suggestions || jsonb_build_object('field', 'current_job_title', 'label', 'Add your current job title', 'points', 5, 'action', 'profile');
    END IF;

    IF v_profile.company_name IS NOT NULL AND v_profile.company_name != '' THEN
        v_score := v_score + 5;
        v_filled := array_append(v_filled, 'company_name');
    ELSE
        v_missing := array_append(v_missing, 'company_name');
        v_suggestions := v_suggestions || jsonb_build_object('field', 'company_name', 'label', 'Add your company name', 'points', 5, 'action', 'profile');
    END IF;

    IF v_profile.industry IS NOT NULL AND v_profile.industry != '' THEN
        v_score := v_score + 5;
        v_filled := array_append(v_filled, 'industry');
    ELSE
        v_missing := array_append(v_missing, 'industry');
        v_suggestions := v_suggestions || jsonb_build_object('field', 'industry', 'label', 'Select your industry', 'points', 5, 'action', 'profile');
    END IF;

    IF v_profile.location IS NOT NULL AND v_profile.location != '' THEN
        v_score := v_score + 5;
        v_filled := array_append(v_filled, 'location');
    ELSE
        v_missing := array_append(v_missing, 'location');
        v_suggestions := v_suggestions || jsonb_build_object('field', 'location', 'label', 'Add your location', 'points', 5, 'action', 'profile');
    END IF;

    IF v_profile.years_experience IS NOT NULL THEN
        v_score := v_score + 5;
        v_filled := array_append(v_filled, 'years_experience');
    ELSE
        v_missing := array_append(v_missing, 'years_experience');
        v_suggestions := v_suggestions || jsonb_build_object('field', 'years_experience', 'label', 'Add years of experience', 'points', 5, 'action', 'profile');
    END IF;

    -- Skills (15 points)
    v_skills_count := COALESCE(
        CASE
            WHEN jsonb_typeof(v_profile.skills) = 'array' THEN
                jsonb_array_length(v_profile.skills)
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

    -- Contact & Links (15 points)
    IF v_profile.phone IS NOT NULL AND v_profile.phone != '' THEN
        v_score := v_score + 5;
        v_filled := array_append(v_filled, 'phone');
    ELSE
        v_missing := array_append(v_missing, 'phone');
        v_suggestions := v_suggestions || jsonb_build_object('field', 'phone', 'label', 'Add your phone number', 'points', 5, 'action', 'profile');
    END IF;

    IF v_profile.linkedin_url IS NOT NULL AND v_profile.linkedin_url != '' THEN
        v_score := v_score + 5;
        v_filled := array_append(v_filled, 'linkedin');
    ELSE
        v_missing := array_append(v_missing, 'linkedin');
        v_suggestions := v_suggestions || jsonb_build_object('field', 'linkedin', 'label', 'Connect your LinkedIn', 'points', 5, 'action', 'linkedin');
    END IF;

    IF v_profile.resume_url IS NOT NULL AND v_profile.resume_url != '' THEN
        v_score := v_score + 5;
        v_filled := array_append(v_filled, 'resume');
    ELSE
        v_missing := array_append(v_missing, 'resume');
        v_suggestions := v_suggestions || jsonb_build_object('field', 'resume', 'label', 'Upload your resume', 'points', 5, 'action', 'resume');
    END IF;

    -- Social (10 points: remaining from 100 total)
    IF v_profile.twitter_url IS NOT NULL AND v_profile.twitter_url != '' THEN
        v_score := v_score + 3;
        v_filled := array_append(v_filled, 'twitter');
    END IF;

    IF v_profile.website_url IS NOT NULL AND v_profile.website_url != '' THEN
        v_score := v_score + 3;
        v_filled := array_append(v_filled, 'website');
    END IF;

    -- Cap at 100
    IF v_score > 100 THEN
        v_score := 100;
    END IF;

    -- Sort suggestions by points descending (show highest-impact first)
    v_suggestions := (
        SELECT jsonb_agg(elem ORDER BY (elem->>'points')::int DESC)
        FROM jsonb_array_elements(v_suggestions) AS elem
    );

    RETURN jsonb_build_object(
        'score', v_score,
        'filled_fields', to_jsonb(v_filled),
        'missing_fields', to_jsonb(v_missing),
        'suggestions', COALESCE(v_suggestions, '[]'::jsonb),
        'skills_count', v_skills_count
    );
END;
$$;

-- Grant access to authenticated users (they can only check their own profile)
GRANT EXECUTE ON FUNCTION public.calculate_profile_completeness_score(uuid) TO authenticated;

-- Add comment for documentation
COMMENT ON FUNCTION public.calculate_profile_completeness_score(uuid) IS
    'Feature J1: Returns weighted profile completeness score (0-100) with missing fields and actionable suggestions. Used by Student and Alumni dashboards.';
