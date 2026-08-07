-- Fix: directory_profiles_base casts primary_role to app_role_enum, but
-- real data contains platform_admin, account_manager, customer_success_manager,
-- platform_owner, etc. The enum no longer matches the column domain, causing
-- 'invalid input value for enum app_role_enum' errors whenever the view scans
-- any profile with a non-enum role.
--
-- This replaces the enum cast with a plain text cast so the directory views
-- can include all real roles without breaking.

DROP VIEW IF EXISTS public.directory_profiles_base;

CREATE VIEW public.directory_profiles_base
WITH (security_invoker = true)
AS
SELECT
  id,
  first_name,
  last_name,
  full_name,
  graduation_year,
  degree_program,
  department,
  current_job_title,
  company_name,
  location,
  location_city,
  location_country,
  avatar_url,
  primary_role::text AS role,
  approval_status,
  is_active,
  is_deleted,
  show_in_directory,
  is_hidden,
  bio,
  about,
  headline,
  linkedin_url,
  twitter_url,
  website_url,
  achievements,
  interests,
  skills,
  social_links,
  languages,
  batch_year,
  batch,
  degree,
  major,
  major_specialization,
  specialization,
  profession,
  experience,
  work_experience,
  education,
  positions,
  is_mentor,
  is_available_for_mentorship,
  mentor_topics,
  mentorship_topics,
  mentor_status,
  mentee_status,
  is_verified,
  verified,
  verified_at,
  created_at,
  updated_at,
  last_seen,
  is_online,
  privacy_level,
  privacy_settings,
  expected_graduation_year,
  plan,
  onboarding_completed_at,
  onboarding_skipped,
  tenant_id
FROM public.profiles
WHERE tenant_id = public.current_tenant_id()
  AND is_deleted = false;

GRANT SELECT ON public.directory_profiles_base TO authenticated;
GRANT SELECT ON public.directory_profiles_base TO service_role;
