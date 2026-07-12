-- FC-UI-11R: Enforce mentor_visibility_consent at the data-access layer
-- Additive only — adds SELECT policies, does not modify existing INSERT/UPDATE policies
-- Applied via Supabase MCP apply_migration on 2026-07-14

-- 1. Self-read: student can always read their own mentee profile
CREATE POLICY "Allow users to read their own mentee profile"
  ON public.mentee_profiles
  FOR SELECT
  USING (user_id = auth.uid());

-- 2. Admin read: admins can read all mentee profiles (existing admin pattern)
CREATE POLICY "Admins can read all mentee profiles"
  ON public.mentee_profiles
  FOR SELECT
  USING (public.is_user_admin(auth.uid()));

-- 3. Mentor read with consent: a mentor can read a mentee's profile only when
--    a) mentor_visibility_consent = true, AND
--    b) there is an active mentorship relationship OR a pending request between them
--    This ensures consent-gated access for approved mentors only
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
