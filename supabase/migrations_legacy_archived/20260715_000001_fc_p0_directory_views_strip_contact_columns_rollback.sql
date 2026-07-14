-- Rollback for fc_p0_directory_views_strip_contact_columns
-- WARNING: Restores contact column exposure. Only use if P0 fix must be reverted.
-- Re-creates views WITH email/phone/phone_number and directory_profiles_base WITHOUT WHERE.

DROP VIEW IF EXISTS public.directory_profiles_public CASCADE;
DROP VIEW IF EXISTS public.directory_profiles_base CASCADE;
DROP VIEW IF EXISTS public.alumni_directory_public CASCADE;

CREATE VIEW public.directory_profiles_base AS
SELECT * FROM public.profiles;

ALTER VIEW public.directory_profiles_base SET (security_invoker = true);

CREATE VIEW public.directory_profiles_public AS
SELECT * FROM public.directory_profiles_base
WHERE COALESCE(is_deleted, false) = false
  AND COALESCE(is_active, true) = true
  AND COALESCE(show_in_directory, true) = true
  AND COALESCE(approval_status::text, 'pending') = 'approved';

ALTER VIEW public.directory_profiles_public SET (security_invoker = true);

CREATE VIEW public.alumni_directory_public AS
SELECT id, first_name, last_name, full_name, avatar_url, email,
  graduation_year, degree_program, department, current_job_title, company_name,
  location, location_city, location_country, role, bio, about, headline,
  linkedin_url, twitter_url, website_url, achievements, interests, skills,
  social_links, languages, batch_year, batch, is_mentor, is_available_for_mentorship,
  mentor_topics, mentorship_topics, is_verified, verified, verified_at,
  created_at, updated_at, last_seen, is_online, privacy_level, plan
FROM public.profiles
WHERE COALESCE(is_deleted, false) = false
  AND COALESCE(is_active, true) = true
  AND COALESCE(show_in_directory, true) = true
  AND COALESCE(approval_status::text, 'pending') = 'approved';

ALTER VIEW public.alumni_directory_public SET (security_invoker = true);

GRANT SELECT ON public.directory_profiles_base TO authenticated;
GRANT SELECT ON public.directory_profiles_public TO authenticated;
GRANT SELECT ON public.alumni_directory_public TO authenticated;
