-- Canonical public schema baseline (pre-data: types, tables, functions, grants)
-- Generated from pg_dump of the local canonical public schema on 2026-07-28
-- This drops the legacy public schema and recreates the canonical SSOT public schema.

--
-- PostgreSQL database dump
--


-- Dumped from database version 17.6
-- Dumped by pg_dump version 18.1

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET transaction_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;
-- Ensure required extensions exist for the canonical public schema.
CREATE EXTENSION IF NOT EXISTS pgcrypto WITH SCHEMA extensions;
CREATE EXTENSION IF NOT EXISTS "uuid-ossp" WITH SCHEMA extensions;
CREATE EXTENSION IF NOT EXISTS pg_trgm WITH SCHEMA extensions;
CREATE EXTENSION IF NOT EXISTS http WITH SCHEMA extensions;
CREATE EXTENSION IF NOT EXISTS pg_net WITH SCHEMA extensions;
CREATE EXTENSION IF NOT EXISTS pg_cron WITH SCHEMA pg_catalog;
CREATE EXTENSION IF NOT EXISTS moddatetime WITH SCHEMA extensions;
CREATE EXTENSION IF NOT EXISTS pg_stat_statements WITH SCHEMA extensions;
CREATE EXTENSION IF NOT EXISTS pgjwt WITH SCHEMA extensions;


--
-- Name: public; Type: SCHEMA; Schema: -; Owner: -
--

DROP SCHEMA IF EXISTS public CASCADE;
CREATE SCHEMA public;

--
-- Name: contribution_status; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public.contribution_status AS ENUM (
    'pending',
    'payment_submitted',
    'admin_verified',
    'confirmed',
    'failed',
    'cancelled',
    'refunded'
);


--
-- Name: campaign_status; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public.campaign_status AS ENUM (
    'draft',
    'admin_review',
    'active',
    'paused',
    'completed',
    'rejected',
    'cancelled'
);


--
-- Name: alumni_giving_contribution_status; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public.alumni_giving_contribution_status AS ENUM (
    'not_required',
    'pending',
    'payment_submitted',
    'admin_verified',
    'confirmed',
    'failed',
    'cancelled',
    'refunded'
);


--
-- Name: alumni_giving_item_link_type; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public.alumni_giving_item_link_type AS ENUM (
    'event',
    'group',
    'chapter',
    'batch',
    'department',
    'institution'
);


--
-- Name: alumni_giving_item_purpose_type; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public.alumni_giving_item_purpose_type AS ENUM (
    'event_fee',
    'group_campaign',
    'chapter_fund',
    'batch_gift',
    'department_project',
    'institution_general'
);


--
-- Name: alumni_giving_payment_mode; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public.alumni_giving_payment_mode AS ENUM (
    'none',
    'manual',
    'mock'
);


--
-- Name: alumni_giving_item_status; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public.alumni_giving_item_status AS ENUM (
    'draft',
    'admin_review',
    'active',
    'paused',
    'completed',
    'rejected',
    'cancelled'
);


--
-- Name: app_role_enum; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public.app_role_enum AS ENUM (
    'alumni',
    'employer',
    'admin',
    'super_admin',
    'student',
    'mentor'
);


--
-- Name: profile_approval_status; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public.profile_approval_status AS ENUM (
    'pending',
    'approved',
    'rejected'
);


--
-- Name: profile_approval_log_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.profile_approval_log_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;



--
-- Name: application_status_enum; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public.application_status_enum AS ENUM (
    'new',
    'screening',
    'interview',
    'offered',
    'hired',
    'rejected',
    'withdrawn'
);


--
-- Name: audit_scope_type_enum; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public.audit_scope_type_enum AS ENUM (
    'platform',
    'tenant',
    'support_session',
    'system'
);


--
-- Name: digest_frequency_enum; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public.digest_frequency_enum AS ENUM (
    'immediate',
    'hourly',
    'daily',
    'weekly'
);


--
-- Name: import_status_enum; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public.import_status_enum AS ENUM (
    'pending',
    'validating',
    'processing',
    'completed',
    'failed',
    'cancelled',
    'dry_run',
    'preview',
    'rolled_back',
    'inserted',
    'updated',
    'skipped',
    'duplicate',
    'error'
);


--
-- Name: job_status_enum; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public.job_status_enum AS ENUM (
    'draft',
    'published',
    'closed',
    'archived'
);


--
-- Name: mentorship_request_status_enum; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public.mentorship_request_status_enum AS ENUM (
    'pending',
    'accepted',
    'rejected',
    'cancelled'
);


--
-- Name: mentorship_status_enum; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public.mentorship_status_enum AS ENUM (
    'pending',
    'active',
    'paused',
    'completed',
    'cancelled'
);


--
-- Name: notification_channel_enum; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public.notification_channel_enum AS ENUM (
    'in_app',
    'email',
    'sms',
    'push'
);


--
-- Name: notification_event_severity_enum; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public.notification_event_severity_enum AS ENUM (
    'info',
    'warning',
    'error',
    'critical'
);


--
-- Name: notification_status_enum; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public.notification_status_enum AS ENUM (
    'pending',
    'queued',
    'sent',
    'delivered',
    'read',
    'failed',
    'cancelled'
);


--
-- Name: offer_status_enum; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public.offer_status_enum AS ENUM (
    'draft',
    'sent',
    'accepted',
    'declined',
    'expired'
);


--
-- Name: placement_drive_status_enum; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public.placement_drive_status_enum AS ENUM (
    'draft',
    'active',
    'closed',
    'archived'
);


--
-- Name: platform_role_enum; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public.platform_role_enum AS ENUM (
    'platform_owner',
    'platform_admin',
    'implementation_officer'
);


--
-- Name: support_session_status_enum; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public.support_session_status_enum AS ENUM (
    'requested',
    'approved',
    'denied',
    'active',
    'expired',
    'revoked'
);


--
-- Name: support_ticket_priority_enum; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public.support_ticket_priority_enum AS ENUM (
    'low',
    'medium',
    'high',
    'critical'
);


--
-- Name: support_ticket_status_enum; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public.support_ticket_status_enum AS ENUM (
    'open',
    'pending',
    'resolved',
    'closed'
);


--
-- Name: tenant_role_enum; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public.tenant_role_enum AS ENUM (
    'institute_owner',
    'tenant_admin',
    'admin',
    'moderator',
    'staff',
    'placement_officer',
    'faculty',
    'student',
    'alumni',
    'employer',
    'recruiter',
    'mentor',
    'viewer'
);


--
-- Name: tenant_status_enum; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public.tenant_status_enum AS ENUM (
    'discovery',
    'implementation',
    'active',
    'suspended',
    'retirement_pending',
    'retired'
);


--
-- Name: _event_tenant_id(uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public._event_tenant_id(p_event_id uuid) RETURNS uuid
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
  select e.tenant_id
  from public.events e
  where e.id = p_event_id
  limit 1
$$;


--
-- Name: _group_tenant_id(uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public._group_tenant_id(p_group_id uuid) RETURNS uuid
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
  select g.tenant_id from public.groups g where g.id = p_group_id
$$;


--
-- Name: _is_admin(uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public._is_admin(uid uuid) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
    AS $$
  SELECT COALESCE(app_is_admin_of(uid), false);
$$;


--
-- Name: _is_group_member(uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public._is_group_member(p_group_id uuid) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
  select exists (
    select 1
    from public.group_members gm
    where gm.group_id = p_group_id
      and gm.user_id = (select auth.uid() as uid)
  )
$$;


--
-- Name: _is_networking_group_member(uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public._is_networking_group_member(p_networking_group_id uuid) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
  select exists (
    select 1
    from public.networking_group_members ngm
    where ngm.networking_group_id = p_networking_group_id
      and ngm.user_id = (select auth.uid() as uid)
  )
$$;


--
-- Name: _profile_tenant_id(uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public._profile_tenant_id(p_profile_id uuid) RETURNS uuid
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
  select p.tenant_id
  from public.profiles p
  where p.id = p_profile_id
  limit 1
$$;


--
-- Name: accept_group_invite(uuid, uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.accept_group_invite(p_invite_id uuid DEFAULT NULL::uuid, p_group_id uuid DEFAULT NULL::uuid) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_caller_id   uuid := auth.uid();
  v_caller_email text;
  v_invite      public.group_invitations%ROWTYPE;
  v_group       public.groups%ROWTYPE;
BEGIN
  IF v_caller_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '42501';
  END IF;

  SELECT email INTO v_caller_email FROM public.profiles WHERE id = v_caller_id;

  IF p_invite_id IS NOT NULL THEN
    SELECT * INTO v_invite
    FROM public.group_invitations
    WHERE id = p_invite_id
      AND email = lower(v_caller_email)
      AND status = 'pending';
  ELSIF p_group_id IS NOT NULL THEN
    SELECT * INTO v_invite
    FROM public.group_invitations
    WHERE group_id = p_group_id
      AND email = lower(v_caller_email)
      AND status = 'pending'
    ORDER BY created_at DESC
    LIMIT 1;
  ELSE
    RAISE EXCEPTION 'Must provide invite_id or group_id' USING ERRCODE = 'P0001';
  END IF;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'No pending invite found' USING ERRCODE = 'P0001';
  END IF;

  SELECT * INTO v_group FROM public.groups WHERE id = v_invite.group_id;
  IF NOT FOUND OR v_group.is_archived THEN
    RAISE EXCEPTION 'Group is no longer available' USING ERRCODE = 'P0001';
  END IF;

  UPDATE public.group_invitations
  SET status = 'accepted', updated_at = now()
  WHERE id = v_invite.id;

  INSERT INTO public.group_members (group_id, user_id, role, status, joined_at, created_at, updated_at)
  VALUES (v_invite.group_id, v_caller_id, COALESCE(v_invite.role, 'member'), 'active', now(), now(), now())
  ON CONFLICT (group_id, user_id)
  DO UPDATE SET
    role      = EXCLUDED.role,
    status    = 'active',
    joined_at = now(),
    updated_at = now();

  PERFORM public.create_group_notification(
    v_invite.invited_by,
    'group_invite_accepted',
    'Invite Accepted',
    'Your invitation to "' || v_group.name || '" was accepted',
    v_invite.group_id,
    '/groups/' || v_invite.group_id::text,
    jsonb_build_object('invitee_id', v_caller_id)
  );

  PERFORM public.log_group_action(v_invite.group_id, 'invite_accepted', jsonb_build_object('invite_id', v_invite.id));

  RETURN 'accepted';
END;
$$;


--
-- Name: admin_delete_user_rpc(uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.admin_delete_user_rpc(target uuid) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
    AS $$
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
$$;


--
-- Name: admin_review_group(uuid, text, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.admin_review_group(p_group_id uuid, p_action text, p_notes text DEFAULT NULL::text) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_tenant_id uuid;
BEGIN
  SELECT tenant_id INTO v_tenant_id FROM public.groups WHERE id = p_group_id;
  IF v_tenant_id IS NULL THEN
    RAISE EXCEPTION 'Group not found' USING ERRCODE = 'P0002';
  END IF;

  IF NOT public.is_platform_admin() THEN
    RAISE EXCEPTION 'Not authorized' USING ERRCODE = 'insufficient_privilege';
  END IF;

  IF p_action = 'approve' THEN
    UPDATE public.groups
    SET is_approved = true,
        is_rejected = false,
        approval_status = 'approved',
        approved_by = auth.uid(),
        review_notes = p_notes,
        updated_at = now()
    WHERE id = p_group_id AND tenant_id = v_tenant_id;

  ELSIF p_action = 'reject' THEN
    UPDATE public.groups
    SET is_approved = false,
        is_rejected = true,
        approval_status = 'rejected',
        approved_by = auth.uid(),
        rejection_reason = COALESCE(p_notes, ''),
        review_notes = p_notes,
        updated_at = now()
    WHERE id = p_group_id AND tenant_id = v_tenant_id;

  ELSIF p_action = 'reset' THEN
    UPDATE public.groups
    SET is_approved = false,
        is_rejected = false,
        approval_status = 'pending',
        approved_by = NULL,
        review_notes = NULL,
        rejection_reason = NULL,
        updated_at = now()
    WHERE id = p_group_id AND tenant_id = v_tenant_id;

  ELSE
    RAISE EXCEPTION 'Invalid action' USING ERRCODE = '22023';
  END IF;
END;
$$;


--
-- Name: admin_set_job_approval(uuid, boolean, boolean, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.admin_set_job_approval(p_job_id uuid, p_approved boolean, p_rejected boolean DEFAULT false, p_reason text DEFAULT NULL::text) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_uid uuid := auth.uid();
  v_old_status text;
  v_new_status text;
  v_tenant_id uuid;
BEGIN
  PERFORM public.require_feature_flag('jobs_enabled');

  IF v_uid IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  -- Resolve tenant from the job being reviewed.
  SELECT tenant_id INTO v_tenant_id FROM public.jobs WHERE id = p_job_id;
  IF v_tenant_id IS NULL THEN
    RAISE EXCEPTION 'Job not found' USING ERRCODE = 'P0001';
  END IF;

  IF NOT public.has_tenant_permission(v_tenant_id, 'jobs.manage')
     AND NOT public.has_platform_permission('platform.tenants.manage') THEN
    RAISE EXCEPTION 'Not allowed' USING ERRCODE = '42501';
  END IF;

  IF p_approved AND p_rejected THEN
    RAISE EXCEPTION 'Job cannot be both approved and rejected';
  END IF;

  SELECT approval_status INTO v_old_status
  FROM public.jobs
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

  UPDATE public.jobs
  SET approval_status = v_new_status,
      is_approved = (v_new_status = 'approved'),
      is_rejected = (v_new_status = 'rejected'),
      rejection_reason = CASE WHEN v_new_status = 'rejected' THEN p_reason ELSE NULL END,
      reviewed_by = v_uid,
      reviewed_at = now(),
      updated_at = now()
  WHERE id = p_job_id;

  INSERT INTO public.admin_actions (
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


--
-- Name: admin_warn_user(uuid, text, uuid, uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.admin_warn_user(p_target_user_id uuid, p_reason text, p_report_id uuid DEFAULT NULL::uuid, p_group_id uuid DEFAULT NULL::uuid) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
    AS $$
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
$$;


--
-- Name: app_can_manage_job_applications(uuid, uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.app_can_manage_job_applications(p_job_id uuid, p_user_id uuid DEFAULT auth.uid()) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
    AS $$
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
$$;


--
-- Name: app_is_admin_of(uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.app_is_admin_of(p_user uuid) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
    AS $$ SELECT public.is_admin_like(p_user); $$;


--
-- Name: app_profile_is_rejected(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.app_profile_is_rejected() RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
  SELECT EXISTS (
    SELECT 1
    FROM public.profiles
    WHERE id = auth.uid()
      AND lifecycle_status = 'rejected'
  );
$$;


--
-- Name: app_role_of(uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.app_role_of(p_user_id uuid DEFAULT auth.uid()) RETURNS text
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
  SELECT COALESCE(
    (
      SELECT
        CASE
          -- platform-level super admin
          WHEN pm.platform_role IN ('platform_owner', 'platform_admin') THEN 'super_admin'
          -- tenant/institute admins
          WHEN tm.tenant_role IN ('institute_owner', 'tenant_admin', 'admin', 'moderator', 'staff') THEN 'admin'
          -- legacy-specific roles
          WHEN tm.tenant_role = 'placement_officer' THEN 'placement_officer'
          WHEN tm.tenant_role IN ('employer', 'recruiter') THEN 'employer'
          WHEN tm.tenant_role IN ('faculty', 'mentor', 'alumni') THEN 'alumni'
          WHEN tm.tenant_role = 'student' THEN 'student'
          WHEN tm.tenant_role = 'viewer' THEN 'alumni'
          ELSE 'alumni'
        END
      FROM public.tenant_memberships tm
      LEFT JOIN public.platform_memberships pm ON pm.user_id = tm.user_id AND pm.is_active = true
      WHERE tm.user_id = p_user_id
        AND tm.is_active = true
      ORDER BY
        CASE tm.tenant_role
          WHEN 'institute_owner' THEN 1
          WHEN 'tenant_admin' THEN 2
          WHEN 'admin' THEN 3
          WHEN 'moderator' THEN 4
          WHEN 'staff' THEN 5
          WHEN 'placement_officer' THEN 6
          WHEN 'employer' THEN 7
          WHEN 'recruiter' THEN 7
          WHEN 'faculty' THEN 8
          WHEN 'mentor' THEN 8
          WHEN 'alumni' THEN 9
          WHEN 'student' THEN 10
          WHEN 'viewer' THEN 11
          ELSE 99
        END
      LIMIT 1
    ),
    'alumni'
  );
$$;


--
-- Name: approve_group(uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.approve_group(p_group_id uuid) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_caller_id uuid := auth.uid();
  v_group public.groups%ROWTYPE;
BEGIN
  IF v_caller_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '42501';
  END IF;

  IF public.app_role_of(v_caller_id) NOT IN ('admin', 'super_admin') THEN
    RAISE EXCEPTION 'Only site admins can approve groups' USING ERRCODE = '42501';
  END IF;

  SELECT * INTO v_group FROM public.groups WHERE id = p_group_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Group not found' USING ERRCODE = 'P0001';
  END IF;

  UPDATE public.groups
  SET is_approved = true, approval_status = 'approved'
  WHERE id = p_group_id;

  PERFORM public.create_group_notification(
    v_group.created_by,
    'group_approved',
    'Group Approved',
    'Your group "' || v_group.name || '" has been approved!',
    p_group_id,
    NULL,
    '{}'::jsonb
  );

  PERFORM public.log_group_action(p_group_id, 'group_approved', '{}'::jsonb);
END;
$$;


--
-- Name: approve_group_member(uuid, uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.approve_group_member(p_group_id uuid, p_user_id uuid) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_group_name text;
BEGIN
  IF NOT public.can_manage_group(p_group_id, auth.uid()) THEN
    RAISE EXCEPTION 'Not permitted' USING ERRCODE = '42501';
  END IF;

  IF NOT EXISTS (SELECT 1 FROM public.profiles WHERE id = p_user_id) THEN
    RAISE EXCEPTION 'User not found' USING ERRCODE = '22023';
  END IF;

  IF public.is_employer(p_user_id) THEN
    RAISE EXCEPTION 'Employers cannot be group members' USING ERRCODE = '42501';
  END IF;

  SELECT name INTO v_group_name FROM public.groups WHERE id = p_group_id;

  UPDATE public.group_members
  SET status    = 'active',
      joined_at = now(),
      updated_at = now()
  WHERE group_id = p_group_id
    AND user_id  = p_user_id
    AND status   = 'pending';

  IF FOUND THEN
    PERFORM public.create_group_notification_once(
      'group_membership_approved',
      p_user_id,
      p_group_id,
      auth.uid(),
      'Your request to join "' || COALESCE(v_group_name, 'this group') || '" has been approved.',
      'Join request approved',
      '/groups/' || p_group_id::text,
      NULL
    );
  END IF;
END;
$$;


--
-- Name: archive_group(uuid, boolean); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.archive_group(p_group_id uuid, p_archived boolean DEFAULT true) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_user_id uuid := auth.uid();
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '42501';
  END IF;

  IF NOT public.is_group_admin(p_group_id, v_user_id) THEN
    RAISE EXCEPTION 'Only site admins or group admins can archive/unarchive a group' USING ERRCODE = 'P0001';
  END IF;

  IF p_archived THEN
    UPDATE public.groups
    SET is_archived = true, archived_at = now(), updated_at = now()
    WHERE id = p_group_id;
  ELSE
    UPDATE public.groups
    SET is_archived = false, archived_at = null, updated_at = now()
    WHERE id = p_group_id;
  END IF;

  PERFORM public.log_group_action(
    p_group_id,
    CASE WHEN p_archived THEN 'group_archived' ELSE 'group_unarchived' END,
    jsonb_build_object('actor_id', v_user_id)
  );
END;
$$;


--
-- Name: assign_platform_role(uuid, public.platform_role_enum, uuid, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.assign_platform_role(p_target_user_id uuid, p_new_role public.platform_role_enum, p_assigned_tenant_id uuid DEFAULT NULL::uuid, p_reason text DEFAULT NULL::text) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
    AS $$
DECLARE
  v_assignor_id uuid := auth.uid();
  v_previous_role platform_role_enum;
BEGIN
  -- Canonical hierarchy gate (uses can_manage_platform_role from P2).
  IF NOT is_service_role() AND NOT can_manage_platform_role(p_new_role::text) THEN
    RAISE EXCEPTION 'Cannot assign platform role % — insufficient authority',
      p_new_role USING ERRCODE = '42501';
  END IF;

  -- Get previous role for audit (highest-priority active platform role)
  SELECT platform_role INTO v_previous_role
  FROM platform_memberships
  WHERE user_id = p_target_user_id
    AND is_active = true
  ORDER BY CASE platform_role WHEN 'platform_owner' THEN 1 WHEN 'platform_admin' THEN 2 ELSE 3 END
  LIMIT 1;

  -- Deactivate all existing active platform memberships for this user
  -- (platform_memberships unique index is on (user_id, platform_role), so a
  -- user could have multiple roles; "assign" semantics = replace, not add)
  UPDATE platform_memberships
  SET is_active = false, revoked_at = now(), updated_at = now()
  WHERE user_id = p_target_user_id
    AND is_active = true;

  -- Insert the new membership
  INSERT INTO platform_memberships (user_id, platform_role, assigned_tenant_id, granted_by, granted_at)
  VALUES (p_target_user_id, p_new_role, p_assigned_tenant_id, v_assignor_id, now());

  -- Log the assignment (tenant_id = NULL for platform-level)
  INSERT INTO role_assignment_log (tenant_id, target_user_id, assigned_role, previous_role, assigned_by, assignment_type, reason)
  VALUES (NULL, p_target_user_id, p_new_role::text, v_previous_role::text, v_assignor_id, 'platform_grant', p_reason);
END;
$$;


--
-- Name: assign_tenant_role(uuid, uuid, public.tenant_role_enum, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.assign_tenant_role(p_tenant_id uuid, p_target_user_id uuid, p_new_role public.tenant_role_enum, p_reason text DEFAULT NULL::text) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
    AS $$
DECLARE
  v_assignor_id uuid := auth.uid();
  v_previous_role tenant_role_enum;
BEGIN
  -- Canonical hierarchy gate (replaces inline priority + special-case checks).
  IF NOT is_service_role() AND NOT can_assign_tenant_role(p_tenant_id, p_new_role::text) THEN
    RAISE EXCEPTION 'Cannot assign role % on tenant % — insufficient authority',
      p_new_role, p_tenant_id USING ERRCODE = '42501';
  END IF;

  -- Get previous role for audit
  SELECT tenant_role INTO v_previous_role
  FROM tenant_memberships
  WHERE tenant_id = p_tenant_id
    AND user_id = p_target_user_id
    AND is_active = true
  LIMIT 1;

  -- Upsert the membership
  INSERT INTO tenant_memberships (tenant_id, user_id, tenant_role, granted_by, granted_at)
  VALUES (p_tenant_id, p_target_user_id, p_new_role, v_assignor_id, now())
  ON CONFLICT (tenant_id, user_id) WHERE is_active = true
  DO UPDATE SET
    tenant_role = EXCLUDED.tenant_role,
    granted_by = EXCLUDED.granted_by,
    granted_at = EXCLUDED.granted_at,
    updated_at = now();

  -- Log the assignment
  INSERT INTO role_assignment_log (tenant_id, target_user_id, assigned_role, previous_role, assigned_by, assignment_type, reason)
  VALUES (p_tenant_id, p_target_user_id, p_new_role::text, v_previous_role::text, v_assignor_id, 'grant', p_reason);
END;
$$;


--
-- Name: auto_suppress_hard_bounce(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.auto_suppress_hard_bounce() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
BEGIN
  IF NEW.bounced_at IS NOT NULL THEN
    INSERT INTO public.email_suppression (email, user_id, reason, source, details)
    VALUES (
      NEW.recipient_email,
      NEW.recipient_user_id,
      'hard_bounce',
      'webhook',
      jsonb_build_object(
        'bounce_code', NEW.bounce_code,
        'bounce_reason', NEW.bounce_reason,
        'provider_message_id', NEW.provider_message_id
      )
    )
    ON CONFLICT (email) DO UPDATE SET
      reason = 'hard_bounce',
      details = jsonb_build_object(
        'bounce_code', NEW.bounce_code,
        'bounce_reason', NEW.bounce_reason,
        'provider_message_id', NEW.provider_message_id,
        'updated_at', now()
      ),
      updated_at = now();
  END IF;
  RETURN NEW;
END;
$$;


--
-- Name: can_access_feature(uuid, text, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.can_access_feature(p_tenant_id uuid, p_feature_key text, p_action text DEFAULT 'access'::text) RETURNS boolean
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
declare
  v_feature_id uuid;
  v_has_entitlement boolean;
  v_has_permission boolean;
begin
  -- 1. Feature must exist and be active
  select id into v_feature_id
  from public.feature_catalog
  where feature_key = p_feature_key and is_active = true;
  if v_feature_id is null then return false; end if;

  -- 2. Tenant must have entitlement (via package)
  select exists (
    select 1
    from public.tenant_entitlements te
    join public.package_features pf on pf.package_id = te.package_id
    where te.tenant_id = p_tenant_id
      and pf.feature_id = v_feature_id
      and te.is_active = true
      and (te.expires_at is null or te.expires_at > now())
  ) into v_has_entitlement;
  if not v_has_entitlement then return false; end if;

  -- 3. User must have at least one required permission for this feature+action
  select exists (
    select 1
    from public.feature_permission_requirements fpr
    join public.tenant_memberships tm on tm.tenant_id = p_tenant_id and tm.user_id = auth.uid() and tm.is_active = true
    join public.role_permissions rp on rp.role_id = (
      select rc.id from public.role_catalog rc where rc.name = tm.tenant_role::text
    )
    where fpr.feature_id = v_feature_id
      and fpr.action = p_action
      and rp.permission_id = fpr.permission_id
  ) into v_has_permission;
  -- Also check platform-level permissions (platform admins can access all features)
  if not v_has_permission then
    select exists (
      select 1
      from public.feature_permission_requirements fpr
      join public.platform_memberships pm on pm.user_id = auth.uid() and pm.is_active = true
      join public.role_permissions rp on rp.role_id = (
        select rc.id from public.role_catalog rc where rc.name = pm.platform_role::text
      )
      where fpr.feature_id = v_feature_id
        and fpr.action = p_action
        and rp.permission_id = fpr.permission_id
    ) into v_has_permission;
  end if;

  return v_has_permission;
end;
$$;


--
-- Name: can_assign_tenant_role(uuid, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.can_assign_tenant_role(p_tenant_id uuid, p_target_role text) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
    AS $$
  SELECT
    CASE
      WHEN is_service_role() THEN true
      ELSE EXISTS (
        SELECT 1
        FROM tenant_memberships tm
        WHERE tm.tenant_id = p_tenant_id
          AND tm.user_id = auth.uid()
          AND tm.is_active = true
          AND get_role_priority(p_target_role) IS NOT NULL
          AND get_role_priority(p_target_role) > get_role_priority(tm.tenant_role::text)
          AND (p_target_role <> 'tenant_admin'    OR tm.tenant_role = 'institute_owner')
          AND (p_target_role <> 'institute_owner' OR tm.tenant_role = 'institute_owner')
      )
    END
$$;


--
-- Name: can_manage_group(uuid, uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.can_manage_group(p_group_id uuid, p_user_id uuid DEFAULT auth.uid()) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
  SELECT public.is_platform_admin(p_user_id)
      OR public.is_group_admin(p_group_id, p_user_id)
      OR public.is_group_moderator(p_group_id, p_user_id);
$$;


--
-- Name: can_manage_platform_role(text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.can_manage_platform_role(p_target_role text) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
    AS $$
  SELECT
    CASE
      WHEN is_service_role() THEN true
      ELSE EXISTS (
        SELECT 1
        FROM platform_memberships pm
        WHERE pm.user_id = auth.uid()
          AND pm.is_active = true
          AND get_role_priority(p_target_role) IS NOT NULL
          AND (
            pm.platform_role = 'platform_owner'
            OR (pm.platform_role = 'platform_admin'
                AND get_role_priority(p_target_role) > get_role_priority('platform_admin'))
          )
      )
    END
$$;


--
-- Name: cancel_group_invite(uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.cancel_group_invite(p_invite_id uuid) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_caller_id uuid := auth.uid();
  v_invite    public.group_invitations%ROWTYPE;
BEGIN
  IF v_caller_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '42501';
  END IF;

  SELECT * INTO v_invite
  FROM public.group_invitations
  WHERE id = p_invite_id
    AND status = 'pending';

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Invite not found or already processed' USING ERRCODE = 'P0001';
  END IF;

  IF v_invite.invited_by <> v_caller_id AND NOT public.is_group_admin(v_invite.group_id, v_caller_id) THEN
    RAISE EXCEPTION 'Only the inviter or a group admin can cancel this invite' USING ERRCODE = '42501';
  END IF;

  UPDATE public.group_invitations
  SET status = 'revoked', updated_at = now()
  WHERE id = p_invite_id;

  RETURN 'revoked';
END;
$$;


--
-- Name: cancel_group_join_request(uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.cancel_group_join_request(p_group_id uuid) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '42501';
  END IF;

  DELETE FROM public.group_members
  WHERE group_id = p_group_id
    AND user_id  = auth.uid()
    AND status   = 'pending';
END;
$$;


--
-- Name: check_news_comment_rate_limit(uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.check_news_comment_rate_limit(p_user_id uuid DEFAULT auth.uid()) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
  SELECT COUNT(*) < 10
  FROM public.news_comments
  WHERE user_id = p_user_id
    AND created_at > (now() - interval '1 hour');
$$;


--
-- Name: check_notification_rate_limit(uuid, text, text, integer); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.check_notification_rate_limit(p_recipient_id uuid, p_notification_type text, p_channel text, p_max_per_hour integer DEFAULT 10) RETURNS integer
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_count integer;
BEGIN
  SELECT COUNT(*) INTO v_count
  FROM public.notification_delivery_log ndl
  JOIN public.notifications n ON n.id = ndl.notification_id
  WHERE n.user_id = p_recipient_id
    AND n.notification_type = p_notification_type
    AND ndl.channel = p_channel::public.notification_channel_enum
    AND ndl.created_at >= now() - interval '1 hour';

  RETURN GREATEST(0, p_max_per_hour - v_count);
END;
$$;


--
-- Name: check_notification_rate_limit_v2(uuid, text, text, text, integer, integer); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.check_notification_rate_limit_v2(p_recipient_id uuid, p_notification_type text, p_channel text, p_severity text DEFAULT 'P2_medium'::text, p_max_per_hour integer DEFAULT 10, p_max_per_day integer DEFAULT 50) RETURNS boolean
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_hourly_count integer;
  v_daily_count integer;
BEGIN
  IF p_severity IN ('P0_critical', 'P1_high') THEN
    RETURN true;
  END IF;

  SELECT COUNT(*) INTO v_hourly_count
  FROM public.notification_delivery_log ndl
  JOIN public.notifications n ON n.id = ndl.notification_id
  WHERE n.user_id = p_recipient_id
    AND n.notification_type = p_notification_type
    AND ndl.channel = p_channel::public.notification_channel_enum
    AND ndl.created_at >= now() - interval '1 hour';

  IF v_hourly_count >= p_max_per_hour THEN
    RETURN false;
  END IF;

  SELECT COUNT(*) INTO v_daily_count
  FROM public.notification_delivery_log ndl
  JOIN public.notifications n ON n.id = ndl.notification_id
  WHERE n.user_id = p_recipient_id
    AND n.notification_type = p_notification_type
    AND ndl.channel = p_channel::public.notification_channel_enum
    AND ndl.created_at >= now() - interval '1 day';

  RETURN v_daily_count < p_max_per_day;
END;
$$;


--
-- Name: check_rate_limit(uuid, text, integer, integer); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.check_rate_limit(p_user_id uuid, p_action text, p_max_tokens integer, p_refill_interval_seconds integer DEFAULT 60) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_bucket RECORD;
  v_now TIMESTAMPTZ := NOW();
  v_refill_amount INTEGER;
  v_allowed BOOLEAN := false;
BEGIN
  SELECT * INTO v_bucket
  FROM public.rate_limit_buckets
  WHERE user_id = p_user_id::text AND action = p_action
  FOR UPDATE;

  IF v_bucket IS NULL THEN
    INSERT INTO public.rate_limit_buckets (user_id, action, tokens, last_refill)
    VALUES (p_user_id::text, p_action, p_max_tokens - 1, v_now);
    RETURN jsonb_build_object('allowed', true, 'remaining', p_max_tokens - 1);
  END IF;

  v_refill_amount := FLOOR(EXTRACT(EPOCH FROM (v_now - v_bucket.last_refill)) / p_refill_interval_seconds);
  IF v_refill_amount > 0 THEN
    v_bucket.tokens := LEAST(v_bucket.tokens + v_refill_amount, p_max_tokens);
    v_bucket.last_refill := v_now;
  END IF;

  IF v_bucket.tokens > 0 THEN
    v_bucket.tokens := v_bucket.tokens - 1;
    v_allowed := true;
  END IF;

  UPDATE public.rate_limit_buckets
  SET tokens = v_bucket.tokens, last_refill = v_bucket.last_refill
  WHERE id = v_bucket.id;

  RETURN jsonb_build_object('allowed', v_allowed, 'remaining', v_bucket.tokens, 'action', p_action);
END;
$$;


--
-- Name: check_rate_limit_db(text, text, integer, integer); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.check_rate_limit_db(p_action text, p_user_id text, p_max_tokens integer, p_refill_seconds integer) RETURNS TABLE(allowed boolean, remaining integer, reset_at timestamp with time zone)
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_bucket public.rate_limit_buckets%ROWTYPE;
  v_now timestamptz := now();
  v_refill_interval interval := make_interval(secs => p_refill_seconds);
BEGIN
  SELECT * INTO v_bucket
  FROM public.rate_limit_buckets
  WHERE user_id = p_user_id AND action = p_action
  FOR UPDATE;

  IF NOT FOUND THEN
    INSERT INTO public.rate_limit_buckets(user_id, action, tokens, last_refill)
    VALUES (p_user_id, p_action, p_max_tokens - 1, v_now);
    RETURN QUERY SELECT true, p_max_tokens - 1, v_now + v_refill_interval;
    RETURN;
  END IF;

  IF v_now - v_bucket.last_refill >= v_refill_interval THEN
    v_bucket.tokens := p_max_tokens - 1;
    v_bucket.last_refill := v_now;
    UPDATE public.rate_limit_buckets
    SET tokens = v_bucket.tokens, last_refill = v_bucket.last_refill
    WHERE id = v_bucket.id;
    RETURN QUERY SELECT true, v_bucket.tokens, v_now + v_refill_interval;
    RETURN;
  END IF;

  IF v_bucket.tokens > 0 THEN
    v_bucket.tokens := v_bucket.tokens - 1;
    UPDATE public.rate_limit_buckets
    SET tokens = v_bucket.tokens
    WHERE id = v_bucket.id;
    RETURN QUERY SELECT true, v_bucket.tokens, v_bucket.last_refill + v_refill_interval;
    RETURN;
  END IF;

  RETURN QUERY SELECT false, 0, v_bucket.last_refill + v_refill_interval;
END;
$$;


--
-- Name: check_rate_limit_db(text, uuid, integer, integer); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.check_rate_limit_db(p_action text, p_user_id uuid, p_max_tokens integer, p_refill_seconds integer) RETURNS TABLE(allowed boolean, remaining integer, reset_at timestamp with time zone)
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_bucket public.rate_limit_buckets%ROWTYPE;
  v_now timestamptz := now();
  v_refill_interval interval := make_interval(secs => p_refill_seconds);
BEGIN
  -- Lock the bucket row for the user/action pair.
  SELECT * INTO v_bucket
  FROM public.rate_limit_buckets
  WHERE user_id = p_user_id AND action = p_action
  FOR UPDATE;

  IF NOT FOUND THEN
    -- No bucket exists: create one with one token consumed.
    INSERT INTO public.rate_limit_buckets(user_id, action, tokens, last_refill)
    VALUES (p_user_id, p_action, p_max_tokens - 1, v_now);
    RETURN QUERY SELECT true, p_max_tokens - 1, v_now + v_refill_interval;
    RETURN;
  END IF;

  -- Refill bucket if the window has elapsed.
  IF v_now - v_bucket.last_refill >= v_refill_interval THEN
    v_bucket.tokens := p_max_tokens - 1;
    v_bucket.last_refill := v_now;
    UPDATE public.rate_limit_buckets
    SET tokens = v_bucket.tokens, last_refill = v_bucket.last_refill
    WHERE id = v_bucket.id;
    RETURN QUERY SELECT true, v_bucket.tokens, v_now + v_refill_interval;
    RETURN;
  END IF;

  IF v_bucket.tokens > 0 THEN
    v_bucket.tokens := v_bucket.tokens - 1;
    UPDATE public.rate_limit_buckets
    SET tokens = v_bucket.tokens
    WHERE id = v_bucket.id;
    RETURN QUERY SELECT true, v_bucket.tokens, v_bucket.last_refill + v_refill_interval;
    RETURN;
  END IF;

  -- No tokens left, deny.
  RETURN QUERY SELECT false, 0, v_bucket.last_refill + v_refill_interval;
END;
$$;


SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: campaign_contributions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.campaign_contributions (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    campaign_id uuid NOT NULL,
    contributor_id uuid NOT NULL,
    amount numeric(12,2) NOT NULL,
    currency text DEFAULT 'INR'::text NOT NULL,
    status public.contribution_status DEFAULT 'pending'::public.contribution_status,
    is_anonymous boolean DEFAULT false,
    donor_note text,
    proof_reference text,
    proof_upload_url text,
    submitted_at timestamp with time zone,
    verified_by uuid,
    verified_at timestamp with time zone,
    verification_notes text,
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone DEFAULT now(),
    tenant_id uuid NOT NULL
);

ALTER TABLE ONLY public.campaign_contributions FORCE ROW LEVEL SECURITY;


--
-- Name: confirm_campaign_contribution(uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.confirm_campaign_contribution(p_contribution_id uuid) RETURNS public.campaign_contributions
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_record public.campaign_contributions%ROWTYPE;
  v_campaign public.group_campaigns%ROWTYPE;
  v_old_status text;
  v_tenant_id uuid;
BEGIN
  SELECT * INTO v_record FROM public.campaign_contributions WHERE id = p_contribution_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Contribution not found';
  END IF;

  SELECT * INTO v_campaign FROM public.group_campaigns WHERE id = v_record.campaign_id;
  v_tenant_id := v_campaign.tenant_id;

  IF NOT (
    public.has_platform_permission('platform.tenants.manage')
    OR public.has_tenant_permission(v_tenant_id, 'tenant.members.manage')
    OR public.is_group_admin(v_campaign.group_id, auth.uid())
  ) THEN
    RAISE EXCEPTION 'Admin or group admin access required';
  END IF;

  IF v_record.status != 'admin_verified' THEN
    RAISE EXCEPTION 'Can only confirm admin_verified contributions. Current: %', v_record.status;
  END IF;

  v_old_status := v_record.status;

  UPDATE public.campaign_contributions
  SET status = 'confirmed', updated_at = now()
  WHERE id = p_contribution_id
  RETURNING * INTO v_record;

  BEGIN
    INSERT INTO public.audit_events (
      scope_type, tenant_id, actor_id, action_code,
      entity_type, entity_id, before_data, after_data, metadata
    ) VALUES (
      'tenant', v_tenant_id, auth.uid(), 'campaign_contribution_confirmed',
      'campaign_contribution', p_contribution_id,
      jsonb_build_object('status', v_old_status),
      jsonb_build_object('status', 'confirmed'),
      jsonb_build_object('campaign_id', v_record.campaign_id, 'contributor_id', v_record.contributor_id)
    );
  EXCEPTION WHEN OTHERS THEN NULL;
  END;

  RETURN v_record;
END;
$$;


--
-- Name: create_group_and_add_admin(text, text, boolean, text[]); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.create_group_and_add_admin(group_name text, group_description text, group_is_private boolean, group_tags text[]) RETURNS uuid
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_user_id  uuid := auth.uid();
  v_role     text;
  v_group_id uuid;
  v_admin    record;
  v_limit    int;
  v_tenant_id uuid;
BEGIN
  PERFORM public.require_feature_flag('groups_enabled');

  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '42501';
  END IF;

  v_role := public.app_role_of(v_user_id);

  v_limit := CASE
    WHEN v_role IN ('admin', 'super_admin') THEN 50
    ELSE 5
  END;

  PERFORM public.increment_group_rate_limit('group_create', v_limit, '1 day');

  IF v_role NOT IN ('alumni', 'admin', 'super_admin') THEN
    RAISE EXCEPTION 'Only alumni or admins can create groups' USING ERRCODE = '42501';
  END IF;

  IF NOT public.fc_is_fully_approved(v_user_id) OR public.app_profile_is_rejected() THEN
    RAISE EXCEPTION 'Profile is not approved to create groups' USING ERRCODE = '42501';
  END IF;

  v_tenant_id := public.current_tenant_id();

  INSERT INTO public.groups (
    tenant_id,
    name,
    description,
    is_private,
    visibility,
    tags,
    created_by,
    is_approved,
    approval_status,
    is_rejected,
    alumni_only,
    metadata
  )
  VALUES (
    v_tenant_id,
    trim(group_name),
    coalesce(trim(group_description), ''),
    coalesce(group_is_private, false),
    CASE WHEN coalesce(group_is_private, false) THEN 'private' ELSE 'tenant' END,
    coalesce(group_tags, ARRAY[]::text[]),
    v_user_id,
    false,
    'pending',
    false,
    false,
    '{}'::jsonb
  )
  RETURNING id INTO v_group_id;

  -- Notify platform / tenant admins that a group is pending approval
  FOR v_admin IN
    SELECT user_id AS id
    FROM public.platform_memberships
    WHERE platform_role IN ('platform_owner'::public.platform_role_enum, 'platform_admin'::public.platform_role_enum)
      AND is_active = true
    UNION
    SELECT user_id AS id
    FROM public.tenant_memberships
    WHERE tenant_id = v_tenant_id
      AND tenant_role IN ('admin'::public.tenant_role_enum, 'tenant_admin'::public.tenant_role_enum, 'institute_owner'::public.tenant_role_enum)
      AND is_active = true
  LOOP
    PERFORM public.create_group_notification_once(
      'group',
      v_admin.id,
      v_group_id,
      v_user_id,
      'New group "' || coalesce(trim(group_name), 'this group') || '" is pending approval.',
      'New group pending approval',
      '/admin/groups/' || v_group_id::text,
      300
    );
  END LOOP;

  -- Add creator as admin
  INSERT INTO public.group_members (group_id, user_id, role, status, joined_at, created_at, updated_at)
  VALUES (v_group_id, v_user_id, 'admin', 'active', now(), now(), now())
  ON CONFLICT (group_id, user_id)
  DO UPDATE SET
    role      = EXCLUDED.role,
    status    = EXCLUDED.status,
    joined_at = EXCLUDED.joined_at,
    updated_at = now();

  RETURN v_group_id;
END;
$$;


--
-- Name: create_group_notification(uuid, text, text, text, uuid, text, jsonb); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.create_group_notification(p_recipient_id uuid, p_type text, p_title text, p_message text, p_group_id uuid DEFAULT NULL::uuid, p_link text DEFAULT NULL::text, p_metadata jsonb DEFAULT '{}'::jsonb) RETURNS uuid
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
BEGIN
  PERFORM public.require_feature_flag('groups_enabled');

  RETURN public.notify_user(
    p_recipient_id,
    p_type,
    p_title,
    p_message,
    COALESCE(p_link, '/groups/' || p_group_id::text),
    p_metadata || jsonb_build_object('group_id', p_group_id::text)
  );
END;
$$;


--
-- Name: create_group_notification_once(text, uuid, uuid, uuid, text, text, text, integer); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.create_group_notification_once(p_type text, p_target_profile_id uuid, p_group_id uuid, p_subject_user_id uuid, p_message text, p_title text, p_link text, p_dedupe_seconds integer DEFAULT NULL::integer) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_now timestamptz := now();
  v_recent_exists boolean := false;
BEGIN
  PERFORM public.require_feature_flag('groups_enabled');

  IF p_dedupe_seconds IS NOT NULL THEN
    SELECT EXISTS (
      SELECT 1
      FROM public.notifications n
      WHERE n.user_id = p_target_profile_id
        AND n.notification_type = p_type
        AND n.payload @> jsonb_build_object('group_id', p_group_id::text, 'subject_user_id', COALESCE(p_subject_user_id::text, ''))
        AND n.created_at >= v_now - (p_dedupe_seconds || ' seconds')::interval
    )
    INTO v_recent_exists;

    IF v_recent_exists THEN
      RETURN;
    END IF;
  END IF;

  PERFORM public.notify_user(
    p_target_profile_id,
    p_type,
    p_title,
    p_message,
    COALESCE(p_link, '/groups/' || p_group_id::text),
    jsonb_build_object('group_id', p_group_id::text, 'subject_user_id', COALESCE(p_subject_user_id::text, ''))
  );
END;
$$;


--
-- Name: current_tenant_id(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.current_tenant_id() RETURNS uuid
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
  select tm.tenant_id
  from public.tenant_memberships tm
  where tm.user_id = (select auth.uid() as uid)
    and tm.is_active = true
    and tm.is_default = true
  limit 1
$$;


--
-- Name: delete_group_secure(uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.delete_group_secure(p_group_id uuid) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_caller_id uuid := auth.uid();
  v_group public.groups%ROWTYPE;
  v_member_count bigint;
BEGIN
  IF v_caller_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '42501';
  END IF;

  IF public.app_role_of(v_caller_id) != 'super_admin' THEN
    RAISE EXCEPTION 'Only super admins can delete groups' USING ERRCODE = '42501';
  END IF;

  SELECT * INTO v_group FROM public.groups WHERE id = p_group_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Group not found' USING ERRCODE = 'P0001';
  END IF;

  SELECT count(*) INTO v_member_count FROM public.group_members WHERE group_id = p_group_id;

  PERFORM public.log_group_action(
    p_group_id,
    'group_deleted',
    jsonb_build_object('group_name', v_group.name, 'member_count', v_member_count)
  );

  DELETE FROM public.group_posts       WHERE group_id = p_group_id;
  DELETE FROM public.group_polls       WHERE group_id = p_group_id;
  DELETE FROM public.group_resources   WHERE group_id = p_group_id;
  DELETE FROM public.group_documents   WHERE group_id = p_group_id;
  DELETE FROM public.group_invitations WHERE group_id = p_group_id;
  DELETE FROM public.group_memberships WHERE group_id = p_group_id;
  DELETE FROM public.group_members     WHERE group_id = p_group_id;
  DELETE FROM public.event_groups      WHERE group_id = p_group_id;
  DELETE FROM public.groups            WHERE id       = p_group_id;
END;
$$;


--
-- Name: detect_security_anomalies(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.detect_security_anomalies() RETURNS TABLE(user_id uuid, score numeric, anomaly_type text, details jsonb)
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
  SELECT NULL::uuid, 0::numeric, NULL::text, NULL::jsonb WHERE false;
$$;


--
-- Name: fc_has_active_support_access(uuid, text, uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.fc_has_active_support_access(p_tenant_id uuid, p_required_sensitivity text DEFAULT 'metadata'::text, p_user_id uuid DEFAULT auth.uid()) RETURNS boolean
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
begin
  return exists (
    select 1
    from public.support_access_sessions s
    where s.tenant_id = p_tenant_id
      and (s.requested_by = p_user_id or s.approved_by = p_user_id)
      and s.status in ('approved','active')
      and (s.starts_at is null or s.starts_at <= now())
      and (s.expires_at is null or s.expires_at > now())
      and public.fc_support_sensitivity_permits(p_required_sensitivity, s.sensitivity_level)
  );
end
$$;


--
-- Name: fc_is_conversation_admin(uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.fc_is_conversation_admin(p_conversation_id uuid) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
  select exists (
    select 1
    from public.conversation_members cm
    where cm.conversation_id = p_conversation_id
      and cm.user_id = (select auth.uid() as uid)
      and cm.role in ('owner', 'admin')
  )
$$;


--
-- Name: fc_is_conversation_participant(uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.fc_is_conversation_participant(p_conversation_id uuid) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
  select exists (
    select 1
    from public.conversation_participants cp
    where cp.conversation_id = p_conversation_id
      and cp.user_id = (select auth.uid() as uid)
  )
$$;


--
-- Name: fc_is_dm_participant(uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.fc_is_dm_participant(p_dm_thread_id uuid) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
  select exists (
    select 1
    from public.dm_participants dp
    where dp.dm_thread_id = p_dm_thread_id
      and dp.user_id = (select auth.uid() as uid)
  )
$$;


--
-- Name: fc_is_employer(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.fc_is_employer() RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
    AS $$
  SELECT has_any_tenant_permission_for_user(auth.uid(), 'jobs.manage');
$$;


--
-- Name: fc_is_employer_approved(uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.fc_is_employer_approved(p_user_id uuid DEFAULT auth.uid()) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
    AS $$
  SELECT has_any_tenant_permission_for_user(COALESCE(p_user_id, auth.uid()), 'jobs.manage')
     AND fc_is_fully_approved(COALESCE(p_user_id, auth.uid()));
$$;


--
-- Name: fc_is_fully_approved(uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.fc_is_fully_approved(p_user_id uuid DEFAULT auth.uid()) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
  SELECT COALESCE(
    (SELECT lifecycle_status = 'active'
     FROM public.profiles
     WHERE id = p_user_id),
    false
  );
$$;


--
-- Name: fc_is_mentee_profile_owner(uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.fc_is_mentee_profile_owner(p_profile_id uuid) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
  select exists (
    select 1
    from public.mentee_profiles mp
    where mp.id = p_profile_id
      and mp.user_id = (select auth.uid() as uid)
  )
$$;


--
-- Name: fc_is_mentor_profile_owner(uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.fc_is_mentor_profile_owner(p_profile_id uuid) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
  select exists (
    select 1
    from public.mentor_profiles mp
    where mp.id = p_profile_id
      and mp.user_id = (select auth.uid() as uid)
  )
$$;


--
-- Name: fc_is_mentorship_participant(uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.fc_is_mentorship_participant(p_mentorship_id uuid) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
  select exists (
    select 1
    from public.mentorships m
    where m.id = p_mentorship_id
      and (
        m.mentor_id = (select auth.uid() as uid)
        or m.mentee_id = (select auth.uid() as uid)
      )
  )
$$;


--
-- Name: fc_is_placement_staff(uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.fc_is_placement_staff(p_tenant_id uuid) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
  select public.has_tenant_permission(p_tenant_id, 'tenant.placement.manage')
$$;


--
-- Name: fc_is_relationship_participant(uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.fc_is_relationship_participant(p_relationship_id uuid) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
  select exists (
    select 1
    from public.mentorship_relationships mr
    join public.mentorships m on m.id = mr.mentorship_id
    where mr.id = p_relationship_id
      and (
        m.mentor_id = (select auth.uid() as uid)
        or m.mentee_id = (select auth.uid() as uid)
      )
  )
$$;


--
-- Name: fc_is_tenant_member(uuid, uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.fc_is_tenant_member(p_tenant_id uuid, p_user_id uuid DEFAULT auth.uid()) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
  select exists (
    select 1
    from public.tenant_memberships tm
    where tm.user_id = p_user_id
      and tm.tenant_id = p_tenant_id
      and tm.is_active = true
  )
$$;


--
-- Name: fc_mentorship_request_user(uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.fc_mentorship_request_user(p_request_id uuid) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
  select exists (
    select 1
    from public.mentorship_requests r
    where r.id = p_request_id
      and (
        r.requester_id = (select auth.uid() as uid)
        or r.requested_user_id = (select auth.uid() as uid)
      )
  )
$$;


--
-- Name: fc_support_can_read_messages(uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.fc_support_can_read_messages(p_tenant_id uuid) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
  select exists (
    select 1
    from public.support_access_sessions s
    where s.tenant_id = p_tenant_id
      and s.requested_by = (select auth.uid() as uid)
      and s.approved_by is not null
      and s.status = 'active'
      and (s.expires_at is null or s.expires_at > now())
      and (s.starts_at is null or s.starts_at <= now())
      and s.sensitivity_level in ('content', 'messages', 'full', 'break_glass')
  )
$$;


--
-- Name: fc_support_sensitivity_permits(text, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.fc_support_sensitivity_permits(p_required text, p_granted text) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
  select
    case
      when p_granted is null then false
      when p_granted = 'critical' then true
      when p_granted = 'sensitive' and p_required in ('metadata','read_only','sensitive') then true
      when p_granted = 'read_only' and p_required in ('metadata','read_only') then true
      when p_granted = 'metadata' and p_required = 'metadata' then true
      else false
    end
$$;


--
-- Name: fc_tenant_module_enabled(uuid, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.fc_tenant_module_enabled(p_tenant_id uuid, p_module_key text) RETURNS boolean
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
begin
  return exists (
    select 1
    from public.tenant_module_entitlements te
    join public.module_catalog mc on mc.module_key = te.module_key
    where te.tenant_id = p_tenant_id
      and te.module_key = p_module_key
      and te.is_enabled = true
      and mc.is_active = true
  );
end
$$;


--
-- Name: fc_tenant_visible(uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.fc_tenant_visible(p_tenant_id uuid) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
  select
    public.fc_is_tenant_member(p_tenant_id)
    or public.fc_has_active_support_access(p_tenant_id, 'metadata')
    or public.has_platform_permission('platform.tenants.manage')
$$;


--
-- Name: get_active_smtp_settings(uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.get_active_smtp_settings(p_tenant_id uuid DEFAULT NULL::uuid) RETURNS TABLE(id uuid, provider_name text, smtp_host text, smtp_port integer, smtp_username text, from_email text, from_name text, reply_to_email text, daily_limit integer, rate_limit_per_second integer, is_active boolean)
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_tenant_id uuid;
BEGIN
  v_tenant_id := COALESCE(p_tenant_id, (
    SELECT default_tenant_id FROM public.profiles WHERE id = auth.uid()
  ));

  IF NOT public.has_tenant_permission(v_tenant_id, 'tenant.settings.manage')
     AND NOT public.has_platform_permission('platform.tenants.manage') THEN
    RAISE EXCEPTION 'Unauthorized: settings access required';
  END IF;

  RETURN QUERY
  SELECT
    s.id,
    s.provider_name,
    s.smtp_host,
    s.smtp_port,
    s.smtp_username,
    s.from_email,
    s.from_name,
    s.reply_to_email,
    s.daily_limit,
    s.rate_limit_per_second,
    s.is_active
  FROM public.smtp_settings s
  WHERE s.tenant_id = v_tenant_id AND s.is_active = TRUE
  LIMIT 1;
END;
$$;


--
-- Name: get_actor_role(uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.get_actor_role(p_user_id uuid DEFAULT auth.uid()) RETURNS text
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
  SELECT public.app_role_of(p_user_id);
$$;


--
-- Name: get_admin_unread_count(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.get_admin_unread_count() RETURNS bigint
    LANGUAGE sql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
  -- Count in-app notifications with admin audience in payload.
  SELECT COUNT(*)::bigint
  FROM public.notifications
  WHERE user_id = auth.uid()
    AND is_read = false
    AND channel = 'in_app'::public.notification_channel_enum
    AND payload ->> 'audience' = 'admin';
$$;


--
-- Name: get_app_context(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.get_app_context() RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
declare
  v_result jsonb;
  v_uid uuid := auth.uid();
begin
  if v_uid is null then
    return jsonb_build_object('authenticated', false);
  end if;

  select jsonb_build_object(
    'authenticated', true,
    'user_id', v_uid,
    'active_tenant_id', public.current_tenant_id(),
    'platform_roles', (
      select jsonb_agg(jsonb_build_object(
        'role', pm.platform_role::text,
        'is_active', pm.is_active
      ))
      from public.platform_memberships pm
      where pm.user_id = v_uid and pm.is_active = true
    ),
    'tenant_roles', (
      select jsonb_agg(jsonb_build_object(
        'tenant_id', tm.tenant_id,
        'role', tm.tenant_role::text,
        'is_default', tm.is_default,
        'is_active', tm.is_active
      ))
      from public.tenant_memberships tm
      where tm.user_id = v_uid and tm.is_active = true
    ),
    'permissions', (
      select jsonb_agg(distinct pc.name)
      from (
        select pc.name
        from public.platform_memberships pm
        join public.role_permissions rp on rp.role_id = (
          select rc.id from public.role_catalog rc where rc.name = pm.platform_role::text
        )
        join public.permission_catalog pc on pc.id = rp.permission_id
        where pm.user_id = v_uid and pm.is_active = true
        union all
        select pc.name
        from public.tenant_memberships tm
        join public.role_permissions rp on rp.role_id = (
          select rc.id from public.role_catalog rc where rc.name = tm.tenant_role::text
        )
        join public.permission_catalog pc on pc.id = rp.permission_id
        where tm.user_id = v_uid and tm.is_active = true
      ) pc
    ),
    'entitlements', (
      select jsonb_agg(distinct jsonb_build_object(
        'feature_key', pf.feature_key,
        'is_enabled', pf.is_included,
        'is_addon', pf.is_addon,
        'module', fc.module,
        'display_name', fc.display_name
      ))
      from public.tenant_entitlements te
      join public.package_features pf on pf.package_id = te.package_id
      left join public.feature_catalog fc on fc.feature_key = pf.feature_key
      where te.is_active = true
        and (te.expires_at is null or te.expires_at > now())
        and pf.is_included = true
    )
  ) into v_result;

  return v_result;
end;
$$;


--
-- Name: get_current_user_flags(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.get_current_user_flags() RETURNS TABLE(id uuid, role text, lifecycle_status text, is_fully_approved boolean)
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
  SELECT
    p.id,
    (SELECT tm.tenant_role::text
     FROM public.tenant_memberships tm
     WHERE tm.user_id = p.id AND tm.is_active = true AND tm.is_default = true
     LIMIT 1
    ) AS role,
    p.lifecycle_status::text AS lifecycle_status,
    (p.lifecycle_status = 'active') AS is_fully_approved
  FROM public.profiles p
  WHERE p.id = auth.uid();
$$;


--
-- Name: get_expired_jobs_admin(integer, integer, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.get_expired_jobs_admin(p_limit integer DEFAULT 50, p_offset integer DEFAULT 0, p_search text DEFAULT NULL::text) RETURNS TABLE(id uuid, title text, description text, company_id uuid, company_name text, company_logo_url text, location text, job_type text, experience_level text, department text, application_deadline timestamp with time zone, deadline timestamp with time zone, expires_at timestamp with time zone, status text, is_active boolean, is_approved boolean, posted_by uuid, created_by uuid, created_at timestamp with time zone)
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
  WITH me AS (SELECT auth.uid() AS uid),
  gate AS (
    SELECT public.get_user_role((SELECT uid FROM me)) IN ('admin','super_admin') AS ok
  ),
  base AS (
    SELECT
      j.id,
      j.title,
      j.description,
      j.company_id,
      c.name AS company_name,
      c.logo_url AS company_logo_url,
      j.location,
      j.job_type,
      j.experience_required AS experience_level,
      NULL::text AS department,
      j.application_deadline,
      COALESCE(j.closes_at, j.application_deadline) AS deadline,
      j.closes_at AS expires_at,
      j.status,
      j.is_active,
      j.is_approved,
      j.created_by AS posted_by,
      j.created_by,
      j.created_at
    FROM public.jobs j
    LEFT JOIN public.companies c ON c.id = j.company_id
    WHERE (
      j.application_deadline IS NOT NULL AND j.application_deadline < now()
      OR COALESCE(j.closes_at, j.application_deadline) < now()
    )
    AND (
      p_search IS NULL OR p_search = '' OR
      j.title ILIKE ('%' || p_search || '%') OR
      c.name ILIKE ('%' || p_search || '%')
    )
  )
  SELECT *
  FROM base
  WHERE (SELECT ok FROM gate)
  ORDER BY COALESCE(deadline, application_deadline, expires_at) DESC NULLS LAST
  OFFSET GREATEST(p_offset, 0)
  LIMIT GREATEST(p_limit, 1);
$$;


--
-- Name: get_job_details(uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.get_job_details(p_id uuid) RETURNS TABLE(id uuid, title text, description text, company_name text, company_logo_url text, logo_url text, location text, job_type text, department text, experience_level text, industry text, status text, is_active boolean, is_approved boolean, is_rejected boolean, deadline timestamp with time zone, application_deadline timestamp with time zone, expires_at timestamp with time zone, posted_by uuid, created_by uuid, user_id uuid, company_id uuid, salary_min numeric, salary_max numeric, salary_range text, salary_display_inr text, skills text[], requirements text, application_url text, apply_url text, external_url text, source_type text, placement_drive_id uuid, placement_drive_title text)
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
  SELECT
    j.id,
    j.title,
    j.description,
    c.name AS company_name,
    c.logo_url AS company_logo_url,
    c.logo_url AS logo_url,
    j.location,
    j.job_type,
    NULL::text AS department,
    j.experience_required AS experience_level,
    NULL::text AS industry,
    j.status,
    j.is_active,
    j.is_approved,
    j.is_rejected,
    COALESCE(j.closes_at, j.application_deadline) AS deadline,
    j.application_deadline,
    j.closes_at AS expires_at,
    CASE WHEN public.get_user_role(auth.uid()) IN ('admin','super_admin') THEN j.created_by END AS posted_by,
    CASE WHEN public.get_user_role(auth.uid()) IN ('admin','super_admin') THEN j.created_by END AS created_by,
    CASE WHEN public.get_user_role(auth.uid()) IN ('admin','super_admin') THEN j.employer_owner_id END AS user_id,
    j.company_id,
    j.salary_min,
    j.salary_max,
    NULL::text AS salary_range,
    CASE
      WHEN j.salary_min IS NOT NULL AND j.salary_max IS NOT NULL THEN
        '₹' || to_char(j.salary_min, 'FM999,999,999') || ' – ₹' || to_char(j.salary_max, 'FM999,999,999')
      WHEN j.salary_min IS NOT NULL THEN 'From ₹' || to_char(j.salary_min, 'FM999,999,999')
      WHEN j.salary_max IS NOT NULL THEN 'Up to ₹' || to_char(j.salary_max, 'FM999,999,999')
      ELSE NULL
    END AS salary_display_inr,
    j.skills,
    j.requirements,
    j.application_url,
    j.apply_url,
    j.external_apply_url AS external_url,
    CASE
      WHEN COALESCE(j.apply_url, j.application_url, j.external_apply_url) IS NOT NULL THEN
        CASE
          WHEN j.apply_url IS NOT NULL OR j.application_url IS NOT NULL THEN 'in_app'
          ELSE 'quick_link'
        END
      ELSE NULL
    END AS source_type,
    j.placement_drive_id,
    pd.name AS placement_drive_title
  FROM public.jobs j
  LEFT JOIN public.companies c ON c.id = j.company_id
  LEFT JOIN public.placement_drives pd ON pd.id = j.placement_drive_id
  WHERE j.id = p_id
    AND (
      public.get_user_role(auth.uid()) IN ('admin','super_admin')
      OR j.created_by = auth.uid()
      OR j.employer_owner_id = auth.uid()
      OR (
        COALESCE(j.is_active, true)
        AND j.is_approved
        AND (
          COALESCE(j.closes_at, j.application_deadline) IS NULL
          OR COALESCE(j.closes_at, j.application_deadline) >= now()
        )
      )
      OR EXISTS (
        SELECT 1 FROM public.job_applications ja
        WHERE ja.job_id = j.id AND ja.user_id = auth.uid()
      )
    );
$$;


--
-- Name: get_jobs_public_v5(text, text, text, integer, integer, text, text, text, text, text, integer, integer, integer); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.get_jobs_public_v5(p_search_query text DEFAULT NULL::text, p_sort_by text DEFAULT 'created_at'::text, p_sort_order text DEFAULT 'desc'::text, p_limit integer DEFAULT 12, p_offset integer DEFAULT 0, p_department text DEFAULT NULL::text, p_job_type text DEFAULT NULL::text, p_experience_level text DEFAULT NULL::text, p_location text DEFAULT NULL::text, p_industry text DEFAULT NULL::text, p_salary_min integer DEFAULT NULL::integer, p_salary_max integer DEFAULT NULL::integer, p_posted_since_days integer DEFAULT NULL::integer) RETURNS TABLE(id uuid, title text, description text, company_id uuid, company_name text, company_logo_url text, logo_url text, application_url text, external_url text, apply_url text, source_type text, application_deadline timestamp with time zone, deadline timestamp with time zone, status text, department text, job_type text, experience_level text, industry text, location text, salary_min numeric, salary_max numeric, skills text[], is_active boolean, is_approved boolean, created_at timestamp with time zone, total_count bigint, placement_drive_id uuid, placement_drive_title text)
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
  WITH base AS (
    SELECT
      j.id,
      j.title,
      j.description,
      j.company_id,
      c.name AS company_name,
      c.logo_url AS company_logo_url,
      c.logo_url AS logo_url,
      j.application_url,
      j.external_apply_url AS external_url,
      j.apply_url,
      CASE
        WHEN COALESCE(j.apply_url, j.application_url, j.external_apply_url) IS NOT NULL THEN
          CASE
            WHEN j.apply_url IS NOT NULL OR j.application_url IS NOT NULL THEN 'in_app'
            ELSE 'quick_link'
          END
        ELSE NULL
      END AS source_type,
      j.application_deadline,
      COALESCE(j.closes_at, j.application_deadline) AS deadline,
      j.status,
      NULL::text AS department,
      j.job_type,
      j.experience_required AS experience_level,
      NULL::text AS industry,
      j.location,
      j.salary_min,
      j.salary_max,
      j.skills,
      j.is_active,
      j.is_approved,
      j.created_at,
      j.placement_drive_id,
      pd.name AS placement_drive_title
    FROM public.jobs j
    LEFT JOIN public.companies c ON c.id = j.company_id
    LEFT JOIN public.placement_drives pd ON pd.id = j.placement_drive_id
    WHERE
      j.is_active = true
      AND j.is_approved = true
      AND (p_job_type IS NULL OR j.job_type = p_job_type)
      AND (p_experience_level IS NULL OR j.experience_required = p_experience_level)
      AND (p_location IS NULL OR j.location ILIKE ('%' || p_location || '%'))
      AND (
        (p_salary_min IS NULL AND p_salary_max IS NULL) OR
        (
          (j.salary_min IS NOT NULL OR j.salary_max IS NOT NULL) AND
          (p_salary_min IS NULL OR COALESCE(j.salary_max, j.salary_min) >= p_salary_min) AND
          (p_salary_max IS NULL OR COALESCE(j.salary_min, j.salary_max) <= p_salary_max)
        )
      )
      AND (
        p_posted_since_days IS NULL OR
        j.created_at >= (now() - make_interval(days => p_posted_since_days))
      )
      AND (
        p_search_query IS NULL OR (
          j.title ILIKE ('%' || p_search_query || '%')
          OR j.description ILIKE ('%' || p_search_query || '%')
          OR c.name ILIKE ('%' || p_search_query || '%')
          OR j.location ILIKE ('%' || p_search_query || '%')
          OR EXISTS (
            SELECT 1
            FROM unnest(j.skills) AS s(skill)
            WHERE s.skill ILIKE ('%' || p_search_query || '%')
          )
        )
      )
      AND (
        j.placement_drive_id IS NULL
        OR j.placement_visibility = 'all'
      )
  ),
  counted AS (
    SELECT b.*, count(*) OVER () AS total_count
    FROM base b
  )
  SELECT
    id, title, description, company_id, company_name, company_logo_url, logo_url,
    application_url, external_url, apply_url, source_type, application_deadline,
    deadline, status, department, job_type, experience_level, industry, location,
    salary_min, salary_max, skills, is_active, is_approved, created_at, total_count,
    placement_drive_id, placement_drive_title
  FROM counted
  ORDER BY
    CASE WHEN p_sort_by IN ('created_at') AND p_sort_order = 'asc'  THEN created_at END ASC  NULLS LAST,
    CASE WHEN p_sort_by IN ('created_at') AND p_sort_order = 'desc' THEN created_at END DESC NULLS LAST,
    CASE WHEN p_sort_by IN ('title')      AND p_sort_order = 'asc'  THEN title      END ASC  NULLS LAST,
    CASE WHEN p_sort_by IN ('title')      AND p_sort_order = 'desc' THEN title      END DESC NULLS LAST,
    CASE WHEN p_sort_by IN ('deadline')   AND p_sort_order = 'asc'  THEN deadline   END ASC  NULLS LAST,
    CASE WHEN p_sort_by IN ('deadline')   AND p_sort_order = 'desc' THEN deadline   END DESC NULLS LAST
  OFFSET p_offset
  LIMIT p_limit;
$$;


--
-- Name: get_my_expired_jobs(integer, integer, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.get_my_expired_jobs(p_limit integer DEFAULT 50, p_offset integer DEFAULT 0, p_search text DEFAULT NULL::text) RETURNS TABLE(id uuid, title text, company_name text, location text, job_type text, deadline timestamp with time zone, is_approved boolean, is_active boolean, created_at timestamp with time zone, total_count bigint)
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
  WITH mine AS (
    SELECT
      j.id,
      j.title,
      c.name AS company_name,
      j.location,
      j.job_type,
      COALESCE(j.closes_at, j.application_deadline) AS deadline,
      j.is_approved,
      j.is_active,
      j.created_at
    FROM public.jobs j
    LEFT JOIN public.companies c ON c.id = j.company_id
    WHERE (j.created_by = auth.uid() OR j.employer_owner_id = auth.uid())
      AND COALESCE(j.closes_at, j.application_deadline) < now()
      AND (
        p_search IS NULL
        OR j.title ILIKE '%' || p_search || '%'
        OR c.name ILIKE '%' || p_search || '%'
      )
  )
  SELECT *, count(*) OVER() AS total_count
  FROM mine
  ORDER BY deadline DESC NULLS LAST
  LIMIT p_limit OFFSET p_offset;
$$;


--
-- Name: get_my_permissions(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.get_my_permissions() RETURNS TABLE(permission_name text)
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
  select distinct pc.name
  from public.platform_memberships pm
  join public.role_permissions rp on rp.role_id = (
    select rc.id from public.role_catalog rc where rc.name = pm.platform_role::text
  )
  join public.permission_catalog pc on pc.id = rp.permission_id
  where pm.user_id = auth.uid() and pm.is_active = true
  union
  select distinct pc.name
  from public.tenant_memberships tm
  join public.role_permissions rp on rp.role_id = (
    select rc.id from public.role_catalog rc where rc.name = tm.tenant_role::text
  )
  join public.permission_catalog pc on pc.id = rp.permission_id
  where tm.user_id = auth.uid() and tm.is_active = true;
$$;


--
-- Name: get_my_permissions(uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.get_my_permissions(p_tenant_id uuid DEFAULT NULL::uuid) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
    AS $$
DECLARE
  v_user_id uuid := auth.uid();
  v_platform_role platform_role_enum;
  v_tenant_role tenant_role_enum;
  v_permissions jsonb := '[]'::jsonb;
  v_effective_tenant_id uuid;
BEGIN
  IF v_user_id IS NULL THEN
    RETURN '[]'::jsonb;
  END IF;

  -- Canonical: platform role from platform_memberships
  SELECT platform_role INTO v_platform_role
  FROM platform_memberships
  WHERE user_id = v_user_id AND is_active = true
  ORDER BY CASE platform_role WHEN 'platform_owner' THEN 1 WHEN 'platform_admin' THEN 2 WHEN 'implementation_officer' THEN 3 END
  LIMIT 1;

  -- Platform owner gets ALL canonical permissions
  IF v_platform_role = 'platform_owner' THEN
    SELECT jsonb_agg(DISTINCT name) INTO v_permissions FROM permission_catalog;
    RETURN jsonb_build_object(
      'platform_role', v_platform_role,
      'tenant_role', null,
      'permissions', v_permissions,
      'is_platform_owner', true,
      'is_platform_admin', v_platform_role IN ('platform_owner','platform_admin')
    );
  END IF;

  -- Platform admin gets all platform-level permissions
  IF v_platform_role = 'platform_admin' THEN
    SELECT jsonb_agg(DISTINCT name) INTO v_permissions
    FROM permission_catalog WHERE is_platform_level = true;
    RETURN jsonb_build_object(
      'platform_role', v_platform_role,
      'tenant_role', null,
      'permissions', v_permissions,
      'is_platform_owner', false,
      'is_platform_admin', true
    );
  END IF;

  v_effective_tenant_id := COALESCE(p_tenant_id, current_tenant_id());

  -- Canonical: tenant role from tenant_memberships
  SELECT tm.tenant_role INTO v_tenant_role
  FROM tenant_memberships tm
  WHERE tm.user_id = v_user_id AND tm.tenant_id = v_effective_tenant_id AND tm.is_active = true
  LIMIT 1;

  -- Admin-like tenant roles get ALL canonical permissions
  IF v_tenant_role IN ('institute_owner', 'tenant_admin', 'admin') THEN
    SELECT jsonb_agg(DISTINCT name) INTO v_permissions FROM permission_catalog;
  -- Other roles get their specific permissions via canonical catalog
  ELSIF v_tenant_role IS NOT NULL THEN
    SELECT jsonb_agg(DISTINCT pc.name) INTO v_permissions
    FROM role_permissions rp
    JOIN permission_catalog pc ON pc.id = rp.permission_id
    JOIN role_catalog rc ON rc.id = rp.role_id
    WHERE rc.name = v_tenant_role::text;
  END IF;

  -- If user also has a platform role (e.g. implementation_officer), merge platform perms
  IF v_platform_role = 'implementation_officer' AND v_permissions IS NULL THEN
    SELECT jsonb_agg(DISTINCT name) INTO v_permissions
    FROM permission_catalog WHERE is_platform_level = true;
  ELSIF v_platform_role = 'implementation_officer' THEN
    SELECT v_permissions || COALESCE((
      SELECT jsonb_agg(DISTINCT name) FROM permission_catalog WHERE is_platform_level = true
    ), '[]'::jsonb) INTO v_permissions;
  END IF;

  RETURN jsonb_build_object(
    'platform_role', v_platform_role,
    'tenant_role', v_tenant_role,
    'permissions', COALESCE(v_permissions, '[]'::jsonb),
    'is_platform_owner', v_platform_role = 'platform_owner',
    'is_platform_admin', v_platform_role IN ('platform_owner','platform_admin'),
    'tenant_id', v_effective_tenant_id
  );
END;
$$;


--
-- Name: profiles; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.profiles (
    id uuid NOT NULL,
    tenant_id uuid NOT NULL,
    email text NOT NULL,
    full_name text,
    avatar_url text,
    lifecycle_status text DEFAULT 'active'::text NOT NULL,
    is_deleted boolean DEFAULT false NOT NULL,
    first_name text,
    last_name text,
    graduation_year integer,
    expected_graduation_year integer,
    degree_program text,
    degree_code text,
    department_id uuid,
    company_name text,
    current_job_title text,
    current_position text,
    company_size text,
    industry text,
    location text,
    linkedin_url text,
    twitter_url text,
    website_url text,
    company_website text,
    resume_url text,
    about text,
    bio text,
    headline text,
    phone text,
    phone_number text,
    is_profile_complete boolean,
    onboarding_completed_at timestamp with time zone,
    onboarding_skipped boolean DEFAULT false NOT NULL,
    onboarding_completed boolean DEFAULT false NOT NULL,
    show_in_directory boolean DEFAULT true NOT NULL,
    is_available_for_mentorship boolean DEFAULT false NOT NULL,
    is_private boolean DEFAULT false NOT NULL,
    show_email boolean DEFAULT true NOT NULL,
    show_phone boolean DEFAULT true NOT NULL,
    show_contact_info boolean DEFAULT true NOT NULL,
    searchable_in_directory boolean DEFAULT true NOT NULL,
    profile_visibility text DEFAULT 'all_alumni'::text NOT NULL,
    wants_job_alerts boolean DEFAULT false NOT NULL,
    mentorship_topics text[],
    default_tenant_id uuid,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    whatsapp_phone text,
    whatsapp_connected_at timestamp with time zone,
    is_active boolean DEFAULT true,
    CONSTRAINT profiles_default_tenant_matches CHECK (((default_tenant_id IS NULL) OR (default_tenant_id = tenant_id))),
    CONSTRAINT profiles_email_lowercase CHECK ((email = lower(email)))
);


--
-- Name: TABLE profiles; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.profiles IS 'User identity record. tenant_id anchors default tenant. NO role/is_admin/persona columns — authority lives exclusively in platform_memberships and tenant_memberships.';


--
-- Name: get_my_profile_full(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.get_my_profile_full() RETURNS SETOF public.profiles
    LANGUAGE sql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
  SELECT * FROM public.profiles WHERE id = auth.uid();
$$;


--
-- Name: get_news_admin_stats(uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.get_news_admin_stats(p_tenant_id uuid DEFAULT NULL::uuid) RETURNS TABLE(status text, count bigint)
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_tenant_id uuid;
BEGIN
  v_tenant_id := public.resolve_news_tenant(p_tenant_id);

  RETURN QUERY
  SELECT
    CASE
      WHEN n.status = 'draft' AND n.scheduled_at IS NOT NULL THEN 'scheduled'
      ELSE n.status
    END AS status,
    COUNT(*)::bigint AS count
  FROM public.news n
  WHERE n.tenant_id = v_tenant_id
  GROUP BY
    CASE
      WHEN n.status = 'draft' AND n.scheduled_at IS NOT NULL THEN 'scheduled'
      ELSE n.status
    END;
END;
$$;


--
-- Name: get_news_category_stats(uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.get_news_category_stats(p_tenant_id uuid DEFAULT NULL::uuid) RETURNS TABLE(category_name text, article_count bigint, total_views bigint)
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_tenant_id uuid;
BEGIN
  v_tenant_id := public.resolve_news_tenant(p_tenant_id);

  RETURN QUERY
  SELECT
    COALESCE(nc.name, 'Uncategorized') AS category_name,
    COUNT(n.id)::bigint AS article_count,
    COALESCE(SUM(n.view_count), 0)::bigint AS total_views
  FROM public.news n
  LEFT JOIN public.news_categories nc ON nc.id = n.category_id
  WHERE n.tenant_id = v_tenant_id
    AND n.status = 'published'
  GROUP BY nc.name
  ORDER BY article_count DESC;
END;
$$;


--
-- Name: get_news_views_over_time(uuid, integer); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.get_news_views_over_time(p_tenant_id uuid DEFAULT NULL::uuid, p_days integer DEFAULT 30) RETURNS TABLE(view_date date, view_count bigint)
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_tenant_id uuid;
BEGIN
  v_tenant_id := public.resolve_news_tenant(p_tenant_id);

  RETURN QUERY
  SELECT
    DATE(nv.viewed_at) AS view_date,
    COUNT(*)::bigint AS view_count
  FROM public.news_views nv
  WHERE nv.tenant_id = v_tenant_id
    AND nv.viewed_at >= (now() - (p_days || ' days')::interval)
  GROUP BY DATE(nv.viewed_at)
  ORDER BY view_date;
END;
$$;


--
-- Name: notifications; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.notifications (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tenant_id uuid NOT NULL,
    user_id uuid NOT NULL,
    channel public.notification_channel_enum DEFAULT 'in_app'::public.notification_channel_enum NOT NULL,
    notification_type text NOT NULL,
    title text NOT NULL,
    body text,
    payload jsonb DEFAULT '{}'::jsonb NOT NULL,
    status public.notification_status_enum DEFAULT 'pending'::public.notification_status_enum NOT NULL,
    is_read boolean DEFAULT false NOT NULL,
    read_at timestamp with time zone,
    scheduled_at timestamp with time zone,
    sent_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT notifications_read_consistency CHECK (((is_read = false) OR ((is_read = true) AND (read_at IS NOT NULL))))
);


--
-- Name: TABLE notifications; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.notifications IS 'Tenant-root table for user-targeted notifications. Tier 1: direct tenant_id.';


--
-- Name: bell_notifications; Type: VIEW; Schema: public; Owner: -
--

CREATE VIEW public.bell_notifications AS
 SELECT id,
    user_id AS recipient_id,
    notification_type AS type,
    title,
    body AS message,
    COALESCE((payload ->> 'link'::text), NULL::text) AS link,
    payload AS metadata,
    is_read,
    read_at,
    created_at
   FROM public.notifications n
  WHERE (channel = 'in_app'::public.notification_channel_enum);


--
-- Name: get_notifications_paginated(integer, integer, boolean); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.get_notifications_paginated(p_limit integer DEFAULT 12, p_offset integer DEFAULT 0, p_is_read boolean DEFAULT NULL::boolean) RETURNS SETOF public.bell_notifications
    LANGUAGE sql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
  SELECT *
  FROM public.bell_notifications
  WHERE recipient_id = auth.uid()
    AND (p_is_read IS NULL OR is_read = p_is_read)
  ORDER BY created_at DESC
  LIMIT LEAST(p_limit, 12)
  OFFSET p_offset;
$$;


--
-- Name: get_referrals_for_job(uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.get_referrals_for_job(p_job_id uuid) RETURNS TABLE(id uuid, job_id uuid, shared_by_profile_id uuid, applicant_id uuid, outcome_status text, created_at timestamp with time zone, converted_to_application_at timestamp with time zone, converted_to_offer_at timestamp with time zone, applicant jsonb, sharer jsonb)
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
  SELECT
    ar.id,
    ar.job_id,
    ar.shared_by_profile_id,
    ar.applicant_id,
    ar.outcome_status,
    ar.created_at,
    ar.converted_to_application_at,
    ar.converted_to_offer_at,
    jsonb_build_object('id', ap.id, 'full_name', ap.full_name, 'email', ap.email) AS applicant,
    jsonb_build_object('id', sp.id, 'full_name', sp.full_name, 'email', sp.email) AS sharer
  FROM public.alumni_referrals ar
  JOIN public.profiles ap ON ap.id = ar.applicant_id
  JOIN public.profiles sp ON sp.id = ar.shared_by_profile_id
  WHERE ar.job_id = p_job_id
    AND (
      public.get_user_role(auth.uid()) IN ('admin','super_admin')
      OR EXISTS (
        SELECT 1 FROM public.jobs j
        WHERE j.id = p_job_id
          AND (j.created_by = auth.uid() OR j.employer_owner_id = auth.uid())
      )
      OR ar.shared_by_profile_id = auth.uid()
    )
  ORDER BY ar.created_at DESC;
$$;


--
-- Name: get_role_priority(text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.get_role_priority(p_role_name text) RETURNS integer
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
    AS $$ SELECT priority FROM public.role_catalog WHERE name = p_role_name; $$;


--
-- Name: get_table_columns(text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.get_table_columns(table_name text) RETURNS TABLE(column_name text, data_type text, is_nullable boolean, column_default text)
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $_$
declare
  v_allowed_tables text[] := array[
    'profiles', 'events', 'companies', 'jobs',
    'mentee_profiles', 'mentor_profiles', 'student_placement_profiles'
  ];
begin
  if not public.has_tenant_permission(public.current_tenant_id(), 'tenant.content.moderate') then
    raise exception 'Admin access required' using errcode = '42501';
  end if;

  if $1 is null or not ($1 = any(v_allowed_tables)) then
    raise exception 'Table % is not importable', $1 using errcode = '22023';
  end if;

  return query
  select
    c.column_name::text,
    c.data_type::text,
    (c.is_nullable = 'YES')::boolean,
    c.column_default::text
  from information_schema.columns c
  where c.table_schema = 'public'
    and c.table_name = $1
  order by c.ordinal_position;
end;
$_$;


--
-- Name: get_unread_notification_count(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.get_unread_notification_count() RETURNS bigint
    LANGUAGE sql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
  SELECT COUNT(*)::bigint
  FROM public.notifications
  WHERE user_id = auth.uid()
    AND is_read = false
    AND channel = 'in_app'::public.notification_channel_enum;
$$;


--
-- Name: get_user_role(uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.get_user_role(p_user_id uuid DEFAULT auth.uid()) RETURNS text
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
  SELECT public.app_role_of(p_user_id);
$$;


--
-- Name: has_any_tenant_permission_for_user(uuid, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.has_any_tenant_permission_for_user(p_user_id uuid, p_permission_name text) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$ select exists ( select 1 from public.tenant_memberships tm join public.role_permissions rp on rp.role_id = ( select rc.id from public.role_catalog rc where rc.name = tm.tenant_role::text ) join public.permission_catalog pc on pc.id = rp.permission_id where tm.user_id = p_user_id and tm.is_active = true and pc.name = p_permission_name ); $$;


--
-- Name: has_platform_permission(text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.has_platform_permission(p_permission_name text) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
  select exists (
    select 1
    from public.platform_memberships pm
    join public.role_permissions rp on rp.role_id = (
      select rc.id from public.role_catalog rc
      where rc.name = pm.platform_role::text
    )
    join public.permission_catalog pc on pc.id = rp.permission_id
    where pm.user_id = auth.uid()
      and pm.is_active = true
      and pc.name = p_permission_name
      and pc.is_platform_level = true
  );
$$;


--
-- Name: has_platform_permission_for_user(uuid, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.has_platform_permission_for_user(p_user_id uuid, p_permission_name text) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
  select exists (
    select 1
    from public.platform_memberships pm
    join public.role_permissions rp on rp.role_id = (
      select rc.id from public.role_catalog rc
      where rc.name = pm.platform_role::text
    )
    join public.permission_catalog pc on pc.id = rp.permission_id
    where pm.user_id = p_user_id
      and pm.is_active = true
      and pc.name = p_permission_name
      and pc.is_platform_level = true
  );
$$;


--
-- Name: has_tenant_permission(uuid, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.has_tenant_permission(p_tenant_id uuid, p_permission_name text) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
  select exists (
    select 1
    from public.tenant_memberships tm
    join public.role_permissions rp on rp.role_id = (
      select rc.id from public.role_catalog rc
      where rc.name = tm.tenant_role::text
    )
    join public.permission_catalog pc on pc.id = rp.permission_id
    where tm.tenant_id = p_tenant_id
      and tm.user_id = auth.uid()
      and tm.is_active = true
      and pc.name = p_permission_name
  );
$$;


--
-- Name: has_tenant_permission_for_user(uuid, uuid, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.has_tenant_permission_for_user(p_user_id uuid, p_tenant_id uuid, p_permission_name text) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
  select exists (
    select 1
    from public.tenant_memberships tm
    join public.role_permissions rp on rp.role_id = (
      select rc.id from public.role_catalog rc
      where rc.name = tm.tenant_role::text
    )
    join public.permission_catalog pc on pc.id = rp.permission_id
    where tm.tenant_id = p_tenant_id
      and tm.user_id = p_user_id
      and tm.is_active = true
      and pc.name = p_permission_name
  );
$$;


--
-- Name: increment_group_rate_limit(text, integer, interval); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.increment_group_rate_limit(p_action_type text, p_max_per_window integer, p_window_interval interval DEFAULT '1 day'::interval) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_now timestamptz := now();
  v_row public.group_rate_limits;
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '42501';
  END IF;

  SELECT * INTO v_row
  FROM public.group_rate_limits
  WHERE user_id = auth.uid()
    AND action_type = p_action_type
    AND window_start >= v_now - p_window_interval
  ORDER BY window_start DESC
  LIMIT 1;

  IF v_row.id IS NULL THEN
    INSERT INTO public.group_rate_limits (user_id, action_type, window_start, count)
    VALUES (auth.uid(), p_action_type, date_trunc('day', v_now), 1);
    RETURN;
  END IF;

  IF v_row.count >= p_max_per_window THEN
    RAISE EXCEPTION 'RATE_LIMIT: Too many % actions in this window', p_action_type
      USING ERRCODE = '42901';
  END IF;

  UPDATE public.group_rate_limits
  SET count = v_row.count + 1, updated_at = now()
  WHERE id = v_row.id;
END;
$$;


--
-- Name: increment_resource_download_count(uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.increment_resource_download_count(p_resource_id uuid) RETURNS integer
    LANGUAGE sql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
  UPDATE public.group_resources
  SET download_count = COALESCE(download_count, 0) + 1
  WHERE id = p_resource_id
  RETURNING download_count;
$$;


--
-- Name: invite_member_by_email(uuid, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.invite_member_by_email(p_group_id uuid, p_email text) RETURNS uuid
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_caller_id     uuid := auth.uid();
  v_group         public.groups%ROWTYPE;
  v_invitee_prof  public.profiles%ROWTYPE;
  v_invitation_id uuid;
  v_has_invitee   boolean := false;
  v_email_hash    text := md5(lower(coalesce(p_email, '')));
BEGIN
  IF v_caller_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '42501';
  END IF;

  PERFORM public.increment_group_rate_limit('group_invite_global', 20, '1 day');
  PERFORM public.increment_group_rate_limit('group_invite_group_' || p_group_id::text, 20, '1 day');
  PERFORM public.increment_group_rate_limit('group_invite_email_' || v_email_hash, 3, '1 day');

  IF public.app_role_of(v_caller_id) = 'employer' THEN
    RAISE EXCEPTION 'Employers cannot send group invites' USING ERRCODE = '42501';
  END IF;

  SELECT * INTO v_group FROM public.groups WHERE id = p_group_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Group not found' USING ERRCODE = 'P0001';
  END IF;
  IF v_group.is_archived THEN
    RAISE EXCEPTION 'Cannot invite to archived group' USING ERRCODE = 'P0001';
  END IF;
  IF v_group.approval_status IS NOT NULL AND v_group.approval_status <> 'approved' THEN
    RAISE EXCEPTION 'Cannot invite to unapproved group' USING ERRCODE = 'P0001';
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM public.group_members
    WHERE group_id = p_group_id AND user_id = v_caller_id
  ) THEN
    RAISE EXCEPTION 'Only group members can send invites' USING ERRCODE = '42501';
  END IF;

  SELECT * INTO v_invitee_prof
  FROM public.profiles
  WHERE lower(email) = lower(p_email)
  LIMIT 1;
  v_has_invitee := FOUND;

  IF v_has_invitee AND public.app_role_of(v_invitee_prof.id) = 'employer' THEN
    RAISE EXCEPTION 'Cannot invite employers to groups' USING ERRCODE = '42501';
  END IF;

  IF v_has_invitee AND v_group.alumni_only AND public.app_role_of(v_invitee_prof.id) = 'student' THEN
    RAISE EXCEPTION 'This group is alumni-only. Students cannot be invited.' USING ERRCODE = '42501';
  END IF;

  IF v_has_invitee AND EXISTS (
    SELECT 1 FROM public.group_members
    WHERE group_id = p_group_id AND user_id = v_invitee_prof.id AND status = 'active'
  ) THEN
    RAISE EXCEPTION 'User is already a member of this group' USING ERRCODE = 'P0001';
  END IF;

  INSERT INTO public.group_invitations (
    group_id,
    email,
    invited_by,
    role,
    status
  )
  VALUES (
    p_group_id,
    lower(p_email),
    v_caller_id,
    'member',
    'pending'
  )
  ON CONFLICT (group_id, email)
  DO UPDATE SET
    status     = CASE WHEN public.group_invitations.status IN ('rejected', 'revoked') THEN 'pending' ELSE public.group_invitations.status END,
    updated_at = now()
  WHERE public.group_invitations.status <> 'accepted'
  RETURNING id INTO v_invitation_id;

  IF v_has_invitee THEN
    PERFORM public.notify_user(
      v_invitee_prof.id,
      'group_invite_received',
      'Group invitation',
      'You have been invited to join "' || v_group.name || '"',
      '/groups/' || p_group_id::text,
      jsonb_build_object(
        'group_id', p_group_id::text,
        'entity_type', 'group',
        'group_name', v_group.name,
        'inviter_id', v_caller_id::text,
        'audience', 'user'
      )
    );
  END IF;

  RETURN v_invitation_id;
END;
$$;


--
-- Name: is_admin_like(uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.is_admin_like(p_user_id uuid) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
    AS $$ SELECT public.has_platform_permission_for_user(p_user_id, 'platform.tenants.manage') OR public.has_any_tenant_permission_for_user(p_user_id, 'tenant.members.manage') OR public.has_any_tenant_permission_for_user(p_user_id, 'tenant.content.moderate'); $$;


--
-- Name: is_employer(uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.is_employer(p_user_id uuid DEFAULT auth.uid()) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
  SELECT COALESCE(public.app_role_of(p_user_id) = 'employer', false);
$$;


--
-- Name: is_employer_user(uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.is_employer_user(p_user_id uuid) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
    AS $$
  SELECT has_tenant_permission_for_user(p_user_id, current_tenant_id(), 'jobs.manage');
$$;


--
-- Name: is_group_admin(uuid, uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.is_group_admin(p_group_id uuid, p_user_id uuid DEFAULT auth.uid()) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
  SELECT public.is_platform_admin(p_user_id)
      OR EXISTS (
        SELECT 1
        FROM public.group_members m
        WHERE m.group_id = p_group_id
          AND m.user_id  = p_user_id
          AND m.role     = 'admin'
          AND m.status   = 'active'
      );
$$;


--
-- Name: is_group_moderator(uuid, uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.is_group_moderator(p_group_id uuid, p_user_id uuid DEFAULT auth.uid()) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
  SELECT EXISTS (
    SELECT 1
    FROM public.group_members m
    WHERE m.group_id = p_group_id
      AND m.user_id  = p_user_id
      AND m.role     = 'moderator'
      AND m.status   = 'active'
  );
$$;


--
-- Name: is_platform_admin(uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.is_platform_admin(p_user_id uuid DEFAULT auth.uid()) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    SET row_security TO 'off'
    AS $$
  SELECT public.has_platform_permission('platform.tenants.manage');
$$;


--
-- Name: is_service_role(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.is_service_role() RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
  select auth.role() = 'service_role';
$$;


--
-- Name: is_super_admin(uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.is_super_admin(p_user_id uuid DEFAULT auth.uid()) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
  SELECT COALESCE(public.app_role_of(p_user_id) = 'super_admin', false);
$$;


--
-- Name: is_tenant_admin(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.is_tenant_admin() RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
  SELECT COALESCE(
    (SELECT true
     FROM public.tenant_memberships tm
     WHERE tm.user_id = auth.uid()
       AND tm.tenant_id = public.current_tenant_id()
       AND tm.is_active = true
       AND tm.tenant_role IN ('institute_owner', 'tenant_admin', 'admin')
     LIMIT 1),
    false
  );
$$;


--
-- Name: job_applications; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.job_applications (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    job_id uuid NOT NULL,
    user_id uuid NOT NULL,
    status text DEFAULT 'new'::text NOT NULL,
    current_stage_id uuid,
    resume_url text,
    cover_letter text,
    source text,
    applied_at timestamp with time zone DEFAULT now() NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL
);


--
-- Name: TABLE job_applications; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.job_applications IS 'Applications from a user to a job. RLS joins to the job parent.';


--
-- Name: job_apply(uuid, text, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.job_apply(p_job_id uuid, p_resume_path text DEFAULT NULL::text, p_cover_letter text DEFAULT NULL::text) RETURNS public.job_applications
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_uid             uuid := auth.uid();
  v_role            text;
  v_row             public.job_applications;
  v_already_applied boolean;
  v_job             record;
  v_rate            jsonb;
BEGIN
  -- 0) Server-side rate limit: 5 job applications per minute
  v_rate := public.check_rate_limit(auth.uid(), 'job_apply', 5, 60);
  IF NOT (v_rate->>'allowed')::boolean THEN
    RAISE EXCEPTION 'Rate limit exceeded. Max 5 job applications per minute.'
      USING ERRCODE = 'P0001';
  END IF;

  IF v_uid IS NULL THEN
    RAISE EXCEPTION 'Authentication required'
      USING ERRCODE = '42501';
  END IF;

  v_role := public.get_user_role(v_uid);
  IF v_role NOT IN ('alumni','student') THEN
    RAISE EXCEPTION 'Only alumni and students can apply to jobs'
      USING ERRCODE = '42501';
  END IF;

  IF NOT public.fc_is_fully_approved(v_uid) THEN
    RAISE EXCEPTION 'Your account is not fully approved to apply for jobs'
      USING ERRCODE = '42501';
  END IF;

  SELECT
    j.id,
    CASE
      WHEN COALESCE(j.apply_url, j.application_url, j.external_apply_url) IS NOT NULL THEN
        CASE
          WHEN j.apply_url IS NOT NULL OR j.application_url IS NOT NULL THEN 'in_app'
          ELSE 'quick_link'
        END
      ELSE NULL
    END AS source_type,
    j.application_url,
    j.external_apply_url AS external_url,
    j.apply_url,
    j.is_rejected,
    j.is_approved,
    j.is_active,
    COALESCE(j.closes_at, j.application_deadline) AS deadline,
    j.closes_at AS expires_at,
    j.status
  INTO v_job
  FROM public.jobs j
  WHERE j.id = p_job_id;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Job not found'
      USING ERRCODE = 'P0001';
  END IF;

  IF COALESCE(v_job.is_rejected, false) = true THEN
    RAISE EXCEPTION 'Job has been rejected'
      USING ERRCODE = 'P0001';
  END IF;

  IF COALESCE(v_job.is_approved, false) = false THEN
    RAISE EXCEPTION 'Job is not approved'
      USING ERRCODE = 'P0001';
  END IF;

  IF v_job.is_active IS NOT NULL AND v_job.is_active = false THEN
    RAISE EXCEPTION 'Job is not active'
      USING ERRCODE = 'P0001';
  END IF;

  IF v_job.status IS NOT NULL AND lower(v_job.status) <> 'active' THEN
    RAISE EXCEPTION 'Job is not open for applications'
      USING ERRCODE = 'P0001';
  END IF;

  IF v_job.deadline IS NOT NULL AND v_job.deadline < now() THEN
    RAISE EXCEPTION 'Job application deadline has passed'
      USING ERRCODE = 'P0001';
  END IF;

  IF v_job.expires_at IS NOT NULL AND v_job.expires_at < now() THEN
    RAISE EXCEPTION 'Job has expired'
      USING ERRCODE = 'P0001';
  END IF;

  IF v_job.source_type = 'quick_link' THEN
    RAISE EXCEPTION 'This job only accepts applications via the employer''s external site'
      USING ERRCODE = 'P0001';
  END IF;

  IF COALESCE(v_job.application_url, '') <> ''
     OR COALESCE(v_job.external_url, '') <> ''
     OR COALESCE(v_job.apply_url, '') <> '' THEN
    RAISE EXCEPTION 'This job only accepts applications via the employer''s external site'
      USING ERRCODE = 'P0001';
  END IF;

  SELECT EXISTS (
    SELECT 1
    FROM public.job_applications ja
    WHERE ja.job_id = p_job_id
      AND ja.user_id = v_uid
  ) INTO v_already_applied;

  IF v_already_applied THEN
    RAISE EXCEPTION 'You have already applied to this job'
      USING ERRCODE = '23505';
  END IF;

  INSERT INTO public.job_applications (
    job_id,
    user_id,
    resume_url,
    cover_letter
  )
  VALUES (
    p_job_id,
    v_uid,
    p_resume_path,
    NULLIF(p_cover_letter, '')
  )
  RETURNING * INTO v_row;

  RETURN v_row;
END;
$$;


--
-- Name: join_group(uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.join_group(p_group_id uuid) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_user_id uuid := auth.uid();
  v_role    text;
  v_group   public.groups%ROWTYPE;
  v_existing_status text;
BEGIN
  PERFORM public.require_feature_flag('groups_enabled');

  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '42501';
  END IF;

  PERFORM public.increment_group_rate_limit('group_join', 5, '1 day');

  v_role := public.app_role_of(v_user_id);

  IF v_role = 'employer' THEN
    RAISE EXCEPTION 'Employers cannot join groups' USING ERRCODE = '42501';
  END IF;

  IF NOT public.fc_is_fully_approved(v_user_id) OR public.app_profile_is_rejected() THEN
    RAISE EXCEPTION 'Your profile must be approved before joining groups' USING ERRCODE = '42501';
  END IF;

  SELECT * INTO v_group FROM public.groups WHERE id = p_group_id;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Group not found' USING ERRCODE = 'P0001';
  END IF;

  IF v_group.is_archived THEN
    RAISE EXCEPTION 'Group is archived and cannot be joined' USING ERRCODE = 'P0001';
  END IF;

  IF NOT (v_group.is_approved = true OR v_group.approval_status = 'approved') THEN
    RAISE EXCEPTION 'Group is not approved for joining' USING ERRCODE = 'P0001';
  END IF;

  IF v_group.alumni_only = true AND v_role = 'student' THEN
    RAISE EXCEPTION 'This group is for alumni only' USING ERRCODE = '42501';
  END IF;

  SELECT status INTO v_existing_status
  FROM public.group_members
  WHERE group_members.group_id = p_group_id
    AND user_id = v_user_id;

  IF FOUND THEN
    IF v_existing_status = 'active' THEN
      RETURN 'active';
    ELSIF v_existing_status = 'pending' THEN
      RETURN 'pending';
    END IF;
  END IF;

  IF v_group.is_private THEN
    INSERT INTO public.group_members (group_id, user_id, role, status, joined_at, created_at, updated_at)
    VALUES (p_group_id, v_user_id, 'member', 'pending', now(), now(), now())
    ON CONFLICT (group_id, user_id)
    DO UPDATE SET
      status    = 'pending',
      joined_at = now(),
      updated_at = now();

    RETURN 'pending';
  END IF;

  INSERT INTO public.group_members (group_id, user_id, role, status, joined_at, created_at, updated_at)
  VALUES (p_group_id, v_user_id, 'member', 'active', now(), now(), now())
  ON CONFLICT (group_id, user_id)
  DO UPDATE SET
    status    = 'active',
    joined_at = EXCLUDED.joined_at,
    updated_at = now();

  RETURN 'active';
END;
$$;


--
-- Name: leave_group(uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.leave_group(p_group_id uuid) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_user_id uuid := auth.uid();
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '42501';
  END IF;

  DELETE FROM public.group_members
  WHERE group_id = p_group_id
    AND user_id  = v_user_id;
END;
$$;


--
-- Name: list_groups_for_current_user(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.list_groups_for_current_user() RETURNS TABLE(id uuid, name text, description text, is_private boolean, is_admin_only_posts boolean, is_approved boolean, approval_status text, is_rejected boolean, is_archived boolean, alumni_only boolean, created_by uuid, group_avatar_url text, tags text[], created_at timestamp with time zone, updated_at timestamp with time zone, is_member boolean, is_admin boolean)
    LANGUAGE plpgsql STABLE
    SET search_path TO 'public', 'pg_temp'
    AS $$
BEGIN
  IF public.get_actor_role(auth.uid()) = 'employer' THEN
    RAISE EXCEPTION 'Employers cannot access groups' USING ERRCODE = '42501';
  END IF;

  RETURN QUERY
  SELECT
    g.id,
    g.name,
    g.description,
    g.is_private,
    g.is_admin_only_posts,
    g.is_approved,
    g.approval_status,
    g.is_rejected,
    g.is_archived,
    g.alumni_only,
    g.created_by,
    g.group_avatar_url,
    g.tags,
    g.created_at,
    g.updated_at,
    (gm.user_id IS NOT NULL)                  AS is_member,
    public.is_group_admin(g.id, auth.uid())    AS is_admin
  FROM public.groups g
  LEFT JOIN public.group_members gm
    ON gm.group_id = g.id
   AND gm.user_id  = auth.uid();
END;
$$;


--
-- Name: list_groups_for_current_user_paged(integer, integer); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.list_groups_for_current_user_paged(p_limit integer DEFAULT 20, p_offset integer DEFAULT 0) RETURNS TABLE(id uuid, name text, description text, is_private boolean, is_admin_only_posts boolean, is_approved boolean, approval_status text, is_rejected boolean, is_archived boolean, alumni_only boolean, created_by uuid, group_avatar_url text, tags text[], created_at timestamp with time zone, updated_at timestamp with time zone, is_member boolean, is_admin boolean)
    LANGUAGE sql STABLE
    SET search_path TO 'public', 'pg_temp'
    AS $$
  SELECT
    g.id,
    g.name,
    g.description,
    g.is_private,
    g.is_admin_only_posts,
    g.is_approved,
    g.approval_status,
    g.is_rejected,
    g.is_archived,
    g.alumni_only,
    g.created_by,
    g.group_avatar_url,
    g.tags,
    g.created_at,
    g.updated_at,
    (gm.user_id IS NOT NULL)                  AS is_member,
    public.is_group_admin(g.id, auth.uid())    AS is_admin
  FROM public.groups g
  LEFT JOIN public.group_members gm
    ON gm.group_id = g.id
   AND gm.user_id  = auth.uid()
  ORDER BY g.created_at DESC
  LIMIT GREATEST(p_limit, 1)
  OFFSET GREATEST(p_offset, 0);
$$;


--
-- Name: list_pending_members(uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.list_pending_members(p_group_id uuid) RETURNS TABLE(user_id uuid, requested_at timestamp with time zone, full_name text, avatar_url text)
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
  SELECT
    m.user_id,
    m.created_at AS requested_at,
    p.full_name,
    p.avatar_url
  FROM public.group_members m
  JOIN public.profiles p ON p.id = m.user_id
  WHERE m.group_id = p_group_id
    AND m.status  = 'pending'
    AND public.can_manage_group(p_group_id, auth.uid());
$$;


--
-- Name: log_group_action(uuid, text, jsonb); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.log_group_action(p_group_id uuid, p_action text, p_details jsonb DEFAULT '{}'::jsonb) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_tenant_id uuid;
BEGIN
  SELECT g.tenant_id INTO v_tenant_id
  FROM public.groups g
  WHERE g.id = p_group_id;

  INSERT INTO public.group_audit_log (group_id, actor_id, action, details, tenant_id)
  VALUES (p_group_id, auth.uid(), p_action, COALESCE(p_details, '{}'::jsonb), COALESCE(v_tenant_id, public.current_tenant_id()));
END;
$$;


--
-- Name: log_group_audit_event(uuid, uuid, text, jsonb); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.log_group_audit_event(p_group_id uuid, p_actor_id uuid, p_action text, p_details jsonb DEFAULT '{}'::jsonb) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
BEGIN
  PERFORM public.log_group_action(
    p_group_id,
    p_action,
    jsonb_build_object('actor_id', p_actor_id) || COALESCE(p_details, '{}'::jsonb)
  );
END;
$$;


--
-- Name: log_notification_delivery(uuid, uuid, text, text, text, text, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.log_notification_delivery(p_notification_id uuid, p_recipient_id uuid, p_notification_type text, p_channel text, p_status text, p_idempotency_key text DEFAULT NULL::text, p_error_message text DEFAULT NULL::text) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_status public.notification_status_enum;
BEGIN
  v_status := CASE p_status
    WHEN 'mock_sent' THEN 'sent'::public.notification_status_enum
    WHEN 'sent' THEN 'sent'::public.notification_status_enum
    WHEN 'delivered' THEN 'delivered'::public.notification_status_enum
    WHEN 'failed' THEN 'failed'::public.notification_status_enum
    WHEN 'read' THEN 'read'::public.notification_status_enum
    ELSE 'sent'::public.notification_status_enum
  END;

  INSERT INTO public.notification_delivery_log (
    notification_id, channel, provider, status, provider_response, error_message,
    sent_at, delivered_at, failed_at
  ) VALUES (
    p_notification_id,
    p_channel::public.notification_channel_enum,
    'whatsapp',
    v_status,
    jsonb_build_object(
      'recipient_id', p_recipient_id,
      'notification_type', p_notification_type,
      'idempotency_key', p_idempotency_key,
      'original_status', p_status
    ),
    p_error_message,
    CASE WHEN v_status IN ('sent','delivered','read') THEN now() ELSE NULL END,
    CASE WHEN v_status IN ('delivered','read') THEN now() ELSE NULL END,
    CASE WHEN v_status = 'failed' THEN now() ELSE NULL END
  );
END;
$$;


--
-- Name: lookup_profiles_by_email(text[]); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.lookup_profiles_by_email(p_emails text[]) RETURNS TABLE(id uuid, full_name text, role text)
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
  SELECT p.id, p.full_name, public.app_role_of(p.id) AS role
  FROM public.profiles p
  WHERE p.email = ANY(p_emails)
    AND p.is_deleted = false;
$$;


--
-- Name: mark_all_notifications_read(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.mark_all_notifications_read() RETURNS void
    LANGUAGE sql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
  UPDATE public.notifications
  SET is_read = true,
      read_at = now(),
      updated_at = now(),
      status = 'read'::public.notification_status_enum
  WHERE user_id = auth.uid()
    AND is_read = false
    AND channel = 'in_app'::public.notification_channel_enum;
$$;


--
-- Name: mark_notification_read(uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.mark_notification_read(p_notification_id uuid) RETURNS void
    LANGUAGE sql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
  UPDATE public.notifications
  SET is_read = true,
      read_at = now(),
      updated_at = now(),
      status = 'read'::public.notification_status_enum
  WHERE id = p_notification_id
    AND user_id = auth.uid();
$$;


--
-- Name: mark_notification_unread(uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.mark_notification_unread(p_notification_id uuid) RETURNS void
    LANGUAGE sql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
  UPDATE public.notifications
  SET is_read = false,
      read_at = NULL,
      updated_at = now(),
      status = 'sent'::public.notification_status_enum
  WHERE id = p_notification_id
    AND user_id = auth.uid();
$$;


--
-- Name: notify_admins_on_group_post_report(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.notify_admins_on_group_post_report() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_group_id uuid;
  v_admin_id uuid;
BEGIN
  SELECT group_id INTO v_group_id FROM public.group_posts WHERE id = NEW.post_id;
  IF v_group_id IS NULL THEN
    RETURN NEW;
  END IF;

  FOR v_admin_id IN
    SELECT user_id FROM public.group_members
    WHERE group_id = v_group_id
      AND role IN ('admin','moderator')
      AND status = 'active'
  LOOP
    PERFORM public.create_group_notification(
      v_admin_id,
      'group_post_reported',
      'New post report',
      'A post in your group has been reported.',
      v_group_id,
      '/groups/' || v_group_id::text || '/manage',
      jsonb_build_object('report_id', NEW.id, 'post_id', NEW.post_id)
    );
  END LOOP;

  RETURN NEW;
END;
$$;


--
-- Name: notify_user(uuid, text, text, text, text, jsonb); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.notify_user(p_recipient_id uuid, p_type text, p_title text, p_message text, p_link text DEFAULT NULL::text, p_metadata jsonb DEFAULT '{}'::jsonb) RETURNS uuid
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_notification_id uuid;
  v_tenant_id uuid;
  v_payload jsonb;
BEGIN
  SELECT tenant_id INTO v_tenant_id
  FROM public.profiles
  WHERE id = p_recipient_id;

  IF v_tenant_id IS NULL THEN
    RAISE EXCEPTION 'Invalid recipient_id: %', p_recipient_id;
  END IF;

  v_payload := p_metadata || jsonb_build_object('audience', 'user');
  IF p_link IS NOT NULL AND p_link <> '' THEN
    v_payload := v_payload || jsonb_build_object('link', p_link);
  END IF;

  INSERT INTO public.notifications (
    tenant_id,
    user_id,
    channel,
    notification_type,
    title,
    body,
    payload,
    status,
    is_read,
    created_at,
    updated_at
  ) VALUES (
    v_tenant_id,
    p_recipient_id,
    'in_app'::public.notification_channel_enum,
    p_type,
    p_title,
    p_message,
    v_payload,
    'sent'::public.notification_status_enum,
    false,
    now(),
    now()
  ) RETURNING id INTO v_notification_id;

  RETURN v_notification_id;
END;
$$;


--
-- Name: process_email_action(text, uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.process_email_action(p_token text, p_admin_id uuid DEFAULT NULL::uuid) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_record public.email_action_tokens%rowtype;
  v_admin_id uuid;
BEGIN
  SELECT * INTO v_record
  FROM public.email_action_tokens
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
    PERFORM public.admin_set_job_approval(v_record.target_id, true, false);
  ELSIF v_record.action_type = 'reject_job' THEN
    PERFORM public.admin_set_job_approval(v_record.target_id, false, true);
  ELSE
    RETURN jsonb_build_object('success', false, 'error', 'Unsupported action');
  END IF;

  UPDATE public.email_action_tokens
  SET used_at = now()
  WHERE id = v_record.id;

  RETURN jsonb_build_object('success', true, 'action', v_record.action_type, 'target_id', v_record.target_id);
END;
$$;


--
-- Name: publish_scheduled_news(uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.publish_scheduled_news(p_tenant_id uuid DEFAULT NULL::uuid) RETURNS integer
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_tenant_id uuid;
  v_count integer := 0;
BEGIN
  v_tenant_id := public.resolve_news_tenant(p_tenant_id);

  UPDATE public.news
  SET status = 'published',
      published_at = COALESCE(published_at, now()),
      scheduled_at = NULL
  WHERE tenant_id = v_tenant_id
    AND status = 'draft'
    AND scheduled_at IS NOT NULL
    AND scheduled_at <= now();

  GET DIAGNOSTICS v_count = ROW_COUNT;
  RETURN v_count;
END;
$$;


--
-- Name: recommend_mentors_for_user(uuid, integer, integer); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.recommend_mentors_for_user(p_user_id uuid DEFAULT auth.uid(), p_limit integer DEFAULT 10, p_offset integer DEFAULT 0) RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_user_id uuid := COALESCE(p_user_id, auth.uid());
  v_limit int := GREATEST(1, LEAST(COALESCE(p_limit, 10), 50));
  v_offset int := GREATEST(0, COALESCE(p_offset, 0));
  v_items jsonb;
  v_total bigint;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  SELECT jsonb_agg(row_to_json(r) ORDER BY r.match_score DESC, r.rating DESC)
  INTO v_items
  FROM (
    SELECT
      p.id AS user_id,
      p.first_name,
      p.last_name,
      p.full_name,
      p.avatar_url,
      p.headline,
      p.current_position,
      p.current_company,
      p.company_name,
      p.industry,
      d.name AS department,
      p.location,
      p.graduation_year,
      p.bio,
      p.mentorship_topics AS skills,
      p.mentorship_topics AS interests,
      mp.expertise AS areas_of_expertise,
      mp.bio AS mentoring_statement,
      p.is_available_for_mentorship AS is_accepting_mentees,
      CASE WHEN p.is_available_for_mentorship THEN 'approved' ELSE 'not_accepting' END AS mentor_status,
      mp.max_mentees,
      mp.is_active,
      mp.rating,
      mp.total_sessions,
      0::int AS match_score,
      '[]'::jsonb AS match_reasons
    FROM public.mentor_profiles mp
    JOIN public.profiles p ON p.id = mp.user_id
    LEFT JOIN public.departments d ON d.id = p.department_id
    WHERE mp.is_active = true
      AND p.is_deleted = false
      AND p.is_available_for_mentorship = true
      AND p.id <> v_user_id
    LIMIT v_limit OFFSET v_offset
  ) r;

  SELECT COUNT(*)
  INTO v_total
  FROM public.mentor_profiles mp
  JOIN public.profiles p ON p.id = mp.user_id
  WHERE mp.is_active = true
    AND p.is_deleted = false
    AND p.is_available_for_mentorship = true
    AND p.id <> v_user_id;

  RETURN jsonb_build_object(
    'items', COALESCE(v_items, '[]'::jsonb),
    'total_count', v_total
  );
END;
$$;


--
-- Name: reject_group(uuid, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.reject_group(p_group_id uuid, p_reason text DEFAULT NULL::text) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_caller_id uuid := auth.uid();
  v_group public.groups%ROWTYPE;
BEGIN
  IF v_caller_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '42501';
  END IF;

  IF public.app_role_of(v_caller_id) NOT IN ('admin', 'super_admin') THEN
    RAISE EXCEPTION 'Only site admins can reject groups' USING ERRCODE = '42501';
  END IF;

  SELECT * INTO v_group FROM public.groups WHERE id = p_group_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Group not found' USING ERRCODE = 'P0001';
  END IF;

  UPDATE public.groups
  SET is_approved = false, approval_status = 'rejected', rejection_reason = p_reason
  WHERE id = p_group_id;

  PERFORM public.create_group_notification(
    v_group.created_by,
    'group_rejected',
    'Group Rejected',
    'Your group "' || v_group.name || '" was not approved.' || COALESCE(' Reason: ' || p_reason, ''),
    p_group_id,
    NULL,
    jsonb_build_object('reason', p_reason)
  );

  PERFORM public.log_group_action(p_group_id, 'group_rejected', jsonb_build_object('reason', p_reason));
END;
$$;


--
-- Name: reject_group_invite(uuid, uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.reject_group_invite(p_invite_id uuid DEFAULT NULL::uuid, p_group_id uuid DEFAULT NULL::uuid) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_caller_id   uuid := auth.uid();
  v_caller_email text;
  v_invite      public.group_invitations%ROWTYPE;
BEGIN
  IF v_caller_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '42501';
  END IF;

  SELECT email INTO v_caller_email FROM public.profiles WHERE id = v_caller_id;

  IF p_invite_id IS NOT NULL THEN
    SELECT * INTO v_invite
    FROM public.group_invitations
    WHERE id = p_invite_id
      AND email = lower(v_caller_email)
      AND status = 'pending';
  ELSIF p_group_id IS NOT NULL THEN
    SELECT * INTO v_invite
    FROM public.group_invitations
    WHERE group_id = p_group_id
      AND email = lower(v_caller_email)
      AND status = 'pending'
    ORDER BY created_at DESC
    LIMIT 1;
  ELSE
    RAISE EXCEPTION 'Must provide invite_id or group_id' USING ERRCODE = 'P0001';
  END IF;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'No pending invite found' USING ERRCODE = 'P0001';
  END IF;

  UPDATE public.group_invitations
  SET status = 'rejected', updated_at = now()
  WHERE id = v_invite.id;

  PERFORM public.log_group_action(v_invite.group_id, 'invite_rejected', jsonb_build_object('invite_id', v_invite.id));

  RETURN 'rejected';
END;
$$;


--
-- Name: reject_group_member(uuid, uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.reject_group_member(p_group_id uuid, p_user_id uuid) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_group_name text;
BEGIN
  IF NOT public.can_manage_group(p_group_id, auth.uid()) THEN
    RAISE EXCEPTION 'Not permitted' USING ERRCODE = '42501';
  END IF;

  SELECT name INTO v_group_name FROM public.groups WHERE id = p_group_id;

  DELETE FROM public.group_members
  WHERE group_id = p_group_id
    AND user_id  = p_user_id
    AND status   = 'pending';

  IF FOUND THEN
    PERFORM public.create_group_notification_once(
      'group_membership_rejected',
      p_user_id,
      p_group_id,
      auth.uid(),
      'Your request to join "' || COALESCE(v_group_name, 'this group') || '" has been rejected.',
      'Join request rejected',
      '/groups/' || p_group_id::text,
      NULL
    );
  END IF;
END;
$$;


--
-- Name: remove_member(uuid, uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.remove_member(p_group_id uuid, p_user_id uuid) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_group_name text;
  v_admin_count bigint;
  v_target_role text;
BEGIN
  IF NOT public.can_manage_group(p_group_id, auth.uid()) THEN
    RAISE EXCEPTION 'Not permitted' USING ERRCODE = '42501';
  END IF;

  IF p_user_id = auth.uid() THEN
    RAISE EXCEPTION 'Use leave_group to remove yourself' USING ERRCODE = '22023';
  END IF;

  SELECT name INTO v_group_name FROM public.groups WHERE id = p_group_id;

  -- Prevent removing the last active admin
  SELECT role INTO v_target_role FROM public.group_members
  WHERE group_id = p_group_id AND user_id = p_user_id;

  IF v_target_role = 'admin' THEN
    SELECT count(*) INTO v_admin_count
    FROM public.group_members
    WHERE group_id = p_group_id
      AND role = 'admin'
      AND status = 'active';

    IF v_admin_count <= 1 THEN
      RAISE EXCEPTION 'Cannot remove the last admin' USING ERRCODE = 'P0001';
    END IF;
  END IF;

  DELETE FROM public.group_members
  WHERE group_id = p_group_id
    AND user_id  = p_user_id;

  IF FOUND THEN
    PERFORM public.create_group_notification_once(
      'group_membership_rejected',
      p_user_id,
      p_group_id,
      auth.uid(),
      'Your membership in "' || COALESCE(v_group_name, 'this group') || '" has been removed by a group admin.',
      'Membership removed',
      '/groups/' || p_group_id::text,
      NULL
    );
  END IF;
END;
$$;


--
-- Name: require_feature_flag(text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.require_feature_flag(p_key text) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM public.feature_flags WHERE key = p_key AND enabled = true
  ) THEN
    RAISE EXCEPTION 'Feature flag % is disabled', p_key USING ERRCODE = '42501';
  END IF;
END;
$$;


--
-- Name: resolve_news_tenant(uuid); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.resolve_news_tenant(p_tenant_id uuid) RETURNS uuid
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_user_id uuid;
  v_tenant_id uuid;
BEGIN
  v_user_id := auth.uid();
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  v_tenant_id := COALESCE(p_tenant_id, (
    SELECT default_tenant_id FROM public.profiles WHERE id = v_user_id
  ));

  IF v_tenant_id IS NULL THEN
    RAISE EXCEPTION 'No active tenant context' USING ERRCODE = '42501';
  END IF;

  IF NOT public.has_tenant_permission(v_tenant_id, 'news.manage')
     AND NOT public.has_platform_permission('platform.tenants.manage') THEN
    RAISE EXCEPTION 'Admin access required' USING ERRCODE = '42501';
  END IF;

  RETURN v_tenant_id;
END;
$$;


--
-- Name: group_campaigns; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.group_campaigns (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    group_id uuid NOT NULL,
    created_by uuid NOT NULL,
    title text NOT NULL,
    description text,
    goal_amount numeric(12,2),
    currency text DEFAULT 'INR'::text NOT NULL,
    status public.campaign_status DEFAULT 'draft'::public.campaign_status,
    starts_at timestamp with time zone,
    ends_at timestamp with time zone,
    compliance_disclaimer text,
    allow_anonymous boolean DEFAULT false,
    reviewed_by uuid,
    reviewed_at timestamp with time zone,
    review_notes text,
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone DEFAULT now(),
    tenant_id uuid NOT NULL
);

ALTER TABLE ONLY public.group_campaigns FORCE ROW LEVEL SECURITY;


--
-- Name: review_campaign(uuid, text, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.review_campaign(p_campaign_id uuid, p_decision text, p_notes text DEFAULT NULL::text) RETURNS public.group_campaigns
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_campaign public.group_campaigns%ROWTYPE;
  v_old_status text;
  v_new_status text;
  v_reviewer uuid;
  v_can_review boolean := false;
  v_valid boolean := false;
  v_group_name text;
  v_tenant_id uuid;
BEGIN
  v_reviewer := auth.uid();
  IF v_reviewer IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = 'insufficient_privilege';
  END IF;

  SELECT * INTO v_campaign FROM public.group_campaigns WHERE id = p_campaign_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Campaign not found' USING ERRCODE = 'P0002';
  END IF;

  v_old_status := v_campaign.status;
  v_tenant_id := v_campaign.tenant_id;

  SELECT g.name INTO v_group_name FROM public.groups g WHERE g.id = v_campaign.group_id;

  v_can_review := public.is_platform_admin(v_reviewer)
               OR public.has_platform_permission('platform.tenants.manage')
               OR public.has_tenant_permission(v_tenant_id, 'tenant.members.manage')
               OR public.is_group_admin(v_campaign.group_id, v_reviewer);

  IF NOT v_can_review THEN
    RAISE EXCEPTION 'Permission denied: campaign review requires group or platform admin' USING ERRCODE = 'insufficient_privilege';
  END IF;

  IF v_campaign.created_by = v_reviewer AND NOT public.is_platform_admin(v_reviewer) THEN
    RAISE EXCEPTION 'Self-review not permitted' USING ERRCODE = 'P0001';
  END IF;

  IF p_decision IS NULL OR p_decision NOT IN ('approve','reject','pause','resume','complete','cancel') THEN
    RAISE EXCEPTION 'Invalid decision' USING ERRCODE = 'check_violation';
  END IF;

  CASE p_decision
    WHEN 'approve' THEN
      IF v_old_status IN ('draft','admin_review') THEN
        v_new_status := 'active'; v_valid := true;
      END IF;
    WHEN 'reject' THEN
      IF v_old_status IN ('draft','admin_review') THEN
        v_new_status := 'rejected'; v_valid := true;
      END IF;
    WHEN 'pause' THEN
      IF v_old_status = 'active' THEN
        v_new_status := 'paused'; v_valid := true;
      END IF;
    WHEN 'resume' THEN
      IF v_old_status = 'paused' THEN
        v_new_status := 'active'; v_valid := true;
      END IF;
    WHEN 'complete' THEN
      IF v_old_status = 'active' THEN
        v_new_status := 'completed'; v_valid := true;
      END IF;
    WHEN 'cancel' THEN
      IF v_old_status IN ('active','paused') THEN
        v_new_status := 'cancelled'; v_valid := true;
      END IF;
  END CASE;

  IF NOT v_valid THEN
    RAISE EXCEPTION 'Invalid status transition: % -> %', v_old_status, p_decision USING ERRCODE = 'check_violation';
  END IF;

  IF p_decision IN ('reject','pause','cancel') AND (p_notes IS NULL OR trim(p_notes) = '') THEN
    RAISE EXCEPTION 'Notes are required for % actions', p_decision USING ERRCODE = 'not_null_violation';
  END IF;

  UPDATE public.group_campaigns
  SET status = v_new_status,
      reviewed_by = v_reviewer,
      reviewed_at = now(),
      review_notes = COALESCE(trim(p_notes), review_notes),
      updated_at = now()
  WHERE id = p_campaign_id
  RETURNING * INTO v_campaign;

  BEGIN
    INSERT INTO public.audit_events (
      scope_type, tenant_id, actor_id, action_code,
      entity_type, entity_id, before_data, after_data, metadata
    ) VALUES (
      'tenant', v_tenant_id, v_reviewer, 'campaign_' || p_decision,
      'group_campaign', p_campaign_id,
      jsonb_build_object('status', v_old_status),
      jsonb_build_object('status', v_new_status, 'reviewed_by', v_reviewer, 'review_notes', p_notes),
      jsonb_build_object('group_id', v_campaign.group_id, 'group_name', v_group_name, 'decision', p_decision)
    );
  EXCEPTION WHEN OTHERS THEN NULL;
  END;

  RETURN v_campaign;
END;
$$;


--
-- Name: send_event_reminders(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.send_event_reminders() RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_event record;
  v_rsvp record;
BEGIN
  PERFORM public.require_feature_flag('events_enabled');
  PERFORM public.require_feature_flag('event_rsvps_enabled');
  PERFORM public.require_feature_flag('notifications_enabled');

  -- 24 hour reminders
  FOR v_event IN
    SELECT e.id, e.tenant_id, e.title, e.start_date AS event_date
    FROM public.events e
    WHERE e.start_date > now()
      AND e.start_date <= now() + interval '25 hours'
      AND e.start_date > now() + interval '23 hours'
      AND e.is_published = true
      AND NOT EXISTS (
        SELECT 1 FROM public.notifications n
        WHERE n.payload->>'entity_id' = e.id::text
          AND n.payload->>'reminder_type' = '24h'
      )
  LOOP
    FOR v_rsvp IN
      SELECT r.user_id
      FROM public.event_rsvps r
      WHERE r.event_id = v_event.id
        AND r.attendance_status NOT IN ('not_going','declined','cancelled')
    LOOP
      INSERT INTO public.notifications (
        tenant_id, user_id, channel, notification_type, title, body, payload, status
      ) VALUES (
        v_event.tenant_id,
        v_rsvp.user_id,
        'in_app'::public.notification_channel_enum,
        'event_reminder',
        'Event Reminder: ' || v_event.title,
        'Your event is starting in 24 hours. Don''t forget to attend!',
        jsonb_build_object('entity_id', v_event.id::text, 'entity_type', 'event', 'reminder_type', '24h'),
        'pending'::public.notification_status_enum
      );
    END LOOP;
  END LOOP;

  -- 1 hour reminders
  FOR v_event IN
    SELECT e.id, e.tenant_id, e.title, e.start_date AS event_date
    FROM public.events e
    WHERE e.start_date > now()
      AND e.start_date <= now() + interval '2 hours'
      AND e.start_date > now() + interval '30 minutes'
      AND e.is_published = true
      AND NOT EXISTS (
        SELECT 1 FROM public.notifications n
        WHERE n.payload->>'entity_id' = e.id::text
          AND n.payload->>'reminder_type' = '1h'
      )
  LOOP
    FOR v_rsvp IN
      SELECT r.user_id
      FROM public.event_rsvps r
      WHERE r.event_id = v_event.id
        AND r.attendance_status NOT IN ('not_going','declined','cancelled')
    LOOP
      INSERT INTO public.notifications (
        tenant_id, user_id, channel, notification_type, title, body, payload, status
      ) VALUES (
        v_event.tenant_id,
        v_rsvp.user_id,
        'in_app'::public.notification_channel_enum,
        'event_reminder',
        'Event Starting Soon: ' || v_event.title,
        'Your event is starting in about 1 hour. Get ready!',
        jsonb_build_object('entity_id', v_event.id::text, 'entity_type', 'event', 'reminder_type', '1h'),
        'pending'::public.notification_status_enum
      );
    END LOOP;
  END LOOP;
END;
$$;


--
-- Name: set_group_admin_only_posts(uuid, boolean); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.set_group_admin_only_posts(p_group_id uuid, p_on boolean) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '42501';
  END IF;

  IF NOT public.can_manage_group(p_group_id, auth.uid()) THEN
    RAISE EXCEPTION 'Not authorized' USING ERRCODE = '42501';
  END IF;

  UPDATE public.groups
  SET is_admin_only_posts = coalesce(p_on, false), updated_at = now()
  WHERE id = p_group_id;
END;
$$;


--
-- Name: set_group_alumni_only(uuid, boolean); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.set_group_alumni_only(p_group_id uuid, p_on boolean) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '42501';
  END IF;

  IF NOT public.can_manage_group(p_group_id, auth.uid()) THEN
    RAISE EXCEPTION 'Not authorized' USING ERRCODE = '42501';
  END IF;

  UPDATE public.groups
  SET alumni_only = coalesce(p_on, false), updated_at = now()
  WHERE id = p_group_id;
END;
$$;


--
-- Name: set_member_role(uuid, uuid, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.set_member_role(p_group_id uuid, p_user_id uuid, p_role text) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_caller_id uuid := auth.uid();
  v_old_role text;
  v_group_name text;
  v_admin_count bigint;
BEGIN
  IF v_caller_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '42501';
  END IF;

  IF NOT (public.is_group_admin(p_group_id, v_caller_id) OR public.is_platform_admin(v_caller_id)) THEN
    RAISE EXCEPTION 'Not authorized' USING ERRCODE = '42501';
  END IF;

  IF p_role NOT IN ('admin', 'moderator', 'member') THEN
    RAISE EXCEPTION 'Invalid group role: %', p_role USING ERRCODE = 'P0001';
  END IF;

  SELECT role INTO v_old_role FROM public.group_members
  WHERE group_id = p_group_id AND user_id = p_user_id;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Target user is not a member' USING ERRCODE = 'P0001';
  END IF;

  IF v_old_role = 'admin' AND p_role <> 'admin' THEN
    SELECT count(*) INTO v_admin_count
    FROM public.group_members
    WHERE group_id = p_group_id
      AND role = 'admin'
      AND status = 'active';

    IF v_admin_count <= 1 THEN
      RAISE EXCEPTION 'Cannot demote last admin' USING ERRCODE = 'P0001';
    END IF;
  END IF;

  UPDATE public.group_members
  SET role = p_role, updated_at = now()
  WHERE group_id = p_group_id AND user_id = p_user_id;

  IF v_old_role <> 'admin' AND p_role = 'admin' THEN
    SELECT name INTO v_group_name FROM public.groups WHERE id = p_group_id;
    PERFORM public.create_group_notification_once(
      'group',
      p_user_id,
      p_group_id,
      v_caller_id,
      'You have been promoted to group admin for "' || COALESCE(v_group_name, 'this group') || '" .',
      'Promoted to group admin',
      '/groups/' || p_group_id::text || '/manage',
      300
    );
  END IF;

  IF v_old_role <> 'moderator' AND p_role = 'moderator' THEN
    SELECT name INTO v_group_name FROM public.groups WHERE id = p_group_id;
    PERFORM public.create_group_notification_once(
      'group',
      p_user_id,
      p_group_id,
      v_caller_id,
      'You have been appointed as moderator for "' || COALESCE(v_group_name, 'this group') || '" .',
      'Appointed moderator',
      '/groups/' || p_group_id::text,
      300
    );
  END IF;
END;
$$;


--
-- Name: set_mentorship_request_compat_fields(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.set_mentorship_request_compat_fields() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
BEGIN
  NEW.mentor_id := CASE
    WHEN NEW.requester_role = 'mentee' THEN NEW.requested_user_id
    WHEN NEW.requester_role = 'mentor' THEN NEW.requester_id
    ELSE NEW.requested_user_id
  END;
  NEW.mentee_id := CASE
    WHEN NEW.requester_role = 'mentee' THEN NEW.requester_id
    WHEN NEW.requester_role = 'mentor' THEN NEW.requested_user_id
    ELSE NEW.requester_id
  END;
  NEW.tenant_id := (SELECT tenant_id FROM public.mentorship_programs WHERE id = NEW.mentorship_program_id);
  RETURN NEW;
END;
$$;


--
-- Name: set_news_child_tenant_id(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.set_news_child_tenant_id() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
BEGIN
  NEW.tenant_id := (SELECT tenant_id FROM public.news WHERE id = NEW.news_id);
  RETURN NEW;
END;
$$;


--
-- Name: set_own_role(text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.set_own_role(p_new_role text) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_user_id uuid;
  v_default_tenant_id uuid;
  v_onboarding_completed timestamptz;
  v_existing_role text;
BEGIN
  v_user_id := auth.uid();
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required';
  END IF;

  -- Only allow role changes during onboarding (before completion)
  SELECT default_tenant_id, onboarding_completed_at
  INTO v_default_tenant_id, v_onboarding_completed
  FROM public.profiles
  WHERE id = v_user_id;

  IF v_onboarding_completed IS NOT NULL THEN
    RAISE EXCEPTION 'Role can only be changed during onboarding. Please contact an admin.';
  END IF;

  -- Validate role is one of the self-service selectable roles
  IF p_new_role NOT IN ('alumni', 'student', 'employer') THEN
    RAISE EXCEPTION 'Invalid role. Self-service role selection only allows alumni, student, or employer.';
  END IF;

  -- If the user has no default tenant, we cannot assign a tenant role.
  IF v_default_tenant_id IS NULL THEN
    RAISE EXCEPTION 'No default tenant found. Complete tenant onboarding first.';
  END IF;

  -- Upsert the canonical tenant membership with the new tenant_role.
  SELECT tenant_role INTO v_existing_role
  FROM public.tenant_memberships
  WHERE user_id = v_user_id AND tenant_id = v_default_tenant_id;

  IF FOUND THEN
    UPDATE public.tenant_memberships
    SET tenant_role = p_new_role::public.tenant_role_enum,
        updated_at = now()
    WHERE user_id = v_user_id AND tenant_id = v_default_tenant_id;
  ELSE
    INSERT INTO public.tenant_memberships (user_id, tenant_id, tenant_role, is_active, is_default)
    VALUES (v_user_id, v_default_tenant_id, p_new_role::public.tenant_role_enum, true, true);
  END IF;
END;
$$;


--
-- Name: should_send_via_channel_v2(uuid, text, text, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.should_send_via_channel_v2(p_recipient_id uuid, p_notification_type text, p_channel text, p_severity text DEFAULT 'P2_medium'::text) RETURNS boolean
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_pref record;
  v_now time;
BEGIN
  IF p_severity IN ('P0_critical', 'P1_high') THEN
    RETURN true;
  END IF;

  IF p_severity = 'P4_bulk' AND p_channel = 'email' THEN
    RETURN false;
  END IF;

  SELECT * INTO v_pref
  FROM public.notification_preferences
  WHERE user_id = p_recipient_id
    AND channel = p_channel::public.notification_channel_enum
    AND notification_type = p_notification_type
  LIMIT 1;

  IF FOUND AND v_pref.is_enabled = false THEN
    RETURN false;
  END IF;

  -- Quiet hours check (default IST if preference not set)
  v_now := (now() AT TIME ZONE 'Asia/Kolkata')::time;
  IF v_pref.quiet_hours_start IS NOT NULL AND v_pref.quiet_hours_end IS NOT NULL THEN
    IF v_pref.quiet_hours_start < v_pref.quiet_hours_end THEN
      IF v_now >= v_pref.quiet_hours_start AND v_now < v_pref.quiet_hours_end THEN
        RETURN false;
      END IF;
    ELSE
      IF v_now >= v_pref.quiet_hours_start OR v_now < v_pref.quiet_hours_end THEN
        RETURN false;
      END IF;
    END IF;
  END IF;

  RETURN true;
END;
$$;


--
-- Name: submit_campaign_contribution(uuid, numeric, boolean, text, text, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.submit_campaign_contribution(p_campaign_id uuid, p_amount numeric, p_is_anonymous boolean DEFAULT false, p_donor_note text DEFAULT NULL::text, p_proof_reference text DEFAULT NULL::text, p_proof_upload_url text DEFAULT NULL::text) RETURNS public.campaign_contributions
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_campaign public.group_campaigns%ROWTYPE;
  v_record public.campaign_contributions%ROWTYPE;
BEGIN
  SELECT * INTO v_campaign FROM public.group_campaigns WHERE id = p_campaign_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Campaign not found';
  END IF;
  IF v_campaign.status != 'active' THEN
    RAISE EXCEPTION 'Campaign is not active. Status: %', v_campaign.status;
  END IF;

  IF p_amount <= 0 THEN
    RAISE EXCEPTION 'Contribution amount must be greater than 0';
  END IF;

  INSERT INTO public.campaign_contributions (
    tenant_id, campaign_id, contributor_id, amount, currency, status,
    is_anonymous, donor_note, proof_reference, proof_upload_url, submitted_at
  ) VALUES (
    v_campaign.tenant_id, p_campaign_id, auth.uid(), p_amount, v_campaign.currency, 'payment_submitted',
    p_is_anonymous, p_donor_note, p_proof_reference, p_proof_upload_url, now()
  )
  RETURNING * INTO v_record;

  BEGIN
    INSERT INTO public.audit_events (
      scope_type, tenant_id, actor_id, action_code,
      entity_type, entity_id, metadata
    ) VALUES (
      'tenant', v_campaign.tenant_id, auth.uid(), 'campaign_contribution_submitted',
      'campaign_contribution', v_record.id,
      jsonb_build_object('campaign_id', p_campaign_id, 'amount', p_amount, 'currency', v_campaign.currency, 'is_anonymous', p_is_anonymous)
    );
  EXCEPTION WHEN OTHERS THEN NULL;
  END;

  RETURN v_record;
END;
$$;


--
-- Name: toggle_maintenance_mode(boolean, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.toggle_maintenance_mode(p_enabled boolean, p_message text DEFAULT NULL::text) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
BEGIN
  -- Placeholder: real implementation would flip a global maintenance flag.
  NULL;
END;
$$;


--
-- Name: trg_campaign_contributions_set_tenant_id(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.trg_campaign_contributions_set_tenant_id() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
BEGIN
  IF NEW.tenant_id IS NULL THEN
    SELECT gc.tenant_id INTO NEW.tenant_id
    FROM public.group_campaigns gc
    WHERE gc.id = NEW.campaign_id;
  END IF;
  RETURN NEW;
END;
$$;


--
-- Name: trg_campaign_contributions_updated_at(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.trg_campaign_contributions_updated_at() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
BEGIN
  NEW.updated_at := now();
  RETURN NEW;
END;
$$;


--
-- Name: trg_group_campaigns_set_tenant_id(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.trg_group_campaigns_set_tenant_id() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
BEGIN
  IF NEW.tenant_id IS NULL THEN
    SELECT tenant_id INTO NEW.tenant_id
    FROM public.groups
    WHERE id = NEW.group_id;
  END IF;
  RETURN NEW;
END;
$$;


--
-- Name: trg_group_campaigns_updated_at(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.trg_group_campaigns_updated_at() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
BEGIN
  NEW.updated_at := now();
  RETURN NEW;
END;
$$;


--
-- Name: trg_group_comments_edited(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.trg_group_comments_edited() RETURNS trigger
    LANGUAGE plpgsql
    SET search_path TO 'public', 'pg_temp'
    AS $$
BEGIN
  IF NEW.content IS DISTINCT FROM OLD.content THEN
    NEW.is_edited := true;
    NEW.edited_at := now();
    NEW.updated_at := now();
  END IF;
  RETURN NEW;
END;
$$;


--
-- Name: trg_group_poll_options_compat_sync(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.trg_group_poll_options_compat_sync() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
BEGIN
  -- If only position was supplied by legacy code, mirror it to sort_order.
  -- Otherwise mirror sort_order to position (modern UI path).
  IF NEW.sort_order = 0 AND NEW.position <> 0 THEN
    NEW.sort_order := NEW.position;
  END IF;
  NEW.position := NEW.sort_order;
  RETURN NEW;
END;
$$;


--
-- Name: trg_group_poll_votes_compat_sync(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.trg_group_poll_votes_compat_sync() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
BEGIN
  -- user_id <-> voter_id
  IF NEW.user_id IS NULL AND NEW.voter_id IS NOT NULL THEN
    NEW.user_id := NEW.voter_id;
  END IF;
  IF NEW.voter_id IS NULL AND NEW.user_id IS NOT NULL THEN
    NEW.voter_id := NEW.user_id;
  END IF;

  -- Derive poll_id from option_id
  IF NEW.poll_id IS NULL AND NEW.option_id IS NOT NULL THEN
    SELECT poll_id INTO NEW.poll_id
    FROM public.group_poll_options
    WHERE id = NEW.option_id;
  END IF;

  RETURN NEW;
END;
$$;


--
-- Name: trg_group_polls_compat_sync(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.trg_group_polls_compat_sync() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
BEGIN
  -- author_id <-> created_by
  IF NEW.author_id IS NULL AND NEW.created_by IS NOT NULL THEN
    NEW.author_id := NEW.created_by;
  END IF;
  IF NEW.created_by IS NULL AND NEW.author_id IS NOT NULL THEN
    NEW.created_by := NEW.author_id;
  END IF;

  -- ends_at <-> closes_at
  IF NEW.closes_at IS NULL AND NEW.ends_at IS NOT NULL THEN
    NEW.closes_at := NEW.ends_at;
  END IF;
  IF NEW.ends_at IS NULL AND NEW.closes_at IS NOT NULL THEN
    NEW.ends_at := NEW.closes_at;
  END IF;

  -- is_closed <-> status
  IF NEW.is_closed = true AND NEW.status = 'active' THEN
    NEW.status := 'closed';
  END IF;
  IF NEW.status = 'closed' THEN
    NEW.is_closed := true;
  END IF;

  RETURN NEW;
END;
$$;


--
-- Name: trg_group_posts_user_id_sync(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.trg_group_posts_user_id_sync() RETURNS trigger
    LANGUAGE plpgsql
    SET search_path TO 'public', 'pg_temp'
    AS $$
BEGIN
  IF NEW.author_id IS NULL AND NEW.user_id IS NOT NULL THEN
    NEW.author_id := NEW.user_id;
  END IF;
  IF NEW.user_id IS NULL AND NEW.author_id IS NOT NULL THEN
    NEW.user_id := NEW.author_id;
  END IF;
  RETURN NEW;
END;
$$;


--
-- Name: trg_group_resources_compat_sync(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.trg_group_resources_compat_sync() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
BEGIN
  -- created_by <-> uploaded_by
  IF NEW.created_by IS NULL AND NEW.uploaded_by IS NOT NULL THEN
    NEW.created_by := NEW.uploaded_by;
  END IF;
  IF NEW.uploaded_by IS NULL AND NEW.created_by IS NOT NULL THEN
    NEW.uploaded_by := NEW.created_by;
  END IF;

  -- resource_url <-> url
  IF NEW.resource_url IS NULL AND NEW.url IS NOT NULL THEN
    NEW.resource_url := NEW.url;
  END IF;
  IF NEW.url IS NULL AND NEW.resource_url IS NOT NULL THEN
    NEW.url := NEW.resource_url;
  END IF;

  RETURN NEW;
END;
$$;


--
-- Name: trg_set_news_child_tenant_id(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.trg_set_news_child_tenant_id() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
BEGIN
  IF NEW.news_id IS NOT NULL THEN
    NEW.tenant_id := (SELECT tenant_id FROM public.news WHERE id = NEW.news_id);
  END IF;
  RETURN NEW;
END;
$$;


--
-- Name: trigger_send_email(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.trigger_send_email() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
BEGIN
  -- Edge Functions poll email_queue; the trigger simply passes the row through.
  RETURN NEW;
END;
$$;


--
-- Name: update_group_avatar(uuid, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.update_group_avatar(p_group_id uuid, p_url text) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '42501';
  END IF;

  IF NOT public.can_manage_group(p_group_id, auth.uid()) THEN
    RAISE EXCEPTION 'Not authorized' USING ERRCODE = '42501';
  END IF;

  UPDATE public.groups
  SET group_avatar_url = nullif(trim(p_url), ''),
      updated_at       = now()
  WHERE id = p_group_id;
END;
$$;


--
-- Name: update_group_rate_limit_settings(uuid, jsonb); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.update_group_rate_limit_settings(p_group_id uuid, p_settings jsonb DEFAULT '{}'::jsonb) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '42501';
  END IF;

  IF NOT public.can_manage_group(p_group_id, auth.uid()) THEN
    RAISE EXCEPTION 'Not authorized' USING ERRCODE = '42501';
  END IF;

  UPDATE public.groups
  SET metadata = jsonb_set(
    COALESCE(metadata, '{}'::jsonb),
    '{rate_limit_settings}',
    p_settings
  ),
  updated_at = now()
  WHERE id = p_group_id;
END;
$$;


--
-- Name: update_timestamp(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.update_timestamp() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$$;


--
-- Name: upsert_smtp_settings(uuid, text, boolean, text, integer, text, text, boolean, text, text, text, text, text, integer, integer); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.upsert_smtp_settings(p_tenant_id uuid, p_provider_name text, p_is_active boolean, p_smtp_host text, p_smtp_port integer, p_smtp_username text, p_smtp_password text, p_use_tls boolean, p_from_email text, p_from_name text, p_reply_to_email text, p_api_key text, p_webhook_secret text, p_daily_limit integer, p_rate_limit_per_second integer) RETURNS uuid
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_settings_id uuid;
  v_tenant_id uuid;
BEGIN
  v_tenant_id := COALESCE(p_tenant_id, (
    SELECT default_tenant_id FROM public.profiles WHERE id = auth.uid()
  ));

  IF NOT public.has_tenant_permission(v_tenant_id, 'tenant.settings.manage')
     AND NOT public.has_platform_permission('platform.tenants.manage') THEN
    RAISE EXCEPTION 'Unauthorized: settings access required';
  END IF;

  IF p_is_active = TRUE THEN
    UPDATE public.smtp_settings
    SET is_active = FALSE
    WHERE tenant_id = v_tenant_id;
  END IF;

  INSERT INTO public.smtp_settings (
    tenant_id, provider_name, is_active, smtp_host, smtp_port, smtp_username, smtp_password,
    use_tls, from_email, from_name, reply_to_email, api_key, webhook_secret,
    daily_limit, rate_limit_per_second, created_by
  )
  VALUES (
    v_tenant_id, p_provider_name, p_is_active, p_smtp_host, p_smtp_port, p_smtp_username,
    p_smtp_password, p_use_tls, p_from_email, p_from_name, p_reply_to_email, p_api_key,
    p_webhook_secret, p_daily_limit, p_rate_limit_per_second, auth.uid()
  )
  ON CONFLICT (tenant_id, provider_name)
  DO UPDATE SET
    is_active = EXCLUDED.is_active,
    smtp_host = EXCLUDED.smtp_host,
    smtp_port = EXCLUDED.smtp_port,
    smtp_username = EXCLUDED.smtp_username,
    smtp_password = EXCLUDED.smtp_password,
    use_tls = EXCLUDED.use_tls,
    from_email = EXCLUDED.from_email,
    from_name = EXCLUDED.from_name,
    reply_to_email = EXCLUDED.reply_to_email,
    api_key = EXCLUDED.api_key,
    webhook_secret = EXCLUDED.webhook_secret,
    daily_limit = EXCLUDED.daily_limit,
    rate_limit_per_second = EXCLUDED.rate_limit_per_second,
    updated_at = now(),
    created_by = EXCLUDED.created_by
  RETURNING id INTO v_settings_id;

  RETURN v_settings_id;
END;
$$;


--
-- Name: verify_campaign_contribution(uuid, text, text); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.verify_campaign_contribution(p_contribution_id uuid, p_decision text, p_notes text DEFAULT NULL::text) RETURNS public.campaign_contributions
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_record public.campaign_contributions%ROWTYPE;
  v_campaign public.group_campaigns%ROWTYPE;
  v_old_status text;
  v_new_status text;
  v_tenant_id uuid;
BEGIN
  SELECT * INTO v_record FROM public.campaign_contributions WHERE id = p_contribution_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Contribution not found';
  END IF;

  SELECT * INTO v_campaign FROM public.group_campaigns WHERE id = v_record.campaign_id;
  v_tenant_id := v_campaign.tenant_id;

  IF NOT (
    public.has_platform_permission('platform.tenants.manage')
    OR public.has_tenant_permission(v_tenant_id, 'tenant.members.manage')
    OR public.is_group_admin(v_campaign.group_id, auth.uid())
  ) THEN
    RAISE EXCEPTION 'Admin or group admin access required';
  END IF;

  v_old_status := v_record.status;

  CASE p_decision
    WHEN 'verify' THEN
      IF v_record.status != 'payment_submitted' THEN
        RAISE EXCEPTION 'Can only verify submitted contributions. Current: %', v_record.status;
      END IF;
      v_new_status := 'admin_verified';
    WHEN 'reject' THEN
      IF v_record.status NOT IN ('pending','payment_submitted') THEN
        RAISE EXCEPTION 'Cannot reject contribution in status %', v_record.status;
      END IF;
      v_new_status := 'failed';
    WHEN 'cancel' THEN
      IF v_record.status NOT IN ('pending','payment_submitted') THEN
        RAISE EXCEPTION 'Cannot cancel contribution in status %', v_record.status;
      END IF;
      v_new_status := 'cancelled';
    WHEN 'refund' THEN
      IF v_record.status NOT IN ('admin_verified','confirmed') THEN
        RAISE EXCEPTION 'Cannot refund contribution in status %', v_record.status;
      END IF;
      v_new_status := 'refunded';
    ELSE
      RAISE EXCEPTION 'Invalid decision: %', p_decision;
  END CASE;

  UPDATE public.campaign_contributions
  SET status = v_new_status,
      verified_by = auth.uid(),
      verified_at = now(),
      verification_notes = COALESCE(p_notes, verification_notes),
      updated_at = now()
  WHERE id = p_contribution_id
  RETURNING * INTO v_record;

  BEGIN
    INSERT INTO public.audit_events (
      scope_type, tenant_id, actor_id, action_code,
      entity_type, entity_id, before_data, after_data, metadata
    ) VALUES (
      'tenant', v_tenant_id, auth.uid(), 'campaign_contribution_' || p_decision,
      'campaign_contribution', p_contribution_id,
      jsonb_build_object('status', v_old_status),
      jsonb_build_object('status', v_new_status, 'verified_by', auth.uid(), 'notes', p_notes),
      jsonb_build_object('campaign_id', v_record.campaign_id, 'contributor_id', v_record.contributor_id)
    );
  EXCEPTION WHEN OTHERS THEN NULL;
  END;

  RETURN v_record;
END;
$$;


--
-- Name: account_deletion_requests; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.account_deletion_requests (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    status text DEFAULT 'pending'::text NOT NULL,
    reason text,
    requested_at timestamp with time zone DEFAULT now(),
    completed_at timestamp with time zone,
    initiated_by text DEFAULT 'user_self'::text NOT NULL,
    admin_id uuid,
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone DEFAULT now(),
    tenant_id uuid NOT NULL
);


--
-- Name: achievements; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.achievements (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    profile_id uuid,
    title text NOT NULL,
    description text,
    year integer,
    url text,
    achievement_type text,
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone DEFAULT now(),
    tenant_id uuid NOT NULL
);


--
-- Name: audit_events; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.audit_events (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    scope_type public.audit_scope_type_enum NOT NULL,
    tenant_id uuid NOT NULL,
    actor_id uuid,
    actor_platform_role public.platform_role_enum,
    actor_tenant_role public.tenant_role_enum,
    action_code text NOT NULL,
    entity_type text,
    entity_id uuid,
    before_data jsonb,
    after_data jsonb,
    metadata jsonb DEFAULT '{}'::jsonb NOT NULL,
    request_id text,
    ip_hash text,
    user_agent_hash text,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT audit_tenant_scope_requires_tenant CHECK (((scope_type <> 'tenant'::public.audit_scope_type_enum) OR (tenant_id IS NOT NULL)))
);


--
-- Name: TABLE audit_events; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.audit_events IS 'Immutable canonical audit trail. Every authorization-relevant action (role grants, revocations, tenant changes, support access, entitlement changes, privileged admin actions) must create a record here.';


--
-- Name: activity_events; Type: VIEW; Schema: public; Owner: -
--

CREATE VIEW public.activity_events AS
 SELECT id,
    actor_id,
    actor_platform_role AS actor_role,
    action_code,
    action_code AS action_label,
    entity_type,
    entity_id,
    NULLIF((metadata ->> 'entity_name'::text), ''::text) AS entity_name,
    metadata,
    before_data AS old_values,
    after_data AS new_values,
    request_id AS route,
    'system'::text AS source,
    (metadata -> 'impact'::text) AS impact,
    NULL::inet AS ip_address,
    user_agent_hash AS user_agent,
    created_at,
    (metadata ->> 'idempotency_key'::text) AS idempotency_key,
    tenant_id,
    scope_type
   FROM public.audit_events;


--
-- Name: VIEW activity_events; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON VIEW public.activity_events IS 'Read-only compatibility view over forge.audit_events for legacy Edge Functions';


--
-- Name: activity_log; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.activity_log (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    description text NOT NULL,
    activity_type text NOT NULL,
    user_id uuid,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    metadata jsonb DEFAULT '{}'::jsonb,
    tenant_id uuid NOT NULL
);


--
-- Name: activity_logs; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.activity_logs (
    id uuid DEFAULT extensions.uuid_generate_v4() NOT NULL,
    profile_id uuid,
    action text NOT NULL,
    entity_type text NOT NULL,
    entity_id text NOT NULL,
    details jsonb,
    created_at timestamp with time zone DEFAULT now(),
    tenant_id uuid NOT NULL
);


--
-- Name: admin_actions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.admin_actions (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tenant_id uuid NOT NULL,
    actor_id uuid NOT NULL,
    action_code text NOT NULL,
    target_type text,
    target_id uuid,
    before_data jsonb,
    after_data jsonb,
    metadata jsonb DEFAULT '{}'::jsonb NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: TABLE admin_actions; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.admin_actions IS 'Tenant-scoped admin action audit log. Immutable once written.';


--
-- Name: admin_analytics_audit_log; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.admin_analytics_audit_log (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    admin_id uuid,
    function_name text NOT NULL,
    parameters jsonb,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL
);


--
-- Name: TABLE admin_analytics_audit_log; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.admin_analytics_audit_log IS 'Audit log for admin analytics RPC access. Compatibility surface.';


--
-- Name: admin_deletion_audit_log; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.admin_deletion_audit_log (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    actor_id uuid NOT NULL,
    target_user_id uuid NOT NULL,
    deletion_type text NOT NULL,
    reason text,
    context jsonb,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL
);


--
-- Name: admin_impersonation_sessions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.admin_impersonation_sessions (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    admin_id uuid NOT NULL,
    target_user_id uuid NOT NULL,
    session_token text DEFAULT encode(extensions.gen_random_bytes(32), 'hex'::text),
    started_at timestamp with time zone DEFAULT now(),
    expires_at timestamp with time zone DEFAULT (now() + '02:00:00'::interval),
    ended_at timestamp with time zone,
    ip_address text,
    user_agent text,
    metadata jsonb DEFAULT '{}'::jsonb,
    tenant_id uuid NOT NULL
);


--
-- Name: COLUMN admin_impersonation_sessions.session_token; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.admin_impersonation_sessions.session_token IS 'Unique token for this impersonation session';


--
-- Name: admin_invalid_degree_programs_audit; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.admin_invalid_degree_programs_audit (
    id uuid NOT NULL,
    old_degree_program text,
    snapshot_at timestamp with time zone DEFAULT now(),
    tenant_id uuid NOT NULL
);


--
-- Name: admin_narratives; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.admin_narratives (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    admin_id uuid,
    narrative_json jsonb,
    generated_at timestamp with time zone DEFAULT now(),
    expires_at timestamp with time zone,
    college_id uuid,
    tenant_id uuid NOT NULL
);


--
-- Name: admin_notifications; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.admin_notifications (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    notification_type text DEFAULT 'event_created'::text NOT NULL,
    entity_type text NOT NULL,
    entity_id uuid,
    message text,
    created_by uuid,
    is_read boolean DEFAULT false NOT NULL,
    tenant_id uuid NOT NULL
);


--
-- Name: ai_usage_logs; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.ai_usage_logs (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid,
    feature text NOT NULL,
    action text NOT NULL,
    model_used text,
    status text DEFAULT 'success'::text NOT NULL,
    input_length integer,
    output_summary text,
    metadata jsonb,
    error_message text,
    input_tokens integer,
    output_tokens integer,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    college_id uuid,
    tenant_id uuid NOT NULL
);


--
-- Name: TABLE ai_usage_logs; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.ai_usage_logs IS 'Audit log for AI feature usage. Compatibility surface for Edge Functions.';


--
-- Name: alert_transition_suggestions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.alert_transition_suggestions (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    alert_id uuid NOT NULL,
    current_keywords text[] DEFAULT '{}'::text[],
    current_experience_level text,
    current_min_salary numeric,
    current_max_salary numeric,
    suggested_keywords text[] DEFAULT '{}'::text[],
    suggested_experience_level text NOT NULL,
    suggested_min_salary numeric NOT NULL,
    suggested_max_salary numeric NOT NULL,
    reasoning text,
    status text DEFAULT 'pending'::text NOT NULL,
    created_at timestamp with time zone DEFAULT now(),
    responded_at timestamp with time zone,
    tenant_id uuid NOT NULL
);


--
-- Name: alumni_giving_audit_events; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.alumni_giving_audit_events (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    giving_item_id uuid,
    contribution_id uuid,
    actor_id uuid NOT NULL,
    actor_role text,
    action_code text NOT NULL,
    action_label text NOT NULL,
    old_values jsonb,
    new_values jsonb,
    metadata jsonb,
    source text DEFAULT 'rpc'::text NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL
);


--
-- Name: alumni_giving_contributions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.alumni_giving_contributions (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    giving_item_id uuid NOT NULL,
    contributor_id uuid NOT NULL,
    amount numeric(12,2) NOT NULL,
    currency text DEFAULT 'INR'::text NOT NULL,
    status public.alumni_giving_contribution_status DEFAULT 'pending'::public.alumni_giving_contribution_status NOT NULL,
    is_anonymous boolean DEFAULT false NOT NULL,
    contributor_note text,
    proof_reference text,
    proof_upload_url text,
    submitted_at timestamp with time zone,
    verified_by uuid,
    verified_at timestamp with time zone,
    verification_notes text,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    legacy_source_type text,
    legacy_source_id uuid,
    tenant_id uuid NOT NULL
);


--
-- Name: alumni_giving_item_links; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.alumni_giving_item_links (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    giving_item_id uuid NOT NULL,
    link_type public.alumni_giving_item_link_type NOT NULL,
    linked_entity_id uuid NOT NULL,
    is_primary boolean DEFAULT false NOT NULL,
    display_context text DEFAULT 'full'::text NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL
);


--
-- Name: alumni_giving_items; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.alumni_giving_items (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    title text NOT NULL,
    description text,
    purpose_type public.alumni_giving_item_purpose_type DEFAULT 'institution_general'::public.alumni_giving_item_purpose_type NOT NULL,
    goal_amount numeric(12,2),
    currency text DEFAULT 'INR'::text NOT NULL,
    payment_mode public.alumni_giving_payment_mode DEFAULT 'none'::public.alumni_giving_payment_mode NOT NULL,
    manual_instructions text,
    reference_label text DEFAULT 'Transaction Reference / UTR'::text,
    requires_proof boolean DEFAULT true NOT NULL,
    is_refundable boolean DEFAULT false NOT NULL,
    refund_policy text,
    allow_anonymous boolean DEFAULT false NOT NULL,
    allow_students boolean DEFAULT false NOT NULL,
    allow_employers boolean DEFAULT false NOT NULL,
    compliance_disclaimer text,
    status public.alumni_giving_item_status DEFAULT 'draft'::public.alumni_giving_item_status NOT NULL,
    starts_at timestamp with time zone,
    ends_at timestamp with time zone,
    created_by uuid NOT NULL,
    reviewed_by uuid,
    reviewed_at timestamp with time zone,
    review_notes text,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    legacy_source_type text,
    legacy_source_id uuid,
    tenant_id uuid NOT NULL
);


--
-- Name: alumni_profiles; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.alumni_profiles (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tenant_id uuid NOT NULL,
    profile_id uuid NOT NULL,
    graduation_year integer,
    degree text,
    current_company text,
    current_job_title text,
    location text,
    is_public boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: TABLE alumni_profiles; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.alumni_profiles IS 'Public alumni profile card scoped to a tenant. Tier 3: tenant derived from profile_id.';


--
-- Name: alumni_referrals; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.alumni_referrals (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    job_id uuid NOT NULL,
    shared_by_profile_id uuid NOT NULL,
    applicant_id uuid,
    job_application_id uuid,
    converted_to_application_at timestamp with time zone,
    converted_to_offer_at timestamp with time zone,
    outcome_status text DEFAULT 'pending'::text,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL
);


--
-- Name: api_versions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.api_versions (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    version text NOT NULL,
    status text DEFAULT 'active'::text NOT NULL,
    release_notes text,
    is_active boolean DEFAULT true NOT NULL,
    sunset_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL
);


--
-- Name: TABLE api_versions; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.api_versions IS 'Global API version catalog. Tier 4.';


--
-- Name: application_insights; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.application_insights (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    application_id uuid NOT NULL,
    user_id uuid NOT NULL,
    gap_analysis text NOT NULL,
    next_steps text[] DEFAULT '{}'::text[] NOT NULL,
    similar_roles text[] DEFAULT '{}'::text[] NOT NULL,
    created_at timestamp with time zone DEFAULT now(),
    tenant_id uuid NOT NULL
);


--
-- Name: auth_config; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.auth_config (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    key text NOT NULL,
    value text,
    description text,
    updated_at timestamp with time zone DEFAULT now(),
    tenant_id uuid NOT NULL
);


--
-- Name: auth_deletion_queue; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.auth_deletion_queue (
    user_id uuid NOT NULL,
    requested_by uuid NOT NULL,
    requested_at timestamp with time zone DEFAULT now() NOT NULL,
    processed_at timestamp with time zone,
    error_message text,
    tenant_id uuid NOT NULL,
    id uuid DEFAULT gen_random_uuid() NOT NULL
);


--
-- Name: avatar_oauth_backup; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.avatar_oauth_backup (
    id uuid NOT NULL,
    email text,
    first_name text,
    last_name text,
    full_name text,
    avatar_url text,
    graduation_year integer,
    degree text,
    major text,
    current_company text,
    current_position text,
    location text,
    bio text,
    linkedin_url text,
    twitter_url text,
    website_url text,
    is_verified boolean,
    is_mentor boolean,
    created_at timestamp with time zone,
    updated_at timestamp with time zone,
    mentor_availability text,
    mentor_topics text[],
    mentor_status text,
    mentee_status text,
    alumni_verification_status text,
    verification_document_url text,
    verification_notes text,
    verification_reviewed_by uuid,
    verification_reviewed_at timestamp with time zone,
    department text,
    phone text,
    github_url text,
    skills jsonb,
    account_type text,
    student_id text,
    is_employer boolean,
    company_name text,
    company_website text,
    industry text,
    phone_number text,
    is_admin boolean,
    role public.app_role_enum,
    job_title text,
    years_experience integer,
    current_location text,
    degree_program text,
    current_job_title text,
    major_specialization text,
    biography text,
    privacy_level text,
    is_online boolean,
    last_seen timestamp with time zone,
    username text,
    about text,
    headline text,
    company text,
    experience text,
    specialization text,
    achievements jsonb,
    interests jsonb,
    languages text[],
    social_links jsonb,
    verified boolean,
    batch_year integer,
    resume_url text,
    wants_job_alerts boolean,
    website text,
    is_available_for_mentorship boolean,
    mentorship_topics text[],
    date_of_birth date,
    company_location text,
    primary_role text,
    batch text,
    is_profile_complete boolean,
    show_in_directory boolean,
    privacy_settings jsonb,
    rejection_comment text,
    rejected_by uuid,
    rejection_date timestamp with time zone,
    admin_notes text,
    clarification_comment text,
    rejection_reason text,
    is_deleted boolean,
    deleted_at timestamp with time zone,
    deleted_by uuid,
    is_approved boolean,
    verified_at timestamp with time zone,
    degree_code text,
    education jsonb,
    work_experience jsonb,
    positions jsonb,
    profession text,
    location_city text,
    location_country text,
    company_size text,
    approval_status public.profile_approval_status,
    is_hidden boolean,
    visibility text,
    extra jsonb,
    is_active boolean,
    verified_by uuid,
    approved_at timestamp with time zone,
    approval_reason text,
    department_id uuid,
    avatar_path text,
    expected_graduation_year integer,
    approval_reviewed_by uuid,
    approval_reviewed_at timestamp with time zone,
    avatar_source text,
    avatar_storage_bucket text,
    tenant_id uuid NOT NULL
);


--
-- Name: avatar_upload_log; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.avatar_upload_log (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    uploaded_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL
);


--
-- Name: blocked_user_actions_log; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.blocked_user_actions_log (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    action_type text NOT NULL,
    performed_by uuid NOT NULL,
    actions_taken jsonb NOT NULL,
    performed_at timestamp with time zone DEFAULT now(),
    tenant_id uuid NOT NULL
);


--
-- Name: calendar_consent_audit; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.calendar_consent_audit (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    action text NOT NULL,
    old_calendar_sync_enabled boolean,
    new_calendar_sync_enabled boolean,
    old_calendar_sync_provider text,
    new_calendar_sync_provider text,
    ip_address text,
    user_agent text,
    created_at timestamp with time zone DEFAULT now(),
    tenant_id uuid NOT NULL
);


--
-- Name: clarification_requests; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.clarification_requests (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid,
    comment text,
    created_at timestamp with time zone DEFAULT now(),
    tenant_id uuid NOT NULL
);


--
-- Name: companies; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.companies (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tenant_id uuid NOT NULL,
    name text NOT NULL,
    website text,
    description text,
    logo_url text,
    status text DEFAULT 'active'::text NOT NULL,
    is_featured boolean DEFAULT false NOT NULL,
    created_by uuid,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: TABLE companies; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.companies IS 'Employer/company records posted inside a tenant. Tenant members see active companies.';


--
-- Name: company_team_members; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.company_team_members (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    company_id uuid NOT NULL,
    user_id uuid NOT NULL,
    role text DEFAULT 'member'::text NOT NULL,
    is_active boolean DEFAULT true NOT NULL,
    is_primary_contact boolean DEFAULT false NOT NULL,
    tenant_membership_id uuid,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL
);


--
-- Name: TABLE company_team_members; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.company_team_members IS 'Users attached to a company/employer record inside a tenant.';


--
-- Name: connections; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.connections (
    id uuid DEFAULT extensions.uuid_generate_v4() NOT NULL,
    requester_id uuid,
    recipient_id uuid,
    status text DEFAULT 'pending'::text,
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone DEFAULT now(),
    addressee_id uuid,
    version integer DEFAULT 1,
    e2e_run_id text,
    tenant_id uuid NOT NULL
);


--
-- Name: consent_versions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.consent_versions (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    consent_key text NOT NULL,
    version text NOT NULL,
    title text NOT NULL,
    content text NOT NULL,
    is_active boolean DEFAULT true NOT NULL,
    effective_from timestamp with time zone DEFAULT now() NOT NULL,
    effective_until timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL
);


--
-- Name: TABLE consent_versions; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.consent_versions IS 'Global consent/version catalog. Tier 4. Tenant acceptance records live in a tenant-scoped table.';


--
-- Name: contact_submissions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.contact_submissions (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tenant_id uuid DEFAULT '00000000-0000-0000-0000-000000000001'::uuid NOT NULL,
    name text NOT NULL,
    email text NOT NULL,
    role text,
    subject text NOT NULL,
    message text NOT NULL,
    status text DEFAULT 'new'::text NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: content_approvals; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.content_approvals (
    id bigint NOT NULL,
    tenant_id uuid DEFAULT '00000000-0000-0000-0000-000000000001'::uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now(),
    content_type text NOT NULL,
    content_data jsonb,
    creator_id uuid NOT NULL,
    reviewer_id uuid,
    status text DEFAULT 'pending'::text NOT NULL,
    reviewed_at timestamp with time zone,
    rejection_reason text
);


--
-- Name: content_approvals_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.content_approvals ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.content_approvals_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: content_moderation; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.content_moderation (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tenant_id uuid NOT NULL,
    entity_type text NOT NULL,
    entity_id uuid NOT NULL,
    reported_by uuid,
    reason text,
    status text DEFAULT 'pending'::text NOT NULL,
    reviewed_by uuid,
    reviewed_at timestamp with time zone,
    resolution_note text,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT content_moderation_status_check CHECK ((status = ANY (ARRAY['pending'::text, 'approved'::text, 'rejected'::text, 'escalated'::text])))
);


--
-- Name: TABLE content_moderation; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.content_moderation IS 'Tenant-scoped content moderation queue.';


--
-- Name: conversation_members; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.conversation_members (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    conversation_id uuid NOT NULL,
    user_id uuid NOT NULL,
    role text DEFAULT 'member'::text NOT NULL,
    joined_at timestamp with time zone DEFAULT now() NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL
);


--
-- Name: TABLE conversation_members; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.conversation_members IS 'Role-based membership for group conversations.';


--
-- Name: conversation_participants; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.conversation_participants (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    conversation_id uuid NOT NULL,
    user_id uuid NOT NULL,
    last_read_at timestamp with time zone,
    is_muted boolean DEFAULT false NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL
);


--
-- Name: TABLE conversation_participants; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.conversation_participants IS 'Participation/read-state for group conversations.';


--
-- Name: conversations; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.conversations (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tenant_id uuid NOT NULL,
    type text DEFAULT 'group'::text NOT NULL,
    title text NOT NULL,
    description text,
    is_public boolean DEFAULT false NOT NULL,
    created_by uuid,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: TABLE conversations; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.conversations IS 'Tenant-scoped group or channel conversation. Read is participant-based.';


--
-- Name: cookie_consent_logs; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.cookie_consent_logs (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid,
    anonymous_session_id text,
    consent_version text NOT NULL,
    policy_version text NOT NULL,
    categories_accepted text[] DEFAULT '{}'::text[] NOT NULL,
    categories_rejected text[] DEFAULT '{}'::text[] NOT NULL,
    source_page text,
    ip_address_hash text,
    user_agent_hash text,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL
);


--
-- Name: cron_execution_log; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.cron_execution_log (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    job_name text NOT NULL,
    started_at timestamp with time zone DEFAULT now() NOT NULL,
    finished_at timestamp with time zone,
    status text NOT NULL,
    error_message text,
    rows_affected jsonb DEFAULT '{}'::jsonb,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL
);


--
-- Name: csv_import_history; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.csv_import_history (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    tenant_id uuid NOT NULL,
    file_name text,
    file_size_bytes integer,
    row_count integer,
    status public.import_status_enum DEFAULT 'pending'::public.import_status_enum NOT NULL,
    import_batch_id uuid,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: TABLE csv_import_history; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.csv_import_history IS 'User-visible CSV import history. Users can see own history; tenant/platform admins may see tenant-level.';


--
-- Name: dashboard_preferences; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.dashboard_preferences (
    user_id uuid NOT NULL,
    layout_json jsonb DEFAULT '{}'::jsonb NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL
);


--
-- Name: dashboard_rate_limits; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.dashboard_rate_limits (
    user_id uuid NOT NULL,
    rpc_name text NOT NULL,
    call_count integer DEFAULT 0 NOT NULL,
    window_start timestamp with time zone DEFAULT now() NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL,
    id uuid DEFAULT gen_random_uuid() NOT NULL
);


--
-- Name: data_subject_requests; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.data_subject_requests (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    request_type text NOT NULL,
    status text DEFAULT 'pending'::text NOT NULL,
    details text,
    admin_notes text,
    completed_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL
);


--
-- Name: data_validation_runs; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.data_validation_runs (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    run_by uuid,
    scope text DEFAULT 'all'::text NOT NULL,
    started_at timestamp with time zone DEFAULT now() NOT NULL,
    finished_at timestamp with time zone,
    status text DEFAULT 'running'::text NOT NULL,
    summary jsonb DEFAULT '{}'::jsonb,
    error_message text,
    tenant_id uuid NOT NULL
);


--
-- Name: degree_programs; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.degree_programs (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    degree_id uuid NOT NULL,
    code text NOT NULL,
    name text NOT NULL,
    duration_months integer,
    description text,
    is_active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL
);


--
-- Name: TABLE degree_programs; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.degree_programs IS 'Programs offered under a degree. Tier 4 child of degrees.';


--
-- Name: degrees; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.degrees (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    code text NOT NULL,
    name text NOT NULL,
    level text,
    description text,
    is_active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL
);


--
-- Name: TABLE degrees; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.degrees IS 'Global academic degree catalog. Tier 4: no tenant_id. Tenant overrides use tenant_customizations.';


--
-- Name: deletion_queue; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.deletion_queue (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    reason text,
    status text DEFAULT 'pending'::text NOT NULL,
    error text,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    processed_at timestamp with time zone,
    tenant_id uuid NOT NULL
);


--
-- Name: departments; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.departments (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tenant_id uuid NOT NULL,
    name text NOT NULL,
    code text,
    parent_department_id uuid,
    is_active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: TABLE departments; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.departments IS 'College/institute departments scoped to a tenant.';


--
-- Name: directory_audit_logs; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.directory_audit_logs (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    actor_id uuid NOT NULL,
    action text NOT NULL,
    target_profile_id uuid,
    meta jsonb DEFAULT '{}'::jsonb,
    ip_address inet,
    user_agent text,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL
);


--
-- Name: dm_messages; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.dm_messages (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    dm_thread_id uuid NOT NULL,
    sender_id uuid NOT NULL,
    content text NOT NULL,
    sent_at timestamp with time zone DEFAULT now() NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL
);


--
-- Name: TABLE dm_messages; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.dm_messages IS 'DM thread messages.';


--
-- Name: dm_participants; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.dm_participants (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    dm_thread_id uuid NOT NULL,
    user_id uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL
);


--
-- Name: TABLE dm_participants; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.dm_participants IS 'Participants of a DM thread.';


--
-- Name: dm_threads; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.dm_threads (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tenant_id uuid NOT NULL,
    created_by uuid,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: TABLE dm_threads; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.dm_threads IS 'One-to-one or small direct-message thread. Tenant admin read requires break-glass support session.';


--
-- Name: education_history; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.education_history (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    profile_id uuid NOT NULL,
    institution_name text NOT NULL,
    degree_earned text,
    field_of_study text,
    start_year integer,
    end_year integer,
    is_current boolean DEFAULT false NOT NULL,
    grade text,
    description text,
    visibility text DEFAULT 'tenant'::text NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL,
    CONSTRAINT education_history_visibility_check CHECK ((visibility = ANY (ARRAY['private'::text, 'tenant'::text, 'public'::text])))
);


--
-- Name: email_action_tokens; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.email_action_tokens (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    token text DEFAULT encode(extensions.gen_random_bytes(32), 'hex'::text) NOT NULL,
    action_type text NOT NULL,
    target_id uuid NOT NULL,
    target_type text DEFAULT 'job'::text NOT NULL,
    created_by uuid NOT NULL,
    recipient_email text NOT NULL,
    used_at timestamp with time zone,
    expires_at timestamp with time zone DEFAULT (now() + '24:00:00'::interval) NOT NULL,
    created_at timestamp with time zone DEFAULT now(),
    tenant_id uuid NOT NULL
);


--
-- Name: email_consent_audit; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.email_consent_audit (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid,
    email text,
    consent_type text NOT NULL,
    old_value boolean,
    new_value boolean,
    source text DEFAULT 'app'::text,
    ip_address text,
    user_agent text,
    created_at timestamp with time zone DEFAULT now(),
    tenant_id uuid NOT NULL
);


--
-- Name: email_logs; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.email_logs (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    template_key text NOT NULL,
    subject text NOT NULL,
    status text DEFAULT 'sent'::text,
    error_message text,
    created_at timestamp with time zone DEFAULT now(),
    recipient_email text,
    recipient_user_id uuid,
    category text,
    provider text DEFAULT 'resend'::text,
    provider_message_id text,
    provider_response jsonb,
    metadata jsonb DEFAULT '{}'::jsonb,
    body_preview text,
    delivered_at timestamp with time zone,
    bounced_at timestamp with time zone,
    complained_at timestamp with time zone,
    opened_at timestamp with time zone,
    clicked_at timestamp with time zone,
    queue_id uuid,
    sent_at timestamp with time zone,
    esp_message_id text,
    cost_usd numeric(10,4),
    delivery_latency_ms integer,
    delivery_status text,
    bounce_reason text,
    complaint_feedback text,
    tenant_id uuid NOT NULL
);


--
-- Name: email_preferences; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.email_preferences (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    email text,
    transactional_enabled boolean DEFAULT true,
    marketing_enabled boolean DEFAULT false,
    job_alerts_enabled boolean DEFAULT true,
    event_updates_enabled boolean DEFAULT true,
    mentorship_enabled boolean DEFAULT true,
    messaging_enabled boolean DEFAULT true,
    quiet_hours_enabled boolean DEFAULT false,
    quiet_hours_start time without time zone,
    quiet_hours_end time without time zone,
    timezone text DEFAULT 'Asia/Kolkata'::text,
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone DEFAULT now(),
    newsletter_enabled boolean DEFAULT false,
    tenant_id uuid NOT NULL
);


--
-- Name: email_queue; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.email_queue (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    template_key text NOT NULL,
    status text DEFAULT 'pending'::text,
    attempts integer DEFAULT 0,
    error_message text,
    created_at timestamp with time zone DEFAULT now(),
    to_email text,
    from_email text,
    from_name text,
    category text DEFAULT 'transactional'::text,
    priority integer DEFAULT 5,
    idempotency_key text,
    scheduled_at timestamp with time zone DEFAULT now(),
    recipient_user_id uuid,
    template_data jsonb DEFAULT '{}'::jsonb,
    max_retries integer DEFAULT 3,
    provider_message_id text,
    updated_at timestamp with time zone DEFAULT now(),
    sent_at timestamp with time zone,
    retry_count integer DEFAULT 0,
    next_retry_at timestamp with time zone,
    template_id uuid,
    tenant_id uuid NOT NULL
);


--
-- Name: email_rate_limits; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.email_rate_limits (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    bucket_key text NOT NULL,
    count integer DEFAULT 0 NOT NULL,
    window_start timestamp with time zone DEFAULT now() NOT NULL,
    window_end timestamp with time zone NOT NULL,
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone DEFAULT now(),
    tenant_id uuid NOT NULL
);


--
-- Name: email_suppression; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.email_suppression (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    email text NOT NULL,
    user_id uuid,
    reason text NOT NULL,
    source text DEFAULT 'system'::text,
    details jsonb DEFAULT '{}'::jsonb,
    created_at timestamp with time zone DEFAULT now(),
    created_by uuid,
    category text,
    tenant_id uuid NOT NULL
);


--
-- Name: email_template_versions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.email_template_versions (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    email_template_id uuid NOT NULL,
    version_number integer NOT NULL,
    subject text NOT NULL,
    body_html text,
    body_text text,
    is_active boolean DEFAULT false NOT NULL,
    effective_from timestamp with time zone,
    effective_until timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL
);


--
-- Name: TABLE email_template_versions; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.email_template_versions IS 'Versioned email templates. Tier 4 child of email_templates.';


--
-- Name: email_templates; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.email_templates (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    template_key text NOT NULL,
    name text NOT NULL,
    category text,
    subject text NOT NULL,
    body_html text,
    body_text text,
    variables jsonb DEFAULT '{}'::jsonb NOT NULL,
    is_active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL
);


--
-- Name: TABLE email_templates; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.email_templates IS 'Global email template catalog. Tenant overrides use tenant_customizations. Tier 4.';


--
-- Name: email_webhook_events; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.email_webhook_events (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    provider text DEFAULT 'resend'::text,
    event_id text NOT NULL,
    event_type text NOT NULL,
    provider_message_id text,
    payload jsonb NOT NULL,
    processed boolean DEFAULT false,
    processing_error text,
    created_at timestamp with time zone DEFAULT now(),
    processed_at timestamp with time zone,
    tenant_id uuid NOT NULL
);


--
-- Name: employer_pipeline_stages; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.employer_pipeline_stages (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tenant_id uuid NOT NULL,
    name text NOT NULL,
    sort_order integer DEFAULT 0 NOT NULL,
    color text,
    is_default boolean DEFAULT false NOT NULL,
    created_by uuid,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: TABLE employer_pipeline_stages; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.employer_pipeline_stages IS 'Stages of the recruitment pipeline inside a tenant.';


--
-- Name: environment_marker; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.environment_marker (
    id integer DEFAULT 1 NOT NULL,
    environment text NOT NULL,
    project_name text NOT NULL,
    is_production boolean DEFAULT false NOT NULL,
    reset_allowed boolean DEFAULT false NOT NULL,
    updated_at timestamp with time zone DEFAULT now(),
    tenant_id uuid NOT NULL
);


--
-- Name: event_attendees; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.event_attendees (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    event_id uuid NOT NULL,
    user_id uuid NOT NULL,
    status text DEFAULT 'registered'::text NOT NULL,
    attended_at timestamp with time zone,
    checked_in_by uuid,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL,
    CONSTRAINT event_attendees_status_check CHECK ((status = ANY (ARRAY['registered'::text, 'attended'::text, 'cancelled'::text, 'no_show'::text])))
);


--
-- Name: event_feedback; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.event_feedback (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    event_id uuid NOT NULL,
    user_id uuid NOT NULL,
    rating integer,
    comments text,
    is_public boolean DEFAULT false NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL
);


--
-- Name: event_groups; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.event_groups (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tenant_id uuid NOT NULL,
    event_id uuid NOT NULL,
    group_id uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: event_payment_records; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.event_payment_records (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    event_id uuid NOT NULL,
    user_id uuid NOT NULL,
    amount numeric(12,2) NOT NULL,
    currency text DEFAULT 'INR'::text NOT NULL,
    status text DEFAULT 'pending'::text NOT NULL,
    transaction_ref text,
    paid_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL,
    CONSTRAINT event_payment_records_status_check CHECK ((status = ANY (ARRAY['pending'::text, 'completed'::text, 'failed'::text, 'refunded'::text])))
);


--
-- Name: event_payment_settings; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.event_payment_settings (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tenant_id uuid NOT NULL,
    event_id uuid,
    payment_provider text DEFAULT 'razorpay'::text NOT NULL,
    settings jsonb DEFAULT '{}'::jsonb NOT NULL,
    is_active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: event_rsvps; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.event_rsvps (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    event_id uuid NOT NULL,
    user_id uuid NOT NULL,
    attendance_status text DEFAULT 'registered'::text NOT NULL,
    wants_to_volunteer boolean DEFAULT false NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL,
    CONSTRAINT event_rsvps_attendance_status_check CHECK ((attendance_status = ANY (ARRAY['registered'::text, 'attended'::text, 'cancelled'::text, 'no_show'::text])))
);


--
-- Name: TABLE event_rsvps; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.event_rsvps IS 'Event RSVPs. Module 004 adds updated_at and policies.';


--
-- Name: events; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.events (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tenant_id uuid NOT NULL,
    title text NOT NULL,
    description text,
    short_description text,
    long_description text,
    start_date timestamp with time zone NOT NULL,
    end_date timestamp with time zone NOT NULL,
    start_at timestamp with time zone,
    end_at timestamp with time zone,
    venue text,
    location text,
    is_virtual boolean DEFAULT false NOT NULL,
    virtual_link text,
    virtual_meeting_link text,
    organizer_id uuid,
    created_by uuid NOT NULL,
    updated_by uuid,
    featured_image_url text,
    featured_image_path text,
    is_featured boolean DEFAULT false NOT NULL,
    is_published boolean DEFAULT false NOT NULL,
    is_public boolean DEFAULT true NOT NULL,
    is_approved boolean DEFAULT false NOT NULL,
    is_rejected boolean DEFAULT false NOT NULL,
    approval_status text DEFAULT 'pending'::text NOT NULL,
    rejection_reason text,
    requires_approval boolean DEFAULT true NOT NULL,
    registration_required boolean DEFAULT true NOT NULL,
    registration_url text,
    registration_deadline timestamp with time zone,
    category text DEFAULT 'General'::text NOT NULL,
    event_type text DEFAULT 'networking'::text NOT NULL,
    status text DEFAULT 'pending'::text NOT NULL,
    max_attendees integer,
    price numeric(10,2),
    price_type text,
    cost text,
    has_cost boolean DEFAULT false NOT NULL,
    sponsors text,
    sponsor_info text,
    tags text[],
    requirements text[],
    amenities text[],
    gallery text[],
    agenda jsonb,
    additional_info text,
    allow_volunteering boolean DEFAULT false NOT NULL,
    allow_waitlist boolean DEFAULT false NOT NULL,
    group_id uuid,
    reviewed_by uuid,
    reviewed_at timestamp with time zone,
    metadata jsonb DEFAULT '{}'::jsonb NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    visibility text DEFAULT 'tenant'::text NOT NULL,
    CONSTRAINT events_approval_status_check CHECK ((approval_status = ANY (ARRAY['pending'::text, 'approved'::text, 'rejected'::text]))),
    CONSTRAINT events_status_check CHECK ((status = ANY (ARRAY['pending'::text, 'published'::text, 'draft'::text, 'archived'::text, 'cancelled'::text]))),
    CONSTRAINT events_tenant_id_not_null CHECK ((tenant_id IS NOT NULL)),
    CONSTRAINT events_visibility_check CHECK ((visibility = ANY (ARRAY['public'::text, 'tenant'::text, 'private'::text])))
);


--
-- Name: TABLE events; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.events IS 'Tenant-scoped events. Created as Tier 1 root for module 004.';


--
-- Name: export_audit_logs; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.export_audit_logs (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    actor_id uuid NOT NULL,
    actor_role text NOT NULL,
    action text NOT NULL,
    module text NOT NULL,
    export_scope text NOT NULL,
    filters jsonb DEFAULT '{}'::jsonb,
    estimated_row_count integer,
    reason text,
    approval_status text DEFAULT 'not_required'::text NOT NULL,
    approved_by uuid,
    approved_at timestamp with time zone,
    file_path text,
    expires_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    metadata jsonb DEFAULT '{}'::jsonb,
    tenant_id uuid NOT NULL
);


--
-- Name: export_requests; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.export_requests (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    requester_id uuid NOT NULL,
    requester_role text NOT NULL,
    module text NOT NULL,
    scope text NOT NULL,
    reason text NOT NULL,
    filters jsonb DEFAULT '{}'::jsonb,
    estimated_row_count integer,
    sensitive_fields_included text[] DEFAULT '{}'::text[],
    status text DEFAULT 'pending'::text NOT NULL,
    approved_by uuid,
    approved_at timestamp with time zone,
    executed_at timestamp with time zone,
    file_path text,
    expires_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL
);


--
-- Name: feature_access_audit; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.feature_access_audit (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    feature_key text NOT NULL,
    action text DEFAULT 'view'::text NOT NULL,
    granted boolean NOT NULL,
    reason text,
    tenant_id uuid NOT NULL,
    metadata jsonb DEFAULT '{}'::jsonb NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: feature_catalog; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.feature_catalog (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    feature_key text NOT NULL,
    display_name text NOT NULL,
    description text,
    is_active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL
);


--
-- Name: feature_dependencies; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.feature_dependencies (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    parent_feature_id uuid NOT NULL,
    child_feature_id uuid NOT NULL,
    is_required boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL,
    CONSTRAINT feature_dependencies_no_self_loop CHECK ((parent_feature_id <> child_feature_id))
);


--
-- Name: TABLE feature_dependencies; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.feature_dependencies IS 'Feature prerequisite / dependency graph. Tier 4 child of feature_catalog.';


--
-- Name: feature_flags; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.feature_flags (
    key text NOT NULL,
    enabled boolean DEFAULT false NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL
);


--
-- Name: TABLE feature_flags; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.feature_flags IS 'Global on/off feature toggles. Temporary compatibility surface until full canonical entitlement migration.';


--
-- Name: feature_permission_requirements; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.feature_permission_requirements (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    feature_id uuid NOT NULL,
    permission_id uuid NOT NULL,
    action text DEFAULT 'access'::text NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: TABLE feature_permission_requirements; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.feature_permission_requirements IS 'Maps features to the permissions required to access them. A feature gate checks both entitlement AND permission.';


--
-- Name: feature_role_permissions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.feature_role_permissions (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    feature_key text NOT NULL,
    role text NOT NULL,
    permission_key text NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL
);


--
-- Name: group_audit_log; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.group_audit_log (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    group_id uuid,
    actor_id uuid NOT NULL,
    action text NOT NULL,
    details jsonb DEFAULT '{}'::jsonb,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL
);


--
-- Name: group_comments; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.group_comments (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    post_id uuid NOT NULL,
    parent_comment_id uuid,
    author_id uuid NOT NULL,
    content text NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL,
    edited_at timestamp with time zone,
    is_edited boolean DEFAULT false NOT NULL
);


--
-- Name: group_document_pins; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.group_document_pins (
    group_id uuid NOT NULL,
    document_id uuid NOT NULL,
    pinned_by uuid,
    pinned_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL
);


--
-- Name: group_documents; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.group_documents (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    group_id uuid NOT NULL,
    file_name text NOT NULL,
    file_url text NOT NULL,
    file_type text,
    file_size bigint,
    created_by uuid,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL
);


--
-- Name: group_invitations; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.group_invitations (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    group_id uuid NOT NULL,
    email text NOT NULL,
    invited_by uuid NOT NULL,
    role text DEFAULT 'member'::text NOT NULL,
    status text DEFAULT 'pending'::text NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL,
    CONSTRAINT group_invitations_status_check CHECK ((status = ANY (ARRAY['pending'::text, 'accepted'::text, 'rejected'::text, 'revoked'::text])))
);


--
-- Name: group_members; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.group_members (
    group_id uuid NOT NULL,
    user_id uuid NOT NULL,
    role text DEFAULT 'member'::text NOT NULL,
    status text DEFAULT 'active'::text NOT NULL,
    joined_at timestamp with time zone DEFAULT now() NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    invitation_email_sent_at timestamp with time zone,
    invitation_token text,
    invitation_expires_at timestamp with time zone,
    tenant_id uuid NOT NULL,
    CONSTRAINT group_members_role_check CHECK ((role = ANY (ARRAY['member'::text, 'admin'::text, 'moderator'::text]))),
    CONSTRAINT group_members_status_check CHECK ((status = ANY (ARRAY['active'::text, 'pending'::text, 'removed'::text, 'rejected'::text])))
);


--
-- Name: TABLE group_members; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.group_members IS 'Many-to-many membership between groups and profiles. Module 003 extends this with group_memberships for request flows.';


--
-- Name: group_membership_audit; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.group_membership_audit (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    group_id uuid NOT NULL,
    target_user_id uuid NOT NULL,
    actor_user_id uuid NOT NULL,
    action text NOT NULL,
    old_role text,
    new_role text,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL
);


--
-- Name: group_memberships; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.group_memberships (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    group_id uuid NOT NULL,
    user_id uuid NOT NULL,
    role text DEFAULT 'member'::text NOT NULL,
    status text DEFAULT 'pending'::text NOT NULL,
    requested_at timestamp with time zone DEFAULT now() NOT NULL,
    approved_by uuid,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL,
    CONSTRAINT group_memberships_status_check CHECK ((status = ANY (ARRAY['pending'::text, 'approved'::text, 'rejected'::text, 'removed'::text])))
);


--
-- Name: group_poll_options; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.group_poll_options (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    poll_id uuid NOT NULL,
    option_text text NOT NULL,
    sort_order integer DEFAULT 0 NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL,
    "position" integer DEFAULT 0 NOT NULL
);


--
-- Name: group_poll_votes; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.group_poll_votes (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    option_id uuid NOT NULL,
    user_id uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL,
    poll_id uuid,
    voter_id uuid
);


--
-- Name: group_polls; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.group_polls (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    group_id uuid NOT NULL,
    author_id uuid NOT NULL,
    question text NOT NULL,
    description text,
    ends_at timestamp with time zone,
    status text DEFAULT 'active'::text NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL,
    created_by uuid,
    is_closed boolean DEFAULT false NOT NULL,
    is_multiple_choice boolean DEFAULT false NOT NULL,
    closes_at timestamp with time zone,
    CONSTRAINT group_polls_status_check CHECK ((status = ANY (ARRAY['active'::text, 'closed'::text, 'archived'::text])))
);


--
-- Name: group_post_reactions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.group_post_reactions (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    post_id uuid NOT NULL,
    user_id uuid NOT NULL,
    reaction text NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL,
    CONSTRAINT group_post_reactions_reaction_check CHECK ((reaction = ANY (ARRAY['👍'::text, '🎉'::text, '💡'::text, '❤️'::text, '🤝'::text])))
);


--
-- Name: group_post_reports; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.group_post_reports (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    post_id uuid NOT NULL,
    reporter_id uuid NOT NULL,
    reason text,
    status text DEFAULT 'open'::text NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL
);

ALTER TABLE ONLY public.group_post_reports FORCE ROW LEVEL SECURITY;


--
-- Name: group_posts; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.group_posts (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    group_id uuid NOT NULL,
    author_id uuid NOT NULL,
    parent_post_id uuid,
    title text DEFAULT ''::text NOT NULL,
    content text,
    visibility text DEFAULT 'tenant'::text NOT NULL,
    is_pinned boolean DEFAULT false NOT NULL,
    status text DEFAULT 'published'::text NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL,
    user_id uuid,
    image_url text,
    has_image boolean DEFAULT false NOT NULL,
    CONSTRAINT group_posts_status_check CHECK ((status = ANY (ARRAY['published'::text, 'draft'::text, 'archived'::text, 'approved'::text, 'removed'::text]))),
    CONSTRAINT group_posts_visibility_check CHECK ((visibility = ANY (ARRAY['public'::text, 'tenant'::text, 'private'::text])))
);


--
-- Name: group_rate_limits; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.group_rate_limits (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    action_type text NOT NULL,
    window_start timestamp with time zone DEFAULT date_trunc('hour'::text, now()) NOT NULL,
    count integer DEFAULT 1 NOT NULL,
    tenant_id uuid NOT NULL
);


--
-- Name: group_resources; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.group_resources (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    group_id uuid NOT NULL,
    title text NOT NULL,
    description text,
    resource_url text,
    file_url text,
    created_by uuid,
    visibility text DEFAULT 'tenant'::text NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL,
    uploaded_by uuid,
    resource_type text DEFAULT 'link'::text NOT NULL,
    url text,
    storage_path text,
    storage_bucket text DEFAULT 'group-resources'::text NOT NULL,
    file_size integer,
    mime_type text,
    is_pinned boolean DEFAULT false NOT NULL,
    pin_order integer DEFAULT 0 NOT NULL,
    download_count integer DEFAULT 0 NOT NULL,
    CONSTRAINT group_resources_resource_type_check CHECK ((resource_type = ANY (ARRAY['link'::text, 'document'::text, 'image'::text, 'video'::text, 'other'::text]))),
    CONSTRAINT group_resources_visibility_check CHECK ((visibility = ANY (ARRAY['public'::text, 'tenant'::text, 'private'::text])))
);


--
-- Name: groups; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.groups (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tenant_id uuid NOT NULL,
    name text NOT NULL,
    description text,
    created_by uuid NOT NULL,
    visibility text DEFAULT 'tenant'::text NOT NULL,
    is_private boolean DEFAULT false NOT NULL,
    is_admin_only_posts boolean DEFAULT false NOT NULL,
    is_approved boolean DEFAULT false NOT NULL,
    approval_status text DEFAULT 'pending'::text NOT NULL,
    is_rejected boolean DEFAULT false NOT NULL,
    rejection_reason text,
    is_archived boolean DEFAULT false NOT NULL,
    archived_at timestamp with time zone,
    alumni_only boolean DEFAULT false NOT NULL,
    category text,
    tags text[],
    group_avatar_url text,
    metadata jsonb DEFAULT '{}'::jsonb NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    approved_by uuid,
    CONSTRAINT groups_approval_status_check CHECK ((approval_status = ANY (ARRAY['pending'::text, 'approved'::text, 'rejected'::text]))),
    CONSTRAINT groups_tenant_id_not_null CHECK ((tenant_id IS NOT NULL)),
    CONSTRAINT groups_visibility_check CHECK ((visibility = ANY (ARRAY['public'::text, 'tenant'::text, 'private'::text])))
);


--
-- Name: TABLE groups; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.groups IS 'Tenant-scoped groups. Created as Tier 1 root for module 003.';


--
-- Name: import_batch_rows; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.import_batch_rows (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    import_batch_id uuid NOT NULL,
    row_number integer NOT NULL,
    raw_data jsonb DEFAULT '{}'::jsonb NOT NULL,
    normalized_data jsonb,
    status public.import_status_enum DEFAULT 'pending'::public.import_status_enum NOT NULL,
    error_messages text[] DEFAULT '{}'::text[] NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: TABLE import_batch_rows; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.import_batch_rows IS 'Child rows of an import batch. Tier 2: inherits tenant via EXISTS join to import_batches. Never trust a denormalized tenant_id on this table.';


--
-- Name: import_batches; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.import_batches (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tenant_id uuid NOT NULL,
    module_key text NOT NULL,
    source text NOT NULL,
    original_filename text,
    file_url text,
    status public.import_status_enum DEFAULT 'pending'::public.import_status_enum NOT NULL,
    row_count integer,
    processed_count integer DEFAULT 0 NOT NULL,
    success_count integer DEFAULT 0 NOT NULL,
    error_count integer DEFAULT 0 NOT NULL,
    metadata jsonb DEFAULT '{}'::jsonb NOT NULL,
    initiated_by uuid,
    started_at timestamp with time zone,
    completed_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT import_batches_counts_non_negative CHECK (((COALESCE(row_count, 0) >= 0) AND (processed_count >= 0) AND (success_count >= 0) AND (error_count >= 0)))
);


--
-- Name: TABLE import_batches; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.import_batches IS 'Tenant-owned import job root. Tier 1: direct tenant_id. Admin-only write.';


--
-- Name: invitations; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.invitations (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tenant_id uuid NOT NULL,
    email text NOT NULL,
    invited_by uuid NOT NULL,
    tenant_role public.tenant_role_enum DEFAULT 'viewer'::public.tenant_role_enum NOT NULL,
    status text DEFAULT 'pending'::text NOT NULL,
    token_hash text NOT NULL,
    expires_at timestamp with time zone NOT NULL,
    accepted_by uuid,
    accepted_at timestamp with time zone,
    revoked_by uuid,
    revoked_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT invitations_email_lowercase CHECK ((email = lower(email))),
    CONSTRAINT invitations_status_check CHECK ((status = ANY (ARRAY['pending'::text, 'accepted'::text, 'revoked'::text, 'expired'::text])))
);


--
-- Name: TABLE invitations; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.invitations IS 'Tenant-scoped user invitations. Token hash is unique; status tracks lifecycle.';


--
-- Name: ip_rate_limits; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.ip_rate_limits (
    ip_address text NOT NULL,
    endpoint text NOT NULL,
    window_start timestamp with time zone DEFAULT now() NOT NULL,
    request_count integer DEFAULT 1 NOT NULL,
    blocked_until timestamp with time zone,
    tenant_id uuid NOT NULL,
    id uuid DEFAULT gen_random_uuid() NOT NULL
);


--
-- Name: job_alert_matches; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.job_alert_matches (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    job_alert_id uuid NOT NULL,
    job_id uuid NOT NULL,
    notified_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL
);


--
-- Name: TABLE job_alert_matches; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.job_alert_matches IS 'Matched jobs for a saved alert.';


--
-- Name: job_alerts; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.job_alerts (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    student_placement_profile_id uuid NOT NULL,
    name text,
    criteria jsonb DEFAULT '{}'::jsonb NOT NULL,
    frequency text DEFAULT 'daily'::text NOT NULL,
    is_active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL
);


--
-- Name: TABLE job_alerts; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.job_alerts IS 'Saved search alerts owned by a student placement profile.';


--
-- Name: job_application_audit; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.job_application_audit (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    application_id uuid NOT NULL,
    job_id uuid NOT NULL,
    applicant_id uuid NOT NULL,
    actor_id uuid NOT NULL,
    actor_role text NOT NULL,
    source text NOT NULL,
    old_status text,
    new_status text NOT NULL,
    reason text,
    metadata jsonb DEFAULT '{}'::jsonb,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL
);


--
-- Name: job_bookmarks; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.job_bookmarks (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    job_id uuid NOT NULL,
    user_id uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL
);


--
-- Name: TABLE job_bookmarks; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.job_bookmarks IS 'User bookmarks of jobs.';


--
-- Name: job_offer_responses; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.job_offer_responses (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    offer_letter_id uuid NOT NULL,
    response text NOT NULL,
    notes text,
    responded_by uuid,
    responded_at timestamp with time zone DEFAULT now() NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL
);


--
-- Name: TABLE job_offer_responses; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.job_offer_responses IS 'Candidate or staff response to an offer letter.';


--
-- Name: job_portal_audit_log; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.job_portal_audit_log (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    table_name text NOT NULL,
    record_id uuid NOT NULL,
    action text NOT NULL,
    old_data jsonb,
    new_data jsonb,
    performed_by uuid,
    performed_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL
);


--
-- Name: job_portal_config; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.job_portal_config (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    key text NOT NULL,
    value text NOT NULL,
    description text,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL
);


--
-- Name: jobs; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.jobs (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tenant_id uuid NOT NULL,
    title text NOT NULL,
    description text,
    location text,
    job_type text,
    company_id uuid,
    placement_drive_id uuid,
    created_by uuid NOT NULL,
    updated_by uuid,
    status text DEFAULT 'draft'::text NOT NULL,
    is_active boolean DEFAULT true NOT NULL,
    is_approved boolean DEFAULT false NOT NULL,
    is_rejected boolean DEFAULT false NOT NULL,
    approval_status text DEFAULT 'pending'::text NOT NULL,
    rejection_reason text,
    reviewed_by uuid,
    reviewed_at timestamp with time zone,
    application_deadline timestamp with time zone,
    salary_min numeric(12,2),
    salary_max numeric(12,2),
    currency text DEFAULT 'INR'::text NOT NULL,
    skills text[],
    requirements text,
    experience_required text,
    education_required text,
    education_level text,
    external_url text,
    application_url text,
    apply_url text,
    external_apply_url text,
    application_instructions text,
    contact_email text,
    contact_name text,
    contact_phone text,
    is_verified boolean DEFAULT false NOT NULL,
    published_at timestamp with time zone,
    opens_at timestamp with time zone,
    closes_at timestamp with time zone,
    archived_at timestamp with time zone,
    archived_by uuid,
    job_origin text DEFAULT 'employer_posted'::text NOT NULL,
    employer_owner_id uuid,
    co_owner_id uuid,
    placement_visibility text DEFAULT 'all'::text NOT NULL,
    placement_status text DEFAULT 'not_participating'::text NOT NULL,
    metadata jsonb DEFAULT '{}'::jsonb NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    application_management_enabled boolean DEFAULT true,
    posted_by uuid,
    user_id uuid,
    CONSTRAINT jobs_approval_status_check CHECK ((approval_status = ANY (ARRAY['pending'::text, 'approved'::text, 'rejected'::text]))),
    CONSTRAINT jobs_job_origin_check CHECK ((job_origin = ANY (ARRAY['employer_posted'::text, 'admin_posted'::text, 'imported'::text, 'quick_link'::text]))),
    CONSTRAINT jobs_placement_status_check CHECK ((placement_status = ANY (ARRAY['not_participating'::text, 'in_review'::text, 'approved'::text, 'rejected'::text]))),
    CONSTRAINT jobs_placement_visibility_check CHECK ((placement_visibility = ANY (ARRAY['all'::text, 'selected'::text, 'tenant'::text]))),
    CONSTRAINT jobs_status_check CHECK ((status = ANY (ARRAY['draft'::text, 'published'::text, 'closed'::text, 'archived'::text]))),
    CONSTRAINT jobs_tenant_id_not_null CHECK ((tenant_id IS NOT NULL))
);


--
-- Name: TABLE jobs; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.jobs IS 'Job posting inside a tenant. Created in 000_bootstrap_core.sql and extended here.';


--
-- Name: legacy_support_ticket_status_history; Type: VIEW; Schema: public; Owner: -
--

CREATE VIEW public.legacy_support_ticket_status_history AS
 SELECT id,
    tenant_id,
    actor_id,
    actor_platform_role,
    actor_tenant_role,
    action_code,
    entity_id AS support_ticket_id,
    (before_data ->> 'status'::text) AS old_status,
    (after_data ->> 'status'::text) AS new_status,
    before_data,
    after_data,
    metadata,
    created_at
   FROM public.audit_events
  WHERE ((entity_type = 'support_ticket'::text) AND (action_code = 'status_changed'::text));


--
-- Name: VIEW legacy_support_ticket_status_history; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON VIEW public.legacy_support_ticket_status_history IS 'Compatibility view mapping legacy support_ticket_status_history to canonical audit_events. Ensure the view is created with security_invoker=on in PG >=15 so RLS on audit_events is respected.';


--
-- Name: mentee_profiles; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.mentee_profiles (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tenant_id uuid NOT NULL,
    user_id uuid NOT NULL,
    bio text,
    goals jsonb DEFAULT '{}'::jsonb NOT NULL,
    is_active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: TABLE mentee_profiles; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.mentee_profiles IS 'Public mentee profile inside a tenant.';


--
-- Name: mentees; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.mentees (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tenant_id uuid DEFAULT '00000000-0000-0000-0000-000000000001'::uuid NOT NULL,
    user_id uuid,
    status text DEFAULT 'pending'::text,
    career_goals text,
    preferred_industry text[],
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: mentor_availability; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.mentor_availability (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    mentor_profile_id uuid NOT NULL,
    day_of_week integer NOT NULL,
    start_time time without time zone NOT NULL,
    end_time time without time zone NOT NULL,
    timezone text DEFAULT 'Asia/Kolkata'::text NOT NULL,
    is_active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL
);


--
-- Name: TABLE mentor_availability; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.mentor_availability IS 'Recurring weekly availability for a mentor.';


--
-- Name: mentor_calendar_auth; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.mentor_calendar_auth (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    mentor_profile_id uuid NOT NULL,
    provider text NOT NULL,
    provider_account_id text NOT NULL,
    access_token_encrypted text,
    refresh_token_encrypted text,
    token_expires_at timestamp with time zone,
    scopes text,
    is_active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL
);


--
-- Name: TABLE mentor_calendar_auth; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.mentor_calendar_auth IS 'OAuth credentials for a mentor calendar integration (encrypted at application layer).';


--
-- Name: mentor_profiles; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.mentor_profiles (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tenant_id uuid NOT NULL,
    user_id uuid NOT NULL,
    bio text,
    expertise jsonb DEFAULT '{}'::jsonb NOT NULL,
    max_mentees integer DEFAULT 5,
    is_active boolean DEFAULT true NOT NULL,
    rating numeric,
    total_sessions integer DEFAULT 0 NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: TABLE mentor_profiles; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.mentor_profiles IS 'Public mentor profile inside a tenant.';


--
-- Name: mentors; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.mentors (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tenant_id uuid DEFAULT '00000000-0000-0000-0000-000000000001'::uuid NOT NULL,
    user_id uuid,
    status text DEFAULT 'pending'::text,
    expertise text[],
    mentoring_experience_years integer,
    max_mentees integer DEFAULT 5,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    mentoring_capacity_hours_per_month integer,
    mentoring_preferences jsonb,
    mentoring_statement text,
    mentoring_experience_description text,
    visibility_consent boolean DEFAULT true NOT NULL
);


--
-- Name: mentorship_appointments; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.mentorship_appointments (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    relationship_id uuid NOT NULL,
    scheduled_at timestamp with time zone NOT NULL,
    duration_minutes integer,
    status text DEFAULT 'scheduled'::text NOT NULL,
    location text,
    notes text,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL
);


--
-- Name: TABLE mentorship_appointments; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.mentorship_appointments IS 'A booked appointment within a mentorship relationship.';


--
-- Name: mentorship_audit_log; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.mentorship_audit_log (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    actor_id uuid,
    actor_role text,
    entity_type text NOT NULL,
    entity_id uuid NOT NULL,
    action text NOT NULL,
    old_status text,
    new_status text,
    reason text,
    metadata jsonb DEFAULT '{}'::jsonb,
    created_at timestamp with time zone DEFAULT now(),
    tenant_id uuid NOT NULL
);


--
-- Name: mentorship_feedback; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.mentorship_feedback (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    relationship_id uuid NOT NULL,
    from_user_id uuid NOT NULL,
    to_user_id uuid NOT NULL,
    rating integer,
    comment text,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL
);


--
-- Name: TABLE mentorship_feedback; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.mentorship_feedback IS 'Feedback exchanged between mentor and mentee within a relationship.';


--
-- Name: mentorship_goals; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.mentorship_goals (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    relationship_id uuid NOT NULL,
    title text NOT NULL,
    description text,
    status text DEFAULT 'active'::text NOT NULL,
    target_date date,
    created_by uuid,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL
);


--
-- Name: TABLE mentorship_goals; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.mentorship_goals IS 'A goal attached to a mentorship relationship.';


--
-- Name: mentorship_messages; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.mentorship_messages (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    relationship_id uuid NOT NULL,
    sender_id uuid NOT NULL,
    content text NOT NULL,
    sent_at timestamp with time zone DEFAULT now() NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL
);


--
-- Name: TABLE mentorship_messages; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.mentorship_messages IS 'Messages within a mentorship relationship.';


--
-- Name: mentorship_plans; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.mentorship_plans (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    relationship_id uuid NOT NULL,
    title text NOT NULL,
    description text,
    starts_at date,
    ends_at date,
    status text DEFAULT 'active'::text NOT NULL,
    created_by uuid,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL
);


--
-- Name: TABLE mentorship_plans; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.mentorship_plans IS 'A structured plan within a mentorship relationship.';


--
-- Name: mentorship_programs; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.mentorship_programs (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tenant_id uuid NOT NULL,
    program_id uuid,
    name text NOT NULL,
    description text,
    settings jsonb DEFAULT '{}'::jsonb NOT NULL,
    max_mentees_per_mentor integer,
    status text DEFAULT 'active'::text NOT NULL,
    is_active boolean DEFAULT true NOT NULL,
    created_by uuid,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: TABLE mentorship_programs; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.mentorship_programs IS 'A mentorship offering inside a tenant. May link to a generic program.';


--
-- Name: mentorship_progress; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.mentorship_progress (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    goal_id uuid NOT NULL,
    milestone text NOT NULL,
    status text DEFAULT 'in_progress'::text NOT NULL,
    notes text,
    achieved_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL
);


--
-- Name: TABLE mentorship_progress; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.mentorship_progress IS 'Progress milestones attached to a mentorship goal.';


--
-- Name: mentorship_rate_limits; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.mentorship_rate_limits (
    user_id uuid NOT NULL,
    request_count integer DEFAULT 0 NOT NULL,
    window_start timestamp with time zone DEFAULT now() NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL,
    id uuid DEFAULT gen_random_uuid() NOT NULL
);


--
-- Name: mentorship_relationships; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.mentorship_relationships (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    mentorship_id uuid NOT NULL,
    status text DEFAULT 'active'::text NOT NULL,
    relationship_type text,
    notes text,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL
);


--
-- Name: TABLE mentorship_relationships; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.mentorship_relationships IS 'Container for goals, sessions and messages within a mentorship.';


--
-- Name: mentorship_requests; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.mentorship_requests (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    mentorship_program_id uuid NOT NULL,
    requester_id uuid NOT NULL,
    requested_user_id uuid NOT NULL,
    requester_role text NOT NULL,
    status text DEFAULT 'pending'::text NOT NULL,
    message text,
    responded_by uuid,
    responded_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    mentor_id uuid,
    mentee_id uuid,
    tenant_id uuid NOT NULL,
    google_meet_link text,
    google_calendar_event_id text
);


--
-- Name: TABLE mentorship_requests; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.mentorship_requests IS 'A user request to join a mentorship program as mentor or mentee.';


--
-- Name: mentorship_schedule_audit; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.mentorship_schedule_audit (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    mentorship_request_id uuid NOT NULL,
    action text NOT NULL,
    old_scheduled_start_time timestamp with time zone,
    new_scheduled_start_time timestamp with time zone,
    old_scheduled_end_time timestamp with time zone,
    new_scheduled_end_time timestamp with time zone,
    old_meeting_link text,
    new_meeting_link text,
    performed_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now(),
    tenant_id uuid NOT NULL
);


--
-- Name: COLUMN mentorship_schedule_audit.action; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.mentorship_schedule_audit.action IS 'Type of action performed: schedule, reschedule, cancel, meeting_link_update';


--
-- Name: COLUMN mentorship_schedule_audit.performed_by; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.mentorship_schedule_audit.performed_by IS 'User who performed the action';


--
-- Name: mentorship_session_feedback; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.mentorship_session_feedback (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    session_id uuid NOT NULL,
    from_user_id uuid NOT NULL,
    rating integer,
    comment text,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL
);


--
-- Name: TABLE mentorship_session_feedback; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.mentorship_session_feedback IS 'Feedback tied to a specific mentorship session.';


--
-- Name: mentorship_sessions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.mentorship_sessions (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    relationship_id uuid NOT NULL,
    scheduled_at timestamp with time zone NOT NULL,
    duration_minutes integer,
    status text DEFAULT 'scheduled'::text NOT NULL,
    location text,
    notes text,
    created_by uuid,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL
);


--
-- Name: TABLE mentorship_sessions; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.mentorship_sessions IS 'A scheduled mentorship session within a relationship.';


--
-- Name: mentorships; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.mentorships (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    mentorship_program_id uuid NOT NULL,
    mentor_id uuid NOT NULL,
    mentee_id uuid NOT NULL,
    status text DEFAULT 'pending'::text NOT NULL,
    start_date date,
    end_date date,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL
);


--
-- Name: TABLE mentorships; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.mentorships IS 'An active mentor/mentee pairing under a program.';


--
-- Name: messages; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.messages (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    conversation_id uuid NOT NULL,
    sender_id uuid NOT NULL,
    content text NOT NULL,
    sent_at timestamp with time zone DEFAULT now() NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL
);


--
-- Name: TABLE messages; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.messages IS 'Group conversation messages.';


--
-- Name: module_catalog; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.module_catalog (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    module_key text NOT NULL,
    display_name text NOT NULL,
    description text,
    is_active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: module_templates; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.module_templates (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    module_key text NOT NULL,
    template_key text NOT NULL,
    name text NOT NULL,
    description text,
    config_schema jsonb DEFAULT '{}'::jsonb NOT NULL,
    default_config jsonb DEFAULT '{}'::jsonb NOT NULL,
    is_active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: TABLE module_templates; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.module_templates IS 'Global module configuration templates. Tier 4. Tenant application uses tenant_module_entitlements + tenant_customizations.';


--
-- Name: networking_group_members; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.networking_group_members (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    networking_group_id uuid NOT NULL,
    user_id uuid NOT NULL,
    role text DEFAULT 'member'::text NOT NULL,
    joined_at timestamp with time zone DEFAULT now() NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL
);


--
-- Name: networking_groups; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.networking_groups (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tenant_id uuid NOT NULL,
    name text NOT NULL,
    description text,
    created_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: news; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.news (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tenant_id uuid DEFAULT '00000000-0000-0000-0000-000000000001'::uuid NOT NULL,
    title text NOT NULL,
    slug text NOT NULL,
    content text NOT NULL,
    excerpt text,
    category_id uuid,
    author_id uuid,
    status text DEFAULT 'draft'::text NOT NULL,
    featured boolean DEFAULT false,
    view_count integer DEFAULT 0,
    published_at timestamp with time zone,
    expires_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    group_id uuid,
    featured_image_url text,
    featured_image_path text,
    scheduled_at timestamp with time zone,
    seo_title text,
    seo_description text
);


--
-- Name: news_audit_log; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.news_audit_log (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    actor_id uuid,
    entity_id uuid NOT NULL,
    action text NOT NULL,
    old_status text,
    new_status text,
    old_featured boolean,
    new_featured boolean,
    metadata jsonb DEFAULT '{}'::jsonb,
    created_at timestamp with time zone DEFAULT now(),
    tenant_id uuid NOT NULL
);


--
-- Name: news_categories; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.news_categories (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tenant_id uuid DEFAULT '00000000-0000-0000-0000-000000000001'::uuid NOT NULL,
    name text NOT NULL,
    slug text NOT NULL,
    description text,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: news_comment_audit_log; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.news_comment_audit_log (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    actor_id uuid,
    comment_id uuid NOT NULL,
    news_id uuid NOT NULL,
    action text NOT NULL,
    old_content text,
    new_content text,
    created_at timestamp with time zone DEFAULT now(),
    tenant_id uuid NOT NULL
);


--
-- Name: news_comments; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.news_comments (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    news_id uuid NOT NULL,
    user_id uuid NOT NULL,
    content text NOT NULL,
    parent_id uuid,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL
);


--
-- Name: news_views; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.news_views (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    news_id uuid NOT NULL,
    user_id uuid,
    ip_address text,
    viewed_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL
);


--
-- Name: notification_audit; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.notification_audit (
    id uuid DEFAULT extensions.uuid_generate_v4() NOT NULL,
    notification_id uuid NOT NULL,
    created_by uuid,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    event_type text NOT NULL,
    metadata jsonb DEFAULT '{}'::jsonb NOT NULL,
    tenant_id uuid NOT NULL
);


--
-- Name: notification_audit_log; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.notification_audit_log (
    id uuid DEFAULT extensions.uuid_generate_v4() NOT NULL,
    notification_id uuid,
    recipient_id uuid NOT NULL,
    notification_type text NOT NULL,
    sent_via text[],
    success boolean DEFAULT true NOT NULL,
    error_message text,
    metadata jsonb DEFAULT '{}'::jsonb,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL
);


--
-- Name: notification_delivery_log; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.notification_delivery_log (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    notification_id uuid NOT NULL,
    channel public.notification_channel_enum NOT NULL,
    provider text,
    status public.notification_status_enum NOT NULL,
    provider_response jsonb,
    sent_at timestamp with time zone,
    delivered_at timestamp with time zone,
    failed_at timestamp with time zone,
    error_message text,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL
);


--
-- Name: TABLE notification_delivery_log; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.notification_delivery_log IS 'Per-channel delivery attempts for a notification. Tier 2: parent-join RLS to notifications.';


--
-- Name: notification_digest_queue; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.notification_digest_queue (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tenant_id uuid NOT NULL,
    user_id uuid NOT NULL,
    digest_type text NOT NULL,
    scheduled_for timestamp with time zone NOT NULL,
    processed_at timestamp with time zone,
    status text DEFAULT 'queued'::text NOT NULL,
    result jsonb,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: TABLE notification_digest_queue; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.notification_digest_queue IS 'Pending digest generation jobs. Tier 1 tenant root scoped to user_id.';


--
-- Name: notification_digests; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.notification_digests (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tenant_id uuid NOT NULL,
    user_id uuid NOT NULL,
    digest_type text NOT NULL,
    frequency public.digest_frequency_enum NOT NULL,
    last_digest_at timestamp with time zone,
    next_digest_at timestamp with time zone,
    is_enabled boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: TABLE notification_digests; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.notification_digests IS 'Digest subscriptions per user/tenant. Tier 1 tenant root.';


--
-- Name: notification_events; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.notification_events (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tenant_id uuid NOT NULL,
    event_type text NOT NULL,
    severity public.notification_event_severity_enum DEFAULT 'info'::public.notification_event_severity_enum NOT NULL,
    payload jsonb DEFAULT '{}'::jsonb NOT NULL,
    triggered_by uuid,
    processed_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: TABLE notification_events; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.notification_events IS 'Tenant-level notification events and operational log. Tenant admin visible.';


--
-- Name: notification_preferences; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.notification_preferences (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    tenant_id uuid NOT NULL,
    channel public.notification_channel_enum NOT NULL,
    notification_type text,
    is_enabled boolean DEFAULT true NOT NULL,
    quiet_hours_start time without time zone,
    quiet_hours_end time without time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: TABLE notification_preferences; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.notification_preferences IS 'Per-user notification preferences. Tier 3: derives from user_id/profile. No user may see another user preferences.';


--
-- Name: notification_provider_configs; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.notification_provider_configs (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tenant_id uuid NOT NULL,
    channel public.notification_channel_enum NOT NULL,
    provider text NOT NULL,
    config jsonb DEFAULT '{}'::jsonb NOT NULL,
    is_active boolean DEFAULT true NOT NULL,
    created_by uuid,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: TABLE notification_provider_configs; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.notification_provider_configs IS 'Tenant-scoped notification provider configuration (SMTP, SMS gateway, push). Tier 1 tenant root.';


--
-- Name: oauth_tokens; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.oauth_tokens (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    provider text NOT NULL,
    access_token text,
    refresh_token text,
    expires_at timestamp with time zone,
    scope text,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: offer_letters; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.offer_letters (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    job_application_id uuid NOT NULL,
    status text DEFAULT 'draft'::text NOT NULL,
    offer_amount numeric,
    currency text DEFAULT 'INR'::text,
    joining_date date,
    expires_at timestamp with time zone,
    sent_by uuid,
    sent_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL
);


--
-- Name: TABLE offer_letters; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.offer_letters IS 'Offer letter issued for a job application.';


--
-- Name: package_features; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.package_features (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    package_id uuid NOT NULL,
    feature_id uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL
);


--
-- Name: packages; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.packages (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    package_key text NOT NULL,
    display_name text NOT NULL,
    description text,
    is_active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL
);


--
-- Name: password_reset_tokens; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.password_reset_tokens (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    profile_id uuid NOT NULL,
    token_hash text NOT NULL,
    expires_at timestamp with time zone NOT NULL,
    used_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL
);


--
-- Name: payment_rate_limits; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.payment_rate_limits (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    action_type text NOT NULL,
    request_count integer DEFAULT 1 NOT NULL,
    window_start timestamp with time zone DEFAULT date_trunc('hour'::text, now()) NOT NULL,
    tenant_id uuid NOT NULL
);


--
-- Name: payment_settings; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.payment_settings (
    key text NOT NULL,
    value text NOT NULL,
    value_type text NOT NULL,
    description text,
    updated_by uuid,
    updated_at timestamp with time zone DEFAULT now(),
    tenant_id uuid NOT NULL
);


--
-- Name: permission_catalog; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.permission_catalog (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    name text NOT NULL,
    display_name text NOT NULL,
    description text,
    is_platform_level boolean DEFAULT false NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: TABLE permission_catalog; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.permission_catalog IS 'Canonical permission catalog. Platform-level: platform.<domain>.<action>. Tenant-level: <domain>.<action>. Tenant governance: tenant.<action>.';


--
-- Name: placement_drives; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.placement_drives (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tenant_id uuid NOT NULL,
    name text NOT NULL,
    description text,
    starts_at timestamp with time zone,
    ends_at timestamp with time zone,
    status text DEFAULT 'draft'::text NOT NULL,
    created_by uuid,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: TABLE placement_drives; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.placement_drives IS 'Placement drive/campaign root for a tenant.';


--
-- Name: placement_eligibility_overrides; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.placement_eligibility_overrides (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    placement_eligibility_rule_id uuid NOT NULL,
    student_placement_profile_id uuid NOT NULL,
    is_eligible boolean NOT NULL,
    reason text,
    created_by uuid,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL
);


--
-- Name: TABLE placement_eligibility_overrides; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.placement_eligibility_overrides IS 'Per-student override of an eligibility rule.';


--
-- Name: placement_eligibility_rules; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.placement_eligibility_rules (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tenant_id uuid NOT NULL,
    name text NOT NULL,
    description text,
    criteria jsonb DEFAULT '{}'::jsonb NOT NULL,
    is_active boolean DEFAULT true NOT NULL,
    created_by uuid,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: TABLE placement_eligibility_rules; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.placement_eligibility_rules IS 'Rules that determine whether a student is eligible for a drive or job.';


--
-- Name: platform_memberships; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.platform_memberships (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    platform_role public.platform_role_enum NOT NULL,
    is_active boolean DEFAULT true NOT NULL,
    granted_by uuid,
    granted_at timestamp with time zone DEFAULT now() NOT NULL,
    revoked_by uuid,
    revoked_at timestamp with time zone,
    reason text
);


--
-- Name: COLUMN platform_memberships.platform_role; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.platform_memberships.platform_role IS 'Canonical platform role. NOT a generic "role" column. Values from forge.platform_role_enum.';


--
-- Name: privacy_consents; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.privacy_consents (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    consent_type text NOT NULL,
    granted boolean DEFAULT false NOT NULL,
    consent_version text NOT NULL,
    source text,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL
);


--
-- Name: privacy_incidents; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.privacy_incidents (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    incident_type text NOT NULL,
    severity text NOT NULL,
    status text DEFAULT 'open'::text NOT NULL,
    summary text NOT NULL,
    details text,
    affected_users_count integer,
    reported_by uuid,
    resolved_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL
);


--
-- Name: profile_achievements; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.profile_achievements (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    profile_id uuid NOT NULL,
    title text NOT NULL,
    description text,
    issuer text,
    date_achieved date,
    url text,
    visibility text DEFAULT 'tenant'::text NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL,
    CONSTRAINT profile_achievements_visibility_check CHECK ((visibility = ANY (ARRAY['private'::text, 'tenant'::text, 'public'::text])))
);


--
-- Name: profile_approval_audit; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.profile_approval_audit (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    profile_id uuid NOT NULL,
    admin_id uuid NOT NULL,
    old_approval_status public.profile_approval_status,
    new_approval_status public.profile_approval_status,
    old_is_approved boolean,
    new_is_approved boolean,
    old_alumni_verification_status text,
    new_alumni_verification_status text,
    decision text NOT NULL,
    notes text,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL
);


--
-- Name: profile_approval_log; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.profile_approval_log (
    id bigint DEFAULT nextval('public.profile_approval_log_id_seq'::regclass) NOT NULL,
    profile_id uuid NOT NULL,
    changed_at timestamp with time zone DEFAULT now() NOT NULL,
    changed_by uuid,
    old_approval_status public.profile_approval_status,
    new_approval_status public.profile_approval_status,
    old_is_active boolean,
    new_is_active boolean,
    old_is_deleted boolean,
    new_is_deleted boolean,
    old_show_in_directory boolean,
    new_show_in_directory boolean,
    notes text,
    tenant_id uuid NOT NULL
);


--
-- Name: profile_approval_workflow; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.profile_approval_workflow (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tenant_id uuid NOT NULL,
    profile_id uuid NOT NULL,
    requested_by uuid NOT NULL,
    reviewed_by uuid,
    status text DEFAULT 'pending'::text NOT NULL,
    change_summary jsonb DEFAULT '{}'::jsonb NOT NULL,
    reviewed_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT profile_approval_workflow_status_check CHECK ((status = ANY (ARRAY['pending'::text, 'approved'::text, 'rejected'::text, 'cancelled'::text])))
);


--
-- Name: TABLE profile_approval_workflow; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.profile_approval_workflow IS 'Profile change approvals; tenant admins review, requesters can cancel pending requests.';


--
-- Name: profile_bookmarks; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.profile_bookmarks (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    profile_id uuid NOT NULL,
    bookmarked_profile_id uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT profile_bookmarks_no_self CHECK ((profile_id <> bookmarked_profile_id))
);


--
-- Name: profile_degrees; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.profile_degrees (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    profile_id uuid NOT NULL,
    degree_name text NOT NULL,
    field_of_study text,
    institution_name text,
    start_year integer,
    end_year integer,
    is_verified boolean DEFAULT false NOT NULL,
    visibility text DEFAULT 'tenant'::text NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL,
    CONSTRAINT profile_degrees_visibility_check CHECK ((visibility = ANY (ARRAY['private'::text, 'tenant'::text, 'public'::text])))
);


--
-- Name: profile_field_templates; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.profile_field_templates (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tenant_id uuid NOT NULL,
    field_key text NOT NULL,
    label text NOT NULL,
    field_type text DEFAULT 'text'::text NOT NULL,
    is_required boolean DEFAULT false NOT NULL,
    options jsonb DEFAULT '[]'::jsonb NOT NULL,
    sort_order integer DEFAULT 0 NOT NULL,
    is_active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT profile_field_templates_type_check CHECK ((field_type = ANY (ARRAY['text'::text, 'textarea'::text, 'number'::text, 'date'::text, 'select'::text, 'multiselect'::text, 'url'::text, 'email'::text])))
);


--
-- Name: TABLE profile_field_templates; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.profile_field_templates IS 'Tenant-scoped custom profile field definitions.';


--
-- Name: profile_views; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.profile_views (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    viewer_profile_id uuid NOT NULL,
    viewed_profile_id uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL,
    CONSTRAINT profile_views_no_self CHECK ((viewer_profile_id <> viewed_profile_id))
);


--
-- Name: programs; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.programs (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tenant_id uuid NOT NULL,
    name text NOT NULL,
    description text,
    program_type text DEFAULT 'mentorship'::text NOT NULL,
    status text DEFAULT 'active'::text NOT NULL,
    starts_at timestamp with time zone,
    ends_at timestamp with time zone,
    created_by uuid,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: TABLE programs; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.programs IS 'Generic program catalog root (mentorship, career, etc.) scoped to a tenant.';


--
-- Name: push_mock_outbox; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.push_mock_outbox (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid,
    token text,
    title text,
    body text,
    status text DEFAULT 'mock_sent'::text NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL
);


--
-- Name: push_tokens; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.push_tokens (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    tenant_id uuid NOT NULL,
    token text NOT NULL,
    device_type text,
    device_id text,
    is_active boolean DEFAULT true NOT NULL,
    last_used_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: TABLE push_tokens; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.push_tokens IS 'Per-user push notification tokens. Tier 3: derives from user_id/profile.';


--
-- Name: rate_limit_buckets; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.rate_limit_buckets (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id text NOT NULL,
    action text NOT NULL,
    tokens integer NOT NULL,
    last_refill timestamp with time zone DEFAULT now() NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL
);


--
-- Name: rate_limits; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.rate_limits (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tenant_id uuid NOT NULL,
    user_id uuid NOT NULL,
    action_code text NOT NULL,
    window_start timestamp with time zone NOT NULL,
    window_end timestamp with time zone NOT NULL,
    hit_count integer DEFAULT 1 NOT NULL,
    max_hits integer NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: TABLE rate_limits; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.rate_limits IS 'Per-user, per-action rate limit tracking. Enforced at the application or RPC layer.';


--
-- Name: registration_rate_limits; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.registration_rate_limits (
    ip_address inet NOT NULL,
    email_lower text NOT NULL,
    attempt_count integer DEFAULT 1,
    first_attempt_at timestamp with time zone DEFAULT now(),
    last_attempt_at timestamp with time zone DEFAULT now(),
    tenant_id uuid NOT NULL,
    id uuid DEFAULT gen_random_uuid() NOT NULL
);


--
-- Name: reported_messages; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.reported_messages (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    reporter_id uuid NOT NULL,
    message_id uuid NOT NULL,
    thread_id uuid NOT NULL,
    reason text NOT NULL,
    details text,
    status text DEFAULT 'open'::text NOT NULL,
    resolved_by uuid,
    resolution_notes text,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    resolved_at timestamp with time zone,
    tenant_id uuid NOT NULL
);


--
-- Name: resources; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.resources (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    title text NOT NULL,
    description text,
    url text,
    resource_type text NOT NULL,
    created_by uuid,
    is_approved boolean DEFAULT false NOT NULL,
    tenant_id uuid NOT NULL
);


--
-- Name: resume_profiles; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.resume_profiles (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    resume_id uuid NOT NULL,
    profile_summary text,
    skills jsonb DEFAULT '[]'::jsonb NOT NULL,
    experience jsonb DEFAULT '[]'::jsonb NOT NULL,
    education jsonb DEFAULT '[]'::jsonb NOT NULL,
    visibility text DEFAULT 'tenant'::text NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL,
    CONSTRAINT resume_profiles_visibility_check CHECK ((visibility = ANY (ARRAY['private'::text, 'tenant'::text, 'public'::text])))
);


--
-- Name: retention_policies; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.retention_policies (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    module text NOT NULL,
    retention_period text NOT NULL,
    deletion_action text NOT NULL,
    legal_basis text,
    is_active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL
);


--
-- Name: revoked_sessions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.revoked_sessions (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid,
    session_id text,
    revoked_at timestamp with time zone DEFAULT now(),
    created_at timestamp with time zone DEFAULT now()
);


--
-- Name: role_catalog; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.role_catalog (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    name text NOT NULL,
    display_name text NOT NULL,
    description text,
    layer text NOT NULL,
    is_platform_role boolean DEFAULT false NOT NULL,
    is_tenant_role boolean DEFAULT false NOT NULL,
    is_persona boolean DEFAULT false NOT NULL,
    priority integer DEFAULT 0 NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: TABLE role_catalog; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.role_catalog IS 'Canonical role catalog. 3 platform roles + 7 active tenant roles (institute_owner, institute_admin, program_admin, placement_officer, student, alumni, employer) + 6 retired legacy roles. super_admin is RETIRED — replaced by institute_admin per ADR Option 2 (institute_owner > institute_admin > program_admin).';


--
-- Name: role_permissions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.role_permissions (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    role_id uuid NOT NULL,
    permission_id uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL
);


--
-- Name: TABLE role_permissions; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.role_permissions IS 'Many-to-many mapping between roles and permissions. This is the authoritative source — no function may hardcode role-to-permission mappings.';


--
-- Name: security_events; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.security_events (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tenant_id uuid DEFAULT public.current_tenant_id() NOT NULL,
    event_type text NOT NULL,
    severity text DEFAULT 'low'::text NOT NULL,
    user_id uuid,
    details jsonb DEFAULT '{}'::jsonb,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: security_question_attempts; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.security_question_attempts (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    email text NOT NULL,
    ip_address text,
    attempt_type text NOT NULL,
    success boolean DEFAULT false NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL
);


--
-- Name: security_questions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.security_questions (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    profile_id uuid NOT NULL,
    question text NOT NULL,
    answer_hash text NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: sessions_history; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.sessions_history (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    mentorship_request_id uuid NOT NULL,
    mentor_id uuid NOT NULL,
    mentee_id uuid NOT NULL,
    scheduled_start_time timestamp with time zone NOT NULL,
    scheduled_end_time timestamp with time zone NOT NULL,
    actual_start_time timestamp with time zone,
    actual_end_time timestamp with time zone,
    duration_minutes integer NOT NULL,
    meeting_url text,
    session_notes text,
    topics_discussed text[],
    preparation_materials text,
    mentor_feedback text,
    mentor_rating integer,
    mentor_feedback_topics text[],
    mentee_feedback text,
    mentee_rating integer,
    mentee_feedback_topics text[],
    session_status text DEFAULT 'completed'::text NOT NULL,
    completion_reason text,
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone DEFAULT now(),
    completed_at timestamp with time zone DEFAULT now(),
    completed_by uuid,
    tenant_id uuid NOT NULL
);


--
-- Name: COLUMN sessions_history.mentorship_request_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.sessions_history.mentorship_request_id IS 'Reference to the original mentorship request';


--
-- Name: COLUMN sessions_history.mentor_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.sessions_history.mentor_id IS 'The mentor who conducted the session';


--
-- Name: COLUMN sessions_history.mentee_id; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.sessions_history.mentee_id IS 'The mentee who participated in the session';


--
-- Name: COLUMN sessions_history.scheduled_start_time; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.sessions_history.scheduled_start_time IS 'Originally scheduled start time';


--
-- Name: COLUMN sessions_history.scheduled_end_time; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.sessions_history.scheduled_end_time IS 'Originally scheduled end time';


--
-- Name: COLUMN sessions_history.actual_start_time; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.sessions_history.actual_start_time IS 'Actual time the session started (if different from scheduled)';


--
-- Name: COLUMN sessions_history.actual_end_time; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.sessions_history.actual_end_time IS 'Actual time the session ended (if different from scheduled)';


--
-- Name: COLUMN sessions_history.duration_minutes; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.sessions_history.duration_minutes IS 'Duration of the session in minutes';


--
-- Name: COLUMN sessions_history.meeting_url; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.sessions_history.meeting_url IS 'Meeting link used (Google Meet, Zoom, Teams, etc.)';


--
-- Name: COLUMN sessions_history.session_notes; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.sessions_history.session_notes IS 'Notes about the session (topics, preparation, etc.)';


--
-- Name: COLUMN sessions_history.topics_discussed; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.sessions_history.topics_discussed IS 'Array of topics discussed during the session';


--
-- Name: COLUMN sessions_history.preparation_materials; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.sessions_history.preparation_materials IS 'Links or references to preparation materials';


--
-- Name: COLUMN sessions_history.mentor_feedback; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.sessions_history.mentor_feedback IS 'Feedback provided by the mentor';


--
-- Name: COLUMN sessions_history.mentor_rating; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.sessions_history.mentor_rating IS 'Rating provided by the mentor (1-5)';


--
-- Name: COLUMN sessions_history.mentor_feedback_topics; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.sessions_history.mentor_feedback_topics IS 'Specific topics mentioned in mentor feedback';


--
-- Name: COLUMN sessions_history.mentee_feedback; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.sessions_history.mentee_feedback IS 'Feedback provided by the mentee';


--
-- Name: COLUMN sessions_history.mentee_rating; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.sessions_history.mentee_rating IS 'Rating provided by the mentee (1-5)';


--
-- Name: COLUMN sessions_history.mentee_feedback_topics; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.sessions_history.mentee_feedback_topics IS 'Specific topics mentioned in mentee feedback';


--
-- Name: COLUMN sessions_history.session_status; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.sessions_history.session_status IS 'Status of the session: completed, cancelled, or no_show';


--
-- Name: COLUMN sessions_history.completion_reason; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.sessions_history.completion_reason IS 'Reason for session status (e.g., cancelled by mentor, mentee no-show)';


--
-- Name: COLUMN sessions_history.completed_at; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.sessions_history.completed_at IS 'When the session was marked as completed';


--
-- Name: COLUMN sessions_history.completed_by; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.sessions_history.completed_by IS 'User who marked the session as completed';


--
-- Name: smtp_settings; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.smtp_settings (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tenant_id uuid DEFAULT '00000000-0000-0000-0000-000000000001'::uuid NOT NULL,
    provider_name text NOT NULL,
    is_active boolean DEFAULT true NOT NULL,
    smtp_host text,
    smtp_port integer,
    smtp_username text,
    smtp_password text,
    use_tls boolean DEFAULT true NOT NULL,
    from_email text NOT NULL,
    from_name text,
    reply_to_email text,
    api_key text,
    webhook_secret text,
    daily_limit integer DEFAULT 1000 NOT NULL,
    rate_limit_per_second integer DEFAULT 10 NOT NULL,
    metadata jsonb,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    created_by uuid
);


--
-- Name: social_links; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.social_links (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    profile_id uuid NOT NULL,
    platform text NOT NULL,
    url text NOT NULL,
    visibility text DEFAULT 'public'::text NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL,
    CONSTRAINT social_links_platform_check CHECK ((platform = ANY (ARRAY['linkedin'::text, 'twitter'::text, 'github'::text, 'website'::text, 'other'::text]))),
    CONSTRAINT social_links_visibility_check CHECK ((visibility = ANY (ARRAY['private'::text, 'tenant'::text, 'public'::text])))
);


--
-- Name: sso_provider_configs; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.sso_provider_configs (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    provider_name text NOT NULL,
    protocol text NOT NULL,
    domain_hint text,
    entity_id text,
    metadata_url text,
    enabled boolean DEFAULT false NOT NULL,
    config jsonb DEFAULT '{}'::jsonb NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL
);


--
-- Name: storage_backup_log; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.storage_backup_log (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tenant_id uuid DEFAULT public.current_tenant_id() NOT NULL,
    bucket_name text NOT NULL,
    file_name text NOT NULL,
    file_id text,
    file_size bigint DEFAULT 0,
    file_type text DEFAULT 'unknown'::text,
    last_modified timestamp with time zone,
    backup_timestamp timestamp with time zone DEFAULT now() NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: storage_backup_summaries; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.storage_backup_summaries (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tenant_id uuid DEFAULT public.current_tenant_id() NOT NULL,
    backup_timestamp timestamp with time zone DEFAULT now() NOT NULL,
    bucket_count integer DEFAULT 0,
    file_count integer DEFAULT 0,
    total_size_bytes bigint DEFAULT 0,
    status text DEFAULT 'completed'::text NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: student_placement_profiles; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.student_placement_profiles (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tenant_id uuid NOT NULL,
    user_id uuid NOT NULL,
    resume_url text,
    cgpa numeric,
    graduation_year integer,
    course text,
    branch text,
    is_active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: TABLE student_placement_profiles; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.student_placement_profiles IS 'Student-facing placement profile scoped to a tenant.';


--
-- Name: sub_processors; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.sub_processors (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    name text NOT NULL,
    purpose text NOT NULL,
    location text,
    privacy_url text,
    is_active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL
);


--
-- Name: TABLE sub_processors; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.sub_processors IS 'Global sub-processor catalog for compliance. Tier 4.';


--
-- Name: support_access_sessions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.support_access_sessions (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tenant_id uuid NOT NULL,
    requested_by uuid NOT NULL,
    approved_by uuid,
    status public.support_session_status_enum DEFAULT 'requested'::public.support_session_status_enum NOT NULL,
    access_reason text NOT NULL,
    sensitivity_level text DEFAULT 'metadata'::text NOT NULL,
    starts_at timestamp with time zone,
    expires_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT support_session_expiry_valid CHECK (((expires_at IS NULL) OR (starts_at IS NULL) OR (expires_at > starts_at)))
);


--
-- Name: support_article_feedback; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.support_article_feedback (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    article_id uuid,
    user_id uuid,
    rating text,
    comment text,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: support_articles; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.support_articles (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    slug text NOT NULL,
    title text NOT NULL,
    content text NOT NULL,
    module text,
    allowed_roles text[] DEFAULT '{}'::text[] NOT NULL,
    tags text[] DEFAULT '{}'::text[] NOT NULL,
    search_vector tsvector,
    sort_order integer DEFAULT 0 NOT NULL,
    is_published boolean DEFAULT false NOT NULL,
    created_by uuid,
    updated_by uuid,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL
);


--
-- Name: support_search_logs; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.support_search_logs (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid,
    role_at_search text,
    page text,
    module text,
    query_redacted text,
    query_hash text,
    results_count integer DEFAULT 0 NOT NULL,
    clicked_article_id uuid,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL
);


--
-- Name: support_ticket_messages; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.support_ticket_messages (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    support_ticket_id uuid NOT NULL,
    author_id uuid NOT NULL,
    is_internal boolean DEFAULT false NOT NULL,
    body text NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL
);


--
-- Name: TABLE support_ticket_messages; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.support_ticket_messages IS 'Messages on a support ticket. Tier 2: parent-join RLS to support_tickets. Internal notes visible only to admins/assignee.';


--
-- Name: support_ticket_status_history; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.support_ticket_status_history (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    ticket_id uuid NOT NULL,
    changed_by uuid NOT NULL,
    old_status text,
    new_status text NOT NULL,
    reason text,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL
);


--
-- Name: support_tickets; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.support_tickets (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tenant_id uuid NOT NULL,
    requester_id uuid NOT NULL,
    assignee_id uuid,
    status public.support_ticket_status_enum DEFAULT 'open'::public.support_ticket_status_enum NOT NULL,
    priority public.support_ticket_priority_enum DEFAULT 'medium'::public.support_ticket_priority_enum NOT NULL,
    subject text NOT NULL,
    description text,
    category text,
    source text DEFAULT 'app'::text,
    resolved_at timestamp with time zone,
    closed_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: TABLE support_tickets; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.support_tickets IS 'Tenant-scoped support tickets. Tier 1 root. Requester, tenant admin, assignee and platform admin may access.';


--
-- Name: system_alerts; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.system_alerts (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    alert_type text NOT NULL,
    title text NOT NULL,
    message text NOT NULL,
    is_resolved boolean DEFAULT false,
    resolved_by uuid,
    resolved_at timestamp with time zone,
    metadata jsonb DEFAULT '{}'::jsonb,
    created_at timestamp with time zone DEFAULT now(),
    tenant_id uuid NOT NULL
);


--
-- Name: system_analytics; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.system_analytics (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    metric_name text NOT NULL,
    metric_value numeric,
    metric_type text,
    tags jsonb,
    recorded_at timestamp with time zone DEFAULT now(),
    tenant_id uuid NOT NULL
);


--
-- Name: telegram_verification_tokens; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.telegram_verification_tokens (
    token uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now(),
    expires_at timestamp with time zone DEFAULT (now() + '00:10:00'::interval)
);


--
-- Name: template_approvals; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.template_approvals (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    template_pack_id uuid NOT NULL,
    requested_by uuid,
    approved_by uuid,
    status text DEFAULT 'pending'::text NOT NULL,
    notes text,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL
);


--
-- Name: TABLE template_approvals; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.template_approvals IS 'Approval workflow for template packs. Tier 4; platform admin writes.';


--
-- Name: template_pack_items; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.template_pack_items (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    template_pack_id uuid NOT NULL,
    module_template_id uuid NOT NULL,
    sort_order integer DEFAULT 0 NOT NULL,
    is_active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: TABLE template_pack_items; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.template_pack_items IS 'Items within a template pack. Tier 4 child of template_packs and module_templates.';


--
-- Name: template_packs; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.template_packs (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    code text NOT NULL,
    name text NOT NULL,
    description text,
    is_active boolean DEFAULT true NOT NULL,
    is_public boolean DEFAULT false NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: TABLE template_packs; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.template_packs IS 'Collections of module templates. Tier 4.';


--
-- Name: tenant_customizations; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.tenant_customizations (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tenant_id uuid NOT NULL,
    catalog_table text NOT NULL,
    catalog_record_id uuid NOT NULL,
    override_data jsonb DEFAULT '{}'::jsonb NOT NULL,
    is_active boolean DEFAULT true NOT NULL,
    created_by uuid,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: TABLE tenant_customizations; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.tenant_customizations IS 'Tenant-specific overrides for global catalog records. Stores only the delta/override; does NOT duplicate the global catalog row with tenant_id.';


--
-- Name: tenant_entitlements; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.tenant_entitlements (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tenant_id uuid NOT NULL,
    package_id uuid,
    source text DEFAULT 'manual'::text NOT NULL,
    is_active boolean DEFAULT true NOT NULL,
    starts_at timestamp with time zone,
    expires_at timestamp with time zone,
    configured_by uuid,
    configured_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: tenant_feature_flags; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.tenant_feature_flags (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tenant_id uuid NOT NULL,
    flag_key text NOT NULL,
    enabled boolean DEFAULT false NOT NULL,
    overrides_global boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: tenant_invitations; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.tenant_invitations (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tenant_id uuid NOT NULL,
    email text,
    status text,
    token text,
    invited_by uuid,
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone DEFAULT now()
);


--
-- Name: tenant_memberships; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.tenant_memberships (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tenant_id uuid NOT NULL,
    user_id uuid NOT NULL,
    tenant_role public.tenant_role_enum DEFAULT 'viewer'::public.tenant_role_enum NOT NULL,
    is_active boolean DEFAULT true NOT NULL,
    is_default boolean DEFAULT false NOT NULL,
    granted_by uuid,
    granted_at timestamp with time zone DEFAULT now() NOT NULL,
    revoked_by uuid,
    revoked_at timestamp with time zone
);


--
-- Name: COLUMN tenant_memberships.tenant_role; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.tenant_memberships.tenant_role IS 'Canonical tenant role. NOT a generic "role" column. Values from forge.tenant_role_enum.';


--
-- Name: tenant_module_entitlements; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.tenant_module_entitlements (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tenant_id uuid NOT NULL,
    module_key text NOT NULL,
    is_enabled boolean DEFAULT false NOT NULL,
    source text DEFAULT 'manual'::text NOT NULL,
    configured_by uuid,
    configured_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: tenants; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.tenants (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    slug text NOT NULL,
    legal_name text NOT NULL,
    display_name text NOT NULL,
    status public.tenant_status_enum DEFAULT 'discovery'::public.tenant_status_enum NOT NULL,
    primary_domain text,
    country_code text,
    timezone text DEFAULT 'Asia/Kolkata'::text NOT NULL,
    onboarding_owner_id uuid,
    created_by uuid,
    approved_by uuid,
    retirement_requested_by uuid,
    retirement_approved_by uuid,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    activated_at timestamp with time zone,
    retired_at timestamp with time zone,
    tenant_id uuid NOT NULL,
    CONSTRAINT tenants_retirement_requires_approval CHECK (((status <> 'retired'::public.tenant_status_enum) OR (retirement_approved_by IS NOT NULL))),
    CONSTRAINT tenants_slug_format CHECK ((slug ~ '^[a-z0-9][a-z0-9-]{1,62}[a-z0-9]$'::text))
);


--
-- Name: TABLE tenants; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.tenants IS 'One row per college/institute tenant. Retirement/delete must require platform_owner approval outside ordinary platform_admin powers.';


--
-- Name: user_2fa_settings; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.user_2fa_settings (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid,
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone DEFAULT now()
);


--
-- Name: user_activity_logs; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.user_activity_logs (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid,
    action text NOT NULL,
    resource_type text,
    resource_id uuid,
    metadata jsonb,
    ip_address inet,
    user_agent text,
    created_at timestamp with time zone DEFAULT now(),
    route text,
    meta jsonb,
    ua text,
    tenant_id uuid NOT NULL
);


--
-- Name: user_consents; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.user_consents (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tenant_id uuid NOT NULL,
    user_id uuid NOT NULL,
    consent_type text NOT NULL,
    consent_given boolean NOT NULL,
    consent_text_hash text,
    ip_hash text,
    user_agent_hash text,
    granted_at timestamp with time zone DEFAULT now() NOT NULL,
    revoked_at timestamp with time zone
);


--
-- Name: TABLE user_consents; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.user_consents IS 'User consent records for GDPR/DPDP compliance. Immutable except for revocation.';


--
-- Name: user_data_deletion_requests; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.user_data_deletion_requests (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    request_timestamp timestamp with time zone DEFAULT now(),
    confirmation_sent_at timestamp with time zone,
    grace_period_ends_at timestamp with time zone,
    status text DEFAULT 'pending'::text,
    reason text,
    completed_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now(),
    tenant_id uuid NOT NULL
);


--
-- Name: user_data_exports; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.user_data_exports (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    requested_at timestamp with time zone DEFAULT now(),
    status text DEFAULT 'pending'::text,
    file_path text,
    file_size_bytes integer,
    expires_at timestamp with time zone DEFAULT (now() + '7 days'::interval),
    completed_at timestamp with time zone,
    metadata jsonb DEFAULT '{}'::jsonb,
    export_status text DEFAULT 'pending'::text,
    storage_path text,
    download_link text,
    expiry_date timestamp with time zone,
    file_size bigint,
    processing_started_at timestamp with time zone,
    processing_completed_at timestamp with time zone
);


--
-- Name: COLUMN user_data_exports.file_path; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON COLUMN public.user_data_exports.file_path IS 'Storage path in user-exports bucket';


--
-- Name: user_feedback; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.user_feedback (
    id uuid DEFAULT extensions.uuid_generate_v4() NOT NULL,
    user_id uuid,
    page text NOT NULL,
    feedback_type text NOT NULL,
    description text NOT NULL,
    screenshot_url text,
    created_at timestamp with time zone DEFAULT now(),
    status text DEFAULT 'pending'::text NOT NULL,
    tenant_id uuid NOT NULL
);


--
-- Name: user_rate_limits; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.user_rate_limits (
    user_id uuid NOT NULL,
    action_type text NOT NULL,
    request_count integer DEFAULT 1,
    window_start timestamp with time zone DEFAULT now() NOT NULL,
    last_request timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL,
    id uuid DEFAULT gen_random_uuid() NOT NULL
);


--
-- Name: user_resumes; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.user_resumes (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    file_name text,
    file_url text,
    parsed_text text,
    is_default boolean DEFAULT false NOT NULL,
    visibility text DEFAULT 'tenant'::text NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL,
    CONSTRAINT user_resumes_visibility_check CHECK ((visibility = ANY (ARRAY['private'::text, 'tenant'::text, 'public'::text])))
);


--
-- Name: user_warnings; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.user_warnings (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid,
    warned_by uuid,
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone DEFAULT now()
);


--
-- Name: whatsapp_mock_outbox; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.whatsapp_mock_outbox (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid,
    phone text,
    template_key text,
    context jsonb DEFAULT '{}'::jsonb,
    status text DEFAULT 'mock_sent'::text NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    tenant_id uuid NOT NULL
);


--
-- Name: whatsapp_webhook_log; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.whatsapp_webhook_log (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tenant_id uuid DEFAULT public.current_tenant_id() NOT NULL,
    webhook_event_id text NOT NULL,
    raw_payload jsonb DEFAULT '{}'::jsonb NOT NULL,
    received_at timestamp with time zone DEFAULT now() NOT NULL,
    processed boolean DEFAULT false NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: SCHEMA public; Type: ACL; Schema: -; Owner: -
--

REVOKE USAGE ON SCHEMA public FROM PUBLIC;
GRANT USAGE ON SCHEMA public TO authenticated;
GRANT USAGE ON SCHEMA public TO service_role;
GRANT USAGE ON SCHEMA public TO anon;


--
-- Name: FUNCTION _event_tenant_id(p_event_id uuid); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public._event_tenant_id(p_event_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public._event_tenant_id(p_event_id uuid) TO authenticated;
GRANT ALL ON FUNCTION public._event_tenant_id(p_event_id uuid) TO service_role;


--
-- Name: FUNCTION _group_tenant_id(p_group_id uuid); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public._group_tenant_id(p_group_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public._group_tenant_id(p_group_id uuid) TO authenticated;
GRANT ALL ON FUNCTION public._group_tenant_id(p_group_id uuid) TO service_role;


--
-- Name: FUNCTION _is_admin(uid uuid); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public._is_admin(uid uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public._is_admin(uid uuid) TO authenticated;
GRANT ALL ON FUNCTION public._is_admin(uid uuid) TO service_role;


--
-- Name: FUNCTION _is_group_member(p_group_id uuid); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public._is_group_member(p_group_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public._is_group_member(p_group_id uuid) TO authenticated;
GRANT ALL ON FUNCTION public._is_group_member(p_group_id uuid) TO service_role;


--
-- Name: FUNCTION _is_networking_group_member(p_networking_group_id uuid); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public._is_networking_group_member(p_networking_group_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public._is_networking_group_member(p_networking_group_id uuid) TO authenticated;
GRANT ALL ON FUNCTION public._is_networking_group_member(p_networking_group_id uuid) TO service_role;


--
-- Name: FUNCTION _profile_tenant_id(p_profile_id uuid); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public._profile_tenant_id(p_profile_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public._profile_tenant_id(p_profile_id uuid) TO authenticated;
GRANT ALL ON FUNCTION public._profile_tenant_id(p_profile_id uuid) TO service_role;


--
-- Name: FUNCTION accept_group_invite(p_invite_id uuid, p_group_id uuid); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.accept_group_invite(p_invite_id uuid, p_group_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.accept_group_invite(p_invite_id uuid, p_group_id uuid) TO authenticated;
GRANT ALL ON FUNCTION public.accept_group_invite(p_invite_id uuid, p_group_id uuid) TO service_role;


--
-- Name: FUNCTION admin_delete_user_rpc(target uuid); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.admin_delete_user_rpc(target uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.admin_delete_user_rpc(target uuid) TO authenticated;
GRANT ALL ON FUNCTION public.admin_delete_user_rpc(target uuid) TO service_role;


--
-- Name: FUNCTION admin_review_group(p_group_id uuid, p_action text, p_notes text); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.admin_review_group(p_group_id uuid, p_action text, p_notes text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.admin_review_group(p_group_id uuid, p_action text, p_notes text) TO authenticated;
GRANT ALL ON FUNCTION public.admin_review_group(p_group_id uuid, p_action text, p_notes text) TO service_role;


--
-- Name: FUNCTION admin_set_job_approval(p_job_id uuid, p_approved boolean, p_rejected boolean, p_reason text); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.admin_set_job_approval(p_job_id uuid, p_approved boolean, p_rejected boolean, p_reason text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.admin_set_job_approval(p_job_id uuid, p_approved boolean, p_rejected boolean, p_reason text) TO authenticated;
GRANT ALL ON FUNCTION public.admin_set_job_approval(p_job_id uuid, p_approved boolean, p_rejected boolean, p_reason text) TO service_role;


--
-- Name: FUNCTION admin_warn_user(p_target_user_id uuid, p_reason text, p_report_id uuid, p_group_id uuid); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.admin_warn_user(p_target_user_id uuid, p_reason text, p_report_id uuid, p_group_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.admin_warn_user(p_target_user_id uuid, p_reason text, p_report_id uuid, p_group_id uuid) TO authenticated;
GRANT ALL ON FUNCTION public.admin_warn_user(p_target_user_id uuid, p_reason text, p_report_id uuid, p_group_id uuid) TO service_role;


--
-- Name: FUNCTION app_can_manage_job_applications(p_job_id uuid, p_user_id uuid); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.app_can_manage_job_applications(p_job_id uuid, p_user_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.app_can_manage_job_applications(p_job_id uuid, p_user_id uuid) TO authenticated;
GRANT ALL ON FUNCTION public.app_can_manage_job_applications(p_job_id uuid, p_user_id uuid) TO service_role;


--
-- Name: FUNCTION app_is_admin_of(p_user uuid); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.app_is_admin_of(p_user uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.app_is_admin_of(p_user uuid) TO authenticated;
GRANT ALL ON FUNCTION public.app_is_admin_of(p_user uuid) TO service_role;


--
-- Name: FUNCTION app_profile_is_rejected(); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.app_profile_is_rejected() FROM PUBLIC;
GRANT ALL ON FUNCTION public.app_profile_is_rejected() TO authenticated;
GRANT ALL ON FUNCTION public.app_profile_is_rejected() TO service_role;


--
-- Name: FUNCTION app_role_of(p_user_id uuid); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.app_role_of(p_user_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.app_role_of(p_user_id uuid) TO authenticated;
GRANT ALL ON FUNCTION public.app_role_of(p_user_id uuid) TO service_role;


--
-- Name: FUNCTION approve_group(p_group_id uuid); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.approve_group(p_group_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.approve_group(p_group_id uuid) TO authenticated;
GRANT ALL ON FUNCTION public.approve_group(p_group_id uuid) TO service_role;


--
-- Name: FUNCTION approve_group_member(p_group_id uuid, p_user_id uuid); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.approve_group_member(p_group_id uuid, p_user_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.approve_group_member(p_group_id uuid, p_user_id uuid) TO authenticated;
GRANT ALL ON FUNCTION public.approve_group_member(p_group_id uuid, p_user_id uuid) TO service_role;


--
-- Name: FUNCTION archive_group(p_group_id uuid, p_archived boolean); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.archive_group(p_group_id uuid, p_archived boolean) FROM PUBLIC;
GRANT ALL ON FUNCTION public.archive_group(p_group_id uuid, p_archived boolean) TO authenticated;
GRANT ALL ON FUNCTION public.archive_group(p_group_id uuid, p_archived boolean) TO service_role;


--
-- Name: FUNCTION assign_platform_role(p_target_user_id uuid, p_new_role public.platform_role_enum, p_assigned_tenant_id uuid, p_reason text); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.assign_platform_role(p_target_user_id uuid, p_new_role public.platform_role_enum, p_assigned_tenant_id uuid, p_reason text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.assign_platform_role(p_target_user_id uuid, p_new_role public.platform_role_enum, p_assigned_tenant_id uuid, p_reason text) TO authenticated;
GRANT ALL ON FUNCTION public.assign_platform_role(p_target_user_id uuid, p_new_role public.platform_role_enum, p_assigned_tenant_id uuid, p_reason text) TO service_role;


--
-- Name: FUNCTION assign_tenant_role(p_tenant_id uuid, p_target_user_id uuid, p_new_role public.tenant_role_enum, p_reason text); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.assign_tenant_role(p_tenant_id uuid, p_target_user_id uuid, p_new_role public.tenant_role_enum, p_reason text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.assign_tenant_role(p_tenant_id uuid, p_target_user_id uuid, p_new_role public.tenant_role_enum, p_reason text) TO authenticated;
GRANT ALL ON FUNCTION public.assign_tenant_role(p_tenant_id uuid, p_target_user_id uuid, p_new_role public.tenant_role_enum, p_reason text) TO service_role;


--
-- Name: FUNCTION auto_suppress_hard_bounce(); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.auto_suppress_hard_bounce() FROM PUBLIC;
GRANT ALL ON FUNCTION public.auto_suppress_hard_bounce() TO authenticated;
GRANT ALL ON FUNCTION public.auto_suppress_hard_bounce() TO service_role;


--
-- Name: FUNCTION can_access_feature(p_tenant_id uuid, p_feature_key text, p_action text); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.can_access_feature(p_tenant_id uuid, p_feature_key text, p_action text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.can_access_feature(p_tenant_id uuid, p_feature_key text, p_action text) TO authenticated;
GRANT ALL ON FUNCTION public.can_access_feature(p_tenant_id uuid, p_feature_key text, p_action text) TO service_role;


--
-- Name: FUNCTION can_assign_tenant_role(p_tenant_id uuid, p_target_role text); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.can_assign_tenant_role(p_tenant_id uuid, p_target_role text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.can_assign_tenant_role(p_tenant_id uuid, p_target_role text) TO authenticated;
GRANT ALL ON FUNCTION public.can_assign_tenant_role(p_tenant_id uuid, p_target_role text) TO service_role;


--
-- Name: FUNCTION can_manage_group(p_group_id uuid, p_user_id uuid); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.can_manage_group(p_group_id uuid, p_user_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.can_manage_group(p_group_id uuid, p_user_id uuid) TO authenticated;
GRANT ALL ON FUNCTION public.can_manage_group(p_group_id uuid, p_user_id uuid) TO service_role;


--
-- Name: FUNCTION can_manage_platform_role(p_target_role text); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.can_manage_platform_role(p_target_role text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.can_manage_platform_role(p_target_role text) TO authenticated;
GRANT ALL ON FUNCTION public.can_manage_platform_role(p_target_role text) TO service_role;


--
-- Name: FUNCTION cancel_group_invite(p_invite_id uuid); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.cancel_group_invite(p_invite_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.cancel_group_invite(p_invite_id uuid) TO authenticated;
GRANT ALL ON FUNCTION public.cancel_group_invite(p_invite_id uuid) TO service_role;


--
-- Name: FUNCTION cancel_group_join_request(p_group_id uuid); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.cancel_group_join_request(p_group_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.cancel_group_join_request(p_group_id uuid) TO authenticated;
GRANT ALL ON FUNCTION public.cancel_group_join_request(p_group_id uuid) TO service_role;


--
-- Name: FUNCTION check_news_comment_rate_limit(p_user_id uuid); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.check_news_comment_rate_limit(p_user_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.check_news_comment_rate_limit(p_user_id uuid) TO authenticated;
GRANT ALL ON FUNCTION public.check_news_comment_rate_limit(p_user_id uuid) TO service_role;


--
-- Name: FUNCTION check_notification_rate_limit(p_recipient_id uuid, p_notification_type text, p_channel text, p_max_per_hour integer); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.check_notification_rate_limit(p_recipient_id uuid, p_notification_type text, p_channel text, p_max_per_hour integer) FROM PUBLIC;
GRANT ALL ON FUNCTION public.check_notification_rate_limit(p_recipient_id uuid, p_notification_type text, p_channel text, p_max_per_hour integer) TO authenticated;
GRANT ALL ON FUNCTION public.check_notification_rate_limit(p_recipient_id uuid, p_notification_type text, p_channel text, p_max_per_hour integer) TO service_role;


--
-- Name: FUNCTION check_notification_rate_limit_v2(p_recipient_id uuid, p_notification_type text, p_channel text, p_severity text, p_max_per_hour integer, p_max_per_day integer); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.check_notification_rate_limit_v2(p_recipient_id uuid, p_notification_type text, p_channel text, p_severity text, p_max_per_hour integer, p_max_per_day integer) FROM PUBLIC;
GRANT ALL ON FUNCTION public.check_notification_rate_limit_v2(p_recipient_id uuid, p_notification_type text, p_channel text, p_severity text, p_max_per_hour integer, p_max_per_day integer) TO authenticated;
GRANT ALL ON FUNCTION public.check_notification_rate_limit_v2(p_recipient_id uuid, p_notification_type text, p_channel text, p_severity text, p_max_per_hour integer, p_max_per_day integer) TO service_role;


--
-- Name: FUNCTION check_rate_limit(p_user_id uuid, p_action text, p_max_tokens integer, p_refill_interval_seconds integer); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.check_rate_limit(p_user_id uuid, p_action text, p_max_tokens integer, p_refill_interval_seconds integer) FROM PUBLIC;
GRANT ALL ON FUNCTION public.check_rate_limit(p_user_id uuid, p_action text, p_max_tokens integer, p_refill_interval_seconds integer) TO authenticated;
GRANT ALL ON FUNCTION public.check_rate_limit(p_user_id uuid, p_action text, p_max_tokens integer, p_refill_interval_seconds integer) TO service_role;


--
-- Name: FUNCTION check_rate_limit_db(p_action text, p_user_id text, p_max_tokens integer, p_refill_seconds integer); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.check_rate_limit_db(p_action text, p_user_id text, p_max_tokens integer, p_refill_seconds integer) FROM PUBLIC;
GRANT ALL ON FUNCTION public.check_rate_limit_db(p_action text, p_user_id text, p_max_tokens integer, p_refill_seconds integer) TO service_role;
GRANT ALL ON FUNCTION public.check_rate_limit_db(p_action text, p_user_id text, p_max_tokens integer, p_refill_seconds integer) TO authenticated;


--
-- Name: FUNCTION check_rate_limit_db(p_action text, p_user_id uuid, p_max_tokens integer, p_refill_seconds integer); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.check_rate_limit_db(p_action text, p_user_id uuid, p_max_tokens integer, p_refill_seconds integer) FROM PUBLIC;
GRANT ALL ON FUNCTION public.check_rate_limit_db(p_action text, p_user_id uuid, p_max_tokens integer, p_refill_seconds integer) TO service_role;
GRANT ALL ON FUNCTION public.check_rate_limit_db(p_action text, p_user_id uuid, p_max_tokens integer, p_refill_seconds integer) TO authenticated;


--
-- Name: TABLE campaign_contributions; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.campaign_contributions TO authenticated;
GRANT ALL ON TABLE public.campaign_contributions TO service_role;


--
-- Name: FUNCTION confirm_campaign_contribution(p_contribution_id uuid); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.confirm_campaign_contribution(p_contribution_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.confirm_campaign_contribution(p_contribution_id uuid) TO authenticated;
GRANT ALL ON FUNCTION public.confirm_campaign_contribution(p_contribution_id uuid) TO service_role;


--
-- Name: FUNCTION create_group_and_add_admin(group_name text, group_description text, group_is_private boolean, group_tags text[]); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.create_group_and_add_admin(group_name text, group_description text, group_is_private boolean, group_tags text[]) FROM PUBLIC;
GRANT ALL ON FUNCTION public.create_group_and_add_admin(group_name text, group_description text, group_is_private boolean, group_tags text[]) TO authenticated;
GRANT ALL ON FUNCTION public.create_group_and_add_admin(group_name text, group_description text, group_is_private boolean, group_tags text[]) TO service_role;


--
-- Name: FUNCTION create_group_notification(p_recipient_id uuid, p_type text, p_title text, p_message text, p_group_id uuid, p_link text, p_metadata jsonb); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.create_group_notification(p_recipient_id uuid, p_type text, p_title text, p_message text, p_group_id uuid, p_link text, p_metadata jsonb) FROM PUBLIC;
GRANT ALL ON FUNCTION public.create_group_notification(p_recipient_id uuid, p_type text, p_title text, p_message text, p_group_id uuid, p_link text, p_metadata jsonb) TO authenticated;
GRANT ALL ON FUNCTION public.create_group_notification(p_recipient_id uuid, p_type text, p_title text, p_message text, p_group_id uuid, p_link text, p_metadata jsonb) TO service_role;


--
-- Name: FUNCTION create_group_notification_once(p_type text, p_target_profile_id uuid, p_group_id uuid, p_subject_user_id uuid, p_message text, p_title text, p_link text, p_dedupe_seconds integer); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.create_group_notification_once(p_type text, p_target_profile_id uuid, p_group_id uuid, p_subject_user_id uuid, p_message text, p_title text, p_link text, p_dedupe_seconds integer) FROM PUBLIC;
GRANT ALL ON FUNCTION public.create_group_notification_once(p_type text, p_target_profile_id uuid, p_group_id uuid, p_subject_user_id uuid, p_message text, p_title text, p_link text, p_dedupe_seconds integer) TO authenticated;
GRANT ALL ON FUNCTION public.create_group_notification_once(p_type text, p_target_profile_id uuid, p_group_id uuid, p_subject_user_id uuid, p_message text, p_title text, p_link text, p_dedupe_seconds integer) TO service_role;


--
-- Name: FUNCTION current_tenant_id(); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.current_tenant_id() FROM PUBLIC;
GRANT ALL ON FUNCTION public.current_tenant_id() TO authenticated;
GRANT ALL ON FUNCTION public.current_tenant_id() TO service_role;


--
-- Name: FUNCTION delete_group_secure(p_group_id uuid); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.delete_group_secure(p_group_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.delete_group_secure(p_group_id uuid) TO authenticated;
GRANT ALL ON FUNCTION public.delete_group_secure(p_group_id uuid) TO service_role;


--
-- Name: FUNCTION detect_security_anomalies(); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.detect_security_anomalies() FROM PUBLIC;
GRANT ALL ON FUNCTION public.detect_security_anomalies() TO authenticated;
GRANT ALL ON FUNCTION public.detect_security_anomalies() TO service_role;


--
-- Name: FUNCTION fc_has_active_support_access(p_tenant_id uuid, p_required_sensitivity text, p_user_id uuid); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.fc_has_active_support_access(p_tenant_id uuid, p_required_sensitivity text, p_user_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.fc_has_active_support_access(p_tenant_id uuid, p_required_sensitivity text, p_user_id uuid) TO authenticated;
GRANT ALL ON FUNCTION public.fc_has_active_support_access(p_tenant_id uuid, p_required_sensitivity text, p_user_id uuid) TO service_role;


--
-- Name: FUNCTION fc_is_conversation_admin(p_conversation_id uuid); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.fc_is_conversation_admin(p_conversation_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.fc_is_conversation_admin(p_conversation_id uuid) TO authenticated;
GRANT ALL ON FUNCTION public.fc_is_conversation_admin(p_conversation_id uuid) TO service_role;


--
-- Name: FUNCTION fc_is_conversation_participant(p_conversation_id uuid); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.fc_is_conversation_participant(p_conversation_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.fc_is_conversation_participant(p_conversation_id uuid) TO authenticated;
GRANT ALL ON FUNCTION public.fc_is_conversation_participant(p_conversation_id uuid) TO service_role;


--
-- Name: FUNCTION fc_is_dm_participant(p_dm_thread_id uuid); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.fc_is_dm_participant(p_dm_thread_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.fc_is_dm_participant(p_dm_thread_id uuid) TO authenticated;
GRANT ALL ON FUNCTION public.fc_is_dm_participant(p_dm_thread_id uuid) TO service_role;


--
-- Name: FUNCTION fc_is_employer(); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.fc_is_employer() FROM PUBLIC;
GRANT ALL ON FUNCTION public.fc_is_employer() TO authenticated;
GRANT ALL ON FUNCTION public.fc_is_employer() TO service_role;


--
-- Name: FUNCTION fc_is_employer_approved(p_user_id uuid); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.fc_is_employer_approved(p_user_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.fc_is_employer_approved(p_user_id uuid) TO authenticated;
GRANT ALL ON FUNCTION public.fc_is_employer_approved(p_user_id uuid) TO service_role;


--
-- Name: FUNCTION fc_is_fully_approved(p_user_id uuid); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.fc_is_fully_approved(p_user_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.fc_is_fully_approved(p_user_id uuid) TO authenticated;
GRANT ALL ON FUNCTION public.fc_is_fully_approved(p_user_id uuid) TO service_role;


--
-- Name: FUNCTION fc_is_mentee_profile_owner(p_profile_id uuid); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.fc_is_mentee_profile_owner(p_profile_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.fc_is_mentee_profile_owner(p_profile_id uuid) TO authenticated;
GRANT ALL ON FUNCTION public.fc_is_mentee_profile_owner(p_profile_id uuid) TO service_role;


--
-- Name: FUNCTION fc_is_mentor_profile_owner(p_profile_id uuid); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.fc_is_mentor_profile_owner(p_profile_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.fc_is_mentor_profile_owner(p_profile_id uuid) TO authenticated;
GRANT ALL ON FUNCTION public.fc_is_mentor_profile_owner(p_profile_id uuid) TO service_role;


--
-- Name: FUNCTION fc_is_mentorship_participant(p_mentorship_id uuid); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.fc_is_mentorship_participant(p_mentorship_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.fc_is_mentorship_participant(p_mentorship_id uuid) TO authenticated;
GRANT ALL ON FUNCTION public.fc_is_mentorship_participant(p_mentorship_id uuid) TO service_role;


--
-- Name: FUNCTION fc_is_placement_staff(p_tenant_id uuid); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.fc_is_placement_staff(p_tenant_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.fc_is_placement_staff(p_tenant_id uuid) TO authenticated;
GRANT ALL ON FUNCTION public.fc_is_placement_staff(p_tenant_id uuid) TO service_role;


--
-- Name: FUNCTION fc_is_relationship_participant(p_relationship_id uuid); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.fc_is_relationship_participant(p_relationship_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.fc_is_relationship_participant(p_relationship_id uuid) TO authenticated;
GRANT ALL ON FUNCTION public.fc_is_relationship_participant(p_relationship_id uuid) TO service_role;


--
-- Name: FUNCTION fc_is_tenant_member(p_tenant_id uuid, p_user_id uuid); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.fc_is_tenant_member(p_tenant_id uuid, p_user_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.fc_is_tenant_member(p_tenant_id uuid, p_user_id uuid) TO authenticated;
GRANT ALL ON FUNCTION public.fc_is_tenant_member(p_tenant_id uuid, p_user_id uuid) TO service_role;


--
-- Name: FUNCTION fc_mentorship_request_user(p_request_id uuid); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.fc_mentorship_request_user(p_request_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.fc_mentorship_request_user(p_request_id uuid) TO authenticated;
GRANT ALL ON FUNCTION public.fc_mentorship_request_user(p_request_id uuid) TO service_role;


--
-- Name: FUNCTION fc_support_can_read_messages(p_tenant_id uuid); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.fc_support_can_read_messages(p_tenant_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.fc_support_can_read_messages(p_tenant_id uuid) TO authenticated;
GRANT ALL ON FUNCTION public.fc_support_can_read_messages(p_tenant_id uuid) TO service_role;


--
-- Name: FUNCTION fc_support_sensitivity_permits(p_required text, p_granted text); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.fc_support_sensitivity_permits(p_required text, p_granted text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.fc_support_sensitivity_permits(p_required text, p_granted text) TO authenticated;
GRANT ALL ON FUNCTION public.fc_support_sensitivity_permits(p_required text, p_granted text) TO service_role;


--
-- Name: FUNCTION fc_tenant_module_enabled(p_tenant_id uuid, p_module_key text); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.fc_tenant_module_enabled(p_tenant_id uuid, p_module_key text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.fc_tenant_module_enabled(p_tenant_id uuid, p_module_key text) TO authenticated;
GRANT ALL ON FUNCTION public.fc_tenant_module_enabled(p_tenant_id uuid, p_module_key text) TO service_role;


--
-- Name: FUNCTION fc_tenant_visible(p_tenant_id uuid); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.fc_tenant_visible(p_tenant_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.fc_tenant_visible(p_tenant_id uuid) TO authenticated;
GRANT ALL ON FUNCTION public.fc_tenant_visible(p_tenant_id uuid) TO service_role;


--
-- Name: FUNCTION get_active_smtp_settings(p_tenant_id uuid); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.get_active_smtp_settings(p_tenant_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.get_active_smtp_settings(p_tenant_id uuid) TO authenticated;
GRANT ALL ON FUNCTION public.get_active_smtp_settings(p_tenant_id uuid) TO service_role;


--
-- Name: FUNCTION get_actor_role(p_user_id uuid); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.get_actor_role(p_user_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.get_actor_role(p_user_id uuid) TO authenticated;
GRANT ALL ON FUNCTION public.get_actor_role(p_user_id uuid) TO service_role;


--
-- Name: FUNCTION get_admin_unread_count(); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.get_admin_unread_count() FROM PUBLIC;
GRANT ALL ON FUNCTION public.get_admin_unread_count() TO authenticated;
GRANT ALL ON FUNCTION public.get_admin_unread_count() TO service_role;


--
-- Name: FUNCTION get_app_context(); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.get_app_context() FROM PUBLIC;
GRANT ALL ON FUNCTION public.get_app_context() TO authenticated;
GRANT ALL ON FUNCTION public.get_app_context() TO service_role;


--
-- Name: FUNCTION get_current_user_flags(); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.get_current_user_flags() FROM PUBLIC;
GRANT ALL ON FUNCTION public.get_current_user_flags() TO authenticated;
GRANT ALL ON FUNCTION public.get_current_user_flags() TO service_role;


--
-- Name: FUNCTION get_expired_jobs_admin(p_limit integer, p_offset integer, p_search text); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.get_expired_jobs_admin(p_limit integer, p_offset integer, p_search text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.get_expired_jobs_admin(p_limit integer, p_offset integer, p_search text) TO authenticated;
GRANT ALL ON FUNCTION public.get_expired_jobs_admin(p_limit integer, p_offset integer, p_search text) TO service_role;


--
-- Name: FUNCTION get_job_details(p_id uuid); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.get_job_details(p_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.get_job_details(p_id uuid) TO authenticated;
GRANT ALL ON FUNCTION public.get_job_details(p_id uuid) TO service_role;


--
-- Name: FUNCTION get_jobs_public_v5(p_search_query text, p_sort_by text, p_sort_order text, p_limit integer, p_offset integer, p_department text, p_job_type text, p_experience_level text, p_location text, p_industry text, p_salary_min integer, p_salary_max integer, p_posted_since_days integer); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.get_jobs_public_v5(p_search_query text, p_sort_by text, p_sort_order text, p_limit integer, p_offset integer, p_department text, p_job_type text, p_experience_level text, p_location text, p_industry text, p_salary_min integer, p_salary_max integer, p_posted_since_days integer) FROM PUBLIC;
GRANT ALL ON FUNCTION public.get_jobs_public_v5(p_search_query text, p_sort_by text, p_sort_order text, p_limit integer, p_offset integer, p_department text, p_job_type text, p_experience_level text, p_location text, p_industry text, p_salary_min integer, p_salary_max integer, p_posted_since_days integer) TO authenticated;
GRANT ALL ON FUNCTION public.get_jobs_public_v5(p_search_query text, p_sort_by text, p_sort_order text, p_limit integer, p_offset integer, p_department text, p_job_type text, p_experience_level text, p_location text, p_industry text, p_salary_min integer, p_salary_max integer, p_posted_since_days integer) TO service_role;


--
-- Name: FUNCTION get_my_expired_jobs(p_limit integer, p_offset integer, p_search text); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.get_my_expired_jobs(p_limit integer, p_offset integer, p_search text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.get_my_expired_jobs(p_limit integer, p_offset integer, p_search text) TO authenticated;
GRANT ALL ON FUNCTION public.get_my_expired_jobs(p_limit integer, p_offset integer, p_search text) TO service_role;


--
-- Name: FUNCTION get_my_permissions(); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.get_my_permissions() FROM PUBLIC;
GRANT ALL ON FUNCTION public.get_my_permissions() TO authenticated;
GRANT ALL ON FUNCTION public.get_my_permissions() TO service_role;


--
-- Name: FUNCTION get_my_permissions(p_tenant_id uuid); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.get_my_permissions(p_tenant_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.get_my_permissions(p_tenant_id uuid) TO authenticated;
GRANT ALL ON FUNCTION public.get_my_permissions(p_tenant_id uuid) TO service_role;


--
-- Name: TABLE profiles; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.profiles TO authenticated;
GRANT ALL ON TABLE public.profiles TO service_role;


--
-- Name: FUNCTION get_my_profile_full(); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.get_my_profile_full() FROM PUBLIC;
GRANT ALL ON FUNCTION public.get_my_profile_full() TO authenticated;
GRANT ALL ON FUNCTION public.get_my_profile_full() TO service_role;


--
-- Name: FUNCTION get_news_admin_stats(p_tenant_id uuid); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.get_news_admin_stats(p_tenant_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.get_news_admin_stats(p_tenant_id uuid) TO authenticated;
GRANT ALL ON FUNCTION public.get_news_admin_stats(p_tenant_id uuid) TO service_role;


--
-- Name: FUNCTION get_news_category_stats(p_tenant_id uuid); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.get_news_category_stats(p_tenant_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.get_news_category_stats(p_tenant_id uuid) TO authenticated;
GRANT ALL ON FUNCTION public.get_news_category_stats(p_tenant_id uuid) TO service_role;


--
-- Name: FUNCTION get_news_views_over_time(p_tenant_id uuid, p_days integer); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.get_news_views_over_time(p_tenant_id uuid, p_days integer) FROM PUBLIC;
GRANT ALL ON FUNCTION public.get_news_views_over_time(p_tenant_id uuid, p_days integer) TO authenticated;
GRANT ALL ON FUNCTION public.get_news_views_over_time(p_tenant_id uuid, p_days integer) TO service_role;


--
-- Name: TABLE notifications; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.notifications TO authenticated;
GRANT ALL ON TABLE public.notifications TO service_role;


--
-- Name: TABLE bell_notifications; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.bell_notifications TO authenticated;
GRANT ALL ON TABLE public.bell_notifications TO service_role;


--
-- Name: FUNCTION get_notifications_paginated(p_limit integer, p_offset integer, p_is_read boolean); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.get_notifications_paginated(p_limit integer, p_offset integer, p_is_read boolean) FROM PUBLIC;
GRANT ALL ON FUNCTION public.get_notifications_paginated(p_limit integer, p_offset integer, p_is_read boolean) TO authenticated;
GRANT ALL ON FUNCTION public.get_notifications_paginated(p_limit integer, p_offset integer, p_is_read boolean) TO service_role;


--
-- Name: FUNCTION get_referrals_for_job(p_job_id uuid); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.get_referrals_for_job(p_job_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.get_referrals_for_job(p_job_id uuid) TO authenticated;
GRANT ALL ON FUNCTION public.get_referrals_for_job(p_job_id uuid) TO service_role;


--
-- Name: FUNCTION get_role_priority(p_role_name text); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.get_role_priority(p_role_name text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.get_role_priority(p_role_name text) TO authenticated;
GRANT ALL ON FUNCTION public.get_role_priority(p_role_name text) TO service_role;


--
-- Name: FUNCTION get_table_columns(table_name text); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.get_table_columns(table_name text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.get_table_columns(table_name text) TO authenticated;
GRANT ALL ON FUNCTION public.get_table_columns(table_name text) TO service_role;


--
-- Name: FUNCTION get_unread_notification_count(); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.get_unread_notification_count() FROM PUBLIC;
GRANT ALL ON FUNCTION public.get_unread_notification_count() TO authenticated;
GRANT ALL ON FUNCTION public.get_unread_notification_count() TO service_role;


--
-- Name: FUNCTION get_user_role(p_user_id uuid); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.get_user_role(p_user_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.get_user_role(p_user_id uuid) TO authenticated;
GRANT ALL ON FUNCTION public.get_user_role(p_user_id uuid) TO service_role;


--
-- Name: FUNCTION has_any_tenant_permission_for_user(p_user_id uuid, p_permission_name text); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.has_any_tenant_permission_for_user(p_user_id uuid, p_permission_name text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.has_any_tenant_permission_for_user(p_user_id uuid, p_permission_name text) TO authenticated;
GRANT ALL ON FUNCTION public.has_any_tenant_permission_for_user(p_user_id uuid, p_permission_name text) TO service_role;


--
-- Name: FUNCTION has_platform_permission(p_permission_name text); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.has_platform_permission(p_permission_name text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.has_platform_permission(p_permission_name text) TO authenticated;
GRANT ALL ON FUNCTION public.has_platform_permission(p_permission_name text) TO service_role;


--
-- Name: FUNCTION has_platform_permission_for_user(p_user_id uuid, p_permission_name text); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.has_platform_permission_for_user(p_user_id uuid, p_permission_name text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.has_platform_permission_for_user(p_user_id uuid, p_permission_name text) TO authenticated;
GRANT ALL ON FUNCTION public.has_platform_permission_for_user(p_user_id uuid, p_permission_name text) TO service_role;


--
-- Name: FUNCTION has_tenant_permission(p_tenant_id uuid, p_permission_name text); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.has_tenant_permission(p_tenant_id uuid, p_permission_name text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.has_tenant_permission(p_tenant_id uuid, p_permission_name text) TO authenticated;
GRANT ALL ON FUNCTION public.has_tenant_permission(p_tenant_id uuid, p_permission_name text) TO service_role;


--
-- Name: FUNCTION has_tenant_permission_for_user(p_user_id uuid, p_tenant_id uuid, p_permission_name text); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.has_tenant_permission_for_user(p_user_id uuid, p_tenant_id uuid, p_permission_name text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.has_tenant_permission_for_user(p_user_id uuid, p_tenant_id uuid, p_permission_name text) TO authenticated;
GRANT ALL ON FUNCTION public.has_tenant_permission_for_user(p_user_id uuid, p_tenant_id uuid, p_permission_name text) TO service_role;


--
-- Name: FUNCTION increment_group_rate_limit(p_action_type text, p_max_per_window integer, p_window_interval interval); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.increment_group_rate_limit(p_action_type text, p_max_per_window integer, p_window_interval interval) FROM PUBLIC;
GRANT ALL ON FUNCTION public.increment_group_rate_limit(p_action_type text, p_max_per_window integer, p_window_interval interval) TO authenticated;
GRANT ALL ON FUNCTION public.increment_group_rate_limit(p_action_type text, p_max_per_window integer, p_window_interval interval) TO service_role;


--
-- Name: FUNCTION increment_resource_download_count(p_resource_id uuid); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.increment_resource_download_count(p_resource_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.increment_resource_download_count(p_resource_id uuid) TO authenticated;
GRANT ALL ON FUNCTION public.increment_resource_download_count(p_resource_id uuid) TO service_role;


--
-- Name: FUNCTION invite_member_by_email(p_group_id uuid, p_email text); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.invite_member_by_email(p_group_id uuid, p_email text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.invite_member_by_email(p_group_id uuid, p_email text) TO authenticated;
GRANT ALL ON FUNCTION public.invite_member_by_email(p_group_id uuid, p_email text) TO service_role;


--
-- Name: FUNCTION is_admin_like(p_user_id uuid); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.is_admin_like(p_user_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.is_admin_like(p_user_id uuid) TO authenticated;
GRANT ALL ON FUNCTION public.is_admin_like(p_user_id uuid) TO service_role;


--
-- Name: FUNCTION is_employer(p_user_id uuid); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.is_employer(p_user_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.is_employer(p_user_id uuid) TO authenticated;
GRANT ALL ON FUNCTION public.is_employer(p_user_id uuid) TO service_role;


--
-- Name: FUNCTION is_employer_user(p_user_id uuid); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.is_employer_user(p_user_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.is_employer_user(p_user_id uuid) TO authenticated;
GRANT ALL ON FUNCTION public.is_employer_user(p_user_id uuid) TO service_role;


--
-- Name: FUNCTION is_group_admin(p_group_id uuid, p_user_id uuid); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.is_group_admin(p_group_id uuid, p_user_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.is_group_admin(p_group_id uuid, p_user_id uuid) TO authenticated;
GRANT ALL ON FUNCTION public.is_group_admin(p_group_id uuid, p_user_id uuid) TO service_role;


--
-- Name: FUNCTION is_group_moderator(p_group_id uuid, p_user_id uuid); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.is_group_moderator(p_group_id uuid, p_user_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.is_group_moderator(p_group_id uuid, p_user_id uuid) TO authenticated;
GRANT ALL ON FUNCTION public.is_group_moderator(p_group_id uuid, p_user_id uuid) TO service_role;


--
-- Name: FUNCTION is_platform_admin(p_user_id uuid); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.is_platform_admin(p_user_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.is_platform_admin(p_user_id uuid) TO authenticated;
GRANT ALL ON FUNCTION public.is_platform_admin(p_user_id uuid) TO service_role;


--
-- Name: FUNCTION is_service_role(); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.is_service_role() FROM PUBLIC;
GRANT ALL ON FUNCTION public.is_service_role() TO authenticated;
GRANT ALL ON FUNCTION public.is_service_role() TO service_role;


--
-- Name: FUNCTION is_super_admin(p_user_id uuid); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.is_super_admin(p_user_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.is_super_admin(p_user_id uuid) TO authenticated;
GRANT ALL ON FUNCTION public.is_super_admin(p_user_id uuid) TO service_role;


--
-- Name: FUNCTION is_tenant_admin(); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.is_tenant_admin() FROM PUBLIC;
GRANT ALL ON FUNCTION public.is_tenant_admin() TO authenticated;
GRANT ALL ON FUNCTION public.is_tenant_admin() TO service_role;


--
-- Name: TABLE job_applications; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.job_applications TO authenticated;
GRANT ALL ON TABLE public.job_applications TO service_role;


--
-- Name: FUNCTION job_apply(p_job_id uuid, p_resume_path text, p_cover_letter text); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.job_apply(p_job_id uuid, p_resume_path text, p_cover_letter text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.job_apply(p_job_id uuid, p_resume_path text, p_cover_letter text) TO authenticated;
GRANT ALL ON FUNCTION public.job_apply(p_job_id uuid, p_resume_path text, p_cover_letter text) TO service_role;


--
-- Name: FUNCTION join_group(p_group_id uuid); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.join_group(p_group_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.join_group(p_group_id uuid) TO authenticated;
GRANT ALL ON FUNCTION public.join_group(p_group_id uuid) TO service_role;


--
-- Name: FUNCTION leave_group(p_group_id uuid); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.leave_group(p_group_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.leave_group(p_group_id uuid) TO authenticated;
GRANT ALL ON FUNCTION public.leave_group(p_group_id uuid) TO service_role;


--
-- Name: FUNCTION list_groups_for_current_user(); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.list_groups_for_current_user() FROM PUBLIC;
GRANT ALL ON FUNCTION public.list_groups_for_current_user() TO authenticated;
GRANT ALL ON FUNCTION public.list_groups_for_current_user() TO service_role;


--
-- Name: FUNCTION list_groups_for_current_user_paged(p_limit integer, p_offset integer); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.list_groups_for_current_user_paged(p_limit integer, p_offset integer) FROM PUBLIC;
GRANT ALL ON FUNCTION public.list_groups_for_current_user_paged(p_limit integer, p_offset integer) TO authenticated;
GRANT ALL ON FUNCTION public.list_groups_for_current_user_paged(p_limit integer, p_offset integer) TO service_role;


--
-- Name: FUNCTION list_pending_members(p_group_id uuid); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.list_pending_members(p_group_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.list_pending_members(p_group_id uuid) TO authenticated;
GRANT ALL ON FUNCTION public.list_pending_members(p_group_id uuid) TO service_role;


--
-- Name: FUNCTION log_group_action(p_group_id uuid, p_action text, p_details jsonb); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.log_group_action(p_group_id uuid, p_action text, p_details jsonb) FROM PUBLIC;
GRANT ALL ON FUNCTION public.log_group_action(p_group_id uuid, p_action text, p_details jsonb) TO authenticated;
GRANT ALL ON FUNCTION public.log_group_action(p_group_id uuid, p_action text, p_details jsonb) TO service_role;


--
-- Name: FUNCTION log_group_audit_event(p_group_id uuid, p_actor_id uuid, p_action text, p_details jsonb); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.log_group_audit_event(p_group_id uuid, p_actor_id uuid, p_action text, p_details jsonb) FROM PUBLIC;
GRANT ALL ON FUNCTION public.log_group_audit_event(p_group_id uuid, p_actor_id uuid, p_action text, p_details jsonb) TO authenticated;
GRANT ALL ON FUNCTION public.log_group_audit_event(p_group_id uuid, p_actor_id uuid, p_action text, p_details jsonb) TO service_role;


--
-- Name: FUNCTION log_notification_delivery(p_notification_id uuid, p_recipient_id uuid, p_notification_type text, p_channel text, p_status text, p_idempotency_key text, p_error_message text); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.log_notification_delivery(p_notification_id uuid, p_recipient_id uuid, p_notification_type text, p_channel text, p_status text, p_idempotency_key text, p_error_message text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.log_notification_delivery(p_notification_id uuid, p_recipient_id uuid, p_notification_type text, p_channel text, p_status text, p_idempotency_key text, p_error_message text) TO authenticated;
GRANT ALL ON FUNCTION public.log_notification_delivery(p_notification_id uuid, p_recipient_id uuid, p_notification_type text, p_channel text, p_status text, p_idempotency_key text, p_error_message text) TO service_role;


--
-- Name: FUNCTION lookup_profiles_by_email(p_emails text[]); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.lookup_profiles_by_email(p_emails text[]) FROM PUBLIC;
GRANT ALL ON FUNCTION public.lookup_profiles_by_email(p_emails text[]) TO authenticated;
GRANT ALL ON FUNCTION public.lookup_profiles_by_email(p_emails text[]) TO service_role;


--
-- Name: FUNCTION mark_all_notifications_read(); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.mark_all_notifications_read() FROM PUBLIC;
GRANT ALL ON FUNCTION public.mark_all_notifications_read() TO authenticated;
GRANT ALL ON FUNCTION public.mark_all_notifications_read() TO service_role;


--
-- Name: FUNCTION mark_notification_read(p_notification_id uuid); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.mark_notification_read(p_notification_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.mark_notification_read(p_notification_id uuid) TO authenticated;
GRANT ALL ON FUNCTION public.mark_notification_read(p_notification_id uuid) TO service_role;


--
-- Name: FUNCTION mark_notification_unread(p_notification_id uuid); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.mark_notification_unread(p_notification_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.mark_notification_unread(p_notification_id uuid) TO authenticated;
GRANT ALL ON FUNCTION public.mark_notification_unread(p_notification_id uuid) TO service_role;


--
-- Name: FUNCTION notify_admins_on_group_post_report(); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.notify_admins_on_group_post_report() FROM PUBLIC;
GRANT ALL ON FUNCTION public.notify_admins_on_group_post_report() TO authenticated;
GRANT ALL ON FUNCTION public.notify_admins_on_group_post_report() TO service_role;


--
-- Name: FUNCTION notify_user(p_recipient_id uuid, p_type text, p_title text, p_message text, p_link text, p_metadata jsonb); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.notify_user(p_recipient_id uuid, p_type text, p_title text, p_message text, p_link text, p_metadata jsonb) FROM PUBLIC;
GRANT ALL ON FUNCTION public.notify_user(p_recipient_id uuid, p_type text, p_title text, p_message text, p_link text, p_metadata jsonb) TO authenticated;
GRANT ALL ON FUNCTION public.notify_user(p_recipient_id uuid, p_type text, p_title text, p_message text, p_link text, p_metadata jsonb) TO service_role;


--
-- Name: FUNCTION process_email_action(p_token text, p_admin_id uuid); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.process_email_action(p_token text, p_admin_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.process_email_action(p_token text, p_admin_id uuid) TO authenticated;
GRANT ALL ON FUNCTION public.process_email_action(p_token text, p_admin_id uuid) TO service_role;


--
-- Name: FUNCTION publish_scheduled_news(p_tenant_id uuid); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.publish_scheduled_news(p_tenant_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.publish_scheduled_news(p_tenant_id uuid) TO authenticated;
GRANT ALL ON FUNCTION public.publish_scheduled_news(p_tenant_id uuid) TO service_role;


--
-- Name: FUNCTION recommend_mentors_for_user(p_user_id uuid, p_limit integer, p_offset integer); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.recommend_mentors_for_user(p_user_id uuid, p_limit integer, p_offset integer) FROM PUBLIC;
GRANT ALL ON FUNCTION public.recommend_mentors_for_user(p_user_id uuid, p_limit integer, p_offset integer) TO authenticated;
GRANT ALL ON FUNCTION public.recommend_mentors_for_user(p_user_id uuid, p_limit integer, p_offset integer) TO service_role;


--
-- Name: FUNCTION reject_group(p_group_id uuid, p_reason text); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.reject_group(p_group_id uuid, p_reason text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.reject_group(p_group_id uuid, p_reason text) TO authenticated;
GRANT ALL ON FUNCTION public.reject_group(p_group_id uuid, p_reason text) TO service_role;


--
-- Name: FUNCTION reject_group_invite(p_invite_id uuid, p_group_id uuid); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.reject_group_invite(p_invite_id uuid, p_group_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.reject_group_invite(p_invite_id uuid, p_group_id uuid) TO authenticated;
GRANT ALL ON FUNCTION public.reject_group_invite(p_invite_id uuid, p_group_id uuid) TO service_role;


--
-- Name: FUNCTION reject_group_member(p_group_id uuid, p_user_id uuid); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.reject_group_member(p_group_id uuid, p_user_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.reject_group_member(p_group_id uuid, p_user_id uuid) TO authenticated;
GRANT ALL ON FUNCTION public.reject_group_member(p_group_id uuid, p_user_id uuid) TO service_role;


--
-- Name: FUNCTION remove_member(p_group_id uuid, p_user_id uuid); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.remove_member(p_group_id uuid, p_user_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.remove_member(p_group_id uuid, p_user_id uuid) TO authenticated;
GRANT ALL ON FUNCTION public.remove_member(p_group_id uuid, p_user_id uuid) TO service_role;


--
-- Name: FUNCTION require_feature_flag(p_key text); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.require_feature_flag(p_key text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.require_feature_flag(p_key text) TO authenticated;
GRANT ALL ON FUNCTION public.require_feature_flag(p_key text) TO service_role;


--
-- Name: FUNCTION resolve_news_tenant(p_tenant_id uuid); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.resolve_news_tenant(p_tenant_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.resolve_news_tenant(p_tenant_id uuid) TO authenticated;
GRANT ALL ON FUNCTION public.resolve_news_tenant(p_tenant_id uuid) TO service_role;


--
-- Name: TABLE group_campaigns; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.group_campaigns TO authenticated;
GRANT ALL ON TABLE public.group_campaigns TO service_role;


--
-- Name: FUNCTION review_campaign(p_campaign_id uuid, p_decision text, p_notes text); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.review_campaign(p_campaign_id uuid, p_decision text, p_notes text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.review_campaign(p_campaign_id uuid, p_decision text, p_notes text) TO authenticated;
GRANT ALL ON FUNCTION public.review_campaign(p_campaign_id uuid, p_decision text, p_notes text) TO service_role;


--
-- Name: FUNCTION send_event_reminders(); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.send_event_reminders() FROM PUBLIC;
GRANT ALL ON FUNCTION public.send_event_reminders() TO authenticated;
GRANT ALL ON FUNCTION public.send_event_reminders() TO service_role;


--
-- Name: FUNCTION set_group_admin_only_posts(p_group_id uuid, p_on boolean); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.set_group_admin_only_posts(p_group_id uuid, p_on boolean) FROM PUBLIC;
GRANT ALL ON FUNCTION public.set_group_admin_only_posts(p_group_id uuid, p_on boolean) TO authenticated;
GRANT ALL ON FUNCTION public.set_group_admin_only_posts(p_group_id uuid, p_on boolean) TO service_role;


--
-- Name: FUNCTION set_group_alumni_only(p_group_id uuid, p_on boolean); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.set_group_alumni_only(p_group_id uuid, p_on boolean) FROM PUBLIC;
GRANT ALL ON FUNCTION public.set_group_alumni_only(p_group_id uuid, p_on boolean) TO authenticated;
GRANT ALL ON FUNCTION public.set_group_alumni_only(p_group_id uuid, p_on boolean) TO service_role;


--
-- Name: FUNCTION set_member_role(p_group_id uuid, p_user_id uuid, p_role text); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.set_member_role(p_group_id uuid, p_user_id uuid, p_role text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.set_member_role(p_group_id uuid, p_user_id uuid, p_role text) TO authenticated;
GRANT ALL ON FUNCTION public.set_member_role(p_group_id uuid, p_user_id uuid, p_role text) TO service_role;


--
-- Name: FUNCTION set_mentorship_request_compat_fields(); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.set_mentorship_request_compat_fields() FROM PUBLIC;
GRANT ALL ON FUNCTION public.set_mentorship_request_compat_fields() TO authenticated;
GRANT ALL ON FUNCTION public.set_mentorship_request_compat_fields() TO service_role;


--
-- Name: FUNCTION set_news_child_tenant_id(); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.set_news_child_tenant_id() FROM PUBLIC;
GRANT ALL ON FUNCTION public.set_news_child_tenant_id() TO authenticated;
GRANT ALL ON FUNCTION public.set_news_child_tenant_id() TO service_role;


--
-- Name: FUNCTION set_own_role(p_new_role text); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.set_own_role(p_new_role text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.set_own_role(p_new_role text) TO authenticated;
GRANT ALL ON FUNCTION public.set_own_role(p_new_role text) TO service_role;


--
-- Name: FUNCTION should_send_via_channel_v2(p_recipient_id uuid, p_notification_type text, p_channel text, p_severity text); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.should_send_via_channel_v2(p_recipient_id uuid, p_notification_type text, p_channel text, p_severity text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.should_send_via_channel_v2(p_recipient_id uuid, p_notification_type text, p_channel text, p_severity text) TO authenticated;
GRANT ALL ON FUNCTION public.should_send_via_channel_v2(p_recipient_id uuid, p_notification_type text, p_channel text, p_severity text) TO service_role;


--
-- Name: FUNCTION submit_campaign_contribution(p_campaign_id uuid, p_amount numeric, p_is_anonymous boolean, p_donor_note text, p_proof_reference text, p_proof_upload_url text); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.submit_campaign_contribution(p_campaign_id uuid, p_amount numeric, p_is_anonymous boolean, p_donor_note text, p_proof_reference text, p_proof_upload_url text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.submit_campaign_contribution(p_campaign_id uuid, p_amount numeric, p_is_anonymous boolean, p_donor_note text, p_proof_reference text, p_proof_upload_url text) TO authenticated;
GRANT ALL ON FUNCTION public.submit_campaign_contribution(p_campaign_id uuid, p_amount numeric, p_is_anonymous boolean, p_donor_note text, p_proof_reference text, p_proof_upload_url text) TO service_role;


--
-- Name: FUNCTION toggle_maintenance_mode(p_enabled boolean, p_message text); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.toggle_maintenance_mode(p_enabled boolean, p_message text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.toggle_maintenance_mode(p_enabled boolean, p_message text) TO authenticated;
GRANT ALL ON FUNCTION public.toggle_maintenance_mode(p_enabled boolean, p_message text) TO service_role;


--
-- Name: FUNCTION trg_campaign_contributions_set_tenant_id(); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.trg_campaign_contributions_set_tenant_id() FROM PUBLIC;
GRANT ALL ON FUNCTION public.trg_campaign_contributions_set_tenant_id() TO authenticated;
GRANT ALL ON FUNCTION public.trg_campaign_contributions_set_tenant_id() TO service_role;


--
-- Name: FUNCTION trg_campaign_contributions_updated_at(); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.trg_campaign_contributions_updated_at() FROM PUBLIC;
GRANT ALL ON FUNCTION public.trg_campaign_contributions_updated_at() TO authenticated;
GRANT ALL ON FUNCTION public.trg_campaign_contributions_updated_at() TO service_role;


--
-- Name: FUNCTION trg_group_campaigns_set_tenant_id(); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.trg_group_campaigns_set_tenant_id() FROM PUBLIC;
GRANT ALL ON FUNCTION public.trg_group_campaigns_set_tenant_id() TO authenticated;
GRANT ALL ON FUNCTION public.trg_group_campaigns_set_tenant_id() TO service_role;


--
-- Name: FUNCTION trg_group_campaigns_updated_at(); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.trg_group_campaigns_updated_at() FROM PUBLIC;
GRANT ALL ON FUNCTION public.trg_group_campaigns_updated_at() TO authenticated;
GRANT ALL ON FUNCTION public.trg_group_campaigns_updated_at() TO service_role;


--
-- Name: FUNCTION trg_group_comments_edited(); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.trg_group_comments_edited() FROM PUBLIC;
GRANT ALL ON FUNCTION public.trg_group_comments_edited() TO authenticated;
GRANT ALL ON FUNCTION public.trg_group_comments_edited() TO service_role;


--
-- Name: FUNCTION trg_group_poll_options_compat_sync(); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.trg_group_poll_options_compat_sync() FROM PUBLIC;
GRANT ALL ON FUNCTION public.trg_group_poll_options_compat_sync() TO authenticated;
GRANT ALL ON FUNCTION public.trg_group_poll_options_compat_sync() TO service_role;


--
-- Name: FUNCTION trg_group_poll_votes_compat_sync(); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.trg_group_poll_votes_compat_sync() FROM PUBLIC;
GRANT ALL ON FUNCTION public.trg_group_poll_votes_compat_sync() TO authenticated;
GRANT ALL ON FUNCTION public.trg_group_poll_votes_compat_sync() TO service_role;


--
-- Name: FUNCTION trg_group_polls_compat_sync(); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.trg_group_polls_compat_sync() FROM PUBLIC;
GRANT ALL ON FUNCTION public.trg_group_polls_compat_sync() TO authenticated;
GRANT ALL ON FUNCTION public.trg_group_polls_compat_sync() TO service_role;


--
-- Name: FUNCTION trg_group_posts_user_id_sync(); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.trg_group_posts_user_id_sync() FROM PUBLIC;
GRANT ALL ON FUNCTION public.trg_group_posts_user_id_sync() TO authenticated;
GRANT ALL ON FUNCTION public.trg_group_posts_user_id_sync() TO service_role;


--
-- Name: FUNCTION trg_group_resources_compat_sync(); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.trg_group_resources_compat_sync() FROM PUBLIC;
GRANT ALL ON FUNCTION public.trg_group_resources_compat_sync() TO authenticated;
GRANT ALL ON FUNCTION public.trg_group_resources_compat_sync() TO service_role;


--
-- Name: FUNCTION trg_set_news_child_tenant_id(); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.trg_set_news_child_tenant_id() FROM PUBLIC;
GRANT ALL ON FUNCTION public.trg_set_news_child_tenant_id() TO authenticated;
GRANT ALL ON FUNCTION public.trg_set_news_child_tenant_id() TO service_role;


--
-- Name: FUNCTION trigger_send_email(); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.trigger_send_email() FROM PUBLIC;
GRANT ALL ON FUNCTION public.trigger_send_email() TO authenticated;
GRANT ALL ON FUNCTION public.trigger_send_email() TO service_role;


--
-- Name: FUNCTION update_group_avatar(p_group_id uuid, p_url text); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.update_group_avatar(p_group_id uuid, p_url text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.update_group_avatar(p_group_id uuid, p_url text) TO authenticated;
GRANT ALL ON FUNCTION public.update_group_avatar(p_group_id uuid, p_url text) TO service_role;


--
-- Name: FUNCTION update_group_rate_limit_settings(p_group_id uuid, p_settings jsonb); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.update_group_rate_limit_settings(p_group_id uuid, p_settings jsonb) FROM PUBLIC;
GRANT ALL ON FUNCTION public.update_group_rate_limit_settings(p_group_id uuid, p_settings jsonb) TO authenticated;
GRANT ALL ON FUNCTION public.update_group_rate_limit_settings(p_group_id uuid, p_settings jsonb) TO service_role;


--
-- Name: FUNCTION update_timestamp(); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.update_timestamp() FROM PUBLIC;
GRANT ALL ON FUNCTION public.update_timestamp() TO authenticated;
GRANT ALL ON FUNCTION public.update_timestamp() TO service_role;


--
-- Name: FUNCTION upsert_smtp_settings(p_tenant_id uuid, p_provider_name text, p_is_active boolean, p_smtp_host text, p_smtp_port integer, p_smtp_username text, p_smtp_password text, p_use_tls boolean, p_from_email text, p_from_name text, p_reply_to_email text, p_api_key text, p_webhook_secret text, p_daily_limit integer, p_rate_limit_per_second integer); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.upsert_smtp_settings(p_tenant_id uuid, p_provider_name text, p_is_active boolean, p_smtp_host text, p_smtp_port integer, p_smtp_username text, p_smtp_password text, p_use_tls boolean, p_from_email text, p_from_name text, p_reply_to_email text, p_api_key text, p_webhook_secret text, p_daily_limit integer, p_rate_limit_per_second integer) FROM PUBLIC;
GRANT ALL ON FUNCTION public.upsert_smtp_settings(p_tenant_id uuid, p_provider_name text, p_is_active boolean, p_smtp_host text, p_smtp_port integer, p_smtp_username text, p_smtp_password text, p_use_tls boolean, p_from_email text, p_from_name text, p_reply_to_email text, p_api_key text, p_webhook_secret text, p_daily_limit integer, p_rate_limit_per_second integer) TO authenticated;
GRANT ALL ON FUNCTION public.upsert_smtp_settings(p_tenant_id uuid, p_provider_name text, p_is_active boolean, p_smtp_host text, p_smtp_port integer, p_smtp_username text, p_smtp_password text, p_use_tls boolean, p_from_email text, p_from_name text, p_reply_to_email text, p_api_key text, p_webhook_secret text, p_daily_limit integer, p_rate_limit_per_second integer) TO service_role;


--
-- Name: FUNCTION verify_campaign_contribution(p_contribution_id uuid, p_decision text, p_notes text); Type: ACL; Schema: public; Owner: -
--

REVOKE ALL ON FUNCTION public.verify_campaign_contribution(p_contribution_id uuid, p_decision text, p_notes text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.verify_campaign_contribution(p_contribution_id uuid, p_decision text, p_notes text) TO authenticated;
GRANT ALL ON FUNCTION public.verify_campaign_contribution(p_contribution_id uuid, p_decision text, p_notes text) TO service_role;


--
-- Name: TABLE account_deletion_requests; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.account_deletion_requests TO authenticated;
GRANT ALL ON TABLE public.account_deletion_requests TO service_role;


--
-- Name: TABLE achievements; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.achievements TO authenticated;
GRANT ALL ON TABLE public.achievements TO service_role;


--
-- Name: TABLE audit_events; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.audit_events TO authenticated;
GRANT ALL ON TABLE public.audit_events TO service_role;


--
-- Name: TABLE activity_events; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.activity_events TO authenticated;
GRANT ALL ON TABLE public.activity_events TO service_role;


--
-- Name: TABLE activity_log; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.activity_log TO authenticated;
GRANT ALL ON TABLE public.activity_log TO service_role;


--
-- Name: TABLE activity_logs; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.activity_logs TO authenticated;
GRANT ALL ON TABLE public.activity_logs TO service_role;


--
-- Name: TABLE admin_actions; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.admin_actions TO authenticated;
GRANT ALL ON TABLE public.admin_actions TO service_role;


--
-- Name: TABLE admin_analytics_audit_log; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.admin_analytics_audit_log TO authenticated;
GRANT ALL ON TABLE public.admin_analytics_audit_log TO service_role;


--
-- Name: TABLE admin_deletion_audit_log; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.admin_deletion_audit_log TO authenticated;
GRANT ALL ON TABLE public.admin_deletion_audit_log TO service_role;


--
-- Name: TABLE admin_impersonation_sessions; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.admin_impersonation_sessions TO authenticated;
GRANT ALL ON TABLE public.admin_impersonation_sessions TO service_role;


--
-- Name: TABLE admin_invalid_degree_programs_audit; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.admin_invalid_degree_programs_audit TO authenticated;
GRANT ALL ON TABLE public.admin_invalid_degree_programs_audit TO service_role;


--
-- Name: TABLE admin_narratives; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.admin_narratives TO authenticated;
GRANT ALL ON TABLE public.admin_narratives TO service_role;


--
-- Name: TABLE admin_notifications; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.admin_notifications TO authenticated;
GRANT ALL ON TABLE public.admin_notifications TO service_role;


--
-- Name: TABLE ai_usage_logs; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.ai_usage_logs TO authenticated;
GRANT ALL ON TABLE public.ai_usage_logs TO service_role;


--
-- Name: TABLE alert_transition_suggestions; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.alert_transition_suggestions TO authenticated;
GRANT ALL ON TABLE public.alert_transition_suggestions TO service_role;


--
-- Name: TABLE alumni_giving_audit_events; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.alumni_giving_audit_events TO authenticated;
GRANT ALL ON TABLE public.alumni_giving_audit_events TO service_role;


--
-- Name: TABLE alumni_giving_contributions; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.alumni_giving_contributions TO authenticated;
GRANT ALL ON TABLE public.alumni_giving_contributions TO service_role;


--
-- Name: TABLE alumni_giving_item_links; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.alumni_giving_item_links TO authenticated;
GRANT ALL ON TABLE public.alumni_giving_item_links TO service_role;


--
-- Name: TABLE alumni_giving_items; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.alumni_giving_items TO authenticated;
GRANT ALL ON TABLE public.alumni_giving_items TO service_role;


--
-- Name: TABLE alumni_profiles; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.alumni_profiles TO authenticated;
GRANT ALL ON TABLE public.alumni_profiles TO service_role;


--
-- Name: TABLE alumni_referrals; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.alumni_referrals TO authenticated;
GRANT ALL ON TABLE public.alumni_referrals TO service_role;


--
-- Name: TABLE api_versions; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.api_versions TO authenticated;
GRANT ALL ON TABLE public.api_versions TO service_role;


--
-- Name: TABLE application_insights; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.application_insights TO authenticated;
GRANT ALL ON TABLE public.application_insights TO service_role;


--
-- Name: TABLE auth_config; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.auth_config TO authenticated;
GRANT ALL ON TABLE public.auth_config TO service_role;


--
-- Name: TABLE auth_deletion_queue; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.auth_deletion_queue TO authenticated;
GRANT ALL ON TABLE public.auth_deletion_queue TO service_role;


--
-- Name: TABLE avatar_oauth_backup; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.avatar_oauth_backup TO authenticated;
GRANT ALL ON TABLE public.avatar_oauth_backup TO service_role;


--
-- Name: TABLE avatar_upload_log; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.avatar_upload_log TO authenticated;
GRANT ALL ON TABLE public.avatar_upload_log TO service_role;


--
-- Name: TABLE blocked_user_actions_log; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.blocked_user_actions_log TO authenticated;
GRANT ALL ON TABLE public.blocked_user_actions_log TO service_role;


--
-- Name: TABLE calendar_consent_audit; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.calendar_consent_audit TO authenticated;
GRANT ALL ON TABLE public.calendar_consent_audit TO service_role;


--
-- Name: TABLE clarification_requests; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.clarification_requests TO authenticated;
GRANT ALL ON TABLE public.clarification_requests TO service_role;


--
-- Name: TABLE companies; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.companies TO authenticated;
GRANT ALL ON TABLE public.companies TO service_role;


--
-- Name: TABLE company_team_members; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.company_team_members TO authenticated;
GRANT ALL ON TABLE public.company_team_members TO service_role;


--
-- Name: TABLE connections; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.connections TO authenticated;
GRANT ALL ON TABLE public.connections TO service_role;


--
-- Name: TABLE consent_versions; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.consent_versions TO authenticated;
GRANT ALL ON TABLE public.consent_versions TO service_role;


--
-- Name: TABLE contact_submissions; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.contact_submissions TO authenticated;
GRANT ALL ON TABLE public.contact_submissions TO service_role;


--
-- Name: TABLE content_approvals; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.content_approvals TO authenticated;
GRANT ALL ON TABLE public.content_approvals TO service_role;


--
-- Name: SEQUENCE content_approvals_id_seq; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,UPDATE ON SEQUENCE public.content_approvals_id_seq TO authenticated;
GRANT SELECT,UPDATE ON SEQUENCE public.content_approvals_id_seq TO service_role;


--
-- Name: TABLE content_moderation; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.content_moderation TO authenticated;
GRANT ALL ON TABLE public.content_moderation TO service_role;


--
-- Name: TABLE conversation_members; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.conversation_members TO authenticated;
GRANT ALL ON TABLE public.conversation_members TO service_role;


--
-- Name: TABLE conversation_participants; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.conversation_participants TO authenticated;
GRANT ALL ON TABLE public.conversation_participants TO service_role;


--
-- Name: TABLE conversations; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.conversations TO authenticated;
GRANT ALL ON TABLE public.conversations TO service_role;


--
-- Name: TABLE cookie_consent_logs; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.cookie_consent_logs TO authenticated;
GRANT ALL ON TABLE public.cookie_consent_logs TO service_role;


--
-- Name: TABLE cron_execution_log; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.cron_execution_log TO authenticated;
GRANT ALL ON TABLE public.cron_execution_log TO service_role;


--
-- Name: TABLE csv_import_history; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.csv_import_history TO authenticated;
GRANT ALL ON TABLE public.csv_import_history TO service_role;


--
-- Name: TABLE dashboard_preferences; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.dashboard_preferences TO authenticated;
GRANT ALL ON TABLE public.dashboard_preferences TO service_role;


--
-- Name: TABLE dashboard_rate_limits; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.dashboard_rate_limits TO authenticated;
GRANT ALL ON TABLE public.dashboard_rate_limits TO service_role;


--
-- Name: TABLE data_subject_requests; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.data_subject_requests TO authenticated;
GRANT ALL ON TABLE public.data_subject_requests TO service_role;


--
-- Name: TABLE data_validation_runs; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.data_validation_runs TO authenticated;
GRANT ALL ON TABLE public.data_validation_runs TO service_role;


--
-- Name: TABLE degree_programs; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.degree_programs TO authenticated;
GRANT ALL ON TABLE public.degree_programs TO service_role;


--
-- Name: TABLE degrees; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.degrees TO authenticated;
GRANT ALL ON TABLE public.degrees TO service_role;


--
-- Name: TABLE deletion_queue; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.deletion_queue TO authenticated;
GRANT ALL ON TABLE public.deletion_queue TO service_role;


--
-- Name: TABLE departments; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.departments TO authenticated;
GRANT ALL ON TABLE public.departments TO service_role;


--
-- Name: TABLE directory_audit_logs; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.directory_audit_logs TO authenticated;
GRANT ALL ON TABLE public.directory_audit_logs TO service_role;


--
-- Name: TABLE dm_messages; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.dm_messages TO authenticated;
GRANT ALL ON TABLE public.dm_messages TO service_role;


--
-- Name: TABLE dm_participants; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.dm_participants TO authenticated;
GRANT ALL ON TABLE public.dm_participants TO service_role;


--
-- Name: TABLE dm_threads; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.dm_threads TO authenticated;
GRANT ALL ON TABLE public.dm_threads TO service_role;


--
-- Name: TABLE education_history; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.education_history TO authenticated;
GRANT ALL ON TABLE public.education_history TO service_role;


--
-- Name: TABLE email_action_tokens; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.email_action_tokens TO authenticated;
GRANT ALL ON TABLE public.email_action_tokens TO service_role;


--
-- Name: TABLE email_consent_audit; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.email_consent_audit TO authenticated;
GRANT ALL ON TABLE public.email_consent_audit TO service_role;


--
-- Name: TABLE email_logs; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.email_logs TO authenticated;
GRANT ALL ON TABLE public.email_logs TO service_role;


--
-- Name: TABLE email_preferences; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.email_preferences TO authenticated;
GRANT ALL ON TABLE public.email_preferences TO service_role;


--
-- Name: TABLE email_queue; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.email_queue TO authenticated;
GRANT ALL ON TABLE public.email_queue TO service_role;


--
-- Name: TABLE email_rate_limits; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.email_rate_limits TO authenticated;
GRANT ALL ON TABLE public.email_rate_limits TO service_role;


--
-- Name: TABLE email_suppression; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.email_suppression TO authenticated;
GRANT ALL ON TABLE public.email_suppression TO service_role;


--
-- Name: TABLE email_template_versions; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.email_template_versions TO authenticated;
GRANT ALL ON TABLE public.email_template_versions TO service_role;


--
-- Name: TABLE email_templates; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.email_templates TO authenticated;
GRANT ALL ON TABLE public.email_templates TO service_role;


--
-- Name: TABLE email_webhook_events; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.email_webhook_events TO authenticated;
GRANT ALL ON TABLE public.email_webhook_events TO service_role;


--
-- Name: TABLE employer_pipeline_stages; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.employer_pipeline_stages TO authenticated;
GRANT ALL ON TABLE public.employer_pipeline_stages TO service_role;


--
-- Name: TABLE environment_marker; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.environment_marker TO authenticated;
GRANT ALL ON TABLE public.environment_marker TO service_role;


--
-- Name: TABLE event_attendees; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.event_attendees TO authenticated;
GRANT ALL ON TABLE public.event_attendees TO service_role;


--
-- Name: TABLE event_feedback; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.event_feedback TO authenticated;
GRANT ALL ON TABLE public.event_feedback TO service_role;


--
-- Name: TABLE event_groups; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.event_groups TO authenticated;
GRANT ALL ON TABLE public.event_groups TO service_role;


--
-- Name: TABLE event_payment_records; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.event_payment_records TO authenticated;
GRANT ALL ON TABLE public.event_payment_records TO service_role;


--
-- Name: TABLE event_payment_settings; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.event_payment_settings TO authenticated;
GRANT ALL ON TABLE public.event_payment_settings TO service_role;


--
-- Name: TABLE event_rsvps; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.event_rsvps TO authenticated;
GRANT ALL ON TABLE public.event_rsvps TO service_role;


--
-- Name: TABLE events; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.events TO authenticated;
GRANT ALL ON TABLE public.events TO service_role;


--
-- Name: TABLE export_audit_logs; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.export_audit_logs TO authenticated;
GRANT ALL ON TABLE public.export_audit_logs TO service_role;


--
-- Name: TABLE export_requests; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.export_requests TO authenticated;
GRANT ALL ON TABLE public.export_requests TO service_role;


--
-- Name: TABLE feature_access_audit; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.feature_access_audit TO authenticated;
GRANT ALL ON TABLE public.feature_access_audit TO service_role;


--
-- Name: TABLE feature_catalog; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.feature_catalog TO authenticated;
GRANT ALL ON TABLE public.feature_catalog TO service_role;
GRANT SELECT ON TABLE public.feature_catalog TO anon;


--
-- Name: TABLE feature_dependencies; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.feature_dependencies TO authenticated;
GRANT ALL ON TABLE public.feature_dependencies TO service_role;


--
-- Name: TABLE feature_flags; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.feature_flags TO authenticated;
GRANT ALL ON TABLE public.feature_flags TO service_role;
GRANT SELECT ON TABLE public.feature_flags TO anon;


--
-- Name: TABLE feature_permission_requirements; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.feature_permission_requirements TO authenticated;
GRANT ALL ON TABLE public.feature_permission_requirements TO service_role;


--
-- Name: TABLE feature_role_permissions; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.feature_role_permissions TO authenticated;
GRANT ALL ON TABLE public.feature_role_permissions TO service_role;


--
-- Name: TABLE group_audit_log; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.group_audit_log TO authenticated;
GRANT ALL ON TABLE public.group_audit_log TO service_role;


--
-- Name: TABLE group_comments; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.group_comments TO authenticated;
GRANT ALL ON TABLE public.group_comments TO service_role;


--
-- Name: TABLE group_document_pins; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.group_document_pins TO authenticated;
GRANT ALL ON TABLE public.group_document_pins TO service_role;


--
-- Name: TABLE group_documents; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.group_documents TO authenticated;
GRANT ALL ON TABLE public.group_documents TO service_role;


--
-- Name: TABLE group_invitations; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.group_invitations TO authenticated;
GRANT ALL ON TABLE public.group_invitations TO service_role;


--
-- Name: TABLE group_members; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.group_members TO authenticated;
GRANT ALL ON TABLE public.group_members TO service_role;


--
-- Name: TABLE group_membership_audit; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.group_membership_audit TO authenticated;
GRANT ALL ON TABLE public.group_membership_audit TO service_role;


--
-- Name: TABLE group_memberships; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.group_memberships TO authenticated;
GRANT ALL ON TABLE public.group_memberships TO service_role;


--
-- Name: TABLE group_poll_options; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.group_poll_options TO authenticated;
GRANT ALL ON TABLE public.group_poll_options TO service_role;


--
-- Name: TABLE group_poll_votes; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.group_poll_votes TO authenticated;
GRANT ALL ON TABLE public.group_poll_votes TO service_role;


--
-- Name: TABLE group_polls; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.group_polls TO authenticated;
GRANT ALL ON TABLE public.group_polls TO service_role;


--
-- Name: TABLE group_post_reactions; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.group_post_reactions TO authenticated;
GRANT ALL ON TABLE public.group_post_reactions TO service_role;


--
-- Name: TABLE group_post_reports; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.group_post_reports TO authenticated;
GRANT ALL ON TABLE public.group_post_reports TO service_role;


--
-- Name: TABLE group_posts; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.group_posts TO authenticated;
GRANT ALL ON TABLE public.group_posts TO service_role;


--
-- Name: TABLE group_rate_limits; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.group_rate_limits TO authenticated;
GRANT ALL ON TABLE public.group_rate_limits TO service_role;


--
-- Name: TABLE group_resources; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.group_resources TO authenticated;
GRANT ALL ON TABLE public.group_resources TO service_role;


--
-- Name: TABLE groups; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.groups TO authenticated;
GRANT ALL ON TABLE public.groups TO service_role;


--
-- Name: TABLE import_batch_rows; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.import_batch_rows TO authenticated;
GRANT ALL ON TABLE public.import_batch_rows TO service_role;


--
-- Name: TABLE import_batches; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.import_batches TO authenticated;
GRANT ALL ON TABLE public.import_batches TO service_role;


--
-- Name: TABLE invitations; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.invitations TO authenticated;
GRANT ALL ON TABLE public.invitations TO service_role;


--
-- Name: TABLE ip_rate_limits; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.ip_rate_limits TO authenticated;
GRANT ALL ON TABLE public.ip_rate_limits TO service_role;


--
-- Name: TABLE job_alert_matches; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.job_alert_matches TO authenticated;
GRANT ALL ON TABLE public.job_alert_matches TO service_role;


--
-- Name: TABLE job_alerts; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.job_alerts TO authenticated;
GRANT ALL ON TABLE public.job_alerts TO service_role;


--
-- Name: TABLE job_application_audit; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.job_application_audit TO authenticated;
GRANT ALL ON TABLE public.job_application_audit TO service_role;


--
-- Name: TABLE job_bookmarks; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.job_bookmarks TO authenticated;
GRANT ALL ON TABLE public.job_bookmarks TO service_role;


--
-- Name: TABLE job_offer_responses; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.job_offer_responses TO authenticated;
GRANT ALL ON TABLE public.job_offer_responses TO service_role;


--
-- Name: TABLE job_portal_audit_log; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.job_portal_audit_log TO authenticated;
GRANT ALL ON TABLE public.job_portal_audit_log TO service_role;


--
-- Name: TABLE job_portal_config; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.job_portal_config TO authenticated;
GRANT ALL ON TABLE public.job_portal_config TO service_role;


--
-- Name: TABLE jobs; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.jobs TO authenticated;
GRANT ALL ON TABLE public.jobs TO service_role;


--
-- Name: TABLE legacy_support_ticket_status_history; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.legacy_support_ticket_status_history TO authenticated;
GRANT ALL ON TABLE public.legacy_support_ticket_status_history TO service_role;


--
-- Name: TABLE mentee_profiles; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.mentee_profiles TO authenticated;
GRANT ALL ON TABLE public.mentee_profiles TO service_role;


--
-- Name: TABLE mentees; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.mentees TO authenticated;
GRANT ALL ON TABLE public.mentees TO service_role;


--
-- Name: TABLE mentor_availability; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.mentor_availability TO authenticated;
GRANT ALL ON TABLE public.mentor_availability TO service_role;


--
-- Name: TABLE mentor_calendar_auth; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.mentor_calendar_auth TO authenticated;
GRANT ALL ON TABLE public.mentor_calendar_auth TO service_role;


--
-- Name: TABLE mentor_profiles; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.mentor_profiles TO authenticated;
GRANT ALL ON TABLE public.mentor_profiles TO service_role;


--
-- Name: TABLE mentors; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.mentors TO authenticated;
GRANT ALL ON TABLE public.mentors TO service_role;


--
-- Name: TABLE mentorship_appointments; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.mentorship_appointments TO authenticated;
GRANT ALL ON TABLE public.mentorship_appointments TO service_role;


--
-- Name: TABLE mentorship_audit_log; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.mentorship_audit_log TO authenticated;
GRANT ALL ON TABLE public.mentorship_audit_log TO service_role;


--
-- Name: TABLE mentorship_feedback; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.mentorship_feedback TO authenticated;
GRANT ALL ON TABLE public.mentorship_feedback TO service_role;


--
-- Name: TABLE mentorship_goals; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.mentorship_goals TO authenticated;
GRANT ALL ON TABLE public.mentorship_goals TO service_role;


--
-- Name: TABLE mentorship_messages; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.mentorship_messages TO authenticated;
GRANT ALL ON TABLE public.mentorship_messages TO service_role;


--
-- Name: TABLE mentorship_plans; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.mentorship_plans TO authenticated;
GRANT ALL ON TABLE public.mentorship_plans TO service_role;


--
-- Name: TABLE mentorship_programs; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.mentorship_programs TO authenticated;
GRANT ALL ON TABLE public.mentorship_programs TO service_role;


--
-- Name: TABLE mentorship_progress; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.mentorship_progress TO authenticated;
GRANT ALL ON TABLE public.mentorship_progress TO service_role;


--
-- Name: TABLE mentorship_rate_limits; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.mentorship_rate_limits TO authenticated;
GRANT ALL ON TABLE public.mentorship_rate_limits TO service_role;


--
-- Name: TABLE mentorship_relationships; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.mentorship_relationships TO authenticated;
GRANT ALL ON TABLE public.mentorship_relationships TO service_role;


--
-- Name: TABLE mentorship_requests; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.mentorship_requests TO authenticated;
GRANT ALL ON TABLE public.mentorship_requests TO service_role;


--
-- Name: TABLE mentorship_schedule_audit; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.mentorship_schedule_audit TO authenticated;
GRANT ALL ON TABLE public.mentorship_schedule_audit TO service_role;


--
-- Name: TABLE mentorship_session_feedback; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.mentorship_session_feedback TO authenticated;
GRANT ALL ON TABLE public.mentorship_session_feedback TO service_role;


--
-- Name: TABLE mentorship_sessions; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.mentorship_sessions TO authenticated;
GRANT ALL ON TABLE public.mentorship_sessions TO service_role;


--
-- Name: TABLE mentorships; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.mentorships TO authenticated;
GRANT ALL ON TABLE public.mentorships TO service_role;


--
-- Name: TABLE messages; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.messages TO authenticated;
GRANT ALL ON TABLE public.messages TO service_role;


--
-- Name: TABLE module_catalog; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.module_catalog TO authenticated;
GRANT ALL ON TABLE public.module_catalog TO service_role;
GRANT SELECT ON TABLE public.module_catalog TO anon;


--
-- Name: TABLE module_templates; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.module_templates TO authenticated;
GRANT ALL ON TABLE public.module_templates TO service_role;


--
-- Name: TABLE networking_group_members; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.networking_group_members TO authenticated;
GRANT ALL ON TABLE public.networking_group_members TO service_role;


--
-- Name: TABLE networking_groups; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.networking_groups TO authenticated;
GRANT ALL ON TABLE public.networking_groups TO service_role;


--
-- Name: TABLE news; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.news TO authenticated;
GRANT ALL ON TABLE public.news TO service_role;


--
-- Name: TABLE news_audit_log; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.news_audit_log TO authenticated;
GRANT ALL ON TABLE public.news_audit_log TO service_role;


--
-- Name: TABLE news_categories; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.news_categories TO authenticated;
GRANT ALL ON TABLE public.news_categories TO service_role;


--
-- Name: TABLE news_comment_audit_log; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.news_comment_audit_log TO authenticated;
GRANT ALL ON TABLE public.news_comment_audit_log TO service_role;


--
-- Name: TABLE news_comments; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.news_comments TO authenticated;
GRANT ALL ON TABLE public.news_comments TO service_role;


--
-- Name: TABLE news_views; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.news_views TO authenticated;
GRANT ALL ON TABLE public.news_views TO service_role;


--
-- Name: TABLE notification_audit; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.notification_audit TO authenticated;
GRANT ALL ON TABLE public.notification_audit TO service_role;


--
-- Name: TABLE notification_audit_log; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.notification_audit_log TO authenticated;
GRANT ALL ON TABLE public.notification_audit_log TO service_role;


--
-- Name: TABLE notification_delivery_log; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.notification_delivery_log TO authenticated;
GRANT ALL ON TABLE public.notification_delivery_log TO service_role;


--
-- Name: TABLE notification_digest_queue; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.notification_digest_queue TO authenticated;
GRANT ALL ON TABLE public.notification_digest_queue TO service_role;


--
-- Name: TABLE notification_digests; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.notification_digests TO authenticated;
GRANT ALL ON TABLE public.notification_digests TO service_role;


--
-- Name: TABLE notification_events; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.notification_events TO authenticated;
GRANT ALL ON TABLE public.notification_events TO service_role;


--
-- Name: TABLE notification_preferences; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.notification_preferences TO authenticated;
GRANT ALL ON TABLE public.notification_preferences TO service_role;


--
-- Name: TABLE notification_provider_configs; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.notification_provider_configs TO authenticated;
GRANT ALL ON TABLE public.notification_provider_configs TO service_role;


--
-- Name: TABLE oauth_tokens; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.oauth_tokens TO authenticated;
GRANT ALL ON TABLE public.oauth_tokens TO service_role;


--
-- Name: TABLE offer_letters; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.offer_letters TO authenticated;
GRANT ALL ON TABLE public.offer_letters TO service_role;


--
-- Name: TABLE package_features; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.package_features TO authenticated;
GRANT ALL ON TABLE public.package_features TO service_role;


--
-- Name: TABLE packages; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.packages TO authenticated;
GRANT ALL ON TABLE public.packages TO service_role;
GRANT SELECT ON TABLE public.packages TO anon;


--
-- Name: TABLE password_reset_tokens; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.password_reset_tokens TO authenticated;
GRANT ALL ON TABLE public.password_reset_tokens TO service_role;


--
-- Name: TABLE payment_rate_limits; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.payment_rate_limits TO authenticated;
GRANT ALL ON TABLE public.payment_rate_limits TO service_role;


--
-- Name: TABLE payment_settings; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.payment_settings TO authenticated;
GRANT ALL ON TABLE public.payment_settings TO service_role;


--
-- Name: TABLE permission_catalog; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.permission_catalog TO authenticated;
GRANT ALL ON TABLE public.permission_catalog TO service_role;
GRANT SELECT ON TABLE public.permission_catalog TO anon;


--
-- Name: TABLE placement_drives; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.placement_drives TO authenticated;
GRANT ALL ON TABLE public.placement_drives TO service_role;


--
-- Name: TABLE placement_eligibility_overrides; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.placement_eligibility_overrides TO authenticated;
GRANT ALL ON TABLE public.placement_eligibility_overrides TO service_role;


--
-- Name: TABLE placement_eligibility_rules; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.placement_eligibility_rules TO authenticated;
GRANT ALL ON TABLE public.placement_eligibility_rules TO service_role;


--
-- Name: TABLE platform_memberships; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.platform_memberships TO authenticated;
GRANT ALL ON TABLE public.platform_memberships TO service_role;


--
-- Name: TABLE privacy_consents; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.privacy_consents TO authenticated;
GRANT ALL ON TABLE public.privacy_consents TO service_role;


--
-- Name: TABLE privacy_incidents; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.privacy_incidents TO authenticated;
GRANT ALL ON TABLE public.privacy_incidents TO service_role;


--
-- Name: TABLE profile_achievements; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.profile_achievements TO authenticated;
GRANT ALL ON TABLE public.profile_achievements TO service_role;


--
-- Name: TABLE profile_approval_audit; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.profile_approval_audit TO authenticated;
GRANT ALL ON TABLE public.profile_approval_audit TO service_role;


--
-- Name: TABLE profile_approval_log; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.profile_approval_log TO authenticated;
GRANT ALL ON TABLE public.profile_approval_log TO service_role;


--
-- Name: TABLE profile_approval_workflow; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.profile_approval_workflow TO authenticated;
GRANT ALL ON TABLE public.profile_approval_workflow TO service_role;


--
-- Name: TABLE profile_bookmarks; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.profile_bookmarks TO authenticated;
GRANT ALL ON TABLE public.profile_bookmarks TO service_role;


--
-- Name: TABLE profile_degrees; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.profile_degrees TO authenticated;
GRANT ALL ON TABLE public.profile_degrees TO service_role;


--
-- Name: TABLE profile_field_templates; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.profile_field_templates TO authenticated;
GRANT ALL ON TABLE public.profile_field_templates TO service_role;


--
-- Name: TABLE profile_views; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.profile_views TO authenticated;
GRANT ALL ON TABLE public.profile_views TO service_role;


--
-- Name: TABLE programs; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.programs TO authenticated;
GRANT ALL ON TABLE public.programs TO service_role;


--
-- Name: TABLE push_mock_outbox; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.push_mock_outbox TO authenticated;
GRANT ALL ON TABLE public.push_mock_outbox TO service_role;


--
-- Name: TABLE push_tokens; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.push_tokens TO authenticated;
GRANT ALL ON TABLE public.push_tokens TO service_role;


--
-- Name: TABLE rate_limit_buckets; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.rate_limit_buckets TO authenticated;
GRANT ALL ON TABLE public.rate_limit_buckets TO service_role;


--
-- Name: TABLE rate_limits; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.rate_limits TO authenticated;
GRANT ALL ON TABLE public.rate_limits TO service_role;


--
-- Name: TABLE registration_rate_limits; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.registration_rate_limits TO authenticated;
GRANT ALL ON TABLE public.registration_rate_limits TO service_role;


--
-- Name: TABLE reported_messages; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.reported_messages TO authenticated;
GRANT ALL ON TABLE public.reported_messages TO service_role;


--
-- Name: TABLE resources; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.resources TO authenticated;
GRANT ALL ON TABLE public.resources TO service_role;


--
-- Name: TABLE resume_profiles; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.resume_profiles TO authenticated;
GRANT ALL ON TABLE public.resume_profiles TO service_role;


--
-- Name: TABLE retention_policies; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.retention_policies TO authenticated;
GRANT ALL ON TABLE public.retention_policies TO service_role;


--
-- Name: TABLE revoked_sessions; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.revoked_sessions TO authenticated;
GRANT ALL ON TABLE public.revoked_sessions TO service_role;


--
-- Name: TABLE role_catalog; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.role_catalog TO authenticated;
GRANT ALL ON TABLE public.role_catalog TO service_role;
GRANT SELECT ON TABLE public.role_catalog TO anon;


--
-- Name: TABLE role_permissions; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.role_permissions TO authenticated;
GRANT ALL ON TABLE public.role_permissions TO service_role;


--
-- Name: TABLE security_events; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.security_events TO authenticated;
GRANT ALL ON TABLE public.security_events TO service_role;


--
-- Name: TABLE security_question_attempts; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.security_question_attempts TO authenticated;
GRANT ALL ON TABLE public.security_question_attempts TO service_role;


--
-- Name: TABLE security_questions; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.security_questions TO authenticated;
GRANT ALL ON TABLE public.security_questions TO service_role;


--
-- Name: TABLE sessions_history; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.sessions_history TO authenticated;
GRANT ALL ON TABLE public.sessions_history TO service_role;


--
-- Name: TABLE smtp_settings; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.smtp_settings TO authenticated;
GRANT ALL ON TABLE public.smtp_settings TO service_role;


--
-- Name: TABLE social_links; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.social_links TO authenticated;
GRANT ALL ON TABLE public.social_links TO service_role;


--
-- Name: TABLE sso_provider_configs; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.sso_provider_configs TO authenticated;
GRANT ALL ON TABLE public.sso_provider_configs TO service_role;


--
-- Name: TABLE storage_backup_log; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.storage_backup_log TO authenticated;
GRANT ALL ON TABLE public.storage_backup_log TO service_role;


--
-- Name: TABLE storage_backup_summaries; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.storage_backup_summaries TO authenticated;
GRANT ALL ON TABLE public.storage_backup_summaries TO service_role;


--
-- Name: TABLE student_placement_profiles; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.student_placement_profiles TO authenticated;
GRANT ALL ON TABLE public.student_placement_profiles TO service_role;


--
-- Name: TABLE sub_processors; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.sub_processors TO authenticated;
GRANT ALL ON TABLE public.sub_processors TO service_role;


--
-- Name: TABLE support_access_sessions; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.support_access_sessions TO authenticated;
GRANT ALL ON TABLE public.support_access_sessions TO service_role;


--
-- Name: TABLE support_article_feedback; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.support_article_feedback TO authenticated;
GRANT ALL ON TABLE public.support_article_feedback TO service_role;


--
-- Name: TABLE support_articles; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.support_articles TO authenticated;
GRANT ALL ON TABLE public.support_articles TO service_role;


--
-- Name: TABLE support_search_logs; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.support_search_logs TO authenticated;
GRANT ALL ON TABLE public.support_search_logs TO service_role;


--
-- Name: TABLE support_ticket_messages; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.support_ticket_messages TO authenticated;
GRANT ALL ON TABLE public.support_ticket_messages TO service_role;


--
-- Name: TABLE support_ticket_status_history; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.support_ticket_status_history TO authenticated;
GRANT ALL ON TABLE public.support_ticket_status_history TO service_role;


--
-- Name: TABLE support_tickets; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.support_tickets TO authenticated;
GRANT ALL ON TABLE public.support_tickets TO service_role;


--
-- Name: TABLE system_alerts; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.system_alerts TO authenticated;
GRANT ALL ON TABLE public.system_alerts TO service_role;


--
-- Name: TABLE system_analytics; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.system_analytics TO authenticated;
GRANT ALL ON TABLE public.system_analytics TO service_role;


--
-- Name: TABLE telegram_verification_tokens; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.telegram_verification_tokens TO authenticated;
GRANT ALL ON TABLE public.telegram_verification_tokens TO service_role;


--
-- Name: TABLE template_approvals; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.template_approvals TO authenticated;
GRANT ALL ON TABLE public.template_approvals TO service_role;


--
-- Name: TABLE template_pack_items; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.template_pack_items TO authenticated;
GRANT ALL ON TABLE public.template_pack_items TO service_role;


--
-- Name: TABLE template_packs; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.template_packs TO authenticated;
GRANT ALL ON TABLE public.template_packs TO service_role;


--
-- Name: TABLE tenant_customizations; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.tenant_customizations TO authenticated;
GRANT ALL ON TABLE public.tenant_customizations TO service_role;


--
-- Name: TABLE tenant_entitlements; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.tenant_entitlements TO authenticated;
GRANT ALL ON TABLE public.tenant_entitlements TO service_role;


--
-- Name: TABLE tenant_feature_flags; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.tenant_feature_flags TO authenticated;
GRANT ALL ON TABLE public.tenant_feature_flags TO service_role;


--
-- Name: TABLE tenant_invitations; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.tenant_invitations TO authenticated;
GRANT ALL ON TABLE public.tenant_invitations TO service_role;


--
-- Name: TABLE tenant_memberships; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.tenant_memberships TO authenticated;
GRANT ALL ON TABLE public.tenant_memberships TO service_role;


--
-- Name: TABLE tenant_module_entitlements; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.tenant_module_entitlements TO authenticated;
GRANT ALL ON TABLE public.tenant_module_entitlements TO service_role;


--
-- Name: TABLE tenants; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.tenants TO authenticated;
GRANT ALL ON TABLE public.tenants TO service_role;
GRANT SELECT ON TABLE public.tenants TO anon;


--
-- Name: TABLE user_2fa_settings; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.user_2fa_settings TO authenticated;
GRANT ALL ON TABLE public.user_2fa_settings TO service_role;


--
-- Name: TABLE user_activity_logs; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.user_activity_logs TO authenticated;
GRANT ALL ON TABLE public.user_activity_logs TO service_role;


--
-- Name: TABLE user_consents; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.user_consents TO authenticated;
GRANT ALL ON TABLE public.user_consents TO service_role;


--
-- Name: TABLE user_data_deletion_requests; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.user_data_deletion_requests TO authenticated;
GRANT ALL ON TABLE public.user_data_deletion_requests TO service_role;


--
-- Name: TABLE user_data_exports; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.user_data_exports TO authenticated;
GRANT ALL ON TABLE public.user_data_exports TO service_role;


--
-- Name: TABLE user_feedback; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.user_feedback TO authenticated;
GRANT ALL ON TABLE public.user_feedback TO service_role;


--
-- Name: TABLE user_rate_limits; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.user_rate_limits TO authenticated;
GRANT ALL ON TABLE public.user_rate_limits TO service_role;


--
-- Name: TABLE user_resumes; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.user_resumes TO authenticated;
GRANT ALL ON TABLE public.user_resumes TO service_role;


--
-- Name: TABLE user_warnings; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.user_warnings TO authenticated;
GRANT ALL ON TABLE public.user_warnings TO service_role;


--
-- Name: TABLE whatsapp_mock_outbox; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.whatsapp_mock_outbox TO authenticated;
GRANT ALL ON TABLE public.whatsapp_mock_outbox TO service_role;


--
-- Name: TABLE whatsapp_webhook_log; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.whatsapp_webhook_log TO authenticated;
GRANT ALL ON TABLE public.whatsapp_webhook_log TO service_role;


--
-- PostgreSQL database dump complete
--


