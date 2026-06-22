-- ============================================================================
-- P0B2: Export Hardening
-- Date: 2026-06-22
-- Purpose:
--   Harden the execute_approved_export RPC to:
--   1. Audit non-super-admin denial attempts with a best-effort audit log.
--   2. Enforce a 24-hour export execution rate limit (10 executions per
--      super admin) when the export_rate_limit_enabled feature flag is true.
--   3. Add feature-flag toggles for rate limiting and the daily limit signal.
--   It does NOT return raw data exports.
--   It does NOT modify export_requests or export_audit_logs schemas.
-- ============================================================================

BEGIN;

-- 1. FEATURE FLAGS
INSERT INTO public.feature_flags (key, enabled)
VALUES
  ('export_rate_limit_enabled', false),
  ('export_daily_limit_super_admin', false)
ON CONFLICT (key) DO NOTHING;

-- 2. HARDENED EXPORT EXECUTION RPC
CREATE OR REPLACE FUNCTION public.execute_approved_export(p_request_id UUID)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_user_id UUID := auth.uid();
  v_role TEXT;
  v_request RECORD;
  v_executed_count INTEGER;
  v_rate_limit_enabled BOOLEAN;
BEGIN
  IF v_user_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not authenticated');
  END IF;

  v_role := public.get_user_role_safe(v_user_id);

  -- Permission gate: super_admin only
  IF v_role IS NULL OR v_role != 'super_admin' THEN
    BEGIN
      INSERT INTO public.export_audit_logs (
        actor_id, actor_role, action, module, export_scope, reason, approval_status, metadata
      ) VALUES (
        v_user_id,
        COALESCE(v_role, 'unknown'),
        'denied',
        'export',
        'DENIED_ACCESS',
        'Non-super-admin attempted export execution',
        'rejected',
        jsonb_build_object('request_id', p_request_id)
      );
    EXCEPTION WHEN OTHERS THEN
      -- Swallow FK/profile lookup errors so the denial response is always returned.
      NULL;
    END;

    RETURN jsonb_build_object('success', false, 'error', 'Super Admin only', 'code', 'PERMISSION_DENIED');
  END IF;

  -- Rate limit gate (only when enabled)
  SELECT enabled INTO v_rate_limit_enabled
  FROM public.feature_flags
  WHERE key = 'export_rate_limit_enabled';

  IF COALESCE(v_rate_limit_enabled, false) THEN
    SELECT COUNT(*) INTO v_executed_count
    FROM public.export_audit_logs
    WHERE actor_id = v_user_id
      AND action = 'executed'
      AND created_at > NOW() - INTERVAL '24 hours';

    IF v_executed_count >= 10 THEN
      INSERT INTO public.export_audit_logs (
        actor_id, actor_role, action, module, export_scope, reason, approval_status, metadata
      ) VALUES (
        v_user_id,
        v_role,
        'denied',
        'export',
        'RATE_LIMITED',
        'Daily export limit reached',
        'rejected',
        jsonb_build_object('request_id', p_request_id, 'count', v_executed_count)
      );

      RETURN jsonb_build_object('success', false, 'error', 'Daily export limit reached', 'code', 'RATE_LIMITED');
    END IF;
  END IF;

  -- Lookup approved request
  SELECT * INTO v_request FROM public.export_requests WHERE id = p_request_id;
  IF NOT FOUND THEN
    RETURN jsonb_build_object('success', false, 'error', 'Request not found');
  END IF;

  IF v_request.status != 'approved' THEN
    RETURN jsonb_build_object('success', false, 'error', 'Request must be approved before execution');
  END IF;

  -- Mark request executed
  UPDATE public.export_requests
  SET status = 'executed',
      executed_at = NOW(),
      updated_at = NOW()
  WHERE id = p_request_id;

  -- Log execution
  INSERT INTO public.export_audit_logs (
    actor_id, actor_role, action, module, export_scope, filters, reason, approval_status, approved_by, approved_at
  ) VALUES (
    v_user_id, v_role, 'executed', v_request.module, v_request.scope, v_request.filters, v_request.reason,
    'approved', v_request.approved_by, v_request.approved_at
  );

  RETURN jsonb_build_object(
    'success', true,
    'status', 'EXPORT_EXECUTION_DEFERRED',
    'message', 'Export execution is deferred to a later phase. No raw data was returned.',
    'request_id', p_request_id
  );
END;
$$;

-- Preserve existing execute permission for authenticated users
GRANT EXECUTE ON FUNCTION public.execute_approved_export(UUID) TO authenticated;

COMMIT;
