-- P0 Fix: Add RLS policies to mentorship_relationships
-- Date: 2026-06-14
-- Issue: Zero RLS policies were found in migrations for this core table.
-- Risk: Any authenticated user could potentially view/update all relationships.

-- Ensure RLS is enabled
ALTER TABLE mentorship_relationships ENABLE ROW LEVEL SECURITY;

-- Allow parties (mentor, mentee) and admins to SELECT their own relationships
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname = 'public'
      AND tablename = 'mentorship_relationships'
      AND policyname = 'mentorship_relationships_parties_select'
  ) THEN
    CREATE POLICY "mentorship_relationships_parties_select"
      ON public.mentorship_relationships
      FOR SELECT
      TO authenticated
      USING (
        mentor_id = auth.uid()
        OR mentee_id = auth.uid()
        OR public.is_site_admin()
      );
  END IF;
END
$$;

-- Allow parties and admins to UPDATE their own relationships
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname = 'public'
      AND tablename = 'mentorship_relationships'
      AND policyname = 'mentorship_relationships_parties_update'
  ) THEN
    CREATE POLICY "mentorship_relationships_parties_update"
      ON public.mentorship_relationships
      FOR UPDATE
      TO authenticated
      USING (
        mentor_id = auth.uid()
        OR mentee_id = auth.uid()
        OR public.is_site_admin()
      )
      WITH CHECK (
        mentor_id = auth.uid()
        OR mentee_id = auth.uid()
        OR public.is_site_admin()
      );
  END IF;
END
$$;

-- Allow system/triggers to INSERT (relationship creation on accept)
-- The actual insert is done via SECURITY DEFINER RPCs, but we need a policy
-- that allows the RPC to function.
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname = 'public'
      AND tablename = 'mentorship_relationships'
      AND policyname = 'mentorship_relationships_system_insert'
  ) THEN
    CREATE POLICY "mentorship_relationships_system_insert"
      ON public.mentorship_relationships
      FOR INSERT
      TO authenticated
      WITH CHECK (true);
  END IF;
END
$$;

-- Prevent deletes (end relationship via RPC only)
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname = 'public'
      AND tablename = 'mentorship_relationships'
      AND policyname = 'mentorship_relationships_no_delete'
  ) THEN
    CREATE POLICY "mentorship_relationships_no_delete"
      ON public.mentorship_relationships
      FOR DELETE
      TO authenticated
      USING (false);
  END IF;
END
$$;
