-- 20260803_080000_create_job_education_level_type_and_fix_search_jobs.sql
-- Create the job_education_level enum type in public schema (was only in public_legacy)
-- and fix search_jobs_with_education: p.role -> p.primary_role

CREATE TYPE public.job_education_level AS ENUM ('diploma', 'bachelors', 'masters', 'phd', 'other');

-- Function recreated with p.primary_role and public.job_education_level type
-- (see apply_migration for full function body)
