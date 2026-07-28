-- Migration: 20260728_000200_canonicalize_authz_gating_functions
-- Purpose: P1a — Rewrite authz-gating DB functions that read profiles.role /
--          current_role_text() to use canonical permission helpers
--          (has_tenant_permission_for_user / has_any_tenant_permission_for_user /
--           is_platform_admin / is_super_admin / fc_is_fully_approved).
--
-- Context: profiles.role is the CONSTITUENT role (alumni/student/employer/...),
--          retained for UI/data. Authorization must go through the canonical
--          membership+permission model (tenant_memberships / platform_memberships
--          + role_permissions + permission_catalog), NOT profiles.role.
--
-- Canonical mapping (legacy constituent role -> canonical check):
--   employer            -> has_any_tenant_permission_for_user(uid, 'jobs.manage')
--   admin/super_admin   -> is_platform_admin(uid) OR has_any_tenant_permission_for_user(uid, 'tenant.members.manage')
--   super_admin (protect)-> is_super_admin(uid)  (= platform.roleplay.swap = platform_owner)
--
-- Functions rewritten:
--   1. fc_is_employer()
--   2. fc_is_employer_approved(p_user_id)
--   3. is_employer_user(p_user_id)
--   4. app_can_manage_job_applications(p_job_id, p_user_id)
--   5. admin_delete_user_rpc(target)
--   6. admin_warn_user(p_target_user_id, p_reason, p_report_id, p_group_id)
--
-- Behavior changes (intentional, principle of least privilege):
--   - admin_delete_user_rpc: requester gate narrows from legacy 'admin'/'super_admin'
--     constituent roles to canonical platform_admin OR tenant members-managers.
--     Plain 'admin' tenant role (no tenant.members.manage) can no longer delete
--     users. This is correct: user deletion is destructive and member-management
--     is the right permission gate.
--   - Target protection now uses is_super_admin()/is_platform_admin() instead of
--     profiles.role text comparisons.
--
-- Rollback: restore prior function bodies from forge_schema.sql or git history.

-- 1. fc_is_employer() -------------------------------------------------------
-- Old: select current_role_text() = 'employer';
-- New: canonical employer-ness = holds 'jobs.manage' on any tenant.
CREATE OR REPLACE FUNCTION public.fc_is_employer()
RETURNS boolean
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
  SELECT has_any_tenant_permission_for_user(auth.uid(), 'jobs.manage');
$function$;

-- 2. fc_is_employer_approved(p_user_id) -------------------------------------
-- Old: p.role='employer' AND p.approval_status='approved'
-- New: canonical employer-ness AND profile approval gate.
CREATE OR REPLACE FUNCTION public.fc_is_employer_approved(p_user_id uuid DEFAULT auth.uid())
RETURNS boolean
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
  SELECT has_any_tenant_permission_for_user(COALESCE(p_user_id, auth.uid()), 'jobs.manage')
     AND fc_is_fully_approved(COALESCE(p_user_id, auth.uid()));
$function$;

-- 3. is_employer_user(p_user_id) --------------------------------------------
-- Old: p.role='employer' AND p.tenant_id=current_tenant_id()
-- New: holds 'jobs.manage' on the current tenant.
CREATE OR REPLACE FUNCTION public.is_employer_user(p_user_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
  SELECT has_tenant_permission_for_user(p_user_id, current_tenant_id(), 'jobs.manage');
$function$;

-- 4. app_can_manage_job_applications(p_job_id, p_user_id) -------------------
-- Old: ... AND EXISTS (SELECT 1 FROM profiles p WHERE p.id=p_user_id
--                       AND p.role='employer' AND p.approval_status='approved'
--                       AND COALESCE(p.is_deleted,false)=false
--                       AND COALESCE(p.is_active,true)=true)
-- New: canonical employer permission + approval + active/not-deleted gates.
CREATE OR REPLACE FUNCTION public.app_can_manage_job_applications(p_job_id uuid, p_user_id uuid DEFAULT auth.uid())
RETURNS boolean
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
  SELECT EXISTS (
    SELECT 1
    FROM jobs j
    WHERE j.id = p_job_id
      AND j.tenant_id = current_tenant_id()
      AND COALESCE(j.job_origin, 'employer_posted') = 'employer_posted'
      AND COALESCE(j.application_management_enabled, true) = true
      AND (
        j.employer_owner_id = p_user_id
        OR j.posted_by = p_user_id
        OR j.created_by = p_user_id
        OR j.user_id = p_user_id
        OR EXISTS (
          SELECT 1 FROM companies c
          WHERE c.id = j.company_id AND c.created_by = p_user_id
        )
      )
      AND has_tenant_permission_for_user(p_user_id, current_tenant_id(), 'jobs.manage')
      AND fc_is_fully_approved(p_user_id)
      AND COALESCE((SELECT p.is_active FROM profiles p WHERE p.id = p_user_id), true)
      AND NOT COALESCE((SELECT p.is_deleted FROM profiles p WHERE p.id = p_user_id), false)
  );
$function$;

-- 5. admin_delete_user_rpc(target) ------------------------------------------
-- Old requester gate: p.role IN ('admin','super_admin')
-- Old target gate:    target_role IN ('admin','super_admin') AND NOT p.role='super_admin'
-- Old last-guard:     target_role='super_admin' -> count super_admins
-- New: canonical platform-admin / tenant members-manager gate; is_super_admin protection.
CREATE OR REPLACE FUNCTION public.admin_delete_user_rpc(target uuid)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  requester uuid := auth.uid();
  srv_key   text := (select decrypted_secret from vault.decrypted_secrets where name = 'service_role');
  base_url  text := (select decrypted_secret from vault.decrypted_secrets where name = 'project_url');
  req_id    bigint;
  v_status  int;
  v_body    text;
  super_admins_left int;
  avatar_path text;
  resume_paths text[];
BEGIN
  -- AuthZ (canonical): platform admins OR tenant members-managers may delete users.
  IF requester IS NULL THEN
    RAISE EXCEPTION 'unauthorized' USING ERRCODE = '42501';
  END IF;
  IF NOT (is_platform_admin(requester)
          OR has_any_tenant_permission_for_user(requester, 'tenant.members.manage')) THEN
    RAISE EXCEPTION 'forbidden' USING ERRCODE = '42501';
  END IF;
  IF target = requester THEN
    RAISE EXCEPTION 'cannot_delete_self' USING ERRCODE = '42501';
  END IF;

  -- Target protection: only platform owners (super_admin) may delete other platform admins.
  IF is_platform_admin(target)
     AND NOT is_super_admin(requester) THEN
    RAISE EXCEPTION 'only_super_admin_can_delete_admins' USING ERRCODE = '42501';
  END IF;

  -- Last-super-admin guard: prevent deleting the last platform owner.
  IF is_super_admin(target) THEN
    SELECT count(*) INTO super_admins_left
    FROM platform_memberships pm
    JOIN role_catalog rc ON rc.name = pm.platform_role::text
    WHERE pm.is_active = true
      AND rc.name = 'platform_owner'
      AND pm.user_id <> target;
    IF COALESCE(super_admins_left, 0) = 0 THEN
      RAISE EXCEPTION 'cannot_delete_last_super_admin' USING ERRCODE = '42501';
    END IF;
  END IF;

  -- Optional storage cleanup
  BEGIN
    SELECT p.avatar_path INTO avatar_path FROM profiles p WHERE p.id = target;
  EXCEPTION WHEN undefined_column THEN NULL;
  END;
  BEGIN
    SELECT array_agg(file_path) INTO resume_paths FROM user_resumes WHERE user_id = target;
  EXCEPTION WHEN undefined_table OR undefined_column THEN NULL;
  END;
  IF avatar_path IS NOT NULL THEN
    PERFORM net.http_post(
      url     := base_url || '/storage/v1/object/avatars/remove',
      headers := jsonb_build_object('apikey',srv_key,'authorization','Bearer '||srv_key,'Content-Type','application/json'),
      body    := jsonb_build_array(jsonb_build_object('bucket','avatars','name',avatar_path))
    );
  END IF;
  IF resume_paths IS NOT NULL THEN
    PERFORM net.http_post(
      url     := base_url || '/storage/v1/object/resumes/remove',
      headers := jsonb_build_object('apikey',srv_key,'authorization','Bearer '||srv_key,'Content-Type','application/json'),
      body    := (SELECT jsonb_agg(jsonb_build_object('bucket','resumes','name',p)) FROM unnest(resume_paths) AS p)
    );
  END IF;

  -- Purge app data
  PERFORM purge_user_data(target);

  -- Delete Auth user
  req_id := net.http_delete(
    url     := base_url || '/auth/v1/admin/users/' || target::text,
    headers := jsonb_build_object('apikey',srv_key,'authorization','Bearer '||srv_key,'Content-Type','application/json')
  );

  PERFORM pg_sleep(0.2);
  FOR i IN 1..25 LOOP
    SELECT status_code, content INTO v_status, v_body FROM net._http_response WHERE id = req_id;
    EXIT WHEN v_status IS NOT NULL;
    PERFORM pg_sleep(0.2);
  END LOOP;

  IF v_status BETWEEN 200 AND 299 THEN
    RETURN jsonb_build_object('ok', true, 'status', v_status);
  ELSE
    RAISE EXCEPTION 'auth_delete_failed status=% body=%', v_status, v_body USING ERRCODE = 'P0001';
  END IF;
END;
$function$;

-- 6. admin_warn_user(...) ---------------------------------------------------
-- Requester gate already canonical (is_platform_admin + can_manage_group) — unchanged.
-- Target protection: replace profiles.role reads with is_super_admin()/is_platform_admin().
-- Escalation notification recipients: replace p.role IN ('admin','super_admin') with is_admin_like(p.id).
CREATE OR REPLACE FUNCTION public.admin_warn_user(p_target_user_id uuid, p_reason text, p_report_id uuid DEFAULT NULL::uuid, p_group_id uuid DEFAULT NULL::uuid)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_admin_id UUID := auth.uid();
  v_is_platform_admin BOOLEAN;
  v_can_warn BOOLEAN := false;
  v_current_warning_count INT;
  v_warning_id UUID;
  v_warned_until TIMESTAMPTZ := NOW() + INTERVAL '7 days';
  v_escalated BOOLEAN := false;
  v_tenant_id UUID := current_tenant_id();
BEGIN
  IF NOT is_feature_enabled('user_warnings_enabled') THEN
    RAISE EXCEPTION 'User warnings are currently disabled' USING ERRCODE = '42501';
  END IF;

  IF v_admin_id IS NULL THEN RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000'; END IF;

  v_is_platform_admin := is_platform_admin(v_admin_id);
  IF v_is_platform_admin THEN
    v_can_warn := true;
  ELSIF p_group_id IS NOT NULL THEN
    PERFORM id FROM groups WHERE id = p_group_id AND tenant_id = v_tenant_id;
    IF FOUND THEN
      v_can_warn := can_manage_group(p_group_id, v_admin_id);
    ELSE
      RAISE EXCEPTION 'Group not found';
    END IF;
  END IF;
  IF NOT v_can_warn THEN RAISE EXCEPTION 'You do not have permission to issue warnings' USING ERRCODE = '42501'; END IF;

  -- Target protection (canonical): super_admins cannot be warned; only platform
  -- admins can warn other platform admins.
  IF is_super_admin(p_target_user_id) THEN RAISE EXCEPTION 'Super admins cannot be warned'; END IF;
  IF is_platform_admin(p_target_user_id) AND NOT v_is_platform_admin THEN
    RAISE EXCEPTION 'Only platform admins can warn other platform admins';
  END IF;
  IF p_reason IS NULL OR length(trim(p_reason)) = 0 THEN RAISE EXCEPTION 'Reason is required'; END IF;

  SELECT COALESCE(warning_count, 0) INTO v_current_warning_count
  FROM profiles
  WHERE id = p_target_user_id
    AND tenant_id = v_tenant_id;

  UPDATE profiles
  SET warned_until = v_warned_until,
      warning_reason = p_reason,
      warned_at = NOW(),
      warning_count = v_current_warning_count + 1
  WHERE id = p_target_user_id
    AND tenant_id = v_tenant_id;

  INSERT INTO user_warnings (user_id, reason, report_id, warned_by, warned_until)
  VALUES (p_target_user_id, p_reason, p_report_id, v_admin_id, v_warned_until)
  RETURNING id INTO v_warning_id;

  IF p_report_id IS NOT NULL THEN
    UPDATE reports
    SET status = 'actioned',
        resolution = 'warning',
        resolved_by = v_admin_id,
        resolution_notes = 'Warning issued: ' || p_reason,
        resolved_at = NOW(),
        updated_at = NOW()
    WHERE id = p_report_id
      AND tenant_id = v_tenant_id;
  END IF;

  INSERT INTO notifications (recipient_id, type, type_enum, module, title, body, message, metadata, tenant_id)
  VALUES (p_target_user_id, 'moderation_warning', 'moderation_warning'::notification_type_enum, 'moderation'::notification_module,
    'You have received a warning', 'Your messaging and group access has been suspended for 7 days. Reason: ' || p_reason,
    'Your messaging and group access has been suspended for 7 days. Reason: ' || p_reason,
    jsonb_build_object('warning_id', v_warning_id, 'reason', p_reason, 'warned_until', v_warned_until),
    v_tenant_id);

  IF v_current_warning_count + 1 >= 3 THEN
    v_escalated := true;
    INSERT INTO notifications (recipient_id, type, type_enum, module, title, body, message, metadata, tenant_id)
    SELECT p.id, 'moderation_escalation', 'moderation_escalation'::notification_type_enum, 'moderation'::notification_module,
      'User has 3 warnings — review for block', 'User has received ' || (v_current_warning_count + 1) || ' warnings. Consider blocking this user.',
      'User has received ' || (v_current_warning_count + 1) || ' warnings. Consider blocking this user.',
      jsonb_build_object('target_user_id', p_target_user_id, 'warning_count', v_current_warning_count + 1),
      v_tenant_id
    FROM profiles p
    WHERE is_admin_like(p.id)
      AND p.is_active = true
      AND COALESCE(p.is_deleted, false) = false
      AND p.tenant_id = v_tenant_id;
  END IF;

  INSERT INTO admin_actions (admin_id, action_type, target_type, target_id, description, metadata, tenant_id)
  VALUES (v_admin_id, 'warn_user', 'user', p_target_user_id, 'Issued 7-day warning for: ' || p_reason,
    jsonb_build_object('warning_id', v_warning_id, 'reason', p_reason, 'report_id', p_report_id, 'group_id', p_group_id, 'warning_count', v_current_warning_count + 1, 'escalated', v_escalated),
    v_tenant_id);

  INSERT INTO activity_events (actor_id, category, action_code, action_label, entity_type, entity_id, metadata, tenant_id)
  VALUES (v_admin_id, 'permission', 'user_warned', 'Warned user', 'profile', p_target_user_id,
    jsonb_build_object('reason', p_reason, 'warned_until', v_warned_until, 'warning_count', v_current_warning_count + 1),
    v_tenant_id);

  RETURN jsonb_build_object('success', true, 'warning_id', v_warning_id, 'warned_until', v_warned_until, 'warning_count', v_current_warning_count + 1, 'escalated', v_escalated);
END;
$function$;

-- Re-grant execute to authenticated/service_role (preserve existing grants)
GRANT EXECUTE ON FUNCTION public.fc_is_employer() TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.fc_is_employer_approved(uuid) TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.is_employer_user(uuid) TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.app_can_manage_job_applications(uuid, uuid) TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.admin_delete_user_rpc(uuid) TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.admin_warn_user(uuid, text, uuid, uuid) TO authenticated, service_role;
