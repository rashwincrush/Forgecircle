-- ============================================================================
-- FC-UI-11R: Mentee Profile Consent Enforcement (RLS)
--
-- Adds SELECT policies to mentee_profiles so that:
--   1. A student can always read their own mentee profile
--   2. Admins/super-admins can read all mentee profiles (existing admin pattern)
--   3. A mentor can read a mentee's profile only when:
--        a) mentor_visibility_consent = true, AND
--        b) there is an active mentorship relationship OR a pending request
--           between the mentor and the mentee
--
-- Pre-migration state:
--   RLS was enabled on mentee_profiles but no SELECT policy existed.
--   PostgreSQL denies rows by default when RLS is enabled with no matching
--   policy, so authenticated users (including students reading their own
--   profile and admins) were blocked.  This migration models the access
--   deliberately and testably.
--
-- Idempotent: uses DROP POLICY IF EXISTS before CREATE POLICY so the file
-- can be replayed on a fresh local reset or on a database that already has
-- the policies applied via MCP.
-- ============================================================================

-- 1. Self-read: student can always read their own mentee profile
DROP POLICY IF EXISTS "Allow users to read their own mentee profile" ON public.mentee_profiles;
CREATE POLICY "Allow users to read their own mentee profile"
  ON public.mentee_profiles
  FOR SELECT
  USING (user_id = auth.uid());

-- 2. Admin read: admins can read all mentee profiles (existing admin pattern)
DROP POLICY IF EXISTS "Admins can read all mentee profiles" ON public.mentee_profiles;
CREATE POLICY "Admins can read all mentee profiles"
  ON public.mentee_profiles
  FOR SELECT
  USING (public.is_user_admin(auth.uid()));

-- 3. Mentor read with consent: a mentor can read a mentee's profile only when
--    a) mentor_visibility_consent = true, AND
--    b) there is an active mentorship relationship OR a pending request between them
DROP POLICY IF EXISTS "Mentors can read consented mentee profiles" ON public.mentee_profiles;
CREATE POLICY "Mentors can read consented mentee profiles"
  ON public.mentee_profiles
  FOR SELECT
  USING (
    mentor_visibility_consent = true
    AND EXISTS (
      SELECT 1 FROM public.mentorship_relationships rel
      WHERE rel.mentee_id = mentee_profiles.user_id
        AND rel.mentor_id = auth.uid()
        AND rel.status = 'active'
      UNION ALL
      SELECT 1 FROM public.mentorship_requests req
      WHERE req.mentee_id = mentee_profiles.user_id
        AND req.mentor_id = auth.uid()
        AND req.status = 'pending'
    )
  );
