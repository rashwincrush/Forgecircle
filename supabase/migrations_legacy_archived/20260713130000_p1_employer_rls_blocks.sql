-- P1 Fix: Add employer blocks to Directory and Events RLS policies
-- The spec demands employers cannot see Directory, Mentorship, or Contributions.
-- Frontend and route guards already block employers, but the DB layer was missing
-- these blocks (defense in depth). Groups access was intentionally granted via
-- FC-UI-12R, so we do NOT re-block groups here.

-- 1. Directory: Block employers from querying profiles table directly
-- The view directory_profiles_public already blocks employers, but the base
-- profiles table RLS did not. Add employer exclusion to profiles_select_directory.
DROP POLICY IF EXISTS "profiles_select_directory" ON public.profiles;
CREATE POLICY "profiles_select_directory"
  ON public.profiles
  FOR SELECT TO authenticated
  USING (
    id = auth.uid()
    OR (
      COALESCE(show_in_directory, true) = true
      AND COALESCE(is_deleted, false) = false
      AND COALESCE(is_active, true) = true
      AND (is_approved = true OR approval_status = 'approved')
      -- Employer block: employers cannot query the directory
      AND public.app_role_of(auth.uid()) <> 'employer'
    )
  );

-- 2. Events: Add employer block to public events SELECT
-- Employers can still see their own events (organizer_id = auth.uid())
-- but cannot see other public events.
DROP POLICY IF EXISTS "events_select_public_or_owned" ON public.events;
CREATE POLICY "events_select_public_or_owned"
  ON public.events
  FOR SELECT TO authenticated
  USING (
    -- Owner can always see their own events
    organizer_id = auth.uid()
    OR (
      -- Public approved events — but not for employers
      approval_status = 'approved'
      AND COALESCE(is_public, true)
      AND COALESCE(is_published, true)
      AND public.app_role_of(auth.uid()) <> 'employer'
    )
  );

COMMENT ON POLICY "profiles_select_directory" ON public.profiles IS
  'Directory access: own profile OR approved+active+visible profiles. Employers excluded (defense in depth).';
COMMENT ON POLICY "events_select_public_or_owned" ON public.events IS
  'Events: own events OR public approved events. Employers excluded from public events (defense in depth).';
