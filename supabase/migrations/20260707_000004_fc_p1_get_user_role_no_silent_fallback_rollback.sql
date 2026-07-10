-- ============================================================================
-- ROLLBACK: FC-P1 get_user_role no silent fallback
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
      WHEN role IS NULL THEN 'alumni'
      WHEN role::text = 'user' THEN 'alumni'
      ELSE role::text
    END
  FROM public.profiles
  WHERE id = p_user_id
$$;

COMMIT;
