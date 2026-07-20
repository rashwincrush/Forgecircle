-- CIRCLE-20 Mentorship Program — Deep local compatibility patch
-- Fills missing child-workflow tables/views/RPCs so every mentorship tab
-- (discover, requests, my-mentorship, sessions, plans, appointments, programs,
-- admin approvals, become-mentor/mentee) loads and functions end-to-end.
-- Applies to local dev DB only.

BEGIN;

-- ============================================================================
-- 1. Core feature flags
-- ============================================================================
INSERT INTO public.feature_flags (key, enabled, description)
VALUES ('mentorship_enabled', true, ''),
       ('mentor_match_ai_enabled', true, '')
ON CONFLICT (key) DO UPDATE SET enabled = true;

-- ============================================================================
-- 2. Mentorship plans (Sessions > Plans sub-tab)
-- ============================================================================
CREATE TABLE IF NOT EXISTS public.mentorship_plans (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    mentor_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    mentee_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    plan jsonb NOT NULL DEFAULT '{}'::jsonb,
    status text NOT NULL DEFAULT 'pending_acceptance'::text,
    created_by uuid REFERENCES public.profiles(id) ON DELETE SET NULL,
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone DEFAULT now(),
    tenant_id uuid DEFAULT COALESCE(public.current_tenant_id(), '00000000-0000-0000-0000-000000000001'::uuid) NOT NULL,
    PRIMARY KEY (id),
    CONSTRAINT mentorship_plans_status_check CHECK (status = ANY(ARRAY['pending_acceptance','active','completed','declined']))
);

CREATE INDEX IF NOT EXISTS idx_mentorship_plans_mentor_id ON public.mentorship_plans(mentor_id);
CREATE INDEX IF NOT EXISTS idx_mentorship_plans_mentee_id ON public.mentorship_plans(mentee_id);
CREATE INDEX IF NOT EXISTS idx_mentorship_plans_status ON public.mentorship_plans(status);
CREATE INDEX IF NOT EXISTS idx_mentorship_plans_tenant_id ON public.mentorship_plans(tenant_id);

ALTER TABLE public.mentorship_plans ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.mentorship_plans FORCE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS mentorship_plans_tenant_isolation ON public.mentorship_plans;
CREATE POLICY mentorship_plans_tenant_isolation ON public.mentorship_plans
  AS RESTRICTIVE FOR ALL TO authenticated
  USING (tenant_id = public.current_tenant_id())
  WITH CHECK (tenant_id = public.current_tenant_id());

DROP POLICY IF EXISTS mentorship_plans_participants ON public.mentorship_plans;
CREATE POLICY mentorship_plans_participants ON public.mentorship_plans
  FOR ALL TO authenticated
  USING (mentor_id = auth.uid() OR mentee_id = auth.uid() OR public.is_admin_like(auth.uid()))
  WITH CHECK (mentor_id = auth.uid() OR mentee_id = auth.uid() OR public.is_admin_like(auth.uid()));

REVOKE ALL ON public.mentorship_plans FROM PUBLIC, anon;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.mentorship_plans TO authenticated;

-- ============================================================================
-- 3. Mentee profiles (Become a mentee form)
-- ============================================================================
DROP VIEW IF EXISTS public.mentee_profiles CASCADE;
DROP TABLE IF EXISTS public.v2_mentee_profiles CASCADE;

CREATE TABLE IF NOT EXISTS public.mentee_profiles (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    career_direction text,
    career_goals text,
    areas_seeking_mentorship text[] DEFAULT '{}'::text[],
    specific_skills_to_develop text[] DEFAULT '{}'::text[],
    areas_to_excel_in text[] DEFAULT '{}'::text[],
    preferred_mentor_characteristics text,
    time_commitment_available integer,
    preferred_communication_method text,
    statement_of_expectations text,
    help_needed text,
    mentor_visibility_consent boolean DEFAULT false NOT NULL,
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone DEFAULT now(),
    tenant_id uuid DEFAULT COALESCE(public.current_tenant_id(), '00000000-0000-0000-0000-000000000001'::uuid) NOT NULL,
    PRIMARY KEY (id),
    CONSTRAINT mentee_profiles_user_id_key UNIQUE (user_id)
);

CREATE INDEX IF NOT EXISTS idx_mentee_profiles_user_id ON public.mentee_profiles(user_id);
CREATE INDEX IF NOT EXISTS idx_mentee_profiles_tenant_id ON public.mentee_profiles(tenant_id);

ALTER TABLE public.mentee_profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.mentee_profiles FORCE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS mentee_profiles_tenant_isolation ON public.mentee_profiles;
CREATE POLICY mentee_profiles_tenant_isolation ON public.mentee_profiles
  AS RESTRICTIVE FOR ALL TO authenticated
  USING (tenant_id = public.current_tenant_id())
  WITH CHECK (tenant_id = public.current_tenant_id());

DROP POLICY IF EXISTS mentee_profiles_own ON public.mentee_profiles;
CREATE POLICY mentee_profiles_own ON public.mentee_profiles
  FOR ALL TO authenticated
  USING (user_id = auth.uid() OR public.is_admin_like(auth.uid()))
  WITH CHECK (user_id = auth.uid() OR public.is_admin_like(auth.uid()));

REVOKE ALL ON public.mentee_profiles FROM PUBLIC, anon;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.mentee_profiles TO authenticated;

-- Sync mentee_status on profiles and mentees table when a mentee profile is saved
CREATE OR REPLACE FUNCTION public.trg_sync_mentee_profile()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  -- Mark profile as an approved mentee
  UPDATE public.profiles
     SET mentee_status = 'approved',
         updated_at = now()
   WHERE id = NEW.user_id;

  -- Upsert into canonical mentees table
  INSERT INTO public.mentees (user_id, status, career_goals, preferred_industry, tenant_id)
  VALUES (NEW.user_id, 'active', NEW.career_goals, NEW.areas_seeking_mentorship, NEW.tenant_id)
  ON CONFLICT (user_id) DO UPDATE
  SET status = 'active',
      career_goals = EXCLUDED.career_goals,
      preferred_industry = EXCLUDED.preferred_industry,
      updated_at = now();

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS sync_mentee_profile ON public.mentee_profiles;
CREATE TRIGGER sync_mentee_profile
  AFTER INSERT OR UPDATE ON public.mentee_profiles
  FOR EACH ROW EXECUTE FUNCTION public.trg_sync_mentee_profile();

-- ============================================================================
-- 4. Mentor availability + appointments (Sessions > Appointments sub-tab)
-- ============================================================================
CREATE TABLE IF NOT EXISTS public.mentor_availability (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    mentor_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    start_time timestamp with time zone NOT NULL,
    end_time timestamp with time zone NOT NULL,
    status text NOT NULL DEFAULT 'open'::text,
    notes text,
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone DEFAULT now(),
    tenant_id uuid DEFAULT COALESCE(public.current_tenant_id(), '00000000-0000-0000-0000-000000000001'::uuid) NOT NULL,
    PRIMARY KEY (id),
    CONSTRAINT mentor_availability_status_check CHECK (status = ANY(ARRAY['open','booked'])),
    CONSTRAINT mentor_availability_end_after_start CHECK (end_time > start_time)
);

CREATE INDEX IF NOT EXISTS idx_mentor_availability_mentor_id ON public.mentor_availability(mentor_id);
CREATE INDEX IF NOT EXISTS idx_mentor_availability_status_time ON public.mentor_availability(mentor_id, status, start_time);
CREATE INDEX IF NOT EXISTS idx_mentor_availability_tenant_id ON public.mentor_availability(tenant_id);

ALTER TABLE public.mentor_availability ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.mentor_availability FORCE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS mentor_availability_tenant_isolation ON public.mentor_availability;
CREATE POLICY mentor_availability_tenant_isolation ON public.mentor_availability
  AS RESTRICTIVE FOR ALL TO authenticated
  USING (tenant_id = public.current_tenant_id())
  WITH CHECK (tenant_id = public.current_tenant_id());

DROP POLICY IF EXISTS mentor_availability_participants ON public.mentor_availability;
CREATE POLICY mentor_availability_participants ON public.mentor_availability
  FOR ALL TO authenticated
  USING (
    mentor_id = auth.uid()
    OR public.is_admin_like(auth.uid())
    OR EXISTS (
      SELECT 1 FROM public.mentorship_relationships r
      WHERE r.mentor_id = mentor_availability.mentor_id
        AND r.mentee_id = auth.uid()
        AND r.status = 'active'
    )
  )
  WITH CHECK (
    mentor_id = auth.uid()
    OR public.is_admin_like(auth.uid())
  );

REVOKE ALL ON public.mentor_availability FROM PUBLIC, anon;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.mentor_availability TO authenticated;

CREATE TABLE IF NOT EXISTS public.mentorship_appointments (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    availability_id uuid REFERENCES public.mentor_availability(id) ON DELETE SET NULL,
    mentee_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    topic text,
    notes text,
    status text NOT NULL DEFAULT 'scheduled'::text,
    meeting_url text,
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone DEFAULT now(),
    tenant_id uuid DEFAULT COALESCE(public.current_tenant_id(), '00000000-0000-0000-0000-000000000001'::uuid) NOT NULL,
    PRIMARY KEY (id),
    CONSTRAINT mentorship_appointments_status_check CHECK (status = ANY(ARRAY['scheduled','completed','cancelled','no_show']))
);

CREATE INDEX IF NOT EXISTS idx_mentorship_appointments_availability_id ON public.mentorship_appointments(availability_id);
CREATE INDEX IF NOT EXISTS idx_mentorship_appointments_mentee_id ON public.mentorship_appointments(mentee_id);
CREATE INDEX IF NOT EXISTS idx_mentorship_appointments_status ON public.mentorship_appointments(status);
CREATE INDEX IF NOT EXISTS idx_mentorship_appointments_tenant_id ON public.mentorship_appointments(tenant_id);

ALTER TABLE public.mentorship_appointments ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.mentorship_appointments FORCE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS mentorship_appointments_tenant_isolation ON public.mentorship_appointments;
CREATE POLICY mentorship_appointments_tenant_isolation ON public.mentorship_appointments
  AS RESTRICTIVE FOR ALL TO authenticated
  USING (tenant_id = public.current_tenant_id())
  WITH CHECK (tenant_id = public.current_tenant_id());

DROP POLICY IF EXISTS mentorship_appointments_participants ON public.mentorship_appointments;
CREATE POLICY mentorship_appointments_participants ON public.mentorship_appointments
  FOR ALL TO authenticated
  USING (
    mentee_id = auth.uid()
    OR public.is_admin_like(auth.uid())
    OR EXISTS (
      SELECT 1 FROM public.mentor_availability ma
      WHERE ma.id = mentorship_appointments.availability_id
        AND ma.mentor_id = auth.uid()
    )
  )
  WITH CHECK (
    mentee_id = auth.uid()
    OR public.is_admin_like(auth.uid())
  );

REVOKE ALL ON public.mentorship_appointments FROM PUBLIC, anon;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.mentorship_appointments TO authenticated;

-- ============================================================================
-- 5. Mentorship programs — make the panel columns line up
-- ============================================================================
ALTER TABLE public.mentorship_programs
  ADD COLUMN IF NOT EXISTS title text,
  ADD COLUMN IF NOT EXISTS start_date timestamp with time zone,
  ADD COLUMN IF NOT EXISTS end_date timestamp with time zone;

-- Backfill title from existing name values
UPDATE public.mentorship_programs SET title = COALESCE(title, name) WHERE title IS NULL;

-- Keep the existing `name` column populated when the UI sends `title`
CREATE OR REPLACE FUNCTION public.trg_mentorship_programs_name_sync()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  IF NEW.name IS NULL AND NEW.title IS NOT NULL THEN
    NEW.name := NEW.title;
  END IF;
  IF NEW.title IS NULL AND NEW.name IS NOT NULL THEN
    NEW.title := NEW.name;
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS mentorship_programs_name_sync ON public.mentorship_programs;
CREATE TRIGGER mentorship_programs_name_sync
  BEFORE INSERT OR UPDATE ON public.mentorship_programs
  FOR EACH ROW EXECUTE FUNCTION public.trg_mentorship_programs_name_sync();

-- Allow approved mentors and admins to create/edit programs while keeping
-- reads open to authenticated users.
DROP POLICY IF EXISTS mentorship_programs_select ON public.mentorship_programs;
DROP POLICY IF EXISTS mentorship_programs_insert ON public.mentorship_programs;
DROP POLICY IF EXISTS mentorship_programs_update ON public.mentorship_programs;
DROP POLICY IF EXISTS mentorship_programs_delete ON public.mentorship_programs;

CREATE POLICY mentorship_programs_select ON public.mentorship_programs
  FOR SELECT TO authenticated
  USING (tenant_id = public.current_tenant_id());

CREATE POLICY mentorship_programs_write ON public.mentorship_programs
  FOR ALL TO authenticated
  USING (
    tenant_id = public.current_tenant_id()
    AND (public.is_admin_like(auth.uid())
         OR EXISTS (
           SELECT 1 FROM public.mentors m
           WHERE m.user_id = auth.uid() AND m.status = 'approved'
         )
         OR created_by = auth.uid())
  )
  WITH CHECK (
    tenant_id = public.current_tenant_id()
    AND (public.is_admin_like(auth.uid())
         OR EXISTS (
           SELECT 1 FROM public.mentors m
           WHERE m.user_id = auth.uid() AND m.status = 'approved'
         ))
  );

ALTER TABLE public.mentorship_programs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.mentorship_programs FORCE ROW LEVEL SECURITY;

-- ============================================================================
-- 6. Fix mentorship relationship view + add name/session aliases
-- ============================================================================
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
    r.is_deleted,
    pm.full_name AS mentor_full_name,
    pm.full_name AS mentor_name,
    pm.avatar_url AS mentor_avatar,
    pe.full_name AS mentee_full_name,
    pe.full_name AS mentee_name,
    pe.avatar_url AS mentee_avatar,
    (r.dm_thread_id IS NOT NULL) AS has_messages,
    req.is_video_session_scheduled,
    req.scheduled_start_time,
    req.scheduled_end_time,
    req.video_meeting_link
FROM public.mentorship_relationships r
JOIN public.profiles pm ON pm.id = r.mentor_id
JOIN public.profiles pe ON pe.id = r.mentee_id
LEFT JOIN public.mentorship_requests req ON req.id = r.mentorship_request_id
WHERE r.tenant_id = public.current_tenant_id()
  AND r.is_deleted = false
  AND (r.mentor_id = auth.uid() OR r.mentee_id = auth.uid() OR public.is_admin_like(auth.uid()));

ALTER VIEW public.v_my_mentorship_relationships OWNER TO postgres;

-- ============================================================================
-- 7. Create the missing mentor-facing dashboard view
-- ============================================================================
DROP VIEW IF EXISTS public.v_my_mentorship_dashboard;
CREATE OR REPLACE VIEW public.v_my_mentorship_dashboard AS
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
    pe.full_name AS mentee_name,
    pe.avatar_url AS mentee_avatar
FROM public.mentorship_requests r
JOIN public.profiles pm ON pm.id = r.mentor_id
JOIN public.profiles pe ON pe.id = r.mentee_id
WHERE r.tenant_id = public.current_tenant_id()
  AND (r.mentor_id = auth.uid() OR public.is_admin_like(auth.uid()));

ALTER VIEW public.v_my_mentorship_dashboard OWNER TO postgres;

-- ============================================================================
-- 8. save_mentor_profile must keep profiles.* mentor flags in sync
-- ============================================================================
CREATE OR REPLACE FUNCTION public.save_mentor_profile(
    p_mentoring_capacity_hours_per_month integer DEFAULT NULL,
    p_expertise text[] DEFAULT '{}',
    p_mentoring_preferences jsonb DEFAULT '{}'::jsonb,
    p_mentoring_experience_years integer DEFAULT NULL,
    p_mentoring_statement text DEFAULT NULL,
    p_max_mentees integer DEFAULT NULL,
    p_mentoring_experience_description text DEFAULT NULL
)
RETURNS public.mentors
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    v_user_id uuid := auth.uid();
    v_role text;
    v_status text;
    v_row public.mentors;
BEGIN
    IF v_user_id IS NULL THEN
        RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000';
    END IF;

    SELECT role INTO v_role FROM public.profiles WHERE id = v_user_id;

    IF v_role IN ('admin', 'super_admin') THEN
        v_status := 'approved';
    ELSE
        v_status := 'pending';
    END IF;

    INSERT INTO public.mentors (
        user_id,
        status,
        expertise,
        mentoring_experience_years,
        max_mentees,
        mentoring_capacity_hours_per_month,
        mentoring_preferences,
        mentoring_statement,
        mentoring_experience_description
    ) VALUES (
        v_user_id,
        v_status,
        COALESCE(p_expertise, '{}'),
        p_mentoring_experience_years,
        COALESCE(p_max_mentees, 5),
        p_mentoring_capacity_hours_per_month,
        COALESCE(p_mentoring_preferences, '{}'),
        p_mentoring_statement,
        p_mentoring_experience_description
    )
    ON CONFLICT (user_id) DO UPDATE SET
        status = EXCLUDED.status,
        expertise = EXCLUDED.expertise,
        mentoring_experience_years = EXCLUDED.mentoring_experience_years,
        max_mentees = EXCLUDED.max_mentees,
        mentoring_capacity_hours_per_month = EXCLUDED.mentoring_capacity_hours_per_month,
        mentoring_preferences = EXCLUDED.mentoring_preferences,
        mentoring_statement = EXCLUDED.mentoring_statement,
        mentoring_experience_description = EXCLUDED.mentoring_experience_description,
        updated_at = now()
    RETURNING * INTO v_row;

    UPDATE public.profiles
       SET is_available_for_mentorship = true,
           is_mentor = true,
           mentor_status = v_status,
           updated_at = now()
     WHERE id = v_user_id;

    RETURN v_row;
END;
$$;

-- ============================================================================
-- 9. Manifest RPC aliases (scanner expects these exact names)
-- ============================================================================
CREATE OR REPLACE FUNCTION public.request_mentor(
    p_mentor_id uuid,
    p_message text DEFAULT NULL,
    p_goals text DEFAULT NULL
) RETURNS public.mentorship_requests
LANGUAGE sql
SECURITY DEFINER
SET search_path = public
AS $$
    SELECT public.mentorship_request_create(p_mentor_id, p_message, p_goals);
$$;

CREATE OR REPLACE FUNCTION public.accept_mentorship(
    p_request_id uuid,
    p_reason text DEFAULT NULL
) RETURNS public.mentorship_requests
LANGUAGE sql
SECURITY DEFINER
SET search_path = public
AS $$
    SELECT public.mentorship_request_respond_v2(p_request_id, 'accepted', p_reason);
$$;

CREATE OR REPLACE FUNCTION public.schedule_session(
    p_mentorship_request_id uuid,
    p_scheduled_start_time timestamp with time zone,
    p_scheduled_end_time timestamp with time zone,
    p_timezone text DEFAULT 'Asia/Kolkata',
    p_meeting_url text DEFAULT NULL,
    p_session_notes text DEFAULT NULL,
    p_duration_minutes integer DEFAULT NULL
) RETURNS public.mentorship_requests
LANGUAGE sql
SECURITY DEFINER
SET search_path = public
AS $$
    SELECT public.schedule_mentorship_video_session(
        p_mentorship_request_id,
        p_scheduled_start_time,
        p_scheduled_end_time,
        p_timezone,
        p_meeting_url,
        p_session_notes,
        p_duration_minutes
    );
$$;

-- ============================================================================
-- 10. Admin mentorship approval RPCs
-- ============================================================================
CREATE OR REPLACE FUNCTION public.admin_update_mentee_status(
    p_user_id uuid,
    p_status text
) RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    v_admin_id uuid := auth.uid();
    v_mentee_status text;
    v_mentee_table_status text;
BEGIN
    IF v_admin_id IS NULL THEN RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000'; END IF;
    IF NOT public.is_admin_like(v_admin_id) THEN RAISE EXCEPTION 'Admin only' USING ERRCODE = '42501'; END IF;

    v_mentee_status := p_status;
    v_mentee_table_status := CASE
        WHEN p_status = 'approved' THEN 'active'
        WHEN p_status = 'rejected' THEN 'inactive'
        ELSE 'pending'
    END;

    UPDATE public.profiles SET mentee_status = v_mentee_status, updated_at = now() WHERE id = p_user_id;

    INSERT INTO public.mentees (user_id, status, tenant_id)
    VALUES (p_user_id, v_mentee_table_status, public.current_tenant_id())
    ON CONFLICT (user_id) DO UPDATE SET status = EXCLUDED.status, updated_at = now();
END;
$$;

CREATE OR REPLACE FUNCTION public.admin_update_mentor_status(
    p_user_id uuid,
    p_status text,
    p_reason text DEFAULT NULL
) RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    v_admin_id uuid := auth.uid();
BEGIN
    IF v_admin_id IS NULL THEN RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000'; END IF;
    IF NOT public.is_admin_like(v_admin_id) THEN RAISE EXCEPTION 'Admin only' USING ERRCODE = '42501'; END IF;

    IF p_status NOT IN ('pending','approved','rejected') THEN
        RAISE EXCEPTION 'Invalid mentor status' USING ERRCODE = '22023';
    END IF;

    UPDATE public.mentors
       SET status = p_status,
           updated_at = now()
     WHERE user_id = p_user_id;

    UPDATE public.profiles
       SET mentor_status = p_status,
           is_mentor = (p_status IN ('approved','pending')),
           updated_at = now()
     WHERE id = p_user_id;
END;
$$;

CREATE OR REPLACE FUNCTION public.admin_update_mentor_status_bulk(
    p_user_ids uuid[],
    p_status text,
    p_reason text DEFAULT NULL
) RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    v_admin_id uuid := auth.uid();
    v_user_id uuid;
    v_results jsonb := '[]'::jsonb;
    v_success int := 0;
    v_failed int := 0;
BEGIN
    IF v_admin_id IS NULL THEN RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000'; END IF;
    IF NOT public.is_admin_like(v_admin_id) THEN RAISE EXCEPTION 'Admin only' USING ERRCODE = '42501'; END IF;

    IF p_status NOT IN ('pending','approved','rejected') THEN
        RAISE EXCEPTION 'Invalid mentor status' USING ERRCODE = '22023';
    END IF;

    FOREACH v_user_id IN ARRAY p_user_ids LOOP
        BEGIN
            UPDATE public.mentors
               SET status = p_status,
                   updated_at = now()
             WHERE user_id = v_user_id;

            UPDATE public.profiles
               SET mentor_status = p_status,
                   is_mentor = (p_status IN ('approved','pending')),
                   updated_at = now()
             WHERE id = v_user_id;

            v_results := v_results || jsonb_build_object('user_id', v_user_id, 'success', true);
            v_success := v_success + 1;
        EXCEPTION WHEN OTHERS THEN
            v_results := v_results || jsonb_build_object('user_id', v_user_id, 'success', false, 'error', SQLERRM);
            v_failed := v_failed + 1;
        END;
    END LOOP;

    RETURN jsonb_build_object('results', v_results, 'success_count', v_success, 'failed_count', v_failed);
END;
$$;

-- ============================================================================
-- 11. Grants for new RPCs
-- ============================================================================
REVOKE ALL ON FUNCTION public.request_mentor(uuid, text, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.request_mentor(uuid, text, text) TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.accept_mentorship(uuid, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.accept_mentorship(uuid, text) TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.schedule_session(uuid, timestamp with time zone, timestamp with time zone, text, text, text, integer) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.schedule_session(uuid, timestamp with time zone, timestamp with time zone, text, text, text, integer) TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.admin_update_mentee_status(uuid, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.admin_update_mentee_status(uuid, text) TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.admin_update_mentor_status(uuid, text, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.admin_update_mentor_status(uuid, text, text) TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.admin_update_mentor_status_bulk(uuid[], text, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.admin_update_mentor_status_bulk(uuid[], text, text) TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.trg_mentorship_programs_name_sync() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.trg_mentorship_programs_name_sync() TO authenticated;

REVOKE ALL ON FUNCTION public.trg_sync_mentee_profile() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.trg_sync_mentee_profile() TO authenticated;

COMMIT;
