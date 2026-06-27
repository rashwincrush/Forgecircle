-- ============================================================================
-- Placement ↔ Job Portal Boundary Fix
-- Date: 2026-06-27
-- Scope: Jobs, Placement Drives
--
-- Problem:
-- Jobs created from or linked to a placement drive were leaking into the
-- public Job Portal because the public feed RPCs/view did not check
-- placement_drive_id or placement_visibility.
--
-- What this migration does:
-- 1. Defaults new drive-linked jobs to placement_visibility = 'drive_only' at
--    the frontend API layer (already changed in placementApi.js).
-- 2. Updates public job feed RPCs and the fallback view to hide drive-linked
--    jobs unless placement_visibility = 'all'.
-- 3. Exposes placement_drive_id and placement_drive_title in the public feed,
--    detail RPC, and fallback view so the UI can show attribution.
-- 4. Backfills existing drive-linked jobs to placement_visibility = 'drive_only'.
--
-- WARNING: This backfill makes existing drive-linked jobs hidden from the public
-- Job Portal by default. Any drive-linked job that should be publicly visible
-- must be explicitly re-marked with placement_visibility = 'all'.
--
-- Rollback: see bottom of file.
-- ============================================================================

-- ============================================================================
-- 1. BACKFILL EXISTING DRIVE-LINKED JOBS
-- ============================================================================
-- Any job already linked to a placement drive is presumed drive-only unless the
-- institution explicitly wants it public. This makes the boundary retroactive.
UPDATE public.jobs
SET placement_visibility = 'drive_only',
    placement_status = COALESCE(placement_status, 'drive_open')
WHERE placement_drive_id IS NOT NULL
  AND COALESCE(placement_visibility, 'all') = 'all';

-- ============================================================================
-- 2. PUBLIC JOB FEED RPC — hide drive-only jobs, expose drive attribution
-- ============================================================================
create or replace function public.get_jobs_public_v5(
  p_search_query text default null,
  p_sort_by text default 'created_at',
  p_sort_order text default 'desc',
  p_limit integer default 12,
  p_offset integer default 0,
  p_department text default null,
  p_job_type text default null,
  p_experience_level text default null,
  p_location text default null,
  p_industry text default null,
  p_salary_min integer default null,
  p_salary_max integer default null,
  p_posted_since_days integer default null
) returns table(
  id uuid,
  title text,
  description text,
  company_id uuid,
  company_name text,
  company_logo_url text,
  logo_url text,
  application_url text,
  external_url text,
  apply_url text,
  source_type text,
  application_deadline timestamptz,
  deadline timestamptz,
  status text,
  department text,
  job_type text,
  experience_level text,
  industry text,
  location text,
  salary_min integer,
  salary_max integer,
  skills text[],
  is_active boolean,
  is_approved boolean,
  created_at timestamptz,
  total_count bigint,
  placement_drive_id uuid,
  placement_drive_title text
) language sql security definer
set search_path = public
as $$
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
    pd.title as placement_drive_title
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
    and (
      j.placement_drive_id is null
      or j.placement_visibility = 'all'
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
  placement_drive_id, placement_drive_title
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
$$;

-- ============================================================================
-- 3. EDUCATION-MATCHING JOB FEED RPC — same boundary
-- ============================================================================
create or replace function public.search_jobs_with_education(
  p_search_query text default null,
  p_sort_by text default 'created_at',
  p_sort_order text default 'desc',
  p_limit int default 12,
  p_offset int default 0,
  p_job_type text default null,
  p_experience_level text default null,
  p_salary_min bigint default null,
  p_salary_max bigint default null,
  p_posted_since_days int default null,
  p_match_my_education boolean default true
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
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
      and (
        j.placement_drive_id is null
        or j.placement_visibility = 'all'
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
      'placement_drive_title', s.placement_drive_title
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
$$;

-- ============================================================================
-- 4. FALLBACK VIEW — same boundary and attribution
-- ============================================================================
create or replace view public.v_jobs_feed_inr as
select
  j.id,
  j.title,
  j.created_at,
  j.updated_at,
  j.location,
  j.job_type,
  j.experience_level,
  j.salary_min,
  j.salary_max,
  coalesce(j.application_deadline, j.deadline) as application_deadline,
  coalesce(j.is_active, true) as is_active,
  j.is_approved,
  j.application_url,
  null::text as source_type,
  j.company_id,
  coalesce(c.name, j.company_name) as company_name,
  coalesce(j.logo_url, c.logo_url) as company_logo_url,
  coalesce(a.applicant_count, 0)::bigint as applicant_count,
  case
    when j.salary_min is not null and j.salary_max is not null then to_char(j.salary_min, 'FM999,999,999') || ' - ' || to_char(j.salary_max, 'FM999,999,999')
    when j.salary_min is not null then 'From ' || to_char(j.salary_min, 'FM999,999,999')
    when j.salary_max is not null then 'Up to ' || to_char(j.salary_max, 'FM999,999,999')
    else null
  end as salary_range,
  case
    when j.salary_min is not null and j.salary_max is not null then '₹' || to_char(j.salary_min, 'FM999,999,999') || ' – ₹' || to_char(j.salary_max, 'FM999,999,999')
    when j.salary_min is not null then 'From ₹' || to_char(j.salary_min, 'FM999,999,999')
    when j.salary_max is not null then 'Up to ₹' || to_char(j.salary_max, 'FM999,999,999')
    else null
  end as salary_display,
  case
    when j.salary_min is not null and j.salary_max is not null then '₹' || to_char(j.salary_min, 'FM999,999,999') || ' – ₹' || to_char(j.salary_max, 'FM999,999,999')
    when j.salary_min is not null then 'From ₹' || to_char(j.salary_min, 'FM999,999,999')
    when j.salary_max is not null then 'Up to ₹' || to_char(j.salary_max, 'FM999,999,999')
    else null
  end as salary_display_inr,
  j.description,
  j.placement_drive_id,
  pd.title as placement_drive_title
from public.jobs j
left join public.companies c on c.id = j.company_id
left join public.placement_drives pd on pd.id = j.placement_drive_id
left join (
  select job_applications.job_id, count(*) as applicant_count
  from public.job_applications
  group by job_applications.job_id
) a on a.job_id = j.id
where coalesce(j.is_active, true)
  and ((j.status is null) or (j.status = 'active'))
  and ((j.open_at is null) or (j.open_at <= now()))
  and ((j.close_at is null) or (j.close_at >= now()))
  and (
    j.placement_drive_id is null
    or j.placement_visibility = 'all'
  );

-- ============================================================================
-- 5. JOB DETAIL RPC — expose drive attribution for detail page
-- ============================================================================
create or replace function public.get_job_details(p_id uuid)
returns table(
  id uuid,
  title text,
  description text,
  company_name text,
  company_logo_url text,
  logo_url text,
  location text,
  job_type text,
  department text,
  experience_level text,
  industry text,
  status text,
  is_active boolean,
  is_approved boolean,
  is_rejected boolean,
  deadline timestamptz,
  application_deadline timestamptz,
  expires_at timestamptz,
  posted_by uuid,
  created_by uuid,
  user_id uuid,
  company_id uuid,
  salary_min integer,
  salary_max integer,
  salary_range text,
  salary_display_inr text,
  skills text[],
  requirements text,
  application_url text,
  apply_url text,
  external_url text,
  source_type text,
  placement_drive_id uuid,
  placement_drive_title text
)
language sql stable security definer
set search_path to 'public'
as $$
select
  j.id,
  j.title,
  j.description,
  COALESCE(j.company_name, c.name)    AS company_name,
  COALESCE(j.logo_url,     c.logo_url) AS company_logo_url,
  j.logo_url,
  j.location,
  j.job_type,
  j.department,
  j.experience_level,
  j.industry,
  j.status,
  j.is_active,
  j.is_approved,
  j.is_rejected,
  COALESCE(j.deadline, j.application_deadline) AS deadline,
  j.application_deadline,
  j.expires_at,
  CASE WHEN get_user_role(auth.uid()) IN ('admin','super_admin') THEN j.posted_by END AS posted_by,
  CASE WHEN get_user_role(auth.uid()) IN ('admin','super_admin') THEN j.created_by END AS created_by,
  CASE WHEN get_user_role(auth.uid()) IN ('admin','super_admin') THEN j.user_id END AS user_id,
  j.company_id,
  j.salary_min,
  j.salary_max,
  j.salary_range,
  CASE
    WHEN j.salary_min IS NOT NULL AND j.salary_max IS NOT NULL THEN
      '₹' || to_char(j.salary_min, 'FM999,999,999') || ' – ₹' || to_char(j.salary_max, 'FM999,999,999')
    WHEN j.salary_min IS NOT NULL THEN 'From ₹' || to_char(j.salary_min, 'FM999,999,999')
    WHEN j.salary_max IS NOT NULL THEN 'Up to ₹' || to_char(j.salary_max, 'FM999,999,999')
    ELSE NULL
  END AS salary_display_inr,
  j.skills,
  j.requirements,
  j.application_url,
  j.apply_url,
  j.external_url,
  j.source_type,
  j.placement_drive_id,
  pd.title AS placement_drive_title
from public.jobs j
left join public.companies c on c.id = j.company_id
left join public.placement_drives pd on pd.id = j.placement_drive_id
where j.id = p_id
  and (
    get_user_role(auth.uid()) in ('admin','super_admin')
    or j.posted_by = auth.uid()
    or j.created_by = auth.uid()
    or (
      COALESCE(j.is_active, true)
      and j.is_approved
      and (
        COALESCE(j.deadline, j.application_deadline) IS NULL
        or COALESCE(j.deadline, j.application_deadline) >= now()
      )
    )
    or exists (
      select 1 from public.job_applications ja
      where ja.job_id = j.id and ja.applicant_id = auth.uid()
    )
  );
$$;

-- ============================================================================
-- ROLLBACK NOTES
-- ============================================================================
-- To rollback, restore the previous definitions of these objects from the
-- active source files:
--   - get_jobs_public_v5: supabase/migrations_legacy/20251214000003_fix_job_logos_exposure.sql
--   - search_jobs_with_education: supabase/migrations_legacy/202512140001_match_education_rpc.sql
--   - v_jobs_feed_inr: supabase/migrations_legacy/20251214000003_fix_job_logos_exposure.sql
--   - get_job_details: supabase/migrations/20241207_000000_baseline_schema.sql
--
-- The backfill update is not easily reversible unless you have a snapshot of
-- the previous placement_visibility values. If any drive-linked jobs were
-- intentionally public (placement_visibility = 'all'), they are now drive-only
-- and must be re-marked manually.
-- ============================================================================
