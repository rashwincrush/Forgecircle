-- =============================================================================
-- FC-P1: Consolidate duplicate admin SELECT policies on jobs table
-- =============================================================================
-- Root Cause: Two policies were created for admin SELECT on jobs:
--   1. "Admins can view all jobs" (baseline schema, line 57509)
--      USING ((EXISTS (SELECT 1 FROM profiles WHERE profiles.id = auth.uid() 
--              AND profiles.role = ANY (ARRAY['admin', 'super_admin']))))
--   2. "admin_select_all_jobs" (P0 batch, line 58331)
--      USING (public.fc_is_admin())
--
-- Both policies do the same thing (allow admins to view all jobs).
-- The second policy is newer and uses a cleaner function-based approach.
--
-- Fix: Drop the older policy. The newer one will continue to enforce access.
--
-- Verification:
--   SELECT policyname, cmd FROM pg_policies 
--   WHERE schemaname = 'public' AND tablename = 'jobs' 
--   AND cmd = 'SELECT' AND policyname LIKE '%admin%';
--   Expected: Only "admin_select_all_jobs" should appear
-- =============================================================================

DROP POLICY IF EXISTS "Admins can view all jobs" ON "public"."jobs";

-- Verify only one admin SELECT policy remains
-- SELECT policyname, cmd FROM pg_policies 
-- WHERE schemaname = 'public' AND tablename = 'jobs' 
-- AND cmd = 'SELECT' AND policyname LIKE '%admin%';
