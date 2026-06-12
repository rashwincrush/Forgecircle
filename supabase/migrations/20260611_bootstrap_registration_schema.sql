-- ============================================================================
-- BOOTSTRAP MIGRATION: Alumni Registration App Minimum Schema
-- ============================================================================
-- Creates the minimum types, tables, views, functions, triggers, and RLS
-- policies needed for an alumni registration app on a fresh Supabase database.
-- All statements are idempotent where possible.
-- ============================================================================

-- ============================================================================
-- 1. CUSTOM ENUM TYPES
-- ============================================================================

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_type t JOIN pg_namespace n ON n.oid = t.typnamespace
    WHERE n.nspname = 'public' AND t.typname = 'app_role_enum'
  ) THEN
    CREATE TYPE public.app_role_enum AS ENUM (
      'alumni',
      'employer',
      'admin',
      'super_admin',
      'student',
      'mentor'
    );
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_type t JOIN pg_namespace n ON n.oid = t.typnamespace
    WHERE n.nspname = 'public' AND t.typname = 'profile_approval_status'
  ) THEN
    CREATE TYPE public.profile_approval_status AS ENUM (
      'pending',
      'approved',
      'rejected'
    );
  END IF;
END $$;

-- ============================================================================
-- 2. CORE TABLES
-- ============================================================================

-- -------------------------------
-- profiles
-- -------------------------------
CREATE TABLE IF NOT EXISTS public.profiles (
    id uuid NOT NULL,
    email text NOT NULL,
    first_name text,
    last_name text,
    full_name text,
    avatar_url text,
    graduation_year integer,
    degree text,
    major text,
    current_company text,
    current_position text,
    location text,
    bio text,
    linkedin_url text,
    twitter_url text,
    website_url text,
    is_verified boolean DEFAULT false,
    is_mentor boolean DEFAULT false,
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone DEFAULT now(),
    mentor_availability text,
    mentor_topics text[],
    mentor_status text DEFAULT 'pending'::text,
    mentee_status text DEFAULT 'pending'::text,
    alumni_verification_status text DEFAULT 'pending'::text,
    verification_document_url text,
    verification_notes text,
    verification_reviewed_by uuid,
    verification_reviewed_at timestamp with time zone,
    department text,
    phone text,
    facebook_id text,
    skills jsonb DEFAULT '[]'::jsonb,
    account_type text,
    student_id text,
    is_employer boolean DEFAULT false,
    company_name text,
    company_website text,
    industry text,
    phone_number text,
    is_admin boolean DEFAULT false,
    role public.app_role_enum DEFAULT 'alumni'::public.app_role_enum NOT NULL,
    job_title text,
    years_experience integer,
    current_location text,
    degree_program text,
    current_job_title text,
    major_specialization text,
    biography text,
    privacy_level text DEFAULT 'public'::text,
    is_online boolean DEFAULT false,
    last_seen timestamp with time zone,
    username text,
    about text,
    headline text,
    company text,
    experience text,
    specialization text,
    achievements jsonb DEFAULT '[]'::jsonb,
    interests jsonb DEFAULT '[]'::jsonb,
    languages text[] DEFAULT '{}'::text[],
    social_links jsonb DEFAULT '{}'::jsonb,
    verified boolean DEFAULT false NOT NULL,
    batch_year integer,
    resume_url text,
    wants_job_alerts boolean DEFAULT false,
    website text,
    is_available_for_mentorship boolean DEFAULT false,
    mentorship_topics text[],
    date_of_birth date,
    company_location text,
    primary_role text,
    batch text,
    is_profile_complete boolean GENERATED ALWAYS AS (((email IS NOT NULL) AND (first_name IS NOT NULL) AND (last_name IS NOT NULL) AND (graduation_year IS NOT NULL) AND (degree_program IS NOT NULL) AND (current_job_title IS NOT NULL) AND (company_name IS NOT NULL) AND (avatar_url IS NOT NULL))) STORED,
    show_in_directory boolean DEFAULT true,
    privacy_settings jsonb DEFAULT '{}'::jsonb,
    rejection_comment text,
    rejected_by uuid,
    rejection_date timestamp with time zone,
    admin_notes text,
    clarification_comment text,
    rejection_reason text,
    is_deleted boolean DEFAULT false NOT NULL,
    deleted_at timestamp with time zone,
    deleted_by uuid,
    is_approved boolean DEFAULT false NOT NULL,
    verified_at timestamp with time zone,
    degree_code text,
    education jsonb DEFAULT '[]'::jsonb,
    work_experience jsonb DEFAULT '[]'::jsonb,
    positions jsonb DEFAULT '[]'::jsonb,
    profession text,
    location_city text,
    location_country text,
    company_size text,
    approval_status public.profile_approval_status DEFAULT 'pending'::public.profile_approval_status NOT NULL,
    is_hidden boolean DEFAULT false NOT NULL,
    visibility text DEFAULT 'public'::text,
    extra jsonb DEFAULT '{}'::jsonb,
    is_active boolean DEFAULT true,
    verified_by uuid,
    approved_at timestamp with time zone,
    approval_reason text,
    department_id uuid,
    avatar_path text,
    expected_graduation_year integer,
    approval_reviewed_by uuid,
    approval_reviewed_at timestamp with time zone,
    avatar_source text,
    avatar_storage_bucket text,
    max_mentees integer DEFAULT 5 NOT NULL,
    is_data_purged boolean DEFAULT false,
    blocked_at timestamp with time zone,
    blocked_reason text,
    CONSTRAINT approval_status_valid CHECK ((approval_status = ANY (ARRAY['approved'::public.profile_approval_status, 'pending'::public.profile_approval_status, 'rejected'::public.profile_approval_status]))),
    CONSTRAINT avatar_source_valid CHECK ((avatar_source = ANY (ARRAY['supabase'::text, 'oauth'::text, 'custom_url'::text]))),
    CONSTRAINT chk_avatar_url_format CHECK (((avatar_url IS NULL) OR (((avatar_url ~ '^https?://.+') AND (length(avatar_url) <= 2048))))),
    CONSTRAINT chk_email_lower CHECK ((email = lower(email))),
    CONSTRAINT chk_email_lower_no_co CHECK (((email = lower(email)) AND (email !~* E'\.co$'))),
    CONSTRAINT chk_email_not_co CHECK ((email !~* E'\.co$')),
    CONSTRAINT chk_first_name_fmt CHECK (((first_name IS NULL) OR ((length(btrim(first_name)) >= 1) AND (length(btrim(first_name)) <= 100)))),
    CONSTRAINT chk_last_name_fmt CHECK (((last_name IS NULL) OR ((length(btrim(last_name)) >= 1) AND (length(btrim(last_name)) <= 100)))),
    CONSTRAINT chk_phone_e164 CHECK ((phone ~ E'^\\+?[0-9]{7,15}$')),
    CONSTRAINT chk_profiles_expected_grad_year_range CHECK (((expected_graduation_year IS NULL) OR ((expected_graduation_year >= 1900) AND (expected_graduation_year <= 2100)))),
    CONSTRAINT ck_profiles_achievements_array CHECK (((achievements IS NULL) OR (jsonb_typeof(achievements) = 'array'::text))),
    CONSTRAINT ck_profiles_interests_array CHECK (((interests IS NULL) OR (jsonb_typeof(interests) = 'array'::text))),
    CONSTRAINT ck_profiles_is_approved_consistent CHECK ((is_approved = (approval_status = 'approved'::public.profile_approval_status))),
    CONSTRAINT ck_profiles_skills_array CHECK (((skills IS NULL) OR (jsonb_typeof(skills) = 'array'::text))),
    CONSTRAINT ck_profiles_social_links_object CHECK (((social_links IS NULL) OR (jsonb_typeof(social_links) = 'object'::text))),
    CONSTRAINT profiles_alumni_verification_status_check CHECK ((alumni_verification_status = ANY (ARRAY['pending'::text, 'approved'::text, 'rejected'::text]))),
    CONSTRAINT profiles_approval_status_valid CHECK ((approval_status = ANY (ARRAY['pending'::public.profile_approval_status, 'approved'::public.profile_approval_status, 'rejected'::public.profile_approval_status]))),
    CONSTRAINT profiles_avatar_source_check CHECK ((avatar_source = ANY (ARRAY['supabase'::text, 'oauth'::text, 'custom_url'::text))),
    CONSTRAINT profiles_check_max_mentees CHECK (((max_mentees > 0) AND (max_mentees <= 50))),
    CONSTRAINT profiles_mentee_status_check CHECK ((mentee_status = ANY (ARRAY['pending'::text, 'approved'::text, 'rejected'::text]))),
    CONSTRAINT profiles_mentor_status_check CHECK ((mentor_status = ANY (ARRAY['pending'::text, 'approved'::text, 'rejected'::text]))),
    CONSTRAINT profiles_phone_ck CHECK (((phone IS NULL) OR (phone ~ '^[0-9+()\\-\\s]{7,20}$'))),
    CONSTRAINT valid_role CHECK ((role = ANY (ARRAY['student'::public.app_role_enum, 'alumni'::public.app_role_enum, 'employer'::public.app_role_enum, 'admin'::public.app_role_enum, 'super_admin'::public.app_role_enum])))
);

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint c JOIN pg_class t ON t.oid = c.conrelid JOIN pg_namespace n ON n.oid = t.relnamespace
    WHERE n.nspname = 'public' AND t.relname = 'profiles' AND c.conname = 'profiles_pkey'
  ) THEN
    ALTER TABLE ONLY public.profiles ADD CONSTRAINT profiles_pkey PRIMARY KEY (id);
  END IF;
END $$;

ALTER TABLE ONLY public.profiles REPLICA IDENTITY FULL;

-- -------------------------------
-- degrees
-- -------------------------------
CREATE TABLE IF NOT EXISTS public.degrees (
    code text NOT NULL,
    label text NOT NULL
);

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint c JOIN pg_class t ON t.oid = c.conrelid JOIN pg_namespace n ON n.oid = t.relnamespace
    WHERE n.nspname = 'public' AND t.relname = 'degrees' AND c.conname = 'degrees_pkey'
  ) THEN
    ALTER TABLE ONLY public.degrees ADD CONSTRAINT degrees_pkey PRIMARY KEY (code);
  END IF;
END $$;

-- -------------------------------
-- departments
-- -------------------------------
CREATE TABLE IF NOT EXISTS public.departments (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    degree_code text NOT NULL,
    name text NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    slug text GENERATED ALWAYS AS (btrim(regexp_replace(lower(name), '[^a-z0-9]+'::text, '-'::text, 'g'::text), '-'::text)) STORED
);

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint c JOIN pg_class t ON t.oid = c.conrelid JOIN pg_namespace n ON n.oid = t.relnamespace
    WHERE n.nspname = 'public' AND t.relname = 'departments' AND c.conname = 'departments_pkey'
  ) THEN
    ALTER TABLE ONLY public.departments ADD CONSTRAINT departments_pkey PRIMARY KEY (id);
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint c JOIN pg_class t ON t.oid = c.conrelid JOIN pg_namespace n ON n.oid = t.relnamespace
    WHERE n.nspname = 'public' AND t.relname = 'departments' AND c.conname = 'departments_degree_code_name_key'
  ) THEN
    ALTER TABLE ONLY public.departments ADD CONSTRAINT departments_degree_code_name_key UNIQUE (degree_code, name);
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint c JOIN pg_class t ON t.oid = c.conrelid JOIN pg_namespace n ON n.oid = t.relnamespace
    WHERE n.nspname = 'public' AND t.relname = 'departments' AND c.conname = 'departments_degree_code_fkey'
  ) THEN
    ALTER TABLE ONLY public.departments ADD CONSTRAINT departments_degree_code_fkey FOREIGN KEY (degree_code) REFERENCES public.degrees(code) ON DELETE CASCADE;
  END IF;
END $$;

-- ============================================================================
-- 3. EMAIL INFRASTRUCTURE TABLES
-- ============================================================================

-- -------------------------------
-- email_templates
-- -------------------------------
CREATE TABLE IF NOT EXISTS public.email_templates (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    template_key text UNIQUE NOT NULL,
    subject text NOT NULL,
    html_content text NOT NULL,
    text_content text,
    from_email text NOT NULL DEFAULT 'noreply@forgecircle.com',
    from_name text NOT NULL DEFAULT 'ForgeCircle Platform',
    category text DEFAULT 'transactional',
    is_active boolean DEFAULT true,
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone DEFAULT now()
);

-- -------------------------------
-- email_queue
-- -------------------------------
CREATE TABLE IF NOT EXISTS public.email_queue (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    to_email text NOT NULL,
    template_key text NOT NULL,
    template_data jsonb DEFAULT '{}',
    from_email text DEFAULT 'noreply@forgecircle.com',
    from_name text DEFAULT 'ForgeCircle Platform',
    category text DEFAULT 'transactional',
    status text DEFAULT 'pending' CHECK (status IN ('pending', 'sent', 'failed', 'cancelled')),
    sent_at timestamp with time zone,
    error_message text,
    smtp_message_id text,
    retry_count integer DEFAULT 0,
    max_retries integer DEFAULT 3,
    recipient_user_id uuid,
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone DEFAULT now()
);

-- -------------------------------
-- email_logs
-- -------------------------------
CREATE TABLE IF NOT EXISTS public.email_logs (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    template_key text NOT NULL,
    subject text NOT NULL,
    status text DEFAULT 'sent',
    error_message text,
    created_at timestamp with time zone DEFAULT now(),
    recipient_email text,
    recipient_user_id uuid,
    category text,
    provider text DEFAULT 'resend',
    provider_message_id text,
    provider_response jsonb,
    metadata jsonb DEFAULT '{}',
    body_preview text,
    delivered_at timestamp with time zone,
    bounced_at timestamp with time zone,
    complained_at timestamp with time zone,
    opened_at timestamp with time zone,
    clicked_at timestamp with time zone,
    queue_id uuid,
    sent_at timestamp with time zone,
    esp_message_id text,
    cost_usd numeric(10,4),
    delivery_latency_ms integer,
    delivery_status text,
    bounce_reason text,
    complaint_feedback text,
    CONSTRAINT email_logs_delivery_status_check CHECK ((delivery_status = ANY (ARRAY['queued'::text, 'sent'::text, 'delivered'::text, 'bounced'::text, 'complained'::text]))),
    CONSTRAINT email_logs_status_check CHECK ((status = ANY (ARRAY['sent'::text, 'delivered'::text, 'bounced'::text, 'complained'::text, 'opened'::text, 'clicked'::text, 'failed'::text])))
);

-- -------------------------------
-- smtp_settings
-- -------------------------------
CREATE TABLE IF NOT EXISTS public.smtp_settings (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    provider text NOT NULL DEFAULT 'custom',
    host text NOT NULL,
    port integer NOT NULL DEFAULT 587,
    username text NOT NULL,
    password_encrypted text NOT NULL,
    use_tls boolean DEFAULT true,
    use_ssl boolean DEFAULT false,
    from_email text NOT NULL DEFAULT 'noreply@forgecircle.com',
    from_name text NOT NULL DEFAULT 'ForgeCircle Platform',
    is_active boolean DEFAULT true,
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone DEFAULT now()
);

-- ============================================================================
-- 4. INDEXES
-- ============================================================================

CREATE INDEX IF NOT EXISTS idx_profiles_id_active ON public.profiles USING btree (id, is_active);
CREATE INDEX IF NOT EXISTS idx_profiles_approval_status ON public.profiles USING btree (approval_status);
CREATE INDEX IF NOT EXISTS idx_profiles_directory_filter ON public.profiles USING btree (role, approval_status, is_employer, is_active, is_deleted, show_in_directory);
CREATE INDEX IF NOT EXISTS idx_profiles_grad_year ON public.profiles USING btree (graduation_year);
CREATE INDEX IF NOT EXISTS idx_profiles_degree_code ON public.profiles USING btree (degree_code);
CREATE INDEX IF NOT EXISTS idx_profiles_department_id ON public.profiles USING btree (department_id);
CREATE INDEX IF NOT EXISTS idx_profiles_role ON public.profiles USING btree (role);
CREATE INDEX IF NOT EXISTS idx_profiles_is_deleted ON public.profiles USING btree (is_deleted);
CREATE INDEX IF NOT EXISTS idx_profiles_show_in_directory ON public.profiles USING btree (show_in_directory);
CREATE INDEX IF NOT EXISTS idx_profiles_full_name ON public.profiles USING btree (full_name);
CREATE INDEX IF NOT EXISTS idx_email_logs_queue_id ON public.email_logs(queue_id);
CREATE INDEX IF NOT EXISTS idx_email_logs_recipient_user_id ON public.email_logs(recipient_user_id);
CREATE INDEX IF NOT EXISTS idx_email_queue_recipient_user_id ON public.email_queue(recipient_user_id);
CREATE INDEX IF NOT EXISTS idx_email_queue_status ON public.email_queue(status);

-- ============================================================================
-- 5. VIEWS
-- ============================================================================

CREATE OR REPLACE VIEW public.v_degree_department_groups WITH (security_invoker='on') AS
 SELECT g.code AS degree_code,
    COALESCE(g.label, g.code) AS degree_label,
    jsonb_agg(jsonb_build_object('id', d.id, 'name', d.name, 'slug', d.slug) ORDER BY d.name) AS departments
   FROM (public.degrees g
     LEFT JOIN public.departments d ON (d.degree_code = g.code))
  GROUP BY g.code, g.label
  ORDER BY COALESCE(g.label, g.code);

CREATE OR REPLACE VIEW public.v_degrees WITH (security_invoker='on') AS
 SELECT degrees.code AS degree_code,
    COALESCE(degrees.label, degrees.code) AS degree_label
   FROM public.degrees
  ORDER BY COALESCE(degrees.label, degrees.code);

-- ============================================================================
-- 6. HELPER FUNCTIONS
-- ============================================================================

-- current_role_text: resolves a user's role, falling back to profiles.role
CREATE OR REPLACE FUNCTION public.current_role_text(p_user_id uuid DEFAULT auth.uid())
RETURNS text
LANGUAGE plpgsql STABLE SECURITY DEFINER
SET search_path = 'public', 'pg_temp'
AS $_$
declare
  v_role text;
  id_col text;
  role_col text;
  has_is_active boolean;
  roles_table_exists boolean;
  sql text;
begin
  select exists(
    select 1
    from information_schema.tables
    where table_schema='public' and table_name='roles'
  ) into roles_table_exists;

  if roles_table_exists then
    select case
      when exists(
        select 1 from information_schema.columns
        where table_schema='public' and table_name='roles' and column_name='profile_id'
      ) then 'profile_id'
      when exists(
        select 1 from information_schema.columns
        where table_schema='public' and table_name='roles' and column_name='user_id'
      ) then 'user_id'
      else null
    end into id_col;

    select case
      when exists(select 1 from information_schema.columns where table_schema='public' and table_name='roles' and column_name='role') then 'role'
      when exists(select 1 from information_schema.columns where table_schema='public' and table_name='roles' and column_name='role_name') then 'role_name'
      when exists(select 1 from information_schema.columns where table_schema='public' and table_name='roles' and column_name='role_type') then 'role_type'
      when exists(select 1 from information_schema.columns where table_schema='public' and table_name='roles' and column_name='role_key') then 'role_key'
      when exists(select 1 from information_schema.columns where table_schema='public' and table_name='roles' and column_name='system_role') then 'system_role'
      else null
    end into role_col;

    select exists(
      select 1 from information_schema.columns
      where table_schema='public' and table_name='roles' and column_name='is_active'
    ) into has_is_active;

    if id_col is not null and role_col is not null then
      sql := format($q$
        select %1$I::text
        from public.roles
        where %2$I = $1 %3$s
        order by case %1$I
          when 'super_admin' then 1
          when 'admin' then 2
          when 'employer' then 3
          else 99
        end
        limit 1
      $q$,
      role_col, id_col,
      case when has_is_active then 'and coalesce(is_active, true)' else '' end);

      execute sql into v_role using p_user_id;
    end if;
  end if;

  if v_role is not null then
    return v_role;
  end if;

  return coalesce(
    (select p.role::text from public.profiles p where p.id = p_user_id and p.role is not null),
    'alumni'
  );
end
$_$;

-- is_platform_admin: true if user has admin or super_admin role
CREATE OR REPLACE FUNCTION public.is_platform_admin(p_user_id uuid DEFAULT auth.uid())
RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = 'public', 'pg_temp'
AS $$
  SELECT COALESCE(public.current_role_text(p_user_id) IN ('admin','super_admin'), false);
$$;

-- app_role_of: returns the app role of a user
CREATE OR REPLACE FUNCTION public.app_role_of(p_user_id uuid DEFAULT auth.uid())
RETURNS text
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = 'public', 'pg_temp'
AS $$
  SELECT COALESCE((SELECT p.role::text FROM public.profiles p WHERE p.id = p_user_id), 'alumni');
$$;

-- ============================================================================
-- 7. AUTH TRIGGER: CREATE PROFILE ON SIGNUP
-- ============================================================================

CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = 'public', 'pg_temp'
AS $$
DECLARE
  oauth_avatar_url text;
BEGIN
  oauth_avatar_url := COALESCE(
    new.raw_user_meta_data->>'avatar_url',
    new.raw_user_meta_data->>'picture'
  );

  INSERT INTO public.profiles (
    id,
    email,
    first_name,
    last_name,
    role,
    approval_status,
    show_in_directory,
    is_deleted,
    created_at,
    avatar_url
  )
  VALUES (
    new.id,
    new.email,
    COALESCE(new.raw_user_meta_data->>'first_name', ''),
    COALESCE(new.raw_user_meta_data->>'last_name', ''),
    COALESCE(NULLIF(new.raw_user_meta_data->>'role', '')::public.app_role_enum, 'alumni'),
    'pending',
    true,
    false,
    NOW(),
    oauth_avatar_url
  )
  ON CONFLICT (id) DO NOTHING;

  RETURN new;
END;
$$;

-- Trigger on auth.users
DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW
  EXECUTE FUNCTION public.handle_new_user();

-- ============================================================================
-- 8. ROW LEVEL SECURITY (RLS)
-- ============================================================================

-- Enable RLS
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_tables WHERE schemaname = 'public' AND tablename = 'profiles' AND rowsecurity = true
  ) THEN
    ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_tables WHERE schemaname = 'public' AND tablename = 'degrees' AND rowsecurity = true
  ) THEN
    ALTER TABLE public.degrees ENABLE ROW LEVEL SECURITY;
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_tables WHERE schemaname = 'public' AND tablename = 'departments' AND rowsecurity = true
  ) THEN
    ALTER TABLE public.departments ENABLE ROW LEVEL SECURITY;
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_tables WHERE schemaname = 'public' AND tablename = 'email_templates' AND rowsecurity = true
  ) THEN
    ALTER TABLE public.email_templates ENABLE ROW LEVEL SECURITY;
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_tables WHERE schemaname = 'public' AND tablename = 'email_queue' AND rowsecurity = true
  ) THEN
    ALTER TABLE public.email_queue ENABLE ROW LEVEL SECURITY;
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_tables WHERE schemaname = 'public' AND tablename = 'email_logs' AND rowsecurity = true
  ) THEN
    ALTER TABLE public.email_logs ENABLE ROW LEVEL SECURITY;
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_tables WHERE schemaname = 'public' AND tablename = 'smtp_settings' AND rowsecurity = true
  ) THEN
    ALTER TABLE public.smtp_settings ENABLE ROW LEVEL SECURITY;
  END IF;
END $$;

-- profiles policies
DROP POLICY IF EXISTS profiles_insert_self ON public.profiles;
CREATE POLICY profiles_insert_self ON public.profiles
  FOR INSERT TO authenticated WITH CHECK (id = auth.uid());

DROP POLICY IF EXISTS profiles_select_self ON public.profiles;
CREATE POLICY profiles_select_self ON public.profiles
  FOR SELECT TO authenticated USING (id = auth.uid());

DROP POLICY IF EXISTS profiles_select_directory ON public.profiles;
CREATE POLICY profiles_select_directory ON public.profiles
  FOR SELECT TO authenticated USING (
    (id = auth.uid()) OR (
      (COALESCE(show_in_directory, true) = true)
      AND (COALESCE(is_deleted, false) = false)
      AND ((is_approved = true) OR (approval_status = 'approved'))
    )
  );

DROP POLICY IF EXISTS profiles_update_self ON public.profiles;
CREATE POLICY profiles_update_self ON public.profiles
  FOR UPDATE TO authenticated USING (id = auth.uid()) WITH CHECK (id = auth.uid());

DROP POLICY IF EXISTS profiles_no_deleted_for_auth ON public.profiles;
CREATE POLICY profiles_no_deleted_for_auth ON public.profiles
  AS RESTRICTIVE FOR SELECT TO authenticated USING (
    ((COALESCE(is_deleted, false) = false) OR (id = auth.uid()))
  );

-- degrees policies
DROP POLICY IF EXISTS degrees_select_all ON public.degrees;
CREATE POLICY degrees_select_all ON public.degrees FOR SELECT USING (true);

-- departments policies
DROP POLICY IF EXISTS read_departments ON public.departments;
CREATE POLICY read_departments ON public.departments FOR SELECT USING (true);

-- email_templates policies
DROP POLICY IF EXISTS admins_manage_email_templates ON public.email_templates;
CREATE POLICY admins_manage_email_templates ON public.email_templates
  FOR ALL USING (public.is_platform_admin(auth.uid()));

-- email_queue policies
DROP POLICY IF EXISTS system_email_queue_access ON public.email_queue;
CREATE POLICY system_email_queue_access ON public.email_queue
  FOR ALL USING (false);

-- email_logs policies
DROP POLICY IF EXISTS admins_view_email_logs ON public.email_logs;
CREATE POLICY admins_view_email_logs ON public.email_logs
  FOR SELECT USING (public.is_platform_admin(auth.uid()));

-- smtp_settings policies
DROP POLICY IF EXISTS admins_manage_smtp_settings ON public.smtp_settings;
CREATE POLICY admins_manage_smtp_settings ON public.smtp_settings
  FOR ALL USING (public.is_platform_admin(auth.uid()));

-- ============================================================================
-- 9. SEED DATA: Degrees & Departments (Maritime/Naval Architecture College)
-- ============================================================================

INSERT INTO public.degrees (code, label) VALUES
  ('btech-na', 'B.Tech Naval Architecture and Ocean Engineering'),
  ('btech-me', 'B.Tech Marine Engineering'),
  ('mtech', 'M.Tech Ocean Engineering'),
  ('mba', 'MBA Maritime Management')
ON CONFLICT (code) DO UPDATE SET label = EXCLUDED.label;

INSERT INTO public.departments (degree_code, name) VALUES
  ('btech-na', 'Naval Architecture'),
  ('btech-na', 'Ocean Engineering'),
  ('btech-na', 'Structural Engineering'),
  ('btech-me', 'Marine Propulsion'),
  ('btech-me', 'Marine Electrical Systems'),
  ('btech-me', 'Naval Systems'),
  ('mtech', 'Advanced Ocean Structures'),
  ('mtech', 'Offshore Engineering'),
  ('mtech', 'Marine Hydrodynamics'),
  ('mba', 'Maritime Operations'),
  ('mba', 'Port & Shipping Management'),
  ('mba', 'Marine Logistics')
ON CONFLICT (degree_code, name) DO NOTHING;

-- ============================================================================
-- 10. SEED DATA: Welcome Email Template
-- ============================================================================

INSERT INTO public.email_templates (
  template_key,
  subject,
  html_content,
  text_content,
  from_email,
  from_name,
  category,
  is_active
) VALUES (
  'welcome_email',
  'Welcome aboard, {{first_name}}! Your alumni journey starts here',
  '<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>Welcome to ForgeCircle</title>
  <style>
    body { font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, Helvetica, Arial, sans-serif; background-color: #f4f4f5; margin: 0; padding: 0; }
    .container { max-width: 600px; margin: 40px auto; background: #ffffff; border-radius: 12px; overflow: hidden; box-shadow: 0 4px 24px rgba(0,0,0,0.06); }
    .header { background: linear-gradient(135deg, #0f172a 0%, #1e3a5f 100%); padding: 48px 32px; text-align: center; }
    .header h1 { color: #ffffff; margin: 0; font-size: 28px; font-weight: 700; }
    .header p { color: #93c5fd; margin: 12px 0 0; font-size: 16px; }
    .content { padding: 40px 32px; }
    .content h2 { color: #0f172a; font-size: 22px; margin: 0 0 16px; }
    .content p { color: #475569; font-size: 16px; line-height: 1.6; margin: 0 0 16px; }
    .btn { display: inline-block; background: #0ea5e9; color: #ffffff; text-decoration: none; padding: 14px 32px; border-radius: 8px; font-weight: 600; margin: 16px 0; }
    .footer { padding: 24px 32px; background: #f8fafc; text-align: center; font-size: 13px; color: #94a3b8; }
    .social-links { margin: 16px 0; }
    .social-links a { display: inline-block; margin: 0 8px; color: #64748b; text-decoration: none; }
  </style>
</head>
<body>
  <div class="container">
    <div class="header">
      <h1>Welcome to ForgeCircle</h1>
      <p>The alumni network for maritime leaders</p>
    </div>
    <div class="content">
      <h2>Hi {{first_name}},</h2>
      <p>We are thrilled to welcome you to the ForgeCircle alumni platform. Your journey of staying connected with fellow maritime professionals begins here.</p>
      <p>With ForgeCircle you can:</p>
      <ul>
        <li>Build your professional profile and showcase your achievements</li>
        <li>Connect with alumni across batches and specializations</li>
        <li>Discover mentorship and career opportunities</li>
        <li>Stay updated on events, news, and job openings</li>
      </ul>
      <a href="{{dashboard_url}}" class="btn">Complete Your Profile</a>
      <p style="margin-top:24px; font-size:14px; color:#64748b;">If you have any questions, simply reply to this email. We are here to help.</p>
    </div>
    <div class="footer">
      <p>ForgeCircle Platform</p>
      <div class="social-links">
        <a href="#">LinkedIn</a>
        <a href="#">Twitter</a>
        <a href="#">Website</a>
      </div>
      <p>You received this email because you signed up on ForgeCircle.</p>
    </div>
  </div>
</body>
</html>',
  'Hi {{first_name}},

Welcome to ForgeCircle, the alumni network for maritime leaders.

Your journey of staying connected with fellow maritime professionals begins here. With ForgeCircle you can build your profile, connect with alumni, discover mentorship opportunities, and stay updated on events and jobs.

Complete your profile: {{dashboard_url}}

If you have any questions, simply reply to this email. We are here to help.

ForgeCircle Platform',
  'noreply@forgecircle.com',
  'ForgeCircle Platform',
  'transactional',
  true
)
ON CONFLICT (template_key) DO UPDATE SET
  subject = EXCLUDED.subject,
  html_content = EXCLUDED.html_content,
  text_content = EXCLUDED.text_content,
  updated_at = now();
