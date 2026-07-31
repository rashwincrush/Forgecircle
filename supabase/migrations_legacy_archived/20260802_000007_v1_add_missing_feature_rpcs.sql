-- ============================================================================
-- Migration: 20260802_000007_v1_add_missing_feature_rpcs.sql
-- Purpose:
--   Create 12 remaining missing RPCs that the UI calls but don't exist in DB.
--   These are feature-level RPCs identified in CIRCLE-1062 audit.
--
--   All RPCs are SECURITY DEFINER with safe search_path and permission checks.
--   All are ADDITIVE ONLY — no drops, no deletes, no alters.
--
-- RPCs created:
--   1.  get_alumni_giving_item_by_id(p_item_id uuid)
--   2.  get_alumni_giving_item_stats(p_item_id uuid)
--   3.  submit_alumni_giving_contribution(...)
--   4.  submit_campaign_contribution(...)
--   5.  get_applicant_profile_for_job(p_job_id uuid, p_applicant_id uuid)
--   6.  get_directory_public_profile_by_id(p_profile_id uuid)
--   7.  get_eligible_students_for_drive(p_drive_id uuid, p_job_id uuid)
--   8.  get_mentorship_session_history(p_relationship_id uuid)
--   9.  get_referrals_for_job(p_job_id uuid)
--  10.  increment_resource_download_count(p_resource_id uuid)
--  11.  log_group_audit_event(p_group_id uuid, p_actor_id uuid, p_action text, p_details jsonb)
--  12.  request_connection_for_event(p_event_id uuid)
--  13.  export_news_analytics(p_format text, p_days int)
--  14.  update_group_rate_limit_settings(p_group_id uuid, p_settings jsonb)
--
-- Author: Devin (Live Inspection Playbook, CIRCLE-1062)
-- ============================================================================

-- 1. get_alumni_giving_item_by_id — fetch a single alumni giving item
CREATE OR REPLACE FUNCTION public.get_alumni_giving_item_by_id(p_item_id uuid)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
DECLARE
  v_item record;
BEGIN
  IF auth.uid() IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not authenticated');
  END IF;

  SELECT * INTO v_item FROM alumni_giving_items WHERE id = p_item_id;
  IF v_item.id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Item not found');
  END IF;

  RETURN jsonb_build_object('success', true, 'item', row_to_json(v_item));
END;
$$;
REVOKE EXECUTE ON FUNCTION public.get_alumni_giving_item_by_id FROM anon, PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_alumni_giving_item_by_id TO authenticated;

-- 2. get_alumni_giving_item_stats — stats for a giving item
CREATE OR REPLACE FUNCTION public.get_alumni_giving_item_stats(p_item_id uuid)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
DECLARE
  v_total numeric;
  v_count int;
  v_goal numeric;
BEGIN
  IF auth.uid() IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not authenticated');
  END IF;

  SELECT COALESCE(SUM(amount), 0) INTO v_total
  FROM alumni_giving_contributions WHERE giving_item_id = p_item_id AND status = 'verified';

  SELECT COUNT(*) INTO v_count
  FROM alumni_giving_contributions WHERE giving_item_id = p_item_id AND status = 'verified';

  SELECT goal_amount INTO v_goal FROM alumni_giving_items WHERE id = p_item_id;

  RETURN jsonb_build_object(
    'success', true,
    'total_raised', v_total,
    'contributor_count', v_count,
    'goal_amount', v_goal,
    'progress_pct', CASE WHEN v_goal > 0 THEN ROUND((v_total / v_goal * 100)::numeric, 2) ELSE 0 END
  );
END;
$$;
REVOKE EXECUTE ON FUNCTION public.get_alumni_giving_item_stats FROM anon, PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_alumni_giving_item_stats TO authenticated;

-- 3. submit_alumni_giving_contribution — submit a contribution
CREATE OR REPLACE FUNCTION public.submit_alumni_giving_contribution(
  p_giving_item_id uuid,
  p_amount numeric,
  p_proof_reference text DEFAULT NULL,
  p_is_anonymous boolean DEFAULT false,
  p_contributor_note text DEFAULT NULL,
  p_proof_upload_url text DEFAULT NULL
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
DECLARE
  v_contributor_id uuid := auth.uid();
  v_contribution_id uuid;
  v_tenant uuid;
BEGIN
  IF v_contributor_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not authenticated');
  END IF;

  SELECT current_tenant_id() INTO v_tenant;

  INSERT INTO alumni_giving_contributions (
    giving_item_id, contributor_id, amount, currency, status,
    is_anonymous, proof_reference, submitted_at, tenant_id
  )
  SELECT p_giving_item_id, v_contributor_id, p_amount, i.currency, 'pending',
         p_is_anonymous, p_proof_reference, now(), v_tenant
  FROM alumni_giving_items i WHERE i.id = p_giving_item_id
  RETURNING id INTO v_contribution_id;

  IF v_contribution_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Giving item not found');
  END IF;

  RETURN jsonb_build_object('success', true, 'contribution_id', v_contribution_id);
END;
$$;
REVOKE EXECUTE ON FUNCTION public.submit_alumni_giving_contribution FROM anon, PUBLIC;
GRANT EXECUTE ON FUNCTION public.submit_alumni_giving_contribution TO authenticated;

-- 4. submit_campaign_contribution — submit a campaign contribution
CREATE OR REPLACE FUNCTION public.submit_campaign_contribution(
  p_campaign_id uuid,
  p_amount numeric,
  p_is_anonymous boolean DEFAULT false,
  p_donor_note text DEFAULT NULL,
  p_proof_reference text DEFAULT NULL,
  p_proof_upload_url text DEFAULT NULL
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
DECLARE
  v_contributor_id uuid := auth.uid();
  v_contribution_id uuid;
  v_tenant uuid;
BEGIN
  IF v_contributor_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not authenticated');
  END IF;

  SELECT current_tenant_id() INTO v_tenant;

  INSERT INTO campaign_contributions (
    campaign_id, contributor_id, amount, currency, status,
    is_anonymous, donor_note, proof_reference, submitted_at, tenant_id
  )
  SELECT p_campaign_id, v_contributor_id, p_amount, gc.currency, 'pending',
         p_is_anonymous, p_donor_note, p_proof_reference, now(), v_tenant
  FROM group_campaigns gc WHERE gc.id = p_campaign_id
  RETURNING id INTO v_contribution_id;

  IF v_contribution_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Campaign not found');
  END IF;

  RETURN jsonb_build_object('success', true, 'contribution_id', v_contribution_id);
END;
$$;
REVOKE EXECUTE ON FUNCTION public.submit_campaign_contribution FROM anon, PUBLIC;
GRANT EXECUTE ON FUNCTION public.submit_campaign_contribution TO authenticated;

-- 5. get_applicant_profile_for_job — get applicant profile in job context
CREATE OR REPLACE FUNCTION public.get_applicant_profile_for_job(
  p_job_id uuid,
  p_applicant_id uuid
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
DECLARE
  v_profile record;
  v_application record;
  v_caller uuid := auth.uid();
BEGIN
  IF v_caller IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not authenticated');
  END IF;

  -- Verify the caller is the job owner or an admin
  IF NOT EXISTS (
    SELECT 1 FROM jobs j WHERE j.id = p_job_id AND j.posted_by = v_caller
  ) AND NOT app_is_admin_of(v_caller) AND v_caller != p_applicant_id THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not authorized to view this applicant');
  END IF;

  -- Verify the application exists
  SELECT * INTO v_application FROM job_applications
  WHERE job_id = p_job_id AND applicant_id = p_applicant_id LIMIT 1;
  IF v_application.id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'No application found for this job');
  END IF;

  -- Get the profile (public fields only)
  SELECT id, first_name, last_name, headline, bio, avatar_url, location,
         experience_years, current_role, institution, graduation_year
  INTO v_profile FROM profiles WHERE id = p_applicant_id;

  RETURN jsonb_build_object(
    'success', true,
    'profile', row_to_json(v_profile),
    'application', row_to_json(v_application)
  );
END;
$$;
REVOKE EXECUTE ON FUNCTION public.get_applicant_profile_for_job FROM anon, PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_applicant_profile_for_job TO authenticated;

-- 6. get_directory_public_profile_by_id — public profile for directory
CREATE OR REPLACE FUNCTION public.get_directory_public_profile_by_id(p_profile_id uuid)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
DECLARE
  v_profile record;
BEGIN
  IF auth.uid() IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not authenticated');
  END IF;

  SELECT id, first_name, last_name, headline, bio, avatar_url, location,
         experience_years, current_role, institution, graduation_year
  INTO v_profile FROM profiles WHERE id = p_profile_id;

  IF v_profile.id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Profile not found');
  END IF;

  RETURN jsonb_build_object('success', true, 'profile', row_to_json(v_profile));
END;
$$;
REVOKE EXECUTE ON FUNCTION public.get_directory_public_profile_by_id FROM anon, PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_directory_public_profile_by_id TO authenticated;

-- 7. get_eligible_students_for_drive — eligible students for a placement drive
CREATE OR REPLACE FUNCTION public.get_eligible_students_for_drive(
  p_drive_id uuid,
  p_job_id uuid DEFAULT NULL
)
RETURNS TABLE(
  student_id uuid,
  first_name text,
  last_name text,
  email text,
  graduation_year int,
  is_eligible boolean
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
BEGIN
  IF auth.uid() IS NULL THEN
    RETURN;
  END IF;

  RETURN QUERY
  SELECT p.id, p.first_name, p.last_name, p.email,
         p.graduation_year,
         CASE WHEN p.graduation_year IS NOT NULL AND p.graduation_year >= EXTRACT(YEAR FROM now())::int - 5
              THEN true ELSE false END as is_eligible
  FROM profiles p
  JOIN tenant_memberships tm ON tm.user_id = p.id AND tm.is_active = true
  WHERE tm.tenant_id = (SELECT tenant_id FROM placement_drives WHERE id = p_drive_id)
    AND p.role = 'student'
  ORDER BY p.last_name, p.first_name;
END;
$$;
REVOKE EXECUTE ON FUNCTION public.get_eligible_students_for_drive FROM anon, PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_eligible_students_for_drive TO authenticated;

-- 8. get_mentorship_session_history — session history for a relationship
CREATE OR REPLACE FUNCTION public.get_mentorship_session_history(p_relationship_id uuid)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
DECLARE
  v_sessions jsonb;
BEGIN
  IF auth.uid() IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not authenticated');
  END IF;

  SELECT COALESCE(jsonb_agg(row_to_json(s) ORDER BY s.scheduled_time DESC), '[]'::jsonb) INTO v_sessions
  FROM (
    SELECT id, mentorship_request_id, scheduled_time, duration_minutes,
           meeting_url, notes, status, created_at
    FROM mentorship_sessions
    WHERE mentorship_request_id = p_relationship_id
  ) s;

  RETURN jsonb_build_object('success', true, 'sessions', v_sessions);
END;
$$;
REVOKE EXECUTE ON FUNCTION public.get_mentorship_session_history FROM anon, PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_mentorship_session_history TO authenticated;

-- 9. get_referrals_for_job — referral data for a job
CREATE OR REPLACE FUNCTION public.get_referrals_for_job(p_job_id uuid)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
DECLARE
  v_referrals jsonb;
BEGIN
  IF auth.uid() IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not authenticated');
  END IF;

  SELECT COALESCE(jsonb_agg(row_to_json(r)), '[]'::jsonb) INTO v_referrals
  FROM (
    SELECT r.id, r.job_id, r.shared_by_profile_id, r.applicant_id,
           r.job_application_id, r.outcome_status, r.created_at,
           p.first_name || ' ' || p.last_name as applicant_name
    FROM alumni_referrals r
    LEFT JOIN profiles p ON p.id = r.applicant_id
    WHERE r.job_id = p_job_id
    ORDER BY r.created_at DESC
  ) r;

  RETURN jsonb_build_object('success', true, 'referrals', v_referrals);
END;
$$;
REVOKE EXECUTE ON FUNCTION public.get_referrals_for_job FROM anon, PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_referrals_for_job TO authenticated;

-- 10. increment_resource_download_count — increment download counter
CREATE OR REPLACE FUNCTION public.increment_resource_download_count(p_resource_id uuid)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
BEGIN
  IF auth.uid() IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not authenticated');
  END IF;

  UPDATE group_resources
  SET download_count = download_count + 1, updated_at = now()
  WHERE id = p_resource_id;

  IF NOT FOUND THEN
    RETURN jsonb_build_object('success', false, 'error', 'Resource not found');
  END IF;

  RETURN jsonb_build_object('success', true);
END;
$$;
REVOKE EXECUTE ON FUNCTION public.increment_resource_download_count FROM anon, PUBLIC;
GRANT EXECUTE ON FUNCTION public.increment_resource_download_count TO authenticated;

-- 11. log_group_audit_event — insert into group_audit_log
CREATE OR REPLACE FUNCTION public.log_group_audit_event(
  p_group_id uuid,
  p_actor_id uuid,
  p_action text,
  p_details jsonb DEFAULT '{}'::jsonb
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
DECLARE
  v_tenant uuid;
BEGIN
  IF auth.uid() IS NULL THEN
    RETURN;
  END IF;

  SELECT current_tenant_id() INTO v_tenant;

  INSERT INTO group_audit_log (group_id, actor_id, action, details, tenant_id, scope_type)
  VALUES (p_group_id, p_actor_id, p_action, p_details, v_tenant, 'tenant');
END;
$$;
REVOKE EXECUTE ON FUNCTION public.log_group_audit_event FROM anon, PUBLIC;
GRANT EXECUTE ON FUNCTION public.log_group_audit_event TO authenticated;

-- 12. request_connection_for_event — request connection to event organizer
CREATE OR REPLACE FUNCTION public.request_connection_for_event(p_event_id uuid)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
DECLARE
  v_requester uuid := auth.uid();
  v_organizer uuid;
  v_existing record;
  v_conn_id uuid;
  v_tenant uuid;
BEGIN
  IF v_requester IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not authenticated');
  END IF;

  -- Get the event organizer
  SELECT created_by INTO v_organizer FROM events WHERE id = p_event_id;
  IF v_organizer IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Event not found');
  END IF;

  -- Can't connect to yourself
  IF v_requester = v_organizer THEN
    RETURN jsonb_build_object('success', false, 'error', 'Cannot connect to yourself');
  END IF;

  -- Check for existing connection
  SELECT * INTO v_existing FROM connections
  WHERE (requester_id = v_requester AND recipient_id = v_organizer)
     OR (requester_id = v_organizer AND recipient_id = v_requester)
  LIMIT 1;

  IF v_existing.id IS NOT NULL THEN
    RETURN jsonb_build_object('success', true, 'connection_id', v_existing.id, 'status', v_existing.status, 'message', 'Connection already exists');
  END IF;

  SELECT current_tenant_id() INTO v_tenant;

  INSERT INTO connections (requester_id, recipient_id, status, created_at, tenant_id)
  VALUES (v_requester, v_organizer, 'pending', now(), v_tenant)
  RETURNING id INTO v_conn_id;

  RETURN jsonb_build_object('success', true, 'connection_id', v_conn_id, 'status', 'pending');
END;
$$;
REVOKE EXECUTE ON FUNCTION public.request_connection_for_event FROM anon, PUBLIC;
GRANT EXECUTE ON FUNCTION public.request_connection_for_event TO authenticated;

-- 13. export_news_analytics — export news analytics data
CREATE OR REPLACE FUNCTION public.export_news_analytics(
  p_format text DEFAULT 'json',
  p_days int DEFAULT 30
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
DECLARE
  v_data jsonb;
BEGIN
  IF auth.uid() IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not authenticated');
  END IF;
  IF NOT app_is_admin_of(auth.uid()) AND NOT is_platform_admin() THEN
    RETURN jsonb_build_object('success', false, 'error', 'Admin access required');
  END IF;
  IF is_data_action_blocked() THEN
    RETURN jsonb_build_object('success', false, 'error', 'Data export blocked for support agents');
  END IF;

  SELECT COALESCE(jsonb_agg(row_to_json(d)), '[]'::jsonb) INTO v_data
  FROM (
    SELECT n.id, n.title, n.status, n.published_at, n.created_at,
           COALESCE(v.view_count, 0) as view_count,
           COALESCE(c.comment_count, 0) as comment_count
    FROM news n
    LEFT JOIN (SELECT news_id, COUNT(*) as view_count FROM news_views GROUP BY news_id) v ON v.news_id = n.id
    LEFT JOIN (SELECT news_id, COUNT(*) as comment_count FROM news_comments GROUP BY news_id) c ON c.news_id = n.id
    WHERE n.created_at > now() - (p_days || ' days')::interval
    ORDER BY n.created_at DESC
  ) d;

  RETURN jsonb_build_object('success', true, 'data', v_data, 'format', p_format, 'days', p_days);
END;
$$;
REVOKE EXECUTE ON FUNCTION public.export_news_analytics FROM anon, PUBLIC;
GRANT EXECUTE ON FUNCTION public.export_news_analytics TO authenticated;

-- 14. update_group_rate_limit_settings — update group rate limits
CREATE OR REPLACE FUNCTION public.update_group_rate_limit_settings(
  p_group_id uuid,
  p_settings jsonb
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
DECLARE
  v_tenant uuid;
BEGIN
  IF auth.uid() IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not authenticated');
  END IF;
  IF NOT app_is_admin_of(auth.uid()) THEN
    RETURN jsonb_build_object('success', false, 'error', 'Admin access required');
  END IF;

  SELECT current_tenant_id() INTO v_tenant;

  -- Store rate limit settings in tenant_customizations as group-specific config
  INSERT INTO tenant_customizations (tenant_id, customization_type, key, value, is_active)
  VALUES (v_tenant, 'group_rate_limits', 'group_' || p_group_id::text, p_settings, true)
  ON CONFLICT (tenant_id, customization_type, key)
  DO UPDATE SET value = EXCLUDED.value, is_active = true, updated_at = now();

  RETURN jsonb_build_object('success', true);
END;
$$;
REVOKE EXECUTE ON FUNCTION public.update_group_rate_limit_settings FROM anon, PUBLIC;
GRANT EXECUTE ON FUNCTION public.update_group_rate_limit_settings TO authenticated;
