-- RPC gap closure migration
-- Generated automatically


-- V2 helper shims for legacy role-check functions
CREATE OR REPLACE FUNCTION public.app_is_admin() RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
    AS $$ SELECT public.is_admin_like(auth.uid()); $$;

CREATE OR REPLACE FUNCTION public.is_admin() RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
    AS $$ SELECT public.is_admin_like(auth.uid()); $$;

CREATE OR REPLACE FUNCTION public.fc_is_admin() RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
    AS $$ SELECT public.is_admin_like(auth.uid()); $$;

CREATE OR REPLACE FUNCTION "public"."get_applications_for_job_v2"("p_job_id" "uuid", "p_limit" integer DEFAULT 50, "p_offset" integer DEFAULT 0) RETURNS TABLE("id" "uuid", "applicant_id" "uuid", "job_id" "uuid", "status" "text", "created_at" timestamp with time zone, "applicant_name" "text", "applicant_email" "text", "resume_url" "text", "rejection_reason" "text", "employer_internal_notes" "text", "total_count" bigint)
LANGUAGE "sql"
STABLE
SECURITY DEFINER
AS $$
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
$$;

CREATE OR REPLACE FUNCTION public.get_mentorship_session_history(p_relationship_id UUID) RETURNS TABLE( session_id UUID, scheduled_at TIMESTAMPTZ, started_at TIMESTAMPTZ, ended_at TIMESTAMPTZ, status TEXT, mentor_notes TEXT, goals JSONB, rating INTEGER, feedback_text TEXT, duration_minutes INTEGER )
LANGUAGE sql
STABLE
SECURITY DEFINER
AS $$
  SELECT
    s.id AS session_id,
    s.scheduled_at,
    s.started_at,
    s.ended_at,
    s.status,
    s.mentor_notes,
    s.goals,
    f.rating,
    f.feedback_text,
    CASE
      WHEN s.started_at IS NOT NULL AND s.ended_at IS NOT NULL
      THEN EXTRACT(EPOCH FROM (s.ended_at - s.started_at)) / 60
      ELSE NULL
    END::integer AS duration_minutes
  FROM public.mentorship_sessions s
  LEFT JOIN public.mentorship_session_feedback f ON f.session_id = s.id
  WHERE s.relationship_id = p_relationship_id
  ORDER BY s.scheduled_at DESC;
$$;
