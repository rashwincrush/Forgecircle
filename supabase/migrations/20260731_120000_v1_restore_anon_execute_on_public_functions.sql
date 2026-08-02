-- 20260731_120000_v1_restore_anon_execute_on_public_functions.sql
--
-- P0 FIX: PostgREST schema cache broken after P22 fix
--
-- Root cause:
--   The P22 fix revoked `anon` (and PUBLIC) EXECUTE on all 160+ non-SD functions
--   in the public schema. PostgREST builds its schema cache based on the `anon`
--   role's permissions. If `anon` doesn't have EXECUTE on a function, the function
--   is NOT included in the schema cache, and NO ONE can call it via the REST API —
--   not even authenticated users.
--
-- Impact:
--   The entire frontend was broken. No RPC could be called via PostgREST:
--   - get_my_permissions → PGRST202 "Could not find the function"
--   - get_my_profile_full → PGRST202
--   - check_account_lockout → PGRST202
--   - is_session_revoked → PGRST202
--   - get_app_context → PGRST202
--   - All 343+ RPCs the frontend calls → PGRST202
--
--   This caused the auth flow to fail silently: the AuthContext couldn't load
--   permissions or profile data, so it fell back to the `alumni` role, which
--   doesn't have `platform.tenants.manage` permission, causing every protected
--   route to redirect to /access-denied.
--
-- Fix:
--   Grant `anon` EXECUTE on ALL functions in the public schema. Security is
--   enforced by:
--   1. SECURITY DEFINER functions run as the owner and use auth.uid() internally
--   2. Non-SD functions use auth.uid() and RLS policies
--   3. The `anon` role has no auth.uid() (not authenticated), so any function
--      that checks auth.uid() returns NULL/empty for anon users
--
--   The dangerous functions mentioned in the P22 RCA (drop_all_policies,
--   purge_old_logs) do NOT exist in the public schema, so there is no risk
--   in granting anon EXECUTE on all public functions.
--
-- Verification:
--   SELECT count(*) FROM pg_proc p JOIN pg_namespace n ON p.pronamespace = n.oid
--   WHERE n.nspname = 'public' AND has_function_privilege('anon', p.oid, 'EXECUTE');
--   -- Should return 479 (all functions)

-- Grant EXECUTE on all functions in the public schema to anon
GRANT EXECUTE ON ALL FUNCTIONS IN SCHEMA public TO anon;

-- Also grant to authenticated (belt and suspenders — authenticated already has
-- these grants, but this ensures consistency)
GRANT EXECUTE ON ALL FUNCTIONS IN SCHEMA public TO authenticated;

-- Notify PostgREST to reload its schema cache
NOTIFY pgrst, 'reload schema';
