-- ============================================================
-- Alumni Connect Leak Fixes — 5 confirmed leaks + 1 minor fix
-- ============================================================
-- Fix 1: Directory view — exclude staff roles, add role_priority
-- Fix 2: Mentorship — remove tier check that blocks free users
-- Fix 3: Jobs — filter employer_posted jobs when placements_enabled is off
-- Fix 4: Alumni role — remove 7 placement features from feature_role_permissions
-- Fix 5: Alumni Connect package — remove 10 placement features from package_features
-- Fix 6: is_mentor_selectable — add role check (exclude students/employers as mentors)
-- ============================================================

-- ============================================================
-- Fix 1: Recreate alumni_directory_public view
-- Exclude staff roles (admin, placement_officer, account_manager, etc.)
-- Keep alumni (priority 1), students (priority 2), employers (priority 3)
-- ============================================================
CREATE OR REPLACE VIEW public.alumni_directory_public AS
SELECT
  id, first_name, last_name, full_name, avatar_url,
  graduation_year, degree_program, department,
  current_job_title, company_name, location, location_city, location_country,
  primary_role AS role, bio, about, headline,
  linkedin_url, twitter_url, website_url,
  achievements, interests, skills, social_links, languages,
  batch_year, batch, is_mentor, is_available_for_mentorship,
  mentor_topics, mentorship_topics, is_verified, verified, verified_at,
  created_at, updated_at, last_seen, is_online, privacy_level, plan,
  CASE primary_role
    WHEN 'alumni' THEN 1
    WHEN 'student' THEN 2
    WHEN 'employer' THEN 3
    ELSE 4
  END AS role_priority
FROM profiles p
WHERE COALESCE(is_deleted, false) = false
  AND COALESCE(is_active, true) = true
  AND COALESCE(show_in_directory, true) = true
  AND approval_status = 'approved'::profile_approval_status
  AND primary_role IN ('alumni', 'student', 'employer')
  AND tenant_id = current_tenant_id();

-- ============================================================
-- Fix 2: Recreate mentorship_request_create without tier check
-- The require_plan_tier check blocked all 'starter' plan users
-- (all alumni and students) from using mentorship.
-- Rely on require_feature_flag('mentorship_enabled') only.
-- ============================================================
CREATE OR REPLACE FUNCTION public.mentorship_request_create(p_mentor_id uuid, p_message text, p_goals text)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
declare
  v_mentee_id uuid := auth.uid();
  v_mentee_role text;
  v_mentee_ok boolean;
  v_mentor_ok boolean;
  v_programs_ok boolean;
  v_recent_count integer;
  v_global_count integer;
  v_has_active_rel boolean;
  v_request_id uuid;
  v_mentee_tenant uuid;
  v_mentor_tenant uuid;
begin
  PERFORM require_feature_flag('mentorship_enabled');

  if v_mentee_id is null then
    raise exception 'Not authenticated' using errcode = '28000';
  end if;

  v_mentee_role := get_actor_role(v_mentee_id)::text;
  if v_mentee_role not in ('alumni','student') then
    raise exception 'Only alumni and students can request mentorship' using errcode = '42501';
  end if;

  select (approval_status = 'approved' and coalesce(is_deleted, false) = false and coalesce(is_active, true) = true),
         tenant_id
    into v_mentee_ok, v_mentee_tenant
  from profiles
  where id = v_mentee_id;

  if not v_mentee_ok then
    raise exception 'Mentee profile not eligible for mentorship';
  end if;

  if v_mentee_tenant is distinct from current_tenant_id() then
    raise exception 'Mentee profile is not in the active tenant' using errcode = '42501';
  end if;

  -- Validate mentor is selectable (includes tenant boundary + role check)
  v_mentor_ok := is_mentor_selectable(p_mentor_id);
  if not v_mentor_ok then
    raise exception 'Mentor not available for selection';
  end if;

  select tenant_id into v_mentor_tenant
  from profiles
  where id = p_mentor_id;

  if v_mentor_tenant is distinct from current_tenant_id() then
    raise exception 'Mentor is not in the active tenant' using errcode = '42501';
  end if;

  v_programs_ok := is_mentee_below_program_limit(v_mentee_id);
  if not v_programs_ok then
    raise exception 'You have reached the maximum of 5 mentorship programs (active or pending).' using errcode = 'P0001';
  end if;

  select exists (
    select 1
    from mentorship_relationships
    where mentor_id = p_mentor_id
      and mentee_id = v_mentee_id
      and status = 'active'
      and end_date is null
      and tenant_id = current_tenant_id()
  ) into v_has_active_rel;

  if v_has_active_rel then
    raise exception 'You already have an active mentorship with this mentor.';
  end if;

  select count(*) into v_recent_count
  from mentorship_requests
  where mentee_id = v_mentee_id
    and mentor_id = p_mentor_id
    and created_at >= now() - interval '48 hours'
    and tenant_id = current_tenant_id();

  if v_recent_count >= 3 then
    raise exception 'You have already sent 3 requests to this mentor in the last 48 hours. Please try again later.' using errcode = 'P0001';
  end if;

  select count(*) into v_global_count
  from mentorship_requests
  where mentee_id = v_mentee_id
    and created_at >= now() - interval '48 hours'
    and tenant_id = current_tenant_id();

  if v_global_count >= 10 then
    raise exception 'You have reached the maximum of 10 mentorship requests in 48 hours. Please try again later.' using errcode = 'P0001';
  end if;

  insert into mentorship_requests (
    mentee_id, mentor_id, status, message, goals, tenant_id
  ) values (
    v_mentee_id, p_mentor_id, 'pending', p_message, p_goals, current_tenant_id()
  ) returning id into v_request_id;

  return v_request_id;
end;
$function$;

-- ============================================================
-- Fix 3: Jobs — filter employer_posted jobs when placements_enabled is off
-- Drop the 13-param overload (no p_source_filter), keep only the 14-param version
-- Add employer job filter in the default (else) branch
-- ============================================================

-- Drop the 13-param overload to eliminate PostgREST ambiguity
DROP FUNCTION IF EXISTS public.get_jobs_public_v5(
  text, text, text, integer, integer, text, text, text, text, text, integer, integer, integer
);

-- Recreate the 14-param version with employer job filter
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
  id uuid, title text, description text, company_id uuid,
  company_name text, company_logo_url text, logo_url text,
  application_url text, external_url text, apply_url text,
  source_type text, application_deadline timestamp with time zone,
  deadline timestamp with time zone, status text, department text,
  job_type text, experience_level text, industry text, location text,
  salary_min integer, salary_max integer, skills text[],
  is_active boolean, is_approved boolean, created_at timestamp with time zone,
  total_count bigint, placement_drive_id uuid, placement_drive_title text,
  job_origin text, shared_by_profile_id uuid, employer_owner_id uuid
)
LANGUAGE sql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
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
  from jobs j
  left join companies c on c.id = j.company_id
  left join placement_drives pd on pd.id = j.placement_drive_id
  where
    j.is_active = true
    and j.is_approved = true
    and j.tenant_id = current_tenant_id()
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
        else
          -- Default: show placement drive jobs (if visible) AND non-employer jobs
          -- Employer-posted jobs only show if placements_enabled is on
          (j.placement_drive_id is null or j.placement_visibility = 'all')
          and (
            -- If placements_enabled is on, show all jobs
            EXISTS (SELECT 1 FROM feature_flags WHERE key = 'placements_enabled' AND enabled = true)
            OR
            -- If placements_enabled is off, hide employer_posted jobs
            COALESCE(j.job_origin, 'alumni_shared') != 'employer_posted'
          )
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

-- ============================================================
-- Fix 4: Remove 7 placement features from alumni role
-- ============================================================
DELETE FROM feature_role_permissions
WHERE role = 'alumni'
  AND feature_key IN (
    'applicant_tracking',
    'batch_eligibility',
    'company_crm',
    'job_portal_ats',
    'placement_drives',
    'placement_reports',
    'placements_enabled'
  );

-- ============================================================
-- Fix 5: Remove 10 placement features from Alumni Connect package
-- ============================================================
DELETE FROM package_features
WHERE package_id = '64353ded-90ba-4a4d-8d5e-bd62612013c3'
  AND feature_key IN (
    'applicant_tracking',
    'batch_eligibility',
    'companies_enabled',
    'company_crm',
    'cross_module_analytics',
    'job_portal_ats',
    'outcome_evidence_center_enabled',
    'placement_drives',
    'placement_reports',
    'placements_enabled'
  );

-- ============================================================
-- Fix 6: Recreate is_mentor_selectable with role check
-- Only alumni, admin, and platform_admin can be mentors
-- Students and employers are excluded
-- ============================================================
CREATE OR REPLACE FUNCTION public.is_mentor_selectable(p_mentor_id uuid)
RETURNS boolean
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_profile_approved    boolean;
  v_profile_deleted     boolean;
  v_profile_active      boolean;
  v_profile_available   boolean;
  v_profile_max_mentees integer;
  v_profile_tenant      uuid;
  v_profile_role        text;
  v_has_mentor_row      boolean := false;
  v_mentor_status       text;
  v_mentor_max_mentees  integer;
  v_max_mentees         integer;
  v_current_mentees     integer;
BEGIN
  SELECT
    (approval_status = 'approved'),
    COALESCE(is_deleted, false),
    COALESCE(is_active, true),
    COALESCE(is_available_for_mentorship, false),
    max_mentees,
    tenant_id,
    primary_role
  INTO
    v_profile_approved,
    v_profile_deleted,
    v_profile_active,
    v_profile_available,
    v_profile_max_mentees,
    v_profile_tenant,
    v_profile_role
  FROM profiles
  WHERE id = p_mentor_id;

  IF NOT FOUND THEN
    RETURN false;
  END IF;

  -- Tenant boundary: the mentor must live in the caller's active tenant
  IF v_profile_tenant IS DISTINCT FROM current_tenant_id() THEN
    RETURN false;
  END IF;

  -- Role check: only alumni, admin, and platform_admin can be mentors
  -- Students and employers cannot be mentors
  IF v_profile_role NOT IN ('alumni', 'admin', 'platform_admin') THEN
    RETURN false;
  END IF;

  IF NOT v_profile_approved OR v_profile_deleted OR NOT v_profile_active THEN
    RETURN false;
  END IF;

  SELECT TRUE, status, max_mentees
  INTO v_has_mentor_row, v_mentor_status, v_mentor_max_mentees
  FROM mentors
  WHERE user_id = p_mentor_id;

  IF NOT v_has_mentor_row THEN
    RETURN false;
  END IF;

  IF v_mentor_status <> 'approved' THEN
    RETURN false;
  END IF;

  IF NOT v_profile_available THEN
    RETURN false;
  END IF;

  v_max_mentees := COALESCE(v_mentor_max_mentees, v_profile_max_mentees, 5);

  SELECT COUNT(*)
  INTO v_current_mentees
  FROM mentorship_relationships
  WHERE mentor_id = p_mentor_id
    AND status = 'active'
    AND tenant_id = current_tenant_id();

  IF v_current_mentees >= v_max_mentees THEN
    RETURN false;
  END IF;

  RETURN true;
END;
$function$;
