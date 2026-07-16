-- =============================================================================
-- Security Audit P0+P1+P2 Batch Fix
-- =============================================================================
-- Covers:
--   P0-7:  Revoke anon EXECUTE on fc_tenant_visible (SECURITY DEFINER)
--   P1-12: Wrap 14 direct auth.uid() calls in SELECT subqueries (init plan fix)
--   P1-13: Fix feedback_screenshots INSERT policy (add owner check)
--   P1-14: Remove duplicate storage policies (logos, avatars, message-attachments)
--   P2:    Restrict consent_versions to authenticated only (remove anon access)
-- =============================================================================

-- ── P0-7: Revoke anon EXECUTE on fc_tenant_visible ──────────────────────────
-- This SECURITY DEFINER function was anon-callable, allowing unauthenticated
-- users to probe tenant IDs. Revoke anon access; keep authenticated + service_role.
REVOKE EXECUTE ON FUNCTION public.fc_tenant_visible(uuid) FROM anon, PUBLIC;

-- ── P1-12: Wrap direct auth.uid() calls in SELECT subqueries ────────────────
-- Direct auth.uid() in RLS policies triggers an init plan per-row evaluation,
-- causing performance degradation on large tables. Wrapping in (SELECT auth.uid())
-- allows the planner to cache the value per-statement.

-- alumni_referrals_owner_insert (FOR ALL)
DROP POLICY IF EXISTS alumni_referrals_owner_insert ON public.alumni_referrals;
CREATE POLICY alumni_referrals_owner_insert ON public.alumni_referrals
  FOR ALL TO authenticated
  USING (shared_by_profile_id = (SELECT auth.uid()))
  WITH CHECK (shared_by_profile_id = (SELECT auth.uid()));

-- ja_select_placement_officer (SELECT)
DROP POLICY IF EXISTS ja_select_placement_officer ON public.job_applications;
CREATE POLICY ja_select_placement_officer ON public.job_applications
  FOR SELECT TO authenticated
  USING (
    fc_is_placement_officer()
    AND COALESCE(
      (SELECT p.approval_status FROM profiles p WHERE p.id = (SELECT auth.uid())),
      'pending'::profile_approval_status
    ) = 'approved'::profile_approval_status
    AND EXISTS (
      SELECT 1 FROM jobs j
      JOIN placement_drives pd ON pd.id = j.placement_drive_id
      WHERE j.id = job_applications.job_id
        AND j.placement_drive_id = job_applications.placement_drive_id
        AND fc_tenant_visible(pd.tenant_id)
    )
    AND fc_tenant_visible(tenant_id)
  );

-- ja_update_placement_officer (UPDATE)
DROP POLICY IF EXISTS ja_update_placement_officer ON public.job_applications;
CREATE POLICY ja_update_placement_officer ON public.job_applications
  FOR UPDATE TO authenticated
  USING (
    fc_is_placement_officer()
    AND COALESCE(
      (SELECT p.approval_status FROM profiles p WHERE p.id = (SELECT auth.uid())),
      'pending'::profile_approval_status
    ) = 'approved'::profile_approval_status
    AND placement_drive_id IS NOT NULL
    AND EXISTS (
      SELECT 1 FROM placement_drives pd
      WHERE pd.id = job_applications.placement_drive_id
        AND fc_tenant_visible(pd.tenant_id)
    )
    AND fc_tenant_visible(tenant_id)
  )
  WITH CHECK (
    fc_is_placement_officer()
    AND COALESCE(
      (SELECT p.approval_status FROM profiles p WHERE p.id = (SELECT auth.uid())),
      'pending'::profile_approval_status
    ) = 'approved'::profile_approval_status
    AND placement_drive_id IS NOT NULL
    AND EXISTS (
      SELECT 1 FROM placement_drives pd
      WHERE pd.id = job_applications.placement_drive_id
        AND fc_tenant_visible(pd.tenant_id)
    )
    AND fc_tenant_visible(tenant_id)
  );

-- jobs_update_co_owner (UPDATE)
DROP POLICY IF EXISTS jobs_update_co_owner ON public.jobs;
CREATE POLICY jobs_update_co_owner ON public.jobs
  FOR UPDATE TO authenticated
  USING (co_owner_id = (SELECT auth.uid()))
  WITH CHECK (co_owner_id = (SELECT auth.uid()) OR co_owner_id IS NULL);

-- placement_drives_insert_admin (INSERT)
DROP POLICY IF EXISTS placement_drives_insert_admin ON public.placement_drives;
CREATE POLICY placement_drives_insert_admin ON public.placement_drives
  FOR INSERT TO authenticated
  WITH CHECK (is_user_admin((SELECT auth.uid())) OR is_platform_admin((SELECT auth.uid())));

-- profile_bookmarks_self_all (FOR ALL)
DROP POLICY IF EXISTS profile_bookmarks_self_all ON public.profile_bookmarks;
CREATE POLICY profile_bookmarks_self_all ON public.profile_bookmarks
  FOR ALL TO authenticated
  USING (user_id = (SELECT auth.uid()))
  WITH CHECK (user_id = (SELECT auth.uid()));

-- profiles_select_placement_officer (SELECT)
DROP POLICY IF EXISTS profiles_select_placement_officer ON public.profiles;
CREATE POLICY profiles_select_placement_officer ON public.profiles
  FOR SELECT TO authenticated
  USING (
    fc_is_placement_officer()
    AND COALESCE(
      (SELECT p.approval_status FROM profiles p WHERE p.id = (SELECT auth.uid())),
      'pending'::profile_approval_status
    ) = 'approved'::profile_approval_status
    AND role = ANY (ARRAY['student'::app_role_enum, 'alumni'::app_role_enum])
    AND COALESCE(is_deleted, false) = false
    AND approval_status = 'approved'::profile_approval_status
  );

-- revoked_sessions_insert_own (INSERT)
DROP POLICY IF EXISTS revoked_sessions_insert_own ON public.revoked_sessions;
CREATE POLICY revoked_sessions_insert_own ON public.revoked_sessions
  FOR INSERT TO public
  WITH CHECK (user_id = (SELECT auth.uid()));

-- revoked_sessions_select_own (SELECT)
DROP POLICY IF EXISTS revoked_sessions_select_own ON public.revoked_sessions;
CREATE POLICY revoked_sessions_select_own ON public.revoked_sessions
  FOR SELECT TO public
  USING (user_id = (SELECT auth.uid()));

-- student_placement_profiles_officer_select (SELECT)
DROP POLICY IF EXISTS student_placement_profiles_officer_select ON public.student_placement_profiles;
CREATE POLICY student_placement_profiles_officer_select ON public.student_placement_profiles
  FOR SELECT TO authenticated
  USING (
    fc_is_placement_officer()
    AND COALESCE(
      (SELECT p.approval_status FROM profiles p WHERE p.id = (SELECT auth.uid())),
      'pending'::profile_approval_status
    ) = 'approved'::profile_approval_status
  );

-- user_2fa_settings_delete_own (DELETE)
DROP POLICY IF EXISTS user_2fa_settings_delete_own ON public.user_2fa_settings;
CREATE POLICY user_2fa_settings_delete_own ON public.user_2fa_settings
  FOR DELETE TO authenticated
  USING (user_id = (SELECT auth.uid()));

-- user_2fa_settings_insert_own (INSERT)
DROP POLICY IF EXISTS user_2fa_settings_insert_own ON public.user_2fa_settings;
CREATE POLICY user_2fa_settings_insert_own ON public.user_2fa_settings
  FOR INSERT TO authenticated
  WITH CHECK (user_id = (SELECT auth.uid()));

-- user_2fa_settings_select_own (SELECT)
DROP POLICY IF EXISTS user_2fa_settings_select_own ON public.user_2fa_settings;
CREATE POLICY user_2fa_settings_select_own ON public.user_2fa_settings
  FOR SELECT TO authenticated
  USING (user_id = (SELECT auth.uid()));

-- user_2fa_settings_update_own (UPDATE)
DROP POLICY IF EXISTS user_2fa_settings_update_own ON public.user_2fa_settings;
CREATE POLICY user_2fa_settings_update_own ON public.user_2fa_settings
  FOR UPDATE TO authenticated
  USING (user_id = (SELECT auth.uid()))
  WITH CHECK (user_id = (SELECT auth.uid()));

-- ── P1-13: Fix feedback_screenshots INSERT policy ───────────────────────────
-- The INSERT policy allowed any authenticated user to upload without owner check.
-- Fix: require foldername to match auth.uid().
DROP POLICY IF EXISTS feedback_screenshots_insert_owner ON storage.objects;
CREATE POLICY feedback_screenshots_insert_owner ON storage.objects
  FOR INSERT TO authenticated
  WITH CHECK (
    bucket_id = 'feedback_screenshots'::text
    AND (storage.foldername(name))[1] = (auth.uid())::text
  );

-- ── P1-14: Remove duplicate storage policies ────────────────────────────────
-- These are exact duplicates (same bucket, same cmd, same condition) that inflate
-- the multiple_permissive count and provide no additional security.

-- logos: logos_d_own is a duplicate of logos_delete_owner
DROP POLICY IF EXISTS logos_d_own ON storage.objects;
-- logos: logos_i_own_folder is a duplicate of logos_insert_owner
DROP POLICY IF EXISTS logos_i_own_folder ON storage.objects;
-- logos: logos_r_own_always is a duplicate of logos_select_owner (but uses foldername vs owner)
-- Keep logos_r_own_always (foldername-based) and drop the owner-based one since
-- the foldername pattern is the standard used across all other buckets.
DROP POLICY IF EXISTS logos_select_owner ON storage.objects;

-- avatars: avatars_d_own is a duplicate of avatars_delete_owner (foldername vs owner)
-- Keep avatars_delete_owner (owner-based, more precise) and drop foldername-based.
DROP POLICY IF EXISTS avatars_d_own ON storage.objects;
-- avatars: avatars_i_own_folder is a duplicate of avatars_insert_owner
-- Keep avatars_insert_owner (owner-based) and drop foldername-based.
DROP POLICY IF EXISTS avatars_i_own_folder ON storage.objects;
-- avatars: avatars_r_own_always is a duplicate of avatars_select_owner
-- Keep avatars_select_owner (owner-based) and drop foldername-based.
DROP POLICY IF EXISTS avatars_r_own_always ON storage.objects;

-- message_attachments (underscore) bucket: this is a legacy duplicate bucket.
-- The active bucket is message-attachments (hyphen). Remove all policies for
-- the underscore variant since the bucket should be migrated/deleted.
DROP POLICY IF EXISTS message_attachments_alt_delete_owner ON storage.objects;
DROP POLICY IF EXISTS message_attachments_alt_insert_owner ON storage.objects;
DROP POLICY IF EXISTS message_attachments_alt_select_admin ON storage.objects;
DROP POLICY IF EXISTS message_attachments_alt_select_owner ON storage.objects;

-- message-attachments (hyphen): message_attachments_delete_owner is a duplicate
-- of message-attachments_delete. Keep the hyphen-named one.
DROP POLICY IF EXISTS message_attachments_delete_owner ON storage.objects;
DROP POLICY IF EXISTS message_attachments_insert_owner ON storage.objects;
DROP POLICY IF EXISTS message_attachments_select_admin ON storage.objects;
DROP POLICY IF EXISTS message_attachments_select_owner ON storage.objects;

-- ── P2: Restrict consent_versions to authenticated only ─────────────────────
-- Remove anon access to consent version history (GDPR compliance data).
DROP POLICY IF EXISTS consent_versions_select_all ON public.consent_versions;
CREATE POLICY consent_versions_select_authenticated ON public.consent_versions
  FOR SELECT TO authenticated
  USING (true);
