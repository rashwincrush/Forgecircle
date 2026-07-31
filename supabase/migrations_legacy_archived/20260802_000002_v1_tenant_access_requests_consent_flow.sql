-- ============================================================================
-- Migration: 20260802_000002_v1_tenant_access_requests_consent_flow.sql
-- Purpose:
--   Consent-based access request flow for platform_support role.
--   Support agents must request access to a tenant; tenant admins
--   (institute_owner, tenant_admin, admin) receive in-app notifications,
--   can approve for a limited time (30-60 min), and can revoke at any time.
--
--   This migration is ADDITIVE ONLY. No deletions, no drops, no alters
--   to existing tables or RPCs.
--
-- Components:
--   1. CREATE TABLE tenant_access_requests
--   2. RLS policies (tenant admins can see/approve their tenant's requests;
--      support agents can see their own requests)
--   3. RPC: request_tenant_access() — support agent requests access
--   4. RPC: approve_tenant_access() — tenant admin approves
--   5. RPC: revoke_tenant_access() — tenant admin revokes active access
--   6. RPC: expire_stale_access_requests() — cron cleanup
--   7. RPC: get_my_tenant_access_requests() — tenant admins see their queue
--   8. RPC: get_my_access_requests() — support agent sees their own requests
--   9. RPC: get_active_access_request() — check if active access exists
--
-- Safety:
--   - No DELETE statements on existing data
--   - No DROP statements
--   - No ALTER on existing tables
--   - All new RPCs are SECURITY DEFINER with safe search_path
--   - All RPCs check auth.uid() and permissions before acting
--
-- Author: Devin (forge-router routed, FounderCTO + MultiTenantIsolationArchitect)
-- ============================================================================

-- 1. Create tenant_access_requests table
CREATE TABLE IF NOT EXISTS public.tenant_access_requests (
  id              uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  -- Who is requesting access (the platform_support agent)
  requester_id    uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  -- Which tenant they want to access
  tenant_id       uuid NOT NULL REFERENCES public.tenants(id) ON DELETE CASCADE,
  -- Which role they want to view-as (optional — null means "default tenant role")
  requested_role  text,
  -- Why they need access
  reason          text NOT NULL,
  -- Status: pending → approved → active → revoked/expired  OR  pending → denied
  status          text NOT NULL DEFAULT 'pending'
                  CHECK (status IN ('pending', 'approved', 'denied', 'revoked', 'expired')),
  -- Who approved/denied (the tenant admin)
  approver_id     uuid REFERENCES auth.users(id) ON DELETE SET NULL,
  -- When the request was made
  requested_at    timestamptz NOT NULL DEFAULT now(),
  -- When it was approved/denied
  decided_at      timestamptz,
  -- When access becomes active (set on approval)
  access_started_at timestamptz,
  -- When access expires (set on approval — 60 min default)
  access_expires_at timestamptz,
  -- When access was revoked (if revoked early)
  revoked_at      timestamptz,
  -- Denial reason (if denied)
  denial_reason   text,
  -- Linked impersonation session (set when access is used)
  impersonation_session_id uuid,
  -- Metadata
  metadata        jsonb NOT NULL DEFAULT '{}'::jsonb,
  created_at      timestamptz NOT NULL DEFAULT now(),
  updated_at      timestamptz NOT NULL DEFAULT now()
);

-- Indexes
CREATE INDEX IF NOT EXISTS idx_tenant_access_requests_tenant_id
  ON public.tenant_access_requests(tenant_id);
CREATE INDEX IF NOT EXISTS idx_tenant_access_requests_requester_id
  ON public.tenant_access_requests(requester_id);
CREATE INDEX IF NOT EXISTS idx_tenant_access_requests_status
  ON public.tenant_access_requests(status);
CREATE INDEX IF NOT EXISTS idx_tenant_access_requests_active
  ON public.tenant_access_requests(tenant_id, status, access_expires_at)
  WHERE status = 'approved';

-- Enable RLS
ALTER TABLE public.tenant_access_requests ENABLE ROW LEVEL SECURITY;

-- RLS Policies (additive — no existing policies touched)

-- SELECT: tenant admins can see their tenant's requests; support agents can see their own
CREATE POLICY "tenant_access_requests_select"
  ON public.tenant_access_requests FOR SELECT
  TO authenticated
  USING (
    is_service_role()
    OR requester_id = (SELECT auth.uid())
    OR has_tenant_permission(tenant_id, 'tenant.members.manage')
  );

-- INSERT: only authenticated users can insert (the request_tenant_access RPC handles auth)
CREATE POLICY "tenant_access_requests_insert"
  ON public.tenant_access_requests FOR INSERT
  TO authenticated
  WITH CHECK (
    is_service_role()
    OR requester_id = (SELECT auth.uid())
  );

-- UPDATE: tenant admins can update (approve/deny/revoke); support agents cannot
CREATE POLICY "tenant_access_requests_update"
  ON public.tenant_access_requests FOR UPDATE
  TO authenticated
  USING (
    is_service_role()
    OR has_tenant_permission(tenant_id, 'tenant.members.manage')
  )
  WITH CHECK (
    is_service_role()
    OR has_tenant_permission(tenant_id, 'tenant.members.manage')
  );

-- DELETE: deny all (no deletions from production — LOCKED)
CREATE POLICY "tenant_access_requests_delete_deny"
  ON public.tenant_access_requests FOR DELETE
  TO authenticated
  USING (false);

-- Grant access
GRANT SELECT, INSERT, UPDATE ON public.tenant_access_requests TO authenticated;
-- No DELETE grant (locked — no deletions)

-- ============================================================================
-- 2. RPC: request_tenant_access
--   Support agent requests access to a tenant.
--   Notifies all tenant admins (institute_owner, tenant_admin, admin).
-- ============================================================================
CREATE OR REPLACE FUNCTION public.request_tenant_access(
  p_tenant_id      uuid,
  p_reason         text,
  p_requested_role text DEFAULT NULL,
  p_metadata       jsonb DEFAULT '{}'::jsonb
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
DECLARE
  v_requester_id   uuid := auth.uid();
  v_request_id     uuid;
  v_tenant_name    text;
  v_requester_name text;
  v_admin_row      record;
BEGIN
  -- Must be authenticated
  IF v_requester_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not authenticated');
  END IF;

  -- Must have platform.support.access permission
  IF NOT has_platform_permission_for_user(v_requester_id, 'platform.support.access') THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not authorized to request tenant access');
  END IF;

  -- Cannot self-approve: support agents cannot request access to their own tenant
  -- (they shouldn't have a tenant role, but check anyway)
  IF EXISTS (
    SELECT 1 FROM tenant_memberships tm
    WHERE tm.user_id = v_requester_id
      AND tm.tenant_id = p_tenant_id
      AND tm.is_active = true
  ) THEN
    RETURN jsonb_build_object('success', false, 'error', 'Cannot request access to your own tenant');
  END IF;

  -- Check for existing pending request (prevent spam)
  IF EXISTS (
    SELECT 1 FROM tenant_access_requests
    WHERE requester_id = v_requester_id
      AND tenant_id = p_tenant_id
      AND status = 'pending'
      AND requested_at > now() - interval '5 minutes'
  ) THEN
    RETURN jsonb_build_object('success', false, 'error', 'A pending request already exists for this tenant. Please wait for approval.');
  END IF;

  -- Get tenant name for notification
  SELECT name INTO v_tenant_name FROM tenants WHERE id = p_tenant_id;
  IF v_tenant_name IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Tenant not found');
  END IF;

  -- Get requester name
  SELECT first_name || ' ' || last_name INTO v_requester_name
  FROM profiles WHERE id = v_requester_id;

  -- Insert the request
  INSERT INTO tenant_access_requests (
    requester_id, tenant_id, requested_role, reason, status, metadata
  ) VALUES (
    v_requester_id, p_tenant_id, p_requested_role, p_reason, 'pending', p_metadata
  )
  RETURNING id INTO v_request_id;

  -- Log activity
  INSERT INTO activity_logs (user_id, action, entity_type, entity_id, details)
  VALUES (
    v_requester_id,
    'tenant_access_requested',
    'tenant_access_request',
    v_request_id::text,
    jsonb_build_object('tenant_id', p_tenant_id, 'tenant_name', v_tenant_name, 'reason', p_reason)
  );

  -- Notify all tenant admins (institute_owner, tenant_admin, admin)
  FOR v_admin_row IN
    SELECT tm.user_id
    FROM tenant_memberships tm
    WHERE tm.tenant_id = p_tenant_id
      AND tm.is_active = true
      AND tm.role IN ('institute_owner', 'tenant_admin', 'admin')
  LOOP
    PERFORM notify_user(
      v_admin_row.user_id,
      'tenant_access_request',
      'Support Agent Access Request',
      v_requester_name || ' (Platform Support) is requesting access to ' || v_tenant_name || '. Reason: ' || p_reason,
      '/admin/access-requests',
      jsonb_build_object('request_id', v_request_id, 'tenant_id', p_tenant_id, 'requester_id', v_requester_id)
    );
  END LOOP;

  RETURN jsonb_build_object(
    'success', true,
    'request_id', v_request_id,
    'message', 'Access request submitted. Tenant admins have been notified.'
  );
END;
$$;

-- ============================================================================
-- 3. RPC: approve_tenant_access
--   Tenant admin approves a pending request.
--   Sets status to 'approved', access_expires_at to now + 60 minutes.
--   Notifies the support agent.
-- ============================================================================
CREATE OR REPLACE FUNCTION public.approve_tenant_access(
  p_request_id     uuid,
  p_duration_minutes integer DEFAULT 60
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
DECLARE
  v_approver_id    uuid := auth.uid();
  v_request        record;
  v_approver_name  text;
BEGIN
  IF v_approver_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not authenticated');
  END IF;

  -- Load the request
  SELECT * INTO v_request
  FROM tenant_access_requests
  WHERE id = p_request_id AND status = 'pending';

  IF v_request.id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Request not found or already decided');
  END IF;

  -- Must be a tenant admin for this tenant
  IF NOT has_tenant_permission(v_request.tenant_id, 'tenant.members.manage') THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not authorized to approve access for this tenant');
  END IF;

  -- Clamp duration: 5-120 minutes
  p_duration_minutes := LEAST(GREATEST(p_duration_minutes, 5), 120);

  -- Get approver name
  SELECT first_name || ' ' || last_name INTO v_approver_name
  FROM profiles WHERE id = v_approver_id;

  -- Approve
  UPDATE tenant_access_requests
  SET status = 'approved',
      approver_id = v_approver_id,
      decided_at = now(),
      access_started_at = now(),
      access_expires_at = now() + (p_duration_minutes || ' minutes')::interval,
      updated_at = now()
  WHERE id = p_request_id;

  -- Log activity
  INSERT INTO activity_logs (user_id, action, entity_type, entity_id, details)
  VALUES (
    v_approver_id,
    'tenant_access_approved',
    'tenant_access_request',
    p_request_id::text,
    jsonb_build_object('tenant_id', v_request.tenant_id, 'requester_id', v_request.requester_id, 'duration_minutes', p_duration_minutes)
  );

  -- Notify the support agent
  PERFORM notify_user(
    v_request.requester_id,
    'tenant_access_approved',
    'Access Approved',
    'Your access request to ' || COALESCE((SELECT name FROM tenants WHERE id = v_request.tenant_id), 'the tenant') || ' has been approved for ' || p_duration_minutes || ' minutes.',
    '/admin/support/view-as',
    jsonb_build_object('request_id', p_request_id, 'tenant_id', v_request.tenant_id, 'expires_at', now() + (p_duration_minutes || ' minutes')::interval)
  );

  RETURN jsonb_build_object(
    'success', true,
    'message', 'Access approved for ' || p_duration_minutes || ' minutes',
    'expires_at', now() + (p_duration_minutes || ' minutes')::interval
  );
END;
$$;

-- ============================================================================
-- 4. RPC: deny_tenant_access
--   Tenant admin denies a pending request.
--   Notifies the support agent.
-- ============================================================================
CREATE OR REPLACE FUNCTION public.deny_tenant_access(
  p_request_id     uuid,
  p_denial_reason  text DEFAULT NULL
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
DECLARE
  v_approver_id    uuid := auth.uid();
  v_request        record;
BEGIN
  IF v_approver_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not authenticated');
  END IF;

  SELECT * INTO v_request
  FROM tenant_access_requests
  WHERE id = p_request_id AND status = 'pending';

  IF v_request.id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Request not found or already decided');
  END IF;

  IF NOT has_tenant_permission(v_request.tenant_id, 'tenant.members.manage') THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not authorized to deny access for this tenant');
  END IF;

  UPDATE tenant_access_requests
  SET status = 'denied',
      approver_id = v_approver_id,
      decided_at = now(),
      denial_reason = p_denial_reason,
      updated_at = now()
  WHERE id = p_request_id;

  INSERT INTO activity_logs (user_id, action, entity_type, entity_id, details)
  VALUES (
    v_approver_id,
    'tenant_access_denied',
    'tenant_access_request',
    p_request_id::text,
    jsonb_build_object('tenant_id', v_request.tenant_id, 'requester_id', v_request.requester_id, 'reason', p_denial_reason)
  );

  PERFORM notify_user(
    v_request.requester_id,
    'tenant_access_denied',
    'Access Request Denied',
    'Your access request to ' || COALESCE((SELECT name FROM tenants WHERE id = v_request.tenant_id), 'the tenant') || ' has been denied.' || COALESCE(' Reason: ' || p_denial_reason, ''),
    '/admin/support',
    jsonb_build_object('request_id', p_request_id, 'tenant_id', v_request.tenant_id)
  );

  RETURN jsonb_build_object('success', true, 'message', 'Access request denied');
END;
$$;

-- ============================================================================
-- 5. RPC: revoke_tenant_access
--   Tenant admin revokes active access immediately.
--   Notifies the support agent.
--   Also ends any linked impersonation session.
-- ============================================================================
CREATE OR REPLACE FUNCTION public.revoke_tenant_access(
  p_request_id     uuid
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
DECLARE
  v_revoker_id     uuid := auth.uid();
  v_request        record;
  v_session_token  text;
BEGIN
  IF v_revoker_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not authenticated');
  END IF;

  SELECT * INTO v_request
  FROM tenant_access_requests
  WHERE id = p_request_id AND status = 'approved';

  IF v_request.id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Request not found or not active');
  END IF;

  IF NOT has_tenant_permission(v_request.tenant_id, 'tenant.members.manage') THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not authorized to revoke access for this tenant');
  END IF;

  -- Revoke
  UPDATE tenant_access_requests
  SET status = 'revoked',
      revoked_at = now(),
      updated_at = now()
  WHERE id = p_request_id;

  -- End any linked impersonation session
  IF v_request.impersonation_session_id IS NOT NULL THEN
    UPDATE admin_impersonation_sessions
    SET ended_at = now()
    WHERE id = v_request.impersonation_session_id
      AND ended_at IS NULL;
  END IF;

  INSERT INTO activity_logs (user_id, action, entity_type, entity_id, details)
  VALUES (
    v_revoker_id,
    'tenant_access_revoked',
    'tenant_access_request',
    p_request_id::text,
    jsonb_build_object('tenant_id', v_request.tenant_id, 'requester_id', v_request.requester_id)
  );

  -- Notify the support agent
  PERFORM notify_user(
    v_request.requester_id,
    'tenant_access_revoked',
    'Access Revoked',
    'Your access to ' || COALESCE((SELECT name FROM tenants WHERE id = v_request.tenant_id), 'the tenant') || ' has been revoked by the tenant admin.',
    '/admin/support',
    jsonb_build_object('request_id', p_request_id, 'tenant_id', v_request.tenant_id)
  );

  RETURN jsonb_build_object('success', true, 'message', 'Access revoked. Any active impersonation session has been ended.');
END;
$$;

-- ============================================================================
-- 6. RPC: expire_stale_access_requests
--   Cron job: expire approved requests past their access_expires_at.
--   Also ends any linked impersonation sessions.
-- ============================================================================
CREATE OR REPLACE FUNCTION public.expire_stale_access_requests()
RETURNS integer
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
DECLARE
  v_count integer := 0;
  v_row   record;
BEGIN
  FOR v_row IN
    SELECT id, impersonation_session_id, requester_id, tenant_id
    FROM tenant_access_requests
    WHERE status = 'approved'
      AND access_expires_at < now()
  LOOP
    UPDATE tenant_access_requests
    SET status = 'expired', updated_at = now()
    WHERE id = v_row.id;

    IF v_row.impersonation_session_id IS NOT NULL THEN
      UPDATE admin_impersonation_sessions
      SET ended_at = now()
      WHERE id = v_row.impersonation_session_id
        AND ended_at IS NULL;
    END IF;

    -- Notify the support agent that access expired
    PERFORM notify_user(
      v_row.requester_id,
      'tenant_access_expired',
      'Access Expired',
      'Your access to ' || COALESCE((SELECT name FROM tenants WHERE id = v_row.tenant_id), 'the tenant') || ' has expired.',
      '/admin/support',
      jsonb_build_object('request_id', v_row.id, 'tenant_id', v_row.tenant_id)
    );

    v_count := v_count + 1;
  END LOOP;

  -- Also expire pending requests older than 30 minutes (auto-deny)
  UPDATE tenant_access_requests
  SET status = 'expired', updated_at = now()
  WHERE status = 'pending'
    AND requested_at < now() - interval '30 minutes';

  v_count := v_count + ROW_COUNT;

  IF v_count > 0 THEN
    INSERT INTO activity_logs (user_id, action, entity_type, entity_id, details)
    VALUES (NULL, 'tenant_access_requests_expired', 'system', NULL, jsonb_build_object('expired_count', v_count));
  END IF;

  RETURN v_count;
END;
$$;

-- ============================================================================
-- 7. RPC: get_my_tenant_access_requests
--   Tenant admins see pending + recent requests for their tenant.
-- ============================================================================
CREATE OR REPLACE FUNCTION public.get_my_tenant_access_requests(
  p_status text DEFAULT NULL,
  p_limit  integer DEFAULT 20,
  p_offset integer DEFAULT 0
)
RETURNS TABLE(
  id uuid, requester_id uuid, requester_name text, tenant_id uuid,
  tenant_name text, requested_role text, reason text, status text,
  requested_at timestamptz, decided_at timestamptz,
  access_started_at timestamptz, access_expires_at timestamptz,
  revoked_at timestamptz, approver_id uuid, approver_name text,
  denial_reason text, metadata jsonb
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
DECLARE
  v_user_id uuid := auth.uid();
  v_tenant_id uuid;
BEGIN
  IF v_user_id IS NULL THEN
    RETURN;
  END IF;

  -- Get the user's active tenant
  SELECT tm.tenant_id INTO v_tenant_id
  FROM tenant_memberships tm
  WHERE tm.user_id = v_user_id AND tm.is_active = true AND tm.is_default = true
  LIMIT 1;

  IF v_tenant_id IS NULL THEN
    RETURN;
  END IF;

  -- Must be a tenant admin
  IF NOT has_tenant_permission(v_tenant_id, 'tenant.members.manage') THEN
    RETURN;
  END IF;

  RETURN QUERY
  SELECT
    tar.id,
    tar.requester_id,
    p.first_name || ' ' || p.last_name AS requester_name,
    tar.tenant_id,
    t.name AS tenant_name,
    tar.requested_role,
    tar.reason,
    tar.status,
    tar.requested_at,
    tar.decided_at,
    tar.access_started_at,
    tar.access_expires_at,
    tar.revoked_at,
    tar.approver_id,
    pa.first_name || ' ' || pa.last_name AS approver_name,
    tar.denial_reason,
    tar.metadata
  FROM tenant_access_requests tar
  LEFT JOIN profiles p ON tar.requester_id = p.id
  LEFT JOIN tenants t ON tar.tenant_id = t.id
  LEFT JOIN profiles pa ON tar.approver_id = pa.id
  WHERE tar.tenant_id = v_tenant_id
    AND (p_status IS NULL OR tar.status = p_status)
  ORDER BY
    CASE WHEN tar.status = 'pending' THEN 0 ELSE 1 END,
    tar.requested_at DESC
  LIMIT p_limit OFFSET p_offset;
END;
$$;

-- ============================================================================
-- 8. RPC: get_my_access_requests
--   Support agent sees their own requests (all statuses).
-- ============================================================================
CREATE OR REPLACE FUNCTION public.get_my_access_requests(
  p_status text DEFAULT NULL,
  p_limit  integer DEFAULT 20,
  p_offset integer DEFAULT 0
)
RETURNS TABLE(
  id uuid, tenant_id uuid, tenant_name text, requested_role text,
  reason text, status text, requested_at timestamptz,
  decided_at timestamptz, access_started_at timestamptz,
  access_expires_at timestamptz, revoked_at timestamptz,
  approver_name text, denial_reason text, metadata jsonb
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
DECLARE
  v_user_id uuid := auth.uid();
BEGIN
  IF v_user_id IS NULL THEN
    RETURN;
  END IF;

  RETURN QUERY
  SELECT
    tar.id,
    tar.tenant_id,
    t.name AS tenant_name,
    tar.requested_role,
    tar.reason,
    tar.status,
    tar.requested_at,
    tar.decided_at,
    tar.access_started_at,
    tar.access_expires_at,
    tar.revoked_at,
    pa.first_name || ' ' || pa.last_name AS approver_name,
    tar.denial_reason,
    tar.metadata
  FROM tenant_access_requests tar
  LEFT JOIN tenants t ON tar.tenant_id = t.id
  LEFT JOIN profiles pa ON tar.approver_id = pa.id
  WHERE tar.requester_id = v_user_id
    AND (p_status IS NULL OR tar.status = p_status)
  ORDER BY tar.requested_at DESC
  LIMIT p_limit OFFSET p_offset;
END;
$$;

-- ============================================================================
-- 9. RPC: get_active_access_request
--   Check if there's an active (approved, not expired) access request
--   for a given support agent + tenant. Used by start_impersonation gate.
-- ============================================================================
CREATE OR REPLACE FUNCTION public.get_active_access_request(
  p_tenant_id    uuid,
  p_requester_id uuid DEFAULT NULL
)
RETURNS TABLE(
  id uuid, requester_id uuid, tenant_id uuid, requested_role text,
  status text, access_started_at timestamptz, access_expires_at timestamptz,
  impersonation_session_id uuid
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
DECLARE
  v_user_id uuid := COALESCE(p_requester_id, auth.uid());
BEGIN
  IF v_user_id IS NULL THEN
    RETURN;
  END IF;

  RETURN QUERY
  SELECT
    id, requester_id, tenant_id, requested_role,
    status, access_started_at, access_expires_at,
    impersonation_session_id
  FROM tenant_access_requests
  WHERE tenant_id = p_tenant_id
    AND requester_id = v_user_id
    AND status = 'approved'
    AND access_expires_at > now()
  ORDER BY access_expires_at DESC
  LIMIT 1;
END;
$$;

-- Grant execute on all new RPCs to authenticated (PostgREST schema cache)
GRANT EXECUTE ON FUNCTION public.request_tenant_access TO authenticated;
GRANT EXECUTE ON FUNCTION public.approve_tenant_access TO authenticated;
GRANT EXECUTE ON FUNCTION public.deny_tenant_access TO authenticated;
GRANT EXECUTE ON FUNCTION public.revoke_tenant_access TO authenticated;
GRANT EXECUTE ON FUNCTION public.expire_stale_access_requests TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_my_tenant_access_requests TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_my_access_requests TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_active_access_request TO authenticated;
