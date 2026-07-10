-- ============================================================================
-- ROLLBACK: FC-P2 job source_type tightening
-- Reverts to original COALESCE without NULLIF
-- ============================================================================

BEGIN;

ALTER TABLE public.jobs DROP COLUMN IF EXISTS source_type;

ALTER TABLE public.jobs ADD COLUMN source_type text GENERATED ALWAYS AS (
  CASE
    WHEN (COALESCE(apply_url, application_url, external_url) IS NOT NULL) THEN 'quick_link'
    ELSE 'in_app'
  END
) STORED;

COMMIT;
