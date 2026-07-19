-- alumni_directory.sql
-- Generated: 2026-07-19T10:36:43.473589+00:00Z
-- Source DB: postgresql://postgres:postgres@127.0.0.1:54322/forgecircle_live
-- Target DB: postgresql://postgres:postgres@127.0.0.1:54322/postgres
--
-- RUN AS service_role OR WITH RLS DISABLED IN AN ISOLATED MIGRATION ENVIRONMENT.
-- DO NOT run directly against production until reviewed, tested, and approved.

-- Migration stub: alumni_profiles
-- Source: profiles (live)  ->  Target: alumni_profiles (V2)
--
-- Notes:
--   alumni_profiles is new; built from live profiles. The split between alumni_profiles, student_placement_profiles, and resume_profiles needs domain confirmation.

INSERT INTO public.alumni_profiles (
  id,
  tenant_id,
  profile_id,
  graduation_year,
  degree,
  current_company,
  current_job_title,
  location,
  is_public,
  created_at,
  updated_at
)
SELECT
  gen_random_uuid(),
  s.tenant_id,
  s.id,
  s.graduation_year::integer,
  COALESCE(s.degree, s.degree_code)::text,
  s.current_company::text,
  s.current_job_title::text,
  COALESCE(s.location, s.current_location, s.location_city)::text,
  COALESCE(s.show_in_directory, false),
  s.created_at,
  s.updated_at
FROM profiles s
ON CONFLICT (tenant_id, profile_id) DO UPDATE SET current_company=EXCLUDED.current_company, current_job_title=EXCLUDED.current_job_title, updated_at=now();

-- Validation: compare migrated row counts
SELECT 'live.profiles' AS source, COUNT(*) AS source_rows FROM live.profiles;
SELECT 'v2.alumni_profiles' AS target, COUNT(*) AS target_rows FROM public.alumni_profiles;

-- RLS / load note:
-- Run this migration as service_role or with RLS disabled on the target DB.
-- Re-enable RLS and validate with two_tenant_tests.sql after all data is loaded.

-- Migration stub: student_placement_profiles
-- Source: student_placement_profiles (live)  ->  Target: student_placement_profiles (V2)
--
-- Notes:
--   student_placement_profiles.resume_url omitted; uses target default or NULL
--   student_placement_profiles.graduation_year omitted; uses target default or NULL
--   student_placement_profiles.course omitted; uses target default or NULL
--   student_placement_profiles.branch omitted; uses target default or NULL
--   student_placement_profiles.tenant_id derived from profiles.tenant_id. branch/course/graduation_year/resume_url not in source and left NULL.

INSERT INTO public.student_placement_profiles (
  id,
  tenant_id,
  user_id,
  cgpa,
  is_active,
  created_at,
  updated_at
)
SELECT
  s.id,
  (SELECT p.tenant_id FROM profiles p WHERE p.id = s.profile_id LIMIT 1),
  s.profile_id,
  s.cgpa,
  COALESCE(s.placement_profile_complete, true),
  s.created_at,
  s.updated_at
FROM student_placement_profiles s
ON CONFLICT (tenant_id, user_id) DO UPDATE SET cgpa=EXCLUDED.cgpa, is_active=EXCLUDED.is_active, updated_at=now();

-- Validation: compare migrated row counts
SELECT 'live.student_placement_profiles' AS source, COUNT(*) AS source_rows FROM live.student_placement_profiles;
SELECT 'v2.student_placement_profiles' AS target, COUNT(*) AS target_rows FROM public.student_placement_profiles;

-- RLS / load note:
-- Run this migration as service_role or with RLS disabled on the target DB.
-- Re-enable RLS and validate with two_tenant_tests.sql after all data is loaded.

-- Migration stub: resume_profiles
-- Source: user_resumes (live)  ->  Target: resume_profiles (V2)
--
-- Notes:
--   resume_profiles is a parsed-content table, but source user_resumes is a file table. profile_summary = parsed_text is a heuristic; skills/experience/education are defaulted to empty arrays. created_at/updated_at use uploaded_at.

INSERT INTO public.resume_profiles (
  id,
  user_id,
  resume_id,
  profile_summary,
  skills,
  experience,
  education,
  visibility,
  created_at,
  updated_at
)
SELECT
  gen_random_uuid(),
  s.user_id,
  s.id,
  COALESCE(s.filename, s.file_url, '')::text,
  '[]'::jsonb,
  '[]'::jsonb,
  '[]'::jsonb,
  'tenant'::text,
  s.uploaded_at,
  s.uploaded_at
FROM user_resumes s
ON CONFLICT (id) DO NOTHING;

-- Validation: compare migrated row counts
SELECT 'live.user_resumes' AS source, COUNT(*) AS source_rows FROM live.user_resumes;
SELECT 'v2.resume_profiles' AS target, COUNT(*) AS target_rows FROM public.resume_profiles;

-- RLS / load note:
-- Run this migration as service_role or with RLS disabled on the target DB.
-- Re-enable RLS and validate with two_tenant_tests.sql after all data is loaded.

-- Migration stub: profile_achievements
-- Source: profile_achievements (live)  ->  Target: profile_achievements (V2)
--
-- Notes:
--   profile_achievements.date_achieved maps year -> Jan 1 of that year; date precision is lost. category enum cast to text may need label mapping.

INSERT INTO public.profile_achievements (
  id,
  profile_id,
  title,
  description,
  issuer,
  date_achieved,
  url,
  visibility,
  created_at,
  updated_at
)
SELECT
  s.id,
  s.profile_id,
  COALESCE(s.title, s.category::text, 'Achievement')::text,
  COALESCE(s.description, s.category::text)::text,
  s.organization,
  CASE WHEN s.year IS NOT NULL THEN make_date(s.year, 1, 1) END,
  s.url,
  'tenant'::text,
  s.created_at,
  s.updated_at
FROM profile_achievements s
ON CONFLICT (id) DO UPDATE SET title=EXCLUDED.title, date_achieved=EXCLUDED.date_achieved, updated_at=now();

-- Validation: compare migrated row counts
SELECT 'live.profile_achievements' AS source, COUNT(*) AS source_rows FROM live.profile_achievements;
SELECT 'v2.profile_achievements' AS target, COUNT(*) AS target_rows FROM public.profile_achievements;

-- RLS / load note:
-- Run this migration as service_role or with RLS disabled on the target DB.
-- Re-enable RLS and validate with two_tenant_tests.sql after all data is loaded.
