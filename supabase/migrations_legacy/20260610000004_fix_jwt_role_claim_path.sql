-- FIX: Backend RPCs read role from wrong JWT claim path
--
-- Root Cause:
--   Multiple functions read `jwt->>'role'` (top-level Postgres role = 'authenticated')
--   instead of `jwt->'app_metadata'->>'role'` (custom user role = 'admin', 'super_admin').
--
--   This caused admin/super_admin users to be treated as 'alumni' in RPC checks,
--   breaking job application visibility, my-posted-jobs, resume access, and
--   mentorship admin actions.
--
-- Functions patched:
--   1. claim_role()                    — canonical role resolver
--   2. get_applications_for_job_v2()   — alumni job application visibility (H06)
--   3. get_my_posted_jobs_v2()         — alumni/employer job management
--   4. can_read_resume()              — resume download authorization
--   5. admin_update_mentee_status()   — mentorship admin actions

begin;

-- 1. Fix canonical helper: claim_role()
--    Checks app_metadata.role first, then top-level role, then 'alumni'
CREATE OR REPLACE FUNCTION public.claim_role()
RETURNS text
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
  select coalesce(
    nullif(current_setting('request.jwt.claims', true), '')::jsonb -> 'app_metadata' ->> 'role',
    nullif(current_setting('request.jwt.claims', true), '')::jsonb ->> 'role',
    'alumni'
  );
$function$;

-- 2. Fix get_applications_for_job_v2()
CREATE OR REPLACE FUNCTION public.get_applications_for_job_v2(
  p_job_id uuid,
  p_limit integer DEFAULT 50,
  p_offset integer DEFAULT 0
)
RETURNS TABLE (
  id uuid,
  applicant_id uuid,
  job_id uuid,
  status text,
  created_at timestamptz,
  applicant_name text,
  applicant_email text,
  resume_url text,
  rejection_reason text,
  employer_internal_notes text,
  total_count bigint
)
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
  with role_name as (
    select coalesce(
      nullif(current_setting('request.jwt.claims', true), '')::jsonb -> 'app_metadata' ->> 'role',
      nullif(current_setting('request.jwt.claims', true), '')::jsonb ->> 'role',
      'alumni'
    ) as r
  ),
  owner_ok as (
    select 1
    from public.jobs j, role_name rn
    where j.id = p_job_id
      and (
        rn.r in ('admin','super_admin')
        or j.created_by = auth.uid()
        or j.posted_by  = auth.uid()
        or j.user_id    = auth.uid()
      )
  ),
  base as (
    select
      a.id, a.applicant_id, a.job_id, a.status, a.created_at, a.resume_url,
      a.rejection_reason,
      a.employer_internal_notes,
      coalesce(p.full_name, concat_ws(' ', p.first_name, p.last_name)) as applicant_name,
      p.email as applicant_email
    from public.job_applications a
    join owner_ok ok on true
    left join public.profiles p on p.id = a.applicant_id
    where a.job_id = p_job_id
  )
  select
    b.id, b.applicant_id, b.job_id, b.status, b.created_at,
    b.applicant_name, b.applicant_email, b.resume_url,
    b.rejection_reason, b.employer_internal_notes,
    count(*) over() as total_count
  from base b
  order by b.created_at desc
  limit greatest(p_limit,0) offset greatest(p_offset,0);
$function$;

-- 3. Fix get_my_posted_jobs_v2() — overload 1 (legacy 3-param version)
CREATE OR REPLACE FUNCTION public.get_my_posted_jobs_v2(
  p_search text DEFAULT NULL,
  p_limit integer DEFAULT 20,
  p_offset integer DEFAULT 0,
  p_sort_by text DEFAULT 'created_at',
  p_sort_dir text DEFAULT 'desc'
)
RETURNS TABLE (
  id uuid,
  title text,
  company_name text,
  deadline timestamptz,
  is_approved boolean,
  is_active boolean,
  created_at timestamptz,
  total_count bigint
)
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
  with role_name as (
    select coalesce(
      nullif(current_setting('request.jwt.claims', true), '')::jsonb -> 'app_metadata' ->> 'role',
      nullif(current_setting('request.jwt.claims', true), '')::jsonb ->> 'role',
      'alumni'
    ) as r
  ),
  mine as (
    select *
    from public.jobs j, role_name rn
    where (rn.r in ('admin','super_admin'))
       or (j.created_by = auth.uid() or j.posted_by = auth.uid())
  ),
  filtered as (
    select * from mine
    where p_search is null
       or title ilike '%'||p_search||'%'
       or company_name ilike '%'||p_search||'%'
       or coalesce(location,'') ilike '%'||p_search||'%'
  ),
  numbered as (
    select *, count(*) over() as total_count from filtered
  )
  select id, title, company_name, deadline, is_approved, is_active, created_at, total_count
  from numbered
  order by
    case when p_sort_by='deadline'   and p_sort_dir='asc'  then deadline end asc nulls last,
    case when p_sort_by='deadline'   and p_sort_dir='desc' then deadline end desc nulls last,
    case when p_sort_by='created_at' and p_sort_dir='asc'  then created_at end asc nulls last,
    case when p_sort_by='created_at' and p_sort_dir='desc' then created_at end desc nulls last,
    id desc
  limit greatest(p_limit,0) offset greatest(p_offset,0);
$function$;

-- 4. Fix can_read_resume()
CREATE OR REPLACE FUNCTION public.can_read_resume(p_path text)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
  select exists (
    select 1
    from public.job_applications a
    join public.jobs j on j.id = a.job_id
    where
      (
        a.resume_path = p_path
        or a.resume_url = p_path
      )
      and (
        a.applicant_id = auth.uid()
        or j.created_by = auth.uid()
        or j.posted_by  = auth.uid()
        or j.user_id    = auth.uid()
        or coalesce(
             nullif(current_setting('request.jwt.claims', true), '')::jsonb -> 'app_metadata' ->> 'role',
             nullif(current_setting('request.jwt.claims', true), '')::jsonb ->> 'role',
             'alumni'
           ) in ('admin','super_admin')
      )
  );
$function$;

-- 5. Fix admin_update_mentee_status()
CREATE OR REPLACE FUNCTION public.admin_update_mentee_status(
  p_user_id uuid,
  p_status text
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_role text := lower(coalesce(
    nullif(current_setting('request.jwt.claims', true), '')::jsonb -> 'app_metadata' ->> 'role',
    nullif(current_setting('request.jwt.claims', true), '')::jsonb ->> 'role',
    ''
  ));
begin
  if p_user_id is null then
    raise exception 'p_user_id is required';
  end if;

  if p_status is null or p_status = '' then
    raise exception 'p_status is required';
  end if;

  if v_role not in ('admin', 'super_admin') then
    raise exception 'not_authorized';
  end if;

  update public.profiles
     set mentee_status = lower(p_status),
         updated_at = now()
   where id = p_user_id;

  if not found then
    raise exception 'profile_not_found';
  end if;
end;
$function$;

commit;
