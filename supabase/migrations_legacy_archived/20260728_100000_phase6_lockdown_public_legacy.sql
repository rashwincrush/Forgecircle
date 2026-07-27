-- =============================================================================
-- Phase 6 — Lockdown public_legacy (rollback schema)
-- =============================================================================
-- PURPOSE:
--   After the SSOT cutover (Phase 5), the old `public` schema was renamed to
--   `public_legacy` and retained as a rollback path. It still carried all the
--   original app-role grants (anon + authenticated) from before the cutover,
--   which is a security exposure: anon/authenticated could still read/modify
--   legacy tables even though the live app surface is now `public`.
--
--   This migration revokes ALL privileges from anon, authenticated, and PUBLIC
--   on every object in public_legacy (schema, tables, sequences, functions).
--   service_role RETAINS access so the rollback path remains usable by the
--   server-side service role only.
--
-- REVERSIBLE:
--   To undo (re-expose legacy for rollback execution), re-grant:
--     GRANT USAGE ON SCHEMA public_legacy TO authenticated;
--     GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public_legacy TO authenticated;
--     GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA public_legacy TO authenticated;
--   (anon should NOT be re-granted — anon never needs legacy access.)
--
-- APPLIED: 2026-07-28 via Supabase MCP apply_migration
-- =============================================================================

-- 1. Revoke schema-level access (USAGE + CREATE) from app roles
REVOKE USAGE ON SCHEMA public_legacy FROM anon, authenticated, PUBLIC;
REVOKE CREATE ON SCHEMA public_legacy FROM anon, authenticated, PUBLIC;

-- 2. Revoke ALL table privileges from app roles (keep service_role)
DO $$
DECLARE r record;
BEGIN
  FOR r IN SELECT tablename FROM pg_tables WHERE schemaname = 'public_legacy' LOOP
    EXECUTE format('REVOKE ALL PRIVILEGES ON TABLE public_legacy.%I FROM anon, authenticated, PUBLIC', r.tablename);
  END LOOP;
END $$;

-- 3. Revoke ALL sequence privileges from app roles
DO $$
DECLARE r record;
BEGIN
  FOR r IN SELECT sequence_name FROM information_schema.sequences WHERE sequence_schema = 'public_legacy' LOOP
    EXECUTE format('REVOKE ALL PRIVILEGES ON SEQUENCE public_legacy.%I FROM anon, authenticated, PUBLIC', r.sequence_name);
  END LOOP;
END $$;

-- 4. Revoke ALL function privileges from app roles
DO $$
DECLARE r record;
BEGIN
  FOR r IN SELECT p.oid FROM pg_proc p JOIN pg_namespace n ON p.pronamespace = n.oid
           WHERE n.nspname = 'public_legacy' AND p.prokind = 'f' LOOP
    EXECUTE format('REVOKE ALL PRIVILEGES ON FUNCTION %s FROM anon, authenticated, PUBLIC', r.oid::regprocedure);
  END LOOP;
END $$;

-- 5. Re-assert default privileges do not leak into public_legacy for app roles
ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public_legacy
  REVOKE ALL ON TABLES FROM anon, authenticated, PUBLIC;
ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public_legacy
  REVOKE ALL ON SEQUENCES FROM anon, authenticated, PUBLIC;
ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public_legacy
  REVOKE EXECUTE ON FUNCTIONS FROM anon, authenticated, PUBLIC;
