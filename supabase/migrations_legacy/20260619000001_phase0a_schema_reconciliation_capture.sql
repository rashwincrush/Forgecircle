-- ============================================================================
-- Phase 0A: Schema Reconciliation Capture Migration
-- ============================================================================
-- Purpose: Capture the live database source-of-truth definitions for core
-- tables that are referenced by the frontend but missing from the local
-- migration history. This migration is idempotent and non-destructive:
-- it uses CREATE ... IF NOT EXISTS / ADD CONSTRAINT IF NOT EXISTS.
--
-- It does NOT add any Placement Lite v1 feature tables or columns.
-- It does NOT drop existing data or tables.
--
-- Source of truth: live Supabase project dump + pg_catalog inspection.
-- Date: 2026-06-19
-- ============================================================================

-- Ensure required extensions exist.
CREATE EXTENSION IF NOT EXISTS "uuid-ossp" WITH SCHEMA extensions;
CREATE EXTENSION IF NOT EXISTS "pg_trgm" WITH SCHEMA extensions;

-- ============================================================================
-- 1. CUSTOM ENUMS used by the captured tables
-- ============================================================================

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_type t JOIN pg_namespace n ON n.oid = t.typnamespace
    WHERE n.nspname = 'public' AND t.typname = 'approval_status'
  ) THEN
    CREATE TYPE public.approval_status AS ENUM ('pending', 'approved', 'rejected');
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_type t JOIN pg_namespace n ON n.oid = t.typnamespace
    WHERE n.nspname = 'public' AND t.typname = 'job_education_level'
  ) THEN
    CREATE TYPE public.job_education_level AS ENUM (
      'high_school', 'diploma', 'bachelors', 'masters', 'phd', 'other'
    );
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_type t JOIN pg_namespace n ON n.oid = t.typnamespace
    WHERE n.nspname = 'public' AND t.typname = 'notification_module'
  ) THEN
    CREATE TYPE public.notification_module AS ENUM (
      'system', 'jobs', 'applications', 'messages', 'events', 'groups',
      'mentorship', 'news', 'alumni_giving', 'support', 'admin'
    );
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_type t JOIN pg_namespace n ON n.oid = t.typnamespace
    WHERE n.nspname = 'public' AND t.typname = 'notification_audience_enum'
  ) THEN
    CREATE TYPE public.notification_audience_enum AS ENUM ('user', 'admin', 'all');
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_type t JOIN pg_namespace n ON n.oid = t.typnamespace
    WHERE n.nspname = 'public' AND t.typname = 'notification_type_enum'
  ) THEN
    CREATE TYPE public.notification_type_enum AS ENUM (
      'system', 'message', 'new_message', 'connection', 'connection_request',
      'connection_accepted', 'event', 'event_created', 'event_published',
      'event_updated', 'event_reminder', 'job', 'job_posted', 'job_approved',
      'job_applied', 'job_application', 'job_application_status_change',
      'job_delete_request', 'job_approval', 'job_disabled', 'job_reactivated',
      'application', 'application_status', 'application_withdrawn',
      'offer_letter_received', 'offer_withdrawn', 'job_offer_response',
      'offer_expired', 'mentorship', 'mentorship_request', 'mentorship_accepted',
      'mentorship_request_accepted', 'mentorship_request_rejected',
      'mentorship_request_expired', 'mentorship_request_created',
      'mentorship_request_confirmation', 'mentorship_request_cancelled_by_user',
      'mentorship_relationship_started', 'mentorship_relationship_completed',
      'mentorship_relationship_terminated', 'mentorship_capacity_full',
      'group', 'group_join_request', 'group_join_approved', 'group_join_rejected',
      'group_membership_approved', 'group_membership_rejected', 'group_admin_risk',
      'group_invite_received', 'group_invite_accepted', 'group_approved',
      'group_rejected', 'group_deleted', 'content_approved', 'content_rejected',
      'resume', 'alert'
    );
  END IF;
END $$;

-- ============================================================================
-- 2. CORE TABLES (dependency order)
-- ============================================================================

-- -------------------------------
-- companies
-- -------------------------------
CREATE TABLE IF NOT EXISTS public.companies (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    name text NOT NULL,
    logo_url text,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    created_by uuid,
    is_deleted boolean DEFAULT false NOT NULL,
    is_public boolean DEFAULT true NOT NULL
);

-- -------------------------------
-- company_team_members
-- -------------------------------
CREATE TABLE IF NOT EXISTS public.company_team_members (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    company_id uuid NOT NULL,
    user_id uuid NOT NULL,
    role text DEFAULT 'member'::text NOT NULL,
    permissions jsonb DEFAULT '{"edit_jobs": false, "view_jobs": true, "view_applications": true, "manage_applications": false}'::jsonb,
    invited_by uuid,
    invited_at timestamp with time zone DEFAULT now(),
    joined_at timestamp with time zone,
    is_active boolean DEFAULT true,
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone DEFAULT now()
);

-- -------------------------------
-- feature_flags
-- -------------------------------
CREATE TABLE IF NOT EXISTS public.feature_flags (
    key text NOT NULL,
    enabled boolean DEFAULT false NOT NULL
);

-- -------------------------------
-- jobs
-- -------------------------------
CREATE TABLE IF NOT EXISTS public.jobs (
    id uuid DEFAULT extensions.uuid_generate_v4() NOT NULL,
    title text NOT NULL,
    company_name text,
    location text,
    job_type text,
    description text,
    requirements text,
    salary_range text,
    application_url text,
    contact_email text,
    expires_at timestamp with time zone,
    posted_by uuid DEFAULT auth.uid() NOT NULL,
    is_active boolean DEFAULT true,
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone DEFAULT now(),
    education_required text,
    required_skills text,
    deadline timestamp with time zone,
    experience_required text,
    education_level text,
    external_url text,
    industry text,
    application_instructions text,
    user_id uuid,
    is_approved boolean DEFAULT false,
    company_id uuid,
    apply_url text,
    is_verified boolean DEFAULT false NOT NULL,
    created_by uuid,
    primary_role text,
    approval_status public.approval_status DEFAULT 'pending'::public.approval_status NOT NULL,
    reviewed_by uuid,
    reviewed_at timestamp with time zone,
    is_rejected boolean DEFAULT false,
    rejection_reason text,
    application_deadline timestamp with time zone,
    department text,
    experience_level text,
    salary_min bigint,
    salary_max bigint,
    skills text[],
    status text DEFAULT 'draft'::text,
    open_at timestamp with time zone,
    close_at timestamp with time zone,
    logo_url text,
    source_type text GENERATED ALWAYS AS (
        CASE
            WHEN (COALESCE(apply_url, application_url, external_url) IS NOT NULL) THEN 'quick_link'::text
            ELSE 'in_app'::text
        END
    ) STORED,
    education_requirements public.job_education_level[] DEFAULT '{}'::public.job_education_level[],
    contact_name text,
    contact_phone text,
    e2e_run_id text,
    shared_by_profile_id uuid,
    raw_job_text text,
    job_origin text DEFAULT 'employer_posted'::text NOT NULL,
    employer_owner_id uuid,
    application_management_enabled boolean DEFAULT true NOT NULL,
    external_apply_url text,
    archived_at timestamp with time zone,
    archived_by uuid,
    CONSTRAINT chk_jobs_can_open CHECK ((status <> 'open'::text) OR ((title IS NOT NULL) AND (job_type IS NOT NULL) AND (location IS NOT NULL) AND (COALESCE(length(TRIM(BOTH FROM description)), 0) > 0) AND ((application_url IS NOT NULL) OR (contact_email IS NOT NULL)))),
    CONSTRAINT chk_jobs_ready_when_active CHECK ((status <> 'active'::text) OR (((COALESCE(NULLIF(btrim(application_url), ''::text), NULLIF(btrim(external_url), ''::text)) IS NOT NULL) AND (application_deadline IS NOT NULL) AND (COALESCE(length(btrim(title)), 0) > 0)) OR ((COALESCE(length(btrim(title)), 0) > 0) AND (COALESCE(length(btrim(job_type)), 0) > 0) AND (COALESCE(length(btrim(location)), 0) > 0) AND (COALESCE(length(btrim(description)), 0) > 0) AND ((contact_email IS NOT NULL) OR (apply_url IS NOT NULL))))),
    CONSTRAINT jobs_application_management_origin_chk CHECK ((job_origin = 'employer_posted'::text) OR (application_management_enabled = false)),
    CONSTRAINT jobs_application_url_check CHECK ((application_url IS NULL) OR (application_url ~* '^(https://|mailto:)'::text)),
    CONSTRAINT jobs_application_url_valid CHECK ((application_url IS NULL) OR (application_url ~* '^(https://|mailto:)'::text)),
    CONSTRAINT jobs_company_name_max_23 CHECK ((company_name IS NULL) OR (char_length(company_name) <= 23)));

-- Note: additional constraints (salary, external target, status, job_origin) are added
-- in a separate idempotent block below to keep the CREATE TABLE readable.

-- -------------------------------
-- job_applications
-- -------------------------------
CREATE TABLE IF NOT EXISTS public.job_applications (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    job_id uuid,
    applicant_id uuid DEFAULT auth.uid(),
    resume_url text,
    cover_letter text,
    status text DEFAULT 'submitted'::text,
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone DEFAULT now(),
    submitted_at timestamp with time zone DEFAULT now(),
    job_owner uuid,
    resume_path text,
    version integer DEFAULT 1,
    rejection_reason text,
    employer_internal_notes text,
    offer_letter_url text,
    internal_notes text,
    employer_rating integer,
    tags text[] DEFAULT '{}'::text[],
    interview_scheduled_at timestamp with time zone,
    interview_notes text,
    last_status_changed_at timestamp with time zone DEFAULT now(),
    status_changed_by uuid,
    employer_message_sent_at timestamp with time zone,
    employer_message_content text,
    offer_response_status text,
    offer_response_timestamp timestamp with time zone,
    offer_expiry_date date,
    offer_letter_signed_url text,
    withdrawal_reason text,
    withdrawn_at timestamp with time zone,
    e2e_run_id text,
    CONSTRAINT job_applications_employer_rating_check CHECK ((employer_rating >= 1) AND (employer_rating <= 5)),
    CONSTRAINT job_applications_offer_response_status_check CHECK (offer_response_status = ANY (ARRAY['pending'::text, 'accepted'::text, 'declined'::text, 'expired'::text])),
    CONSTRAINT job_applications_status_chk CHECK (status = ANY (ARRAY['submitted'::text, 'under_review'::text, 'shortlisted'::text, 'interviewing'::text, 'offered'::text, 'hired'::text, 'rejected'::text, 'withdrawn'::text]))
);

-- -------------------------------
-- offer_letters
-- -------------------------------
CREATE TABLE IF NOT EXISTS public.offer_letters (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    job_id uuid NOT NULL,
    application_id uuid NOT NULL,
    employer_id uuid NOT NULL,
    applicant_id uuid NOT NULL,
    file_path text NOT NULL,
    file_name text NOT NULL,
    sent_at timestamp with time zone DEFAULT now(),
    viewed_at timestamp with time zone,
    status text DEFAULT 'sent'::text NOT NULL,
    notes text,
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone DEFAULT now(),
    expires_at timestamp with time zone,
    CONSTRAINT offer_letters_status_check CHECK (status = ANY (ARRAY['draft'::text, 'sent'::text, 'viewed'::text, 'accepted'::text, 'declined'::text, 'withdrawn'::text, 'expired'::text]))
);

-- -------------------------------
-- notifications
-- -------------------------------
CREATE TABLE IF NOT EXISTS public.notifications (
    id uuid DEFAULT extensions.uuid_generate_v4() NOT NULL,
    title text,
    message text NOT NULL,
    link text,
    is_read boolean DEFAULT false,
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone DEFAULT now(),
    type text DEFAULT 'system'::text NOT NULL,
    recipient_id uuid NOT NULL,
    sender_id uuid,
    event_id uuid,
    profile_id uuid,
    read_at timestamp with time zone,
    user_id uuid,
    metadata jsonb DEFAULT '{}'::jsonb NOT NULL,
    body text,
    module public.notification_module DEFAULT 'system'::public.notification_module NOT NULL,
    type_enum public.notification_type_enum,
    idempotency_key text,
    audience public.notification_audience_enum DEFAULT 'user'::public.notification_audience_enum,
    tenant_id uuid,
    is_bell_visible boolean,
    group_id uuid,
    subject_user_id uuid,
    e2e_run_id text,
    CONSTRAINT chk_notifications_link_format CHECK ((link IS NULL) OR (link ~ '^/[A-Za-z0-9_./?&=%:-]*$'::text)),
    CONSTRAINT chk_notifications_type CHECK (type = ANY (ARRAY['system'::text, 'message'::text, 'new_message'::text, 'connection'::text, 'connection_request'::text, 'connection_accepted'::text, 'event'::text, 'event_created'::text, 'event_published'::text, 'event_updated'::text, 'event_reminder'::text, 'job'::text, 'job_posted'::text, 'job_approved'::text, 'job_applied'::text, 'job_application'::text, 'job_application_status_change'::text, 'job_delete_request'::text, 'job_approval'::text, 'job_disabled'::text, 'job_reactivated'::text, 'application'::text, 'application_status'::text, 'application_withdrawn'::text, 'offer_letter_received'::text, 'offer_withdrawn'::text, 'job_offer_response'::text, 'offer_expired'::text, 'mentorship'::text, 'mentorship_request'::text, 'mentorship_accepted'::text, 'mentorship_request_accepted'::text, 'mentorship_request_rejected'::text, 'mentorship_request_expired'::text, 'mentorship_request_created'::text, 'mentorship_request_confirmation'::text, 'mentorship_request_cancelled_by_user'::text, 'mentorship_relationship_started'::text, 'mentorship_relationship_completed'::text, 'mentorship_relationship_terminated'::text, 'mentorship_capacity_full'::text, 'group'::text, 'group_join_request'::text, 'group_join_approved'::text, 'group_join_rejected'::text, 'group_membership_approved'::text, 'group_membership_rejected'::text, 'group_admin_risk'::text, 'group_invite_received'::text, 'group_invite_accepted'::text, 'group_approved'::text, 'group_rejected'::text, 'group_deleted'::text, 'content_approved'::text, 'content_rejected'::text, 'resume'::text, 'alert'::text])),
    CONSTRAINT notifications_link_internal_only CHECK ((link IS NULL) OR ((link ~ '^/[^/].*$'::text) AND (link !~~ '% %'::text) AND (length(link) <= 500)))
);

-- ============================================================================
-- 3. PRIMARY / UNIQUE CONSTRAINTS (idempotent)
-- ============================================================================

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'companies_pkey') THEN
    ALTER TABLE public.companies DROP CONSTRAINT IF EXISTS companies_pkey, ADD CONSTRAINT companies_pkey PRIMARY KEY (id);
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'companies_name_key') THEN
    ALTER TABLE public.companies DROP CONSTRAINT IF EXISTS companies_name_key, ADD CONSTRAINT companies_name_key UNIQUE (name);
  END IF;

  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'company_team_members_pkey') THEN
    ALTER TABLE public.company_team_members DROP CONSTRAINT IF EXISTS company_team_members_pkey, ADD CONSTRAINT company_team_members_pkey PRIMARY KEY (id);
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'company_team_members_company_id_user_id_key') THEN
    ALTER TABLE public.company_team_members DROP CONSTRAINT IF EXISTS company_team_members_company_id_user_id_key, ADD CONSTRAINT company_team_members_company_id_user_id_key UNIQUE (company_id, user_id);
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'company_team_members_role_check') THEN
    ALTER TABLE public.company_team_members DROP CONSTRAINT IF EXISTS company_team_members_role_check, ADD CONSTRAINT company_team_members_role_check CHECK (role = ANY (ARRAY['owner'::text, 'admin'::text, 'member'::text, 'viewer'::text]));
  END IF;

  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'feature_flags_pkey') THEN
    ALTER TABLE public.feature_flags DROP CONSTRAINT IF EXISTS feature_flags_pkey, ADD CONSTRAINT feature_flags_pkey PRIMARY KEY (key);
  END IF;

  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'jobs_pkey') THEN
    ALTER TABLE public.jobs DROP CONSTRAINT IF EXISTS jobs_pkey, ADD CONSTRAINT jobs_pkey PRIMARY KEY (id);
  END IF;

  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'job_applications_pkey') THEN
    ALTER TABLE public.job_applications DROP CONSTRAINT IF EXISTS job_applications_pkey, ADD CONSTRAINT job_applications_pkey PRIMARY KEY (id);
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'job_applications_job_id_applicant_id_key') THEN
    ALTER TABLE public.job_applications DROP CONSTRAINT IF EXISTS job_applications_job_id_applicant_id_key, ADD CONSTRAINT job_applications_job_id_applicant_id_key UNIQUE (job_id, applicant_id);
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'uq_job_applications_applicant_job') THEN
    ALTER TABLE public.job_applications DROP CONSTRAINT IF EXISTS uq_job_applications_applicant_job, ADD CONSTRAINT uq_job_applications_applicant_job UNIQUE (applicant_id, job_id);
  END IF;

  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'offer_letters_pkey') THEN
    ALTER TABLE public.offer_letters DROP CONSTRAINT IF EXISTS offer_letters_pkey, ADD CONSTRAINT offer_letters_pkey PRIMARY KEY (id);
  END IF;

  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'notifications_pkey') THEN
    ALTER TABLE public.notifications DROP CONSTRAINT IF EXISTS notifications_pkey, ADD CONSTRAINT notifications_pkey PRIMARY KEY (id);
  END IF;
END $$;

-- ============================================================================
-- 4. FOREIGN KEY CONSTRAINTS (idempotent)
-- ============================================================================

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'companies_created_by_fkey') THEN
    ALTER TABLE public.companies DROP CONSTRAINT IF EXISTS companies_created_by_fkey, ADD CONSTRAINT companies_created_by_fkey FOREIGN KEY (created_by) REFERENCES public.profiles(id);
  END IF;

  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'company_team_members_company_id_fkey') THEN
    ALTER TABLE public.company_team_members DROP CONSTRAINT IF EXISTS company_team_members_company_id_fkey, ADD CONSTRAINT company_team_members_company_id_fkey FOREIGN KEY (company_id) REFERENCES public.companies(id);
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'company_team_members_invited_by_fkey') THEN
    ALTER TABLE public.company_team_members DROP CONSTRAINT IF EXISTS company_team_members_invited_by_fkey, ADD CONSTRAINT company_team_members_invited_by_fkey FOREIGN KEY (invited_by) REFERENCES public.profiles(id);
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'company_team_members_user_id_fkey') THEN
    ALTER TABLE public.company_team_members DROP CONSTRAINT IF EXISTS company_team_members_user_id_fkey, ADD CONSTRAINT company_team_members_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id);
  END IF;

  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'fk_jobs_company_id') THEN
    ALTER TABLE public.jobs DROP CONSTRAINT IF EXISTS fk_jobs_company_id, ADD CONSTRAINT fk_jobs_company_id FOREIGN KEY (company_id) REFERENCES public.companies(id);
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'jobs_archived_by_fkey') THEN
    ALTER TABLE public.jobs DROP CONSTRAINT IF EXISTS jobs_archived_by_fkey, ADD CONSTRAINT jobs_archived_by_fkey FOREIGN KEY (archived_by) REFERENCES public.profiles(id);
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'jobs_employer_owner_id_fkey') THEN
    ALTER TABLE public.jobs DROP CONSTRAINT IF EXISTS jobs_employer_owner_id_fkey, ADD CONSTRAINT jobs_employer_owner_id_fkey FOREIGN KEY (employer_owner_id) REFERENCES public.profiles(id);
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'jobs_posted_by_fkey') THEN
    ALTER TABLE public.jobs DROP CONSTRAINT IF EXISTS jobs_posted_by_fkey, ADD CONSTRAINT jobs_posted_by_fkey FOREIGN KEY (posted_by) REFERENCES public.profiles(id);
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'jobs_reviewed_by_fkey') THEN
    ALTER TABLE public.jobs DROP CONSTRAINT IF EXISTS jobs_reviewed_by_fkey, ADD CONSTRAINT jobs_reviewed_by_fkey FOREIGN KEY (reviewed_by) REFERENCES public.profiles(id);
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'jobs_shared_by_profile_id_fkey') THEN
    ALTER TABLE public.jobs DROP CONSTRAINT IF EXISTS jobs_shared_by_profile_id_fkey, ADD CONSTRAINT jobs_shared_by_profile_id_fkey FOREIGN KEY (shared_by_profile_id) REFERENCES public.profiles(id);
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'jobs_user_id_fkey') THEN
    ALTER TABLE public.jobs DROP CONSTRAINT IF EXISTS jobs_user_id_fkey, ADD CONSTRAINT jobs_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id);
  END IF;

  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'job_applications_applicant_id_fkey') THEN
    ALTER TABLE public.job_applications DROP CONSTRAINT IF EXISTS job_applications_applicant_id_fkey, ADD CONSTRAINT job_applications_applicant_id_fkey FOREIGN KEY (applicant_id) REFERENCES public.profiles(id);
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'job_applications_job_id_fkey') THEN
    ALTER TABLE public.job_applications DROP CONSTRAINT IF EXISTS job_applications_job_id_fkey, ADD CONSTRAINT job_applications_job_id_fkey FOREIGN KEY (job_id) REFERENCES public.jobs(id);
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'job_applications_status_changed_by_fkey') THEN
    ALTER TABLE public.job_applications DROP CONSTRAINT IF EXISTS job_applications_status_changed_by_fkey, ADD CONSTRAINT job_applications_status_changed_by_fkey FOREIGN KEY (status_changed_by) REFERENCES public.profiles(id);
  END IF;

  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'offer_letters_application_id_fkey') THEN
    ALTER TABLE public.offer_letters DROP CONSTRAINT IF EXISTS offer_letters_application_id_fkey, ADD CONSTRAINT offer_letters_application_id_fkey FOREIGN KEY (application_id) REFERENCES public.job_applications(id);
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'offer_letters_job_id_fkey') THEN
    ALTER TABLE public.offer_letters DROP CONSTRAINT IF EXISTS offer_letters_job_id_fkey, ADD CONSTRAINT offer_letters_job_id_fkey FOREIGN KEY (job_id) REFERENCES public.jobs(id);
  END IF;

  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'fk_notification_event') THEN
    ALTER TABLE public.notifications DROP CONSTRAINT IF EXISTS fk_notification_event, ADD CONSTRAINT fk_notification_event FOREIGN KEY (event_id) REFERENCES public.events(id);
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'fk_notification_recipient') THEN
    ALTER TABLE public.notifications DROP CONSTRAINT IF EXISTS fk_notification_recipient, ADD CONSTRAINT fk_notification_recipient FOREIGN KEY (recipient_id) REFERENCES public.profiles(id);
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'fk_notification_sender') THEN
    ALTER TABLE public.notifications DROP CONSTRAINT IF EXISTS fk_notification_sender, ADD CONSTRAINT fk_notification_sender FOREIGN KEY (sender_id) REFERENCES public.profiles(id);
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'fk_notifications_recipient') THEN
    ALTER TABLE public.notifications DROP CONSTRAINT IF EXISTS fk_notifications_recipient, ADD CONSTRAINT fk_notifications_recipient FOREIGN KEY (recipient_id) REFERENCES public.profiles(id);
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'fk_notifications_sender') THEN
    ALTER TABLE public.notifications DROP CONSTRAINT IF EXISTS fk_notifications_sender, ADD CONSTRAINT fk_notifications_sender FOREIGN KEY (sender_id) REFERENCES public.profiles(id);
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'notifications_profile_id_fkey') THEN
    ALTER TABLE public.notifications DROP CONSTRAINT IF EXISTS notifications_profile_id_fkey, ADD CONSTRAINT notifications_profile_id_fkey FOREIGN KEY (profile_id) REFERENCES public.profiles(id);
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'notifications_recipient_fk') THEN
    ALTER TABLE public.notifications DROP CONSTRAINT IF EXISTS notifications_recipient_fk, ADD CONSTRAINT notifications_recipient_fk FOREIGN KEY (recipient_id) REFERENCES public.profiles(id);
  END IF;
END $$;

-- ============================================================================
-- 5. ROW LEVEL SECURITY enable
-- ============================================================================

ALTER TABLE IF EXISTS public.jobs ENABLE ROW LEVEL SECURITY;
ALTER TABLE IF EXISTS public.job_applications ENABLE ROW LEVEL SECURITY;
ALTER TABLE IF EXISTS public.companies ENABLE ROW LEVEL SECURITY;
ALTER TABLE IF EXISTS public.company_team_members ENABLE ROW LEVEL SECURITY;
ALTER TABLE IF EXISTS public.offer_letters ENABLE ROW LEVEL SECURITY;
ALTER TABLE IF EXISTS public.notifications ENABLE ROW LEVEL SECURITY;
ALTER TABLE IF EXISTS public.feature_flags ENABLE ROW LEVEL SECURITY;

-- ============================================================================
-- 6. MINIMUM ESSENTIAL INDEXES (idempotent)
-- ============================================================================

CREATE INDEX IF NOT EXISTS idx_companies_created_by ON public.companies USING btree (created_by);
CREATE INDEX IF NOT EXISTS idx_company_team_members_company_id ON public.company_team_members USING btree (company_id);
CREATE INDEX IF NOT EXISTS idx_company_team_members_user_id ON public.company_team_members USING btree (user_id);
CREATE INDEX IF NOT EXISTS idx_jobs_company_id ON public.jobs USING btree (company_id);
CREATE INDEX IF NOT EXISTS idx_jobs_created_by ON public.jobs USING btree (created_by);
CREATE INDEX IF NOT EXISTS idx_jobs_posted_by ON public.jobs USING btree (posted_by);
CREATE INDEX IF NOT EXISTS idx_jobs_shared_by_profile_id ON public.jobs USING btree (shared_by_profile_id);
CREATE INDEX IF NOT EXISTS idx_jobs_employer_owner_id ON public.jobs USING btree (employer_owner_id);
CREATE INDEX IF NOT EXISTS idx_jobs_status_approved_active ON public.jobs USING btree (is_active, is_approved);
CREATE INDEX IF NOT EXISTS idx_jobs_active_approved_created ON public.jobs USING btree (is_active, is_approved, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_job_applications_applicant_id ON public.job_applications USING btree (applicant_id);
CREATE INDEX IF NOT EXISTS idx_job_applications_job_id ON public.job_applications USING btree (job_id);
CREATE INDEX IF NOT EXISTS idx_job_applications_status ON public.job_applications USING btree (status);
CREATE INDEX IF NOT EXISTS idx_offer_letters_job_id ON public.offer_letters USING btree (job_id);
CREATE INDEX IF NOT EXISTS idx_offer_letters_application_id ON public.offer_letters USING btree (application_id);
CREATE INDEX IF NOT EXISTS idx_offer_letters_employer_id ON public.offer_letters USING btree (employer_id);
CREATE INDEX IF NOT EXISTS idx_offer_letters_applicant_id ON public.offer_letters USING btree (applicant_id);
CREATE INDEX IF NOT EXISTS idx_notifications_recipient_id ON public.notifications USING btree (recipient_id);
CREATE INDEX IF NOT EXISTS idx_notifications_recipient_created_at ON public.notifications USING btree (recipient_id, created_at DESC);

-- ============================================================================
-- 7. ADDITIONAL CHECK CONSTRAINTS for jobs (idempotent)
-- ============================================================================

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'jobs_external_target_at_most_one') THEN
    ALTER TABLE public.jobs DROP CONSTRAINT IF EXISTS jobs_external_target_at_most_one, ADD CONSTRAINT jobs_external_target_at_most_one CHECK ((((apply_url IS NOT NULL))::integer + ((application_url IS NOT NULL))::integer + ((external_url IS NOT NULL))::integer) <= 1);
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'jobs_job_origin_chk') THEN
    ALTER TABLE public.jobs DROP CONSTRAINT IF EXISTS jobs_job_origin_chk, ADD CONSTRAINT jobs_job_origin_chk CHECK (job_origin = ANY (ARRAY['employer_posted'::text, 'alumni_shared'::text, 'admin_shared'::text]));
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'jobs_salary_max_nonneg') THEN
    ALTER TABLE public.jobs DROP CONSTRAINT IF EXISTS jobs_salary_max_nonneg, ADD CONSTRAINT jobs_salary_max_nonneg CHECK ((salary_max IS NULL) OR (salary_max >= 0));
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'jobs_salary_min_le_max') THEN
    ALTER TABLE public.jobs DROP CONSTRAINT IF EXISTS jobs_salary_min_le_max, ADD CONSTRAINT jobs_salary_min_le_max CHECK ((salary_min IS NULL) OR (salary_max IS NULL) OR (salary_min <= salary_max));
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'jobs_salary_min_nonneg') THEN
    ALTER TABLE public.jobs DROP CONSTRAINT IF EXISTS jobs_salary_min_nonneg, ADD CONSTRAINT jobs_salary_min_nonneg CHECK ((salary_min IS NULL) OR (salary_min >= 0));
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'jobs_status_check') THEN
    ALTER TABLE public.jobs DROP CONSTRAINT IF EXISTS jobs_status_check, ADD CONSTRAINT jobs_status_check CHECK (status = ANY (ARRAY['active'::text, 'closed'::text, 'draft'::text]));
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'valid_status') THEN
    ALTER TABLE public.jobs DROP CONSTRAINT IF EXISTS valid_status, ADD CONSTRAINT valid_status CHECK (is_active = ANY (ARRAY[true, false]));
  END IF;
END $$;
