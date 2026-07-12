-- ============================================================================
-- Migration: fc_p1_missing_indexes
-- Purpose:  Add missing indexes on high-query columns that are frequently
--           filtered but currently lack indexes, plus trigram indexes for
--           search fields.
-- Date:     2026-07-13
-- Schema:   public
-- ============================================================================
--
-- Column verification (against 20241207_000000_baseline_schema.sql):
--   jobs.approval_status            -> line 11049  (approval_status enum)
--   jobs.title                      -> line 11020  (text)
--   profiles.approval_status        -> line 2711   (profile_approval_status enum)
--   profiles.first_name             -> line 2618   (text)
--   profiles.last_name              -> line 2619   (text)
--   notifications.is_read           -> line 18955  (boolean)
--   notifications.created_at        -> line 18956  (timestamptz)
--   group_posts.group_id            -> line 43172  (uuid)
--   group_posts.created_at          -> line 43176  (timestamptz)
--   job_applications.status         -> line 22749  (text)
--   job_applications.created_at     -> line 22750  (timestamptz)
--
-- IMPORTANT — pre-existing index name conflicts (from baseline schema):
--   1. idx_profiles_approval_status  ALREADY EXISTS (line 52189) on (approval_status).
--      Same definition -> CREATE INDEX IF NOT EXISTS will skip harmlessly.
--   2. idx_notifications_unread      ALREADY EXISTS (line 51930) as a PARTIAL index
--      on (recipient_id, is_read) WHERE is_read = false.
--      The requested composite (is_read, created_at DESC) will NOT be created
--      because the name is already taken. Consider renaming if the composite
--      index is required.
--   3. idx_job_applications_status   ALREADY EXISTS (line 50768) on (status) only.
--      The requested composite (status, created_at DESC) will NOT be created
--      because the name is already taken. Consider renaming if the composite
--      index is required.
--
-- pg_trgm extension is already enabled in the baseline schema (line 36).
-- ============================================================================

BEGIN;

-- ---------------------------------------------------------------------------
-- 1. Single-column indexes on frequently-filtered approval/status columns
-- ---------------------------------------------------------------------------

-- jobs.approval_status — frequently filtered in job listings
CREATE INDEX IF NOT EXISTS idx_jobs_approval_status
  ON public.jobs (approval_status);

-- profiles.approval_status — directory queries filter on this
-- NOTE: An index with this name already exists in the baseline schema on
--       (approval_status). IF NOT EXISTS will skip creation harmlessly.
CREATE INDEX IF NOT EXISTS idx_profiles_approval_status
  ON public.profiles (approval_status);

-- ---------------------------------------------------------------------------
-- 2. Composite indexes for list/dashboard queries
-- ---------------------------------------------------------------------------

-- notifications.is_read + created_at — notification list queries
-- Renamed from idx_notifications_unread to avoid conflict with baseline partial index
CREATE INDEX IF NOT EXISTS idx_notifications_read_created
  ON public.notifications (is_read, created_at DESC);

-- group_posts.group_id + created_at — timeline queries
CREATE INDEX IF NOT EXISTS idx_group_posts_timeline
  ON public.group_posts (group_id, created_at DESC);

-- job_applications.status + created_at — application dashboard queries
-- Renamed from idx_job_applications_status to avoid conflict with baseline single-column index
CREATE INDEX IF NOT EXISTS idx_job_applications_status_created
  ON public.job_applications (status, created_at DESC);

-- ---------------------------------------------------------------------------
-- 3. Trigram (GIN) indexes for ILIKE / similarity search fields
--    pg_trgm extension is already installed (baseline schema line 36).
-- ---------------------------------------------------------------------------

CREATE INDEX IF NOT EXISTS idx_profiles_name_trgm
  ON public.profiles USING gin (first_name gin_trgm_ops);

CREATE INDEX IF NOT EXISTS idx_profiles_last_name_trgm
  ON public.profiles USING gin (last_name gin_trgm_ops);

CREATE INDEX IF NOT EXISTS idx_jobs_title_trgm
  ON public.jobs USING gin (title gin_trgm_ops);

COMMIT;
