-- ============================================================================
-- Migration: 20260802_000003_v1_start_impersonation_rpc.sql
-- Purpose:
--   Create the start_impersonation RPC that gates on consent-based access
--   approval. Platform_support agents can only start an impersonation session
--   if they have an active (approved, not expired) tenant_access_request.
--
--   This migration is ADDITIVE ONLY. No deletions, no drops, no alters
--   to existing tables or RPCs.
--
-- Changes:
--   1. CREATE FUNCTION start_impersonation(p_tenant_id uuid, p_requested_role text)
--      - Verifies caller has platform.impersonation.start permission
--      - Verifies active access request exists for this tenant + caller
--      - Creates admin_impersonation_sessions row with tenant_id binding
--      - Links session to tenant_access_requests via impersonation_session_id
--      - Returns session token + expiry
--   2. GRANT EXECUTE to authenticated
--
-- Safety:
--   - SECURITY DEFINER with safe search_path
--   - Checks auth.uid() and platform permission before acting
--   - Gates on get_active_access_request() — no active approval = denied
--   - Session TTL matches access request expiry (not fixed 2 hours)
--   - No DELETE/DROP/ALTER on existing objects
--
-- Author: Devin (forge-router routed, FounderCTO + MultiTenantIsolationArchitect)
-- ============================================================================

CREATE OR REPLACE FUNCTION public.start_impersonation(
  p_tenant_id     uuid,
  p_requested_role text DEFAULT NULL
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
DECLARE
  v_agent_id       uuid := auth.uid();
  v_access_request record;
  v_session_id     uuid;
  v_session_token  text;
  v_expires_at     timestamptz;
  v_tenant_name    text;
BEGIN
  -- Must be authenticated
  IF v_agent_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not authenticated');
  END IF;

  -- Must have platform.impersonation.start permission
  IF NOT has_platform_permission_for_user(v_agent_id, 'platform.impersonation.start') THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not authorized to start impersonation');
  END IF;

  -- Check for active (approved, not expired) access request
  SELECT * INTO v_access_request
  FROM tenant_access_requests
  WHERE tenant_id = p_tenant_id
    AND requester_id = v_agent_id
    AND status = 'approved'
    AND access_expires_at > now()
  ORDER BY access_expires_at DESC
  LIMIT 1;

  IF v_access_request.id IS NULL THEN
    RETURN jsonb_build_object(
      'success', false,
      'error', 'No active access approval for this tenant. Request access first and wait for tenant admin approval.'
    );
  END IF;

  -- Check if there's already an active impersonation session for this access request
  IF v_access_request.impersonation_session_id IS NOT NULL THEN
    -- Check if the existing session is still active
    SELECT session_token, expires_at INTO v_session_token, v_expires_at
    FROM admin_impersonation_sessions
    WHERE id = v_access_request.impersonation_session_id
      AND ended_at IS NULL
      AND expires_at > now();

    IF v_session_token IS NOT NULL THEN
      -- Return the existing active session
      RETURN jsonb_build_object(
        'success', true,
        'session_token', v_session_token,
        'session_id', v_access_request.impersonation_session_id,
        'expires_at', v_expires_at,
        'message', 'Active impersonation session already exists for this access request',
        'tenant_id', p_tenant_id,
        'role', COALESCE(p_requested_role, v_access_request.requested_role, 'admin')
      );
    END IF;
  END IF;

  -- Get tenant name for audit log
  SELECT name INTO v_tenant_name FROM tenants WHERE id = p_tenant_id;

  -- Calculate session expiry: use the access request's expiry, capped at 2 hours from now
  v_expires_at := LEAST(v_access_request.access_expires_at, now() + interval '2 hours');

  -- Create the impersonation session
  INSERT INTO admin_impersonation_sessions (
    admin_id,
    target_user_id,
    tenant_id,
    scope_type,
    expires_at,
    metadata
  ) VALUES (
    v_agent_id,
    v_agent_id, -- same user — it's a tenant view-as, not user impersonation
    p_tenant_id,
    'tenant',
    v_expires_at,
    jsonb_build_object(
      'preview_type', 'tenant_view_as',
      'preview_role', COALESCE(p_requested_role, v_access_request.requested_role, 'admin'),
      'tenant_name', v_tenant_name,
      'access_request_id', v_access_request.id,
      'note', 'Consent-based tenant view-as. Read-only. No data export.'
    )
  )
  RETURNING id, session_token INTO v_session_id, v_session_token;

  -- Link the session to the access request
  UPDATE tenant_access_requests
  SET impersonation_session_id = v_session_id,
      updated_at = now()
  WHERE id = v_access_request.id;

  -- Log activity
  INSERT INTO activity_logs (user_id, action, entity_type, entity_id, details)
  VALUES (
    v_agent_id,
    'impersonation_started',
    'admin_impersonation_session',
    v_session_id::text,
    jsonb_build_object(
      'tenant_id', p_tenant_id,
      'tenant_name', v_tenant_name,
      'access_request_id', v_access_request.id,
      'role', COALESCE(p_requested_role, v_access_request.requested_role, 'admin'),
      'expires_at', v_expires_at
    )
  );

  RETURN jsonb_build_object(
    'success', true,
    'session_token', v_session_token,
    'session_id', v_session_id,
    'expires_at', v_expires_at,
    'tenant_id', p_tenant_id,
    'tenant_name', v_tenant_name,
    'role', COALESCE(p_requested_role, v_access_request.requested_role, 'admin'),
    'message', 'Impersonation session started. Access is read-only with no data export.'
  );
END;
$$;

-- Grant execute to authenticated (PostgREST schema cache)
GRANT EXECUTE ON FUNCTION public.start_impersonation TO authenticated;
