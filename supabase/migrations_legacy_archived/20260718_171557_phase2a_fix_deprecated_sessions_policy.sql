-- Fix: drop and recreate the conflicting policy
DROP POLICY IF EXISTS prevent_inserts_on_deprecated_sessions ON public.mentorship_sessions;

CREATE POLICY prevent_inserts_on_deprecated_sessions ON public.mentorship_sessions
  FOR INSERT TO authenticated
  WITH CHECK (false);

-- Verify all groups policies
SELECT tablename, policyname, cmd FROM pg_policies
WHERE schemaname = 'public' AND tablename = 'groups'
ORDER BY cmd, policyname;
