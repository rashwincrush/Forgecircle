-- Migration: 20260810_000006_package_aware_student_audience_rls_auth_uid
-- Purpose: Avoid RLS init-plan per-row performance issue by wrapping auth.uid()
--          in a scalar subquery (SELECT auth.uid() AS uid) in the SELECT policies.

DROP POLICY IF EXISTS events_default_select ON public.events;
CREATE POLICY events_default_select ON public.events
  FOR SELECT TO authenticated
  USING (
    public.is_service_role()
    OR public.has_tenant_permission(tenant_id, 'tenant.members.manage')
    OR public.has_tenant_permission(tenant_id, 'events.manage')
    OR created_by = (SELECT auth.uid() AS uid)
    OR organizer_id = (SELECT auth.uid() AS uid)
    OR (
      EXISTS (
        SELECT 1 FROM public.tenant_memberships tm
        WHERE tm.tenant_id = events.tenant_id
          AND tm.user_id = (SELECT auth.uid() AS uid)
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
    OR created_by = (SELECT auth.uid() AS uid)
    OR public.is_member_of_group(id, (SELECT auth.uid() AS uid))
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
    OR posted_by = (SELECT auth.uid() AS uid)
    OR created_by = (SELECT auth.uid() AS uid)
    OR (
      is_approved = true
      AND is_active = true
      AND (
        COALESCE(public.current_user_is_student(), false) = false
        OR public.is_content_visible_to_student(allow_students, is_approved, is_active)
      )
    )
  );
