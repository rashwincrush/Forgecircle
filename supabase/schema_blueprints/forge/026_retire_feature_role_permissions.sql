-- 026_retire_feature_role_permissions.sql
-- Transform legacy public.feature_role_permissions rows into the canonical
-- forge.feature_permission_requirements model.
-- The live public.feature_role_permissions table is retained as a derived,
-- non-authoritative projection until Phase 5/6 cutover retirement.

SET search_path = forge, public, pg_temp;

-- -----------------------------------------------------------------------------
-- Migrate legacy rows into the canonical table
-- -----------------------------------------------------------------------------

INSERT INTO forge.feature_permission_requirements (
  feature_id,
  permission_id,
  action,
  created_at
)
SELECT
  fc.id,
  pc.id,
  'require',
  COALESCE(frp.created_at, now())
FROM public.feature_role_permissions frp
JOIN forge.feature_catalog fc ON fc.feature_key = frp.feature_key
JOIN forge.permission_catalog pc ON pc.name = frp.permission_key
ON CONFLICT (feature_id, permission_id, action) DO NOTHING;
