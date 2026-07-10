-- ============================================================================
-- ROLLBACK: FC-P0 is_user_blocked hardening
-- Reverts to original definition that only checks is_active
-- ============================================================================

BEGIN;

CREATE OR REPLACE FUNCTION public.is_user_blocked(uid uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
  SELECT COALESCE(NOT is_active, false)
  FROM profiles
  WHERE id = uid;
$$;

COMMIT;
