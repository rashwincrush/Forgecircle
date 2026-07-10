-- ============================================================================
-- FC-P0: Harden is_user_blocked() to check is_deleted and is_data_purged
-- Findings: #1, #6, #20
-- Risk: Soft-deleted users (is_deleted=true, is_active=true) bypass blocking
-- Impact: 18 RLS policies + multiple RPCs rely on this function
-- Safety: Additive only — only ADDS blocking conditions, never removes them
-- ============================================================================

BEGIN;

CREATE OR REPLACE FUNCTION public.is_user_blocked(uid uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
  SELECT COALESCE(
    (NOT COALESCE(is_active, true))
    OR COALESCE(is_deleted, false)
    OR COALESCE(is_data_purged, false),
    false
  )
  FROM public.profiles
  WHERE id = uid;
$$;

COMMENT ON FUNCTION public.is_user_blocked(uuid) IS
  'Returns true if user is blocked. Checks is_active=false OR is_deleted=true OR is_data_purged=true. FC-P0 hardening 2026-07-07.';

COMMIT;
