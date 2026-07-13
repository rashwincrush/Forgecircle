-- Migration: Fix is_feature_enabled to fail-closed for missing flags.
-- Date: 2026-07-15
-- Scope: Wrap the scalar subquery so a missing key returns false instead of NULL.
-- Background: The original implementation returned NULL for missing keys because
-- a scalar SELECT with zero rows yields NULL, bypassing COALESCE. PL/pgSQL treats
-- NULL as false in "IF NOT ... THEN", so a missing flag would skip the disable
-- branch and leave the feature enabled (fail-open).

CREATE OR REPLACE FUNCTION public.is_feature_enabled(p_key TEXT) RETURNS BOOLEAN
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = 'public', 'pg_temp'
AS $$
  SELECT COALESCE((SELECT enabled FROM public.feature_flags WHERE key = p_key), false);
$$;

REVOKE EXECUTE ON FUNCTION public.is_feature_enabled(TEXT) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.is_feature_enabled(TEXT) TO authenticated, service_role;
