-- ============================================================================
-- CIRCLE-232: LF-3 Job visibility & search fix
-- Date: 2026-07-21
-- Applied via: Supabase MCP apply_migration
-- Scope: public.jobs, public.profiles, public.job_education_level,
--        public.search_jobs_with_education
--
-- Root cause:
--   The legacy 11-argument search_jobs_with_education overload was colliding
--   with the newer 12-argument production overload. PostgREST could not choose
--   a candidate when the UI/E2E callers omitted the optional p_source_filter
--   parameter, producing PGRST203 / HTTP 300 and blocking CIRCLE-232.
--
-- Fix:
--   1. Ensure the job_education_level enum exists.
--   2. Ensure the education-matching columns exist on jobs and profiles.
--   3. Recreate the real 12-argument search_jobs_with_education function from
--      supabase/main_schema.sql (production source of truth).
--   4. Drop the legacy 11-argument overload and any older zero/one/jsonb
--      overloads to remove PostgREST ambiguity.
--   5. Lock down EXECUTE to authenticated + service_role.
--
-- Idempotent: all CREATE/DROP statements use IF [NOT] EXISTS or explicit
-- argument lists; re-running is a no-op on a DB already in this state.
-- ============================================================================

-- 1. Ensure the education-level enum exists (CREATE TYPE does not support IF NOT EXISTS).
DO $$
BEGIN
  CREATE TYPE public.job_education_level AS ENUM (
    'diploma',
    'bachelors',
    'masters',
    'phd',
    'other'
  );
EXCEPTION
  WHEN duplicate_object THEN NULL;
END $$;

ALTER TYPE public.job_education_level OWNER TO postgres;

-- 2. Ensure columns referenced by the matching logic exist.
ALTER TABLE public.jobs
  ADD COLUMN IF NOT EXISTS education_requirements public.job_education_level[] DEFAULT '{}'::public.job_education_level[],
  ADD COLUMN IF NOT EXISTS education_level text,
  ADD COLUMN IF NOT EXISTS education_required text;

ALTER TABLE public.profiles
  ADD COLUMN IF NOT EXISTS degree_code text,
  ADD COLUMN IF NOT EXISTS degree_program text,
  ADD COLUMN IF NOT EXISTS department text;

-- 3. Drop legacy overloads that are no longer used by the app or E2E.
DROP FUNCTION IF EXISTS public.search_jobs_with_education();
DROP FUNCTION IF EXISTS public.search_jobs_with_education(p_filters jsonb);
DROP FUNCTION IF EXISTS public.search_jobs_with_education(p_match_education boolean, p_limit integer, p_offset integer);
DROP FUNCTION IF EXISTS public.search_jobs_with_education(
  p_search_query text,
  p_sort_by text,
  p_sort_order text,
  p_limit integer,
  p_offset integer,
  p_job_type text,
  p_experience_level text,
  p_salary_min bigint,
  p_salary_max bigint,
  p_posted_since_days integer,
  p_match_my_education boolean
);

-- 4. Create/replace the real 12-argument production function.
--    Source of truth: supabase/main_schema.sql lines ~36034-36181.
CREATE OR REPLACE FUNCTION public.search_jobs_with_education(
  p_search_query text DEFAULT NULL::text,
  p_sort_by text DEFAULT 'created_at'::text,
  p_sort_order text DEFAULT 'desc'::text,
  p_limit integer DEFAULT 12,
  p_offset integer DEFAULT 0,
  p_job_type text DEFAULT NULL::text,
  p_experience_level text DEFAULT NULL::text,
  p_salary_min bigint DEFAULT NULL::bigint,
  p_salary_max bigint DEFAULT NULL::bigint,
  p_posted_since_days integer DEFAULT NULL::integer,
  p_match_my_education boolean DEFAULT true,
  p_source_filter text DEFAULT NULL::text
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $$
declare
  v_profile_id uuid := auth.uid();
  v_degree_code text;
  v_program_name text;
  v_department text;
  v_role text;
  v_user_level job_education_level;
  v_items jsonb := '[]'::jsonb;
  v_total int := 0;
  v_sort_col text := coalesce(nullif(p_sort_by, ''), 'created_at');
  v_sort_dir text := case when lower(coalesce(p_sort_order, 'desc')) = 'asc' then 'asc' else 'desc' end;
  v_match boolean := coalesce(p_match_my_education, true);
  v_limit int := greatest(1, least(coalesce(p_limit, 12), 100));
  v_offset int := greatest(0, coalesce(p_offset, 0));
begin
  -- Pull user's degree, department, and role.
  -- profile_degrees holds the structured education data when degree_code on profiles is unset.
  select p.degree_code, p.department, p.role
  into v_degree_code, v_department, v_role
  from public.profiles p
  where p.id = v_profile_id;

  -- Prefer a primary degree row if the profile degree_code is empty
  if v_degree_code is null or trim(v_degree_code) = '' then
    select pd.degree_code, pd.program_name
    into v_degree_code, v_program_name
    from public.profile_degrees pd
    where pd.profile_id = v_profile_id
    order by pd.is_primary desc nulls last, pd.created_at desc
    limit 1;
  end if;

  -- Normalize a single user education level from degree or program text
  if v_degree_code is not null and trim(v_degree_code) <> '' then
    v_user_level := case
      when v_degree_code ilike '%phd%' or v_degree_code ilike '%doctor%' or v_degree_code ilike '%ph.d%' or v_degree_code ilike '%dr.%' then 'phd'::job_education_level
      when v_degree_code ilike '%master%' or v_degree_code ilike '%mba%' or v_degree_code ilike '%m.%' or v_degree_code ilike '%mtech%' or v_degree_code ilike '%msc%' or v_degree_code ilike '%mca%' then 'masters'::job_education_level
      when v_degree_code ilike '%bachelor%' or v_degree_code ilike '%b.%' or v_degree_code ilike '%be%' or v_degree_code ilike '%btech%' or v_degree_code ilike '%bsc%' or v_degree_code ilike '%bca%' then 'bachelors'::job_education_level
      when v_degree_code ilike '%diploma%' then 'diploma'::job_education_level
      else 'other'::job_education_level
    end;
  elsif v_program_name is not null and trim(v_program_name) <> '' then
    v_user_level := case
      when v_program_name ilike '%phd%' or v_program_name ilike '%doctor%' then 'phd'::job_education_level
      when v_program_name ilike '%master%' or v_program_name ilike '%mba%' or v_program_name ilike '%m.%' or v_program_name ilike '%mtech%' or v_program_name ilike '%msc%' or v_program_name ilike '%mca%' then 'masters'::job_education_level
      when v_program_name ilike '%bachelor%' or v_program_name ilike '%b.%' or v_program_name ilike '%be%' or v_program_name ilike '%btech%' or v_program_name ilike '%bsc%' or v_program_name ilike '%bca%' then 'bachelors'::job_education_level
      when v_program_name ilike '%diploma%' then 'diploma'::job_education_level
      else 'other'::job_education_level
    end;
  end if;

  -- Sensible fallback: students/alumni are assumed bachelor's level unless they
  -- explicitly set a different degree. This keeps the education-match toggle
  -- useful for profiles that only have a department filled in.
  if v_user_level is null and v_role in ('student', 'alumni') then
    v_user_level := 'bachelors'::job_education_level;
  end if;

  if v_match and v_user_level is null then
    v_match := false;
  end if;

  with base as (
    select j.*, pd.title as placement_drive_title
    from public.jobs j
    left join public.placement_drives pd on pd.id = j.placement_drive_id
    where j.approval_status = 'approved'
      and j.is_active = true
      and coalesce(lower(j.status), 'active') = 'active'
      and (
        not v_match
        or j.education_requirements is null
        or j.education_requirements = '{}'::job_education_level[]
        or j.education_requirements && array[v_user_level]
      )
      and (
        not v_match
        or v_department is null
        or v_department = ''
        or j.department is null
        or j.department = ''
        or lower(j.department) = lower(v_department)
      )
      and (p_job_type is null or j.job_type = p_job_type)
      and (p_experience_level is null or j.experience_level = p_experience_level)
      and (p_salary_min is null or j.salary_max >= p_salary_min)
      and (p_salary_max is null or j.salary_min <= p_salary_max)
      and (
        p_posted_since_days is null
        or j.created_at >= (now() - (p_posted_since_days || ' days')::interval)
      )
      and (
        p_search_query is null
        or trim(p_search_query) = ''
        or j.title ilike '%' || p_search_query || '%'
        or j.location ilike '%' || p_search_query || '%'
        or j.company_name ilike '%' || p_search_query || '%'
      )
      and (
        case
          when p_source_filter = 'campus' then j.placement_drive_id is not null
          when p_source_filter = 'employer' then (j.job_origin = 'employer_posted' or j.employer_owner_id is not null) and j.placement_drive_id is null
          when p_source_filter = 'alumni' then (j.job_origin = 'alumni_shared' or j.shared_by_profile_id is not null) and j.placement_drive_id is null
          else (j.placement_drive_id is null or j.placement_visibility = 'all')
        end
      )
  )
  select
    coalesce(jsonb_agg(jsonb_build_object(
      'id', s.id, 'title', s.title, 'company_name', s.company_name, 'location', s.location,
      'job_type', s.job_type, 'experience_level', s.experience_level, 'education_requirements', s.education_requirements,
      'department', s.department, 'salary_min', s.salary_min, 'salary_max', s.salary_max, 'salary_range', s.salary_range,
      'application_url', s.application_url, 'logo_url', s.logo_url, 'source_type', s.source_type,
      'status', s.status, 'is_active', s.is_active, 'is_approved', s.is_approved, 'created_at', s.created_at,
      'application_deadline', s.application_deadline,
      'contact_name', case when s.approval_status = 'approved' then s.contact_name end,
      'contact_email', case when s.approval_status = 'approved' then s.contact_email end,
      'contact_phone', case when s.approval_status = 'approved' then s.contact_phone end,
      'placement_drive_id', s.placement_drive_id, 'placement_drive_title', s.placement_drive_title,
      'job_origin', s.job_origin, 'shared_by_profile_id', s.shared_by_profile_id, 'employer_owner_id', s.employer_owner_id,
      'matched_on', '[]'::jsonb,
      'matched_reasons', case when v_match then jsonb_build_object(
        'education_level', v_user_level::text,
        'department', case when v_department is not null and v_department != '' and s.department is not null and s.department != '' and lower(s.department) = lower(v_department) then s.department else null end,
        'match_active', true
      ) else null end
    )), '[]'::jsonb),
    coalesce(max(s.total_count), 0)
  into v_items, v_total
  from (
    select b.*, count(*) over () as total_count from base b
    order by
      case when v_sort_col = 'created_at' and v_sort_dir = 'asc' then b.created_at end asc nulls last,
      case when v_sort_col = 'created_at' and v_sort_dir = 'desc' then b.created_at end desc nulls last,
      case when v_sort_col = 'title' and v_sort_dir = 'asc' then b.title end asc nulls last,
      case when v_sort_col = 'title' and v_sort_dir = 'desc' then b.title end desc nulls last,
      case when v_sort_col = 'deadline' and v_sort_dir = 'asc' then b.application_deadline end asc nulls last,
      case when v_sort_col = 'deadline' and v_sort_dir = 'desc' then b.application_deadline end desc nulls last
    limit v_limit offset v_offset
  ) s;

  return jsonb_build_object('items', coalesce(v_items, '[]'::jsonb), 'total_count', coalesce(v_total, 0));
end;
$$;

ALTER FUNCTION public.search_jobs_with_education(
  p_search_query text,
  p_sort_by text,
  p_sort_order text,
  p_limit integer,
  p_offset integer,
  p_job_type text,
  p_experience_level text,
  p_salary_min bigint,
  p_salary_max bigint,
  p_posted_since_days integer,
  p_match_my_education boolean,
  p_source_filter text
) OWNER TO postgres;

-- 5. Security: anon and PUBLIC cannot call this RPC; authenticated and service_role can.
REVOKE ALL ON FUNCTION public.search_jobs_with_education(
  text, text, text, integer, integer, text, text, bigint, bigint, integer, boolean, text
) FROM PUBLIC, anon;

GRANT EXECUTE ON FUNCTION public.search_jobs_with_education(
  text, text, text, integer, integer, text, text, bigint, bigint, integer, boolean, text
) TO authenticated, service_role;
