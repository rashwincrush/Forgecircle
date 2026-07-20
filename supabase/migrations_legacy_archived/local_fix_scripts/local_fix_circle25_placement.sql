-- Local compatibility patch: CIRCLE-25 Placement module
-- Generated from supabase/main_schema.sql with local V2 schema adaptations.
-- Applies only to the local dev DB; NOT a migration.

BEGIN;

-- ============================================================================
-- 1. Add placement columns to the local V2 tables so the canonical RPCs can run
-- ============================================================================
ALTER TABLE public.jobs ADD COLUMN IF NOT EXISTS is_active boolean DEFAULT true;
ALTER TABLE public.jobs ADD COLUMN IF NOT EXISTS job_origin text DEFAULT 'employer_posted';
ALTER TABLE public.jobs ADD COLUMN IF NOT EXISTS shared_by_profile_id uuid;
ALTER TABLE public.jobs ADD COLUMN IF NOT EXISTS placement_visibility text DEFAULT 'all';
ALTER TABLE public.jobs ADD COLUMN IF NOT EXISTS posted_by uuid;
ALTER TABLE public.jobs ADD COLUMN IF NOT EXISTS employer_owner_id uuid;
UPDATE public.jobs SET is_active = true WHERE is_active IS NULL;
UPDATE public.jobs SET job_origin = 'employer_posted' WHERE job_origin IS NULL;
UPDATE public.jobs SET placement_visibility = 'all' WHERE placement_visibility IS NULL;
ALTER TABLE public.jobs DROP CONSTRAINT IF EXISTS jobs_job_origin_chk;
ALTER TABLE public.jobs ADD CONSTRAINT jobs_job_origin_chk CHECK (job_origin IN ('employer_posted','alumni_shared','admin_shared'));
ALTER TABLE public.jobs DROP CONSTRAINT IF EXISTS jobs_placement_visibility_check;
ALTER TABLE public.jobs ADD CONSTRAINT jobs_placement_visibility_check CHECK (placement_visibility IN ('all','internal','drive_only'));

ALTER TABLE public.job_applications ADD COLUMN IF NOT EXISTS applicant_id uuid;
ALTER TABLE public.job_applications ADD COLUMN IF NOT EXISTS placement_drive_id uuid;
ALTER TABLE public.job_applications ADD COLUMN IF NOT EXISTS placement_status text DEFAULT 'applied';
ALTER TABLE public.job_applications ADD COLUMN IF NOT EXISTS placement_notes text;
ALTER TABLE public.job_applications ADD COLUMN IF NOT EXISTS shortlisted_at timestamptz;
ALTER TABLE public.job_applications ADD COLUMN IF NOT EXISTS interview_scheduled_at timestamptz;
ALTER TABLE public.job_applications ADD COLUMN IF NOT EXISTS interview_round integer;
ALTER TABLE public.job_applications ADD COLUMN IF NOT EXISTS interview_feedback jsonb DEFAULT '[]';
ALTER TABLE public.job_applications ADD COLUMN IF NOT EXISTS interview_notes text;
UPDATE public.job_applications SET applicant_id = user_id WHERE applicant_id IS NULL;
UPDATE public.job_applications SET placement_status = 'applied' WHERE placement_status IS NULL;
ALTER TABLE public.job_applications DROP CONSTRAINT IF EXISTS job_applications_placement_status_check;
ALTER TABLE public.job_applications ADD CONSTRAINT job_applications_placement_status_check CHECK (placement_status IN ('applied','in_review','shortlisted','interview_scheduled','interview_completed','offered','hired','rejected','withdrawn'));

ALTER TABLE public.student_placement_profiles ADD COLUMN IF NOT EXISTS profile_id uuid;
ALTER TABLE public.student_placement_profiles ADD COLUMN IF NOT EXISTS backlog_status text DEFAULT 'none';
UPDATE public.student_placement_profiles SET profile_id = user_id WHERE profile_id IS NULL;
UPDATE public.student_placement_profiles SET backlog_status = 'none' WHERE backlog_status IS NULL;
ALTER TABLE public.student_placement_profiles DROP CONSTRAINT IF EXISTS student_placement_profiles_backlog_status_check;
ALTER TABLE public.student_placement_profiles ADD CONSTRAINT student_placement_profiles_backlog_status_check CHECK (backlog_status IN ('none','active','cleared'));
INSERT INTO public.student_placement_profiles (tenant_id, user_id, profile_id, backlog_status, is_active, placement_profile_complete)
SELECT p.tenant_id, p.id, p.id, 'none', true, false
FROM public.profiles p
WHERE p.role IN ('student','alumni')
  AND NOT EXISTS (SELECT 1 FROM public.student_placement_profiles spp WHERE spp.user_id = p.id);

ALTER TABLE public.profiles ADD COLUMN IF NOT EXISTS department text;
ALTER TABLE public.profiles ADD COLUMN IF NOT EXISTS batch text;

ALTER TABLE public.placement_eligibility_rules ADD COLUMN IF NOT EXISTS placement_drive_id uuid;
ALTER TABLE public.placement_eligibility_rules ADD COLUMN IF NOT EXISTS job_id uuid;
ALTER TABLE public.placement_eligibility_rules ADD COLUMN IF NOT EXISTS min_cgpa numeric(3,2);
ALTER TABLE public.placement_eligibility_rules ADD COLUMN IF NOT EXISTS max_backlogs integer;
ALTER TABLE public.placement_eligibility_rules ADD COLUMN IF NOT EXISTS eligible_departments text[] DEFAULT '{}';
ALTER TABLE public.placement_eligibility_rules ADD COLUMN IF NOT EXISTS eligible_batches text[] DEFAULT '{}';

ALTER TABLE public.placement_eligibility_overrides ADD COLUMN IF NOT EXISTS application_id uuid;
ALTER TABLE public.placement_eligibility_overrides ADD COLUMN IF NOT EXISTS eligible boolean GENERATED ALWAYS AS (is_eligible) STORED;

ALTER TABLE public.notifications ADD COLUMN IF NOT EXISTS recipient_id uuid;
ALTER TABLE public.notifications ADD COLUMN IF NOT EXISTS type text;
ALTER TABLE public.notifications ADD COLUMN IF NOT EXISTS message text;
ALTER TABLE public.notifications ADD COLUMN IF NOT EXISTS link text;
ALTER TABLE public.notifications ADD COLUMN IF NOT EXISTS metadata jsonb DEFAULT '{}';
ALTER TABLE public.notifications ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();

CREATE TABLE IF NOT EXISTS public.activity_events (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  actor_id uuid,
  actor_role text,
  category activity_category NOT NULL,
  action_code text NOT NULL,
  action_label text,
  entity_type activity_entity_type NOT NULL,
  entity_id uuid,
  entity_name text,
  metadata jsonb DEFAULT '{}',
  old_values jsonb,
  new_values jsonb,
  route text,
  source text DEFAULT 'backend',
  impact jsonb,
  ip_address inet,
  user_agent text,
  created_at timestamptz DEFAULT now() NOT NULL,
  idempotency_key text,
  tenant_id uuid DEFAULT public.current_tenant_id() NOT NULL,
  scope_type text DEFAULT 'tenant' NOT NULL,
  CONSTRAINT activity_events_pkey PRIMARY KEY (id)
);
ALTER TABLE public.activity_events OWNER TO postgres;
GRANT ALL ON TABLE public.activity_events TO authenticated, service_role;
REVOKE ALL ON TABLE public.activity_events FROM PUBLIC, anon;

-- ============================================================================
-- 2. Sync triggers to bridge canonical columns to the local V2 schema
-- ============================================================================
CREATE OR REPLACE FUNCTION public.trg_job_applications_sync_ids() RETURNS trigger
LANGUAGE plpgsql
SET search_path = 'public', 'pg_temp'
AS $$
BEGIN
  IF NEW.applicant_id IS NOT NULL AND NEW.user_id IS NULL THEN
    NEW.user_id := NEW.applicant_id;
  ELSIF NEW.user_id IS NOT NULL AND NEW.applicant_id IS NULL THEN
    NEW.applicant_id := NEW.user_id;
  END IF;
  RETURN NEW;
END;
$$;
ALTER FUNCTION public.trg_job_applications_sync_ids() OWNER TO postgres;
REVOKE ALL ON FUNCTION public.trg_job_applications_sync_ids() FROM PUBLIC, anon;
GRANT ALL ON FUNCTION public.trg_job_applications_sync_ids() TO authenticated, service_role;
CREATE OR REPLACE TRIGGER trg_job_applications_sync_ids BEFORE INSERT OR UPDATE ON public.job_applications FOR EACH ROW EXECUTE FUNCTION public.trg_job_applications_sync_ids();

CREATE OR REPLACE FUNCTION public.trg_notifications_canonical_sync() RETURNS trigger
LANGUAGE plpgsql
SET search_path = 'public', 'pg_temp'
AS $$
BEGIN
  IF NEW.recipient_id IS NOT NULL THEN
    NEW.user_id := NEW.recipient_id;
    NEW.notification_type := NEW.type;
    NEW.body := COALESCE(NEW.message, NEW.body);
    NEW.payload := COALESCE(NEW.metadata, NEW.payload);
    NEW.status := 'sent'::notification_status_enum;
    NEW.channel := 'in_app'::notification_channel_enum;
    IF NEW.tenant_id IS NULL THEN NEW.tenant_id := public.current_tenant_id(); END IF;
  ELSIF NEW.user_id IS NOT NULL THEN
    NEW.recipient_id := NEW.user_id;
    NEW.type := NEW.notification_type;
    NEW.message := COALESCE(NEW.body, NEW.message);
    NEW.metadata := COALESCE(NEW.payload, NEW.metadata);
    IF NEW.channel IS NULL THEN NEW.channel := 'in_app'::notification_channel_enum; END IF;
    IF NEW.tenant_id IS NULL THEN NEW.tenant_id := public.current_tenant_id(); END IF;
  END IF;
  RETURN NEW;
END;
$$;
ALTER FUNCTION public.trg_notifications_canonical_sync() OWNER TO postgres;
REVOKE ALL ON FUNCTION public.trg_notifications_canonical_sync() FROM PUBLIC, anon;
GRANT ALL ON FUNCTION public.trg_notifications_canonical_sync() TO authenticated, service_role;
CREATE OR REPLACE TRIGGER trg_notifications_canonical_sync BEFORE INSERT OR UPDATE ON public.notifications FOR EACH ROW EXECUTE FUNCTION public.trg_notifications_canonical_sync();

-- ============================================================================
-- 3. Placement helper functions (local-compatible no-arg overloads)
-- ============================================================================
CREATE OR REPLACE FUNCTION public.fc_is_placement_admin() RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = 'public', 'pg_temp'
AS $$
  SELECT public.is_admin_like();
$$;
ALTER FUNCTION public.fc_is_placement_admin() OWNER TO postgres;
REVOKE ALL ON FUNCTION public.fc_is_placement_admin() FROM PUBLIC, anon;
GRANT ALL ON FUNCTION public.fc_is_placement_admin() TO authenticated, service_role;

CREATE OR REPLACE FUNCTION public.fc_is_placement_staff() RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = 'public', 'pg_temp'
AS $$
  SELECT public.is_admin_like();
$$;
ALTER FUNCTION public.fc_is_placement_staff() OWNER TO postgres;
REVOKE ALL ON FUNCTION public.fc_is_placement_staff() FROM PUBLIC, anon;
GRANT ALL ON FUNCTION public.fc_is_placement_staff() TO authenticated, service_role;

CREATE OR REPLACE FUNCTION public.fc_is_placement_officer() RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = 'public', 'pg_temp'
AS $$
  SELECT public.is_admin_like();
$$;
ALTER FUNCTION public.fc_is_placement_officer() OWNER TO postgres;
REVOKE ALL ON FUNCTION public.fc_is_placement_officer() FROM PUBLIC, anon;
GRANT ALL ON FUNCTION public.fc_is_placement_officer() TO authenticated, service_role;
CREATE OR REPLACE FUNCTION "public"."set_updated_at"() RETURNS "trigger"
    LANGUAGE "plpgsql"
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
BEGIN
    NEW.updated_at = now();
    RETURN NEW;
END $$;


ALTER FUNCTION "public"."set_updated_at"() OWNER TO "postgres";

REVOKE ALL ON FUNCTION public.set_updated_at() FROM PUBLIC, anon;
GRANT ALL ON FUNCTION public.set_updated_at() TO authenticated, service_role;


CREATE OR REPLACE FUNCTION "public"."is_valid_drive_status_transition"("p_old_status" "text", "p_new_status" "text") RETURNS boolean
    LANGUAGE "sql" IMMUTABLE
    AS $$
  SELECT CASE
    WHEN p_old_status = p_new_status THEN true
    WHEN p_old_status = 'draft' AND p_new_status IN ('open', 'cancelled') THEN true
    WHEN p_old_status = 'open' AND p_new_status IN ('closed', 'cancelled') THEN true
    WHEN p_old_status = 'closed' AND p_new_status = 'cancelled' THEN true
    ELSE false
  END;
$$;


ALTER FUNCTION "public"."is_valid_drive_status_transition"("p_old_status" "text", "p_new_status" "text") OWNER TO "postgres";

REVOKE ALL ON FUNCTION public.is_valid_drive_status_transition(text, text) FROM PUBLIC, anon;
GRANT ALL ON FUNCTION public.is_valid_drive_status_transition(text, text) TO authenticated, service_role;
CREATE OR REPLACE FUNCTION "public"."check_student_eligibility_for_profile"("p_profile_id" "uuid", "p_placement_drive_id" "uuid" DEFAULT NULL::"uuid", "p_job_id" "uuid" DEFAULT NULL::"uuid") RETURNS boolean
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
    v_profile public.student_placement_profiles%ROWTYPE;
    v_rule public.placement_eligibility_rules%ROWTYPE;
    v_override public.placement_eligibility_overrides%ROWTYPE;
    v_application_id uuid;
BEGIN
    IF p_profile_id IS NULL THEN
        RETURN false;
    END IF;

    SELECT *
    INTO v_profile
    FROM public.student_placement_profiles
    WHERE profile_id = p_profile_id;

    -- P0-1: Check for manual override FIRST
    SELECT ja.id
    INTO v_application_id
    FROM public.job_applications ja
    WHERE ja.applicant_id = p_profile_id
      AND (p_placement_drive_id IS NULL OR ja.placement_drive_id = p_placement_drive_id)
      AND (p_job_id IS NULL OR ja.job_id = p_job_id)
    LIMIT 1;

    IF v_application_id IS NOT NULL THEN
        SELECT *
        INTO v_override
        FROM public.placement_eligibility_overrides
        WHERE application_id = v_application_id
        ORDER BY created_at DESC
        LIMIT 1;

        IF FOUND THEN
            RETURN v_override.eligible;
        END IF;
    END IF;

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
            IF v_profile.backlog_status = 'active' AND v_rule.max_backlogs < 1 THEN
                RETURN false;
            END IF;
        END IF;
        IF v_rule.eligible_departments <> '{}'::text[] THEN
            IF NOT EXISTS (
                SELECT 1 FROM public.profiles p
                WHERE p.id = p_profile_id
                  AND p.department = ANY (v_rule.eligible_departments)
            ) THEN
                RETURN false;
            END IF;
        END IF;
        IF v_rule.eligible_batches <> '{}'::text[] THEN
            IF NOT EXISTS (
                SELECT 1 FROM public.profiles p
                WHERE p.id = p_profile_id
                  AND p.batch = ANY (v_rule.eligible_batches)
            ) THEN
                RETURN false;
            END IF;
        END IF;
    END LOOP;

    RETURN true;
END $$;


ALTER FUNCTION "public"."check_student_eligibility_for_profile"("p_profile_id" "uuid", "p_placement_drive_id" "uuid", "p_job_id" "uuid") OWNER TO "postgres";


REVOKE ALL ON FUNCTION public.check_student_eligibility_for_profile(uuid, uuid, uuid) FROM PUBLIC, anon;
GRANT ALL ON FUNCTION public.check_student_eligibility_for_profile(uuid, uuid, uuid) TO authenticated, service_role;
CREATE OR REPLACE FUNCTION "public"."check_student_eligibility"("p_placement_drive_id" "uuid" DEFAULT NULL::"uuid", "p_job_id" "uuid" DEFAULT NULL::"uuid") RETURNS boolean
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
    v_profile public.student_placement_profiles%ROWTYPE;
    v_rule public.placement_eligibility_rules%ROWTYPE;
    v_user_role text;
    v_user_status text;
    v_profile_id uuid;
    v_override public.placement_eligibility_overrides%ROWTYPE;
    v_application_id uuid;
BEGIN
    PERFORM public.require_feature_flag('placements_enabled');

    IF auth.uid() IS NULL THEN
        RETURN false;
    END IF;

    SELECT id, role::text, approval_status
    INTO v_profile_id, v_user_role, v_user_status
    FROM public.profiles
    WHERE id = auth.uid();

    IF COALESCE(v_user_role, '') NOT IN ('student', 'alumni') OR v_user_status != 'approved' THEN
        RETURN false;
    END IF;

    SELECT *
    INTO v_profile
    FROM public.student_placement_profiles
    WHERE profile_id = v_profile_id;

    -- P0-1: Check for manual override FIRST (before rule evaluation)
    SELECT ja.id
    INTO v_application_id
    FROM public.job_applications ja
    WHERE ja.applicant_id = v_profile_id
      AND (p_placement_drive_id IS NULL OR ja.placement_drive_id = p_placement_drive_id)
      AND (p_job_id IS NULL OR ja.job_id = p_job_id)
    LIMIT 1;

    IF v_application_id IS NOT NULL THEN
        SELECT *
        INTO v_override
        FROM public.placement_eligibility_overrides
        WHERE application_id = v_application_id
        ORDER BY created_at DESC
        LIMIT 1;

        IF FOUND THEN
            RETURN v_override.eligible;
        END IF;
    END IF;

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


ALTER FUNCTION "public"."check_student_eligibility"("p_placement_drive_id" "uuid", "p_job_id" "uuid") OWNER TO "postgres";

REVOKE ALL ON FUNCTION public.check_student_eligibility(uuid, uuid) FROM PUBLIC, anon;
GRANT ALL ON FUNCTION public.check_student_eligibility(uuid, uuid) TO authenticated, service_role;
CREATE OR REPLACE FUNCTION "public"."apply_to_placement_drive_secure"("p_drive_id" "uuid", "p_job_id" "uuid", "p_applicant_id" "uuid") RETURNS "jsonb"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_drive RECORD;
  v_job RECORD;
  v_existing_id uuid;
  v_application_id uuid;
  v_user_id uuid := auth.uid();
BEGIN
  PERFORM public.require_feature_flag('placements_enabled');

  IF v_user_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not authenticated');
  END IF;

  IF p_drive_id IS NULL OR p_job_id IS NULL OR p_applicant_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Drive ID, Job ID, and Applicant ID are required');
  END IF;

  IF v_user_id != p_applicant_id THEN
    RETURN jsonb_build_object('success', false, 'error', 'You can only apply as yourself');
  END IF;

  SELECT id, status, open_at, close_at, is_deleted
  INTO v_drive
  FROM public.placement_drives
  WHERE id = p_drive_id;

  IF v_drive.id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Placement drive not found');
  END IF;

  IF COALESCE(v_drive.is_deleted, false) THEN
    RETURN jsonb_build_object('success', false, 'error', 'Placement drive has been removed');
  END IF;

  IF v_drive.status != 'open' THEN
    RETURN jsonb_build_object('success', false, 'error', 'This placement drive is not accepting applications (status: ' || v_drive.status || ')');
  END IF;

  IF v_drive.close_at IS NOT NULL AND now() > v_drive.close_at THEN
    RETURN jsonb_build_object('success', false, 'error', 'The application deadline for this drive has passed');
  END IF;

  IF v_drive.open_at IS NOT NULL AND now() < v_drive.open_at THEN
    RETURN jsonb_build_object('success', false, 'error', 'This drive is not yet open for applications');
  END IF;

  SELECT id, placement_drive_id, placement_visibility, is_active
  INTO v_job
  FROM public.jobs
  WHERE id = p_job_id;

  IF v_job.id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Job not found');
  END IF;

  IF v_job.placement_drive_id IS NULL OR v_job.placement_drive_id != p_drive_id THEN
    RETURN jsonb_build_object('success', false, 'error', 'This job is not linked to the specified placement drive');
  END IF;

  IF COALESCE(v_job.is_active, true) = false THEN
    RETURN jsonb_build_object('success', false, 'error', 'This job is no longer active');
  END IF;

  SELECT id INTO v_existing_id
  FROM public.job_applications
  WHERE job_id = p_job_id
    AND applicant_id = p_applicant_id
    AND placement_drive_id = p_drive_id
    AND placement_status NOT IN ('withdrawn');

  IF v_existing_id IS NOT NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'You have already applied to this job', 'existing_application_id', v_existing_id);
  END IF;

  INSERT INTO public.job_applications (
    applicant_id, placement_drive_id, job_id,
    placement_status, status, created_at, updated_at
  ) VALUES (
    p_applicant_id, p_drive_id, p_job_id,
    'applied', 'submitted', now(), now()
  ) RETURNING id INTO v_application_id;

  INSERT INTO public.activity_events (
    action_code, action_label, actor_id, actor_role,
    category, entity_type, entity_id, new_values, metadata
  )
  SELECT
    'placement_application_submitted',
    'Student applied to placement drive',
    v_user_id,
    p.role::text,
    'placement',
    'job_application',
    v_application_id,
    jsonb_build_object('placement_status', 'applied', 'drive_id', p_drive_id, 'job_id', p_job_id),
    jsonb_build_object('application_id', v_application_id)
  FROM public.profiles p
  WHERE p.id = v_user_id;

  RETURN jsonb_build_object('success', true, 'application_id', v_application_id);
END $$;


ALTER FUNCTION "public"."apply_to_placement_drive_secure"("p_drive_id" "uuid", "p_job_id" "uuid", "p_applicant_id" "uuid") OWNER TO "postgres";

REVOKE ALL ON FUNCTION public.apply_to_placement_drive_secure(uuid, uuid, uuid) FROM PUBLIC, anon;
GRANT ALL ON FUNCTION public.apply_to_placement_drive_secure(uuid, uuid, uuid) TO authenticated, service_role;
CREATE OR REPLACE FUNCTION "public"."get_drive_applicants"("p_drive_id" "uuid") RETURNS TABLE("application_id" "uuid", "job_id" "uuid", "job_title" "text", "applicant_id" "uuid", "applicant_email" "text", "applicant_name" "text", "applicant_department" "text", "applicant_batch" "text", "cgpa" numeric, "backlog_status" "text", "placement_status" "text", "placement_notes" "text", "shortlisted_at" timestamp with time zone, "interview_scheduled_at" timestamp with time zone, "interview_round" integer, "interview_feedback" "jsonb", "is_eligible" boolean, "created_at" timestamp with time zone)
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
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
        'placement_drive_applicants_view',
        'Viewed drive applicants',
        auth.uid(),
        p.role::text,
        'placement',
        'placement_drive',
        p_drive_id,
        jsonb_build_object('drive_id', p_drive_id)
    FROM public.profiles p
    WHERE p.id = auth.uid();

    RETURN QUERY
    SELECT
        ja.id AS application_id,
        j.id AS job_id,
        j.title AS job_title,
        p.id AS applicant_id,
        p.email AS applicant_email,
        COALESCE(p.full_name, p.first_name || ' ' || p.last_name, p.email) AS applicant_name,
        p.department AS applicant_department,
        p.batch AS applicant_batch,
        spp.cgpa,
        spp.backlog_status,
        ja.placement_status,
        ja.placement_notes,
        ja.shortlisted_at,
        ja.interview_scheduled_at,
        ja.interview_round,
        ja.interview_feedback,
        public.check_student_eligibility_for_profile(p.id, pd.id, j.id) AS is_eligible,
        ja.created_at
    FROM public.placement_drives pd
    JOIN public.jobs j ON j.placement_drive_id = pd.id
    JOIN public.job_applications ja ON ja.job_id = j.id
    JOIN public.profiles p ON p.id = ja.applicant_id
    LEFT JOIN public.student_placement_profiles spp ON spp.profile_id = p.id
    WHERE pd.id = p_drive_id
      AND pd.is_deleted = false
    ORDER BY ja.created_at DESC;
END $$;


ALTER FUNCTION "public"."get_drive_applicants"("p_drive_id" "uuid") OWNER TO "postgres";

REVOKE ALL ON FUNCTION public.get_drive_applicants(uuid) FROM PUBLIC, anon;
GRANT ALL ON FUNCTION public.get_drive_applicants(uuid) TO authenticated, service_role;
CREATE OR REPLACE FUNCTION "public"."get_drive_applicants"("p_drive_id" "uuid", "p_limit" integer DEFAULT 50, "p_offset" integer DEFAULT 0) RETURNS TABLE("application_id" "uuid", "job_id" "uuid", "job_title" "text", "applicant_id" "uuid", "applicant_email" "text", "applicant_name" "text", "applicant_department" "text", "applicant_batch" "text", "cgpa" numeric, "backlog_status" "text", "placement_status" "text", "placement_notes" "text", "shortlisted_at" timestamp with time zone, "interview_scheduled_at" timestamp with time zone, "interview_round" integer, "interview_feedback" "jsonb", "is_eligible" boolean, "created_at" timestamp with time zone)
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_is_admin boolean;
  v_actual_limit integer := LEAST(GREATEST(COALESCE(p_limit, 50), 1), 500);
  v_actual_offset integer := GREATEST(COALESCE(p_offset, 0), 0);
BEGIN
  PERFORM public.require_feature_flag('placements_enabled');

  v_is_admin := public.fc_is_placement_admin();

  IF NOT v_is_admin THEN
    RAISE EXCEPTION 'Admin access required';
  END IF;

  INSERT INTO public.activity_events (
    action_code, action_label, actor_id, actor_role,
    category, entity_type, entity_id, metadata
  )
  SELECT
    'placement_drive_applicants_view',
    'Viewed drive applicants',
    auth.uid(),
    p.role::text,
    'placement',
    'placement_drive',
    p_drive_id,
    jsonb_build_object('drive_id', p_drive_id, 'limit', v_actual_limit, 'offset', v_actual_offset)
  FROM public.profiles p
  WHERE p.id = auth.uid();

  RETURN QUERY
  SELECT
    ja.id AS application_id,
    ja.job_id,
    j.title AS job_title,
    ja.applicant_id,
    p.email AS applicant_email,
    p.full_name AS applicant_name,
    p.department AS applicant_department,
    p.batch AS applicant_batch,
    spp.cgpa,
    spp.backlog_status,
    ja.placement_status,
    ja.placement_notes,
    ja.shortlisted_at,
    ja.interview_scheduled_at,
    ja.interview_round,
    ja.interview_feedback,
    public.check_student_eligibility_for_profile(p.id, p_drive_id, ja.job_id) AS is_eligible,
    ja.created_at
  FROM public.job_applications ja
  JOIN public.jobs j ON j.id = ja.job_id
  JOIN public.profiles p ON p.id = ja.applicant_id
  LEFT JOIN public.student_placement_profiles spp ON spp.profile_id = p.id
  WHERE ja.placement_drive_id = p_drive_id
  ORDER BY ja.created_at DESC
  LIMIT v_actual_limit
  OFFSET v_actual_offset;
END $$;


ALTER FUNCTION "public"."get_drive_applicants"("p_drive_id" "uuid", "p_limit" integer, "p_offset" integer) OWNER TO "postgres";

REVOKE ALL ON FUNCTION public.get_drive_applicants(uuid, integer, integer) FROM PUBLIC, anon;
GRANT ALL ON FUNCTION public.get_drive_applicants(uuid, integer, integer) TO authenticated, service_role;
CREATE OR REPLACE FUNCTION "public"."get_eligible_students_for_drive"("p_drive_id" "uuid", "p_job_id" "uuid" DEFAULT NULL::"uuid") RETURNS TABLE("profile_id" "uuid", "email" "text", "full_name" "text", "department" "text", "batch" "text", "cgpa" numeric, "backlog_status" "text", "is_eligible" boolean)
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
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
    WHERE p.role = ANY(ARRAY['student','alumni'])
      AND p.approval_status = 'approved'
      AND COALESCE(p.is_deleted, false) = false
    ORDER BY p.email;
END $$;


ALTER FUNCTION "public"."get_eligible_students_for_drive"("p_drive_id" "uuid", "p_job_id" "uuid") OWNER TO "postgres";

REVOKE ALL ON FUNCTION public.get_eligible_students_for_drive(uuid, uuid) FROM PUBLIC, anon;
GRANT ALL ON FUNCTION public.get_eligible_students_for_drive(uuid, uuid) TO authenticated, service_role;
CREATE OR REPLACE FUNCTION "public"."get_my_referral_impact"() RETURNS TABLE("total_referrals" bigint, "converted_to_application" bigint, "converted_to_offer" bigint, "hired" bigint)
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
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


ALTER FUNCTION "public"."get_my_referral_impact"() OWNER TO "postgres";

REVOKE ALL ON FUNCTION public.get_my_referral_impact() FROM PUBLIC, anon;
GRANT ALL ON FUNCTION public.get_my_referral_impact() TO authenticated, service_role;
CREATE OR REPLACE FUNCTION "public"."get_placement_drive_summary"("p_placement_drive_id" "uuid") RETURNS TABLE("total_jobs" bigint, "total_applications" bigint, "total_shortlisted" bigint, "total_offers" bigint, "total_hired" bigint)
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
BEGIN
    PERFORM public.require_feature_flag('placements_enabled');
    IF NOT public.fc_is_placement_staff() THEN
        RAISE EXCEPTION 'Admin access required';
    END IF;
    RETURN QUERY
    SELECT
        COUNT(DISTINCT j.id)::bigint AS total_jobs,
        COUNT(DISTINCT ja.id) FILTER (WHERE ja.id IS NOT NULL)::bigint AS total_applications,
        COUNT(DISTINCT ja.id) FILTER (WHERE ja.placement_status = 'shortlisted')::bigint AS total_shortlisted,
        COUNT(DISTINCT ja.id) FILTER (WHERE ja.placement_status = 'offered')::bigint AS total_offers,
        COUNT(DISTINCT ja.id) FILTER (WHERE ja.placement_status = 'hired')::bigint AS total_hired
    FROM public.placement_drives pd
    LEFT JOIN public.jobs j ON j.placement_drive_id = pd.id
    LEFT JOIN public.job_applications ja ON ja.job_id = j.id
    WHERE pd.id = p_placement_drive_id;
END $$;


ALTER FUNCTION "public"."get_placement_drive_summary"("p_placement_drive_id" "uuid") OWNER TO "postgres";

REVOKE ALL ON FUNCTION public.get_placement_drive_summary(uuid) FROM PUBLIC, anon;
GRANT ALL ON FUNCTION public.get_placement_drive_summary(uuid) TO authenticated, service_role;
CREATE OR REPLACE FUNCTION "public"."record_interview_feedback"("p_application_id" "uuid", "p_feedback" "text", "p_outcome" "text", "p_round" integer DEFAULT NULL::integer) RETURNS "void"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
    v_is_admin boolean; v_old_status text; v_applicant_id uuid; v_job_title text;
    v_current_round integer; v_new_status text; v_feedback jsonb;
    v_now timestamp with time zone := now(); v_notif_title text; v_notif_msg text;
BEGIN
    PERFORM public.require_feature_flag('placements_enabled');
    v_is_admin := public.fc_is_placement_admin();
    IF NOT v_is_admin THEN RAISE EXCEPTION 'Admin access required'; END IF;
    IF p_application_id IS NULL OR p_feedback IS NULL OR length(btrim(p_feedback)) = 0 THEN RAISE EXCEPTION 'Application ID and feedback are required'; END IF;
    IF p_outcome NOT IN ('next_round', 'offer', 'reject', 'no_show') THEN RAISE EXCEPTION 'Invalid interview outcome'; END IF;
    SELECT ja.placement_status, ja.interview_round, ja.interview_feedback, ja.applicant_id
    INTO v_old_status, v_current_round, v_feedback, v_applicant_id
    FROM public.job_applications ja WHERE ja.id = p_application_id;
    IF v_old_status IS NULL THEN RAISE EXCEPTION 'Application not found'; END IF;
    IF v_old_status NOT IN ('interview_scheduled', 'interview_completed') THEN RAISE EXCEPTION 'Feedback can only be recorded for interview_scheduled or interview_completed applications'; END IF;
    IF p_round IS NULL THEN p_round := COALESCE(v_current_round, 1); END IF;
    v_new_status := CASE p_outcome WHEN 'next_round' THEN 'interview_completed' WHEN 'offer' THEN 'interview_completed' WHEN 'reject' THEN 'rejected' WHEN 'no_show' THEN 'rejected' END;
    v_feedback := COALESCE(v_feedback, '[]'::jsonb) || jsonb_build_object('round', p_round, 'feedback', p_feedback, 'outcome', p_outcome, 'recorded_by', auth.uid(), 'recorded_at', v_now);
    SELECT j.title INTO v_job_title FROM public.job_applications ja JOIN public.jobs j ON j.id = ja.job_id WHERE ja.id = p_application_id;
    UPDATE public.job_applications SET placement_status = v_new_status, interview_feedback = v_feedback, interview_round = p_round, updated_at = v_now WHERE id = p_application_id;
    INSERT INTO public.activity_events (action_code, action_label, actor_id, actor_role, category, entity_type, entity_id, old_values, new_values, metadata)
    SELECT 'placement_interview_feedback', 'Recorded interview feedback', auth.uid(), p.role::text, 'placement', 'job_application', p_application_id,
        jsonb_build_object('placement_status', v_old_status), jsonb_build_object('placement_status', v_new_status, 'interview_feedback', v_feedback, 'outcome', p_outcome, 'round', p_round),
        jsonb_build_object('application_id', p_application_id)
    FROM public.profiles p WHERE p.id = auth.uid();
    IF v_applicant_id IS NOT NULL THEN
        v_notif_title := CASE p_outcome WHEN 'next_round' THEN 'Interview Round ' || p_round || ' Completed' WHEN 'offer' THEN 'Interview Completed — Offer Pending' WHEN 'reject' THEN 'Interview Update' WHEN 'no_show' THEN 'Interview Marked as No-Show' ELSE 'Interview Feedback Recorded' END;
        v_notif_msg := COALESCE('Your interview for "' || v_job_title || '" (Round ' || p_round || ') has been evaluated. Outcome: ' || CASE p_outcome WHEN 'next_round' THEN 'Proceeding to next round' WHEN 'offer' THEN 'Recommended for offer' WHEN 'reject' THEN 'Not selected' WHEN 'no_show' THEN 'Marked as no-show' ELSE p_outcome END, 'Your interview feedback has been recorded.');
        INSERT INTO public.notifications (recipient_id, type, title, message, link, metadata, is_read, created_at)
        VALUES (v_applicant_id, 'application_status', v_notif_title, v_notif_msg, '/placement/status', jsonb_build_object('application_id', p_application_id, 'interview_round', p_round, 'outcome', p_outcome), false, v_now);
    END IF;
END;
$$;


ALTER FUNCTION "public"."record_interview_feedback"("p_application_id" "uuid", "p_feedback" "text", "p_outcome" "text", "p_round" integer) OWNER TO "postgres";

REVOKE ALL ON FUNCTION public.record_interview_feedback(uuid, text, text, integer) FROM PUBLIC, anon;
GRANT ALL ON FUNCTION public.record_interview_feedback(uuid, text, text, integer) TO authenticated, service_role;
CREATE OR REPLACE FUNCTION "public"."schedule_interview"("p_application_id" "uuid", "p_scheduled_at" timestamp with time zone, "p_round" integer DEFAULT 1, "p_notes" "text" DEFAULT NULL::"text") RETURNS "void"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
    v_is_admin boolean;
    v_old_status text;
    v_applicant_id uuid;
    v_job_title text;
    v_now timestamp with time zone := now();
BEGIN
    PERFORM public.require_feature_flag('placements_enabled');

    v_is_admin := public.fc_is_placement_admin();

    IF NOT v_is_admin THEN
        RAISE EXCEPTION 'Admin access required';
    END IF;

    IF p_application_id IS NULL OR p_scheduled_at IS NULL THEN
        RAISE EXCEPTION 'Application ID and scheduled time are required';
    END IF;

    IF p_scheduled_at <= v_now THEN
        RAISE EXCEPTION 'Interview must be scheduled in the future';
    END IF;

    IF p_round IS NULL OR p_round < 1 THEN
        RAISE EXCEPTION 'Interview round must be at least 1';
    END IF;

    SELECT ja.placement_status, ja.applicant_id
    INTO v_old_status, v_applicant_id
    FROM public.job_applications ja
    WHERE ja.id = p_application_id;

    IF v_old_status IS NULL THEN
        RAISE EXCEPTION 'Application not found';
    END IF;

    IF v_old_status NOT IN ('shortlisted', 'interview_completed') THEN
        RAISE EXCEPTION 'Interview can only be scheduled for shortlisted or interview_completed applications';
    END IF;

    SELECT j.title INTO v_job_title
    FROM public.job_applications ja
    JOIN public.jobs j ON j.id = ja.job_id
    WHERE ja.id = p_application_id;

    UPDATE public.job_applications
    SET
        placement_status = 'interview_scheduled',
        interview_scheduled_at = p_scheduled_at,
        interview_round = p_round,
        interview_notes = p_notes,
        updated_at = v_now
    WHERE id = p_application_id;

    INSERT INTO public.activity_events (
        action_code, action_label, actor_id, actor_role, category,
        entity_type, entity_id, old_values, new_values, metadata
    )
    SELECT
        'placement_interview_schedule',
        'Scheduled interview',
        auth.uid(),
        p.role::text,
        'placement',
        'job_application',
        p_application_id,
        jsonb_build_object('placement_status', v_old_status),
        jsonb_build_object(
            'placement_status', 'interview_scheduled',
            'interview_scheduled_at', p_scheduled_at,
            'interview_round', p_round,
            'interview_notes', p_notes
        ),
        jsonb_build_object('application_id', p_application_id)
    FROM public.profiles p
    WHERE p.id = auth.uid();

    IF v_applicant_id IS NOT NULL THEN
        INSERT INTO public.notifications (
            recipient_id, type, title, message, link, metadata, is_read, created_at
        ) VALUES (
            v_applicant_id,
            'application_status',
            'Interview Scheduled',
            COALESCE(
                'Your interview for "' || v_job_title || '" has been scheduled for ' ||
                to_char(p_scheduled_at AT TIME ZONE 'Asia/Kolkata', 'DD Mon YYYY, HH12:MI AM') || ' IST' ||
                CASE WHEN p_notes IS NOT NULL AND btrim(p_notes) <> '' THEN '. Notes: ' || p_notes ELSE '' END,
                'Your interview has been scheduled for ' ||
                to_char(p_scheduled_at AT TIME ZONE 'Asia/Kolkata', 'DD Mon YYYY, HH12:MI AM') || ' IST'
            ),
            '/placement/status',
            jsonb_build_object(
                'application_id', p_application_id,
                'interview_scheduled_at', p_scheduled_at,
                'interview_round', p_round
            ),
            false,
            v_now
        );
    END IF;
END;
$$;


ALTER FUNCTION "public"."schedule_interview"("p_application_id" "uuid", "p_scheduled_at" timestamp with time zone, "p_round" integer, "p_notes" "text") OWNER TO "postgres";

REVOKE ALL ON FUNCTION public.schedule_interview(uuid, timestamptz, integer, text) FROM PUBLIC, anon;
GRANT ALL ON FUNCTION public.schedule_interview(uuid, timestamptz, integer, text) TO authenticated, service_role;
CREATE OR REPLACE FUNCTION "public"."update_application_pipeline_status"("p_application_id" "uuid", "p_new_status" "text", "p_notes" "text" DEFAULT NULL::"text") RETURNS "void"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_is_admin boolean;
  v_old_status text;
  v_allowed boolean := false;
  v_shortlisted_at timestamp with time zone := NULL;
  v_now timestamp with time zone := now();
BEGIN
  PERFORM public.require_feature_flag('placements_enabled');

  v_is_admin := public.fc_is_placement_admin();

  IF NOT v_is_admin THEN
    RAISE EXCEPTION 'Admin access required';
  END IF;

  IF p_application_id IS NULL THEN
    RAISE EXCEPTION 'Application ID is required';
  END IF;

  SELECT ja.placement_status INTO v_old_status
  FROM public.job_applications ja
  WHERE ja.id = p_application_id
  FOR UPDATE;

  IF v_old_status IS NULL THEN
    RAISE EXCEPTION 'Application not found';
  END IF;

  IF v_old_status = p_new_status THEN
    RETURN;
  END IF;

  v_allowed := (
    (v_old_status = 'applied' AND p_new_status IN ('in_review', 'rejected', 'withdrawn')) OR
    (v_old_status = 'in_review' AND p_new_status IN ('shortlisted', 'rejected', 'withdrawn')) OR
    (v_old_status = 'shortlisted' AND p_new_status IN ('interview_scheduled', 'rejected', 'withdrawn')) OR
    (v_old_status = 'interview_scheduled' AND p_new_status IN ('interview_completed', 'rejected', 'withdrawn')) OR
    (v_old_status = 'interview_completed' AND p_new_status IN ('interview_scheduled', 'rejected', 'withdrawn')) OR
    (v_old_status = 'offered' AND p_new_status IN ('hired', 'rejected', 'withdrawn')) OR
    (v_old_status IN ('rejected', 'withdrawn') AND p_new_status IN ('rejected', 'withdrawn'))
  );

  IF NOT v_allowed THEN
    RAISE EXCEPTION 'Invalid status transition from % to %', v_old_status, p_new_status;
  END IF;

  IF p_new_status = 'rejected' AND (p_notes IS NULL OR length(btrim(p_notes)) = 0) THEN
    RAISE EXCEPTION 'Rejection reason is required';
  END IF;

  IF p_new_status = 'shortlisted' THEN
    v_shortlisted_at := v_now;
  END IF;

  UPDATE public.job_applications
  SET
    placement_status = p_new_status,
    placement_notes = CASE
      WHEN p_notes IS NOT NULL THEN p_notes
      ELSE placement_notes
    END,
    shortlisted_at = COALESCE(v_shortlisted_at, shortlisted_at),
    updated_at = v_now
  WHERE id = p_application_id;

  INSERT INTO public.activity_events (
    action_code, action_label, actor_id, actor_role,
    category, entity_type, entity_id, old_values, new_values, metadata
  )
  SELECT
    'placement_pipeline_status_update',
    'Updated application pipeline status',
    auth.uid(),
    p.role::text,
    'placement',
    'job_application',
    p_application_id,
    jsonb_build_object('placement_status', v_old_status),
    jsonb_build_object('placement_status', p_new_status, 'notes', p_notes),
    jsonb_build_object('application_id', p_application_id)
  FROM public.profiles p
  WHERE p.id = auth.uid();
END $$;


ALTER FUNCTION "public"."update_application_pipeline_status"("p_application_id" "uuid", "p_new_status" "text", "p_notes" "text") OWNER TO "postgres";

REVOKE ALL ON FUNCTION public.update_application_pipeline_status(uuid, text, text) FROM PUBLIC, anon;
GRANT ALL ON FUNCTION public.update_application_pipeline_status(uuid, text, text) TO authenticated, service_role;
CREATE OR REPLACE FUNCTION "public"."update_placement_drive_status"("p_drive_id" "uuid", "p_new_status" "text") RETURNS "void"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public'
    AS $$
declare
  v_old_status text;
begin
  SELECT status INTO v_old_status
    FROM public.placement_drives
    WHERE id = p_drive_id
    FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Placement drive not found: %', p_drive_id
      USING ERRCODE = 'P0002';
  END IF;

  IF NOT public.is_valid_drive_status_transition(v_old_status, p_new_status) THEN
    RAISE EXCEPTION 'Invalid drive status transition from % to %',
      v_old_status, p_new_status
      USING ERRCODE = '23514';
  END IF;

  UPDATE public.placement_drives
    SET status = p_new_status,
        updated_at = now()
    WHERE id = p_drive_id;
end;
$$;


ALTER FUNCTION "public"."update_placement_drive_status"("p_drive_id" "uuid", "p_new_status" "text") OWNER TO "postgres";

REVOKE ALL ON FUNCTION public.update_placement_drive_status(uuid, text) FROM PUBLIC, anon;
GRANT ALL ON FUNCTION public.update_placement_drive_status(uuid, text) TO authenticated, service_role;
CREATE OR REPLACE FUNCTION "public"."notify_referral_conversion"() RETURNS "trigger"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_alumni_id UUID;
  v_job_title TEXT;
  v_notification_type TEXT;
  v_notification_title TEXT;
  v_notification_message TEXT;
BEGIN
  SELECT NEW.shared_by_profile_id INTO v_alumni_id;

  IF v_alumni_id IS NULL THEN
    RETURN NEW;
  END IF;

  SELECT j.title INTO v_job_title
  FROM public.jobs j
  WHERE j.id = NEW.job_id;

  IF TG_OP = 'UPDATE' THEN
    IF NEW.converted_to_application_at IS NOT NULL AND OLD.converted_to_application_at IS NULL THEN
      v_notification_type := 'application_status';
      v_notification_title := 'Referral Converted to Application';
      v_notification_message := COALESCE(
        'Your referral for "' || v_job_title || '" has been converted to an application!',
        'One of your referrals has been converted to an application!'
      );
    ELSIF NEW.converted_to_offer_at IS NOT NULL AND OLD.converted_to_offer_at IS NULL THEN
      v_notification_type := 'offer_letter_received';
      v_notification_title := 'Referral Led to an Offer!';
      v_notification_message := COALESCE(
        'Your referral for "' || v_job_title || '" has resulted in an offer!',
        'One of your referrals has resulted in an offer!'
      );
    ELSIF NEW.outcome_status = 'hired' AND (OLD.outcome_status IS NULL OR OLD.outcome_status <> 'hired') THEN
      v_notification_type := 'application_status';
      v_notification_title := 'Referral Led to a Hire!';
      v_notification_message := COALESCE(
        'Your referral for "' || v_job_title || '" has been hired! Congratulations!',
        'One of your referrals has been hired! Congratulations!'
      );
    ELSE
      RETURN NEW;
    END IF;
  ELSE
    RETURN NEW;
  END IF;

  INSERT INTO public.notifications (
    recipient_id, type, title, message, link, metadata, is_read, created_at
  ) VALUES (
    v_alumni_id,
    v_notification_type,
    v_notification_title,
    v_notification_message,
    '/placement/status',
    jsonb_build_object(
      'referral_id', NEW.id,
      'job_id', NEW.job_id,
      'outcome_status', NEW.outcome_status
    ),
    false,
    now()
  );

  RETURN NEW;
END;
$$;


ALTER FUNCTION "public"."notify_referral_conversion"() OWNER TO "postgres";

REVOKE ALL ON FUNCTION public.notify_referral_conversion() FROM PUBLIC, anon;
GRANT ALL ON FUNCTION public.notify_referral_conversion() TO authenticated, service_role;
CREATE OR REPLACE FUNCTION "public"."populate_alumni_referral_on_apply"() RETURNS "trigger"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_job RECORD;
  v_existing_referral_id uuid;
BEGIN
  SELECT id, job_origin, shared_by_profile_id, placement_drive_id
  INTO v_job
  FROM public.jobs
  WHERE id = NEW.job_id;

  IF v_job.id IS NULL THEN
    RETURN NEW;
  END IF;

  IF v_job.job_origin != 'alumni_shared' OR v_job.shared_by_profile_id IS NULL THEN
    RETURN NEW;
  END IF;

  SELECT id INTO v_existing_referral_id
  FROM public.alumni_referrals
  WHERE job_id = NEW.job_id
    AND shared_by_profile_id = v_job.shared_by_profile_id
    AND (applicant_id = NEW.applicant_id OR applicant_id IS NULL);

  IF v_existing_referral_id IS NOT NULL THEN
    UPDATE public.alumni_referrals
    SET
      applicant_id = NEW.applicant_id,
      job_application_id = NEW.id,
      converted_to_application_at = now(),
      outcome_status = 'applied',
      updated_at = now()
    WHERE id = v_existing_referral_id;
  ELSE
    INSERT INTO public.alumni_referrals (
      job_id, shared_by_profile_id, applicant_id, job_application_id,
      converted_to_application_at, outcome_status, created_at, updated_at
    ) VALUES (
      NEW.job_id, v_job.shared_by_profile_id, NEW.applicant_id, NEW.id,
      now(), 'applied', now(), now()
    );
  END IF;

  RETURN NEW;
END $$;


ALTER FUNCTION "public"."populate_alumni_referral_on_apply"() OWNER TO "postgres";

REVOKE ALL ON FUNCTION public.populate_alumni_referral_on_apply() FROM PUBLIC, anon;
GRANT ALL ON FUNCTION public.populate_alumni_referral_on_apply() TO authenticated, service_role;
CREATE OR REPLACE FUNCTION "public"."update_alumni_referral_outcome"() RETURNS "trigger"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_new_outcome text;
BEGIN
  IF OLD.placement_status = NEW.placement_status THEN
    RETURN NEW;
  END IF;

  v_new_outcome := CASE NEW.placement_status
    WHEN 'shortlisted' THEN 'shortlisted'
    WHEN 'offered' THEN 'offered'
    WHEN 'hired' THEN 'hired'
    WHEN 'rejected' THEN 'rejected'
    WHEN 'withdrawn' THEN 'withdrawn'
    ELSE 'applied'
  END;

  UPDATE public.alumni_referrals
  SET
    outcome_status = v_new_outcome,
    converted_to_offer_at = CASE WHEN NEW.placement_status = 'offered' THEN now() ELSE converted_to_offer_at END,
    updated_at = now()
  WHERE job_application_id = NEW.id;

  RETURN NEW;
END $$;


ALTER FUNCTION "public"."update_alumni_referral_outcome"() OWNER TO "postgres";

REVOKE ALL ON FUNCTION public.update_alumni_referral_outcome() FROM PUBLIC, anon;
GRANT ALL ON FUNCTION public.update_alumni_referral_outcome() TO authenticated, service_role;

-- ============================================================================
-- 4. alumni_referrals table, indexes, triggers, RLS, grants
-- ============================================================================
CREATE TABLE IF NOT EXISTS public.alumni_referrals (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  tenant_id uuid DEFAULT public.current_tenant_id() NOT NULL,
  job_id uuid NOT NULL,
  shared_by_profile_id uuid NOT NULL,
  applicant_id uuid,
  job_application_id uuid,
  converted_to_application_at timestamptz,
  converted_to_offer_at timestamptz,
  outcome_status text DEFAULT 'pending',
  created_at timestamptz DEFAULT now() NOT NULL,
  updated_at timestamptz DEFAULT now() NOT NULL,
  CONSTRAINT alumni_referrals_outcome_status_check CHECK (outcome_status = ANY(ARRAY['pending','applied','shortlisted','offered','hired','rejected','withdrawn'])),
  CONSTRAINT alumni_referrals_pkey PRIMARY KEY (id),
  CONSTRAINT alumni_referrals_job_id_fkey FOREIGN KEY (job_id) REFERENCES public.jobs(id) ON DELETE CASCADE,
  CONSTRAINT alumni_referrals_applicant_id_fkey FOREIGN KEY (applicant_id) REFERENCES public.profiles(id) ON DELETE SET NULL,
  CONSTRAINT alumni_referrals_job_application_id_fkey FOREIGN KEY (job_application_id) REFERENCES public.job_applications(id) ON DELETE SET NULL,
  CONSTRAINT alumni_referrals_shared_by_profile_id_fkey FOREIGN KEY (shared_by_profile_id) REFERENCES public.profiles(id) ON DELETE CASCADE
);
ALTER TABLE public.alumni_referrals FORCE ROW LEVEL SECURITY;
ALTER TABLE public.alumni_referrals ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.alumni_referrals OWNER TO postgres;
COMMENT ON TABLE public.alumni_referrals IS 'Alumni referral tracking. Referrers see only their own impact summary.';

CREATE INDEX IF NOT EXISTS idx_alumni_referrals_applicant_id ON public.alumni_referrals(applicant_id) WHERE applicant_id IS NOT NULL;
CREATE INDEX IF NOT EXISTS idx_alumni_referrals_job_id ON public.alumni_referrals(job_id);
CREATE INDEX IF NOT EXISTS idx_alumni_referrals_shared_by_profile_id ON public.alumni_referrals(shared_by_profile_id);
CREATE INDEX IF NOT EXISTS idx_fk_alumni_referrals_4 ON public.alumni_referrals(applicant_id);
CREATE INDEX IF NOT EXISTS idx_fk_alumni_referrals_5 ON public.alumni_referrals(job_application_id);
CREATE UNIQUE INDEX IF NOT EXISTS uq_alumni_referrals_job_referrer_applicant ON public.alumni_referrals(job_id, shared_by_profile_id, applicant_id) WHERE applicant_id IS NOT NULL;

CREATE OR REPLACE TRIGGER trg_alumni_referrals_updated_at BEFORE UPDATE ON public.alumni_referrals FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();
CREATE OR REPLACE TRIGGER trg_populate_alumni_referral AFTER INSERT ON public.job_applications FOR EACH ROW EXECUTE FUNCTION public.populate_alumni_referral_on_apply();
CREATE OR REPLACE TRIGGER trg_referral_conversion_notify AFTER UPDATE ON public.alumni_referrals FOR EACH ROW EXECUTE FUNCTION public.notify_referral_conversion();
CREATE OR REPLACE TRIGGER trg_update_alumni_referral_outcome AFTER UPDATE OF placement_status ON public.job_applications FOR EACH ROW EXECUTE FUNCTION public.update_alumni_referral_outcome();

DROP POLICY IF EXISTS alumni_referrals_tenant_isolation ON public.alumni_referrals;
CREATE POLICY alumni_referrals_tenant_isolation ON public.alumni_referrals AS RESTRICTIVE FOR ALL TO authenticated USING (tenant_id = public.current_tenant_id()) WITH CHECK (tenant_id = public.current_tenant_id());

DROP POLICY IF EXISTS alumni_referrals_employer_select ON public.alumni_referrals;
CREATE POLICY alumni_referrals_employer_select ON public.alumni_referrals FOR SELECT TO authenticated USING ((EXISTS ( SELECT 1 FROM public.jobs j WHERE ((j.id = alumni_referrals.job_id) AND ((j.created_by = ( SELECT auth.uid() AS uid)) OR (j.employer_owner_id = ( SELECT auth.uid() AS uid)) OR (j.posted_by = ( SELECT auth.uid() AS uid)))))));

DROP POLICY IF EXISTS alumni_referrals_owner_insert ON public.alumni_referrals;
CREATE POLICY alumni_referrals_owner_insert ON public.alumni_referrals FOR ALL TO authenticated USING ((shared_by_profile_id = ( SELECT auth.uid() AS uid))) WITH CHECK ((shared_by_profile_id = ( SELECT auth.uid() AS uid)));

DROP POLICY IF EXISTS alumni_referrals_owner_select ON public.alumni_referrals;
CREATE POLICY alumni_referrals_owner_select ON public.alumni_referrals FOR SELECT TO authenticated USING ((shared_by_profile_id = ( SELECT auth.uid() AS uid)));

DROP POLICY IF EXISTS alumni_referrals_placement_staff_select ON public.alumni_referrals;
CREATE POLICY alumni_referrals_placement_staff_select ON public.alumni_referrals FOR SELECT TO authenticated USING ((public.fc_is_placement_officer() AND (COALESCE(( SELECT p.approval_status FROM public.profiles p WHERE (p.id = ( SELECT auth.uid() AS uid))), 'pending') = 'approved')));

GRANT ALL ON TABLE public.alumni_referrals TO authenticated, service_role;
REVOKE ALL ON TABLE public.alumni_referrals FROM PUBLIC, anon;

COMMIT;
