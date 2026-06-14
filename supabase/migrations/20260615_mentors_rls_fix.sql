-- P2 Fix: Add RLS policies to mentors table
-- Date: 2026-06-14
-- Issue: RLS was enabled but no explicit policies found for INSERT/UPDATE/DELETE.
-- Risk: Any authenticated user might create/update mentor profiles.

-- Ensure RLS is enabled
ALTER TABLE mentors ENABLE ROW LEVEL SECURITY;

-- Allow users to SELECT their own mentor profile or approved public profiles
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname = 'public'
      AND tablename = 'mentors'
      AND policyname = 'mentors_parties_select'
  ) THEN
    CREATE POLICY "mentors_parties_select"
      ON public.mentors
      FOR SELECT
      TO authenticated
      USING (
        user_id = auth.uid()
        OR public.is_site_admin()
        OR status = 'approved'
      );
  END IF;
END
$$;

-- Allow users to INSERT their own mentor profile (defense-in-depth with function guard)
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname = 'public'
      AND tablename = 'mentors'
      AND policyname = 'mentors_self_insert'
  ) THEN
    CREATE POLICY "mentors_self_insert"
      ON public.mentors
      FOR INSERT
      TO authenticated
      WITH CHECK (user_id = auth.uid());
  END IF;
END
$$;

-- Allow users to UPDATE their own mentor profile (but NOT status — admin only)
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname = 'public'
      AND tablename = 'mentors'
      AND policyname = 'mentors_self_update'
  ) THEN
    CREATE POLICY "mentors_self_update"
      ON public.mentors
      FOR UPDATE
      TO authenticated
      USING (user_id = auth.uid())
      WITH CHECK (user_id = auth.uid());
  END IF;
END
$$;

-- Prevent non-admins from updating status column
-- PostgreSQL does not support FOR COLUMN in RLS, so we use a trigger.
CREATE OR REPLACE FUNCTION public.mentors_enforce_status_admin_only()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  IF NEW.status IS DISTINCT FROM OLD.status THEN
    IF NOT public.is_site_admin() THEN
      RAISE EXCEPTION 'Only admins can update mentor status'
        USING ERRCODE = 'insufficient_privilege';
    END IF;
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS mentors_status_guard ON public.mentors;
CREATE TRIGGER mentors_status_guard
  BEFORE UPDATE ON public.mentors
  FOR EACH ROW
  EXECUTE FUNCTION public.mentors_enforce_status_admin_only();

-- Prevent deletes (admin handles status changes, not deletion)
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname = 'public'
      AND tablename = 'mentors'
      AND policyname = 'mentors_no_delete'
  ) THEN
    CREATE POLICY "mentors_no_delete"
      ON public.mentors
      FOR DELETE
      TO authenticated
      USING (false);
  END IF;
END
$$;
