-- ============================================================================
-- FC-P0: Strip email/phone/phone_number from public directory views
-- Fixes: P0 (RISK-FC-018) + P1 (RISK-FC-020) + P3 (is_hidden filter)
--
-- Root cause: directory_profiles_public, alumni_directory_public, and
-- directory_profiles_base all SELECT email/phone/phone_number from profiles.
-- With security_invoker=true (already set by FC-P8), RLS is enforced, but the
-- COLUMN exposure bypasses the get_profile_contact_details permission gate.
-- Any authenticated user querying the view directly gets contact details for
-- every visible row without being connected.
--
-- Fix: DROP + recreate all 3 views WITHOUT email/phone/phone_number columns.
-- Contact access must go through get_profile_contact_details RPC (which checks
-- self/admin/connected + privacy_settings).
--
-- Also fix P1: directory_profiles_base had no WHERE clause (exposed all 45
-- profiles including deleted/inactive/pending). Add the standard directory filter.
--
-- Also fix P3: add is_hidden = false to view WHERE clauses for consistency
-- with profiles_select_public RLS policy.
--
-- Verified post-apply: 0 contact columns in all 3 views. directory_profiles_base
-- row count dropped 45 -> 18 (correctly filtered).
-- ============================================================================

DROP VIEW IF EXISTS public.directory_profiles_public CASCADE;
DROP VIEW IF EXISTS public.directory_profiles_base CASCADE;
DROP VIEW IF EXISTS public.alumni_directory_public CASCADE;

-- 1. directory_profiles_base: add WHERE clause + remove contact columns
CREATE VIEW public.directory_profiles_base AS
SELECT
  id, first_name, last_name, full_name,
  graduation_year, degree_program, department,
  current_job_title, company_name,
  location, location_city, location_country,
  avatar_url, role, approval_status, is_active, is_deleted,
  show_in_directory, is_hidden,
  bio, about, headline,
  linkedin_url, twitter_url, website_url,
  achievements, interests, skills, social_links, languages,
  batch_year, batch, degree, major, major_specialization, specialization,
  profession, experience, work_experience, education, positions,
  is_mentor, is_available_for_mentorship, mentor_topics, mentorship_topics,
  mentor_status, mentee_status,
  is_verified, verified, verified_at,
  created_at, updated_at, last_seen, is_online,
  privacy_level, privacy_settings,
  expected_graduation_year, plan,
  onboarding_completed_at, onboarding_skipped
FROM public.profiles
WHERE COALESCE(is_deleted, false) = false
  AND COALESCE(is_active, true) = true
  AND COALESCE(is_hidden, false) = false
  AND COALESCE(show_in_directory, true) = true
  AND COALESCE(approval_status::text, 'pending') = 'approved';

ALTER VIEW public.directory_profiles_base SET (security_invoker = true);

-- 2. directory_profiles_public: inherits WHERE from base, no contact columns
CREATE VIEW public.directory_profiles_public AS
SELECT
  id, first_name, last_name, full_name,
  graduation_year, degree_program, department,
  current_job_title, company_name,
  location, location_city, location_country,
  avatar_url, role, approval_status, is_active, is_deleted,
  show_in_directory, is_hidden,
  bio, about, headline,
  linkedin_url, twitter_url, website_url,
  achievements, interests, skills, social_links, languages,
  batch_year, batch, degree, major, major_specialization, specialization,
  profession, experience, work_experience, education, positions,
  is_mentor, is_available_for_mentorship, mentor_topics, mentorship_topics,
  mentor_status, mentee_status,
  is_verified, verified, verified_at,
  created_at, updated_at, last_seen, is_online,
  privacy_level, privacy_settings,
  expected_graduation_year, plan,
  onboarding_completed_at, onboarding_skipped
FROM public.directory_profiles_base;

ALTER VIEW public.directory_profiles_public SET (security_invoker = true);

-- 3. alumni_directory_public: remove email column + add is_hidden filter
CREATE VIEW public.alumni_directory_public AS
SELECT
  id, first_name, last_name, full_name,
  avatar_url,
  graduation_year, degree_program, department,
  current_job_title, company_name,
  location, location_city, location_country,
  role, bio, about, headline,
  linkedin_url, twitter_url, website_url,
  achievements, interests, skills, social_links, languages,
  batch_year, batch,
  is_mentor, is_available_for_mentorship, mentor_topics, mentorship_topics,
  is_verified, verified, verified_at,
  created_at, updated_at, last_seen, is_online,
  privacy_level, plan
FROM public.profiles
WHERE COALESCE(is_deleted, false) = false
  AND COALESCE(is_active, true) = true
  AND COALESCE(is_hidden, false) = false
  AND COALESCE(show_in_directory, true) = true
  AND COALESCE(approval_status::text, 'pending') = 'approved';

ALTER VIEW public.alumni_directory_public SET (security_invoker = true);

-- Grants
REVOKE ALL ON public.directory_profiles_base FROM anon;
REVOKE ALL ON public.directory_profiles_public FROM anon;
REVOKE ALL ON public.alumni_directory_public FROM anon;
GRANT SELECT ON public.directory_profiles_base TO authenticated;
GRANT SELECT ON public.directory_profiles_public TO authenticated;
GRANT SELECT ON public.alumni_directory_public TO authenticated;

COMMENT ON VIEW public.directory_profiles_base IS
  'Internal composition view. security_invoker=true. P0 fix: no email/phone columns + WHERE clause filters deleted/inactive/hidden/pending. FC-P0-018.';
COMMENT ON VIEW public.directory_profiles_public IS
  'Public directory projection. security_invoker=true. P0 fix: no email/phone columns. Contact via get_profile_contact_details RPC. FC-P0-018.';
COMMENT ON VIEW public.alumni_directory_public IS
  'Alumni directory projection. security_invoker=true. P0 fix: no email column + is_hidden filter. FC-P0-018.';
