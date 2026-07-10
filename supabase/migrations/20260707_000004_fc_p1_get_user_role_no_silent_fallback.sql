-- ============================================================================
-- FC-P1: Fix get_user_role() silent NULL→'alumni' fallback
-- Finding: #4
-- Risk: New users with NULL role silently get 'alumni' permissions
-- Note: profiles.role is NOT NULL DEFAULT 'alumni', so the NULL branch is
--       dead code in practice. But the fallback is a safety risk if the
--       constraint is ever relaxed. Return NULL instead of granting 'alumni'.
-- Safety: Low risk. The NULL branch should never execute due to NOT NULL
--         constraint. Callers that don't handle NULL would break, which is
--         the correct behavior (fail closed, not fail open).
-- ============================================================================

BEGIN;

CREATE OR REPLACE FUNCTION public.get_user_role(p_user_id uuid)
RETURNS text
LANGUAGE sql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
  SELECT
    CASE
      WHEN is_admin IS TRUE THEN 'admin'
      WHEN role IS NULL THEN NULL
      WHEN role::text = 'user' THEN 'alumni'
      ELSE role::text
    END
  FROM public.profiles
  WHERE id = p_user_id
$$;

COMMENT ON FUNCTION public.get_user_role(uuid) IS
  'Returns user role. FC-P1 fix: NULL role returns NULL instead of silently defaulting to alumni. Fail-closed behavior.';

COMMIT;
