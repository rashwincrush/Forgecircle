-- ============================================================================
-- Migration: 20260802_000005_v1_guard_export_rpcs.sql
-- Purpose:
--   Add is_data_action_blocked() guard to all 5 export/download RPCs.
--   This prevents platform_support agents and users with active impersonation
--   sessions from exporting or downloading any data.
--
--   Each RPC is replaced with an identical copy that adds the guard check
--   at the top of the BEGIN block, immediately after authentication check.
--
--   This migration uses CREATE OR REPLACE FUNCTION — additive, no drops.
--
-- RPCs guarded:
--   1. export_user_data()
--   2. admin_get_event_feedback_csv(p_event_id uuid)
--   3. export_alumni_giving_analytics(...)
--   4. export_alumni_giving_audit_events(...)
--   5. get_my_export_download_url(p_export_id uuid)
--
-- Author: Devin (forge-router routed, SecurityArchitectureThreatCouncil)
-- ============================================================================

-- 1. export_user_data — add guard
CREATE OR REPLACE FUNCTION public.export_user_data()
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
DECLARE
  v_user_id UUID := auth.uid();
  v_result JSONB;
BEGIN
  IF v_user_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not authenticated');
  END IF;

  -- Data exfiltration guard: block platform_support + impersonation sessions
  IF is_data_action_blocked() THEN
    RETURN jsonb_build_object('success', false, 'error', 'Data export is blocked for support agents and during view-as mode');
  END IF;

  SELECT jsonb_build_object(
    'profile', row_to_json(p),
    'job_applications', COALESCE((SELECT jsonb_agg(row_to_json(ja)) FROM job_applications ja WHERE ja.applicant_id = v_user_id), '[]'::jsonb),
    'event_registrations', COALESCE((SELECT jsonb_agg(row_to_json(ea)) FROM event_attendees ea WHERE ea.user_id = v_user_id), '[]'::jsonb),
    'mentorships', COALESCE((SELECT jsonb_agg(row_to_json(mr)) FROM mentorship_relationships mr WHERE mr.mentor_id = v_user_id OR mr.mentee_id = v_user_id), '[]'::jsonb),
    'groups', COALESCE((SELECT jsonb_agg(row_to_json(gm)) FROM group_memberships gm WHERE gm.user_id = v_user_id), '[]'::jsonb),
    'messages', COALESCE((SELECT jsonb_agg(row_to_json(m)) FROM messages m WHERE m.sender_id = v_user_id), '[]'::jsonb),
    'export_generated_at', now()
  ) INTO v_result
  FROM profiles p
  WHERE p.id = v_user_id;

  RETURN jsonb_build_object('success', true, 'data', v_result);
END;
$$;

-- 2. admin_get_event_feedback_csv — add guard
CREATE OR REPLACE FUNCTION public.admin_get_event_feedback_csv(p_event_id uuid)
RETURNS text
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
DECLARE
  v_ok boolean;
  v_csv text;
  v_q char(1) := chr(34); -- double-quote character
BEGIN
  -- Data exfiltration guard: block platform_support + impersonation sessions
  IF is_data_action_blocked() THEN
    RAISE EXCEPTION 'Data export is blocked for support agents and during view-as mode' USING ERRCODE = '42501';
  END IF;

  v_ok := is_admin_or_event_owner(p_event_id);
  IF NOT v_ok THEN
    RAISE EXCEPTION 'Forbidden: You must be an admin or event organizer' USING ERRCODE = '42501';
  END IF;

  SELECT string_agg(
    coalesce(user_name, 'Anonymous') || ',' ||
    coalesce(rating::text, '') || ',' ||
    coalesce(v_q || replace(replace(feedback_text, v_q, v_q || v_q), E'\n', ' ') || v_q, '') || ',' ||
    coalesce(created_at::text, ''),
    E'\n'
  ) INTO v_csv
  FROM (
    SELECT
      u.first_name || ' ' || u.last_name AS user_name,
      ef.rating,
      ef.feedback_text,
      ef.created_at
    FROM event_feedback ef
    JOIN profiles u ON u.id = ef.user_id
    WHERE ef.event_id = p_event_id
    ORDER BY ef.created_at DESC
  ) AS feedback_data;

  IF v_csv IS NULL THEN
    v_csv := 'No feedback found for this event';
  END IF;

  RETURN v_csv;
END;
$$;

-- 3. export_alumni_giving_analytics — add guard (preserve original return type)
CREATE OR REPLACE FUNCTION public.export_alumni_giving_analytics(
  p_start_date timestamp with time zone DEFAULT NULL,
  p_end_date timestamp with time zone DEFAULT NULL,
  p_item_id uuid DEFAULT NULL,
  p_limit integer DEFAULT 1000
)
RETURNS TABLE(
  contribution_id uuid,
  giving_item_id uuid,
  item_title text,
  contributor_id uuid,
  amount numeric,
  currency text,
  status alumni_giving_contribution_status,
  is_anonymous boolean,
  proof_reference text,
  submitted_at timestamp with time zone,
  verified_at timestamp with time zone,
  created_at timestamp with time zone
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
BEGIN
  -- Data exfiltration guard: block platform_support + impersonation sessions
  IF is_data_action_blocked() THEN
    RAISE EXCEPTION 'Data export is blocked for support agents and during view-as mode' USING ERRCODE = '42501';
  END IF;

  IF NOT app_is_admin_of(auth.uid()) THEN
    RAISE EXCEPTION 'Admin access required to export analytics';
  END IF;

  RETURN QUERY
  SELECT c.id, c.giving_item_id, i.title, c.contributor_id,
         c.amount, c.currency, c.status, c.is_anonymous, c.proof_reference,
         c.submitted_at, c.verified_at, c.created_at
  FROM alumni_giving_contributions c
  JOIN alumni_giving_items i ON i.id = c.giving_item_id
  WHERE (p_start_date IS NULL OR c.created_at >= p_start_date)
    AND (p_end_date IS NULL OR c.created_at <= p_end_date)
    AND (p_item_id IS NULL OR c.giving_item_id = p_item_id)
  ORDER BY c.created_at DESC
  LIMIT p_limit;
END;
$$;

-- 4. export_alumni_giving_audit_events — add guard (preserve original return type)
CREATE OR REPLACE FUNCTION public.export_alumni_giving_audit_events(
  p_start_date timestamp with time zone DEFAULT NULL,
  p_end_date timestamp with time zone DEFAULT NULL,
  p_item_id uuid DEFAULT NULL,
  p_limit integer DEFAULT 1000
)
RETURNS TABLE(
  event_id uuid,
  giving_item_id uuid,
  contribution_id uuid,
  actor_id uuid,
  actor_role text,
  action_code text,
  action_label text,
  old_values jsonb,
  new_values jsonb,
  metadata jsonb,
  source text,
  created_at timestamp with time zone
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
BEGIN
  -- Data exfiltration guard: block platform_support + impersonation sessions
  IF is_data_action_blocked() THEN
    RAISE EXCEPTION 'Data export is blocked for support agents and during view-as mode' USING ERRCODE = '42501';
  END IF;

  IF NOT app_is_admin_of(auth.uid()) THEN
    RAISE EXCEPTION 'Admin access required to export audit events';
  END IF;

  RETURN QUERY
  SELECT e.id, e.giving_item_id, e.contribution_id, e.actor_id, e.actor_role,
         e.action_code, e.action_label, e.old_values, e.new_values, e.metadata,
         e.source, e.created_at
  FROM alumni_giving_audit_events e
  WHERE (p_start_date IS NULL OR e.created_at >= p_start_date)
    AND (p_end_date IS NULL OR e.created_at <= p_end_date)
    AND (p_item_id IS NULL OR e.giving_item_id = p_item_id)
  ORDER BY e.created_at DESC
  LIMIT p_limit;
END;
$$;

-- 5. get_my_export_download_url — add guard
CREATE OR REPLACE FUNCTION public.get_my_export_download_url(p_export_id uuid)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
DECLARE
  v_user_id uuid := auth.uid();
  v_export record;
  v_tenant uuid := current_tenant_id();
BEGIN
  IF v_user_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not authenticated');
  END IF;

  -- Data exfiltration guard: block platform_support + impersonation sessions
  IF is_data_action_blocked() THEN
    RETURN jsonb_build_object('success', false, 'error', 'Data download is blocked for support agents and during view-as mode');
  END IF;

  SELECT * INTO v_export FROM export_requests WHERE id = p_export_id AND requested_by = v_user_id AND tenant_id = v_tenant;
  IF NOT FOUND THEN
    RETURN jsonb_build_object('success', false, 'error', 'Export not found');
  END IF;

  RETURN jsonb_build_object('success', true, 'download_url', v_export.download_url);
END;
$$;
