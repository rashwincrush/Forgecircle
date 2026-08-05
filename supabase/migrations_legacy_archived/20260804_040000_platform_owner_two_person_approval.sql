-- =============================================================================
-- P0-1 Fix: Two-Person Approval Workflow for platform_owner Role Changes
-- =============================================================================
-- Creates the missing platform_owner_role_changes table and RPCs that
-- SuperAdminPanel.js expects. Without these, the Super Admin tab is completely
-- non-functional (PGRST202 on every RPC call, relation does not exist on
-- direct table query).
--
-- Security design:
--   1. Only active platform_owner users can request/approve changes.
--   2. Self-request and self-approval are blocked.
--   3. MFA (AAL2) is enforced via JWT claim check.
--   4. Requests expire after 24 hours.
--   5. Approver calls assign_platform_role() — the canonical assignment RPC.
-- =============================================================================

-- 1. Table: platform_owner_role_changes
CREATE TABLE IF NOT EXISTS public.platform_owner_role_changes (
  id              uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  target_user_id  uuid NOT NULL,
  requested_by    uuid NOT NULL,
  old_role        text NOT NULL,
  new_role        text NOT NULL,
  status          text NOT NULL DEFAULT 'pending'
                  CHECK (status IN ('pending','approved','rejected','expired')),
  reason          text,
  rejection_reason text,
  expires_at      timestamptz NOT NULL DEFAULT (now() + interval '24 hours'),
  resolved_at     timestamptz,
  resolved_by     uuid,
  created_at      timestamptz NOT NULL DEFAULT now(),
  updated_at      timestamptz NOT NULL DEFAULT now()
);

-- Indexes
CREATE INDEX IF NOT EXISTS idx_por_changes_status ON public.platform_owner_role_changes (status);
CREATE INDEX IF NOT EXISTS idx_por_changes_target ON public.platform_owner_role_changes (target_user_id);
CREATE INDEX IF NOT EXISTS idx_por_changes_requested_by ON public.platform_owner_role_changes (requested_by);

-- Enable RLS
ALTER TABLE public.platform_owner_role_changes ENABLE ROW LEVEL SECURITY;

-- RLS: Only active platform_owner users can see/modify rows
DROP POLICY IF EXISTS por_changes_select_owner ON public.platform_owner_role_changes;
CREATE POLICY por_changes_select_owner
  ON public.platform_owner_role_changes
  FOR SELECT
  USING (
    is_service_role()
    OR EXISTS (
      SELECT 1 FROM platform_memberships pm
      WHERE pm.user_id = auth.uid()
        AND pm.is_active = true
        AND pm.platform_role = 'platform_owner'
    )
  );

DROP POLICY IF EXISTS por_changes_insert_owner ON public.platform_owner_role_changes;
CREATE POLICY por_changes_insert_owner
  ON public.platform_owner_role_changes
  FOR INSERT
  WITH CHECK (
    is_service_role()
    OR EXISTS (
      SELECT 1 FROM platform_memberships pm
      WHERE pm.user_id = auth.uid()
        AND pm.is_active = true
        AND pm.platform_role = 'platform_owner'
    )
  );

DROP POLICY IF EXISTS por_changes_update_owner ON public.platform_owner_role_changes;
CREATE POLICY por_changes_update_owner
  ON public.platform_owner_role_changes
  FOR UPDATE
  USING (
    is_service_role()
    OR EXISTS (
      SELECT 1 FROM platform_memberships pm
      WHERE pm.user_id = auth.uid()
        AND pm.is_active = true
        AND pm.platform_role = 'platform_owner'
    )
  )
  WITH CHECK (
    is_service_role()
    OR EXISTS (
      SELECT 1 FROM platform_memberships pm
      WHERE pm.user_id = auth.uid()
        AND pm.is_active = true
        AND pm.platform_role = 'platform_owner'
    )
  );

-- Grant access (PostgREST schema cache requires anon EXECUTE on functions)
GRANT SELECT, INSERT, UPDATE ON public.platform_owner_role_changes TO authenticated;
GRANT SELECT, INSERT, UPDATE ON public.platform_owner_role_changes TO service_role;

-- 2. RPC: request_platform_owner_change
-- Creates a pending role change request. Does NOT change the role yet.
CREATE OR REPLACE FUNCTION public.request_platform_owner_change(
  p_target_user_id uuid,
  p_old_role text,
  p_new_role text
)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_requester_id uuid := auth.uid();
  v_request_id uuid;
  v_aal text;
BEGIN
  -- Must be authenticated
  IF v_requester_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  -- Must be an active platform_owner
  IF NOT is_service_role() AND NOT EXISTS (
    SELECT 1 FROM platform_memberships pm
    WHERE pm.user_id = v_requester_id
      AND pm.is_active = true
      AND pm.platform_role = 'platform_owner'
  ) THEN
    RAISE EXCEPTION 'Only platform owners can request role changes' USING ERRCODE = '42501';
  END IF;

  -- MFA (AAL2) check via JWT claim
  v_aal := auth.jwt() ->> 'aal';
  IF v_aal IS NULL OR v_aal <> 'aal2' THEN
    RAISE EXCEPTION 'Two-factor authentication (AAL2) is required for platform role changes' USING ERRCODE = '42501';
  END IF;

  -- Cannot request change for yourself
  IF p_target_user_id = v_requester_id THEN
    RAISE EXCEPTION 'You cannot request a role change for yourself' USING ERRCODE = '42501';
  END IF;

  -- Target role must be a valid platform role
  IF p_new_role NOT IN ('platform_owner', 'platform_admin') THEN
    RAISE EXCEPTION 'Invalid platform role: %', p_new_role USING ERRCODE = '23514';
  END IF;

  -- Insert the request
  INSERT INTO platform_owner_role_changes (
    target_user_id, requested_by, old_role, new_role, status, expires_at
  )
  VALUES (
    p_target_user_id, v_requester_id, p_old_role, p_new_role, 'pending',
    now() + interval '24 hours'
  )
  RETURNING id INTO v_request_id;

  RETURN v_request_id;
END;
$function$;

-- 3. RPC: approve_platform_owner_change
-- Approves or rejects a pending request. On approval, calls assign_platform_role.
CREATE OR REPLACE FUNCTION public.approve_platform_owner_change(
  p_request_id uuid,
  p_rejection_reason text DEFAULT NULL
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_approver_id uuid := auth.uid();
  v_aal text;
  v_request platform_owner_role_changes%ROWTYPE;
  v_current_role text;
BEGIN
  -- Must be authenticated
  IF v_approver_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  -- Must be an active platform_owner
  IF NOT EXISTS (
    SELECT 1 FROM platform_memberships pm
    WHERE pm.user_id = v_approver_id
      AND pm.is_active = true
      AND pm.platform_role = 'platform_owner'
  ) THEN
    RAISE EXCEPTION 'Only platform owners can approve role changes' USING ERRCODE = '42501';
  END IF;

  -- MFA (AAL2) check via JWT claim
  v_aal := auth.jwt() ->> 'aal';
  IF v_aal IS NULL OR v_aal <> 'aal2' THEN
    RAISE EXCEPTION 'Two-factor authentication (AAL2) is required for platform role changes' USING ERRCODE = '42501';
  END IF;

  -- Fetch the request
  SELECT * INTO v_request FROM platform_owner_role_changes WHERE id = p_request_id FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Role change request not found' USING ERRCODE = 'P0002';
  END IF;

  -- Must be pending
  IF v_request.status <> 'pending' THEN
    RAISE EXCEPTION 'Request is already %', v_request.status USING ERRCODE = '55006';
  END IF;

  -- Must not be expired
  IF v_request.expires_at < now() THEN
    UPDATE platform_owner_role_changes SET status = 'expired', updated_at = now()
    WHERE id = p_request_id;
    RAISE EXCEPTION 'Request has expired' USING ERRCODE = '55006';
  END IF;

  -- Cannot approve your own request
  IF v_request.requested_by = v_approver_id THEN
    RAISE EXCEPTION 'You cannot approve your own role change request' USING ERRCODE = '42501';
  END IF;

  -- Rejection path
  IF p_rejection_reason IS NOT NULL THEN
    UPDATE platform_owner_role_changes
    SET status = 'rejected',
        rejection_reason = p_rejection_reason,
        resolved_at = now(),
        resolved_by = v_approver_id,
        updated_at = now()
    WHERE id = p_request_id;
    RETURN;
  END IF;

  -- Approval path: call the canonical assign_platform_role RPC
  -- Get current role of target
  SELECT platform_role::text INTO v_current_role
  FROM platform_memberships
  WHERE user_id = v_request.target_user_id AND is_active = true
  LIMIT 1;

  -- Perform the actual role assignment
  PERFORM assign_platform_role(
    p_target_user_id := v_request.target_user_id,
    p_new_role := v_request.new_role::platform_role_enum,
    p_reason := 'Approved via two-person workflow (request ' || v_request.id::text || ')'
  );

  -- Mark request as approved
  UPDATE platform_owner_role_changes
  SET status = 'approved',
      resolved_at = now(),
      resolved_by = v_approver_id,
      updated_at = now()
  WHERE id = p_request_id;
END;
$function$;

-- Grant anon EXECUTE for PostgREST schema cache (security is in function bodies)
GRANT EXECUTE ON FUNCTION public.request_platform_owner_change(uuid, text, text) TO anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.approve_platform_owner_change(uuid, text) TO anon, authenticated, service_role;
