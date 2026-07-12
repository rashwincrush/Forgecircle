-- ============================================================================
-- Rollback for Feature Registry (Founder Control Plane, Phase 1)
--
-- Reverses 20260710_000001_fc_p1_feature_registry.sql
-- Drops feature_role_permissions, feature_dependencies, feature_catalog
-- and the updated_at trigger function.
-- ============================================================================

-- Drop tables (order matters for FK constraints)
DROP TABLE IF EXISTS public.feature_role_permissions CASCADE;
DROP TABLE IF EXISTS public.feature_dependencies CASCADE;
DROP TABLE IF EXISTS public.feature_catalog CASCADE;

-- Drop the updated_at trigger function
DROP FUNCTION IF EXISTS public.trg_feature_catalog_updated_at() CASCADE;

-- Note: RLS policies are dropped automatically when their tables are dropped.
