-- FC-014 P1: Fix job discovery source filters
-- Date: 2026-07-17
-- Purpose:
--   1. Add job_origin, shared_by_profile_id, employer_owner_id to get_jobs_public_v5
--      so frontend can classify jobs by opportunity source (employer/alumni).
--   2. Add p_source_filter parameter to enable server-side filtering by source,
--      fixing pagination for source-filtered views.
--   3. When p_source_filter = 'campus', include drive-linked jobs (placement_visibility = 'drive_only')
--      so Campus Placement filter shows jobs instead of empty list.
--   4. Same changes to search_jobs_with_education RPC.

-- ============================================================================
-- 1. Update get_jobs_public_v5
-- ============================================================================
CREATE OR REPLACE FUNCTION public.get_jobs_public_v5(
  p_search_query text DEFAULT NULL::text,
  p_sort_by text DEFAULT 'created_at'::text,
  p_sort_order text DEFAULT 'desc'::text,
  p_limit integer DEFAULT 12,
  p_offset integer DEFAULT 0,
  p_department text DEFAULT NULL::text,
  p_job_type text DEFAULT NULL::text,
  p_experience_level text DEFAULT NULL::text,
  p_location text DEFAULT NULL::text,
  p_industry text DEFAULT NULL::text,
  p_salary_min integer DEFAULT NULL::integer,
  p_salary_max integer DEFAULT NULL::integer,
  p_posted_since_days integer DEFAULT NULL::integer,
  p_source_filter text DEFAULT NULL::text
)
RETURNS TABLE(
  id uuid, title text, description text, company_id uuid, company_name text,
  company_logo_url text, logo_url text, application_url text, external_url text,
  apply_url text, source_type text, application_deadline timestamp with time zone,
  deadline timestamp with time zone, status text, department text, job_type text,
  experience_level text, industry text, location text, salary_min integer,
  salary_max integer, skills text[], is_active boolean, is_approved boolean,
  created_at timestamp with time zone, total_count bigint,
  placement_drive_id uuid, placement_drive_title text,
  job_origin text, shared_by_profile_id uuid, employer_owner_id uuid
)
LANGUAGE sql
SECURITY DEFINER
SET search_path TO 'public'
AS $function$
with base as (
  select
    j.id,
    j.title,
    j.description,
    j.company_id,
    coalesce(c.name, j.company_name) as company_name,
    coalesce(j.logo_url, c.logo_url) as company_logo_url,
    j.logo_url,
    j.application_url,
    j.external_url,
    j.apply_url,
    case
      when coalesce(j.apply_url, j.application_url, j.external_url) is not null then
        case
          when j.apply_url is not null or j.application_url is not null then 'in_app'
          else 'quick_link'
        end
      else null
    end as source_type,
    j.application_deadline,
    j.deadline,
    j.status,
    j.department,
    j.job_type,
    j.experience_level,
    j.industry,
    j.location,
    j.salary_min,
    j.salary_max,
    j.skills,
    j.is_active,
    j.is_approved,
    j.created_at,
    j.placement_drive_id,
    pd.title as placement_drive_title,
    j.job_origin,
    j.shared_by_profile_id,
    j.employer_owner_id
  from public.jobs j
  left join public.companies c on c.id = j.company_id
  left join public.placement_drives pd on pd.id = j.placement_drive_id
  where
    j.is_active = true
    and j.is_approved = true
    and (p_department       is null or j.department       = p_department)
    and (p_job_type         is null or j.job_type         = p_job_type)
    and (p_experience_level is null or j.experience_level = p_experience_level)
    and (p_location         is null or j.location ilike ('%' || p_location || '%'))
    and (p_industry         is null or j.industry         = p_industry)
    and (
      (p_salary_min is null and p_salary_max is null) or
      (
        (j.salary_min is not null or j.salary_max is not null) and
        (p_salary_min is null or coalesce(j.salary_max, j.salary_min) >= p_salary_min) and
        (p_salary_max is null or coalesce(j.salary_min, j.salary_max) <= p_salary_max)
      )
    )
    and (
      p_posted_since_days is null or
      j.created_at >= (now() - make_interval(days => p_posted_since_days))
    )
    and (
      p_search_query is null or (
        j.title ilike ('%' || p_search_query || '%')
        or j.description ilike ('%' || p_search_query || '%')
        or coalesce(c.name, j.company_name) ilike ('%' || p_search_query || '%')
        or j.location ilike ('%' || p_search_query || '%')
        or exists (
          select 1
          from unnest(j.skills) as s(skill)
          where s.skill ilike ('%' || p_search_query || '%')
        )
      )
    )
    -- FC-014: Source filter controls drive visibility
    and (
      case
        when p_source_filter = 'campus' then
          -- Campus filter: include ALL drive-linked jobs (regardless of placement_visibility)
          j.placement_drive_id is not null
        when p_source_filter = 'employer' then
          -- Employer filter: jobs with employer origin, NOT drive-linked
          (j.job_origin = 'employer_posted' or j.employer_owner_id is not null)
          and j.placement_drive_id is null
        when p_source_filter = 'alumni' then
          -- Alumni filter: jobs with alumni origin, NOT drive-linked
          (j.job_origin = 'alumni_shared' or j.shared_by_profile_id is not null)
          and j.placement_drive_id is null
        else
          -- Default (no source filter or legacy filters): exclude drive_only jobs
          (j.placement_drive_id is null or j.placement_visibility = 'all')
      end
    )
),
counted as (
  select b.*, count(*) over () as total_count
  from base b
)
select
  id, title, description, company_id, company_name, company_logo_url, logo_url,
  application_url, external_url, apply_url, source_type, application_deadline,
  deadline, status, department, job_type, experience_level, industry, location,
  salary_min, salary_max, skills, is_active, is_approved, created_at, total_count,
  placement_drive_id, placement_drive_title,
  job_origin, shared_by_profile_id, employer_owner_id
from counted
order by
  case when p_sort_by in ('created_at') and p_sort_order = 'asc'  then created_at          end asc  nulls last,
  case when p_sort_by in ('created_at') and p_sort_order = 'desc' then created_at          end desc nulls last,
  case when p_sort_by in ('title')      and p_sort_order = 'asc'  then title               end asc  nulls last,
  case when p_sort_by in ('title')      and p_sort_order = 'desc' then title               end desc nulls last,
  case when p_sort_by in ('deadline')   and p_sort_order = 'asc'  then application_deadline end asc  nulls last,
  case when p_sort_by in ('deadline')   and p_sort_order = 'desc' then application_deadline end desc nulls last
offset p_offset
limit  p_limit;
$function$;

-- Revoke anon access (SECURITY DEFINER function should not be anon-callable)
REVOKE EXECUTE ON FUNCTION public.get_jobs_public_v5 FROM anon, PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_jobs_public_v5 TO authenticated, service_role;

-- ============================================================================
-- 2. Update search_jobs_with_education
-- ============================================================================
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
AS $function$
declare
  v_profile_id uuid := auth.uid();
  v_degree_code text;
  v_department text;
  v_user_level job_education_level;
  v_items jsonb := '[]'::jsonb;
  v_total int := 0;
  v_sort_col text := coalesce(nullif(p_sort_by, ''), 'created_at');
  v_sort_dir text := case when lower(coalesce(p_sort_order, 'desc')) = 'asc' then 'asc' else 'desc' end;
  v_match boolean := coalesce(p_match_my_education, true);
begin
  select degree_code, department
  into v_degree_code, v_department
  from public.profiles
  where id = v_profile_id;

  if v_degree_code is not null then
    v_user_level := case
      when v_degree_code ilike '%phd%' or v_degree_code ilike '%doctor%' then 'phd'::job_education_level
      when v_degree_code ilike '%master%' or v_degree_code ilike '%mba%' or v_degree_code ilike '%m.%' then 'masters'::job_education_level
      when v_degree_code ilike '%bachelor%' or v_degree_code ilike '%b.%' or v_degree_code ilike '%be%' or v_degree_code ilike '%btech%' then 'bachelors'::job_education_level
      when v_degree_code ilike '%diploma%' then 'diploma'::job_education_level
      else 'other'::job_education_level
    end;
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
      -- FC-014: Source filter controls drive visibility
      and (
        case
          when p_source_filter = 'campus' then
            j.placement_drive_id is not null
          when p_source_filter = 'employer' then
            (j.job_origin = 'employer_posted' or j.employer_owner_id is not null)
            and j.placement_drive_id is null
          when p_source_filter = 'alumni' then
            (j.job_origin = 'alumni_shared' or j.shared_by_profile_id is not null)
            and j.placement_drive_id is null
          else
            (j.placement_drive_id is null or j.placement_visibility = 'all')
        end
      )
  )
  select
    coalesce(jsonb_agg(jsonb_build_object(
      'id', s.id,
      'title', s.title,
      'company_name', s.company_name,
      'location', s.location,
      'job_type', s.job_type,
      'experience_level', s.experience_level,
      'education_requirements', s.education_requirements,
      'department', s.department,
      'salary_min', s.salary_min,
      'salary_max', s.salary_max,
      'salary_range', s.salary_range,
      'application_url', s.application_url,
      'logo_url', s.logo_url,
      'source_type', s.source_type,
      'status', s.status,
      'is_active', s.is_active,
      'is_approved', s.is_approved,
      'created_at', s.created_at,
      'application_deadline', s.application_deadline,
      'contact_name', case when s.approval_status = 'approved' then s.contact_name end,
      'contact_email', case when s.approval_status = 'approved' then s.contact_email end,
      'contact_phone', case when s.approval_status = 'approved' then s.contact_phone end,
      'placement_drive_id', s.placement_drive_id,
      'placement_drive_title', s.placement_drive_title,
      'job_origin', s.job_origin,
      'shared_by_profile_id', s.shared_by_profile_id,
      'employer_owner_id', s.employer_owner_id
    )), '[]'::jsonb),
    coalesce(max(s.total_count), 0)
  into v_items, v_total
  from (
    select b.*, count(*) over () as total_count
    from base b
    order by
      case when v_sort_col = 'created_at' and v_sort_dir = 'asc' then b.created_at end asc nulls last,
      case when v_sort_col = 'created_at' and v_sort_dir = 'desc' then b.created_at end desc nulls last,
      case when v_sort_col = 'title' and v_sort_dir = 'asc' then b.title end asc nulls last,
      case when v_sort_col = 'title' and v_sort_dir = 'desc' then b.title end desc nulls last,
      case when v_sort_col = 'deadline' and v_sort_dir = 'asc' then b.application_deadline end asc nulls last,
      case when v_sort_col = 'deadline' and v_sort_dir = 'desc' then b.application_deadline end desc nulls last
    limit p_limit offset p_offset
  ) s;

  return jsonb_build_object('items', v_items, 'total_count', v_total);
end;
$function$;

-- Revoke anon access
REVOKE EXECUTE ON FUNCTION public.search_jobs_with_education(text, text, text, integer, integer, text, text, bigint, bigint, integer, boolean, text) FROM anon, PUBLIC;
GRANT EXECUTE ON FUNCTION public.search_jobs_with_education(text, text, text, integer, integer, text, text, bigint, bigint, integer, boolean, text) TO authenticated, service_role;
