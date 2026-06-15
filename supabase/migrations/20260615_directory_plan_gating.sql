-- Migration: Directory Plan/Tier Gating
-- Date: 2026-06-15
-- Purpose: Feature flags for tiered directory access.

-- ============================================================================
-- 1. DIRECTORY FEATURE FLAGS
-- ============================================================================

BEGIN;

INSERT INTO public.feature_flags (key, enabled, description) VALUES
  ('directory_advanced_filters', false, 'Enables skills, industry, and advanced filter columns in directory search'),
  ('directory_csv_export', false, 'Enables CSV export of directory results for admins and approved users'),
  ('directory_profile_analytics', false, 'Enables "who viewed my profile" and engagement metrics'),
  ('directory_saved_searches', false, 'Enables saving and bookmarking directory filter combinations'),
  ('directory_bulk_messaging', false, 'Enables sending messages to filtered groups of alumni')
ON CONFLICT (key) DO NOTHING;

COMMIT;

-- ============================================================================
-- 2. PLAN CHECK RPC (for frontend gating)
-- ============================================================================

CREATE OR REPLACE FUNCTION public.get_directory_plan_features()
RETURNS TABLE(feature_key text, enabled boolean)
LANGUAGE sql
SECURITY DEFINER
SET search_path TO 'public'
AS $$
  SELECT key::text, enabled
  FROM public.feature_flags
  WHERE key LIKE 'directory_%';
$$;

-- ============================================================================
-- 3. GRANTS
-- ============================================================================

REVOKE EXECUTE ON FUNCTION public.get_directory_plan_features() FROM anon;
GRANT EXECUTE ON FUNCTION public.get_directory_plan_features() TO authenticated;
