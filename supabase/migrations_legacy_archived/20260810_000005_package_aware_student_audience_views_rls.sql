-- Migration: 20260810_000005_package_aware_student_audience_views_rls
-- Purpose: Make listing views and table-level RLS enforce package-aware
--          allow_students visibility for events, groups, and jobs.

-- 1. Events listing view: add allow_students and student visibility filter
CREATE OR REPLACE VIEW public.v_events_with_end_at AS
SELECT
  id, created_at, updated_at, title, description, start_date, end_date, venue, is_virtual,
  virtual_link, organizer_id, featured_image_url, is_featured, category, max_attendees,
  is_published, tags, slug, agenda, event_type, cost, sponsors, registration_url,
  registration_deadline, created_by, creator_id, virtual_meeting_link, user_id, is_approved,
  reminder_sent, address, organizer_email, organizer_name, organizer_phone, price, price_type,
  long_description, requirements, amenities, gallery, status, additional_info, requires_approval,
  is_public, registration_required, updated_by, location, rejection_reason, approval_status,
  reviewed_by, reviewed_at, group_id, short_description, is_rejected, start_at, end_at,
  featured_image_path,
  COALESCE(end_at, start_at) AS computed_end_at,
  allow_students
FROM public.events e
WHERE COALESCE(public.current_user_is_student(), false) = false
   OR public.is_content_visible_to_student(
        e.allow_students,
        (e.approval_status = 'approved'),
        e.is_published
      );

-- 2. Groups listing view: add allow_students and enforce student visibility for public groups
CREATE OR REPLACE VIEW public.v_groups_for_list AS
SELECT
  g.id, g.name, g.description, g.name_norm, g.group_avatar_url, g.tags, g.is_private,
  g.visibility, g.is_admin_only_posts, g.is_archived, g.is_approved, g.approval_status,
  g.created_at, g.created_by, g.allow_students
FROM public.groups g
WHERE g.is_archived = false
  AND (
    public.is_platform_admin(auth.uid())
    OR public.is_member_of_group(g.id, auth.uid())
    OR (
      g.is_approved = true
      AND g.visibility = 'public'
      AND g.alumni_only = false
      AND (
        COALESCE(public.current_user_is_student(), false) = false
        OR public.is_content_visible_to_student(g.allow_students, g.is_approved, true)
      )
    )
  );

-- 3. Jobs feed views: enforce student visibility
CREATE OR REPLACE VIEW public.v_jobs_feed AS
SELECT
  j.id, j.title, j.created_at, j.updated_at, j.location, j.job_type, j.experience_level,
  j.salary_min, j.salary_max, j.application_deadline, j.is_active, j.is_approved,
  public.coalesce_application_url(j.apply_url, j.application_url, j.external_url) AS application_url,
  CASE
    WHEN public.coalesce_application_url(j.apply_url, j.application_url, j.external_url) IS NOT NULL THEN 'quick_link'::text
    ELSE 'in_app'::text
  END AS source_type,
  c.id AS company_id, c.name AS company_name,
  COALESCE(j.logo_url, c.logo_url) AS company_logo_url,
  (SELECT count(*) FROM public.job_applications a WHERE a.job_id = j.id) AS applicant_count,
  j.salary_range,
  COALESCE(j.salary_range,
    CASE
      WHEN j.salary_min IS NOT NULL AND j.salary_max IS NOT NULL THEN ((j.salary_min)::text || ' - '::text) || (j.salary_max)::text
      WHEN j.salary_min IS NOT NULL THEN (j.salary_min)::text || '+'::text
      WHEN j.salary_max IS NOT NULL THEN 'Up to '::text || (j.salary_max)::text
      ELSE NULL::text
    END
  ) AS salary_display
FROM public.jobs j
LEFT JOIN public.companies c ON c.id = j.company_id
WHERE COALESCE(public.current_user_is_student(), false) = false
   OR public.is_content_visible_to_student(j.allow_students, j.is_approved, j.is_active);

CREATE OR REPLACE VIEW public.v_jobs_feed_all AS
SELECT
  j.id, j.title, j.created_at, j.updated_at, j.posted_by, j.location, j.job_type, j.experience_level,
  j.salary_min, j.salary_max, j.application_deadline, j.is_active, j.is_approved,
  public.coalesce_application_url(j.apply_url, j.application_url, j.external_url) AS application_url,
  CASE
    WHEN public.coalesce_application_url(j.apply_url, j.application_url, j.external_url) IS NOT NULL THEN 'quick_link'::text
    ELSE 'in_app'::text
  END AS source_type,
  c.id AS company_id, COALESCE(c.name, j.company_name) AS company_name,
  COALESCE(j.logo_url, c.logo_url) AS company_logo_url,
  (SELECT count(*) FROM public.job_applications a WHERE a.job_id = j.id) AS applicant_count
FROM public.jobs j
LEFT JOIN public.companies c ON c.id = j.company_id
WHERE COALESCE(public.current_user_is_student(), false) = false
   OR public.is_content_visible_to_student(j.allow_students, j.is_approved, j.is_active);

CREATE OR REPLACE VIEW public.v_jobs_public AS
SELECT
  j.id, j.title, j.company_name, j.location, j.job_type, j.description, j.requirements,
  j.salary_range, j.application_url, j.contact_email, j.expires_at, j.posted_by, j.is_active,
  j.created_at, j.updated_at, j.education_required, j.required_skills, j.deadline,
  j.experience_required, j.education_level, j.external_url, j.industry, j.application_instructions,
  j.user_id, j.is_approved, j.company_id, j.apply_url, j.is_verified, j.created_by, j.primary_role,
  j.approval_status, j.reviewed_by, j.reviewed_at, j.is_rejected, j.rejection_reason,
  j.application_deadline, j.department, j.experience_level, j.salary_min, j.salary_max, j.skills,
  j.status, j.open_at, j.close_at,
  COALESCE(j.logo_url, c.logo_url) AS company_logo_url
FROM public.jobs j
LEFT JOIN public.companies c ON c.id = j.company_id
WHERE j.is_approved = true
  AND j.is_active = true
  AND (
    COALESCE(public.current_user_is_student(), false) = false
    OR public.is_content_visible_to_student(j.allow_students, j.is_approved, j.is_active)
  )
ORDER BY j.created_at DESC;

CREATE OR REPLACE VIEW public.v_jobs_public_left AS
SELECT
  j.id, j.title, j.location, j.job_type, j.description, j.requirements, j.salary_range,
  j.application_url, j.apply_url, j.external_url, j.contact_email, j.expires_at, j.posted_by,
  j.is_active, j.created_at, j.updated_at, j.education_required, j.required_skills, j.deadline,
  j.experience_required, j.education_level, j.industry, j.application_instructions, j.user_id,
  j.is_approved, j.company_id, j.is_verified, j.created_by, j.primary_role, j.approval_status,
  j.reviewed_by, j.reviewed_at, j.is_rejected, j.rejection_reason, j.application_deadline,
  j.department, j.experience_level, j.salary_min, j.salary_max, j.skills, j.status, j.open_at,
  j.close_at, COALESCE(c.name, j.company_name) AS company_name,
  COALESCE(j.logo_url, c.logo_url) AS company_logo_url
FROM public.jobs j
LEFT JOIN public.companies c ON c.id = j.company_id
WHERE j.is_approved = true
  AND j.is_active = true
  AND (
    COALESCE(public.current_user_is_student(), false) = false
    OR public.is_content_visible_to_student(j.allow_students, j.is_approved, j.is_active)
  );

-- v_jobs_public_with_qualification is built on v_jobs_feed, so it inherits the filter.

-- v_jobs_feed_inr already restricts to active, approved jobs; add the student visibility clause.
CREATE OR REPLACE VIEW public.v_jobs_feed_inr AS
SELECT
  j.id, j.title, j.created_at, j.updated_at, j.location, j.job_type, j.experience_level,
  j.salary_min, j.salary_max, COALESCE(j.application_deadline, j.deadline) AS application_deadline,
  COALESCE(j.is_active, true) AS is_active, j.is_approved, j.application_url, NULL::text AS source_type,
  j.company_id, COALESCE(c.name, j.company_name) AS company_name, COALESCE(j.logo_url, c.logo_url) AS company_logo_url,
  COALESCE(a.applicant_count, 0::bigint) AS applicant_count,
  CASE
    WHEN j.salary_min IS NOT NULL AND j.salary_max IS NOT NULL THEN to_char(j.salary_min, 'FM999,999,999'::text) || ' - '::text || to_char(j.salary_max, 'FM999,999,999'::text)
    WHEN j.salary_min IS NOT NULL THEN 'From '::text || to_char(j.salary_min, 'FM999,999,999'::text)
    WHEN j.salary_max IS NOT NULL THEN 'Up to '::text || to_char(j.salary_max, 'FM999,999,999'::text)
    ELSE NULL::text
  END AS salary_range,
  CASE
    WHEN j.salary_min IS NOT NULL AND j.salary_max IS NOT NULL THEN '₹'::text || to_char(j.salary_min, 'FM999,999,999'::text) || ' – ₹'::text || to_char(j.salary_max, 'FM999,999,999'::text)
    WHEN j.salary_min IS NOT NULL THEN 'From ₹'::text || to_char(j.salary_min, 'FM999,999,999'::text)
    WHEN j.salary_max IS NOT NULL THEN 'Up to ₹'::text || to_char(j.salary_max, 'FM999,999,999'::text)
    ELSE NULL::text
  END AS salary_display,
  CASE
    WHEN j.salary_min IS NOT NULL AND j.salary_max IS NOT NULL THEN '₹'::text || to_char(j.salary_min, 'FM999,999,999'::text) || ' – ₹'::text || to_char(j.salary_max, 'FM999,999,999'::text)
    WHEN j.salary_min IS NOT NULL THEN 'From ₹'::text || to_char(j.salary_min, 'FM999,999,999'::text)
    WHEN j.salary_max IS NOT NULL THEN 'Up to ₹'::text || to_char(j.salary_max, 'FM999,999,999'::text)
    ELSE NULL::text
  END AS salary_display_inr,
  j.description, j.placement_drive_id, pd.title AS placement_drive_title
FROM public.jobs j
LEFT JOIN public.companies c ON c.id = j.company_id
LEFT JOIN public.placement_drives pd ON pd.id = j.placement_drive_id
LEFT JOIN (
  SELECT job_applications.job_id, count(*) AS applicant_count
  FROM public.job_applications
  WHERE job_applications.tenant_id = public.current_tenant_id()
  GROUP BY job_applications.job_id
) a ON a.job_id = j.id
WHERE COALESCE(j.is_active, true)
  AND (j.status IS NULL OR j.status = 'active'::text)
  AND (j.open_at IS NULL OR j.open_at <= now())
  AND (j.close_at IS NULL OR j.close_at >= now())
  AND (j.placement_drive_id IS NULL OR j.placement_visibility = 'all'::text)
  AND j.tenant_id = public.current_tenant_id()
  AND (
    COALESCE(public.current_user_is_student(), false) = false
    OR public.is_content_visible_to_student(j.allow_students, j.is_approved, j.is_active)
  );

-- 4. RLS SELECT policies: enforce student visibility at the table level as defense in depth.
DROP POLICY IF EXISTS events_default_select ON public.events;
CREATE POLICY events_default_select ON public.events
  FOR SELECT TO authenticated
  USING (
    public.is_service_role()
    OR public.has_tenant_permission(tenant_id, 'tenant.members.manage')
    OR public.has_tenant_permission(tenant_id, 'events.manage')
    OR created_by = auth.uid()
    OR organizer_id = auth.uid()
    OR (
      EXISTS (
        SELECT 1 FROM public.tenant_memberships tm
        WHERE tm.tenant_id = events.tenant_id
          AND tm.user_id = auth.uid()
          AND tm.is_active = true
      )
      AND (
        COALESCE(public.current_user_is_student(), false) = false
        OR public.is_content_visible_to_student(
             allow_students,
             (approval_status = 'approved'),
             is_published
           )
      )
    )
  );

DROP POLICY IF EXISTS groups_default_select ON public.groups;
CREATE POLICY groups_default_select ON public.groups
  FOR SELECT TO authenticated
  USING (
    public.is_service_role()
    OR public.has_tenant_permission(tenant_id, 'tenant.members.manage')
    OR created_by = auth.uid()
    OR public.is_member_of_group(id, auth.uid())
    OR (
      is_approved = true
      AND visibility = 'public'
      AND COALESCE(alumni_only, false) = false
      AND (
        COALESCE(public.current_user_is_student(), false) = false
        OR public.is_content_visible_to_student(allow_students, is_approved, true)
      )
    )
  );

DROP POLICY IF EXISTS jobs_default_select ON public.jobs;
CREATE POLICY jobs_default_select ON public.jobs
  FOR SELECT TO authenticated
  USING (
    public.is_service_role()
    OR public.has_tenant_permission(tenant_id, 'tenant.members.manage')
    OR public.has_tenant_permission(tenant_id, 'jobs.manage')
    OR posted_by = auth.uid()
    OR created_by = auth.uid()
    OR (
      is_approved = true
      AND is_active = true
      AND (
        COALESCE(public.current_user_is_student(), false) = false
        OR public.is_content_visible_to_student(allow_students, is_approved, is_active)
      )
    )
  );
