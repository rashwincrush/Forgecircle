-- P0 Fix: Add RLS policies to mentorship_requests
-- Date: 2026-06-14
-- Issue: RLS was enabled but no positive SELECT/UPDATE policies existed,
--         meaning only blocking policies for blocked users were present.
-- Risk: Any authenticated user could potentially view/update all requests.

-- Ensure RLS is enabled
ALTER TABLE mentorship_requests ENABLE ROW LEVEL SECURITY;

-- Allow parties (mentor, mentee) and admins to SELECT their own requests
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname = 'public'
      AND tablename = 'mentorship_requests'
      AND policyname = 'mentorship_requests_parties_select'
  ) THEN
    CREATE POLICY "mentorship_requests_parties_select"
      ON public.mentorship_requests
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

-- Allow parties and admins to UPDATE their own requests
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname = 'public'
      AND tablename = 'mentorship_requests'
      AND policyname = 'mentorship_requests_parties_update'
  ) THEN
    CREATE POLICY "mentorship_requests_parties_update"
      ON public.mentorship_requests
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

-- Allow mentees to INSERT new requests
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname = 'public'
      AND tablename = 'mentorship_requests'
      AND policyname = 'mentorship_requests_mentee_insert'
  ) THEN
    CREATE POLICY "mentorship_requests_mentee_insert"
      ON public.mentorship_requests
      FOR INSERT
      TO authenticated
      WITH CHECK (
        mentee_id = auth.uid()
        AND NOT public.is_user_blocked(auth.uid())
      );
  END IF;
END
$$;

-- Prevent deletes (soft delete only via RPC)
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname = 'public'
      AND tablename = 'mentorship_requests'
      AND policyname = 'mentorship_requests_no_delete'
  ) THEN
    CREATE POLICY "mentorship_requests_no_delete"
      ON public.mentorship_requests
      FOR DELETE
      TO authenticated
      USING (false);
  END IF;
END
$$;
