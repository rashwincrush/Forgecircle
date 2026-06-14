-- P0 Fix: Fix overly permissive RLS on mentorship_plans
-- Date: 2026-06-14
-- Issue: INSERT and UPDATE policies used WITH CHECK (true) / USING (true),
--         allowing ANY authenticated user to create/modify any plan.
-- Risk: Data injection, unauthorized plan creation for any mentor/mentee pair.

-- Ensure RLS is enabled
ALTER TABLE mentorship_plans ENABLE ROW LEVEL SECURITY;

-- Drop the overly permissive policies if they exist
DROP POLICY IF EXISTS "Edge functions insert mentorship plans" ON public.mentorship_plans;
DROP POLICY IF EXISTS "Edge functions update mentorship plans" ON public.mentorship_plans;

-- Restrict SELECT to parties and admin
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname = 'public'
      AND tablename = 'mentorship_plans'
      AND policyname = 'mentorship_plans_parties_select'
  ) THEN
    CREATE POLICY "mentorship_plans_parties_select"
      ON public.mentorship_plans
      FOR SELECT
      TO authenticated
      USING (
        auth.uid() = mentee_id
        OR auth.uid() = mentor_id
        OR public.is_site_admin()
      );
  END IF;
END
$$;

-- Restrict INSERT to parties and admin
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname = 'public'
      AND tablename = 'mentorship_plans'
      AND policyname = 'mentorship_plans_parties_insert'
  ) THEN
    CREATE POLICY "mentorship_plans_parties_insert"
      ON public.mentorship_plans
      FOR INSERT
      TO authenticated
      WITH CHECK (
        auth.uid() = mentee_id
        OR auth.uid() = mentor_id
        OR public.is_site_admin()
      );
  END IF;
END
$$;

-- Restrict UPDATE to parties and admin
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname = 'public'
      AND tablename = 'mentorship_plans'
      AND policyname = 'mentorship_plans_parties_update'
  ) THEN
    CREATE POLICY "mentorship_plans_parties_update"
      ON public.mentorship_plans
      FOR UPDATE
      TO authenticated
      USING (
        auth.uid() = mentee_id
        OR auth.uid() = mentor_id
        OR public.is_site_admin()
      )
      WITH CHECK (
        auth.uid() = mentee_id
        OR auth.uid() = mentor_id
        OR public.is_site_admin()
      );
  END IF;
END
$$;

-- Prevent deletes
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname = 'public'
      AND tablename = 'mentorship_plans'
      AND policyname = 'mentorship_plans_no_delete'
  ) THEN
    CREATE POLICY "mentorship_plans_no_delete"
      ON public.mentorship_plans
      FOR DELETE
      TO authenticated
      USING (false);
  END IF;
END
$$;
