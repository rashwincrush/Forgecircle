-- ============================================================================
-- FIX: Create simplified profiles table and auth trigger for local dev
-- ============================================================================

-- Create types if missing
DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_type t JOIN pg_namespace n ON n.oid = t.typnamespace WHERE n.nspname = 'public' AND t.typname = 'app_role_enum') THEN
    CREATE TYPE public.app_role_enum AS ENUM ('student', 'alumni', 'employer', 'admin', 'super_admin', 'mentor');
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_type t JOIN pg_namespace n ON n.oid = t.typnamespace WHERE n.nspname = 'public' AND t.typname = 'profile_approval_status') THEN
    CREATE TYPE public.profile_approval_status AS ENUM ('pending', 'approved', 'rejected');
  END IF;
END $$;

-- Create simplified profiles table with only columns needed for registration + common use
CREATE TABLE IF NOT EXISTS public.profiles (
  id uuid PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  email text NOT NULL,
  first_name text,
  last_name text,
  full_name text,
  avatar_url text,
  graduation_year integer,
  degree text,
  degree_program text,
  degree_code text,
  department text,
  department_id uuid,
  major text,
  current_company text,
  current_position text,
  current_job_title text,
  company_name text,
  company_website text,
  industry text,
  company_size text,
  location text,
  current_location text,
  location_city text,
  location_country text,
  bio text,
  about text,
  headline text,
  experience text,
  specialization text,
  profession text,
  linkedin_url text,
  twitter_url text,
  website_url text,
  website text,
  facebook_id text,
  skills jsonb DEFAULT '[]'::jsonb,
  interests jsonb DEFAULT '[]'::jsonb,
  achievements jsonb DEFAULT '[]'::jsonb,
  languages text[] DEFAULT '{}'::text[],
  social_links jsonb DEFAULT '{}'::jsonb,
  education jsonb DEFAULT '[]'::jsonb,
  work_experience jsonb DEFAULT '[]'::jsonb,
  positions jsonb DEFAULT '[]'::jsonb,
  phone text,
  phone_number text,
  student_id text,
  expected_graduation_year integer,
  batch_year integer,
  batch text,
  primary_role text,
  account_type text,
  role public.app_role_enum DEFAULT 'alumni'::public.app_role_enum NOT NULL,
  job_title text,
  years_experience integer,
  is_verified boolean DEFAULT false,
  verified boolean DEFAULT false NOT NULL,
  verified_at timestamptz,
  verified_by uuid,
  is_mentor boolean DEFAULT false,
  mentor_status text DEFAULT 'pending'::text,
  mentee_status text DEFAULT 'pending'::text,
  is_available_for_mentorship boolean DEFAULT false,
  mentor_availability text,
  mentor_topics text[],
  mentorship_topics text[],
  max_mentees integer DEFAULT 5 NOT NULL,
  alumni_verification_status text DEFAULT 'pending'::text,
  verification_document_url text,
  verification_notes text,
  verification_reviewed_by uuid,
  verification_reviewed_at timestamptz,
  is_employer boolean DEFAULT false,
  is_admin boolean DEFAULT false,
  approval_status public.profile_approval_status DEFAULT 'pending'::public.profile_approval_status NOT NULL,
  is_approved boolean DEFAULT false NOT NULL,
  approved_at timestamptz,
  approval_reason text,
  approval_reviewed_by uuid,
  approval_reviewed_at timestamptz,
  rejected_by uuid,
  rejection_date timestamptz,
  rejection_reason text,
  rejection_comment text,
  admin_notes text,
  clarification_comment text,
  is_profile_complete boolean DEFAULT false,
  show_in_directory boolean DEFAULT true,
  privacy_level text DEFAULT 'public'::text,
  privacy_settings jsonb DEFAULT '{}'::jsonb,
  visibility text DEFAULT 'public'::text,
  extra jsonb DEFAULT '{}'::jsonb,
  is_active boolean DEFAULT true,
  is_hidden boolean DEFAULT false NOT NULL,
  is_deleted boolean DEFAULT false NOT NULL,
  deleted_at timestamptz,
  deleted_by uuid,
  blocked_at timestamptz,
  blocked_reason text,
  is_data_purged boolean DEFAULT false,
  is_online boolean DEFAULT false,
  last_seen timestamptz,
  username text,
  resume_url text,
  wants_job_alerts boolean DEFAULT false,
  avatar_path text,
  avatar_source text,
  avatar_storage_bucket text,
  date_of_birth date,
  company_location text,
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now()
);

ALTER TABLE public.profiles REPLICA IDENTITY FULL;
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.profiles FORCE ROW LEVEL SECURITY;

-- Basic indexes
CREATE INDEX IF NOT EXISTS idx_profiles_email ON public.profiles(email);
CREATE INDEX IF NOT EXISTS idx_profiles_role ON public.profiles(role);
CREATE INDEX IF NOT EXISTS idx_profiles_approval_status ON public.profiles(approval_status);
CREATE INDEX IF NOT EXISTS idx_profiles_is_approved ON public.profiles(is_approved);
CREATE INDEX IF NOT EXISTS idx_profiles_degree_code ON public.profiles(degree_code);
CREATE INDEX IF NOT EXISTS idx_profiles_department_id ON public.profiles(department_id);

-- RLS policies
DROP POLICY IF EXISTS profiles_select_own ON public.profiles;
DROP POLICY IF EXISTS profiles_update_own ON public.profiles;
DROP POLICY IF EXISTS profiles_insert_own ON public.profiles;
DROP POLICY IF EXISTS profiles_select_public ON public.profiles;
DROP POLICY IF EXISTS profiles_admin_all ON public.profiles;

CREATE POLICY profiles_select_own ON public.profiles
  FOR SELECT USING (auth.uid() = id);

CREATE POLICY profiles_update_own ON public.profiles
  FOR UPDATE USING (auth.uid() = id) WITH CHECK (auth.uid() = id);

CREATE POLICY profiles_insert_own ON public.profiles
  FOR INSERT WITH CHECK (auth.uid() = id);

CREATE POLICY profiles_select_public ON public.profiles
  FOR SELECT USING (
    show_in_directory = true
    AND is_deleted = false
    AND is_hidden = false
    AND approval_status = 'approved'
  );

CREATE POLICY profiles_admin_all ON public.profiles
  FOR ALL USING (
    EXISTS (
      SELECT 1 FROM public.profiles p2
      WHERE p2.id = auth.uid() AND p2.role IN ('admin', 'super_admin')
    )
  );

-- Helper functions
CREATE OR REPLACE FUNCTION public.current_role_text(p_user_id uuid DEFAULT auth.uid())
RETURNS text
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_role text;
BEGIN
  v_role := COALESCE(
    (SELECT p.role::text FROM public.profiles p WHERE p.id = p_user_id AND p.role IS NOT NULL),
    'alumni'
  );
  RETURN v_role;
END;
$$;

CREATE OR REPLACE FUNCTION public.is_platform_admin(p_user_id uuid DEFAULT auth.uid())
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT COALESCE(public.current_role_text(p_user_id) IN ('admin','super_admin'), false);
$$;

CREATE OR REPLACE FUNCTION public.app_role_of(p_user_id uuid DEFAULT auth.uid())
RETURNS text
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT COALESCE((SELECT p.role::text FROM public.profiles p WHERE p.id = p_user_id), 'alumni');
$$;

-- Auth trigger: create profile on signup
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  INSERT INTO public.profiles (
    id,
    email,
    first_name,
    last_name,
    full_name,
    role,
    approval_status,
    is_approved,
    created_at,
    updated_at
  ) VALUES (
    NEW.id,
    COALESCE(NEW.email, ''),
    COALESCE(NEW.raw_user_metaData->>'first_name', NEW.raw_user_metaData->>'firstName', ''),
    COALESCE(NEW.raw_user_metaData->>'last_name', NEW.raw_user_metaData->>'lastName', ''),
    COALESCE(NEW.raw_user_metaData->>'full_name', CONCAT(NEW.raw_user_metaData->>'first_name', ' ', NEW.raw_user_metaData->>'last_name'), ''),
    COALESCE(NULLIF(NEW.raw_user_metaData->>'user_type', ''), 'alumni'),
    'pending',
    false,
    NOW(),
    NOW()
  )
  ON CONFLICT (id) DO NOTHING;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();
