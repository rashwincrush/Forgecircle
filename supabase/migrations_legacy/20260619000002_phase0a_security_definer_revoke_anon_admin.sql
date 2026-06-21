-- ============================================================================
-- Phase 0A: SECURITY DEFINER Grant Audit — Revoke anon EXECUTE from admin RPCs
-- ============================================================================
-- Purpose: Remove overly broad anon EXECUTE grants from SECURITY DEFINER
-- functions that are clearly administrative. These functions are named
-- admin_*/super_admin_* and should never be callable by unauthenticated users.
--
-- This migration is idempotent and non-destructive. It only revokes; it does
-- not drop functions or affect authenticated/service_role grants.
--
-- Rollback: To restore, re-grant EXECUTE on each function to anon (not
-- recommended for admin functions).
-- ============================================================================

-- Helper function to safely revoke EXECUTE from anon for a given function signature.
-- This is idempotent: REVOKE ... IF EXISTS is not standard, so we wrap in a DO block.
DO $$
DECLARE
  r RECORD;
BEGIN
  FOR r IN
    SELECT n.nspname AS schema_name, p.proname AS function_name, pg_get_function_identity_arguments(p.oid) AS args
    FROM pg_proc p
    JOIN pg_namespace n ON n.oid = p.pronamespace
    WHERE p.prosecdef = true
      AND n.nspname = 'public'
      AND (
        p.proname LIKE 'admin_%'
        OR p.proname LIKE 'super_admin_%'
      )
      AND EXISTS (
        SELECT 1
        FROM information_schema.role_routine_grants g
        WHERE g.routine_schema = n.nspname
          AND g.routine_name = p.proname
          AND g.grantee = 'anon'
          AND g.privilege_type = 'EXECUTE'
      )
  LOOP
    EXECUTE format(
      'REVOKE EXECUTE ON FUNCTION %I.%I(%s) FROM anon;',
      r.schema_name, r.function_name, r.args
    );
  END LOOP;
END $$;

-- Also revoke from a few non-admin-named functions that are clearly internal
-- and should not be public (anon) callable. These are job/application mutation
-- helpers that are currently granted to anon but are not documented as public.
DO $$
DECLARE
  r RECORD;
BEGIN
  FOR r IN
    SELECT n.nspname AS schema_name, p.proname AS function_name, pg_get_function_identity_arguments(p.oid) AS args
    FROM pg_proc p
    JOIN pg_namespace n ON n.oid = p.pronamespace
    WHERE p.prosecdef = true
      AND n.nspname = 'public'
      AND p.proname IN (
        'approve_job',
        'archive_group',
        'auto_expire_offer_letters',
        'disable_job_secure',
        'expire_expired_offers',
        'execute_account_deletion',
        'claim_role'
      )
      AND EXISTS (
        SELECT 1
        FROM information_schema.role_routine_grants g
        WHERE g.routine_schema = n.nspname
          AND g.routine_name = p.proname
          AND g.grantee = 'anon'
          AND g.privilege_type = 'EXECUTE'
      )
  LOOP
    EXECUTE format(
      'REVOKE EXECUTE ON FUNCTION %I.%I(%s) FROM anon;',
      r.schema_name, r.function_name, r.args
    );
  END LOOP;
END $$;

-- ============================================================================
-- Remaining anon grants that are intentionally public are NOT revoked:
--   - get_jobs_public_v5, get_jobs_feed, get_job_details
--   - check_ip_rate_limit, cleanup_ip_rate_limits
--   - login/register/password reset helpers
--   - public read/analytics functions
-- These are gated by internal function logic and are intentionally public.
-- ============================================================================
