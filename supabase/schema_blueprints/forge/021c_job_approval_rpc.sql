-- 021c_job_approval_rpc.sql
-- Canonical process_email_action and admin_set_job_approval for forge.

SET search_path = forge, public;

CREATE OR REPLACE FUNCTION forge.require_feature_flag(p_key text)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = forge, pg_temp
AS $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM forge.feature_flags WHERE key = p_key AND enabled = true
  ) THEN
    RAISE EXCEPTION 'Feature flag % is disabled', p_key USING ERRCODE = '42501';
  END IF;
END;
$$;

REVOKE ALL ON FUNCTION forge.require_feature_flag(text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION forge.require_feature_flag(text) TO authenticated, service_role;

CREATE OR REPLACE FUNCTION forge.admin_set_job_approval(
  p_job_id uuid,
  p_approved boolean,
  p_rejected boolean DEFAULT false,
  p_reason text DEFAULT NULL
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = forge, pg_temp
AS $$
DECLARE
  v_uid uuid := auth.uid();
  v_old_status text;
  v_new_status text;
  v_tenant_id uuid;
BEGIN
  PERFORM forge.require_feature_flag('jobs_enabled');

  IF v_uid IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  -- Resolve tenant from the job being reviewed.
  SELECT tenant_id INTO v_tenant_id FROM forge.jobs WHERE id = p_job_id;
  IF v_tenant_id IS NULL THEN
    RAISE EXCEPTION 'Job not found' USING ERRCODE = 'P0001';
  END IF;

  IF NOT forge.has_tenant_permission(v_tenant_id, 'jobs.manage')
     AND NOT forge.has_platform_permission('platform.tenants.manage') THEN
    RAISE EXCEPTION 'Not allowed' USING ERRCODE = '42501';
  END IF;

  IF p_approved AND p_rejected THEN
    RAISE EXCEPTION 'Job cannot be both approved and rejected';
  END IF;

  SELECT approval_status INTO v_old_status
  FROM forge.jobs
  WHERE id = p_job_id
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Job not found' USING ERRCODE = 'P0001';
  END IF;

  IF p_approved AND NOT p_rejected THEN
    v_new_status := 'approved';
  ELSIF p_rejected AND NOT p_approved THEN
    v_new_status := 'rejected';
  ELSE
    v_new_status := v_old_status;
  END IF;

  UPDATE forge.jobs
  SET approval_status = v_new_status,
      is_approved = (v_new_status = 'approved'),
      is_rejected = (v_new_status = 'rejected'),
      rejection_reason = CASE WHEN v_new_status = 'rejected' THEN p_reason ELSE NULL END,
      reviewed_by = v_uid,
      reviewed_at = now(),
      updated_at = now()
  WHERE id = p_job_id;

  INSERT INTO forge.admin_actions (
    admin_id, action_type, target_type, target_id, description, metadata, tenant_id
  ) VALUES (
    v_uid,
    CASE WHEN p_approved THEN 'approve_job' WHEN p_rejected THEN 'reject_job' ELSE 'review_job' END,
    'job',
    p_job_id,
    CASE WHEN p_approved THEN 'Admin approved job' WHEN p_rejected THEN 'Admin rejected job' ELSE 'Admin reviewed job' END,
    jsonb_build_object(
      'previous_status', v_old_status,
      'new_status', v_new_status,
      'reason', p_reason
    ),
    v_tenant_id
  );
END;
$$;

REVOKE ALL ON FUNCTION forge.admin_set_job_approval(uuid, boolean, boolean, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION forge.admin_set_job_approval(uuid, boolean, boolean, text) TO authenticated, service_role;

CREATE OR REPLACE FUNCTION forge.process_email_action(p_token text, p_admin_id uuid DEFAULT NULL)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = forge, pg_temp
AS $$
DECLARE
  v_record forge.email_action_tokens%rowtype;
  v_admin_id uuid;
BEGIN
  SELECT * INTO v_record
  FROM forge.email_action_tokens
  WHERE token = p_token
  FOR UPDATE;

  IF NOT FOUND THEN
    RETURN jsonb_build_object('success', false, 'error', 'Token not found');
  END IF;

  IF v_record.used_at IS NOT NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Token already used');
  END IF;

  IF v_record.expires_at < now() THEN
    RETURN jsonb_build_object('success', false, 'error', 'Token expired');
  END IF;

  v_admin_id := COALESCE(p_admin_id, v_record.created_by);

  IF v_record.action_type = 'approve_job' THEN
    PERFORM forge.admin_set_job_approval(v_record.target_id, true, false);
  ELSIF v_record.action_type = 'reject_job' THEN
    PERFORM forge.admin_set_job_approval(v_record.target_id, false, true);
  ELSE
    RETURN jsonb_build_object('success', false, 'error', 'Unsupported action');
  END IF;

  UPDATE forge.email_action_tokens
  SET used_at = now()
  WHERE id = v_record.id;

  RETURN jsonb_build_object('success', true, 'action', v_record.action_type, 'target_id', v_record.target_id);
END;
$$;

REVOKE ALL ON FUNCTION forge.process_email_action(text, uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION forge.process_email_action(text, uuid) TO authenticated, service_role;
