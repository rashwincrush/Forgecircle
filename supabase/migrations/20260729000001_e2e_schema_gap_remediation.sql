-- ============================================================================
-- E2E Schema Gap Remediation
-- Date: 2026-07-29
-- Purpose: Add the missing columns, views, and RPC overloads that the E2E
--          seed scripts and the React mentorship/directory UI expect but the
--          canonical baseline did not include. All changes are idempotent.
-- ============================================================================

-- 1. Ensure current_tenant_id() fails closed to the default tenant in single-tenant
--    mode, so DEFAULT expressions and seed scripts that run as service_role resolve
--    a real tenant instead of NULL.
CREATE OR REPLACE FUNCTION public.current_tenant_id()
RETURNS uuid
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
  SELECT CASE
    WHEN NOT COALESCE(
      (SELECT enabled FROM public.feature_flags WHERE key = 'multi_tenant_enabled'),
      false
    ) THEN '00000000-0000-0000-0000-000000000001'::uuid
    ELSE (
      SELECT tm.tenant_id
      FROM public.tenant_memberships tm
      WHERE tm.user_id = auth.uid()
        AND tm.is_default = true
        AND tm.is_active = true
      LIMIT 1
    )
  END;
$$;

REVOKE EXECUTE ON FUNCTION public.current_tenant_id() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.current_tenant_id() TO authenticated, service_role;

-- 2. Audit tables: give tenant_id a deterministic default.
ALTER TABLE public.activity_log ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();
ALTER TABLE public.activity_logs ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();

-- 3. Profiles: add legacy approval/verification tracking columns.
ALTER TABLE public.profiles
  ADD COLUMN IF NOT EXISTS alumni_verification_status text,
  ADD COLUMN IF NOT EXISTS approval_reason text,
  ADD COLUMN IF NOT EXISTS rejection_reason text,
  ADD COLUMN IF NOT EXISTS rejected_by uuid,
  ADD COLUMN IF NOT EXISTS rejection_date timestamptz,
  ADD COLUMN IF NOT EXISTS verification_notes text,
  ADD COLUMN IF NOT EXISTS verification_reviewed_by uuid,
  ADD COLUMN IF NOT EXISTS verification_reviewed_at timestamptz;

-- 3. degree_programs: add label, relax degree_id, and keep name/code in sync.
ALTER TABLE public.degree_programs
  ADD COLUMN IF NOT EXISTS label text,
  ALTER COLUMN degree_id DROP NOT NULL,
  ALTER COLUMN degree_id DROP DEFAULT,
  ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();
ALTER TABLE public.degree_programs ALTER COLUMN name DROP NOT NULL;

CREATE OR REPLACE FUNCTION public.trg_degree_programs_sync()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
BEGIN
  NEW.name := COALESCE(NEW.name, NEW.label);
  NEW.code := COALESCE(NEW.code, NEW.label);
  IF NEW.degree_id IS NULL THEN
    SELECT id INTO NEW.degree_id FROM public.degrees WHERE code = NEW.code LIMIT 1;
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_degree_programs_sync ON public.degree_programs;
CREATE TRIGGER trg_degree_programs_sync
  BEFORE INSERT OR UPDATE ON public.degree_programs
  FOR EACH ROW EXECUTE FUNCTION public.trg_degree_programs_sync();

-- 4. Default mentorship program used by requests that don't provide one.
INSERT INTO public.mentorship_programs (
  id, tenant_id, name, description, status, is_active
) VALUES (
  '00000000-0000-0000-0000-000000000010',
  '00000000-0000-0000-0000-000000000001',
  'Default Mentorship Program',
  'Auto-created default program for requests without an explicit program',
  'active',
  true
) ON CONFLICT (id) DO NOTHING;

-- 5. mentorship_requests: add UI/seed columns, relax strict FK fields, and fix tenant.
ALTER TABLE public.mentorship_requests
  ADD COLUMN IF NOT EXISTS goals text,
  ADD COLUMN IF NOT EXISTS is_video_session_scheduled boolean DEFAULT false,
  ADD COLUMN IF NOT EXISTS video_meeting_link text,
  ADD COLUMN IF NOT EXISTS scheduled_start_time timestamptz,
  ADD COLUMN IF NOT EXISTS scheduled_end_time timestamptz,
  ADD COLUMN IF NOT EXISTS relationship_id uuid,
  ALTER COLUMN mentorship_program_id DROP NOT NULL,
  ALTER COLUMN mentorship_program_id SET DEFAULT '00000000-0000-0000-0000-000000000010',
  ALTER COLUMN requester_id DROP NOT NULL,
  ALTER COLUMN requested_user_id DROP NOT NULL,
  ALTER COLUMN requester_role DROP NOT NULL,
  ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();

CREATE OR REPLACE FUNCTION public.set_mentorship_request_compat_fields()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_program_tenant_id uuid;
BEGIN
  -- If requester context is missing, infer from mentor/mentee (seed convention).
  IF NEW.mentor_id IS NULL AND NEW.mentee_id IS NULL THEN
    NEW.mentor_id := CASE
      WHEN NEW.requester_role = 'mentor' THEN NEW.requester_id
      WHEN NEW.requester_role = 'mentee' THEN NEW.requested_user_id
      ELSE NEW.requested_user_id
    END;
    NEW.mentee_id := CASE
      WHEN NEW.requester_role = 'mentor' THEN NEW.requested_user_id
      WHEN NEW.requester_role = 'mentee' THEN NEW.requester_id
      ELSE NEW.requester_id
    END;
  END IF;

  IF NEW.requester_id IS NULL AND NEW.mentee_id IS NOT NULL THEN
    NEW.requester_id := NEW.mentee_id;
  END IF;
  IF NEW.requested_user_id IS NULL AND NEW.mentor_id IS NOT NULL THEN
    NEW.requested_user_id := NEW.mentor_id;
  END IF;
  IF NEW.requester_role IS NULL THEN
    NEW.requester_role := 'mentee';
  END IF;

  NEW.mentorship_program_id := COALESCE(NEW.mentorship_program_id, '00000000-0000-0000-0000-000000000010'::uuid);

  SELECT tenant_id INTO v_program_tenant_id
  FROM public.mentorship_programs
  WHERE id = NEW.mentorship_program_id;

  NEW.tenant_id := COALESCE(NEW.tenant_id, v_program_tenant_id, public.current_tenant_id());
  RETURN NEW;
END;
$$;

-- 6. mentorship_programs: add title/start/end and sync name with title.
ALTER TABLE public.mentorship_programs
  ADD COLUMN IF NOT EXISTS title text,
  ADD COLUMN IF NOT EXISTS start_date timestamptz,
  ADD COLUMN IF NOT EXISTS end_date timestamptz,
  ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();

CREATE OR REPLACE FUNCTION public.trg_mentorship_programs_name_sync()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
BEGIN
  NEW.title := COALESCE(NEW.title, NEW.name);
  NEW.name := COALESCE(NEW.name, NEW.title);
  NEW.start_date := COALESCE(NEW.start_date, NEW.created_at);
  NEW.end_date := COALESCE(NEW.end_date, NEW.start_date);
  NEW.tenant_id := COALESCE(NEW.tenant_id, public.current_tenant_id());
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_mentorship_programs_name_sync ON public.mentorship_programs;
CREATE TRIGGER trg_mentorship_programs_name_sync
  BEFORE INSERT OR UPDATE ON public.mentorship_programs
  FOR EACH ROW EXECUTE FUNCTION public.trg_mentorship_programs_name_sync();

-- 7. mentee_profiles: extend for the detailed E2E seed + UI.
ALTER TABLE public.mentee_profiles
  ADD COLUMN IF NOT EXISTS career_direction text,
  ADD COLUMN IF NOT EXISTS career_goals text,
  ADD COLUMN IF NOT EXISTS areas_seeking_mentorship text[],
  ADD COLUMN IF NOT EXISTS specific_skills_to_develop text[],
  ADD COLUMN IF NOT EXISTS areas_to_excel_in text[],
  ADD COLUMN IF NOT EXISTS preferred_mentor_characteristics text,
  ADD COLUMN IF NOT EXISTS time_commitment_available text,
  ADD COLUMN IF NOT EXISTS preferred_communication_method text[],
  ADD COLUMN IF NOT EXISTS statement_of_expectations text,
  ADD COLUMN IF NOT EXISTS help_needed text,
  ADD COLUMN IF NOT EXISTS mentor_visibility_consent boolean DEFAULT false,
  ADD COLUMN IF NOT EXISTS experience text,
  ADD COLUMN IF NOT EXISTS preferred_mentor_domains text[],
  ADD COLUMN IF NOT EXISTS status text DEFAULT 'active',
  ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();

-- 8. mentors: ensure tenant_id has a default.
ALTER TABLE public.mentors ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();

-- 9. mentor_availability: add legacy UI/seed columns and relax canonical constraints.
ALTER TABLE public.mentor_availability
  ADD COLUMN IF NOT EXISTS mentor_id uuid,
  ADD COLUMN IF NOT EXISTS "date" date,
  ADD COLUMN IF NOT EXISTS status text DEFAULT 'open',
  ADD COLUMN IF NOT EXISTS notes text,
  ALTER COLUMN mentor_profile_id DROP NOT NULL,
  ALTER COLUMN day_of_week DROP NOT NULL,
  ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();

-- 10. mentorship_appointments: support the appointment booking UI/seed.
ALTER TABLE public.mentorship_appointments
  ADD COLUMN IF NOT EXISTS availability_id uuid,
  ADD COLUMN IF NOT EXISTS mentee_id uuid,
  ADD COLUMN IF NOT EXISTS topic text,
  ADD COLUMN IF NOT EXISTS meeting_url text,
  ALTER COLUMN relationship_id DROP NOT NULL,
  ALTER COLUMN scheduled_at SET DEFAULT now(),
  ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();

-- 11. mentorship_plans: support flat plan inserts with mentor_id/mentee_id/plan.
ALTER TABLE public.mentorship_plans
  ADD COLUMN IF NOT EXISTS mentor_id uuid,
  ADD COLUMN IF NOT EXISTS mentee_id uuid,
  ADD COLUMN IF NOT EXISTS plan jsonb DEFAULT '{}'::jsonb,
  ALTER COLUMN relationship_id DROP NOT NULL,
  ALTER COLUMN title DROP NOT NULL,
  ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();

CREATE OR REPLACE FUNCTION public.trg_mentorship_plans_sync()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
BEGIN
  NEW.title := COALESCE(NEW.title, NEW.plan->>'title', NEW.plan->>'description', 'Mentorship Plan');
  NEW.description := COALESCE(NEW.description, NEW.plan->>'description');
  IF NEW.relationship_id IS NULL AND NEW.mentor_id IS NOT NULL AND NEW.mentee_id IS NOT NULL THEN
    SELECT id INTO NEW.relationship_id
    FROM public.mentorship_relationships
    WHERE mentor_id = NEW.mentor_id AND mentee_id = NEW.mentee_id
    ORDER BY created_at DESC
    LIMIT 1;
  END IF;
  NEW.tenant_id := COALESCE(NEW.tenant_id, public.current_tenant_id());
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_mentorship_plans_sync ON public.mentorship_plans;
CREATE TRIGGER trg_mentorship_plans_sync
  BEFORE INSERT OR UPDATE ON public.mentorship_plans
  FOR EACH ROW EXECUTE FUNCTION public.trg_mentorship_plans_sync();

-- 12. mentorship_relationships: support the flat seed model and sync to canonical mentorships.
ALTER TABLE public.mentorships ADD COLUMN IF NOT EXISTS end_reason text;
ALTER TABLE public.mentorship_relationships
  ADD COLUMN IF NOT EXISTS mentor_id uuid,
  ADD COLUMN IF NOT EXISTS mentee_id uuid,
  ADD COLUMN IF NOT EXISTS start_date date,
  ADD COLUMN IF NOT EXISTS end_date date,
  ADD COLUMN IF NOT EXISTS end_reason text,
  ADD COLUMN IF NOT EXISTS mentorship_request_id uuid,
  ALTER COLUMN mentorship_id DROP NOT NULL,
  ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();

CREATE OR REPLACE FUNCTION public.trg_mentorship_relationships_sync()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_mid uuid;
  v_mentor_id uuid;
  v_mentee_id uuid;
  v_status text;
  v_start_date date;
  v_end_date date;
  v_end_reason text;
  v_tenant_id uuid;
BEGIN
  -- Resolve normalized mentor/mentee up front.
  v_mentor_id := COALESCE(NEW.mentor_id, (SELECT mentor_id FROM public.mentorships WHERE id = NEW.mentorship_id));
  v_mentee_id := COALESCE(NEW.mentee_id, (SELECT mentee_id FROM public.mentorships WHERE id = NEW.mentorship_id));
  v_status := COALESCE(NEW.status, (SELECT status FROM public.mentorships WHERE id = NEW.mentorship_id), 'active');
  v_start_date := COALESCE(NEW.start_date, (SELECT start_date FROM public.mentorships WHERE id = NEW.mentorship_id), CURRENT_DATE);
  v_end_date := COALESCE(NEW.end_date, (SELECT end_date FROM public.mentorships WHERE id = NEW.mentorship_id));
  v_end_reason := COALESCE(NEW.end_reason, (SELECT end_reason FROM public.mentorships WHERE id = NEW.mentorship_id));
  v_tenant_id := COALESCE(NEW.tenant_id, (SELECT tenant_id FROM public.mentorships WHERE id = NEW.mentorship_id), public.current_tenant_id());

  IF NEW.mentorship_id IS NULL THEN
    -- Re-use an existing mentorship for the same program+pair if one exists.
    SELECT id INTO v_mid
    FROM public.mentorships
    WHERE mentorship_program_id = '00000000-0000-0000-0000-000000000010'::uuid
      AND mentor_id = v_mentor_id
      AND mentee_id = v_mentee_id
    LIMIT 1;

    IF v_mid IS NULL THEN
      INSERT INTO public.mentorships (
        mentorship_program_id, mentor_id, mentee_id, status, start_date, end_date, end_reason, tenant_id
      ) VALUES (
        '00000000-0000-0000-0000-000000000010'::uuid,
        v_mentor_id,
        v_mentee_id,
        v_status,
        v_start_date,
        v_end_date,
        v_end_reason,
        v_tenant_id
      )
      RETURNING id INTO v_mid;
    END IF;

    NEW.mentorship_id := v_mid;
  END IF;

  NEW.mentor_id := v_mentor_id;
  NEW.mentee_id := v_mentee_id;
  NEW.start_date := v_start_date;
  NEW.end_date := v_end_date;
  NEW.end_reason := v_end_reason;
  NEW.tenant_id := v_tenant_id;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_mentorship_relationships_sync ON public.mentorship_relationships;
CREATE TRIGGER trg_mentorship_relationships_sync
  BEFORE INSERT OR UPDATE ON public.mentorship_relationships
  FOR EACH ROW EXECUTE FUNCTION public.trg_mentorship_relationships_sync();

-- 13. Denormalized mentorship views used by the React UI.
CREATE OR REPLACE VIEW public.v_my_mentorship_relationships
WITH (security_invoker = true) AS
SELECT
  m.id,
  m.mentor_id,
  m.mentee_id,
  p1.full_name AS mentor_name,
  p2.full_name AS mentee_name,
  m.status,
  m.start_date,
  m.created_at,
  m.updated_at
FROM public.mentorships m
JOIN public.profiles p1 ON p1.id = m.mentor_id
JOIN public.profiles p2 ON p2.id = m.mentee_id
WHERE m.status = 'active'
  AND (m.mentor_id = auth.uid() OR m.mentee_id = auth.uid());

CREATE OR REPLACE VIEW public.v_my_mentorship_requests
WITH (security_invoker = true) AS
SELECT
  mr.id,
  mr.mentor_id,
  mr.mentee_id,
  mr.status,
  mr.message,
  mr.goals,
  mr.created_at,
  mr.relationship_id,
  p1.full_name AS mentor_name,
  p1.full_name AS mentor_full_name,
  p1.avatar_url AS mentor_avatar,
  p2.full_name AS mentee_name,
  p2.full_name AS mentee_full_name,
  p2.avatar_url AS mentee_avatar
FROM public.mentorship_requests mr
JOIN public.profiles p1 ON p1.id = mr.mentor_id
JOIN public.profiles p2 ON p2.id = mr.mentee_id
WHERE mr.mentee_id = auth.uid();

CREATE OR REPLACE VIEW public.v_my_mentorship_dashboard
WITH (security_invoker = true) AS
SELECT
  mr.id,
  mr.mentor_id,
  mr.mentee_id,
  mr.status,
  mr.message,
  mr.goals,
  mr.created_at,
  mr.relationship_id,
  p1.full_name AS mentor_name,
  p1.full_name AS mentor_full_name,
  p1.avatar_url AS mentor_avatar,
  p2.full_name AS mentee_name,
  p2.full_name AS mentee_full_name,
  p2.avatar_url AS mentee_avatar
FROM public.mentorship_requests mr
JOIN public.profiles p1 ON p1.id = mr.mentor_id
JOIN public.profiles p2 ON p2.id = mr.mentee_id
WHERE mr.mentor_id = auth.uid();

-- 14. Temporary admin approval RPC used by the approval-flow E2E spec.
CREATE OR REPLACE FUNCTION public.admin_update_profile_approval_temp(
  p_user_id uuid,
  p_status text,
  p_admin_id uuid DEFAULT auth.uid()
)
RETURNS public.profiles
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
DECLARE
  v_old public.profiles;
  v_new public.profiles;
  v_status text := lower(COALESCE(p_status, 'pending'));
BEGIN
  IF NOT public.app_is_admin_of(COALESCE(p_admin_id, auth.uid())) THEN
    RAISE EXCEPTION 'Only admins can update profile approval status' USING ERRCODE = '42501';
  END IF;

  SELECT * INTO v_old FROM public.profiles WHERE id = p_user_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Profile % not found', p_user_id USING ERRCODE = 'P0002';
  END IF;

  UPDATE public.profiles p
  SET
    approval_status = v_status,
    is_approved = (v_status = 'approved'),
    is_active = CASE
      WHEN v_status = 'rejected' THEN false
      WHEN v_status = 'blocked' THEN false
      ELSE p.is_active
    END,
    alumni_verification_status = COALESCE(v_status, p.alumni_verification_status),
    updated_at = now()
  WHERE p.id = p_user_id
  RETURNING * INTO v_new;

  RETURN v_new;
END;
$$;

REVOKE EXECUTE ON FUNCTION public.admin_update_profile_approval_temp FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.admin_update_profile_approval_temp TO authenticated, service_role;

-- 15. Overloaded search_jobs_with_education used by the E2E security test.
CREATE OR REPLACE FUNCTION public.search_jobs_with_education(
  p_limit integer,
  p_match_my_education boolean
)
RETURNS jsonb
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
  SELECT public.search_jobs_with_education(
    jsonb_build_object('match_my_education', p_match_my_education)
  );
$$;

REVOKE EXECUTE ON FUNCTION public.search_jobs_with_education(integer, boolean) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.search_jobs_with_education(integer, boolean) TO authenticated, service_role;

-- 16. sessions_history: give tenant_id a deterministic default for the E2E seed.
ALTER TABLE public.sessions_history ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();

-- Notify PostgREST to reload the schema so the new columns/views are visible.
NOTIFY pgrst, 'reload schema';
