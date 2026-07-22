-- Chunk 4 of broad SECURITY DEFINER audit:
-- Messaging, profile analytics, news, directory profile, and job application/insight RPCs.

BEGIN;

-- 1. Job applications for a job (v2): tenant-scope owner/admin check.
CREATE OR REPLACE FUNCTION public.get_applications_for_job_v2(
  p_job_id uuid,
  p_limit integer DEFAULT 50,
  p_offset integer DEFAULT 0
)
RETURNS TABLE(
  id uuid, applicant_id uuid, job_id uuid, status text, created_at timestamp with time zone,
  applicant_name text, applicant_email text, resume_url text, rejection_reason text,
  employer_internal_notes text, total_count bigint, placement_status text, placement_drive_id uuid
)
LANGUAGE sql
STABLE SECURITY DEFINER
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
      and j.tenant_id = public.current_tenant_id()
      and (
        rn.r in ('admin','super_admin','placement_officer')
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
      a.placement_status,
      a.placement_drive_id,
      coalesce(p.full_name, concat_ws(' ', p.first_name, p.last_name)) as applicant_name,
      p.email as applicant_email_raw
    from public.job_applications a
    join owner_ok ok on true
    join public.profiles p on p.id = a.applicant_id and p.tenant_id = public.current_tenant_id()
    where a.job_id = p_job_id
      and a.tenant_id = public.current_tenant_id()
  ),
  total as (
    select count(*) as cnt from base
  )
  select
    b.id,
    b.applicant_id,
    b.job_id,
    b.status,
    b.created_at,
    b.applicant_name,
    CASE WHEN b.status = 'rejected' THEN NULL ELSE b.applicant_email_raw END as applicant_email,
    CASE WHEN b.status = 'rejected' THEN NULL ELSE b.resume_url END as resume_url,
    b.rejection_reason,
    b.employer_internal_notes,
    t.cnt as total_count,
    b.placement_status,
    b.placement_drive_id
  from base b
  cross join total t
  order by b.created_at desc
  limit p_limit
  offset p_offset;
$function$;

-- Wrapper function remains unchanged in logic; it delegates to v2.
-- Re-create it to ensure it picks up the latest v2 signature.
CREATE OR REPLACE FUNCTION public.get_applications_for_job(
  p_job_id uuid,
  p_limit integer DEFAULT 50,
  p_offset integer DEFAULT 0
)
RETURNS TABLE(
  application_id uuid, applicant_id uuid, resume_url text, cover_letter text,
  status text, created_at timestamp with time zone
)
LANGUAGE sql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
  with allowed as (
    select id
    from public.get_applications_for_job_v2(p_job_id, p_limit, p_offset)
  )
  select
    a.id as application_id,
    a.applicant_id as applicant_id,
    a.resume_url,
    a.cover_letter,
    a.status,
    a.created_at
  from public.job_applications a
  join allowed x on x.id = a.id;
$function$;

-- 2. Applicants needing ranking for a job: ownership/admin guard + tenant scope.
CREATE OR REPLACE FUNCTION public.get_applicants_needing_ranking(p_job_id uuid)
RETURNS TABLE(
  application_id uuid, applicant_id uuid, full_name text, degree text,
  field_of_study text, skills text[], years_of_experience integer,
  work_experience text, graduation_year integer
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
BEGIN
  IF NOT public.app_is_admin()
     AND NOT public.fc_is_placement_officer()
     AND NOT EXISTS (
       SELECT 1 FROM public.jobs
       WHERE id = p_job_id
         AND tenant_id = public.current_tenant_id()
         AND (created_by = auth.uid() OR posted_by = auth.uid() OR user_id = auth.uid())
     ) THEN
    RAISE EXCEPTION 'Not authorized to rank applicants for this job' USING ERRCODE = '42501';
  END IF;

  RETURN QUERY
  SELECT 
    ja.id as application_id,
    p.id as applicant_id,
    p.full_name,
    p.degree,
    p.field_of_study,
    p.skills,
    COALESCE(p.years_of_experience, 0) as years_of_experience,
    p.work_experience,
    p.expected_graduation_year as graduation_year
  FROM job_applications ja
  JOIN profiles p ON p.id = ja.applicant_id AND p.tenant_id = public.current_tenant_id()
  LEFT JOIN applicant_rankings ar ON ar.application_id = ja.id
  WHERE ja.job_id = p_job_id
    AND ja.tenant_id = public.current_tenant_id()
    AND ar.id IS NULL;
END;
$function$;

-- 3. Application insights for a user: self-or-admin + tenant scope.
CREATE OR REPLACE FUNCTION public.get_application_insights(p_user_id uuid)
RETURNS TABLE(
  insight_id uuid, application_id uuid, job_title text, company_name text,
  gap_analysis text, next_steps text[], similar_roles text[], created_at timestamp with time zone
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
BEGIN
  IF p_user_id != auth.uid() AND NOT public.app_is_admin() THEN
    RAISE EXCEPTION 'Not authorized to view these insights' USING ERRCODE = '42501';
  END IF;

  RETURN QUERY
  SELECT 
    ai.id as insight_id,
    ai.application_id,
    j.title as job_title,
    j.company_name,
    ai.gap_analysis,
    ai.next_steps,
    ai.similar_roles,
    ai.created_at
  FROM application_insights ai
  JOIN job_applications ja ON ja.id = ai.application_id AND ja.tenant_id = public.current_tenant_id()
  JOIN jobs j ON j.id = ja.job_id AND j.tenant_id = public.current_tenant_id()
  WHERE ai.user_id = p_user_id
  ORDER BY ai.created_at DESC;
END;
$function$;

-- 4. Insight for a specific application: self-or-admin + tenant scope.
CREATE OR REPLACE FUNCTION public.get_insight_for_application(
  p_application_id uuid,
  p_user_id uuid
)
RETURNS TABLE(
  id uuid, gap_analysis text, next_steps text[], similar_roles text[],
  created_at timestamp with time zone
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
BEGIN
  IF p_user_id != auth.uid() AND NOT public.app_is_admin() THEN
    RAISE EXCEPTION 'Not authorized to view this insight' USING ERRCODE = '42501';
  END IF;

  RETURN QUERY
  SELECT 
    ai.id,
    ai.gap_analysis,
    ai.next_steps,
    ai.similar_roles,
    ai.created_at
  FROM application_insights ai
  WHERE ai.application_id = p_application_id
    AND ai.user_id = p_user_id
    AND EXISTS (
      SELECT 1 FROM public.job_applications ja
      JOIN public.jobs j ON j.id = ja.job_id
      WHERE ja.id = ai.application_id
        AND j.tenant_id = public.current_tenant_id()
    )
  LIMIT 1;
END;
$function$;

-- 5. Pending transition suggestions: self-or-admin + tenant scope.
CREATE OR REPLACE FUNCTION public.get_pending_transition_suggestions(p_user_id uuid)
RETURNS TABLE(
  suggestion_id uuid, alert_id uuid, alert_name text, current_keywords text[],
  suggested_keywords text[], current_experience_level text, suggested_experience_level text,
  current_min_salary numeric, current_max_salary numeric, suggested_min_salary numeric,
  suggested_max_salary numeric, reasoning text, created_at timestamp with time zone
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
BEGIN
  IF p_user_id != auth.uid() AND NOT public.app_is_admin() THEN
    RAISE EXCEPTION 'Not authorized to view these suggestions' USING ERRCODE = '42501';
  END IF;

  RETURN QUERY
  SELECT 
    ats.id as suggestion_id,
    ats.alert_id,
    ja.alert_name,
    ats.current_keywords,
    ats.suggested_keywords,
    ats.current_experience_level,
    ats.suggested_experience_level,
    ats.current_min_salary,
    ats.current_max_salary,
    ats.suggested_min_salary,
    ats.suggested_max_salary,
    ats.reasoning,
    ats.created_at
  FROM alert_transition_suggestions ats
  JOIN job_alerts ja ON ja.id = ats.alert_id
  WHERE ats.user_id = p_user_id
    AND ats.status = 'pending'
    AND ats.user_id IN (SELECT id FROM public.profiles WHERE tenant_id = public.current_tenant_id())
  ORDER BY ats.created_at DESC;
END;
$function$;

-- 6. User conversations (messaging): self-or-admin + tenant scope.
CREATE OR REPLACE FUNCTION public.get_user_conversations_v2(p_user_id uuid)
RETURNS TABLE(
  conversation_id uuid, last_message_at timestamp with time zone, created_at timestamp with time zone,
  participant_id uuid, participant_name text, participant_avatar text, is_online boolean,
  unread_count bigint
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
BEGIN
  IF p_user_id != auth.uid() AND NOT public.app_is_admin() THEN
    RAISE EXCEPTION 'Not authorized to view these conversations' USING ERRCODE = '42501';
  END IF;

  RETURN QUERY
  WITH user_conversations AS (
    SELECT cp.conversation_id
    FROM conversation_participants cp
    JOIN public.conversations c ON c.id = cp.conversation_id AND c.tenant_id = public.current_tenant_id()
    WHERE cp.user_id = p_user_id
  )
  SELECT
    c.id,
    c.last_message_at,
    c.created_at,
    other_participant.user_id,
    p.full_name,
    p.avatar_url,
    COALESCE(p.is_online, FALSE),
    (
      SELECT COUNT(*)
      FROM public.messages m
      WHERE m.conversation_id = c.id
        AND m.tenant_id = public.current_tenant_id()
        AND m.sender_id != p_user_id
        AND m.read_at IS NULL
    ) AS unread_count
  FROM conversations c
  JOIN user_conversations uc ON c.id = uc.conversation_id
  JOIN conversation_participants other_participant ON c.id = other_participant.conversation_id AND other_participant.user_id != p_user_id
  JOIN profiles p ON other_participant.user_id = p.id AND p.tenant_id = public.current_tenant_id()
  ORDER BY c.last_message_at DESC;
END;
$function$;

-- 7. Profile view stats: self-or-admin + tenant scope.
CREATE OR REPLACE FUNCTION public.get_profile_view_stats(p_profile_id uuid)
RETURNS TABLE(
  total_views bigint, unique_viewers bigint, views_this_week bigint,
  views_this_month bigint, top_sources jsonb
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $function$
BEGIN
  IF p_profile_id != auth.uid() AND NOT public.app_is_admin() THEN
    RAISE EXCEPTION 'Not authorized to view these stats' USING ERRCODE = '42501';
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM public.profiles WHERE id = p_profile_id AND tenant_id = public.current_tenant_id()
  ) THEN
    RAISE EXCEPTION 'Profile not found in current tenant' USING ERRCODE = '42501';
  END IF;

  RETURN QUERY
  WITH totals AS (
    SELECT
      COUNT(*)::bigint AS total_views,
      COUNT(DISTINCT viewer_id)::bigint AS unique_viewers,
      COUNT(*) FILTER (WHERE created_at >= now() - interval '7 days')::bigint AS views_this_week,
      COUNT(*) FILTER (WHERE created_at >= now() - interval '30 days')::bigint AS views_this_month
    FROM public.profile_views
    WHERE viewed_id = p_profile_id
      AND viewer_id IN (SELECT id FROM public.profiles WHERE tenant_id = public.current_tenant_id())
  ),
  sources AS (
    SELECT jsonb_object_agg(source, cnt) AS top_sources
    FROM (
      SELECT source, COUNT(*) AS cnt
      FROM public.profile_views
      WHERE viewed_id = p_profile_id
        AND viewer_id IN (SELECT id FROM public.profiles WHERE tenant_id = public.current_tenant_id())
      GROUP BY source
    ) sub
  )
  SELECT t.total_views, t.unique_viewers, t.views_this_week, t.views_this_month, COALESCE(s.top_sources, '{}'::jsonb)
  FROM totals t, sources s;
END;
$function$;

-- 8. Popular news: tenant scoped.
CREATE OR REPLACE FUNCTION public.get_popular_news(
  p_limit integer DEFAULT 10,
  p_days integer DEFAULT 30
)
RETURNS TABLE(id uuid, title text, slug text, view_count bigint, total_views bigint)
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path TO 'public'
AS $function$
  SELECT
    n.id,
    n.title,
    n.slug,
    n.view_count::bigint,
    COUNT(nv.id)::bigint AS total_views
  FROM public.news n
  LEFT JOIN public.news_views nv ON nv.news_id = n.id
    AND nv.viewed_at >= (now() - (p_days || ' days')::interval)
  WHERE n.status = 'published'
    AND n.tenant_id = public.current_tenant_id()
  GROUP BY n.id, n.title, n.slug, n.view_count
  ORDER BY total_views DESC, n.view_count DESC
  LIMIT p_limit;
$function$;

-- 9. News category stats: tenant scoped.
CREATE OR REPLACE FUNCTION public.get_news_category_stats()
RETURNS TABLE(category_name text, article_count bigint, total_views bigint)
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path TO 'public'
AS $function$
  SELECT
    COALESCE(nc.name, 'Uncategorized') AS category_name,
    COUNT(n.id)::bigint AS article_count,
    COALESCE(SUM(n.view_count), 0)::bigint AS total_views
  FROM public.news n
  LEFT JOIN public.news_categories nc ON nc.id = n.category_id
  WHERE n.status = 'published'
    AND n.tenant_id = public.current_tenant_id()
  GROUP BY nc.name
  ORDER BY article_count DESC;
$function$;

-- 10. Job success rate: tenant scoped.
CREATE OR REPLACE FUNCTION public.get_job_success_rate(p_days integer DEFAULT 90)
RETURNS TABLE(total_applications bigint, hired_count bigint, success_rate numeric)
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path TO 'public'
AS $function$
  SELECT
    COUNT(*)::bigint AS total_applications,
    COUNT(*) FILTER (WHERE status = 'hired')::bigint AS hired_count,
    CASE
      WHEN COUNT(*) = 0 THEN 0::numeric
      ELSE ROUND((COUNT(*) FILTER (WHERE status = 'hired')::numeric / COUNT(*)::numeric) * 100, 1)
    END AS success_rate
  FROM public.job_applications
  WHERE created_at >= now() - (p_days || ' days')::interval
    AND tenant_id = public.current_tenant_id();
$function$;

-- 11. Directory profile by id: tenant scoped.
CREATE OR REPLACE FUNCTION public.get_directory_profile(p_id uuid)
RETURNS TABLE(
  id uuid, first_name text, last_name text, graduation_year integer,
  degree_program text, department text, current_job_title text, company_name text,
  location text, avatar_url text, is_employer boolean
)
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
  SELECT public.require_feature_flag('directory_enabled');
  SELECT p.id, p.first_name, p.last_name, p.graduation_year, p.degree_program,
         p.department, p.current_job_title, p.company_name, p.location,
         p.avatar_url, (p.role = 'employer') AS is_employer
  FROM public.profiles p
  WHERE p.id = p_id
    AND p.tenant_id = public.current_tenant_id()
    AND coalesce(p.is_deleted, false) = false
    AND coalesce(p.show_in_directory, true) = true
    AND p.approval_status = 'approved'
    AND p.is_active = true;
$function$;

-- 12. Email template versions: admin-only.
CREATE OR REPLACE FUNCTION public.get_email_template_versions(
  p_template_id uuid,
  p_limit integer DEFAULT 20,
  p_offset integer DEFAULT 0
)
RETURNS TABLE(
  id uuid, template_id uuid, template_key text, subject text, html_body text,
  text_body text, version integer, change_reason text, changed_by uuid,
  changed_by_name text, created_at timestamp with time zone
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
BEGIN
  IF NOT public.app_is_admin() THEN
    RAISE EXCEPTION 'Admin access required' USING ERRCODE = '42501';
  END IF;

  RETURN QUERY
  SELECT 
    v.id,
    v.template_id,
    v.template_key,
    v.subject,
    v.html_body,
    v.text_body,
    v.version,
    v.change_reason,
    v.changed_by,
    p.first_name || ' ' || p.last_name as changed_by_name,
    v.created_at
  FROM public.email_template_versions v
  LEFT JOIN public.profiles p ON p.id = v.changed_by
  WHERE v.template_id = p_template_id
  ORDER BY v.version DESC
  LIMIT p_limit
  OFFSET p_offset;
END;
$function$;

COMMIT;
