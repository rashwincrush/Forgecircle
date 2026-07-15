-- FC-011 Fix: Add trigram GIN indexes for ILIKE directory search performance
-- Date: 2026-07-15
--
-- The directory search RPC (get_directory_profiles_secure) uses ILIKE '%term%'
-- across 10+ columns. Leading-wildcard ILIKE prevents btree index usage, causing
-- Seq Scans. pg_trgm GIN indexes enable fast trigram matching for ILIKE queries.
--
-- At current scale (82 profiles) the planner still prefers Seq Scan, but these
-- indexes will be used as the dataset grows, preventing performance degradation.
--
-- Applied via Supabase MCP on 2026-07-15. This file is the local tracking copy.

BEGIN;

-- Trigram GIN indexes on columns searched by get_directory_profiles_secure
CREATE INDEX IF NOT EXISTS idx_profiles_full_name_trgm ON public.profiles USING gin (full_name gin_trgm_ops);
CREATE INDEX IF NOT EXISTS idx_profiles_first_name_trgm ON public.profiles USING gin (first_name gin_trgm_ops);
CREATE INDEX IF NOT EXISTS idx_profiles_last_name_trgm ON public.profiles USING gin (last_name gin_trgm_ops);
CREATE INDEX IF NOT EXISTS idx_profiles_degree_program_trgm ON public.profiles USING gin (degree_program gin_trgm_ops);
CREATE INDEX IF NOT EXISTS idx_profiles_department_trgm ON public.profiles USING gin (department gin_trgm_ops);
CREATE INDEX IF NOT EXISTS idx_profiles_current_job_title_trgm ON public.profiles USING gin (current_job_title gin_trgm_ops);
CREATE INDEX IF NOT EXISTS idx_profiles_company_name_trgm ON public.profiles USING gin (company_name gin_trgm_ops);
CREATE INDEX IF NOT EXISTS idx_profiles_location_trgm ON public.profiles USING gin (location gin_trgm_ops);
CREATE INDEX IF NOT EXISTS idx_profiles_location_city_trgm ON public.profiles USING gin (location_city gin_trgm_ops);
CREATE INDEX IF NOT EXISTS idx_profiles_location_country_trgm ON public.profiles USING gin (location_country gin_trgm_ops);

COMMIT;
