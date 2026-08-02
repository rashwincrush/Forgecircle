-- Gap-closure preamble: legacy schema objects required by the remaining 30 RPCs.
-- Idempotent; safe to re-run.

-- 1. Missing legacy enums used by alumni giving and mentorship RPCs
DO $$
BEGIN
  CREATE TYPE public.alumni_giving_recurring_frequency AS ENUM (
    'weekly', 'monthly', 'quarterly', 'yearly'
  );
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$
BEGIN
  CREATE TYPE public.alumni_giving_recurring_status AS ENUM (
    'active', 'paused', 'cancelled', 'completed'
  );
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$
BEGIN
  CREATE TYPE public.mentorship_request_status AS ENUM (
    'pending', 'accepted', 'rejected', 'cancelled_by_user', 'cancelled_by_system'
  );
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

-- 2. Alumni giving recurring schedules table
CREATE TABLE IF NOT EXISTS public.alumni_giving_recurring_schedules (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  giving_item_id uuid NOT NULL,
  contributor_id uuid NOT NULL,
  amount numeric(12,2) NOT NULL CHECK (amount > 0),
  currency text DEFAULT 'INR' NOT NULL,
  frequency public.alumni_giving_recurring_frequency DEFAULT 'monthly' NOT NULL,
  status public.alumni_giving_recurring_status DEFAULT 'active' NOT NULL,
  start_date timestamptz NOT NULL DEFAULT now(),
  end_date timestamptz,
  next_reminder_date timestamptz,
  last_reminder_date timestamptz,
  reminders_sent integer DEFAULT 0 NOT NULL,
  max_reminders integer DEFAULT 12 NOT NULL,
  last_contribution_id uuid,
  cancelled_at timestamptz,
  cancel_reason text,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  tenant_id uuid DEFAULT public.current_tenant_id() NOT NULL
);

-- Helper used by directory/avatar RPCs
CREATE OR REPLACE FUNCTION public.can_view_profile_avatar(p_user_id uuid)
RETURNS boolean
LANGUAGE plpgsql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
DECLARE
  v_me uuid := auth.uid();
  v_is_admin boolean := false;
  v_target public.profiles%rowtype;
BEGIN
  IF v_me IS NULL THEN
    RETURN false;
  END IF;

  v_is_admin := public.is_admin_like(v_me);

  IF v_is_admin THEN
    RETURN true;
  END IF;

  SELECT * INTO v_target
  FROM public.profiles
  WHERE id = p_user_id;

  IF NOT FOUND THEN
    RETURN false;
  END IF;

  IF v_target.id = v_me THEN
    RETURN true;
  END IF;

  IF COALESCE(v_target.is_deleted, false) THEN
    RETURN false;
  END IF;

  IF COALESCE(v_target.approval_status::text, 'pending') <> 'approved' THEN
    RETURN false;
  END IF;

  IF COALESCE(v_target.is_active, true) = false THEN
    RETURN false;
  END IF;

  IF COALESCE(v_target.show_in_directory, true) = false THEN
    RETURN false;
  END IF;

  IF COALESCE(v_target.is_hidden, false) = true THEN
    RETURN false;
  END IF;

  RETURN true;
END;
$$;

-- 3. Generated columns that bridge V2 canonical column names to legacy RPC names
ALTER TABLE public.profile_views
  ADD COLUMN IF NOT EXISTS viewer_id uuid GENERATED ALWAYS AS (viewer_profile_id) STORED,
  ADD COLUMN IF NOT EXISTS viewed_id uuid GENERATED ALWAYS AS (viewed_profile_id) STORED,
  ADD COLUMN IF NOT EXISTS source text DEFAULT 'directory';

ALTER TABLE public.event_attendees
  ADD COLUMN IF NOT EXISTS attendance_status text GENERATED ALWAYS AS (status) STORED;

ALTER TABLE public.job_applications
  ADD COLUMN IF NOT EXISTS applicant_id uuid GENERATED ALWAYS AS (user_id) STORED,
  ADD COLUMN IF NOT EXISTS rejection_reason text,
  ADD COLUMN IF NOT EXISTS employer_internal_notes text;

ALTER TABLE public.mentorship_sessions
  ADD COLUMN IF NOT EXISTS started_at timestamptz,
  ADD COLUMN IF NOT EXISTS ended_at timestamptz,
  ADD COLUMN IF NOT EXISTS mentor_notes text,
  ADD COLUMN IF NOT EXISTS mentee_notes text,
  ADD COLUMN IF NOT EXISTS goals jsonb;

ALTER TABLE public.mentorship_session_feedback
  ADD COLUMN IF NOT EXISTS feedback_text text GENERATED ALWAYS AS (comment) STORED;

ALTER TABLE public.tenants
  ADD COLUMN IF NOT EXISTS settings jsonb DEFAULT '{}'::jsonb;

-- 4. Public directory/mentor views used by directory and job-applicant RPCs
CREATE OR REPLACE VIEW public.directory_profiles_public AS
SELECT
    p.id,
    p.first_name,
    p.last_name,
    p.full_name,
    p.graduation_year,
    p.degree_program,
    NULL::text AS department,
    p.current_job_title,
    p.company_name,
    p.location,
    p.location AS location_city,
    NULL::text AS location_country,
    p.avatar_url,
    p.role::text AS role,
    NULL::public.profile_approval_status AS approval_status,
    NULL::boolean AS is_active,
    NULL::boolean AS is_deleted,
    NULL::boolean AS show_in_directory,
    COALESCE(p.graduation_year, p.expected_graduation_year) AS batch_year,
    p.about,
    NULL::jsonb AS education,
    NULL::jsonb AS work_experience,
    NULL::jsonb AS skills,
    '[]'::jsonb AS achievements,
    NULL::jsonb AS interests,
    NULL::text[] AS languages,
    p.degree_code,
    p.department_id,
    NULL::text AS cover_image,
    NULL::boolean AS is_verified,
    p.created_at,
    p.updated_at
FROM public.profiles p
WHERE p.is_active = true
  AND p.is_deleted = false
  AND p.show_in_directory = true
  AND p.approval_status = 'approved'
  AND p.role::text <> 'employer';

REVOKE ALL ON public.directory_profiles_public FROM PUBLIC, anon;
GRANT SELECT ON public.directory_profiles_public TO authenticated;

CREATE OR REPLACE VIEW public.v_mentors_public AS
SELECT
    m.id,
    m.user_id,
    m.status,
    m.expertise,
    m.mentoring_experience_years,
    m.max_mentees,
    m.created_at,
    m.updated_at,
    m.mentoring_capacity_hours_per_month,
    m.mentoring_preferences,
    m.mentoring_statement,
    m.mentoring_experience_description,
    m.visibility_consent,
    p.full_name,
    p.avatar_url,
    p.location,
    p.approval_status,
    p.is_available_for_mentorship,
    COALESCE(p.current_job_title, p.headline) AS title,
    p.company_name AS organization,
    0::int AS current_mentees_count
FROM public.mentors m
JOIN public.profiles p ON p.id = m.user_id
WHERE m.status = 'approved' AND p.approval_status = 'approved' AND m.visibility_consent = true;
