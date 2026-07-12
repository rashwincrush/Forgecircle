-- ============================================================================
-- FC-P8: Close SECURITY DEFINER RLS bypass on directory views
--
-- Finding: security advisor ERROR — directory_profiles_base, directory_profiles_public,
-- alumni_directory_public are SECURITY DEFINER views, meaning they run as the view
-- owner and bypass RLS on the underlying `profiles` table entirely.
--
-- Verified safe to fix:
--   - All frontend consumers are behind ProtectedRoute (authenticated only) — grep
--     confirmed no anon/unauthenticated route reads these views.
--   - `profiles` RLS for `authenticated` (profiles_select_directory, profiles_select_public)
--     already covers: own row + approved/visible/active profiles — a superset of what
--     these views filter to, so switching to invoker mode changes no visible behavior
--     for legitimate authenticated users.
--   - anon currently has full INSERT/SELECT/UPDATE/DELETE grants on all three views
--     with zero legitimate use (no anon route touches them) — pure excess privilege.
-- ============================================================================

ALTER VIEW public.directory_profiles_base SET (security_invoker = true);
ALTER VIEW public.directory_profiles_public SET (security_invoker = true);
ALTER VIEW public.alumni_directory_public SET (security_invoker = true);

-- Revoke all anon access (no legitimate consumer)
REVOKE ALL ON public.directory_profiles_base FROM anon;
REVOKE ALL ON public.directory_profiles_public FROM anon;
REVOKE ALL ON public.alumni_directory_public FROM anon;

-- Authenticated only needs SELECT (these are read-only projections, not writable views)
REVOKE INSERT, UPDATE, DELETE, TRUNCATE, REFERENCES, TRIGGER ON public.directory_profiles_base FROM authenticated;
REVOKE INSERT, UPDATE, DELETE, TRUNCATE, REFERENCES, TRIGGER ON public.directory_profiles_public FROM authenticated;
REVOKE INSERT, UPDATE, DELETE, TRUNCATE, REFERENCES, TRIGGER ON public.alumni_directory_public FROM authenticated;

COMMENT ON VIEW public.directory_profiles_base IS
  'Internal composition view for directory_profiles_public. security_invoker=true: RLS on profiles is enforced for the querying user. FC-P8.';
COMMENT ON VIEW public.directory_profiles_public IS
  'Public-facing directory projection, filtered to approved/active/visible profiles. security_invoker=true: RLS on profiles is enforced for the querying user. FC-P8.';
COMMENT ON VIEW public.alumni_directory_public IS
  'Public-facing alumni directory projection. security_invoker=true: RLS on profiles is enforced for the querying user. FC-P8.';
