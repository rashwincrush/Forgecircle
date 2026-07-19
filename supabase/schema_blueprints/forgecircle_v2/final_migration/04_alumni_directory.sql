-- alumni_directory.sql
-- Final V2 migration for alumni directory data.
-- Source schema: live (loaded from forgecircle_live snapshot)
-- Target schema: public (V2 blueprint)
-- Load order: 04 (run after identity and global catalog migrations)
-- Rollback note: delete from public.alumni_profiles, public.student_placement_profiles,
--   public.user_resumes, public.resume_profiles, and public.profile_achievements for ids
--   sourced from live.*, or restore the V2 public schema from the pre-migration snapshot.

SET search_path = live, public;

-- ---------------------------------------------------------------------------
-- alumni_profiles  (source: live.profiles -> public.alumni_profiles)
-- ---------------------------------------------------------------------------
-- Decision: public.alumni_profiles is the directory view of a profile. All live
-- profiles are backfilled as alumni directory entries; student_placement_profiles
-- and resume_profiles are migrated from their own source tables below.
SELECT public.migration_log_count('04_alumni_directory.sql', 'live', 'profiles', 'before');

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
  COALESCE(s.created_at, now()),
  COALESCE(s.updated_at, now())
FROM profiles s
WHERE EXISTS (SELECT 1 FROM public.tenants t WHERE t.id = s.tenant_id)
  AND EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = s.id)
ON CONFLICT (tenant_id, profile_id) DO UPDATE SET
  current_company = EXCLUDED.current_company,
  current_job_title = EXCLUDED.current_job_title,
  updated_at = now();

INSERT INTO public.migration_failed_rows (migration_file, source_table, source_id, reason, payload)
SELECT
  '04_alumni_directory.sql',
  'profiles',
  s.id::text,
  'missing tenant_id in public.tenants or matching profile in public.profiles',
  to_jsonb(s)
FROM profiles s
WHERE NOT EXISTS (SELECT 1 FROM public.tenants t WHERE t.id = s.tenant_id)
   OR NOT EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = s.id);

SELECT public.migration_log_count('04_alumni_directory.sql', 'public', 'alumni_profiles', 'after');

-- ---------------------------------------------------------------------------
-- student_placement_profiles  (source: live.student_placement_profiles)
-- ---------------------------------------------------------------------------
-- Decision: tenant_id is inherited from the linked public.profiles row.
-- branch, course, graduation_year, and resume_url are not present in the live
-- source and are left NULL so the V2 placement UI can collect them later.
SELECT public.migration_log_count('04_alumni_directory.sql', 'live', 'student_placement_profiles', 'before');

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
  p.tenant_id,
  s.profile_id,
  s.cgpa,
  COALESCE(s.placement_profile_complete, true),
  s.created_at,
  s.updated_at
FROM student_placement_profiles s
JOIN public.profiles p ON p.id = s.profile_id
WHERE EXISTS (SELECT 1 FROM public.tenants t WHERE t.id = p.tenant_id)
ON CONFLICT (tenant_id, user_id) DO UPDATE SET
  cgpa = EXCLUDED.cgpa,
  is_active = EXCLUDED.is_active,
  updated_at = now();

INSERT INTO public.migration_failed_rows (migration_file, source_table, source_id, reason, payload)
SELECT
  '04_alumni_directory.sql',
  'student_placement_profiles',
  s.id::text,
  'missing linked profile in public.profiles or tenant_id in public.tenants',
  to_jsonb(s)
FROM student_placement_profiles s
WHERE NOT EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = s.profile_id)
   OR NOT EXISTS (
     SELECT 1
     FROM public.profiles p
     JOIN public.tenants t ON t.id = p.tenant_id
     WHERE p.id = s.profile_id
   );

SELECT public.migration_log_count('04_alumni_directory.sql', 'public', 'student_placement_profiles', 'after');

-- ---------------------------------------------------------------------------
-- user_resumes  (source: live.user_resumes -> public.user_resumes)
-- ---------------------------------------------------------------------------
-- Decision: V2 stores uploaded resume files separately from parsed
-- resume_profiles. The source file table maps directly to public.user_resumes;
-- parsed_text is not available in the legacy source and is left NULL.
SELECT public.migration_log_count('04_alumni_directory.sql', 'live', 'user_resumes', 'before');

INSERT INTO public.user_resumes (
  id,
  user_id,
  file_name,
  file_url,
  parsed_text,
  is_default,
  visibility,
  created_at,
  updated_at
)
SELECT
  s.id,
  s.user_id,
  s.filename,
  s.file_url,
  NULL::text,
  COALESCE(s.is_primary, false),
  'tenant'::text,
  COALESCE(s.uploaded_at, now()),
  COALESCE(s.uploaded_at, now())
FROM user_resumes s
WHERE EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = s.user_id)
ON CONFLICT (id) DO UPDATE SET
  file_name = EXCLUDED.file_name,
  file_url = EXCLUDED.file_url,
  is_default = EXCLUDED.is_default,
  updated_at = now();

INSERT INTO public.migration_failed_rows (migration_file, source_table, source_id, reason, payload)
SELECT
  '04_alumni_directory.sql',
  'user_resumes',
  s.id::text,
  'missing user_id in public.profiles',
  to_jsonb(s)
FROM user_resumes s
WHERE NOT EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = s.user_id);

SELECT public.migration_log_count('04_alumni_directory.sql', 'public', 'user_resumes', 'after');

-- ---------------------------------------------------------------------------
-- resume_profiles  (source: live.user_resumes -> public.resume_profiles)
-- ---------------------------------------------------------------------------
-- Decision: resume_profiles is a parsed-content child of public.user_resumes. The
-- legacy source has no parsed data, so profile_summary is left NULL and the
-- skills/experience/education arrays are defaulted to empty. Each row links to
-- the public.user_resumes record created above by the same source id.
SELECT public.migration_log_count('04_alumni_directory.sql', 'live', 'user_resumes', 'before');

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
  ur.parsed_text,
  '[]'::jsonb,
  '[]'::jsonb,
  '[]'::jsonb,
  'tenant'::text,
  COALESCE(s.uploaded_at, now()),
  COALESCE(s.uploaded_at, now())
FROM user_resumes s
JOIN public.user_resumes ur ON ur.id = s.id
WHERE EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = s.user_id)
ON CONFLICT (id) DO NOTHING;

INSERT INTO public.migration_failed_rows (migration_file, source_table, source_id, reason, payload)
SELECT
  '04_alumni_directory.sql',
  'user_resumes',
  s.id::text,
  'missing matching public.user_resumes or user_id in public.profiles',
  to_jsonb(s)
FROM user_resumes s
WHERE NOT EXISTS (SELECT 1 FROM public.user_resumes ur WHERE ur.id = s.id)
   OR NOT EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = s.user_id);

SELECT public.migration_log_count('04_alumni_directory.sql', 'public', 'resume_profiles', 'after');

-- ---------------------------------------------------------------------------
-- profile_achievements  (source: live.profile_achievements)
-- ---------------------------------------------------------------------------
-- Decision: only the year is available for date_achieved, so it is mapped to
-- January 1 of that year. The source category enum is used only as a text
-- fallback for title/description because V2 profile_achievements has no
-- category column.
SELECT public.migration_log_count('04_alumni_directory.sql', 'live', 'profile_achievements', 'before');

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
WHERE EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = s.profile_id)
ON CONFLICT (id) DO UPDATE SET
  title = EXCLUDED.title,
  date_achieved = EXCLUDED.date_achieved,
  updated_at = now();

INSERT INTO public.migration_failed_rows (migration_file, source_table, source_id, reason, payload)
SELECT
  '04_alumni_directory.sql',
  'profile_achievements',
  s.id::text,
  'missing profile_id in public.profiles',
  to_jsonb(s)
FROM profile_achievements s
WHERE NOT EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = s.profile_id);

SELECT public.migration_log_count('04_alumni_directory.sql', 'public', 'profile_achievements', 'after');
