-- ============================================================================
-- Fix: get_feature_flags must return ALL module flags for Navigation gating
-- Branch: main
-- Date: 2026-06-10
-- Issue: RPC only returned payment flags, causing Navigation to hide all
--        modules (directory, events, jobs, groups, etc.) because their
--        corresponding feature flags were undefined/falsy.
-- ============================================================================

BEGIN;

-- Replace hardcoded subset with full table scan.
-- This is safe: the table only holds public boolean toggle flags.
CREATE OR REPLACE FUNCTION public.get_feature_flags()
RETURNS TABLE(key text, enabled boolean)
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT ff.key, ff.enabled
  FROM public.feature_flags ff;
$$;

-- Preserve least-privilege grants (matches 20260609_07 hardening)
REVOKE EXECUTE ON FUNCTION public.get_feature_flags() FROM PUBLIC;
REVOKE EXECUTE ON FUNCTION public.get_feature_flags() FROM anon;
GRANT EXECUTE ON FUNCTION public.get_feature_flags() TO authenticated;

COMMIT;
