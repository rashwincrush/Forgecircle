-- ============================================================================
-- Phase 0C: Placement Lite Schema Foundation
-- ============================================================================
-- Purpose: Create the minimal backend/database foundation for Placement Lite
-- without adding UI, navigation, or enabling the feature flag.
--
-- Constraints:
--   - No Placement Lite UI or navigation is added.
--   - placements_enabled remains false.
--   - No AI matching, WhatsApp/SMS/push, NAAC/NIRF, or ERP integration.
--   - All changes are idempotent and non-destructive.
--
-- Sensitive data handling:
--   - CGPA, backlog_status, and certifications are stored in a dedicated
--     student_placement_profiles table with strict RLS, not in the public
--     directory-facing profiles table.
--   - placement_profile_complete is a non-sensitive boolean flag on profiles.
--
-- Date: 2026-06-19
-- ============================================================================

-- ============================================================================
-- 1. PLACEMENT DRIVES
-- ============================================================================
CREATE TABLE IF NOT EXISTS public.placement_drives (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    title text NOT NULL,
    description text,
    company_id uuid,
    academic_year text NOT NULL,
    season text NOT NULL,
    drive_type text DEFAULT 'campus'::text NOT NULL,
    status text DEFAULT 'draft'::text NOT NULL,
    open_at timestamp with time zone,
    close_at timestamp with time zone,
    created_by uuid,
    updated_by uuid,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    is_deleted boolean DEFAULT false NOT NULL,
    CONSTRAINT placement_drives_pkey PRIMARY KEY (id),
    CONSTRAINT placement_drives_company_id_fkey FOREIGN KEY (company_id)
        REFERENCES public.companies(id) ON DELETE SET NULL,
    CONSTRAINT placement_drives_created_by_fkey FOREIGN KEY (created_by)
        REFERENCES public.profiles(id) ON DELETE SET NULL,
    CONSTRAINT placement_drives_status_check CHECK (
        status = ANY (ARRAY['draft'::text, 'open'::text, 'closed'::text, 'cancelled'::text])
    ),
    CONSTRAINT placement_drives_season_check CHECK (
        season = ANY (ARRAY['spring'::text, 'summer'::text, 'autumn'::text, 'winter'::text])
    ),
    CONSTRAINT placement_drives_drive_type_check CHECK (
        drive_type = ANY (ARRAY['campus'::text, 'pool'::text, 'virtual'::text, 'walk_in'::text])
    )
);

COMMENT ON TABLE public.placement_drives IS 'Container for a placement/recruitment drive. No UI is built yet.';

CREATE INDEX IF NOT EXISTS idx_placement_drives_company_id
    ON public.placement_drives(company_id)
    WHERE is_deleted = false;
CREATE INDEX IF NOT EXISTS idx_placement_drives_status
    ON public.placement_drives(status)
    WHERE is_deleted = false;
CREATE INDEX IF NOT EXISTS idx_placement_drives_academic_year
    ON public.placement_drives(academic_year)
    WHERE is_deleted = false;

ALTER TABLE public.placement_drives ENABLE ROW LEVEL SECURITY;

-- ============================================================================
-- 2. JOBS — PLACEMENT LINKAGE
-- ============================================================================
ALTER TABLE public.jobs
    ADD COLUMN IF NOT EXISTS placement_drive_id uuid,
    ADD COLUMN IF NOT EXISTS placement_visibility text DEFAULT 'all'::text,
    ADD COLUMN IF NOT EXISTS placement_status text DEFAULT 'not_participating'::text;

ALTER TABLE public.jobs
    DROP CONSTRAINT IF EXISTS jobs_placement_drive_id_fkey,
    DROP CONSTRAINT IF EXISTS jobs_placement_visibility_check,
    DROP CONSTRAINT IF EXISTS jobs_placement_status_check;

ALTER TABLE public.jobs DROP CONSTRAINT IF EXISTS jobs_placement_drive_id_fkey, ADD CONSTRAINT jobs_placement_drive_id_fkey FOREIGN KEY (placement_drive_id) REFERENCES public.placement_drives(id) ON DELETE SET NULL,
    ADD CONSTRAINT jobs_placement_visibility_check CHECK (
        placement_visibility = ANY (ARRAY['all'::text, 'internal'::text, 'drive_only'::text])
    ),
    ADD CONSTRAINT jobs_placement_status_check CHECK (
        placement_status = ANY (ARRAY['not_participating'::text, 'drive_open'::text, 'drive_closed'::text, 'shortlisted'::text, 'offered'::text, 'hired'::text])
    );

CREATE INDEX IF NOT EXISTS idx_jobs_placement_drive_id
    ON public.jobs(placement_drive_id)
    WHERE archived_at IS NULL;

COMMENT ON COLUMN public.jobs.placement_drive_id IS 'Links a job to a placement drive when applicable.';
COMMENT ON COLUMN public.jobs.placement_visibility IS 'Who can see the job in placement context.';
COMMENT ON COLUMN public.jobs.placement_status IS 'Placement-specific lifecycle status.';

-- ============================================================================
-- 3. COMPANIES — MINIMAL CRM EXTENSION
-- ============================================================================
ALTER TABLE public.companies
    ADD COLUMN IF NOT EXISTS industry text,
    ADD COLUMN IF NOT EXISTS website text,
    ADD COLUMN IF NOT EXISTS linkedin_url text,
    ADD COLUMN IF NOT EXISTS location text,
    ADD COLUMN IF NOT EXISTS verification_status text DEFAULT 'pending'::text,
    ADD COLUMN IF NOT EXISTS relationship_status text DEFAULT 'prospect'::text,
    ADD COLUMN IF NOT EXISTS placement_owner_id uuid,
    ADD COLUMN IF NOT EXISTS notes text;

ALTER TABLE public.companies
    DROP CONSTRAINT IF EXISTS companies_verification_status_check,
    DROP CONSTRAINT IF EXISTS companies_relationship_status_check,
    DROP CONSTRAINT IF EXISTS companies_placement_owner_id_fkey;

ALTER TABLE public.companies DROP CONSTRAINT IF EXISTS companies_verification_status_check, ADD CONSTRAINT companies_verification_status_check CHECK (
        verification_status = ANY (ARRAY['pending'::text, 'verified'::text, 'rejected'::text])
    ),
    ADD CONSTRAINT companies_relationship_status_check CHECK (
        relationship_status = ANY (ARRAY['prospect'::text, 'partner'::text, 'inactive'::text, 'blocked'::text])
    ),
    ADD CONSTRAINT companies_placement_owner_id_fkey
        FOREIGN KEY (placement_owner_id) REFERENCES public.profiles(id) ON DELETE SET NULL;

CREATE INDEX IF NOT EXISTS idx_companies_verification_status
    ON public.companies(verification_status)
    WHERE is_deleted = false;
CREATE INDEX IF NOT EXISTS idx_companies_relationship_status
    ON public.companies(relationship_status)
    WHERE is_deleted = false;

-- ============================================================================
-- 4. PROFILES — PLACEMENT COMPLETION FLAG
-- ============================================================================
ALTER TABLE public.profiles
    ADD COLUMN IF NOT EXISTS placement_profile_complete boolean DEFAULT false;

COMMENT ON COLUMN public.profiles.placement_profile_complete IS 'Non-sensitive flag indicating whether student placement profile is complete.';

-- ============================================================================
-- 5. STUDENT PLACEMENT PROFILES (sensitive, strict RLS)
-- ============================================================================
CREATE TABLE IF NOT EXISTS public.student_placement_profiles (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    profile_id uuid NOT NULL,
    cgpa numeric(3,2),
    backlog_status text DEFAULT 'none'::text,
    certifications jsonb DEFAULT '[]'::jsonb,
    placement_profile_complete boolean DEFAULT false,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT student_placement_profiles_pkey PRIMARY KEY (id),
    CONSTRAINT student_placement_profiles_profile_id_key UNIQUE (profile_id),
    CONSTRAINT student_placement_profiles_profile_id_fkey
        FOREIGN KEY (profile_id) REFERENCES public.profiles(id) ON DELETE CASCADE,
    CONSTRAINT student_placement_profiles_cgpa_check CHECK (cgpa >= 0 AND cgpa <= 10),
    CONSTRAINT student_placement_profiles_backlog_status_check CHECK (
        backlog_status = ANY (ARRAY['none'::text, 'active'::text, 'cleared'::text])
    )
);

COMMENT ON TABLE public.student_placement_profiles IS 'Sensitive student placement data isolated from directory-facing profiles for strict RLS.';

CREATE INDEX IF NOT EXISTS idx_student_placement_profiles_profile_id
    ON public.student_placement_profiles(profile_id);

ALTER TABLE public.student_placement_profiles ENABLE ROW LEVEL SECURITY;

-- ============================================================================
-- 6. PLACEMENT ELIGIBILITY RULES
-- ============================================================================
CREATE TABLE IF NOT EXISTS public.placement_eligibility_rules (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    placement_drive_id uuid,
    job_id uuid,
    rule_name text NOT NULL,
    rule_json jsonb DEFAULT '{}'::jsonb,
    min_cgpa numeric(3,2),
    max_backlogs integer DEFAULT 0,
    eligible_departments text[] DEFAULT '{}'::text[],
    eligible_batches text[] DEFAULT '{}'::text[],
    manual_override_allowed boolean DEFAULT false,
    is_active boolean DEFAULT true,
    created_by uuid,
    updated_by uuid,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT placement_eligibility_rules_pkey PRIMARY KEY (id),
    CONSTRAINT placement_eligibility_rules_placement_drive_id_fkey
        FOREIGN KEY (placement_drive_id) REFERENCES public.placement_drives(id) ON DELETE CASCADE,
    CONSTRAINT placement_eligibility_rules_job_id_fkey
        FOREIGN KEY (job_id) REFERENCES public.jobs(id) ON DELETE CASCADE,
    CONSTRAINT placement_eligibility_rules_created_by_fkey
        FOREIGN KEY (created_by) REFERENCES public.profiles(id) ON DELETE SET NULL,
    CONSTRAINT placement_eligibility_rules_min_cgpa_check CHECK (min_cgpa >= 0 AND min_cgpa <= 10),
    CONSTRAINT placement_eligibility_rules_max_backlogs_check CHECK (max_backlogs >= 0)
);

COMMENT ON TABLE public.placement_eligibility_rules IS 'Deterministic eligibility rules for placement drives/jobs. No AI scoring.';

CREATE INDEX IF NOT EXISTS idx_placement_eligibility_rules_drive_id
    ON public.placement_eligibility_rules(placement_drive_id)
    WHERE is_active = true;
CREATE INDEX IF NOT EXISTS idx_placement_eligibility_rules_job_id
    ON public.placement_eligibility_rules(job_id)
    WHERE is_active = true;

ALTER TABLE public.placement_eligibility_rules ENABLE ROW LEVEL SECURITY;

-- ============================================================================
-- 7. JOB APPLICATIONS — PLACEMENT METADATA
-- ============================================================================
ALTER TABLE public.job_applications
    ADD COLUMN IF NOT EXISTS placement_drive_id uuid,
    ADD COLUMN IF NOT EXISTS placement_stage text DEFAULT 'applied'::text,
    ADD COLUMN IF NOT EXISTS placement_notes text,
    ADD COLUMN IF NOT EXISTS shortlisted_at timestamp with time zone,
    ADD COLUMN IF NOT EXISTS interview_round integer,
    ADD COLUMN IF NOT EXISTS interview_feedback jsonb DEFAULT '[]'::jsonb,
    ADD COLUMN IF NOT EXISTS placement_status text DEFAULT 'applied'::text;

ALTER TABLE public.job_applications
    DROP CONSTRAINT IF EXISTS job_applications_placement_drive_id_fkey,
    DROP CONSTRAINT IF EXISTS job_applications_placement_stage_check,
    DROP CONSTRAINT IF EXISTS job_applications_placement_status_check;

ALTER TABLE public.job_applications DROP CONSTRAINT IF EXISTS job_applications_placement_drive_id_fkey, ADD CONSTRAINT job_applications_placement_drive_id_fkey FOREIGN KEY (placement_drive_id) REFERENCES public.placement_drives(id) ON DELETE SET NULL,
    ADD CONSTRAINT job_applications_placement_stage_check CHECK (
        placement_stage = ANY (ARRAY['applied'::text, 'screening'::text, 'shortlisted'::text, 'interview'::text, 'offer'::text, 'hired'::text, 'rejected'::text, 'withdrawn'::text])
    ),
    ADD CONSTRAINT job_applications_placement_status_check CHECK (
        placement_status = ANY (ARRAY['applied'::text, 'in_review'::text, 'shortlisted'::text, 'interview'::text, 'offered'::text, 'hired'::text, 'rejected'::text, 'withdrawn'::text])
    );

CREATE INDEX IF NOT EXISTS idx_job_applications_placement_drive_id
    ON public.job_applications(placement_drive_id);
CREATE INDEX IF NOT EXISTS idx_job_applications_placement_status
    ON public.job_applications(placement_status);

-- ============================================================================
-- 8. ALUMNI REFERRALS
-- ============================================================================
CREATE TABLE IF NOT EXISTS public.alumni_referrals (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    job_id uuid NOT NULL,
    shared_by_profile_id uuid NOT NULL,
    applicant_id uuid,
    job_application_id uuid,
    converted_to_application_at timestamp with time zone,
    converted_to_offer_at timestamp with time zone,
    outcome_status text DEFAULT 'pending'::text,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT alumni_referrals_pkey PRIMARY KEY (id),
    CONSTRAINT alumni_referrals_job_id_fkey
        FOREIGN KEY (job_id) REFERENCES public.jobs(id) ON DELETE CASCADE,
    CONSTRAINT alumni_referrals_shared_by_profile_id_fkey
        FOREIGN KEY (shared_by_profile_id) REFERENCES public.profiles(id) ON DELETE CASCADE,
    CONSTRAINT alumni_referrals_applicant_id_fkey
        FOREIGN KEY (applicant_id) REFERENCES public.profiles(id) ON DELETE SET NULL,
    CONSTRAINT alumni_referrals_job_application_id_fkey
        FOREIGN KEY (job_application_id) REFERENCES public.job_applications(id) ON DELETE SET NULL,
    CONSTRAINT alumni_referrals_outcome_status_check CHECK (
        outcome_status = ANY (ARRAY['pending'::text, 'applied'::text, 'shortlisted'::text, 'offered'::text, 'hired'::text, 'rejected'::text, 'withdrawn'::text])
    )
);

COMMENT ON TABLE public.alumni_referrals IS 'Alumni referral tracking. Referrers see only their own impact summary.';

CREATE INDEX IF NOT EXISTS idx_alumni_referrals_job_id
    ON public.alumni_referrals(job_id);
CREATE INDEX IF NOT EXISTS idx_alumni_referrals_shared_by_profile_id
    ON public.alumni_referrals(shared_by_profile_id);
CREATE INDEX IF NOT EXISTS idx_alumni_referrals_applicant_id
    ON public.alumni_referrals(applicant_id)
    WHERE applicant_id IS NOT NULL;

ALTER TABLE public.alumni_referrals ENABLE ROW LEVEL SECURITY;

-- ============================================================================
-- 9. RLS POLICIES
-- ============================================================================

-- Placement drives: admin/super_admin can manage; authenticated can view active/open
DROP POLICY IF EXISTS "placement_drives_admin_all" ON public.placement_drives;
DROP POLICY IF EXISTS "placement_drives_select_active" ON public.placement_drives;
DROP POLICY IF EXISTS "placement_drives_owner_update" ON public.placement_drives;

DO $$
BEGIN
    -- Admins can manage placement drives
    IF NOT EXISTS (
        SELECT 1 FROM pg_policies
        WHERE schemaname = 'public' AND tablename = 'placement_drives'
          AND policyname = 'placement_drives_admin_all'
    ) THEN
        CREATE POLICY "placement_drives_admin_all"
            ON public.placement_drives
            FOR ALL
            TO authenticated
            USING (
                EXISTS (
                    SELECT 1 FROM public.profiles p
                    WHERE p.id = auth.uid()
                      AND p.role = ANY (ARRAY['admin'::text, 'super_admin'::text]::app_role_enum[])
                      AND p.approval_status = 'approved'::profile_approval_status
                      AND COALESCE(p.is_deleted, false) = false
                )
            )
            WITH CHECK (
                EXISTS (
                    SELECT 1 FROM public.profiles p
                    WHERE p.id = auth.uid()
                      AND p.role = ANY (ARRAY['admin'::text, 'super_admin'::text]::app_role_enum[])
                      AND p.approval_status = 'approved'::profile_approval_status
                      AND COALESCE(p.is_deleted, false) = false
                )
            );
    END IF;

    -- Authenticated users can view active, non-deleted drives
    IF NOT EXISTS (
        SELECT 1 FROM pg_policies
        WHERE schemaname = 'public' AND tablename = 'placement_drives'
          AND policyname = 'placement_drives_select_active'
    ) THEN
        CREATE POLICY "placement_drives_select_active"
            ON public.placement_drives
            FOR SELECT
            TO authenticated
            USING (
                is_deleted = false
                AND status = ANY (ARRAY['open'::text, 'closed'::text])
            );
    END IF;

    -- Drive creator can update/delete their own draft drives
    IF NOT EXISTS (
        SELECT 1 FROM pg_policies
        WHERE schemaname = 'public' AND tablename = 'placement_drives'
          AND policyname = 'placement_drives_owner_update'
    ) THEN
        CREATE POLICY "placement_drives_owner_update"
            ON public.placement_drives
            FOR UPDATE
            TO authenticated
            USING (
                created_by = auth.uid()
                AND is_deleted = false
                AND status = 'draft'
            )
            WITH CHECK (
                created_by = auth.uid()
                AND is_deleted = false
            );
    END IF;
END $$;

-- Student placement profiles: owner, admin, or authorized employer only
DROP POLICY IF EXISTS "student_placement_profiles_owner_all" ON public.student_placement_profiles;
DROP POLICY IF EXISTS "student_placement_profiles_admin_all" ON public.student_placement_profiles;
DROP POLICY IF EXISTS "student_placement_profiles_employer_select" ON public.student_placement_profiles;

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_policies
        WHERE schemaname = 'public' AND tablename = 'student_placement_profiles'
          AND policyname = 'student_placement_profiles_owner_all'
    ) THEN
        CREATE POLICY "student_placement_profiles_owner_all"
            ON public.student_placement_profiles
            FOR ALL
            TO authenticated
            USING (profile_id = auth.uid())
            WITH CHECK (profile_id = auth.uid());
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM pg_policies
        WHERE schemaname = 'public' AND tablename = 'student_placement_profiles'
          AND policyname = 'student_placement_profiles_admin_all'
    ) THEN
        CREATE POLICY "student_placement_profiles_admin_all"
            ON public.student_placement_profiles
            FOR ALL
            TO authenticated
            USING (
                EXISTS (
                    SELECT 1 FROM public.profiles p
                    WHERE p.id = auth.uid()
                      AND p.role = ANY (ARRAY['admin'::text, 'super_admin'::text]::app_role_enum[])
                      AND p.approval_status = 'approved'::profile_approval_status
                      AND COALESCE(p.is_deleted, false) = false
                )
            )
            WITH CHECK (
                EXISTS (
                    SELECT 1 FROM public.profiles p
                    WHERE p.id = auth.uid()
                      AND p.role = ANY (ARRAY['admin'::text, 'super_admin'::text]::app_role_enum[])
                      AND p.approval_status = 'approved'::profile_approval_status
                      AND COALESCE(p.is_deleted, false) = false
                )
            );
    END IF;

    -- Employers can view if the student applied to one of their jobs
    IF NOT EXISTS (
        SELECT 1 FROM pg_policies
        WHERE schemaname = 'public' AND tablename = 'student_placement_profiles'
          AND policyname = 'student_placement_profiles_employer_select'
    ) THEN
        CREATE POLICY "student_placement_profiles_employer_select"
            ON public.student_placement_profiles
            FOR SELECT
            TO authenticated
            USING (
                EXISTS (
                    SELECT 1
                    FROM public.job_applications ja
                    JOIN public.jobs j ON j.id = ja.job_id
                    WHERE ja.applicant_id = student_placement_profiles.profile_id
                      AND (
                          j.created_by = auth.uid()
                          OR j.employer_owner_id = auth.uid()
                          OR j.posted_by = auth.uid()
                      )
                )
            );
    END IF;
END $$;

-- Placement eligibility rules: admin only
DROP POLICY IF EXISTS "placement_eligibility_rules_admin_all" ON public.placement_eligibility_rules;

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_policies
        WHERE schemaname = 'public' AND tablename = 'placement_eligibility_rules'
          AND policyname = 'placement_eligibility_rules_admin_all'
    ) THEN
        CREATE POLICY "placement_eligibility_rules_admin_all"
            ON public.placement_eligibility_rules
            FOR ALL
            TO authenticated
            USING (
                EXISTS (
                    SELECT 1 FROM public.profiles p
                    WHERE p.id = auth.uid()
                      AND p.role = ANY (ARRAY['admin'::text, 'super_admin'::text]::app_role_enum[])
                      AND p.approval_status = 'approved'::profile_approval_status
                      AND COALESCE(p.is_deleted, false) = false
                )
            )
            WITH CHECK (
                EXISTS (
                    SELECT 1 FROM public.profiles p
                    WHERE p.id = auth.uid()
                      AND p.role = ANY (ARRAY['admin'::text, 'super_admin'::text]::app_role_enum[])
                      AND p.approval_status = 'approved'::profile_approval_status
                      AND COALESCE(p.is_deleted, false) = false
                )
            );
    END IF;
END $$;

-- Alumni referrals: owner can see own, admin can see all, employer can see referrals for their jobs
DROP POLICY IF EXISTS "alumni_referrals_owner_select" ON public.alumni_referrals;
DROP POLICY IF EXISTS "alumni_referrals_owner_insert" ON public.alumni_referrals;
DROP POLICY IF EXISTS "alumni_referrals_admin_all" ON public.alumni_referrals;
DROP POLICY IF EXISTS "alumni_referrals_employer_select" ON public.alumni_referrals;

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_policies
        WHERE schemaname = 'public' AND tablename = 'alumni_referrals'
          AND policyname = 'alumni_referrals_owner_select'
    ) THEN
        CREATE POLICY "alumni_referrals_owner_select"
            ON public.alumni_referrals
            FOR SELECT
            TO authenticated
            USING (shared_by_profile_id = auth.uid());
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM pg_policies
        WHERE schemaname = 'public' AND tablename = 'alumni_referrals'
          AND policyname = 'alumni_referrals_owner_insert'
    ) THEN
        CREATE POLICY "alumni_referrals_owner_insert"
            ON public.alumni_referrals
            FOR INSERT
            TO authenticated
            WITH CHECK (shared_by_profile_id = auth.uid());
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM pg_policies
        WHERE schemaname = 'public' AND tablename = 'alumni_referrals'
          AND policyname = 'alumni_referrals_admin_all'
    ) THEN
        CREATE POLICY "alumni_referrals_admin_all"
            ON public.alumni_referrals
            FOR ALL
            TO authenticated
            USING (
                EXISTS (
                    SELECT 1 FROM public.profiles p
                    WHERE p.id = auth.uid()
                      AND p.role = ANY (ARRAY['admin'::text, 'super_admin'::text]::app_role_enum[])
                      AND p.approval_status = 'approved'::profile_approval_status
                      AND COALESCE(p.is_deleted, false) = false
                )
            )
            WITH CHECK (
                EXISTS (
                    SELECT 1 FROM public.profiles p
                    WHERE p.id = auth.uid()
                      AND p.role = ANY (ARRAY['admin'::text, 'super_admin'::text]::app_role_enum[])
                      AND p.approval_status = 'approved'::profile_approval_status
                      AND COALESCE(p.is_deleted, false) = false
                )
            );
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM pg_policies
        WHERE schemaname = 'public' AND tablename = 'alumni_referrals'
          AND policyname = 'alumni_referrals_employer_select'
    ) THEN
        CREATE POLICY "alumni_referrals_employer_select"
            ON public.alumni_referrals
            FOR SELECT
            TO authenticated
            USING (
                EXISTS (
                    SELECT 1
                    FROM public.jobs j
                    WHERE j.id = alumni_referrals.job_id
                      AND (
                          j.created_by = auth.uid()
                          OR j.employer_owner_id = auth.uid()
                          OR j.posted_by = auth.uid()
                      )
                )
            );
    END IF;
END $$;

-- ============================================================================
-- 10. RPCs
-- ============================================================================

-- Check if a student is eligible for a placement drive or job.
CREATE OR REPLACE FUNCTION public.check_student_eligibility(
    p_placement_drive_id uuid DEFAULT NULL,
    p_job_id uuid DEFAULT NULL
)
RETURNS boolean
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_profile public.student_placement_profiles%ROWTYPE;
    v_rule public.placement_eligibility_rules%ROWTYPE;
    v_user_role text;
    v_user_status text;
    v_profile_id uuid;
BEGIN
    -- Must be authenticated
    IF auth.uid() IS NULL THEN
        RETURN false;
    END IF;

    SELECT id, role::text, approval_status
    INTO v_profile_id, v_user_role, v_user_status
    FROM public.profiles
    WHERE id = auth.uid();

    -- Only approved students can check eligibility
    IF COALESCE(v_user_role, '') NOT IN ('student', 'alumni') OR v_user_status != 'approved'::profile_approval_status THEN
        RETURN false;
    END IF;

    SELECT *
    INTO v_profile
    FROM public.student_placement_profiles
    WHERE profile_id = v_profile_id;

    -- If no rules, consider eligible
    IF NOT EXISTS (
        SELECT 1 FROM public.placement_eligibility_rules r
        WHERE r.is_active = true
          AND (p_placement_drive_id IS NULL OR r.placement_drive_id = p_placement_drive_id)
          AND (p_job_id IS NULL OR r.job_id = p_job_id)
    ) THEN
        RETURN true;
    END IF;

    FOR v_rule IN
        SELECT *
        FROM public.placement_eligibility_rules r
        WHERE r.is_active = true
          AND (p_placement_drive_id IS NULL OR r.placement_drive_id = p_placement_drive_id)
          AND (p_job_id IS NULL OR r.job_id = p_job_id)
    LOOP
        IF v_rule.min_cgpa IS NOT NULL AND (v_profile.cgpa IS NULL OR v_profile.cgpa < v_rule.min_cgpa) THEN
            RETURN false;
        END IF;
        IF v_rule.max_backlogs IS NOT NULL THEN
            -- Backlog status check: if active, count as at least one
            IF v_profile.backlog_status = 'active' AND v_rule.max_backlogs < 1 THEN
                RETURN false;
            END IF;
        END IF;
        IF v_rule.eligible_departments <> '{}'::text[] THEN
            IF NOT EXISTS (
                SELECT 1 FROM public.profiles p
                WHERE p.id = v_profile_id
                  AND p.department = ANY (v_rule.eligible_departments)
            ) THEN
                RETURN false;
            END IF;
        END IF;
        IF v_rule.eligible_batches <> '{}'::text[] THEN
            IF NOT EXISTS (
                SELECT 1 FROM public.profiles p
                WHERE p.id = v_profile_id
                  AND p.batch = ANY (v_rule.eligible_batches)
            ) THEN
                RETURN false;
            END IF;
        END IF;
    END LOOP;

    RETURN true;
END $$;

COMMENT ON FUNCTION public.check_student_eligibility(uuid, uuid) IS 'Deterministic eligibility check for a placement drive or job. No AI scoring.';

-- Alumni can see a summary of their own referral impact.
CREATE OR REPLACE FUNCTION public.get_my_referral_impact()
RETURNS TABLE (
    total_referrals bigint,
    converted_to_application bigint,
    converted_to_offer bigint,
    hired bigint
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
BEGIN
    RETURN QUERY
    SELECT
        COUNT(*)::bigint AS total_referrals,
        COUNT(*) FILTER (WHERE converted_to_application_at IS NOT NULL)::bigint AS converted_to_application,
        COUNT(*) FILTER (WHERE converted_to_offer_at IS NOT NULL)::bigint AS converted_to_offer,
        COUNT(*) FILTER (WHERE outcome_status = 'hired'::text)::bigint AS hired
    FROM public.alumni_referrals
    WHERE shared_by_profile_id = auth.uid();
END $$;

COMMENT ON FUNCTION public.get_my_referral_impact() IS 'Alumni referrer impact summary. Returns only the caller own referrals.';

-- Admin-only placement drive summary.
CREATE OR REPLACE FUNCTION public.get_placement_drive_summary(
    p_placement_drive_id uuid
)
RETURNS TABLE (
    total_jobs bigint,
    total_applications bigint,
    total_shortlisted bigint,
    total_offers bigint,
    total_hired bigint
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM public.profiles p
        WHERE p.id = auth.uid()
          AND p.role = ANY (ARRAY['admin'::text, 'super_admin'::text]::app_role_enum[])
          AND p.approval_status = 'approved'::profile_approval_status
          AND COALESCE(p.is_deleted, false) = false
    ) THEN
        RAISE EXCEPTION 'Admin access required';
    END IF;

    RETURN QUERY
    SELECT
        COUNT(DISTINCT j.id)::bigint AS total_jobs,
        COUNT(DISTINCT ja.id) FILTER (WHERE ja.id IS NOT NULL)::bigint AS total_applications,
        COUNT(DISTINCT ja.id) FILTER (WHERE ja.placement_stage = 'shortlisted'::text)::bigint AS total_shortlisted,
        COUNT(DISTINCT ja.id) FILTER (WHERE ja.placement_stage = 'offer'::text)::bigint AS total_offers,
        COUNT(DISTINCT ja.id) FILTER (WHERE ja.placement_stage = 'hired'::text)::bigint AS total_hired
    FROM public.placement_drives pd
    LEFT JOIN public.jobs j ON j.placement_drive_id = pd.id
    LEFT JOIN public.job_applications ja ON ja.job_id = j.id
    WHERE pd.id = p_placement_drive_id;
END $$;

COMMENT ON FUNCTION public.get_placement_drive_summary(uuid) IS 'Admin-only summary of a placement drive.';

-- Grant execute only to authenticated (no anon)
GRANT EXECUTE ON FUNCTION public.check_student_eligibility(uuid, uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_my_referral_impact() TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_placement_drive_summary(uuid) TO authenticated;

-- Revoke default anon execute that may have been granted on creation
REVOKE EXECUTE ON FUNCTION public.check_student_eligibility(uuid, uuid) FROM anon;
REVOKE EXECUTE ON FUNCTION public.get_my_referral_impact() FROM anon;
REVOKE EXECUTE ON FUNCTION public.get_placement_drive_summary(uuid) FROM anon;

-- ============================================================================
-- 11. ENABLE RLS ON EXISTING TABLES IF NOT ALREADY ENABLED
-- ============================================================================
ALTER TABLE public.jobs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.job_applications ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.companies ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;

-- ============================================================================
-- 12. UPDATED_AT TRIGGER (if not exists)
-- ============================================================================
CREATE OR REPLACE FUNCTION public.set_updated_at()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = public, pg_temp
AS $$
BEGIN
    NEW.updated_at = now();
    RETURN NEW;
END $$;

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_trigger
        WHERE tgname = 'trg_placement_drives_updated_at'
          AND tgrelid = 'public.placement_drives'::regclass
    ) THEN
        CREATE TRIGGER trg_placement_drives_updated_at
            BEFORE UPDATE ON public.placement_drives
            FOR EACH ROW
            EXECUTE FUNCTION public.set_updated_at();
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM pg_trigger
        WHERE tgname = 'trg_placement_eligibility_rules_updated_at'
          AND tgrelid = 'public.placement_eligibility_rules'::regclass
    ) THEN
        CREATE TRIGGER trg_placement_eligibility_rules_updated_at
            BEFORE UPDATE ON public.placement_eligibility_rules
            FOR EACH ROW
            EXECUTE FUNCTION public.set_updated_at();
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM pg_trigger
        WHERE tgname = 'trg_alumni_referrals_updated_at'
          AND tgrelid = 'public.alumni_referrals'::regclass
    ) THEN
        CREATE TRIGGER trg_alumni_referrals_updated_at
            BEFORE UPDATE ON public.alumni_referrals
            FOR EACH ROW
            EXECUTE FUNCTION public.set_updated_at();
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM pg_trigger
        WHERE tgname = 'trg_student_placement_profiles_updated_at'
          AND tgrelid = 'public.student_placement_profiles'::regclass
    ) THEN
        CREATE TRIGGER trg_student_placement_profiles_updated_at
            BEFORE UPDATE ON public.student_placement_profiles
            FOR EACH ROW
            EXECUTE FUNCTION public.set_updated_at();
    END IF;
END $$;
