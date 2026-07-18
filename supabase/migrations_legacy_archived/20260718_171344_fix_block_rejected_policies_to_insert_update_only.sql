-- ============================================================
-- FIX: Convert block_rejected_on_* FOR ALL policies to INSERT/UPDATE only
-- These FOR ALL policies have USING (NOT app_profile_is_rejected()) which
-- evaluates to TRUE for non-rejected users, bypassing tenant isolation on SELECT.
-- Fix: Drop FOR ALL, create INSERT + UPDATE only.
-- ============================================================

DO $$
DECLARE
  r record;
BEGIN
  FOR r IN
    SELECT tablename, policyname
    FROM pg_policies
    WHERE schemaname = 'public'
    AND cmd = 'ALL'
    AND policyname LIKE 'block_rejected_on_%'
  LOOP
    -- Drop the FOR ALL policy
    EXECUTE format('DROP POLICY IF EXISTS %I ON public.%I', r.policyname, r.tablename);
    -- Recreate as INSERT only (WITH CHECK)
    EXECUTE format(
      'CREATE POLICY %I ON public.%I FOR INSERT TO authenticated WITH CHECK (NOT public.app_profile_is_rejected())',
      r.policyname || '_insert', r.tablename
    );
    -- Recreate as UPDATE only (USING + WITH CHECK)
    EXECUTE format(
      'CREATE POLICY %I ON public.%I FOR UPDATE TO authenticated USING (NOT public.app_profile_is_rejected()) WITH CHECK (NOT public.app_profile_is_rejected())',
      r.policyname || '_update', r.tablename
    );
  END LOOP;
END $$;
