-- Migration: skills_gin_indexes
-- Purpose: Add GIN indexes on skills columns for fast array-overlap queries
-- Benefits:
--   1. Speeds up the skills overlap scoring in recommend_jobs_for_user and recommend_mentors_for_user RPCs
--   2. Enables server-side skills filtering on the jobs page (WHERE skills && ARRAY['React', ...])
--   3. Enables fast "find users with skill X" directory queries
-- Indexes:
--   idx_jobs_skills_gin: GIN on jobs.skills (text[]) — supports && and @> operators
--   idx_profiles_skills_gin: GIN on profiles.skills (jsonb) — supports @> operator
-- Security: Indexes are not security-sensitive (no RLS impact)

-- GIN index on jobs.skills (text[]) for array overlap/contains queries
CREATE INDEX IF NOT EXISTS idx_jobs_skills_gin
  ON public.jobs USING GIN (skills)
  WHERE skills IS NOT NULL;

-- GIN index on profiles.skills (jsonb) for jsonb contains queries
CREATE INDEX IF NOT EXISTS idx_profiles_skills_gin
  ON public.profiles USING GIN (skills jsonb_path_ops)
  WHERE skills IS NOT NULL AND skills != '[]'::jsonb;

-- Analyze tables to update planner statistics
ANALYZE public.jobs;
ANALYZE public.profiles;
