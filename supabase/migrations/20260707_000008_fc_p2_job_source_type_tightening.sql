-- ============================================================================
-- FC-P2: Tighten job source_type generated column to ignore empty strings
-- Finding: #12
-- Risk: COALESCE(apply_url, application_url, external_url) treats empty
--        strings as non-null, so a job with apply_url='' is classified as
--        'quick_link' (external) instead of 'in_app'.
-- Fix: Use NULLIF to convert empty strings to NULL before COALESCE.
-- Safety: Dropping and re-adding a STORED generated column is safe — it
--         recomputes from existing data. No data loss.
-- ============================================================================

BEGIN;

-- 1. Drop the existing generated column
ALTER TABLE public.jobs DROP COLUMN IF EXISTS source_type;

-- 2. Re-add with tightened logic (empty strings treated as NULL)
ALTER TABLE public.jobs ADD COLUMN source_type text GENERATED ALWAYS AS (
  CASE
    WHEN (
      COALESCE(
        NULLIF(TRIM(apply_url), ''),
        NULLIF(TRIM(application_url), ''),
        NULLIF(TRIM(external_url), '')
      ) IS NOT NULL
    ) THEN 'quick_link'
    ELSE 'in_app'
  END
) STORED;

COMMIT;
