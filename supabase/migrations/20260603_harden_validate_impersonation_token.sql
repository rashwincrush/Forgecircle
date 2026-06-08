-- ============================================================================
-- SECURITY FIX: Add auth.uid() check to validate_impersonation_token
-- Description: Critical security fix - add authentication validation to 
--              validate_impersonation_token SECURITY DEFINER function
-- Risk: HIGH - Privilege escalation without auth checks
-- Date: 2026-06-03
-- ============================================================================

-- Drop and recreate validate_impersonation_token with auth check
DROP FUNCTION IF EXISTS public.validate_impersonation_token(TEXT);

CREATE OR REPLACE FUNCTION public.validate_impersonation_token(p_session_token TEXT)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_session RECORD;
  v_caller_id UUID := auth.uid();
BEGIN
  -- Validate authentication
  IF v_caller_id IS NULL THEN
    RETURN jsonb_build_object('valid', false, 'error', 'Authentication required');
  END IF;

  SELECT 
    ais.id,
    ais.admin_id,
    ais.target_user_id,
    ais.expires_at,
    ais.metadata
  INTO v_session
  FROM public.admin_impersonation_sessions ais
  WHERE ais.session_token = p_session_token
    AND ais.ended_at IS NULL
    AND ais.expires_at > NOW();

  IF v_session IS NULL THEN
    RETURN jsonb_build_object('valid', false, 'error', 'Invalid or expired session token');
  END IF;

  -- Additional security: ensure caller is the admin who started the session
  IF v_session.admin_id != v_caller_id THEN
    RETURN jsonb_build_object('valid', false, 'error', 'Unauthorized: session belongs to different admin');
  END IF;

  RETURN jsonb_build_object(
    'valid', true,
    'session_id', v_session.id,
    'admin_id', v_session.admin_id,
    'target_user_id', v_session.target_user_id,
    'target_name', v_session.metadata->>'target_name',
    'target_email', v_session.metadata->>'target_email',
    'expires_at', v_session.expires_at
  );
END;
$$;

-- Re-grant execute to authenticated
GRANT ALL ON FUNCTION public.validate_impersonation_token(TEXT) TO authenticated;

-- ============================================================================
-- VERIFICATION:
-- Run this to verify the function has auth check:
-- SELECT proname, prosecdef, prosrc FROM pg_proc 
-- WHERE proname = 'validate_impersonation_token' AND prosecdef = true;
-- ============================================================================
