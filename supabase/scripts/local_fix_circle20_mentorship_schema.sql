-- Local compatibility schema for CIRCLE-20 Mentorship Program.
-- Renames the unused V2 mentorship tables out of the way and creates legacy
-- tables/views that the existing frontend expects. Applies only to local dev DB.

BEGIN;

-- ============================================================================
-- 1. Rename the empty V2 mentorship tables so the legacy names are free.
--    These tables had zero local data, so this is safe and reversible.
-- ============================================================================
ALTER TABLE IF EXISTS public.mentor_availability      RENAME TO v2_mentor_availability;
ALTER TABLE IF EXISTS public.mentor_calendar_auth     RENAME TO v2_mentor_calendar_auth;
ALTER TABLE IF EXISTS public.mentee_profiles          RENAME TO v2_mentee_profiles;
ALTER TABLE IF EXISTS public.mentor_profiles          RENAME TO v2_mentor_profiles;
ALTER TABLE IF EXISTS public.mentorship_appointments  RENAME TO v2_mentorship_appointments;
ALTER TABLE IF EXISTS public.mentorship_feedback      RENAME TO v2_mentorship_feedback;
ALTER TABLE IF EXISTS public.mentorship_goals         RENAME TO v2_mentorship_goals;
ALTER TABLE IF EXISTS public.mentorship_messages      RENAME TO v2_mentorship_messages;
ALTER TABLE IF EXISTS public.mentorship_plans         RENAME TO v2_mentorship_plans;
ALTER TABLE IF EXISTS public.mentorship_progress      RENAME TO v2_mentorship_progress;
ALTER TABLE IF EXISTS public.mentorship_relationships RENAME TO v2_mentorship_relationships;
ALTER TABLE IF EXISTS public.mentorship_requests      RENAME TO v2_mentorship_requests;
ALTER TABLE IF EXISTS public.mentorship_session_feedback RENAME TO v2_mentorship_session_feedback;
ALTER TABLE IF EXISTS public.mentorship_sessions      RENAME TO v2_mentorship_sessions;
ALTER TABLE IF EXISTS public.mentorships              RENAME TO v2_mentorships;

-- ============================================================================
-- 2. Mentors
-- ============================================================================
CREATE TABLE IF NOT EXISTS public.mentors (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id uuid UNIQUE NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    status text NOT NULL DEFAULT 'pending',
    expertise text[] DEFAULT '{}',
    mentoring_experience_years integer,
    max_mentees integer DEFAULT 5,
    created_at timestamptz DEFAULT now(),
    updated_at timestamptz DEFAULT now(),
    mentoring_capacity_hours_per_month integer,
    mentoring_preferences jsonb DEFAULT '{}',
    mentoring_statement text,
    mentoring_experience_description text,
    visibility_consent boolean NOT NULL DEFAULT true,
    tenant_id uuid NOT NULL DEFAULT public.current_tenant_id(),
    CONSTRAINT mentors_status_check CHECK (status IN ('pending','approved','rejected'))
);

ALTER TABLE public.mentors ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.mentors FORCE ROW LEVEL SECURITY;

CREATE INDEX IF NOT EXISTS idx_mentors_user_id ON public.mentors(user_id);
CREATE INDEX IF NOT EXISTS idx_mentors_status ON public.mentors(status);
CREATE INDEX IF NOT EXISTS idx_mentors_tenant_id ON public.mentors(tenant_id);

DROP POLICY IF EXISTS mentors_tenant_isolation ON public.mentors;
CREATE POLICY mentors_tenant_isolation ON public.mentors
  AS RESTRICTIVE FOR ALL TO authenticated
  USING (tenant_id = public.current_tenant_id())
  WITH CHECK (tenant_id = public.current_tenant_id());

DROP POLICY IF EXISTS mentors_select ON public.mentors;
CREATE POLICY mentors_select ON public.mentors
  FOR SELECT TO authenticated USING (true);

DROP POLICY IF EXISTS mentors_self_write ON public.mentors;
CREATE POLICY mentors_self_write ON public.mentors
  FOR ALL TO authenticated
  USING (user_id = auth.uid() OR public.is_admin_like(auth.uid()))
  WITH CHECK (user_id = auth.uid() OR public.is_admin_like(auth.uid()));

REVOKE ALL ON public.mentors FROM PUBLIC, anon;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.mentors TO authenticated;

-- ============================================================================
-- 3. Mentees
-- ============================================================================
CREATE TABLE IF NOT EXISTS public.mentees (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id uuid UNIQUE NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    status text NOT NULL DEFAULT 'pending',
    career_goals text,
    preferred_industry text[] DEFAULT '{}',
    created_at timestamptz DEFAULT now(),
    updated_at timestamptz DEFAULT now(),
    tenant_id uuid NOT NULL DEFAULT public.current_tenant_id(),
    CONSTRAINT mentees_status_check CHECK (status IN ('pending','active','inactive'))
);

ALTER TABLE public.mentees ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.mentees FORCE ROW LEVEL SECURITY;

CREATE INDEX IF NOT EXISTS idx_mentees_user_id ON public.mentees(user_id);
CREATE INDEX IF NOT EXISTS idx_mentees_tenant_id ON public.mentees(tenant_id);

DROP POLICY IF EXISTS mentees_tenant_isolation ON public.mentees;
CREATE POLICY mentees_tenant_isolation ON public.mentees
  AS RESTRICTIVE FOR ALL TO authenticated
  USING (tenant_id = public.current_tenant_id())
  WITH CHECK (tenant_id = public.current_tenant_id());

DROP POLICY IF EXISTS mentees_self_write ON public.mentees;
CREATE POLICY mentees_self_write ON public.mentees
  FOR ALL TO authenticated
  USING (user_id = auth.uid() OR public.is_admin_like(auth.uid()))
  WITH CHECK (user_id = auth.uid() OR public.is_admin_like(auth.uid()));

REVOKE ALL ON public.mentees FROM PUBLIC, anon;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.mentees TO authenticated;

-- ============================================================================
-- 4. Mentorship requests
-- ============================================================================
CREATE TABLE IF NOT EXISTS public.mentorship_requests (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    mentor_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    mentee_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    status text NOT NULL DEFAULT 'pending',
    message text,
    goals text,
    is_video_session_scheduled boolean NOT NULL DEFAULT false,
    scheduled_start_time timestamptz,
    scheduled_end_time timestamptz,
    video_meeting_link text,
    response_reason text,
    response_at timestamptz,
    responded_by uuid REFERENCES public.profiles(id) ON DELETE SET NULL,
    relationship_id uuid,
    created_at timestamptz DEFAULT now(),
    updated_at timestamptz DEFAULT now(),
    tenant_id uuid NOT NULL DEFAULT public.current_tenant_id(),
    CONSTRAINT mentorship_requests_status_check CHECK (status IN ('pending','accepted','rejected','cancelled')),
    CONSTRAINT mentorship_requests_no_self_request CHECK (mentor_id <> mentee_id),
    CONSTRAINT mentorship_requests_end_after_start CHECK (scheduled_end_time IS NULL OR scheduled_start_time IS NULL OR scheduled_end_time > scheduled_start_time)
);

ALTER TABLE public.mentorship_requests ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.mentorship_requests FORCE ROW LEVEL SECURITY;

CREATE INDEX IF NOT EXISTS idx_mentorship_requests_mentor_id ON public.mentorship_requests(mentor_id);
CREATE INDEX IF NOT EXISTS idx_mentorship_requests_mentee_id ON public.mentorship_requests(mentee_id);
CREATE INDEX IF NOT EXISTS idx_mentorship_requests_status ON public.mentorship_requests(status);
CREATE INDEX IF NOT EXISTS idx_mentorship_requests_scheduled ON public.mentorship_requests(scheduled_start_time, scheduled_end_time) WHERE is_video_session_scheduled = true;
CREATE INDEX IF NOT EXISTS idx_mentorship_requests_tenant_id ON public.mentorship_requests(tenant_id);

DROP POLICY IF EXISTS mentorship_requests_tenant_isolation ON public.mentorship_requests;
CREATE POLICY mentorship_requests_tenant_isolation ON public.mentorship_requests
  AS RESTRICTIVE FOR ALL TO authenticated
  USING (tenant_id = public.current_tenant_id())
  WITH CHECK (tenant_id = public.current_tenant_id());

DROP POLICY IF EXISTS mentorship_requests_participants ON public.mentorship_requests;
CREATE POLICY mentorship_requests_participants ON public.mentorship_requests
  FOR ALL TO authenticated
  USING (mentor_id = auth.uid() OR mentee_id = auth.uid() OR public.is_admin_like(auth.uid()))
  WITH CHECK (mentor_id = auth.uid() OR mentee_id = auth.uid() OR public.is_admin_like(auth.uid()));

REVOKE ALL ON public.mentorship_requests FROM PUBLIC, anon;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.mentorship_requests TO authenticated;

-- ============================================================================
-- 5. Mentorship relationships
-- ============================================================================
CREATE TABLE IF NOT EXISTS public.mentorship_relationships (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    program_id uuid,
    mentor_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    mentee_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    status text NOT NULL DEFAULT 'active',
    created_at timestamptz DEFAULT now(),
    updated_at timestamptz DEFAULT now(),
    start_date timestamptz DEFAULT now(),
    end_date timestamptz,
    dm_thread_id uuid,
    mentorship_request_id uuid REFERENCES public.mentorship_requests(id) ON DELETE SET NULL,
    goals jsonb DEFAULT '[]'::jsonb,
    progress_percentage integer DEFAULT 0,
    mentor_feedback text,
    mentee_feedback text,
    completion_date timestamptz,
    end_reason text,
    is_deleted boolean NOT NULL DEFAULT false,
    tenant_id uuid NOT NULL DEFAULT public.current_tenant_id(),
    CONSTRAINT mentorship_relationships_status_allowed CHECK (status IN ('active','completed','terminated','terminated_by_user','terminated_by_system')),
    CONSTRAINT mentorship_relationships_progress_check CHECK (progress_percentage BETWEEN 0 AND 100),
    CONSTRAINT mentorship_relationships_no_self CHECK (mentor_id <> mentee_id),
    CONSTRAINT mentorship_relationships_end_after_start CHECK (end_date IS NULL OR end_date > start_date)
);

ALTER TABLE public.mentorship_relationships ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.mentorship_relationships FORCE ROW LEVEL SECURITY;

CREATE INDEX IF NOT EXISTS idx_mentorship_relationships_mentor_id ON public.mentorship_relationships(mentor_id);
CREATE INDEX IF NOT EXISTS idx_mentorship_relationships_mentee_id ON public.mentorship_relationships(mentee_id);
CREATE INDEX IF NOT EXISTS idx_mentorship_relationships_status ON public.mentorship_relationships(status);
CREATE INDEX IF NOT EXISTS idx_mentorship_relationships_tenant_id ON public.mentorship_relationships(tenant_id);

DROP POLICY IF EXISTS mentorship_relationships_tenant_isolation ON public.mentorship_relationships;
CREATE POLICY mentorship_relationships_tenant_isolation ON public.mentorship_relationships
  AS RESTRICTIVE FOR ALL TO authenticated
  USING (tenant_id = public.current_tenant_id())
  WITH CHECK (tenant_id = public.current_tenant_id());

DROP POLICY IF EXISTS mentorship_relationships_participants ON public.mentorship_relationships;
CREATE POLICY mentorship_relationships_participants ON public.mentorship_relationships
  FOR ALL TO authenticated
  USING (mentor_id = auth.uid() OR mentee_id = auth.uid() OR public.is_admin_like(auth.uid()))
  WITH CHECK (mentor_id = auth.uid() OR mentee_id = auth.uid() OR public.is_admin_like(auth.uid()));

REVOKE ALL ON public.mentorship_relationships FROM PUBLIC, anon;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.mentorship_relationships TO authenticated;

-- ============================================================================
-- 6. Mentorship sessions
-- ============================================================================
CREATE TABLE IF NOT EXISTS public.mentorship_sessions (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    relationship_id uuid NOT NULL REFERENCES public.mentorship_relationships(id) ON DELETE CASCADE,
    session_date timestamptz DEFAULT now(),
    duration_minutes integer,
    topics_covered text[] DEFAULT '{}',
    mentee_notes text,
    mentor_notes text,
    outcome text,
    rating integer CHECK (rating IS NULL OR rating BETWEEN 1 AND 5),
    created_by uuid REFERENCES public.profiles(id) ON DELETE SET NULL,
    created_at timestamptz DEFAULT now(),
    updated_at timestamptz DEFAULT now(),
    tenant_id uuid NOT NULL DEFAULT public.current_tenant_id()
);

ALTER TABLE public.mentorship_sessions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.mentorship_sessions FORCE ROW LEVEL SECURITY;

CREATE INDEX IF NOT EXISTS idx_mentorship_sessions_relationship_id ON public.mentorship_sessions(relationship_id);
CREATE INDEX IF NOT EXISTS idx_mentorship_sessions_tenant_id ON public.mentorship_sessions(tenant_id);

DROP POLICY IF EXISTS mentorship_sessions_tenant_isolation ON public.mentorship_sessions;
CREATE POLICY mentorship_sessions_tenant_isolation ON public.mentorship_sessions
  AS RESTRICTIVE FOR ALL TO authenticated
  USING (tenant_id = public.current_tenant_id())
  WITH CHECK (tenant_id = public.current_tenant_id());

DROP POLICY IF EXISTS mentorship_sessions_relationship_access ON public.mentorship_sessions;
CREATE POLICY mentorship_sessions_relationship_access ON public.mentorship_sessions
  FOR ALL TO authenticated
  USING (EXISTS (SELECT 1 FROM public.mentorship_relationships r WHERE r.id = relationship_id AND (r.mentor_id = auth.uid() OR r.mentee_id = auth.uid() OR public.is_admin_like(auth.uid()))))
  WITH CHECK (EXISTS (SELECT 1 FROM public.mentorship_relationships r WHERE r.id = relationship_id AND (r.mentor_id = auth.uid() OR r.mentee_id = auth.uid() OR public.is_admin_like(auth.uid()))));

REVOKE ALL ON public.mentorship_sessions FROM PUBLIC, anon;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.mentorship_sessions TO authenticated;

-- ============================================================================
-- 7. Views used by frontend
-- ============================================================================

-- Public mentor directory view
DROP VIEW IF EXISTS public.v_mentors_public;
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
    (SELECT count(*)::int FROM public.mentorship_relationships r WHERE r.mentor_id = m.user_id AND r.status = 'active') AS current_mentees_count
FROM public.mentors m
JOIN public.profiles p ON p.id = m.user_id
WHERE m.status = 'approved' AND p.approval_status = 'approved' AND m.visibility_consent = true;

ALTER VIEW public.v_mentors_public OWNER TO postgres;

-- Requests visible to the current user
DROP VIEW IF EXISTS public.v_my_mentorship_requests;
CREATE OR REPLACE VIEW public.v_my_mentorship_requests AS
SELECT
    r.id,
    r.mentor_id,
    r.mentee_id,
    r.status,
    r.message,
    r.goals,
    r.created_at,
    r.updated_at,
    r.relationship_id,
    r.is_video_session_scheduled,
    r.scheduled_start_time,
    r.scheduled_end_time,
    r.video_meeting_link,
    r.response_reason,
    pm.full_name AS mentor_full_name,
    pm.avatar_url AS mentor_avatar,
    pe.full_name AS mentee_full_name,
    pe.avatar_url AS mentee_avatar
FROM public.mentorship_requests r
JOIN public.profiles pm ON pm.id = r.mentor_id
JOIN public.profiles pe ON pe.id = r.mentee_id
WHERE r.tenant_id = public.current_tenant_id()
  AND (r.mentor_id = auth.uid() OR r.mentee_id = auth.uid() OR public.is_admin_like(auth.uid()));

ALTER VIEW public.v_my_mentorship_requests OWNER TO postgres;

-- Relationships visible to the current user
DROP VIEW IF EXISTS public.v_my_mentorship_relationships;
CREATE OR REPLACE VIEW public.v_my_mentorship_relationships AS
SELECT
    r.id,
    r.program_id,
    r.mentor_id,
    r.mentee_id,
    r.status,
    r.created_at,
    r.updated_at,
    r.start_date,
    r.end_date,
    r.dm_thread_id,
    r.mentorship_request_id,
    r.goals,
    r.progress_percentage,
    r.mentor_feedback,
    r.mentee_feedback,
    r.end_reason,
    pm.full_name AS mentor_full_name,
    pm.avatar_url AS mentor_avatar,
    pe.full_name AS mentee_full_name,
    pe.avatar_url AS mentee_avatar
FROM public.mentorship_relationships r
JOIN public.profiles pm ON pm.id = r.mentor_id
JOIN public.profiles pe ON pe.id = r.mentee_id
WHERE r.tenant_id = public.current_tenant_id()
  AND (r.mentor_id = auth.uid() OR r.mentee_id = auth.uid() OR public.is_admin_like(auth.uid()));

ALTER VIEW public.v_my_mentorship_relationships OWNER TO postgres;

COMMIT;
