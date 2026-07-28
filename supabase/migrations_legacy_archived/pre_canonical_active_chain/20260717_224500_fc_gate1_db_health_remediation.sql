-- ============================================================================
-- Gate 1: DB Health Check Remediation
-- ============================================================================
-- Target: bring db_health_check.sql to 10/10 PASS after Gate 1 tenant work.
--
-- Fixes:
--   1. _migration_staging had RLS enabled with zero policies -> disable RLS.
--   2. 18 public routines were still executable by anon (4 non-SD + 14 SD);
--      revoke anon + PUBLIC EXECUTE from every routine anon can call.
--   3. 10 RLS policies referenced auth.uid() directly, failing auth_rls_initplan;
--      rewrite them to use (SELECT auth.uid() AS uid).
--   4. profiles_select_self was a duplicate of profiles_select_own -> drop it.
--   5. registration_rate_limits had two permissive SELECT policies -> merge
--      into one, bringing multiple_permissive back to the expected threshold.
-- ============================================================================

-- 1. Internal staging table: RLS was enabled but no policies existed.
ALTER TABLE public._migration_staging DISABLE ROW LEVEL SECURITY;

-- 2. Revoke anon + PUBLIC EXECUTE on every public routine anon can execute.
--    authenticated and service_role direct grants are preserved.
DO $$
DECLARE
  r RECORD;
BEGIN
  FOR r IN
    SELECT p.oid::regprocedure::text AS sig
    FROM pg_proc p
    JOIN pg_namespace n ON n.oid = p.pronamespace
    WHERE n.nspname = 'public'
      AND has_function_privilege('anon', p.oid, 'EXECUTE') = true
  LOOP
    EXECUTE format('REVOKE EXECUTE ON ROUTINE %s FROM anon, PUBLIC', r.sig);
  END LOOP;
END $$;

-- 3. Remove duplicate SELECT policy on profiles.
DROP POLICY IF EXISTS "profiles_select_self" ON public.profiles;

-- 4. Merge two permissive SELECT policies on registration_rate_limits.
DROP POLICY IF EXISTS "admins_can_read_all_rate_limits" ON public.registration_rate_limits;
DROP POLICY IF EXISTS "users_can_read_own_rate_limits" ON public.registration_rate_limits;

CREATE POLICY "registration_rate_limits_read"
  ON public.registration_rate_limits
  AS PERMISSIVE
  FOR SELECT
  TO authenticated
  USING (
    app_is_admin()
    OR email_lower = lower((SELECT auth.email() AS user_email))
  );

-- 5. Rewrite RLS policies that referenced auth.uid() directly.
DROP POLICY IF EXISTS "placement_drives_student_select" ON public.placement_drives;
CREATE POLICY "placement_drives_student_select"
  ON public.placement_drives
  AS PERMISSIVE
  FOR SELECT
  TO authenticated
  USING (
    is_deleted = false
    AND status = 'open'::text
    AND EXISTS (
      SELECT 1
      FROM profiles p
      WHERE p.id = (SELECT auth.uid() AS uid)
        AND p.role = ANY (ARRAY['student'::app_role_enum, 'alumni'::app_role_enum])
        AND p.approval_status = 'approved'::profile_approval_status
        AND COALESCE(p.is_deleted, false) = false
    )
  );

DROP POLICY IF EXISTS "profiles_select_directory" ON public.profiles;
CREATE POLICY "profiles_select_directory"
  ON public.profiles
  AS PERMISSIVE
  FOR SELECT
  TO authenticated
  USING (
    id = (SELECT auth.uid() AS uid)
    OR (
      COALESCE(show_in_directory, true) = true
      AND COALESCE(is_deleted, false) = false
      AND COALESCE(is_active, true) = true
      AND (is_approved = true OR approval_status = 'approved'::profile_approval_status)
      AND app_role_of((SELECT auth.uid() AS uid)) <> 'employer'::text
      AND fc_tenant_visible(tenant_id)
    )
  );

DROP POLICY IF EXISTS "events_select_public_or_owned" ON public.events;
CREATE POLICY "events_select_public_or_owned"
  ON public.events
  AS PERMISSIVE
  FOR SELECT
  TO authenticated
  USING (
    organizer_id = (SELECT auth.uid() AS uid)
    OR (
      approval_status = 'approved'::approval_status
      AND COALESCE(is_public, true)
      AND COALESCE(is_published, true)
      AND app_role_of((SELECT auth.uid() AS uid)) <> 'employer'::text
    )
  );

DROP POLICY IF EXISTS "email_templates_select_admin" ON public.email_templates;
CREATE POLICY "email_templates_select_admin"
  ON public.email_templates
  AS PERMISSIVE
  FOR SELECT
  TO authenticated
  USING (
    EXISTS (
      SELECT 1
      FROM profiles p
      WHERE p.id = (SELECT auth.uid() AS uid)
        AND p.role = ANY (ARRAY['admin'::app_role_enum, 'super_admin'::app_role_enum])
    )
  );

DROP POLICY IF EXISTS "feature_flags_read_admin_only" ON public.feature_flags;
CREATE POLICY "feature_flags_read_admin_only"
  ON public.feature_flags
  AS PERMISSIVE
  FOR SELECT
  TO authenticated
  USING (app_is_admin_of((SELECT auth.uid() AS uid)));

DROP POLICY IF EXISTS "privacy_incidents_select_admin" ON public.privacy_incidents;
CREATE POLICY "privacy_incidents_select_admin"
  ON public.privacy_incidents
  AS PERMISSIVE
  FOR SELECT
  TO authenticated
  USING (is_platform_admin((SELECT auth.uid() AS uid)));

DROP POLICY IF EXISTS "privacy_incidents_write_admin" ON public.privacy_incidents;
CREATE POLICY "privacy_incidents_write_admin"
  ON public.privacy_incidents
  AS PERMISSIVE
  FOR ALL
  TO authenticated
  USING (is_platform_admin((SELECT auth.uid() AS uid)))
  WITH CHECK (is_platform_admin((SELECT auth.uid() AS uid)));

DROP POLICY IF EXISTS "contact_submissions_delete_super" ON public.contact_submissions;
CREATE POLICY "contact_submissions_delete_super"
  ON public.contact_submissions
  AS PERMISSIVE
  FOR DELETE
  TO authenticated
  USING (
    EXISTS (
      SELECT 1
      FROM profiles p
      WHERE p.id = (SELECT auth.uid() AS uid)
        AND p.role = 'super_admin'::app_role_enum
    )
  );

DROP POLICY IF EXISTS "contact_submissions_select_admin" ON public.contact_submissions;
CREATE POLICY "contact_submissions_select_admin"
  ON public.contact_submissions
  AS PERMISSIVE
  FOR SELECT
  TO authenticated
  USING (
    EXISTS (
      SELECT 1
      FROM profiles p
      WHERE p.id = (SELECT auth.uid() AS uid)
        AND p.role = ANY (ARRAY['admin'::app_role_enum, 'super_admin'::app_role_enum])
    )
  );

DROP POLICY IF EXISTS "contact_submissions_update_admin" ON public.contact_submissions;
CREATE POLICY "contact_submissions_update_admin"
  ON public.contact_submissions
  AS PERMISSIVE
  FOR UPDATE
  TO authenticated
  USING (
    EXISTS (
      SELECT 1
      FROM profiles p
      WHERE p.id = (SELECT auth.uid() AS uid)
        AND p.role = ANY (ARRAY['admin'::app_role_enum, 'super_admin'::app_role_enum])
    )
  );

NOTIFY pgrst, 'reload schema';
