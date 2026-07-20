-- CIRCLE-20 Mentorship — health-check hardening patch
-- Fixes auth.uid() init-plan patterns and unindexed FK from deep patch.

BEGIN;

-- Fix unindexed FK on mentorship_plans.created_by
-- Use a non-conflicting name because the v2_mentorship_plans table already
-- owns an index named idx_mentorship_plans_created_by.
CREATE INDEX IF NOT EXISTS idx_mentorship_plans_created_by_fk ON public.mentorship_plans(created_by);

-- Recreate RLS policies using the canonical ( SELECT auth.uid() AS uid) pattern
DROP POLICY IF EXISTS mentorship_plans_participants ON public.mentorship_plans;
CREATE POLICY mentorship_plans_participants ON public.mentorship_plans
  FOR ALL TO authenticated
  USING (
    mentor_id = ( SELECT auth.uid() AS uid)
    OR mentee_id = ( SELECT auth.uid() AS uid)
    OR public.is_admin_like(( SELECT auth.uid() AS uid))
  )
  WITH CHECK (
    mentor_id = ( SELECT auth.uid() AS uid)
    OR mentee_id = ( SELECT auth.uid() AS uid)
    OR public.is_admin_like(( SELECT auth.uid() AS uid))
  );

DROP POLICY IF EXISTS mentee_profiles_own ON public.mentee_profiles;
CREATE POLICY mentee_profiles_own ON public.mentee_profiles
  FOR ALL TO authenticated
  USING (
    user_id = ( SELECT auth.uid() AS uid)
    OR public.is_admin_like(( SELECT auth.uid() AS uid))
  )
  WITH CHECK (
    user_id = ( SELECT auth.uid() AS uid)
    OR public.is_admin_like(( SELECT auth.uid() AS uid))
  );

DROP POLICY IF EXISTS mentor_availability_participants ON public.mentor_availability;
CREATE POLICY mentor_availability_participants ON public.mentor_availability
  FOR ALL TO authenticated
  USING (
    mentor_id = ( SELECT auth.uid() AS uid)
    OR public.is_admin_like(( SELECT auth.uid() AS uid))
    OR EXISTS (
      SELECT 1 FROM public.mentorship_relationships r
      WHERE r.mentor_id = mentor_availability.mentor_id
        AND r.mentee_id = ( SELECT auth.uid() AS uid)
        AND r.status = 'active'
    )
  )
  WITH CHECK (
    mentor_id = ( SELECT auth.uid() AS uid)
    OR public.is_admin_like(( SELECT auth.uid() AS uid))
  );

DROP POLICY IF EXISTS mentorship_appointments_participants ON public.mentorship_appointments;
CREATE POLICY mentorship_appointments_participants ON public.mentorship_appointments
  FOR ALL TO authenticated
  USING (
    mentee_id = ( SELECT auth.uid() AS uid)
    OR public.is_admin_like(( SELECT auth.uid() AS uid))
    OR EXISTS (
      SELECT 1 FROM public.mentor_availability ma
      WHERE ma.id = mentorship_appointments.availability_id
        AND ma.mentor_id = ( SELECT auth.uid() AS uid)
    )
  )
  WITH CHECK (
    mentee_id = ( SELECT auth.uid() AS uid)
    OR public.is_admin_like(( SELECT auth.uid() AS uid))
  );

DROP POLICY IF EXISTS mentorship_programs_write ON public.mentorship_programs;
CREATE POLICY mentorship_programs_write ON public.mentorship_programs
  FOR ALL TO authenticated
  USING (
    tenant_id = public.current_tenant_id()
    AND (
      public.is_admin_like(( SELECT auth.uid() AS uid))
      OR EXISTS (
        SELECT 1 FROM public.mentors m
        WHERE m.user_id = ( SELECT auth.uid() AS uid) AND m.status = 'approved'
      )
      OR created_by = ( SELECT auth.uid() AS uid)
    )
  )
  WITH CHECK (
    tenant_id = public.current_tenant_id()
    AND (
      public.is_admin_like(( SELECT auth.uid() AS uid))
      OR EXISTS (
        SELECT 1 FROM public.mentors m
        WHERE m.user_id = ( SELECT auth.uid() AS uid) AND m.status = 'approved'
      )
    )
  );

COMMIT;
