-- Migration: Fix RLS policies with USING (true) or WITH_CHECK (true) bypassing row-level security
-- Date: 2026-06-03
-- Purpose: Fix critical security vulnerabilities where overly permissive policies bypass access control

-- ============================================================================
-- PART 1: FIX CRITICAL USER-GENERATED CONTENT POLICIES
-- ============================================================================

-- 1. applicant_rankings - Restrict to service_role only
-- NOTE: applicant_rankings table was dropped in 20260525_drop_applicant_rankings.sql.
-- DROP POLICY IF EXISTS "Service role can manage rankings" ON applicant_rankings;
-- CREATE POLICY "Service role can manage rankings" ON applicant_rankings
--   FOR ALL TO service_role
--   WITH CHECK (true);

-- 2. conversations - Fix INSERT to verify participant
DROP POLICY IF EXISTS "conversations_participants_insert" ON conversations;
CREATE POLICY "conversations_participants_insert" ON conversations
  FOR INSERT TO authenticated
  WITH CHECK (
    auth.uid() = participant_1 OR auth.uid() = participant_2
  );

-- 3. group_comments - Fix WITH_CHECK to match QUAL (admin bypass fix)
DROP POLICY IF EXISTS "gc_update_admin" ON group_comments;
CREATE POLICY "gc_update_admin" ON group_comments
  FOR UPDATE TO authenticated
  USING (
    is_group_admin(
      (SELECT p.group_id FROM group_posts p WHERE p.id = group_comments.post_id),
      auth.uid()
    ) OR is_platform_admin(auth.uid())
  )
  WITH CHECK (
    is_group_admin(
      (SELECT p.group_id FROM group_posts p WHERE p.id = group_comments.post_id),
      auth.uid()
    ) OR is_platform_admin(auth.uid())
  );

-- 4. group_memberships - Fix WITH_CHECK to match QUAL (admin bypass fix)
DROP POLICY IF EXISTS "gms_update_admin" ON group_memberships;
CREATE POLICY "gms_update_admin" ON group_memberships
  FOR UPDATE TO authenticated
  USING (
    is_group_admin(group_id, auth.uid()) OR is_platform_admin(auth.uid())
  )
  WITH CHECK (
    is_group_admin(group_id, auth.uid()) OR is_platform_admin(auth.uid())
  );

-- 5. group_posts - Fix WITH_CHECK to match QUAL (admin bypass fix)
DROP POLICY IF EXISTS "gp_update_admin" ON group_posts;
CREATE POLICY "gp_update_admin" ON group_posts
  FOR UPDATE TO authenticated
  USING (
    is_group_admin(group_id, auth.uid()) OR is_platform_admin(auth.uid())
  )
  WITH CHECK (
    is_group_admin(group_id, auth.uid()) OR is_platform_admin(auth.uid())
  );

-- ============================================================================
-- PART 2: FIX AUDIT LOG POLICIES (prevent audit log poisoning)
-- ============================================================================

-- 6. group_audit_log - Restrict INSERT to service_role only
DROP POLICY IF EXISTS "System can insert audit log" ON group_audit_log;
CREATE POLICY "System can insert audit log" ON group_audit_log
  FOR INSERT TO service_role
  WITH CHECK (true);

DROP POLICY IF EXISTS "group_audit_log_internal_insert" ON group_audit_log;
CREATE POLICY "group_audit_log_internal_insert" ON group_audit_log
  FOR INSERT TO service_role
  WITH CHECK (true);

-- 7. group_membership_audit - Restrict INSERT to service_role only
DROP POLICY IF EXISTS "group_membership_audit_internal_insert" ON group_membership_audit;
CREATE POLICY "group_membership_audit_internal_insert" ON group_membership_audit
  FOR INSERT TO service_role
  WITH CHECK (true);

-- 8. notification_audit - Restrict INSERT to service_role only
DROP POLICY IF EXISTS "notification_audit_internal_insert" ON notification_audit;
CREATE POLICY "notification_audit_internal_insert" ON notification_audit
  FOR INSERT TO service_role
  WITH CHECK (true);

-- 9. user_rate_limits - Restrict to service_role only
DROP POLICY IF EXISTS "system_can_write_user_rate_limits" ON user_rate_limits;
CREATE POLICY "system_can_write_user_rate_limits" ON user_rate_limits
  FOR ALL TO service_role
  WITH CHECK (true);

-- ============================================================================
-- PART 3: REMOVE LEGACY BACKUP TABLES AND POLICIES
-- ============================================================================

-- 10. Drop legacy backup tables (if they exist)
DROP TABLE IF EXISTS backup_profile_degrees_20251213_0303 CASCADE;
DROP TABLE IF EXISTS backup_profile_degrees_pre_normalization CASCADE;
DROP TABLE IF EXISTS staging_profile_degrees CASCADE;

-- 11. Remove legacy open access policy from companies table
DROP POLICY IF EXISTS "companies_legacy_open_access" ON companies;

-- ============================================================================
-- PART 4: VERIFY REFERENCE DATA POLICIES (keep these as-is)
-- ============================================================================
-- These are intentionally public reference data:
-- - achievements (SELECT)
-- - degrees (SELECT)
-- - degree_programs (SELECT)
-- - departments (SELECT)
-- - programs (SELECT)
-- - roles (SELECT)
-- No changes needed for these.

-- ============================================================================
-- PART 5: VERIFY SERVICE ROLE POLICIES (keep these as-is)
-- ============================================================================
-- These are properly scoped to service_role:
-- - admin_notifications INSERT
-- - alert_transition_suggestions INSERT
-- - application_insights INSERT
-- - email_consent_audit INSERT
-- - email_queue INSERT
-- - email_webhook_events ALL
-- - notification_audit INSERT
-- - notification_events ALL
-- - notifications INSERT
-- No changes needed for these.

-- ============================================================================
-- PART 6: REVIEW PUBLIC READ POLICIES (may be intentional)
-- ============================================================================
-- These may be intentional for directory features:
-- - mentees SELECT
-- - mentor_profiles SELECT
-- - mentors ALL
-- - mentorships SELECT
-- - profile_achievements SELECT
-- - profile_degrees SELECT
-- No changes in this migration - requires product decision on whether these should be public.

-- ============================================================================
-- VALIDATION QUERIES (run after migration)
-- ============================================================================

-- Verify no vulnerable policies remain (excluding reference data):
/*
SELECT COUNT(*) as vulnerable_policies_remaining
FROM pg_policies 
WHERE (qual = 'true' OR with_check = 'true')
AND tablename NOT IN ('roles', 'achievements', 'programs', 'departments', 'degrees', 'degree_programs')
AND roles NOT IN ('{service_role}', '{postgres}');
-- Expected: 0
*/

-- Verify service role can still insert rankings:
/*
SET LOCAL role TO service_role;
INSERT INTO applicant_rankings (job_id, applicant_id, ranking_score, created_by)
VALUES (test_job_id, test_applicant_id, 5, test_user_id);
-- Expected: Success
*/

-- Verify regular user cannot insert other user's rankings:
/*
SET LOCAL role TO authenticated;
INSERT INTO applicant_rankings (job_id, applicant_id, ranking_score, created_by)
VALUES (test_job_id, other_user_id, 5, other_user_id);
-- Expected: Permission denied
*/
