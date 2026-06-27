-- ============================================================================
-- Legacy search_jobs_with_education overload cleanup
-- Date: 2026-06-27
-- Scope: Jobs, Placement Drives
--
-- Why this exists:
-- After the boundary migration (20260627_000000_fix_placement_job_portal_boundary.sql)
-- the active app-used overload of search_jobs_with_education is boundary-aware.
-- Three older overloads remain in the database from the original baseline schema
-- and do NOT enforce the placement boundary filter. They are not called by
-- current frontend/backend code, so they are dropped to remove the hygiene gap.
--
-- Active overload preserved:
--   search_jobs_with_education(
--     p_search_query text, p_sort_by text, p_sort_order text,
--     p_limit integer, p_offset integer, p_job_type text, p_experience_level text,
--     p_salary_min bigint, p_salary_max bigint, p_posted_since_days integer,
--     p_match_my_education boolean default true
--   ) returns jsonb
--
-- Dropped legacy overloads:
--   1. search_jobs_with_education() returns jsonb
--   2. search_jobs_with_education(p_filters jsonb) returns jsonb
--   3. search_jobs_with_education(p_match_education boolean, p_limit integer,
--      p_offset integer) returns setof jobs
--
-- Rollback: see discovery/20260627_SEARCH_JOBS_OVERLOAD_CLEANUP_ROLLBACK.sql
-- Apply package: see discovery/20260627_SEARCH_JOBS_OVERLOAD_CLEANUP_APPLY_PACKAGE.md
-- Verify: see discovery/20260627_SEARCH_JOBS_OVERLOAD_CLEANUP_VERIFY.sql
-- ============================================================================

-- Drop in dependency order: the zero-arg wrapper calls the jsonb overload,
-- so drop the wrapper first, then the jsonb overload, then the unrelated setof overload.
DROP FUNCTION IF EXISTS public.search_jobs_with_education();
DROP FUNCTION IF EXISTS public.search_jobs_with_education(p_filters jsonb);
DROP FUNCTION IF EXISTS public.search_jobs_with_education(p_match_education boolean, p_limit integer, p_offset integer);
