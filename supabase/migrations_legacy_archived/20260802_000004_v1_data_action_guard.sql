-- ============================================================================
-- Migration: 20260802_000004_v1_data_action_guard.sql
-- Purpose:
--   Create a DB-level guard function that blocks data exfiltration for
--   platform_support users and during active impersonation sessions.
--
--   This function can be called by export/download RPCs to fail-closed
--   when the caller is a platform_support agent or has an active
--   impersonation session.
--
--   This migration is ADDITIVE ONLY. No deletions, no drops, no alters.
--
-- Changes:
--   1. CREATE FUNCTION is_data_action_blocked()
--      - Returns true if the current user has platform_support role
--      - Returns true if the current user has an active impersonation session
--      - Returns false otherwise
--   2. GRANT EXECUTE to authenticated
--
-- Author: Devin (forge-router routed, FounderCTO + SecurityArchitectureThreatCouncil)
-- ============================================================================

CREATE OR REPLACE FUNCTION public.is_data_action_blocked()
RETURNS boolean
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
DECLARE
  v_user_id    uuid := auth.uid();
  v_is_support boolean := false;
  v_has_session boolean := false;
BEGIN
  IF v_user_id IS NULL THEN
    RETURN true; -- fail-closed for unauthenticated
  END IF;

  -- Check if user has platform_support role
  SELECT EXISTS(
    SELECT 1 FROM profiles p
    WHERE p.id = v_user_id
      AND p.platform_role = 'platform_support'
  ) INTO v_is_support;

  -- Check if user has an active impersonation session
  SELECT EXISTS(
    SELECT 1 FROM admin_impersonation_sessions
    WHERE admin_id = v_user_id
      AND ended_at IS NULL
      AND expires_at > now()
  ) INTO v_has_session;

  RETURN v_is_support OR v_has_session;
END;
$$;

-- Grant execute to authenticated (PostgREST schema cache)
GRANT EXECUTE ON FUNCTION public.is_data_action_blocked TO authenticated;
