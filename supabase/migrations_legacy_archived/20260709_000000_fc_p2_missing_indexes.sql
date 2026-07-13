-- ============================================================================
-- FC P2: Add missing indexes for frequently queried columns in RLS policies
-- ============================================================================
--
-- These columns are frequently filtered in RLS policies and API queries but
-- lack dedicated indexes, causing full table scans on large datasets.
--
-- Safe to run on: local development, staging, production.
-- Idempotent: uses IF NOT EXISTS guards.
--
-- ============================================================================

BEGIN;

-- profiles.role — filtered in nearly every RLS policy that checks user role
CREATE INDEX IF NOT EXISTS idx_profiles_role ON public.profiles(role);

-- profiles.approval_status — filtered in directory, admin, and onboarding queries
CREATE INDEX IF NOT EXISTS idx_profiles_approval_status ON public.profiles(approval_status);

-- profiles.is_active — filtered in soft-delete and visibility checks
CREATE INDEX IF NOT EXISTS idx_profiles_is_active ON public.profiles(is_active);

-- jobs.status — filtered in job listing and admin queries
CREATE INDEX IF NOT EXISTS idx_jobs_status ON public.jobs(status);

COMMIT;
