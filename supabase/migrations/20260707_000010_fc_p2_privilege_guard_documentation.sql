-- ============================================================================
-- FC-P2: Document the hardcoded privileged columns array maintenance requirement
-- Finding: #14
-- Risk: The enforce_profile_privilege_guard() trigger uses a hardcoded array
--        of 38 privileged columns. New privileged columns added to profiles
--        must be manually added to this array or they won't be protected.
-- Fix: Add a COMMENT documenting the maintenance requirement. No logic change.
-- Safety: Zero risk. Only adds metadata.
-- ============================================================================

BEGIN;

COMMENT ON FUNCTION public.enforce_profile_privilege_guard() IS
  'Privilege escalation guard trigger. Checks that non-admin users cannot modify privileged columns on profiles. MAINTENANCE: The v_privileged_cols array is hardcoded. When adding a new privileged column to the profiles table, you MUST also add it to this array or it will not be protected. Last updated: 2026-07-07 (38 columns).';

COMMIT;
