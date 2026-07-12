-- ============================================================================
-- Rollback for: 20260713_110200_fc_p1_missing_indexes
-- Purpose:      Drop all indexes created by the forward migration.
-- Date:         2026-07-13
-- Schema:       public
-- ============================================================================
--
-- IMPORTANT:
--   Three index names in the forward migration already existed in the
--   baseline schema (idx_profiles_approval_status, idx_notifications_unread,
--   idx_job_applications_status). The forward migration used IF NOT EXISTS,
--   so those pre-existing indexes were NOT recreated by it.
--
--   This rollback uses IF EXISTS and will drop ANY index bearing these names,
--   including the pre-existing baseline ones. If you need to preserve the
--   original baseline indexes, remove the corresponding DROP statements
--   marked [BASELINE-PREEXISTING] below before running this rollback.
-- ============================================================================

BEGIN;

-- ---------------------------------------------------------------------------
-- 1. Single-column approval/status indexes
-- ---------------------------------------------------------------------------

-- [BASELINE-PREEXISTING] This name existed in baseline schema (line 52189).
-- Dropping it removes the original baseline index, not one created by the
-- forward migration. Remove this line if you want to keep the baseline index.
DROP INDEX IF EXISTS public.idx_profiles_approval_status;

-- Created by forward migration (did not exist in baseline).
DROP INDEX IF EXISTS public.idx_jobs_approval_status;

-- ---------------------------------------------------------------------------
-- 2. Composite indexes for list/dashboard queries
-- ---------------------------------------------------------------------------

-- Created by forward migration (renamed to avoid baseline conflict).
DROP INDEX IF EXISTS public.idx_notifications_read_created;

-- Created by forward migration (did not exist in baseline).
DROP INDEX IF EXISTS public.idx_group_posts_timeline;

-- Created by forward migration (renamed to avoid baseline conflict).
DROP INDEX IF EXISTS public.idx_job_applications_status_created;

-- ---------------------------------------------------------------------------
-- 3. Trigram (GIN) indexes for search fields
-- ---------------------------------------------------------------------------

DROP INDEX IF EXISTS public.idx_profiles_name_trgm;
DROP INDEX IF EXISTS public.idx_profiles_last_name_trgm;
DROP INDEX IF EXISTS public.idx_jobs_title_trgm;

COMMIT;
