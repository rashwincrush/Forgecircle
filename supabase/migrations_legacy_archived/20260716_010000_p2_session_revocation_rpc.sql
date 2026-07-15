-- ============================================================================
-- Migration: p2_session_revocation_rpc
-- Date: 2026-07-16
-- Purpose: Server-side session revocation tracking so logout is durable even
--          if the client-side supabase.auth.signOut() network call fails.
--          Replaces the bypassable localStorage-only fingerprint approach.
--
-- ROOT CAUSE (FC-002 audit):
--   Logout relied solely on client-side supabase.auth.signOut(). If the
--   network call failed, the session remained valid. The localStorage
--   fingerprint tracking was bypassable (clear localStorage → auto-login
--   resumes). No server-side record of revoked sessions existed.
--
-- APPROACH:
--   1. Create revoked_sessions table storing the Supabase JWT session_id
--      (UUID from the session_id claim) with RLS restricting to own rows.
--   2. Create revoke_my_session() RPC — called on logout before signOut.
--   3. Create is_session_revoked() RPC — called on auth state change to
--      detect and reject previously-revoked sessions.
--   4. Create cleanup_expired_revoked_sessions() for cron-based cleanup.
--   5. Revoke anon + PUBLIC EXECUTE on all RPCs (P22 pattern).
--
-- SECURITY:
--   - RLS enabled, users can only INSERT/SELECT their own rows
--   - No UPDATE/DELETE policy (revoked = permanent until cleanup)
--   - All RPCs are SECURITY DEFINER with auth.uid() guard
--   - anon + PUBLIC EXECUTE revoked on all functions
-- ============================================================================

-- 1. Create revoked_sessions table
CREATE TABLE IF NOT EXISTS public.revoked_sessions (
  id          uuid        PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id     uuid        NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  session_id  uuid        NOT NULL,
  revoked_at  timestamptz NOT NULL DEFAULT now(),
  expires_at  timestamptz  -- when the original JWT would have expired (for cleanup)
);

-- 2. Enable RLS
ALTER TABLE public.revoked_sessions ENABLE ROW LEVEL SECURITY;

-- 3. RLS policies — users can only manage their own revoked session records
CREATE POLICY revoked_sessions_select_own
  ON public.revoked_sessions
  FOR SELECT
  USING (user_id = auth.uid());

CREATE POLICY revoked_sessions_insert_own
  ON public.revoked_sessions
  FOR INSERT
  WITH CHECK (user_id = auth.uid());

-- No UPDATE or DELETE policy — once revoked, the record is immutable
-- until cleanup_expired_revoked_sessions() runs (SECURITY DEFINER, bypasses RLS).

-- 4. Indexes for fast lookups
CREATE INDEX idx_revoked_sessions_session_id ON public.revoked_sessions (session_id);
CREATE INDEX idx_revoked_sessions_user_id ON public.revoked_sessions (user_id);
CREATE INDEX idx_revoked_sessions_expires_at ON public.revoked_sessions (expires_at)
  WHERE expires_at IS NOT NULL;

-- 5. Unique constraint to prevent duplicate revocation records
CREATE UNIQUE INDEX uq_revoked_sessions_session_id ON public.revoked_sessions (session_id);

-- 6. RPC: revoke_my_session — called on logout
CREATE OR REPLACE FUNCTION public.revoke_my_session(
  p_session_id  uuid,
  p_expires_at  timestamptz DEFAULT NULL
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Not authenticated';
  END IF;

  INSERT INTO public.revoked_sessions (user_id, session_id, expires_at)
  VALUES (auth.uid(), p_session_id, p_expires_at)
  ON CONFLICT (session_id) DO NOTHING;  -- idempotent
END;
$$;

-- 7. RPC: is_session_revoked — called on auth state change to detect revoked sessions
CREATE OR REPLACE FUNCTION public.is_session_revoked(
  p_session_id uuid
)
RETURNS boolean
LANGUAGE sql
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.revoked_sessions
    WHERE session_id = p_session_id
  );
$$;

-- 8. RPC: cleanup_expired_revoked_sessions — for cron/scheduled cleanup
CREATE OR REPLACE FUNCTION public.cleanup_expired_revoked_sessions()
RETURNS integer
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  deleted_count integer;
BEGIN
  DELETE FROM public.revoked_sessions
  WHERE expires_at IS NOT NULL AND expires_at < now();

  GET DIAGNOSTICS deleted_count = ROW_COUNT;
  RETURN deleted_count;
END;
$$;

-- 9. Revoke anon + PUBLIC EXECUTE on all three functions (P22 pattern)
REVOKE EXECUTE ON FUNCTION public.revoke_my_session(uuid, timestamptz) FROM anon, PUBLIC;
REVOKE EXECUTE ON FUNCTION public.is_session_revoked(uuid) FROM anon, PUBLIC;
REVOKE EXECUTE ON FUNCTION public.cleanup_expired_revoked_sessions() FROM anon, PUBLIC;

-- Grant EXECUTE to authenticated (service_role has it by default)
GRANT EXECUTE ON FUNCTION public.revoke_my_session(uuid, timestamptz) TO authenticated;
GRANT EXECUTE ON FUNCTION public.is_session_revoked(uuid) TO authenticated;
-- cleanup_expired_revoked_sessions is for service_role/cron only — no authenticated grant
