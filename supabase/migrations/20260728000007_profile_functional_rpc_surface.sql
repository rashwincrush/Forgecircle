-- Profile-functional E2E surface: security questions, resume profile columns,
-- and public directory profile by id.

-- ----------------------------------------------------------------------------
-- Security questions
-- ----------------------------------------------------------------------------

ALTER TABLE public.security_questions
    DROP CONSTRAINT IF EXISTS security_questions_profile_id_key;
ALTER TABLE public.security_questions
    ADD CONSTRAINT security_questions_profile_id_key UNIQUE (profile_id);


CREATE OR REPLACE FUNCTION public.get_my_security_question()
RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
DECLARE
    v_profile_id uuid := auth.uid();
    v_question text;
BEGIN
    SELECT question INTO v_question
    FROM public.security_questions
    WHERE profile_id = v_profile_id;

    IF v_question IS NULL THEN
        RETURN NULL;
    END IF;

    RETURN jsonb_build_object('question', v_question);
END;
$$;

REVOKE ALL ON FUNCTION public.get_my_security_question() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_my_security_question() TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_my_security_question() TO service_role;


CREATE OR REPLACE FUNCTION public.set_my_security_question(p_question text, p_answer_plaintext text)
RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
DECLARE
    v_profile_id uuid := auth.uid();
BEGIN
    IF v_profile_id IS NULL THEN
        RETURN jsonb_build_object('success', false, 'error', 'Not authenticated');
    END IF;

    IF p_question IS NULL OR trim(p_question) = '' THEN
        RETURN jsonb_build_object('success', false, 'error', 'Question is required');
    END IF;

    IF p_answer_plaintext IS NULL OR length(trim(p_answer_plaintext)) < 2 THEN
        RETURN jsonb_build_object('success', false, 'error', 'Answer must be at least 2 characters');
    END IF;

    INSERT INTO public.security_questions (profile_id, question, answer_hash, updated_at)
    VALUES (v_profile_id, trim(p_question), crypt(trim(p_answer_plaintext), gen_salt('bf')), now())
    ON CONFLICT (profile_id)
    DO UPDATE SET
        question = EXCLUDED.question,
        answer_hash = EXCLUDED.answer_hash,
        updated_at = now();

    RETURN jsonb_build_object('success', true, 'error', null);
END;
$$;

REVOKE ALL ON FUNCTION public.set_my_security_question(text, text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.set_my_security_question(text, text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.set_my_security_question(text, text) TO service_role;


CREATE OR REPLACE FUNCTION public.verify_my_security_answer(p_answer_plaintext text)
RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
DECLARE
    v_profile_id uuid := auth.uid();
    v_answer_hash text;
BEGIN
    IF v_profile_id IS NULL THEN
        RETURN jsonb_build_object('success', false, 'error', 'Not authenticated');
    END IF;

    IF p_answer_plaintext IS NULL OR trim(p_answer_plaintext) = '' THEN
        RETURN jsonb_build_object('success', false, 'error', 'Answer is required');
    END IF;

    SELECT answer_hash INTO v_answer_hash
    FROM public.security_questions
    WHERE profile_id = v_profile_id;

    IF v_answer_hash IS NULL THEN
        RETURN jsonb_build_object('success', false, 'error', 'Security question not set');
    END IF;

    IF v_answer_hash = crypt(trim(p_answer_plaintext), v_answer_hash) THEN
        RETURN jsonb_build_object('success', true, 'error', null);
    ELSE
        RETURN jsonb_build_object('success', false, 'error', 'Incorrect answer');
    END IF;
END;
$$;

REVOKE ALL ON FUNCTION public.verify_my_security_answer(text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.verify_my_security_answer(text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.verify_my_security_answer(text) TO service_role;


CREATE OR REPLACE FUNCTION public.get_security_question_for_email(p_email text, p_ip_address text DEFAULT NULL)
RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
DECLARE
    v_question text;
BEGIN
    IF p_email IS NULL OR trim(p_email) = '' THEN
        RETURN jsonb_build_object('success', false, 'has_question', false, 'question', null, 'error', 'Email is required');
    END IF;

    SELECT sq.question INTO v_question
    FROM public.security_questions sq
    JOIN public.profiles p ON p.id = sq.profile_id
    WHERE lower(p.email) = lower(trim(p_email))
      AND p.is_active = true
      AND p.is_deleted = false
      AND p.approval_status = 'approved'
    LIMIT 1;

    IF v_question IS NOT NULL THEN
        RETURN jsonb_build_object('success', true, 'has_question', true, 'question', v_question, 'error', null);
    ELSE
        RETURN jsonb_build_object('success', true, 'has_question', false, 'question', null, 'error', null);
    END IF;
END;
$$;

REVOKE ALL ON FUNCTION public.get_security_question_for_email(text, text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_security_question_for_email(text, text) TO anon;
GRANT EXECUTE ON FUNCTION public.get_security_question_for_email(text, text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_security_question_for_email(text, text) TO service_role;


-- ----------------------------------------------------------------------------
-- Resume / job preferences (resume_profiles table)
-- ----------------------------------------------------------------------------

ALTER TABLE public.resume_profiles
    ALTER COLUMN resume_id DROP NOT NULL,
    ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id(),
    ADD COLUMN IF NOT EXISTS portfolio_link text,
    ADD COLUMN IF NOT EXISTS linkedin_profile text,
    ADD COLUMN IF NOT EXISTS desired_job_titles text[] DEFAULT '{}'::text[],
    ADD COLUMN IF NOT EXISTS desired_industries text[] DEFAULT '{}'::text[],
    ADD COLUMN IF NOT EXISTS preferred_locations text[] DEFAULT '{}'::text[],
    ADD COLUMN IF NOT EXISTS willing_to_relocate boolean DEFAULT false,
    ADD COLUMN IF NOT EXISTS job_alert_active boolean DEFAULT true,
    ADD COLUMN IF NOT EXISTS job_alert_frequency text DEFAULT 'daily',
    ADD COLUMN IF NOT EXISTS job_alert_keywords text[] DEFAULT '{}'::text[];

ALTER TABLE public.resume_profiles
    DROP CONSTRAINT IF EXISTS resume_profiles_user_id_key;
ALTER TABLE public.resume_profiles
    ADD CONSTRAINT resume_profiles_user_id_key UNIQUE (user_id);


-- ----------------------------------------------------------------------------
-- Public directory profile by id (replaces the missing directory_profiles_public view)
-- ----------------------------------------------------------------------------

CREATE OR REPLACE FUNCTION public.get_directory_public_profile_by_id(p_profile_id uuid)
RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
DECLARE
    v_profile jsonb;
    v_viewer_tenant_id uuid;
    v_is_platform_admin boolean;
BEGIN
    v_viewer_tenant_id := public.current_tenant_id();

    v_is_platform_admin := EXISTS (
        SELECT 1
        FROM public.platform_memberships pm
        WHERE pm.user_id = auth.uid()
          AND pm.is_active = true
          AND pm.platform_role::text IN ('platform_admin', 'platform_owner')
    );

    SELECT jsonb_build_object(
        'id', p.id,
        'first_name', p.first_name,
        'last_name', p.last_name,
        'full_name', p.full_name,
        'primary_role', p.role,
        'department', p.department,
        'batch', COALESCE(p.graduation_year, p.expected_graduation_year),
        'batch_year', COALESCE(p.graduation_year, p.expected_graduation_year),
        'location', p.location,
        'bio', p.bio,
        'about', p.about,
        'avatar_url', p.avatar_url,
        'linkedin_url', p.linkedin_url,
        'github_url', NULL,
        'portfolio_url', p.website_url,
        'current_company', p.company_name,
        'current_designation', p.current_job_title,
        'company_name', p.company_name,
        'current_job_title', p.current_job_title,
        'current_position', p.current_position,
        'is_mentor', p.is_mentor,
        'mentor_status', p.mentor_status,
        'is_available_for_mentorship', p.is_available_for_mentorship,
        'degree_program', p.degree_program,
        'degree', p.degree_program,
        'degree_code', p.degree_code,
        'degree_department', NULL,
        'graduation_year', p.graduation_year,
        'expected_graduation_year', p.expected_graduation_year,
        'department_id', p.department_id,
        'is_verified', false,
        'cover_image', NULL,
        'work_experience', NULL,
        'experience', NULL,
        'skills', NULL,
        'achievements', NULL,
        'interests', NULL,
        'languages', NULL,
        'created_at', p.created_at,
        'updated_at', p.updated_at
    ) INTO v_profile
    FROM public.profiles p
    WHERE p.id = p_profile_id
      AND p.is_active = true
      AND p.is_deleted = false
      AND p.approval_status = 'approved'
      AND p.show_in_directory = true
      AND COALESCE(p.profile_visibility, 'all_alumni') NOT IN ('private', 'hidden')
      AND (p.tenant_id = v_viewer_tenant_id OR v_is_platform_admin);

    RETURN v_profile;
END;
$$;

REVOKE ALL ON FUNCTION public.get_directory_public_profile_by_id(uuid) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_directory_public_profile_by_id(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_directory_public_profile_by_id(uuid) TO service_role;
