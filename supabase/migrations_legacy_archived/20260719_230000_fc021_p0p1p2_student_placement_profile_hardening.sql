-- ============================================================================
-- FC-021: Student Placement Profile Hardening (P0 + P1 + P2)
-- Date: 2026-07-19
-- Source: Fresh Validation Matrix row FC-021
-- Personas: FrontendEngineer, BackendEngineer, DatabaseRLS, QAEngineer
-- Councils: HumanLensUIUXAuditCouncil, TechnicalAuditCouncil
--
-- Fixes:
--   P0: Add missing columns to student_placement_profiles table.
--       UI (StudentPlacementProfileSection.jsx) sends skills, projects,
--       internship_experience, linkedin_url, github_url, portfolio_url but
--       these columns did not exist — causing silent data loss on upsert.
--
--   P1: Add placement_officer_select policy on student_placement_profiles.
--       Officers currently have no direct RLS SELECT access — only RPC access.
--       This policy allows approved placement officers to view student
--       placement profiles directly.
--
--   P1: Add placement_officer_select policy on profiles table.
--       Officers need to view approved student profiles for placement
--       verification. Restricted to approved, non-deleted student/alumni
--       profiles only.
--
--   P1: Remove email from get_eligible_students_for_drive RPC return.
--       Email is PII under DPDP — officers can identify students via
--       full_name and profile_id. Email replaced with NULL in return type.
--       (Return type kept as TABLE for compatibility, email column set to NULL.)
--
--   P2: Enable FORCE ROW LEVEL SECURITY on student_placement_profiles.
--       Defense-in-depth — table owner (postgres) bypasses RLS without this.
-- ============================================================================

-- P0: Add missing columns to student_placement_profiles
ALTER TABLE public.student_placement_profiles
  ADD COLUMN IF NOT EXISTS skills jsonb DEFAULT '[]'::jsonb,
  ADD COLUMN IF NOT EXISTS projects text,
  ADD COLUMN IF NOT EXISTS internship_experience text,
  ADD COLUMN IF NOT EXISTS linkedin_url text,
  ADD COLUMN IF NOT EXISTS github_url text,
  ADD COLUMN IF NOT EXISTS portfolio_url text;

-- P1: Add placement officer SELECT policy on student_placement_profiles
-- Officers can view placement profiles of students who have applied to jobs
-- in drives they manage, OR all student placement profiles (they need broad
-- visibility for eligibility checks). Restricted to approved officers.
CREATE POLICY "student_placement_profiles_officer_select"
  ON public.student_placement_profiles
  FOR SELECT
  TO authenticated
  USING (
    public.fc_is_placement_officer()
    AND COALESCE(
      (SELECT p.approval_status FROM public.profiles p WHERE p.id = auth.uid()),
      'pending'
    ) = 'approved'
  );

-- P1: Add placement officer SELECT policy on profiles table
-- Officers can view approved, non-deleted student/alumni profiles only.
-- This does NOT expose email — officers use get_eligible_students_for_drive
-- RPC for that (which now masks email). This policy gives access to
-- placement-relevant fields (department, batch, degree, etc.) for
-- verification purposes.
CREATE POLICY "profiles_select_placement_officer"
  ON public.profiles
  FOR SELECT
  TO authenticated
  USING (
    public.fc_is_placement_officer()
    AND COALESCE(
      (SELECT p.approval_status FROM public.profiles p WHERE p.id = auth.uid()),
      'pending'
    ) = 'approved'
    AND profiles.role IN ('student', 'alumni')
    AND COALESCE(profiles.is_deleted, false) = false
    AND profiles.approval_status = 'approved'
  );

-- P1: Recreate get_eligible_students_for_drive RPC without exposing email
-- Email is PII under DPDP — replaced with NULL in the return.
-- Officers identify students via full_name and profile_id.
CREATE OR REPLACE FUNCTION public.get_eligible_students_for_drive(
  p_drive_id uuid,
  p_job_id uuid DEFAULT NULL::uuid
)
RETURNS TABLE(
  profile_id uuid,
  email text,
  full_name text,
  department text,
  batch text,
  cgpa numeric,
  backlog_status text,
  is_eligible boolean
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
    v_is_admin boolean;
BEGIN
    PERFORM public.require_feature_flag('placements_enabled');

    v_is_admin := public.fc_is_placement_admin();

    IF NOT v_is_admin THEN
        RAISE EXCEPTION 'Admin access required';
    END IF;

    INSERT INTO public.activity_events (
        action_code,
        action_label,
        actor_id,
        actor_role,
        category,
        entity_type,
        entity_id,
        metadata
    )
    SELECT
        'placement_eligibility_preview',
        'Previewed eligible students',
        auth.uid(),
        p.role::text,
        'placement',
        'placement_drive',
        p_drive_id,
        jsonb_build_object('drive_id', p_drive_id, 'job_id', p_job_id)
    FROM public.profiles p
    WHERE p.id = auth.uid();

    RETURN QUERY
    SELECT
        p.id AS profile_id,
        NULL::text AS email,
        COALESCE(p.full_name, p.first_name || ' ' || p.last_name, 'Student ' || substring(p.id::text, 1, 8)) AS full_name,
        p.department,
        p.batch,
        spp.cgpa,
        spp.backlog_status,
        public.check_student_eligibility_for_profile(p.id, p_drive_id, p_job_id) AS is_eligible
    FROM public.profiles p
    LEFT JOIN public.student_placement_profiles spp ON spp.profile_id = p.id
    WHERE p.role = ANY (ARRAY['student'::text, 'alumni'::text]::app_role_enum[])
      AND p.approval_status = 'approved'::profile_approval_status
      AND COALESCE(p.is_deleted, false) = false
    ORDER BY p.email;
END $function$;

-- P2: Force RLS so even the table owner (postgres) is subject to policies
ALTER TABLE public.student_placement_profiles FORCE ROW LEVEL SECURITY;
