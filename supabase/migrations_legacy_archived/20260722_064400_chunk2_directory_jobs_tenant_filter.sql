-- Chunk 2 of broad SECURITY DEFINER audit:
-- Add tenant_id scoping to public directory views and the public job feed RPCs.
-- These views/RPCs are SECURITY DEFINER and were leaking cross-tenant rows.

BEGIN;

-- 1. Scope directory_profiles_base to the caller's tenant.
--    This fixes get_directory_profiles_search, get_directory_profiles_advanced (12-arg),
--    get_directory_profiles_secure admin branch, and get_directory_cards.
CREATE OR REPLACE VIEW public.directory_profiles_base AS
SELECT
  id, first_name, last_name, full_name, graduation_year, degree_program, department,
  current_job_title, company_name, location, location_city, location_country, avatar_url,
  role, approval_status, is_active, is_deleted, show_in_directory, is_hidden, bio, about,
  headline, linkedin_url, twitter_url, website_url, achievements, interests, skills,
  social_links, languages, batch_year, batch, degree, major, major_specialization,
  specialization, profession, experience, work_experience, education, positions, is_mentor,
  is_available_for_mentorship, mentor_topics, mentorship_topics, mentor_status, mentee_status,
  is_verified, verified, verified_at, created_at, updated_at, last_seen, is_online,
  privacy_level, privacy_settings, expected_graduation_year, plan, onboarding_completed_at,
  onboarding_skipped
FROM public.profiles
WHERE COALESCE(is_deleted, false) = false
  AND COALESCE(is_active, true) = true
  AND COALESCE(is_hidden, false) = false
  AND COALESCE(show_in_directory, true) = true
  AND COALESCE(approval_status::text, 'pending'::text) = 'approved'::text
  AND tenant_id = public.current_tenant_id();

ALTER VIEW public.directory_profiles_base SET (security_invoker = true);

-- 2. Scope alumni_directory_public to the caller's tenant (fixes get_directory_profiles_advanced 9-arg).
CREATE OR REPLACE VIEW public.alumni_directory_public AS
SELECT
  id, first_name, last_name, full_name, avatar_url, graduation_year, degree_program,
  department, current_job_title, company_name, location, location_city, location_country,
  role, bio, about, headline, linkedin_url, twitter_url, website_url, achievements,
  interests, skills, social_links, languages, batch_year, batch, is_mentor,
  is_available_for_mentorship, mentor_topics, mentorship_topics, is_verified, verified,
  verified_at, created_at, updated_at, last_seen, is_online, privacy_level, plan
FROM public.profiles
WHERE COALESCE(is_deleted, false) = false
  AND COALESCE(is_active, true) = true
  AND COALESCE(is_hidden, false) = false
  AND COALESCE(show_in_directory, true) = true
  AND COALESCE(approval_status::text, 'pending'::text) = 'approved'::text
  AND tenant_id = public.current_tenant_id();

ALTER VIEW public.alumni_directory_public SET (security_invoker = true);

-- 3. Scope directory_profiles_public to the caller's tenant (fixes get_directory_profiles_secure non-admin branch).
CREATE OR REPLACE VIEW public.directory_profiles_public AS
SELECT
  dp.id, dp.first_name, dp.last_name, dp.full_name, dp.graduation_year,
  dp.degree_program, dp.department, dp.current_job_title, dp.company_name, dp.location,
  dp.location_city, dp.location_country, dp.avatar_url, dp.role, dp.approval_status,
  dp.is_active, dp.is_deleted, dp.show_in_directory, dp.batch_year, p.about, p.education,
  p.work_experience, p.skills, p.achievements, p.interests, p.languages, p.degree_code,
  p.department_id, p.cover_image, p.is_verified, p.created_at, p.updated_at
FROM public.directory_profiles_base dp
JOIN public.profiles p ON p.id = dp.id
WHERE COALESCE(dp.is_deleted, false) = false
  AND COALESCE(dp.is_active, true) = true
  AND COALESCE(dp.show_in_directory, true) = true
  AND dp.approval_status = 'approved'::public.profile_approval_status
  AND dp.role <> 'employer'::public.app_role_enum
  AND p.tenant_id = public.current_tenant_id();

ALTER VIEW public.directory_profiles_public SET (security_invoker = true);

-- 4. Scope public job feed to the caller's tenant.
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
  p_posted_since_days integer DEFAULT NULL::integer
)
RETURNS TABLE(
  id uuid, title text, description text, company_id uuid, company_name text,
  company_logo_url text, logo_url text, application_url text, external_url text,
  apply_url text, source_type text, application_deadline timestamp with time zone,
  deadline timestamp with time zone, status text, department text, job_type text,
  experience_level text, industry text, location text, salary_min integer,
  salary_max integer, skills text[], is_active boolean, is_approved boolean,
  created_at timestamp with time zone, total_count bigint,
  placement_drive_id uuid, placement_drive_title text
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
    pd.title as placement_drive_title
  from public.jobs j
  left join public.companies c on c.id = j.company_id
  left join public.placement_drives pd on pd.id = j.placement_drive_id
  where
    j.is_active = true
    and j.is_approved = true
    and j.tenant_id = public.current_tenant_id()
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
$function$;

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
    j.id, j.title, j.description, j.company_id,
    coalesce(c.name, j.company_name) as company_name,
    coalesce(j.logo_url, c.logo_url) as company_logo_url,
    j.logo_url, j.application_url, j.external_url, j.apply_url,
    case
      when coalesce(j.apply_url, j.application_url, j.external_url) is not null then
        case when j.apply_url is not null or j.application_url is not null then 'in_app' else 'quick_link' end
      else null
    end as source_type,
    j.application_deadline, j.deadline, j.status, j.department, j.job_type,
    j.experience_level, j.industry, j.location, j.salary_min, j.salary_max,
    j.skills, j.is_active, j.is_approved, j.created_at,
    j.placement_drive_id, pd.title as placement_drive_title,
    j.job_origin, j.shared_by_profile_id, j.employer_owner_id
  from public.jobs j
  left join public.companies c on c.id = j.company_id
  left join public.placement_drives pd on pd.id = j.placement_drive_id
  where
    j.is_active = true
    and j.is_approved = true
    and j.tenant_id = public.current_tenant_id()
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
      case
        when p_source_filter = 'campus' then j.placement_drive_id is not null
        when p_source_filter = 'employer' then
          (j.job_origin = 'employer_posted' or j.employer_owner_id is not null)
          and j.placement_drive_id is null
        when p_source_filter = 'alumni' then
          (j.job_origin = 'alumni_shared' or j.shared_by_profile_id is not null)
          and j.placement_drive_id is null
        else (j.placement_drive_id is null or j.placement_visibility = 'all')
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

COMMIT;
