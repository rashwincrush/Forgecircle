-- ============================================================================
-- FC-EDU-MATCH: Restore structured education/department matching + add matched_reasons
-- Date: 2026-07-16
-- Scope: Jobs module — search_jobs_with_education RPC
--
-- Why this exists:
-- The live DB already runs the FC-014 structured degree/department algorithm,
-- but it does NOT return matched_reasons, so the UI cannot show why a job
-- was matched. This migration adds matched_reasons to the RPC output so the
-- frontend can display human-readable match badges like:
--   "🎓 Bachelor's Degree · Engineering"
--
-- Also adds matched_on as an empty array for backward compatibility with
-- existing frontend code that checks Array.isArray(job.matched_on).
--
-- Active overload preserved (same signature as FC-014):
--   search_jobs_with_education(
--     p_search_query text, p_sort_by text, p_sort_order text,
--     p_limit integer, p_offset integer, p_job_type text, p_experience_level text,
--     p_salary_min bigint, p_salary_max bigint, p_posted_since_days integer,
--     p_match_my_education boolean default true, p_source_filter text default null
--   ) returns jsonb
--
-- Personas: @DatabaseRLS + @SaaSArchitect + @QAEngineer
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
AS $$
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
  v_limit int := greatest(1, least(coalesce(p_limit, 12), 100));
  v_offset int := greatest(0, coalesce(p_offset, 0));
begin
  -- Fetch user education + department
  select degree_code, department
  into v_degree_code, v_department
  from public.profiles
  where id = v_profile_id;

  -- Map degree_code to enum level (fallback: NULL => no level)
  if v_degree_code is not null then
    v_user_level := case
      when v_degree_code ilike '%phd%' or v_degree_code ilike '%doctor%' then 'phd'::job_education_level
      when v_degree_code ilike '%master%' or v_degree_code ilike '%mba%' or v_degree_code ilike '%m.%' then 'masters'::job_education_level
      when v_degree_code ilike '%bachelor%' or v_degree_code ilike '%b.%' or v_degree_code ilike '%be%' or v_degree_code ilike '%btech%' then 'bachelors'::job_education_level
      when v_degree_code ilike '%diploma%' then 'diploma'::job_education_level
      else 'other'::job_education_level
    end;
  end if;

  -- If matching is requested but we have no mapped level, fall back to normal feed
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
      -- Match education level
      and (
        not v_match
        or j.education_requirements is null
        or j.education_requirements = '{}'::job_education_level[]
        or j.education_requirements && array[v_user_level]
      )
      -- Enforce department match when both sides present
      and (
        not v_match
        or v_department is null
        or v_department = ''
        or j.department is null
        or j.department = ''
        or lower(j.department) = lower(v_department)
      )
      -- Filters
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
      'employer_owner_id', s.employer_owner_id,
      -- Backward compat: empty array so existing frontend code doesn't break
      'matched_on', '[]'::jsonb,
      -- New: structured match reasons for UI badges
      'matched_reasons', case when v_match then jsonb_build_object(
        'education_level',
        case
          when s.education_requirements is not null and s.education_requirements && array[v_user_level]
          then v_user_level::text
          else null
        end,
        'department',
        case
          when v_department is not null and v_department != ''
               and s.department is not null and s.department != ''
               and lower(s.department) = lower(v_department)
          then s.department
          else null
        end,
        'match_active', true
      ) else null end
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
    limit v_limit offset v_offset
  ) s;

  return jsonb_build_object(
    'items', coalesce(v_items, '[]'::jsonb),
    'total_count', coalesce(v_total, 0)
  );
end;
$$;

ALTER FUNCTION public.search_jobs_with_education(
  text, text, text, integer, integer, text, text, bigint, bigint, integer, boolean, text
) OWNER TO postgres;

-- Revoke anon/PUBLIC execute; grant authenticated + service_role only
REVOKE ALL ON FUNCTION public.search_jobs_with_education(
  text, text, text, integer, integer, text, text, bigint, bigint, integer, boolean, text
) FROM anon;
REVOKE ALL ON FUNCTION public.search_jobs_with_education(
  text, text, text, integer, integer, text, text, bigint, bigint, integer, boolean, text
) FROM PUBLIC;
GRANT ALL ON FUNCTION public.search_jobs_with_education(
  text, text, text, integer, integer, text, text, bigint, bigint, integer, boolean, text
) TO authenticated;
GRANT ALL ON FUNCTION public.search_jobs_with_education(
  text, text, text, integer, integer, text, text, bigint, bigint, integer, boolean, text
) TO service_role;
