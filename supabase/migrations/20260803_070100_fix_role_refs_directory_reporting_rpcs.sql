-- Fix PostgreSQL RPCs that reference the dropped `profiles.role` column.
-- The column was replaced by `profiles.primary_role` (type text).
-- Also replace deprecated role value 'super_admin' -> 'platform_admin'.
-- Only `.role` references where the alias maps to the `profiles` table are changed.
-- Enum array casts (`::app_role_enum[]`) are changed to `::text[]` because primary_role is text.

-- 1. get_all_profiles_count_by_role_admin
CREATE OR REPLACE FUNCTION public.get_all_profiles_count_by_role_admin()
 RETURNS jsonb
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
  -- Only admin/super_admin can call this
  SELECT CASE
    WHEN _is_admin(auth.uid()) THEN
      jsonb_build_object(
        'alumni', jsonb_build_object(
          'total',    COUNT(*) FILTER (WHERE p.primary_role = 'alumni'),
          'pending',  COUNT(*) FILTER (WHERE p.primary_role = 'alumni' AND p.approval_status = 'pending'),
          'approved', COUNT(*) FILTER (WHERE p.primary_role = 'alumni' AND p.approval_status = 'approved'),
          'rejected', COUNT(*) FILTER (WHERE p.primary_role = 'alumni' AND p.approval_status = 'rejected')
        ),
        'student', jsonb_build_object(
          'total',    COUNT(*) FILTER (WHERE p.primary_role = 'student'),
          'pending',  COUNT(*) FILTER (WHERE p.primary_role = 'student' AND p.approval_status = 'pending'),
          'approved', COUNT(*) FILTER (WHERE p.primary_role = 'student' AND p.approval_status = 'approved'),
          'rejected', COUNT(*) FILTER (WHERE p.primary_role = 'student' AND p.approval_status = 'rejected')
        ),
        'employer', jsonb_build_object(
          'total',    COUNT(*) FILTER (WHERE p.primary_role = 'employer'),
          'pending',  COUNT(*) FILTER (WHERE p.primary_role = 'employer' AND p.approval_status = 'pending'),
          'approved', COUNT(*) FILTER (WHERE p.primary_role = 'employer' AND p.approval_status = 'approved'),
          'rejected', COUNT(*) FILTER (WHERE p.primary_role = 'employer' AND p.approval_status = 'rejected')
        )
      )
    ELSE
      NULL  -- Non-admins get nothing
  END
  FROM profiles p
  WHERE COALESCE(p.is_deleted, false) = false
    AND COALESCE(p.is_active, true) = true;
$function$;

-- 2. get_alumni_engagement_scores
CREATE OR REPLACE FUNCTION public.get_alumni_engagement_scores(p_academic_year text DEFAULT NULL::text, p_limit integer DEFAULT 50)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_result jsonb;
BEGIN
  IF app_role_of(auth.uid()) NOT IN ('admin','super_admin','placement_officer') THEN
    RAISE EXCEPTION 'Placement staff access required' USING ERRCODE = '42501';
  END IF;
  WITH engagement AS (
    SELECT
      p.id, p.full_name, p.graduation_year, p.department,
      p.current_company, p.location, p.avatar_url, p.headline,
      -- Engagement signals (last 90 days)
      (SELECT count(*) FROM connections c
        WHERE (c.requester_id = p.id OR c.addressee_id = p.id)
          AND c.status = 'accepted'
          AND c.created_at > now() - interval '90 days') AS new_connections_90d,
      (SELECT count(*) FROM mentorship_relationships mr
        WHERE mr.mentor_id = p.id AND mr.status = 'active') AS active_mentees,
      (SELECT count(*) FROM jobs j
        WHERE j.shared_by_profile_id = p.id
          AND j.created_at > now() - interval '90 days') AS jobs_shared_90d,
      (SELECT count(*) FROM event_rsvps er
        WHERE er.user_id = p.id
          AND er.created_at > now() - interval '90 days') AS events_attended_90d,
      (SELECT count(*) FROM job_applications ja
        WHERE ja.applicant_id = p.id
          AND ja.created_at > now() - interval '90 days') AS applications_90d,
      -- Profile completeness (reuse the score function)
      calculate_profile_completeness_score(p.id)->>'score' AS profile_score,
      -- Last active
      (SELECT max(n.created_at) FROM notifications n
        WHERE n.user_id = p.id) AS last_notification_at
    FROM profiles p
    WHERE p.primary_role = 'alumni'
      AND p.approval_status = 'approved'
      AND COALESCE(p.is_deleted, false) = false
      AND (p_academic_year IS NULL OR p.graduation_year::text = p_academic_year)
  ),
  scored AS (
    SELECT e.*,
      (
        COALESCE(e.new_connections_90d, 0) * 5 +
        COALESCE(e.active_mentees, 0) * 10 +
        COALESCE(e.jobs_shared_90d, 0) * 15 +
        COALESCE(e.events_attended_90d, 0) * 5 +
        COALESCE(e.applications_90d, 0) * 3 +
        COALESCE((e.profile_score)::integer, 0) / 5
      ) AS engagement_score
    FROM engagement e
  )
  SELECT jsonb_build_object(
    'items', COALESCE(jsonb_agg(jsonb_build_object(
      'id', s.id, 'full_name', s.full_name, 'graduation_year', s.graduation_year,
      'department', s.department, 'current_company', s.current_company,
      'location', s.location, 'avatar_url', s.avatar_url, 'headline', s.headline,
      'engagement_score', s.engagement_score,
      'new_connections_90d', s.new_connections_90d,
      'active_mentees', s.active_mentees,
      'jobs_shared_90d', s.jobs_shared_90d,
      'events_attended_90d', s.events_attended_90d,
      'applications_90d', s.applications_90d,
      'profile_score', s.profile_score,
      'last_active', s.last_notification_at
    ) ORDER BY s.engagement_score DESC NULLS LAST), '[]'::jsonb),
    'summary', jsonb_build_object(
      'total_alumni', count(*),
      'avg_engagement', round(avg(s.engagement_score), 1),
      'highly_engaged', count(*) FILTER (WHERE s.engagement_score >= 50),
      'moderately_engaged', count(*) FILTER (WHERE s.engagement_score >= 20 AND s.engagement_score < 50),
      'low_engagement', count(*) FILTER (WHERE s.engagement_score < 20)
    )
  ) INTO v_result FROM scored s;

  RETURN COALESCE(v_result, jsonb_build_object('items', '[]'::jsonb, 'summary', jsonb_build_object()));
END;
$function$;

-- 3. get_batch_placement_report
CREATE OR REPLACE FUNCTION public.get_batch_placement_report(p_drive_id uuid)
 RETURNS TABLE(batch text, total_applications bigint, total_shortlisted bigint, total_offered bigint, total_hired bigint)
 LANGUAGE plpgsql
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
BEGIN
  IF NOT fc_is_placement_admin() THEN
    RAISE EXCEPTION 'Admin access required';
  END IF;

  RETURN QUERY
  SELECT
    COALESCE(p.batch, 'Unknown') AS batch,
    COUNT(DISTINCT ja.id) AS total_applications,
    COUNT(DISTINCT ja.id) FILTER (WHERE ja.placement_status = 'shortlisted') AS total_shortlisted,
    COUNT(DISTINCT ja.id) FILTER (WHERE ja.placement_status = 'offered') AS total_offered,
    COUNT(DISTINCT ja.id) FILTER (WHERE ja.placement_status = 'hired') AS total_hired
  FROM profiles p
  LEFT JOIN job_applications ja ON ja.applicant_id = p.id
    AND ja.placement_drive_id = p_drive_id
  WHERE p.primary_role = ANY (ARRAY['student'::text, 'alumni'::text]::text[])
    AND p.approval_status = 'approved'::profile_approval_status
    AND COALESCE(p.is_deleted, false) = false
  GROUP BY p.batch
  ORDER BY total_hired DESC, total_offered DESC, total_applications DESC;
END;
$function$;

-- 4. get_cohort_tracking
CREATE OR REPLACE FUNCTION public.get_cohort_tracking(p_graduation_year integer DEFAULT NULL::integer)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_result jsonb;
BEGIN
  IF app_role_of(auth.uid()) NOT IN ('admin','super_admin','placement_officer') THEN
    RAISE EXCEPTION 'Placement staff access required' USING ERRCODE = '42501';
  END IF;
  WITH cohorts AS (
    SELECT
      p.graduation_year,
      p.department,
      count(*) AS total_students,
      count(*) FILTER (WHERE p.primary_role = 'alumni') AS alumni_count,
      count(*) FILTER (WHERE p.current_company IS NOT NULL AND p.current_company != '') AS employed_count,
      count(*) FILTER (WHERE p.linkedin_url IS NOT NULL AND p.linkedin_url != '') AS linkedin_connected,
      count(*) FILTER (WHERE p.avatar_url IS NOT NULL AND p.avatar_url != '') AS has_avatar,
      count(*) FILTER (WHERE p.headline IS NOT NULL AND p.headline != '') AS has_headline,
      -- Mentorship
      count(*) FILTER (WHERE EXISTS (
        SELECT 1 FROM mentorship_relationships mr
        WHERE mr.mentor_id = p.id AND mr.status = 'active'
      )) AS active_mentors,
      count(*) FILTER (WHERE EXISTS (
        SELECT 1 FROM mentorship_relationships mr
        WHERE mr.mentee_id = p.id AND mr.status = 'active'
      )) AS active_mentees,
      -- Placement
      count(*) FILTER (WHERE EXISTS (
        SELECT 1 FROM job_applications ja
        WHERE ja.applicant_id = p.id AND ja.status = 'offered'
      )) AS placed_count
    FROM profiles p
    WHERE p.approval_status = 'approved'
      AND COALESCE(p.is_deleted, false) = false
      AND p.graduation_year IS NOT NULL
      AND (p_graduation_year IS NULL OR p.graduation_year = p_graduation_year)
    GROUP BY p.graduation_year, p.department
  )
  SELECT jsonb_build_object(
    'cohorts', COALESCE(jsonb_agg(jsonb_build_object(
      'graduation_year', c.graduation_year,
      'department', c.department,
      'total_students', c.total_students,
      'alumni_count', c.alumni_count,
      'employed_count', c.employed_count,
      'employment_rate_pct', CASE WHEN c.total_students > 0
        THEN round((c.employed_count::numeric / c.total_students) * 100, 1) ELSE 0 END,
      'linkedin_connected', c.linkedin_connected,
      'linkedin_rate_pct', CASE WHEN c.total_students > 0
        THEN round((c.linkedin_connected::numeric / c.total_students) * 100, 1) ELSE 0 END,
      'has_avatar', c.has_avatar,
      'has_headline', c.has_headline,
      'active_mentors', c.active_mentors,
      'active_mentees', c.active_mentees,
      'placed_count', c.placed_count,
      'placement_rate_pct', CASE WHEN c.total_students > 0
        THEN round((c.placed_count::numeric / c.total_students) * 100, 1) ELSE 0 END
    ) ORDER BY c.graduation_year DESC, c.total_students DESC), '[]'::jsonb)
  ) INTO v_result FROM cohorts c;

  RETURN COALESCE(v_result, jsonb_build_object('cohorts', '[]'::jsonb));
END;
$function$;

-- 5. get_department_placement_report
CREATE OR REPLACE FUNCTION public.get_department_placement_report(p_drive_id uuid)
 RETURNS TABLE(department text, total_applications bigint, total_shortlisted bigint, total_offered bigint, total_hired bigint)
 LANGUAGE plpgsql
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
BEGIN
  IF NOT fc_is_placement_admin() THEN
    RAISE EXCEPTION 'Admin access required';
  END IF;

  RETURN QUERY
  SELECT
    COALESCE(p.department, 'Unknown') AS department,
    COUNT(DISTINCT ja.id) AS total_applications,
    COUNT(DISTINCT ja.id) FILTER (WHERE ja.placement_status = 'shortlisted') AS total_shortlisted,
    COUNT(DISTINCT ja.id) FILTER (WHERE ja.placement_status = 'offered') AS total_offered,
    COUNT(DISTINCT ja.id) FILTER (WHERE ja.placement_status = 'hired') AS total_hired
  FROM profiles p
  LEFT JOIN job_applications ja ON ja.applicant_id = p.id
    AND ja.placement_drive_id = p_drive_id
  WHERE p.primary_role = ANY (ARRAY['student'::text, 'alumni'::text]::text[])
    AND p.approval_status = 'approved'::profile_approval_status
    AND COALESCE(p.is_deleted, false) = false
  GROUP BY p.department
  ORDER BY total_hired DESC, total_offered DESC, total_applications DESC;
END;
$function$;

-- 6. get_directory_profile
CREATE OR REPLACE FUNCTION public.get_directory_profile(p_id uuid)
 RETURNS TABLE(id uuid, first_name text, last_name text, graduation_year integer, degree_program text, department text, current_job_title text, company_name text, location text, avatar_url text, is_employer boolean)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
  SELECT require_feature_flag('directory_enabled');
  SELECT p.id, p.first_name, p.last_name, p.graduation_year, p.degree_program,
         p.department, p.current_job_title, p.company_name, p.location,
         p.avatar_url, (p.primary_role = 'employer') AS is_employer
  FROM profiles p
  WHERE p.id = p_id
    AND p.tenant_id = current_tenant_id()
    AND coalesce(p.is_deleted, false) = false
    AND coalesce(p.show_in_directory, true) = true
    AND p.approval_status = 'approved'
    AND p.is_active = true;
$function$;

-- 7. get_directory_role_counts
CREATE OR REPLACE FUNCTION public.get_directory_role_counts()
 RETURNS jsonb
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
  SELECT jsonb_build_object(
    'alumni',   COUNT(*) FILTER (
                   WHERE p.primary_role = 'alumni'
                     AND p.approval_status = 'approved'
                     AND COALESCE(p.is_deleted, false) = false
                     AND COALESCE(p.is_active, true) = true
                     AND COALESCE(p.show_in_directory, true) = true
                 ),
    'student',  COUNT(*) FILTER (
                   WHERE p.primary_role = 'student'
                     AND p.approval_status = 'approved'
                     AND COALESCE(p.is_deleted, false) = false
                     AND COALESCE(p.is_active, true) = true
                     AND COALESCE(p.show_in_directory, true) = true
                 ),
    'employer', COUNT(*) FILTER (
                   WHERE p.primary_role = 'employer'
                     AND p.approval_status = 'approved'
                     AND COALESCE(p.is_deleted, false) = false
                     AND COALESCE(p.is_active, true) = true
                     AND COALESCE(p.show_in_directory, true) = true
                 )
  )
  FROM profiles p;
$function$;

-- 8. get_eligible_students_for_drive
CREATE OR REPLACE FUNCTION public.get_eligible_students_for_drive(p_drive_id uuid, p_job_id uuid DEFAULT NULL::uuid)
 RETURNS TABLE(student_id uuid, first_name text, last_name text, email text, graduation_year integer, is_eligible boolean)
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
BEGIN
  IF auth.uid() IS NULL THEN
    RETURN;
  END IF;

  RETURN QUERY
  SELECT p.id, p.first_name, p.last_name, p.email,
         p.graduation_year,
         CASE WHEN p.graduation_year IS NOT NULL AND p.graduation_year >= EXTRACT(YEAR FROM now())::int - 5
              THEN true ELSE false END as is_eligible
  FROM profiles p
  JOIN tenant_memberships tm ON tm.user_id = p.id AND tm.is_active = true
  WHERE tm.tenant_id = (SELECT tenant_id FROM placement_drives WHERE id = p_drive_id)
    AND p.primary_role = 'student'
  ORDER BY p.last_name, p.first_name;
END;
$function$;

-- 9. get_expired_jobs_admin
CREATE OR REPLACE FUNCTION public.get_expired_jobs_admin(p_limit integer DEFAULT 50, p_offset integer DEFAULT 0, p_search text DEFAULT NULL::text)
 RETURNS TABLE(id uuid, title text, description text, company_id uuid, company_name text, company_logo_url text, location text, job_type text, experience_level text, department text, application_deadline timestamp with time zone, deadline timestamp with time zone, expires_at timestamp with time zone, status text, is_active boolean, is_approved boolean, posted_by uuid, created_by uuid, created_at timestamp with time zone)
 LANGUAGE sql
 SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
with me as (select auth.uid() as uid),
gate as (
  -- ✅ Gate: only admin/super_admin
  select exists (
    select 1 from profiles p
    where p.id = (select uid from me)
      and p.primary_role in ('admin','platform_admin')
  ) as ok
),
base as (
  select 
    j.id, j.title, j.description, j.company_id,
    coalesce(c.name, j.company_name) as company_name,
    c.logo_url as company_logo_url,
    j.location, j.job_type, j.experience_level, j.department,
    j.application_deadline, j.deadline, j.expires_at,
    j.status, j.is_active, j.is_approved,
    j.posted_by, j.created_by, j.created_at
  from jobs j
  left join companies c on c.id = j.company_id
  where (
    (j.application_deadline is not null and j.application_deadline < now()) or
    (j.deadline             is not null and j.deadline             < now()) or
    (j.expires_at           is not null and j.expires_at           < now())
  )
  and (
    p_search is null or p_search = '' or
    j.title ilike ('%'||p_search||'%') or
    coalesce(c.name, j.company_name, '') ilike ('%'||p_search||'%')
  )
)
select *
from base
where (select ok from gate)         -- ✅ final guard
order by coalesce(deadline, application_deadline, expires_at) desc nulls last
offset greatest(p_offset,0)
limit greatest(p_limit,1);
$function$;

-- 10. get_mentorship_progress
CREATE OR REPLACE FUNCTION public.get_mentorship_progress(p_relationship_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_user_id UUID := auth.uid();
  v_is_participant BOOLEAN;
  v_relationship RECORD;
BEGIN
  SELECT EXISTS (
    SELECT 1 FROM mentorship_relationships mr
    WHERE mr.id = p_relationship_id
      AND (mr.mentor_id = v_user_id OR mr.mentee_id = v_user_id)
  ) INTO v_is_participant;

  IF NOT v_is_participant THEN
    IF NOT EXISTS (SELECT 1 FROM profiles p WHERE p.id = v_user_id AND p.primary_role IN ('admin', 'platform_admin')) THEN
      RETURN jsonb_build_object('success', false, 'error', 'Not authorized to view this relationship');
    END IF;
  END IF;

  SELECT 
    id, goals, progress_percentage, mentor_feedback, mentee_feedback,
    status, start_date, end_date, completion_date,
    mentor_id, mentee_id
  INTO v_relationship
  FROM mentorship_relationships
  WHERE id = p_relationship_id;

  IF v_relationship IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Relationship not found');
  END IF;

  RETURN jsonb_build_object(
    'success', true,
    'progress', jsonb_build_object(
      'relationship_id', v_relationship.id,
      'goals', v_relationship.goals,
      'progress_percentage', v_relationship.progress_percentage,
      'total_goals', jsonb_array_length(COALESCE(v_relationship.goals, '[]'::jsonb)),
      'achieved_goals', (
        SELECT COUNT(*)::int 
        FROM jsonb_array_elements(COALESCE(v_relationship.goals, '[]'::jsonb)) AS goal 
        WHERE (goal->>'achieved')::boolean = true
      ),
      'mentor_feedback_submitted', (v_relationship.mentor_feedback IS NOT NULL),
      'mentee_feedback_submitted', (v_relationship.mentee_feedback IS NOT NULL),
      'status', v_relationship.status,
      'start_date', v_relationship.start_date,
      'end_date', v_relationship.end_date,
      'completion_date', v_relationship.completion_date,
      'can_submit_feedback', v_relationship.status = 'active',
      'is_mentor', (v_relationship.mentor_id = v_user_id),
      'is_mentee', (v_relationship.mentee_id = v_user_id)
    )
  );
END;
$function$;

-- 11. get_naac_alumni_outcome_report
CREATE OR REPLACE FUNCTION public.get_naac_alumni_outcome_report(p_academic_year text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_result jsonb;
BEGIN
  IF app_role_of(auth.uid()) NOT IN ('admin','super_admin','placement_officer') THEN
    RAISE EXCEPTION 'Placement staff access required' USING ERRCODE = '42501';
  END IF;
  WITH naac_data AS (
    SELECT
      p.graduation_year,
      count(*) AS total_alumni,
      count(*) FILTER (WHERE p.current_company IS NOT NULL AND p.current_company != '') AS employed,
      count(*) FILTER (WHERE p.linkedin_url IS NOT NULL AND p.linkedin_url != '') AS linkedin_connected,
      count(*) FILTER (WHERE p.avatar_url IS NOT NULL AND p.avatar_url != '') AS profile_with_photo,
      count(*) FILTER (WHERE p.headline IS NOT NULL AND p.headline != '') AS profile_with_headline,
      count(*) FILTER (WHERE p.skills IS NOT NULL AND jsonb_typeof(p.skills) = 'array' AND jsonb_array_length(p.skills) > 0) AS profile_with_skills,
      -- Mentorship engagement
      count(*) FILTER (WHERE EXISTS (
        SELECT 1 FROM mentorship_relationships mr
        WHERE mr.mentor_id = p.id
      )) AS alumni_as_mentors,
      count(*) FILTER (WHERE EXISTS (
        SELECT 1 FROM mentorship_relationships mr
        WHERE mr.mentee_id = p.id
      )) AS alumni_as_mentees,
      -- Event participation
      count(*) FILTER (WHERE EXISTS (
        SELECT 1 FROM event_rsvps er
        WHERE er.user_id = p.id
      )) AS event_participants,
      -- Job contributions
      count(*) FILTER (WHERE EXISTS (
        SELECT 1 FROM jobs j
        WHERE j.shared_by_profile_id = p.id
      )) AS job_contributors,
      -- Industry diversity
      count(DISTINCT p.industry) FILTER (WHERE p.industry IS NOT NULL) AS unique_industries,
      -- Geographic diversity
      count(DISTINCT p.location) FILTER (WHERE p.location IS NOT NULL) AS unique_locations
    FROM profiles p
    WHERE p.primary_role = 'alumni'
      AND p.approval_status = 'approved'
      AND COALESCE(p.is_deleted, false) = false
      AND p.graduation_year IS NOT NULL
      AND (p_academic_year IS NULL OR p.graduation_year::text = p_academic_year)
    GROUP BY p.graduation_year
  )
  SELECT jsonb_build_object(
    'report_year', COALESCE(p_academic_year, extract(year from now())::text),
    'cohorts', COALESCE(jsonb_agg(jsonb_build_object(
      'graduation_year', n.graduation_year,
      'total_alumni', n.total_alumni,
      'employed', n.employed,
      'employment_rate', CASE WHEN n.total_alumni > 0
        THEN round((n.employed::numeric / n.total_alumni) * 100, 2) ELSE 0 END,
      'linkedin_connected', n.linkedin_connected,
      'linkedin_rate', CASE WHEN n.total_alumni > 0
        THEN round((n.linkedin_connected::numeric / n.total_alumni) * 100, 2) ELSE 0 END,
      'profile_completeness', CASE WHEN n.total_alumni > 0
        THEN round(((n.profile_with_photo + n.profile_with_headline + n.profile_with_skills)::numeric / (n.total_alumni * 3)) * 100, 2) ELSE 0 END,
      'alumni_as_mentors', n.alumni_as_mentors,
      'alumni_as_mentees', n.alumni_as_mentees,
      'event_participants', n.event_participants,
      'job_contributors', n.job_contributors,
      'unique_industries', n.unique_industries,
      'unique_locations', n.unique_locations,
      'engagement_score', CASE WHEN n.total_alumni > 0
        THEN round(((n.employed + n.linkedin_connected + n.alumni_as_mentors * 2 + n.event_participants + n.job_contributors * 2)::numeric / n.total_alumni) * 10, 1) ELSE 0 END
    ) ORDER BY n.graduation_year DESC), '[]'::jsonb),
    'summary', jsonb_build_object(
      'total_alumni', sum(n.total_alumni),
      'total_employed', sum(n.employed),
      'total_linkedin', sum(n.linkedin_connected),
      'total_mentors', sum(n.alumni_as_mentors),
      'total_event_participants', sum(n.event_participants),
      'total_job_contributors', sum(n.job_contributors),
      'overall_employment_rate', CASE WHEN sum(n.total_alumni) > 0
        THEN round((sum(n.employed)::numeric / sum(n.total_alumni)) * 100, 2) ELSE 0 END,
      'overall_linkedin_rate', CASE WHEN sum(n.total_alumni) > 0
        THEN round((sum(n.linkedin_connected)::numeric / sum(n.total_alumni)) * 100, 2) ELSE 0 END
    )
  ) INTO v_result FROM naac_data n;

  RETURN COALESCE(v_result, jsonb_build_object('cohorts', '[]'::jsonb, 'summary', jsonb_build_object()));
END;
$function$;

-- 12. get_nirf_placement_report
CREATE OR REPLACE FUNCTION public.get_nirf_placement_report(p_academic_year text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_result jsonb;
BEGIN
  IF app_role_of(auth.uid()) NOT IN ('admin','super_admin','placement_officer') THEN
    RAISE EXCEPTION 'Placement staff access required' USING ERRCODE = '42501';
  END IF;
  WITH nirf_data AS (
    SELECT
      p.department,
      p.graduation_year,
      count(*) AS total_students_graduated,
      count(*) FILTER (
        WHERE EXISTS (
          SELECT 1 FROM job_applications ja
          WHERE ja.applicant_id = p.id
            AND ja.status = 'offered'
        )
      ) AS total_placed,
      count(*) FILTER (
        WHERE p.current_company IS NOT NULL AND p.current_company != ''
      ) AS total_employed,
      count(*) FILTER (
        WHERE EXISTS (
          SELECT 1 FROM job_applications ja
          WHERE ja.applicant_id = p.id
            AND ja.status = 'offered'
        )
      ) AS total_offered,
      -- Median salary (approximate using avg as proxy)
      COALESCE(
        (SELECT avg(COALESCE(j.salary_max, j.salary_min, 0)::numeric)
         FROM job_applications ja
         JOIN jobs j ON j.id = ja.job_id
         JOIN profiles p2 ON p2.id = ja.applicant_id
         WHERE ja.status = 'offered'
           AND p2.department = p.department
           AND p2.graduation_year = p.graduation_year
           AND p2.primary_role IN ('alumni', 'student')
           AND p2.approval_status = 'approved'
           AND COALESCE(p2.is_deleted, false) = false
           AND (p_academic_year IS NULL OR p2.graduation_year::text = p_academic_year)),
        0
      ) AS avg_salary_offered,
      -- Higher studies
      count(*) FILTER (
        WHERE p.headline ILIKE '%master%' OR p.headline ILIKE '%phd%'
              OR p.headline ILIKE '%higher studies%' OR p.headline ILIKE '%research%'
      ) AS higher_studies_count
    FROM profiles p
    WHERE p.primary_role IN ('alumni', 'student')
      AND p.approval_status = 'approved'
      AND COALESCE(p.is_deleted, false) = false
      AND p.graduation_year IS NOT NULL
      AND (p_academic_year IS NULL OR p.graduation_year::text = p_academic_year)
    GROUP BY p.department, p.graduation_year
  )
  SELECT jsonb_build_object(
    'report_year', COALESCE(p_academic_year, extract(year from now())::text),
    'departments', COALESCE(jsonb_agg(jsonb_build_object(
      'department', n.department,
      'graduation_year', n.graduation_year,
      'total_graduated', n.total_students_graduated,
      'total_placed', n.total_placed,
      'total_offered', n.total_offered,
      'total_employed', n.total_employed,
      'placement_percentage', CASE WHEN n.total_students_graduated > 0
        THEN round((n.total_placed::numeric / n.total_students_graduated) * 100, 2) ELSE 0 END,
      'employment_percentage', CASE WHEN n.total_students_graduated > 0
        THEN round((n.total_employed::numeric / n.total_students_graduated) * 100, 2) ELSE 0 END,
      'higher_studies_count', n.higher_studies_count,
      'higher_studies_percentage', CASE WHEN n.total_students_graduated > 0
        THEN round((n.higher_studies_count::numeric / n.total_students_graduated) * 100, 2) ELSE 0 END,
      'avg_salary_offered', round(n.avg_salary_offered, 2)
    ) ORDER BY n.graduation_year DESC, n.department), '[]'::jsonb),
    'summary', jsonb_build_object(
      'total_graduated', sum(n.total_students_graduated),
      'total_placed', sum(n.total_placed),
      'total_offered', sum(n.total_offered),
      'total_employed', sum(n.total_employed),
      'total_higher_studies', sum(n.higher_studies_count),
      'overall_placement_pct', CASE WHEN sum(n.total_students_graduated) > 0
        THEN round((sum(n.total_placed)::numeric / sum(n.total_students_graduated)) * 100, 2) ELSE 0 END,
      'overall_employment_pct', CASE WHEN sum(n.total_students_graduated) > 0
        THEN round((sum(n.total_employed)::numeric / sum(n.total_students_graduated)) * 100, 2) ELSE 0 END
    )
  ) INTO v_result FROM nirf_data n;

  RETURN COALESCE(v_result, jsonb_build_object('departments', '[]'::jsonb, 'summary', jsonb_build_object()));
END;
$function$;

-- 13. get_outcome_leadership_summary
CREATE OR REPLACE FUNCTION public.get_outcome_leadership_summary()
 RETURNS json
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_total_alumni bigint;
  v_verified_alumni bigint;
  v_active_mentorships bigint;
  v_jobs_posted bigint;
  v_events_published bigint;
  v_verified_donation_total numeric;
  v_donor_count bigint;
  v_mentor_sessions_completed bigint;
  v_result json;
BEGIN
  -- Admin body-check (mirrors get_placement_drive_summary pattern)
  IF NOT EXISTS (
    SELECT 1 FROM profiles p
    WHERE p.id = auth.uid()
      AND p.primary_role = ANY (ARRAY['admin'::text, 'platform_admin'::text]::text[])
      AND p.approval_status = 'approved'::profile_approval_status
      AND COALESCE(p.is_deleted, false) = false
  ) THEN
    RAISE EXCEPTION 'Admin access required';
  END IF;

  -- 1. total_alumni: approved, non-deleted alumni
  SELECT COUNT(*) INTO v_total_alumni
  FROM profiles
  WHERE primary_role = 'alumni'
    AND approval_status = 'approved'
    AND COALESCE(is_deleted, false) = false;

  -- 2. verified_alumni: for MVP, verified = approved (same as total_alumni)
  v_verified_alumni := v_total_alumni;

  -- 3. active_mentorships: relationships with status='active'
  SELECT COUNT(*) INTO v_active_mentorships
  FROM mentorship_relationships
  WHERE status = 'active';

  -- 4. jobs_posted: active + approved jobs
  SELECT COUNT(*) INTO v_jobs_posted
  FROM jobs
  WHERE status = 'active'
    AND approval_status = 'approved';

  -- 5. events_published: published + approved events
  SELECT COUNT(*) INTO v_events_published
  FROM events
  WHERE status = 'published'
    AND approval_status = 'approved';

  -- 6. verified_donation_total: SUM(amount) where status IN (admin_verified, confirmed)
  SELECT COALESCE(SUM(amount), 0) INTO v_verified_donation_total
  FROM alumni_giving_contributions
  WHERE status IN ('admin_verified', 'confirmed');

  -- 7. donor_count: DISTINCT contributors with verified/confirmed contributions
  SELECT COUNT(DISTINCT contributor_id) INTO v_donor_count
  FROM alumni_giving_contributions
  WHERE status IN ('admin_verified', 'confirmed');

  -- 8. mentor_sessions_completed: sessions with status='completed'
  SELECT COUNT(*) INTO v_mentor_sessions_completed
  FROM mentorship_sessions
  WHERE status = 'completed';

  v_result := json_build_object(
    'total_alumni', v_total_alumni,
    'verified_alumni', v_verified_alumni,
    'active_mentorships', v_active_mentorships,
    'jobs_posted', v_jobs_posted,
    'events_published', v_events_published,
    'verified_donation_total', v_verified_donation_total,
    'donor_count', v_donor_count,
    'mentor_sessions_completed', v_mentor_sessions_completed,
    'fetched_at', now()
  );

  RETURN v_result;
END;
$function$;

-- 14. get_placement_outcome_summary
CREATE OR REPLACE FUNCTION public.get_placement_outcome_summary(p_academic_year text DEFAULT NULL::text, p_department text DEFAULT NULL::text, p_batch text DEFAULT NULL::text)
 RETURNS TABLE(total_students integer, placed_students integer, unplaced_students integer, placement_rate numeric, total_offers integer, accepted_offers integer, pending_offers integer, total_companies_visited integer, average_package numeric, highest_package numeric, department_breakdown jsonb, batch_breakdown jsonb)
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
BEGIN
  IF NOT fc_is_placement_staff() THEN
    RAISE EXCEPTION 'Admin access required' USING ERRCODE = '42501';
  END IF;

  RETURN QUERY
  WITH ss AS (
    SELECT
      COUNT(*)::integer AS total_students,
      COUNT(DISTINCT ol.applicant_id)::integer AS placed_students
    FROM profiles p
    LEFT JOIN offer_letters ol ON p.id = ol.applicant_id
    WHERE p.primary_role IN ('student', 'alumni')
      AND COALESCE(p.is_deleted, false) = false
      AND p.tenant_id = current_tenant_id()
      AND (p_department IS NULL OR p.department ILIKE '%' || p_department || '%')
      AND (p_batch IS NULL OR p.batch ILIKE '%' || p_batch || '%')
      AND (ol.id IS NULL OR ol.applicant_id IN (
        SELECT id FROM profiles WHERE tenant_id = current_tenant_id()
      ))
  )
  SELECT ss.total_students, ss.placed_students,
    GREATEST(ss.total_students - ss.placed_students, 0),
    CASE WHEN ss.total_students > 0 THEN ROUND(ss.placed_students::numeric / ss.total_students * 100, 2) ELSE 0 END,
    (SELECT COUNT(*)::integer FROM offer_letters ol
     WHERE ol.applicant_id IN (SELECT id FROM profiles WHERE tenant_id = current_tenant_id())),
    (SELECT COUNT(*)::integer FROM offer_letters ol
     WHERE ol.applicant_id IN (SELECT id FROM profiles WHERE tenant_id = current_tenant_id())
       AND ol.status = 'accepted'),
    (SELECT COUNT(*)::integer FROM offer_letters ol
     WHERE ol.applicant_id IN (SELECT id FROM profiles WHERE tenant_id = current_tenant_id())
       AND ol.status NOT IN ('accepted', 'rejected', 'declined')),
    (SELECT COUNT(DISTINCT company_id)::integer FROM placement_drives
     WHERE company_id IS NOT NULL AND tenant_id = current_tenant_id()),
    COALESCE((SELECT AVG(ctc)::numeric FROM offer_letters ol
              WHERE ol.ctc IS NOT NULL
                AND ol.applicant_id IN (SELECT id FROM profiles WHERE tenant_id = current_tenant_id())), 0),
    COALESCE((SELECT MAX(ctc)::numeric FROM offer_letters ol
              WHERE ol.ctc IS NOT NULL
                AND ol.applicant_id IN (SELECT id FROM profiles WHERE tenant_id = current_tenant_id())), 0),
    '{}'::jsonb, '{}'::jsonb
  FROM ss;
END;
$function$;

-- 15. get_unplaced_students
CREATE OR REPLACE FUNCTION public.get_unplaced_students(p_drive_id uuid)
 RETURNS TABLE(profile_id uuid, full_name text, email text, department text, batch text, cgpa numeric)
 LANGUAGE plpgsql
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
BEGIN
  IF NOT fc_is_placement_admin() THEN
    RAISE EXCEPTION 'Admin access required';
  END IF;

  RETURN QUERY
  SELECT
    p.id AS profile_id,
    COALESCE(p.full_name, p.first_name || ' ' || p.last_name, p.email) AS full_name,
    p.email,
    p.department,
    p.batch,
    spp.cgpa
  FROM profiles p
  LEFT JOIN student_placement_profiles spp ON spp.profile_id = p.id
  LEFT JOIN job_applications ja ON ja.applicant_id = p.id
    AND ja.placement_drive_id = p_drive_id
  WHERE p.primary_role = ANY (ARRAY['student'::text]::text[])
    AND p.approval_status = 'approved'::profile_approval_status
    AND COALESCE(p.is_deleted, false) = false
    AND ja.id IS NULL
  ORDER BY p.department, p.batch, p.full_name;
END;
$function$;

-- 16. search_jobs_with_education
CREATE OR REPLACE FUNCTION public.search_jobs_with_education(p_search_query text DEFAULT NULL::text, p_sort_by text DEFAULT 'created_at'::text, p_sort_order text DEFAULT 'desc'::text, p_limit integer DEFAULT 12, p_offset integer DEFAULT 0, p_job_type text DEFAULT NULL::text, p_experience_level text DEFAULT NULL::text, p_salary_min bigint DEFAULT NULL::bigint, p_salary_max bigint DEFAULT NULL::bigint, p_posted_since_days integer DEFAULT NULL::integer, p_match_my_education boolean DEFAULT true, p_source_filter text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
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
  select p.degree_code, p.department, p.primary_role
  into v_degree_code, v_department, v_role
  from profiles p
  where p.id = v_profile_id;

  -- Prefer a primary degree row if the profile degree_code is empty
  if v_degree_code is null or trim(v_degree_code) = '' then
    select pd.degree_code, pd.program_name
    into v_degree_code, v_program_name
    from profile_degrees pd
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
    from jobs j
    left join placement_drives pd on pd.id = j.placement_drive_id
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
$function$;

-- 17. submit_mentorship_feedback
CREATE OR REPLACE FUNCTION public.submit_mentorship_feedback(p_relationship_id uuid, p_feedback text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_user_id uuid := auth.uid();
  v_is_mentor boolean;
  v_is_mentee boolean;
  v_relationship record;
  v_other_feedback_exists boolean;
  v_all_goals_achieved boolean;
  v_auto_completed boolean := false;
  v_action text;
BEGIN
  -- FC-P0-1B: feature-flag + tier gate
  PERFORM require_feature_flag('mentorship_enabled');
  IF NOT require_plan_tier(auth.uid(), ARRAY['plus', 'enterprise', 'employer_pro']) THEN
    RETURN jsonb_build_object('success', false, 'error', 'Mentorship tier not available for your plan');
  END IF;

  SELECT mentor_id, mentee_id, mentor_feedback, mentee_feedback, goals, status
  INTO v_relationship
  FROM mentorship_relationships
  WHERE id = p_relationship_id
    AND tenant_id = current_tenant_id();

  IF v_relationship IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Relationship not found');
  END IF;

  v_is_mentor := (v_relationship.mentor_id = v_user_id);
  v_is_mentee := (v_relationship.mentee_id = v_user_id);

  IF NOT v_is_mentor AND NOT v_is_mentee THEN
    IF NOT EXISTS (SELECT 1 FROM profiles p WHERE p.id = v_user_id AND p.primary_role IN ('admin', 'platform_admin') AND p.tenant_id = current_tenant_id()) THEN
      RETURN jsonb_build_object('success', false, 'error', 'Only mentor, mentee, or admin can submit feedback');
    END IF;
  END IF;

  IF v_is_mentor OR EXISTS (SELECT 1 FROM profiles p WHERE p.id = v_user_id AND p.primary_role IN ('admin', 'platform_admin') AND p.tenant_id = current_tenant_id()) THEN
    UPDATE mentorship_relationships SET mentor_feedback = p_feedback, updated_at = now() WHERE id = p_relationship_id AND tenant_id = current_tenant_id();
    v_other_feedback_exists := (v_relationship.mentee_feedback IS NOT NULL);
    v_action := 'mentor_feedback_submitted';
  ELSE
    UPDATE mentorship_relationships SET mentee_feedback = p_feedback, updated_at = now() WHERE id = p_relationship_id AND tenant_id = current_tenant_id();
    v_other_feedback_exists := (v_relationship.mentor_feedback IS NOT NULL);
    v_action := 'mentee_feedback_submitted';
  END IF;

  v_all_goals_achieved := NOT EXISTS (
    SELECT 1 FROM jsonb_array_elements(COALESCE(v_relationship.goals, '[]'::jsonb)) AS goal WHERE (goal->>'achieved')::boolean = false
  );

  IF v_other_feedback_exists AND v_all_goals_achieved AND v_relationship.status = 'active' THEN
    UPDATE mentorship_relationships SET status = 'completed', end_date = now(), completion_date = now(), updated_at = now() WHERE id = p_relationship_id AND tenant_id = current_tenant_id();
    v_auto_completed := true;
    INSERT INTO activity_logs (profile_id, action, entity_type, entity_id, details, created_at)
    VALUES (v_user_id, 'mentorship_auto_completed', 'mentorship_relationship', p_relationship_id::text, jsonb_build_object('reason', 'both_feedback_and_all_goals_achieved'), now());
  END IF;

  INSERT INTO activity_logs (profile_id, action, entity_type, entity_id, details, created_at)
  VALUES (v_user_id, v_action, 'mentorship_relationship', p_relationship_id::text, jsonb_build_object('feedback_length', length(p_feedback)), now());

  RETURN jsonb_build_object('success', true, 'message', 'Feedback submitted successfully', 'auto_completed', v_auto_completed);
END;
$function$;

-- 18. toggle_goal_achieved
CREATE OR REPLACE FUNCTION public.toggle_goal_achieved(p_relationship_id uuid, p_goal_id text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_user_id UUID := auth.uid();
  v_is_mentor BOOLEAN;
  v_is_mentee BOOLEAN;
  v_goals JSONB;
  v_new_goals JSONB;
  v_goal_index INTEGER;
  v_current_achieved BOOLEAN;
  v_progress INTEGER;
  v_total INTEGER;
  v_achieved INTEGER;
BEGIN
  -- FC-P0-1B: feature-flag + tier gate
  PERFORM require_feature_flag('mentorship_enabled');
  IF NOT require_plan_tier(auth.uid(), ARRAY['plus', 'enterprise', 'employer_pro']) THEN
    RETURN jsonb_build_object('success', false, 'error', 'Mentorship tier not available for your plan');
  END IF;

  SELECT
    (mentor_id = v_user_id),
    (mentee_id = v_user_id)
  INTO v_is_mentor, v_is_mentee
  FROM mentorship_relationships
  WHERE id = p_relationship_id
    AND tenant_id = current_tenant_id();

  IF NOT v_is_mentor AND NOT v_is_mentee THEN
    IF NOT EXISTS (SELECT 1 FROM profiles p WHERE p.id = v_user_id AND p.primary_role IN ('admin', 'platform_admin') AND p.tenant_id = current_tenant_id()) THEN
      RETURN jsonb_build_object('success', false, 'error', 'Only mentor, mentee, or admin can update goals');
    END IF;
  END IF;

  SELECT goals INTO v_goals
  FROM mentorship_relationships
  WHERE id = p_relationship_id
    AND tenant_id = current_tenant_id();

  IF v_goals IS NULL OR jsonb_array_length(v_goals) = 0 THEN
    RETURN jsonb_build_object('success', false, 'error', 'No goals found for this relationship');
  END IF;

  SELECT (ordinality - 1) INTO v_goal_index
  FROM jsonb_array_elements(v_goals) WITH ORDINALITY AS elem
  WHERE elem->>'id' = p_goal_id
  LIMIT 1;

  IF v_goal_index IS NULL THEN
    BEGIN
      v_goal_index := p_goal_id::int;
    EXCEPTION WHEN OTHERS THEN
      RETURN jsonb_build_object('success', false, 'error', 'Goal not found');
    END;
  END IF;

  v_current_achieved := (v_goals->v_goal_index->>'achieved')::boolean;

  v_new_goals := jsonb_set(
    v_goals,
    ARRAY[v_goal_index::text, 'achieved'],
    to_jsonb(NOT v_current_achieved)
  );

  v_total := jsonb_array_length(v_new_goals);
  v_achieved := (
    SELECT COUNT(*)::int
    FROM jsonb_array_elements(v_new_goals) AS goal
    WHERE (goal->>'achieved')::boolean = true
  );
  v_progress := LEAST(100, (v_achieved * 100 / v_total));

  UPDATE mentorship_relationships
  SET goals = v_new_goals,
      progress_percentage = v_progress,
      updated_at = NOW()
  WHERE id = p_relationship_id
    AND tenant_id = current_tenant_id();

  INSERT INTO activity_logs (user_id, action, details)
  VALUES (v_user_id, 'mentorship_goal_toggled', jsonb_build_object(
    'relationship_id', p_relationship_id,
    'goal_id', p_goal_id,
    'new_achieved', NOT v_current_achieved,
    'progress', v_progress
  ));

  RETURN jsonb_build_object(
    'success', true,
    'achieved', NOT v_current_achieved,
    'progress_percentage', v_progress,
    'total_goals', v_total,
    'achieved_goals', v_achieved
  );
END;
$function$;

-- 19. apply_to_placement_drive_secure
CREATE OR REPLACE FUNCTION public.apply_to_placement_drive_secure(p_drive_id uuid, p_job_id uuid, p_applicant_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_drive RECORD;
  v_job RECORD;
  v_existing_id uuid;
  v_application_id uuid;
  v_user_id uuid := auth.uid();
BEGIN
  PERFORM require_feature_flag('placements_enabled');

  IF v_user_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not authenticated');
  END IF;

  IF p_drive_id IS NULL OR p_job_id IS NULL OR p_applicant_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Drive ID, Job ID, and Applicant ID are required');
  END IF;

  IF v_user_id != p_applicant_id THEN
    RETURN jsonb_build_object('success', false, 'error', 'You can only apply as yourself');
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM profiles WHERE id = p_applicant_id AND tenant_id = current_tenant_id()
  ) THEN
    RETURN jsonb_build_object('success', false, 'error', 'Profile not in current tenant');
  END IF;

  SELECT id, status, open_at, close_at, is_deleted
  INTO v_drive
  FROM placement_drives
  WHERE id = p_drive_id
    AND tenant_id = current_tenant_id();

  IF v_drive.id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Placement drive not found');
  END IF;

  IF COALESCE(v_drive.is_deleted, false) THEN
    RETURN jsonb_build_object('success', false, 'error', 'Placement drive has been removed');
  END IF;

  IF v_drive.status != 'open' THEN
    RETURN jsonb_build_object('success', false, 'error', 'This placement drive is not accepting applications (status: ' || v_drive.status || ')');
  END IF;

  IF v_drive.close_at IS NOT NULL AND now() > v_drive.close_at THEN
    RETURN jsonb_build_object('success', false, 'error', 'The application deadline for this drive has passed');
  END IF;

  IF v_drive.open_at IS NOT NULL AND now() < v_drive.open_at THEN
    RETURN jsonb_build_object('success', false, 'error', 'This drive is not yet open for applications');
  END IF;

  SELECT id, placement_drive_id, placement_visibility, is_active
  INTO v_job
  FROM jobs
  WHERE id = p_job_id
    AND tenant_id = current_tenant_id();

  IF v_job.id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Job not found');
  END IF;

  IF v_job.placement_drive_id IS NULL OR v_job.placement_drive_id != p_drive_id THEN
    RETURN jsonb_build_object('success', false, 'error', 'This job is not linked to the specified placement drive');
  END IF;

  IF COALESCE(v_job.is_active, true) = false THEN
    RETURN jsonb_build_object('success', false, 'error', 'This job is no longer active');
  END IF;

  SELECT id INTO v_existing_id
  FROM job_applications
  WHERE job_id = p_job_id
    AND applicant_id = p_applicant_id
    AND placement_drive_id = p_drive_id
    AND placement_status NOT IN ('withdrawn')
    AND tenant_id = current_tenant_id();

  IF v_existing_id IS NOT NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'You have already applied to this job', 'existing_application_id', v_existing_id);
  END IF;

  INSERT INTO job_applications (
    applicant_id, placement_drive_id, job_id,
    placement_status, status, created_at, updated_at, tenant_id
  ) VALUES (
    p_applicant_id, p_drive_id, p_job_id,
    'applied', 'submitted', now(), now(), current_tenant_id()
  ) RETURNING id INTO v_application_id;

  INSERT INTO activity_events (
    action_code, action_label, actor_id, actor_role,
    category, entity_type, entity_id, new_values, metadata, tenant_id
  )
  SELECT
    'placement_application_submitted',
    'Student applied to placement drive',
    v_user_id,
    p.primary_role::text,
    'placement',
    'job_application',
    v_application_id,
    jsonb_build_object('placement_status', 'applied', 'drive_id', p_drive_id, 'job_id', p_job_id),
    jsonb_build_object('application_id', v_application_id),
    current_tenant_id()
  FROM profiles p
  WHERE p.id = v_user_id;

  RETURN jsonb_build_object('success', true, 'application_id', v_application_id);
END $function$;

-- 20. create_placement_offer
CREATE OR REPLACE FUNCTION public.create_placement_offer(p_application_id uuid, p_file_path text DEFAULT NULL::text, p_file_name text DEFAULT NULL::text, p_notes text DEFAULT NULL::text, p_ctc numeric DEFAULT NULL::numeric, p_role text DEFAULT NULL::text, p_location text DEFAULT NULL::text, p_joining_date date DEFAULT NULL::date, p_expires_at timestamp with time zone DEFAULT NULL::timestamp with time zone)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_user_id UUID := auth.uid();
  v_is_admin BOOLEAN;
  v_job_id UUID;
  v_applicant_id UUID;
  v_drive_id UUID;
  v_employer_id UUID;
  v_offer_id UUID;
  v_existing_offer_id UUID;
  v_tenant uuid := current_tenant_id();
BEGIN
  PERFORM require_feature_flag('placements_enabled');

  IF v_user_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not authenticated');
  END IF;

  v_is_admin := fc_is_placement_admin(v_user_id);

  IF NOT v_is_admin THEN
    RETURN jsonb_build_object('success', false, 'error', 'Admin access required');
  END IF;

  SELECT ja.job_id, ja.applicant_id, ja.placement_drive_id
  INTO v_job_id, v_applicant_id, v_drive_id
  FROM job_applications ja
  WHERE ja.id = p_application_id AND ja.tenant_id = v_tenant
  FOR UPDATE;

  IF v_job_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Application not found');
  END IF;

  IF v_drive_id IS NULL THEN
    SELECT j.placement_drive_id INTO v_drive_id
    FROM jobs j WHERE j.id = v_job_id AND j.tenant_id = v_tenant;
  END IF;

  IF v_drive_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Application is not linked to a placement drive');
  END IF;

  SELECT id INTO v_existing_offer_id
  FROM offer_letters
  WHERE application_id = p_application_id
    AND offer_source = 'placement_admin'
    AND status IN ('sent', 'viewed', 'accepted')
    AND tenant_id = v_tenant;

  IF v_existing_offer_id IS NOT NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'An active placement offer already exists for this application', 'existing_offer_id', v_existing_offer_id);
  END IF;

  SELECT COALESCE(j.posted_by, j.created_by) INTO v_employer_id
  FROM jobs j WHERE j.id = v_job_id AND j.tenant_id = v_tenant;

  BEGIN
    INSERT INTO offer_letters (
      job_id, application_id, employer_id, applicant_id,
      file_path, file_name, notes, status, sent_at, expires_at,
      offer_source, ctc, role, location, joining_date, tenant_id
    ) VALUES (
      v_job_id, p_application_id, v_employer_id, v_applicant_id,
      COALESCE(p_file_path, ''), COALESCE(p_file_name, 'Placement Offer'),
      p_notes, 'sent', now(), p_expires_at,
      'placement_admin', p_ctc, p_role, p_location, p_joining_date, v_tenant
    ) RETURNING id INTO v_offer_id;

    UPDATE job_applications
    SET placement_status = 'offered', offered_at = now(), updated_at = now()
    WHERE id = p_application_id AND tenant_id = v_tenant;

    INSERT INTO activity_events (
      action_code, action_label, actor_id, actor_role,
      category, entity_type, entity_id, new_values, metadata, tenant_id
    )
    SELECT
      'placement_offer_created',
      'Created placement offer',
      v_user_id,
      p.primary_role::text,
      'placement',
      'job_application',
      p_application_id,
      jsonb_build_object('offer_id', v_offer_id, 'status', 'sent'),
      jsonb_build_object('application_id', p_application_id, 'job_id', v_job_id, 'drive_id', v_drive_id, 'ctc', p_ctc, 'role', p_role),
      v_tenant
    FROM profiles p WHERE p.id = v_user_id AND p.tenant_id = v_tenant;

  EXCEPTION WHEN OTHERS THEN
    RAISE;
  END;

  RETURN jsonb_build_object('success', true, 'offer_id', v_offer_id);
END $function$;

-- 21. manual_eligibility_override
CREATE OR REPLACE FUNCTION public.manual_eligibility_override(p_application_id uuid, p_eligible boolean, p_reason text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
    v_is_admin boolean;
    v_drive_id uuid;
    v_job_id uuid;
    v_existing_id uuid;
    v_now timestamp with time zone := now();
    v_override_blocked boolean := false;
BEGIN
    v_is_admin := fc_is_placement_admin();

    IF NOT v_is_admin THEN
        RAISE EXCEPTION 'Admin access required';
    END IF;

    IF p_application_id IS NULL OR p_eligible IS NULL OR p_reason IS NULL THEN
        RAISE EXCEPTION 'Application ID, eligibility, and reason are required';
    END IF;

    IF length(btrim(p_reason)) < 10 THEN
        RAISE EXCEPTION 'Override reason must be at least 10 characters';
    END IF;

    SELECT ja.placement_drive_id, ja.job_id
    INTO v_drive_id, v_job_id
    FROM job_applications ja
    WHERE ja.id = p_application_id
      AND ja.tenant_id = current_tenant_id();

    IF v_drive_id IS NULL THEN
        RAISE EXCEPTION 'Application is not linked to a placement drive';
    END IF;

    -- P2-1: Check if any active rule for this drive disallows manual overrides
    SELECT EXISTS (
        SELECT 1 FROM placement_eligibility_rules r
        WHERE r.is_active = true
          AND r.placement_drive_id = v_drive_id
          AND COALESCE(r.manual_override_allowed, false) = false
          AND (r.job_id IS NULL OR r.job_id = v_job_id)
    ) INTO v_override_blocked;

    IF v_override_blocked THEN
        RAISE EXCEPTION 'Manual override not allowed for this drive \u2014 one or more active rules disallow overrides';
    END IF;

    -- Check if an override already exists for this application
    SELECT id INTO v_existing_id
    FROM placement_eligibility_overrides
    WHERE application_id = p_application_id
    LIMIT 1;

    IF v_existing_id IS NOT NULL THEN
        UPDATE placement_eligibility_overrides
        SET
            eligible = p_eligible,
            reason = p_reason,
            created_by = auth.uid()
        WHERE id = v_existing_id;
    ELSE
        INSERT INTO placement_eligibility_overrides (
            application_id, eligible, reason, created_by, created_at
        ) VALUES (
            p_application_id, p_eligible, p_reason, auth.uid(), v_now
        );
    END IF;

    -- Log activity
    INSERT INTO activity_events (
        action_code, action_label, actor_id, actor_role, category,
        entity_type, entity_id, old_values, new_values, metadata
    )
    SELECT
        'placement_eligibility_override',
        'Manual eligibility override',
        auth.uid(),
        p.primary_role::text,
        'placement',
        'job_application',
        p_application_id,
        jsonb_build_object('eligible', NOT p_eligible),
        jsonb_build_object('eligible', p_eligible, 'reason', p_reason),
        jsonb_build_object('application_id', p_application_id, 'drive_id', v_drive_id)
    FROM profiles p
    WHERE p.id = auth.uid()
      AND p.tenant_id = current_tenant_id();
END;
$function$;

-- 22. record_interview_feedback
CREATE OR REPLACE FUNCTION public.record_interview_feedback(p_application_id uuid, p_feedback text, p_outcome text, p_round integer DEFAULT NULL::integer)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
    v_is_admin boolean; v_old_status text; v_applicant_id uuid; v_job_title text;
    v_current_round integer; v_new_status text; v_feedback jsonb;
    v_now timestamp with time zone := now(); v_notif_title text; v_notif_msg text;
BEGIN
    PERFORM require_feature_flag('placements_enabled');
    v_is_admin := fc_is_placement_admin();
    IF NOT v_is_admin THEN RAISE EXCEPTION 'Admin access required'; END IF;
    IF p_application_id IS NULL OR p_feedback IS NULL OR length(btrim(p_feedback)) = 0 THEN RAISE EXCEPTION 'Application ID and feedback are required'; END IF;
    IF p_outcome NOT IN ('next_round', 'offer', 'reject', 'no_show') THEN RAISE EXCEPTION 'Invalid interview outcome'; END IF;

    SELECT ja.placement_status, ja.interview_round, ja.interview_feedback, ja.applicant_id
    INTO v_old_status, v_current_round, v_feedback, v_applicant_id
    FROM job_applications ja
    WHERE ja.id = p_application_id
      AND ja.tenant_id = current_tenant_id();

    IF v_old_status IS NULL THEN RAISE EXCEPTION 'Application not found'; END IF;
    IF v_old_status NOT IN ('interview_scheduled', 'interview_completed') THEN RAISE EXCEPTION 'Feedback can only be recorded for interview_scheduled or interview_completed applications'; END IF;
    IF p_round IS NULL THEN p_round := COALESCE(v_current_round, 1); END IF;

    v_new_status := CASE p_outcome WHEN 'next_round' THEN 'interview_completed' WHEN 'offer' THEN 'interview_completed' WHEN 'reject' THEN 'rejected' WHEN 'no_show' THEN 'rejected' END;
    v_feedback := COALESCE(v_feedback, '[]'::jsonb) || jsonb_build_object('round', p_round, 'feedback', p_feedback, 'outcome', p_outcome, 'recorded_by', auth.uid(), 'recorded_at', v_now);

    SELECT j.title INTO v_job_title
    FROM job_applications ja
    JOIN jobs j ON j.id = ja.job_id AND j.tenant_id = current_tenant_id()
    WHERE ja.id = p_application_id;

    UPDATE job_applications
    SET placement_status = v_new_status, interview_feedback = v_feedback, interview_round = p_round, updated_at = v_now
    WHERE id = p_application_id
      AND tenant_id = current_tenant_id();

    INSERT INTO activity_events (action_code, action_label, actor_id, actor_role, category, entity_type, entity_id, old_values, new_values, metadata, tenant_id)
    SELECT 'placement_interview_feedback', 'Recorded interview feedback', auth.uid(), p.primary_role::text, 'placement', 'job_application', p_application_id,
        jsonb_build_object('placement_status', v_old_status), jsonb_build_object('placement_status', v_new_status, 'interview_feedback', v_feedback, 'outcome', p_outcome, 'round', p_round),
        jsonb_build_object('application_id', p_application_id),
        current_tenant_id()
    FROM profiles p WHERE p.id = auth.uid();

    IF v_applicant_id IS NOT NULL THEN
        v_notif_title := CASE p_outcome WHEN 'next_round' THEN 'Interview Round ' || p_round || ' Completed' WHEN 'offer' THEN 'Interview Completed — Offer Pending' WHEN 'reject' THEN 'Interview Update' WHEN 'no_show' THEN 'Interview Marked as No-Show' ELSE 'Interview Feedback Recorded' END;
        v_notif_msg := COALESCE('Your interview for \"' || v_job_title || '\" (Round ' || p_round || ') has been evaluated. Outcome: ' || CASE p_outcome WHEN 'next_round' THEN 'Proceeding to next round' WHEN 'offer' THEN 'Recommended for offer' WHEN 'reject' THEN 'Not selected' WHEN 'no_show' THEN 'Marked as no-show' ELSE p_outcome END, 'Your interview feedback has been recorded.');
        INSERT INTO notifications (recipient_id, type, title, message, link, metadata, is_read, created_at, tenant_id)
        VALUES (v_applicant_id, 'application_status', v_notif_title, v_notif_msg, '/placement/status', jsonb_build_object('application_id', p_application_id, 'interview_round', p_round, 'outcome', p_outcome), false, v_now, current_tenant_id());
    END IF;
END;
$function$;

-- 23. respond_to_placement_offer
CREATE OR REPLACE FUNCTION public.respond_to_placement_offer(p_offer_id uuid, p_response text, p_notes text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_user_id UUID := auth.uid();
  v_offer RECORD;
  v_new_offer_status TEXT;
  v_new_app_status TEXT;
BEGIN
  PERFORM require_feature_flag('placements_enabled');

  IF v_user_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not authenticated');
  END IF;

  IF p_response NOT IN ('accepted', 'declined') THEN
    RETURN jsonb_build_object('success', false, 'error', 'Invalid response. Must be accepted or declined');
  END IF;

  SELECT ol.id, ol.application_id, ol.job_id, ol.applicant_id, ol.status, ol.offer_source
  INTO v_offer
  FROM offer_letters ol
  WHERE ol.id = p_offer_id
    AND ol.applicant_id = v_user_id
    AND ol.offer_source = 'placement_admin'
    AND ol.tenant_id = current_tenant_id()
  FOR UPDATE;

  IF v_offer.id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Offer not found or not authorized');
  END IF;

  IF v_offer.status NOT IN ('sent', 'viewed') THEN
    RETURN jsonb_build_object('success', false, 'error', 'Offer has already been responded to or expired');
  END IF;

  v_new_offer_status := p_response;
  v_new_app_status := CASE
    WHEN p_response = 'accepted' THEN 'hired'
    WHEN p_response = 'declined' THEN 'rejected'
    ELSE v_offer.status
  END;

  BEGIN
    UPDATE offer_letters
    SET status = v_new_offer_status,
        responded_at = now(),
        response_notes = p_notes,
        updated_at = now()
    WHERE id = p_offer_id
      AND tenant_id = current_tenant_id();

    UPDATE job_applications
    SET placement_status = v_new_app_status,
        updated_at = now()
    WHERE id = v_offer.application_id
      AND tenant_id = current_tenant_id();

    INSERT INTO activity_events (
      action_code, action_label, actor_id, actor_role,
      category, entity_type, entity_id, old_values, new_values, metadata
    )
    SELECT
      'placement_offer_responded',
      'Student responded to placement offer',
      v_user_id,
      p.primary_role::text,
      'placement',
      'job_application',
      v_offer.application_id,
      jsonb_build_object('status', v_offer.status),
      jsonb_build_object('status', v_new_offer_status, 'response', p_response),
      jsonb_build_object('offer_id', p_offer_id, 'job_id', v_offer.job_id)
    FROM profiles p WHERE p.id = v_user_id AND p.tenant_id = current_tenant_id();

  EXCEPTION WHEN OTHERS THEN
    RAISE;
  END;

  RETURN jsonb_build_object('success', true, 'message', 'Response recorded', 'status', v_new_offer_status);
END $function$;

-- 24. schedule_interview
CREATE OR REPLACE FUNCTION public.schedule_interview(p_application_id uuid, p_scheduled_at timestamp with time zone, p_round integer DEFAULT 1, p_notes text DEFAULT NULL::text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
    v_is_admin boolean;
    v_old_status text;
    v_applicant_id uuid;
    v_job_title text;
    v_now timestamp with time zone := now();
BEGIN
    PERFORM require_feature_flag('placements_enabled');

    v_is_admin := fc_is_placement_admin();

    IF NOT v_is_admin THEN
        RAISE EXCEPTION 'Admin access required';
    END IF;

    IF p_application_id IS NULL OR p_scheduled_at IS NULL THEN
        RAISE EXCEPTION 'Application ID and scheduled time are required';
    END IF;

    IF p_scheduled_at <= v_now THEN
        RAISE EXCEPTION 'Interview must be scheduled in the future';
    END IF;

    IF p_round IS NULL OR p_round < 1 THEN
        RAISE EXCEPTION 'Interview round must be at least 1';
    END IF;

    SELECT ja.placement_status, ja.applicant_id
    INTO v_old_status, v_applicant_id
    FROM job_applications ja
    WHERE ja.id = p_application_id
      AND ja.tenant_id = current_tenant_id();

    IF v_old_status IS NULL THEN
        RAISE EXCEPTION 'Application not found';
    END IF;

    IF v_old_status NOT IN ('shortlisted', 'interview_completed') THEN
        RAISE EXCEPTION 'Interview can only be scheduled for shortlisted or interview_completed applications';
    END IF;

    SELECT j.title INTO v_job_title
    FROM job_applications ja
    JOIN jobs j ON j.id = ja.job_id AND j.tenant_id = current_tenant_id()
    WHERE ja.id = p_application_id;

    UPDATE job_applications
    SET
        placement_status = 'interview_scheduled',
        interview_scheduled_at = p_scheduled_at,
        interview_round = p_round,
        interview_notes = p_notes,
        updated_at = v_now
    WHERE id = p_application_id
      AND tenant_id = current_tenant_id();

    INSERT INTO activity_events (
        action_code, action_label, actor_id, actor_role, category,
        entity_type, entity_id, old_values, new_values, metadata, tenant_id
    )
    SELECT
        'placement_interview_schedule',
        'Scheduled interview',
        auth.uid(),
        p.primary_role::text,
        'placement',
        'job_application',
        p_application_id,
        jsonb_build_object('placement_status', v_old_status),
        jsonb_build_object(
            'placement_status', 'interview_scheduled',
            'interview_scheduled_at', p_scheduled_at,
            'interview_round', p_round,
            'interview_notes', p_notes
        ),
        jsonb_build_object('application_id', p_application_id),
        current_tenant_id()
    FROM profiles p
    WHERE p.id = auth.uid();

    IF v_applicant_id IS NOT NULL THEN
        INSERT INTO notifications (
            recipient_id, type, title, message, link, metadata, is_read, created_at, tenant_id
        ) VALUES (
            v_applicant_id,
            'application_status',
            'Interview Scheduled',
            COALESCE(
                'Your interview for \"' || v_job_title || '\" has been scheduled for ' ||
                to_char(p_scheduled_at AT TIME ZONE 'Asia/Kolkata', 'DD Mon YYYY, HH12:MI AM') || ' IST' ||
                CASE WHEN p_notes IS NOT NULL AND btrim(p_notes) <> '' THEN '. Notes: ' || p_notes ELSE '' END,
                'Your interview has been scheduled for ' ||
                to_char(p_scheduled_at AT TIME ZONE 'Asia/Kolkata', 'DD Mon YYYY, HH12:MI AM') || ' IST'
            ),
            '/placement/status',
            jsonb_build_object(
                'application_id', p_application_id,
                'interview_scheduled_at', p_scheduled_at,
                'interview_round', p_round
            ),
            false,
            v_now,
            current_tenant_id()
        );
    END IF;
END;
$function$;

-- 25. update_application_pipeline_status
CREATE OR REPLACE FUNCTION public.update_application_pipeline_status(p_application_id uuid, p_new_status text, p_notes text DEFAULT NULL::text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_is_admin boolean;
  v_old_status text;
  v_allowed boolean := false;
  v_shortlisted_at timestamp with time zone := NULL;
  v_now timestamp with time zone := now();
BEGIN
  PERFORM require_feature_flag('placements_enabled');

  v_is_admin := fc_is_placement_admin();

  IF NOT v_is_admin THEN
    RAISE EXCEPTION 'Admin access required';
  END IF;

  IF p_application_id IS NULL THEN
    RAISE EXCEPTION 'Application ID is required';
  END IF;

  SELECT ja.placement_status INTO v_old_status
  FROM job_applications ja
  WHERE ja.id = p_application_id
    AND ja.tenant_id = current_tenant_id()
  FOR UPDATE;

  IF v_old_status IS NULL THEN
    RAISE EXCEPTION 'Application not found';
  END IF;

  IF v_old_status = p_new_status THEN
    RETURN;
  END IF;

  v_allowed := (
    (v_old_status = 'applied' AND p_new_status IN ('in_review', 'rejected', 'withdrawn')) OR
    (v_old_status = 'in_review' AND p_new_status IN ('shortlisted', 'rejected', 'withdrawn')) OR
    (v_old_status = 'shortlisted' AND p_new_status IN ('interview_scheduled', 'rejected', 'withdrawn')) OR
    (v_old_status = 'interview_scheduled' AND p_new_status IN ('interview_completed', 'rejected', 'withdrawn')) OR
    (v_old_status = 'interview_completed' AND p_new_status IN ('interview_scheduled', 'rejected', 'withdrawn')) OR
    (v_old_status = 'offered' AND p_new_status IN ('hired', 'rejected', 'withdrawn')) OR
    (v_old_status IN ('rejected', 'withdrawn') AND p_new_status IN ('rejected', 'withdrawn'))
  );

  IF NOT v_allowed THEN
    RAISE EXCEPTION 'Invalid status transition from % to %', v_old_status, p_new_status;
  END IF;

  IF p_new_status = 'rejected' AND (p_notes IS NULL OR length(btrim(p_notes)) = 0) THEN
    RAISE EXCEPTION 'Rejection reason is required';
  END IF;

  IF p_new_status = 'shortlisted' THEN
    v_shortlisted_at := v_now;
  END IF;

  UPDATE job_applications
  SET
    placement_status = p_new_status,
    placement_notes = CASE
      WHEN p_notes IS NOT NULL THEN p_notes
      ELSE placement_notes
    END,
    shortlisted_at = COALESCE(v_shortlisted_at, shortlisted_at),
    updated_at = v_now
  WHERE id = p_application_id
    AND tenant_id = current_tenant_id();

  INSERT INTO activity_events (
    action_code, action_label, actor_id, actor_role,
    category, entity_type, entity_id, old_values, new_values, metadata
  )
  SELECT
    'placement_pipeline_status_update',
    'Updated application pipeline status',
    auth.uid(),
    p.primary_role::text,
    'placement',
    'job_application',
    p_application_id,
    jsonb_build_object('placement_status', v_old_status),
    jsonb_build_object('placement_status', p_new_status, 'notes', p_notes),
    jsonb_build_object('application_id', p_application_id)
  FROM profiles p
  WHERE p.id = auth.uid()
    AND p.tenant_id = current_tenant_id();
END $function$;

-- 26. withdraw_placement_offer
CREATE OR REPLACE FUNCTION public.withdraw_placement_offer(p_offer_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_user_id UUID := auth.uid(); v_is_admin BOOLEAN; v_offer RECORD; v_job_title TEXT; v_company_name TEXT;
BEGIN
    PERFORM require_feature_flag('placements_enabled');
  IF v_user_id IS NULL THEN RETURN jsonb_build_object('success', false, 'error', 'Not authenticated'); END IF;
  v_is_admin := fc_is_placement_admin(v_user_id);
  IF NOT v_is_admin THEN RETURN jsonb_build_object('success', false, 'error', 'Admin access required'); END IF;
  SELECT ol.id, ol.application_id, ol.job_id, ol.status, ol.applicant_id INTO v_offer FROM offer_letters ol WHERE ol.id = p_offer_id AND ol.offer_source = 'placement_admin' AND ol.tenant_id = current_tenant_id();
  IF v_offer.id IS NULL THEN RETURN jsonb_build_object('success', false, 'error', 'Offer not found'); END IF;
  IF v_offer.status IN ('accepted', 'declined') THEN RETURN jsonb_build_object('success', false, 'error', 'Cannot withdraw an offer that has already been responded to'); END IF;
  SELECT j.title, j.company_name INTO v_job_title, v_company_name FROM jobs j WHERE j.id = v_offer.job_id AND j.tenant_id = current_tenant_id();
  UPDATE offer_letters SET status = 'withdrawn', updated_at = now() WHERE id = p_offer_id AND tenant_id = current_tenant_id();
  UPDATE job_applications SET placement_status = 'withdrawn', updated_at = now() WHERE id = v_offer.application_id AND tenant_id = current_tenant_id();
  INSERT INTO activity_events (action_code, action_label, actor_id, actor_role, category, entity_type, entity_id, old_values, new_values, metadata)
  SELECT 'placement_offer_withdrawn', 'Admin withdrew placement offer', v_user_id, p.primary_role::text, 'placement', 'job_application', v_offer.application_id,
    jsonb_build_object('status', v_offer.status), jsonb_build_object('status', 'withdrawn'), jsonb_build_object('offer_id', p_offer_id)
  FROM profiles p WHERE p.id = v_user_id AND p.tenant_id = current_tenant_id();
  IF v_offer.applicant_id IS NOT NULL THEN
    INSERT INTO notifications (recipient_id, type, title, message, link, metadata, is_read, created_at)
    VALUES (v_offer.applicant_id, 'offer_letter_received', 'Placement Offer Withdrawn',
      COALESCE('The placement offer for \"' || v_job_title || '\"' || CASE WHEN v_company_name IS NOT NULL THEN ' at ' || v_company_name ELSE '' END || ' has been withdrawn. Please contact the placement office for more details.', 'A placement offer has been withdrawn. Please contact the placement office for more details.'),
      '/placement/status', jsonb_build_object('offer_id', p_offer_id, 'application_id', v_offer.application_id, 'action', 'withdrawn'), false, now());
  END IF;
  RETURN jsonb_build_object('success', true, 'message', 'Offer withdrawn');
END;
$function$;
