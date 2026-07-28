-- ============================================================================
-- P2: Drop dead placement_stage column from job_applications
-- ============================================================================
-- Date:       2026-07-14
-- Author:     Devin (FADOS council-reviewed)
-- Status:     WRITTEN — NOT YET APPLIED (awaiting Ashwin approval)
--             DEPENDS ON: 20260714_000002_p1_placement_staff_consolidation.sql
--             (P1 fixes get_placement_drive_summary to use placement_status
--              before we drop the dead column)
-- Risk:       LOW — column is dead (no frontend reads it, no current RPC
--             uses it after P1 fix). CHECK constraint also dropped.
-- Pre-req:    P1 migration MUST be applied first.
-- ============================================================================
-- EVIDENCE:
--   * Frontend grep for 'placement_stage' in apps/web/src: 0 matches
--   * RPC grep: only get_placement_drive_summary referenced it (fixed in P1)
--   * Column has its own CHECK constraint: job_applications_placement_stage_check
--   * Canonical column is placement_status (used by all current RPCs)
-- ============================================================================

-- Drop the CHECK constraint first
ALTER TABLE public.job_applications
  DROP CONSTRAINT IF EXISTS job_applications_placement_stage_check;

-- Drop the dead column
ALTER TABLE public.job_applications
  DROP COLUMN IF EXISTS placement_stage;

-- ----------------------------------------------------------------------------
-- Verification (run manually after applying)
-- ----------------------------------------------------------------------------
-- Confirm column is gone:
-- SELECT column_name FROM information_schema.columns
-- WHERE table_schema = 'public' AND table_name = 'job_applications'
-- AND column_name = 'placement_stage';
-- -- Should return 0 rows
--
-- Confirm placement_status still exists:
-- SELECT column_name FROM information_schema.columns
-- WHERE table_schema = 'public' AND table_name = 'job_applications'
-- AND column_name = 'placement_status';
-- -- Should return 1 row
