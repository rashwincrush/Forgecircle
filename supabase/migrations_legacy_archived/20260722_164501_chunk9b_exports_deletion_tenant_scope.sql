-- Chunk 9b: tenant-scope sensitive export and deletion paths
-- Targets: execute_approved_export, request_my_data_export,
--          execute_account_deletion, purge_user_data
-- Jira: CIRCLE-249 / SECURITY DEFINER tenant-isolation sprint

BEGIN;

-- ============================================================================
-- execute_approved_export: tie export request to caller tenant, scope all
-- returned data to that tenant, and record tenant_id in the audit log.
-- ============================================================================
CREATE OR REPLACE FUNCTION public.execute_approved_export(p_request_id uuid)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $function$
DECLARE
  v_user_id UUID := auth.uid();
  v_tenant_id UUID;
  v_role TEXT;
  v_request RECORD;
  v_request_tenant_id UUID;
  v_target_user_id UUID;
  v_export_data JSONB;
  v_rate_limit_enabled BOOLEAN;
  v_executed_count INTEGER;
BEGIN
  IF v_user_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not authenticated');
  END IF;

  v_tenant_id := public.current_tenant_id();
  IF v_tenant_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'No active tenant selected', 'code', 'TENANT_MISSING');
  END IF;

  v_role := public.get_user_role_safe(v_user_id);
  IF v_role IS NULL OR v_role != 'super_admin' THEN
    RETURN jsonb_build_object('success', false, 'error', 'Super Admin only', 'code', 'PERMISSION_DENIED');
  END IF;

  -- Rate limit
  SELECT enabled INTO v_rate_limit_enabled FROM public.feature_flags WHERE key = 'export_rate_limit_enabled';
  IF COALESCE(v_rate_limit_enabled, false) THEN
    SELECT COUNT(*) INTO v_executed_count
    FROM public.export_audit_logs
    WHERE actor_id = v_user_id AND action = 'executed' AND created_at > NOW() - INTERVAL '24 hours';
    IF v_executed_count >= 10 THEN
      RETURN jsonb_build_object('success', false, 'error', 'Daily export limit reached', 'code', 'RATE_LIMITED');
    END IF;
  END IF;

  -- Lookup approved request, constrained to caller tenant unless platform admin
  SELECT * INTO v_request FROM public.export_requests WHERE id = p_request_id;
  IF NOT FOUND THEN
    RETURN jsonb_build_object('success', false, 'error', 'Request not found');
  END IF;
  IF v_request.status != 'approved' THEN
    RETURN jsonb_build_object('success', false, 'error', 'Request must be approved before execution');
  END IF;

  v_request_tenant_id := v_request.tenant_id;
  IF v_request_tenant_id IS DISTINCT FROM v_tenant_id AND NOT public.is_platform_admin() THEN
    RETURN jsonb_build_object('success', false, 'error', 'Request not found in current tenant', 'code', 'TENANT_MISMATCH');
  END IF;

  -- Extract target user from filters
  v_target_user_id := COALESCE(
    (v_request.filters->>'user_id')::uuid,
    v_request.requester_id
  );

  -- Ensure the target user belongs to the request tenant
  IF NOT public.is_platform_admin() THEN
    IF NOT EXISTS (
      SELECT 1 FROM public.profiles p
      WHERE p.id = v_target_user_id AND p.tenant_id = v_request_tenant_id
    ) THEN
      RETURN jsonb_build_object('success', false, 'error', 'Target user not found in request tenant', 'code', 'TENANT_MISMATCH');
    END IF;
  END IF;

  -- Build export data based on module, scoped to request tenant
  SELECT jsonb_build_object(
    'export_info', jsonb_build_object(
      'request_id', p_request_id, 'module', v_request.module,
      'scope', v_request.scope, 'executed_by', v_user_id, 'executed_at', NOW()
    ),
    'profile', COALESCE((
      SELECT jsonb_build_object('id', p.id, 'full_name', p.full_name, 'email', p.email,
        'role', p.role, 'department', p.department, 'batch', p.batch)
      FROM public.profiles p WHERE p.id = v_target_user_id AND p.tenant_id = v_request_tenant_id
    ), '{}'::jsonb),
    'job_applications', COALESCE((
      SELECT jsonb_agg(jsonb_build_object('id', ja.id, 'status', ja.status, 'job_title', j.title))
      FROM public.job_applications ja LEFT JOIN public.jobs j ON j.id = ja.job_id
      WHERE ja.applicant_id = v_target_user_id AND ja.tenant_id = v_request_tenant_id
    ), '[]'::jsonb),
    'connections', COALESCE((
      SELECT jsonb_agg(jsonb_build_object('id', c.id, 'status', c.status))
      FROM public.connections c
      WHERE (c.requester_id = v_target_user_id OR c.recipient_id = v_target_user_id)
        AND EXISTS (SELECT 1 FROM public.tenant_memberships tm WHERE tm.user_id = c.requester_id AND tm.tenant_id = v_request_tenant_id AND tm.is_active = true)
        AND EXISTS (SELECT 1 FROM public.tenant_memberships tm2 WHERE tm2.user_id = c.recipient_id AND tm2.tenant_id = v_request_tenant_id AND tm2.is_active = true)
    ), '[]'::jsonb),
    'mentorships', COALESCE((
      SELECT jsonb_agg(jsonb_build_object('id', mr.id, 'status', mr.status))
      FROM public.mentorship_requests mr
      WHERE (mr.mentor_id = v_target_user_id OR mr.mentee_id = v_target_user_id)
        AND EXISTS (SELECT 1 FROM public.tenant_memberships tm WHERE tm.user_id = mr.mentor_id AND tm.tenant_id = v_request_tenant_id AND tm.is_active = true)
        AND EXISTS (SELECT 1 FROM public.tenant_memberships tm2 WHERE tm2.user_id = mr.mentee_id AND tm2.tenant_id = v_request_tenant_id AND tm2.is_active = true)
    ), '[]'::jsonb),
    'event_registrations', COALESCE((
      SELECT jsonb_agg(jsonb_build_object('id', ea.id, 'status', ea.attendance_status))
      FROM public.event_attendees ea LEFT JOIN public.events e ON e.id = ea.event_id
      WHERE (ea.user_id = v_target_user_id OR ea.attendee_id = v_target_user_id)
        AND e.tenant_id = v_request_tenant_id
    ), '[]'::jsonb),
    'group_memberships', COALESCE((
      SELECT jsonb_agg(jsonb_build_object('group_id', gm.group_id, 'user_id', gm.user_id, 'role', gm.role, 'group_name', g.name))
      FROM public.group_members gm LEFT JOIN public.groups g ON g.id = gm.group_id
      WHERE gm.user_id = v_target_user_id AND gm.tenant_id = v_request_tenant_id AND g.tenant_id = v_request_tenant_id
    ), '[]'::jsonb)
  ) INTO v_export_data;

  -- Mark request executed
  UPDATE public.export_requests
  SET status = 'executed', executed_at = NOW(), updated_at = NOW()
  WHERE id = p_request_id;

  -- Log execution with tenant context
  INSERT INTO public.export_audit_logs (
    actor_id, actor_role, action, module, export_scope, filters, reason, approval_status, approved_by, approved_at, tenant_id
  ) VALUES (
    v_user_id, v_role, 'executed', v_request.module, v_request.scope, v_request.filters, v_request.reason,
    'approved', v_request.approved_by, v_request.approved_at, v_request_tenant_id
  );

  RETURN jsonb_build_object(
    'success', true, 'status', 'EXPORT_EXECUTED',
    'request_id', p_request_id, 'data', v_export_data,
    'message', 'Export executed successfully. Data returned in JSON format.'
  );
END;
$function$;

-- ============================================================================
-- request_my_data_export: scope every exported dataset to the caller's active
-- tenant and record tenant_id in the export metadata.
-- ============================================================================
CREATE OR REPLACE FUNCTION public.request_my_data_export()
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $function$
DECLARE
  v_user_id UUID := auth.uid();
  v_tenant_id UUID;
  v_export_id UUID;
  v_existing_export_id UUID;
  v_profile_data JSONB;
  v_applications_data JSONB;
  v_connections_data JSONB;
  v_event_registrations_data JSONB;
  v_mentorships_data JSONB;
  v_groups_data JSONB;
  v_dm_messages_data JSONB;
  v_news_comments_data JSONB;
  v_support_tickets_data JSONB;
  v_sessions_history_data JSONB;
  v_giving_contributions_data JSONB;
  v_privacy_consents_data JSONB;
  v_full_export JSONB;
  v_file_path TEXT;
  v_file_size INTEGER;
BEGIN
  IF v_user_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not authenticated');
  END IF;

  v_tenant_id := public.current_tenant_id();
  IF v_tenant_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'No active tenant selected');
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM public.tenant_memberships
    WHERE user_id = v_user_id AND tenant_id = v_tenant_id AND is_active = true
  ) THEN
    RETURN jsonb_build_object('success', false, 'error', 'No active tenant membership');
  END IF;

  -- Check if user has a recent export (< 24 hours old)
  SELECT id INTO v_existing_export_id
  FROM public.user_data_exports
  WHERE user_id = v_user_id
    AND status = 'ready'
    AND requested_at > NOW() - INTERVAL '24 hours'
    AND expires_at > NOW()
  ORDER BY requested_at DESC
  LIMIT 1;

  IF v_existing_export_id IS NOT NULL THEN
    RETURN jsonb_build_object(
      'success', true,
      'export_id', v_existing_export_id,
      'status', 'ready',
      'message', 'A recent export is available. You can request a new one after 24 hours.',
      'existing', true
    );
  END IF;

  INSERT INTO public.user_data_exports (user_id, status)
  VALUES (v_user_id, 'processing')
  RETURNING id INTO v_export_id;

  -- Profile data
  SELECT jsonb_build_object(
    'id', p.id, 'email', u.email, 'full_name', p.full_name,
    'first_name', p.first_name, 'last_name', p.last_name,
    'batch', p.batch, 'department', p.department, 'location', p.location,
    'bio', p.bio, 'phone', p.phone, 'linkedin_url', p.linkedin_url,
    'twitter_url', p.twitter_url, 'website', p.website,
    'created_at', p.created_at, 'updated_at', p.updated_at,
    'role', p.role, 'approval_status', p.approval_status
  )
  INTO v_profile_data
  FROM public.profiles p
  JOIN auth.users u ON u.id = p.id
  WHERE p.id = v_user_id;

  -- Job applications
  SELECT COALESCE(jsonb_agg(jsonb_build_object(
    'id', ja.id, 'job_id', ja.job_id, 'status', ja.status,
    'created_at', ja.created_at, 'updated_at', ja.updated_at,
    'rejection_reason', ja.rejection_reason, 'job_title', j.title, 'company_name', j.company_name
  )), '[]'::jsonb)
  INTO v_applications_data
  FROM public.job_applications ja
  LEFT JOIN public.jobs j ON j.id = ja.job_id
  WHERE ja.applicant_id = v_user_id AND ja.tenant_id = v_tenant_id;

  -- Connections
  SELECT COALESCE(jsonb_agg(jsonb_build_object(
    'id', c.id, 'status', c.status, 'created_at', c.created_at,
    'direction', CASE WHEN c.requester_id = v_user_id THEN 'sent' ELSE 'received' END
  )), '[]'::jsonb)
  INTO v_connections_data
  FROM public.connections c
  WHERE (c.requester_id = v_user_id OR c.recipient_id = v_user_id)
    AND EXISTS (SELECT 1 FROM public.tenant_memberships tm WHERE tm.user_id = c.requester_id AND tm.tenant_id = v_tenant_id AND tm.is_active = true)
    AND EXISTS (SELECT 1 FROM public.tenant_memberships tm2 WHERE tm2.user_id = c.recipient_id AND tm2.tenant_id = v_tenant_id AND tm2.is_active = true);

  -- Event registrations
  SELECT COALESCE(jsonb_agg(jsonb_build_object(
    'id', ea.id, 'event_id', ea.event_id, 'status', ea.attendance_status,
    'event_title', e.title, 'event_date', e.start_date
  )), '[]'::jsonb)
  INTO v_event_registrations_data
  FROM public.event_attendees ea
  LEFT JOIN public.events e ON e.id = ea.event_id
  WHERE (ea.user_id = v_user_id OR ea.attendee_id = v_user_id) AND e.tenant_id = v_tenant_id;

  -- Mentorships
  SELECT COALESCE(jsonb_agg(jsonb_build_object(
    'id', mr.id, 'status', mr.status, 'request_message', mr.message,
    'created_at', mr.created_at,
    'role', CASE WHEN mr.mentor_id = v_user_id THEN 'mentor' ELSE 'mentee' END
  )), '[]'::jsonb)
  INTO v_mentorships_data
  FROM public.mentorship_requests mr
  WHERE (mr.mentor_id = v_user_id OR mr.mentee_id = v_user_id)
    AND EXISTS (SELECT 1 FROM public.tenant_memberships tm WHERE tm.user_id = mr.mentor_id AND tm.tenant_id = v_tenant_id AND tm.is_active = true)
    AND EXISTS (SELECT 1 FROM public.tenant_memberships tm2 WHERE tm2.user_id = mr.mentee_id AND tm2.tenant_id = v_tenant_id AND tm2.is_active = true);

  -- Group memberships
  SELECT COALESCE(jsonb_agg(jsonb_build_object(
    'group_id', gm.group_id, 'user_id', gm.user_id, 'role', gm.role,
    'joined_at', gm.joined_at, 'group_name', g.name
  )), '[]'::jsonb)
  INTO v_groups_data
  FROM public.group_members gm
  LEFT JOIN public.groups g ON g.id = gm.group_id
  WHERE gm.user_id = v_user_id AND gm.tenant_id = v_tenant_id AND g.tenant_id = v_tenant_id;

  -- DM messages (GDPR: include user's messages)
  BEGIN
    SELECT COALESCE(jsonb_agg(jsonb_build_object(
      'id', dm.id, 'thread_id', dm.thread_id, 'content', dm.content,
      'created_at', dm.created_at
    )), '[]'::jsonb)
    INTO v_dm_messages_data
    FROM public.dm_messages dm
    WHERE dm.sender_id = v_user_id
      AND EXISTS (SELECT 1 FROM public.tenant_memberships tm WHERE tm.user_id = dm.sender_id AND tm.tenant_id = v_tenant_id AND tm.is_active = true);
  EXCEPTION WHEN undefined_table OR undefined_column THEN
    v_dm_messages_data := '[]'::jsonb;
  END;

  -- News comments
  BEGIN
    SELECT COALESCE(jsonb_agg(jsonb_build_object(
      'id', nc.id, 'news_id', nc.news_id, 'content', nc.content,
      'created_at', nc.created_at
    )), '[]'::jsonb)
    INTO v_news_comments_data
    FROM public.news_comments nc
    WHERE nc.user_id = v_user_id
      AND EXISTS (SELECT 1 FROM public.tenant_memberships tm WHERE tm.user_id = nc.user_id AND tm.tenant_id = v_tenant_id AND tm.is_active = true);
  EXCEPTION WHEN undefined_table THEN
    v_news_comments_data := '[]'::jsonb;
  END;

  -- Support tickets
  BEGIN
    SELECT COALESCE(jsonb_agg(jsonb_build_object(
      'id', st.id, 'subject', st.subject, 'description', st.description,
      'status', st.status, 'created_at', st.created_at
    )), '[]'::jsonb)
    INTO v_support_tickets_data
    FROM public.support_tickets st
    WHERE st.user_id = v_user_id AND st.tenant_id = v_tenant_id;
  EXCEPTION WHEN undefined_table OR undefined_column THEN
    v_support_tickets_data := '[]'::jsonb;
  END;

  -- Session history
  BEGIN
    SELECT COALESCE(jsonb_agg(jsonb_build_object(
      'id', sh.id, 'scheduled_start_time', sh.scheduled_start_time,
      'duration_minutes', sh.duration_minutes, 'session_notes', sh.session_notes,
      'session_status', sh.session_status
    )), '[]'::jsonb)
    INTO v_sessions_history_data
    FROM public.sessions_history sh
    WHERE (sh.mentor_id = v_user_id OR sh.mentee_id = v_user_id)
      AND EXISTS (SELECT 1 FROM public.tenant_memberships tm WHERE tm.user_id = sh.mentor_id AND tm.tenant_id = v_tenant_id AND tm.is_active = true)
      AND EXISTS (SELECT 1 FROM public.tenant_memberships tm2 WHERE tm2.user_id = sh.mentee_id AND tm2.tenant_id = v_tenant_id AND tm2.is_active = true);
  EXCEPTION WHEN undefined_table THEN
    v_sessions_history_data := '[]'::jsonb;
  END;

  -- Alumni giving contributions
  BEGIN
    SELECT COALESCE(jsonb_agg(jsonb_build_object(
      'id', agc.id, 'amount', agc.amount, 'currency', agc.currency,
      'status', agc.status, 'is_anonymous', agc.is_anonymous,
      'contributor_note', agc.contributor_note, 'submitted_at', agc.submitted_at
    )), '[]'::jsonb)
    INTO v_giving_contributions_data
    FROM public.alumni_giving_contributions agc
    WHERE agc.contributor_id = v_user_id
      AND EXISTS (SELECT 1 FROM public.tenant_memberships tm WHERE tm.user_id = agc.contributor_id AND tm.tenant_id = v_tenant_id AND tm.is_active = true);
  EXCEPTION WHEN undefined_table OR undefined_column THEN
    v_giving_contributions_data := '[]'::jsonb;
  END;

  -- Privacy consents
  BEGIN
    SELECT COALESCE(jsonb_agg(jsonb_build_object(
      'id', pc.id, 'consent_type', pc.consent_type, 'granted', pc.granted,
      'consent_version', pc.consent_version, 'created_at', pc.created_at
    )), '[]'::jsonb)
    INTO v_privacy_consents_data
    FROM public.privacy_consents pc
    WHERE pc.user_id = v_user_id
      AND EXISTS (SELECT 1 FROM public.tenant_memberships tm WHERE tm.user_id = pc.user_id AND tm.tenant_id = v_tenant_id AND tm.is_active = true);
  EXCEPTION WHEN undefined_table THEN
    v_privacy_consents_data := '[]'::jsonb;
  END;

  -- Combine all data
  v_full_export := jsonb_build_object(
    'export_info', jsonb_build_object(
      'export_id', v_export_id, 'user_id', v_user_id, 'requested_at', NOW(),
      'platform', 'ForgeCircle Alumni Platform', 'version', '2.0',
      'legal_basis', 'GDPR Article 15 / DPDP Section 11',
      'tenant_id', v_tenant_id
    ),
    'profile', COALESCE(v_profile_data, '{}'::jsonb),
    'job_applications', v_applications_data,
    'connections', v_connections_data,
    'event_registrations', v_event_registrations_data,
    'mentorships', v_mentorships_data,
    'groups_memberships', v_groups_data,
    'dm_messages', v_dm_messages_data,
    'news_comments', v_news_comments_data,
    'support_tickets', v_support_tickets_data,
    'sessions_history', v_sessions_history_data,
    'alumni_giving_contributions', v_giving_contributions_data,
    'privacy_consents', v_privacy_consents_data,
    'export_schema', jsonb_build_object(
      'profile', 'User profile information',
      'job_applications', 'Jobs applied to and statuses',
      'connections', 'Connection requests',
      'event_registrations', 'Event registrations',
      'mentorships', 'Mentorship requests and relationships',
      'groups_memberships', 'Group memberships',
      'dm_messages', 'Direct messages sent by user',
      'news_comments', 'Comments on news articles',
      'support_tickets', 'Support tickets',
      'sessions_history', 'Mentorship session history',
      'alumni_giving_contributions', 'Alumni giving contributions',
      'privacy_consents', 'Privacy consent history'
    )
  );

  v_file_size := pg_column_size(v_full_export);
  v_file_path := v_user_id::text || '/' || v_export_id::text || '.json';

  UPDATE public.user_data_exports
  SET status = 'ready',
      file_path = v_file_path,
      file_size_bytes = v_file_size,
      completed_at = NOW(),
      expires_at = NOW() + INTERVAL '7 days',
      metadata = jsonb_build_object('data', v_full_export, 'download_url', '/api/exports/' || v_export_id, 'tenant_id', v_tenant_id)
  WHERE id = v_export_id;

  RETURN jsonb_build_object(
    'success', true, 'export_id', v_export_id, 'status', 'ready',
    'file_path', v_file_path, 'file_size_bytes', v_file_size,
    'expires_at', NOW() + INTERVAL '7 days',
    'download_url', '/api/exports/' || v_export_id,
    'message', 'Your data export is ready. Link expires in 7 days.'
  );
END;
$function$;

-- ============================================================================
-- execute_account_deletion: ensure the request being acted on belongs to the
-- caller's tenant (fc_tenant_visible) before selecting a target user.
-- ============================================================================
CREATE OR REPLACE FUNCTION public.execute_account_deletion(p_request_id uuid)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $function$
DECLARE
  v_user_id UUID;
  v_admin_id UUID := auth.uid();
  v_dummy_email TEXT;
  v_deleted_count INTEGER := 0;
BEGIN
  IF NOT public.is_platform_admin(v_admin_id) THEN
    RETURN jsonb_build_object('success', false, 'error', 'Forbidden');
  END IF;

  SELECT adr.user_id INTO v_user_id
  FROM public.account_deletion_requests adr
  JOIN public.profiles p ON p.id = adr.user_id
  WHERE adr.id = p_request_id AND adr.status = 'pending'
    AND public.fc_tenant_visible(p.tenant_id);

  IF v_user_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Request not found or not pending');
  END IF;

  -- Generate dummy email to preserve unique constraint
  v_dummy_email := 'deleted.' || v_user_id::text || '@anonymized.local';

  -- 1. Anonymize profile (preserve row for referential integrity + audit)
  UPDATE public.profiles
  SET
    first_name = 'Deleted',
    last_name = 'User',
    full_name = 'Deleted User',
    email = v_dummy_email,
    phone = NULL,
    bio = NULL,
    headline = NULL,
    location = NULL,
    avatar_url = NULL,
    linkedin_url = NULL,
    website = NULL,
    twitter_url = NULL,
    facebook_id = NULL,
    approval_status = 'rejected',
    is_approved = false,
    is_deleted = true,
    updated_at = now()
  WHERE id = v_user_id;
  v_deleted_count := v_deleted_count + 1;

  -- 2. Anonymize DM messages
  BEGIN
    UPDATE public.dm_messages SET content = '[deleted]' WHERE sender_id = v_user_id;
    v_deleted_count := v_deleted_count + 1;
  EXCEPTION WHEN undefined_table OR undefined_column THEN NULL;
  END;

  -- 3. Anonymize legacy messages
  BEGIN
    UPDATE public.messages SET content = '[deleted]' WHERE sender_id = v_user_id;
    v_deleted_count := v_deleted_count + 1;
  EXCEPTION WHEN undefined_table OR undefined_column THEN NULL;
  END;

  -- 4. Anonymize group posts
  BEGIN
    UPDATE public.group_posts SET content = '[deleted]' WHERE user_id = v_user_id;
    v_deleted_count := v_deleted_count + 1;
  EXCEPTION WHEN undefined_table OR undefined_column THEN NULL;
  END;

  -- 5. Anonymize group comments
  BEGIN
    UPDATE public.group_comments SET content = '[deleted]' WHERE user_id = v_user_id;
    v_deleted_count := v_deleted_count + 1;
  EXCEPTION WHEN undefined_table OR undefined_column THEN NULL;
  END;

  -- 6. Anonymize news comments
  BEGIN
    UPDATE public.news_comments SET content = '[deleted]' WHERE user_id = v_user_id;
    v_deleted_count := v_deleted_count + 1;
  EXCEPTION WHEN undefined_table OR undefined_column THEN NULL;
  END;

  -- 7. Anonymize job applications (cover letters, resume URLs)
  BEGIN
    UPDATE public.job_applications
    SET cover_letter = NULL, resume_url = NULL, updated_at = now()
    WHERE applicant_id = v_user_id;
    v_deleted_count := v_deleted_count + 1;
  EXCEPTION WHEN undefined_table OR undefined_column THEN NULL;
  END;

  -- 8. Anonymize mentorship requests (messages)
  BEGIN
    UPDATE public.mentorship_requests
    SET request_message = NULL, response_message = NULL, session_notes = NULL
    WHERE mentor_id = v_user_id OR mentee_id = v_user_id;
    v_deleted_count := v_deleted_count + 1;
  EXCEPTION WHEN undefined_table OR undefined_column THEN NULL;
  END;

  -- 9. Anonymize mentorship feedback
  BEGIN
    UPDATE public.mentorship_feedback SET comments = '[deleted]' WHERE submitted_by = v_user_id;
    v_deleted_count := v_deleted_count + 1;
  EXCEPTION WHEN undefined_table OR undefined_column THEN NULL;
  END;

  -- 10. Anonymize session feedback
  BEGIN
    UPDATE public.mentorship_session_feedback SET comments = '[deleted]' WHERE submitted_by = v_user_id;
    v_deleted_count := v_deleted_count + 1;
  EXCEPTION WHEN undefined_table OR undefined_column THEN NULL;
  END;

  -- 11. Anonymize sessions history (notes, feedback)
  BEGIN
    UPDATE public.sessions_history
    SET session_notes = NULL, mentor_feedback = NULL, mentee_feedback = NULL,
        mentor_feedback_topics = NULL, mentee_feedback_topics = NULL
    WHERE mentor_id = v_user_id OR mentee_id = v_user_id;
    v_deleted_count := v_deleted_count + 1;
  EXCEPTION WHEN undefined_table OR undefined_column THEN NULL;
  END;

  -- 12. Anonymize mentorship messages
  BEGIN
    UPDATE public.mentorship_messages SET message = '[deleted]' WHERE sender_id = v_user_id;
    v_deleted_count := v_deleted_count + 1;
  EXCEPTION WHEN undefined_table OR undefined_column THEN NULL;
  END;

  -- 13. Anonymize support tickets
  BEGIN
    UPDATE public.support_tickets
    SET description = '[deleted]', metadata = NULL
    WHERE user_id = v_user_id;
    v_deleted_count := v_deleted_count + 1;
  EXCEPTION WHEN undefined_table OR undefined_column THEN NULL;
  END;

  -- 14. Delete connections (hard delete — no PII value in keeping)
  BEGIN
    DELETE FROM public.connections WHERE requester_id = v_user_id OR recipient_id = v_user_id;
    v_deleted_count := v_deleted_count + 1;
  EXCEPTION WHEN undefined_table THEN NULL;
  END;

  -- 15. Delete group memberships
  BEGIN
    DELETE FROM public.group_members WHERE user_id = v_user_id;
    v_deleted_count := v_deleted_count + 1;
  EXCEPTION WHEN undefined_table THEN NULL;
  END;

  -- 16. Delete event attendees
  BEGIN
    DELETE FROM public.event_attendees WHERE user_id = v_user_id;
    v_deleted_count := v_deleted_count + 1;
  EXCEPTION WHEN undefined_table OR undefined_column THEN NULL;
  END;

  -- 17. Delete notifications
  BEGIN
    DELETE FROM public.notifications WHERE user_id = v_user_id;
    v_deleted_count := v_deleted_count + 1;
  EXCEPTION WHEN undefined_table THEN NULL;
  END;

  -- 18. Anonymize alumni giving contributions (keep financial records, remove PII)
  BEGIN
    UPDATE public.alumni_giving_contributions
    SET contributor_note = NULL, proof_reference = NULL, proof_upload_url = NULL
    WHERE contributor_id = v_user_id;
    v_deleted_count := v_deleted_count + 1;
  EXCEPTION WHEN undefined_table OR undefined_column THEN NULL;
  END;

  -- 19. Delete privacy consents (user withdrew all consent)
  BEGIN
    DELETE FROM public.privacy_consents WHERE user_id = v_user_id;
    v_deleted_count := v_deleted_count + 1;
  EXCEPTION WHEN undefined_table THEN NULL;
  END;

  -- 20. Delete cookie consent logs
  BEGIN
    DELETE FROM public.cookie_consent_logs WHERE user_id = v_user_id;
    v_deleted_count := v_deleted_count + 1;
  EXCEPTION WHEN undefined_table THEN NULL;
  END;

  -- 21. Anonymize activity events
  BEGIN
    DELETE FROM public.activity_events WHERE actor_id = v_user_id;
    v_deleted_count := v_deleted_count + 1;
  EXCEPTION WHEN undefined_table THEN NULL;
  END;

  -- 22. Anonymize mentorship goals notes
  BEGIN
    UPDATE public.mentorship_goals SET notes = NULL WHERE created_by = v_user_id;
    v_deleted_count := v_deleted_count + 1;
  EXCEPTION WHEN undefined_table OR undefined_column THEN NULL;
  END;

  -- 23. Anonymize mentorship progress notes
  BEGIN
    UPDATE public.mentorship_progress SET notes = NULL WHERE mentor_id = v_user_id OR mentee_id = v_user_id;
    v_deleted_count := v_deleted_count + 1;
  EXCEPTION WHEN undefined_table OR undefined_column THEN NULL;
  END;

  -- Mark request completed
  UPDATE public.account_deletion_requests
  SET status = 'completed', completed_at = now(), updated_at = now(), admin_id = v_admin_id
  WHERE id = p_request_id;

  -- Audit log
  BEGIN
    INSERT INTO public.audit_logs (actor_id, target_id, action, entity_type, details)
    VALUES (v_admin_id, v_user_id, 'account_deleted', 'profile',
            jsonb_build_object('request_id', p_request_id, 'method', 'gdpr_art_17', 'tables_anonymized', v_deleted_count));
  EXCEPTION WHEN undefined_table THEN NULL;
  END;

  RETURN jsonb_build_object(
    'success', true,
    'message', 'Account anonymized successfully',
    'tables_anonymized', v_deleted_count,
    'method', 'GDPR Article 17 + DPDP Section 12'
  );
END;
$function$;

-- ============================================================================
-- purge_user_data: add a tenant guard so admin callers cannot purge a user
-- outside their current tenant. Service-role callers bypass the tenant check.
-- ============================================================================

-- Helper: tolerate missing or schema-drifted tables/columns during purge.
-- Intentionally SECURITY DEFINER so the purge owner can delete user data.
CREATE OR REPLACE FUNCTION public._safe_delete_user_where(p_table text, p_where text, p_uid uuid)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $helper$
BEGIN
  EXECUTE format('DELETE FROM %I WHERE %s', p_table, p_where) USING p_uid;
EXCEPTION
  WHEN undefined_table OR undefined_column THEN NULL;
END;
$helper$;

CREATE OR REPLACE FUNCTION public.purge_user_data(uid uuid)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $function$
DECLARE
  v_jwt_role text;
  v_is_service_role boolean;
BEGIN
  PERFORM public.require_admin_or_service_role();

  v_jwt_role := COALESCE((NULLIF(current_setting('request.jwt.claims', true), '')::jsonb)->>'role', '');
  v_is_service_role := v_jwt_role IN ('service_role', 'supabase_admin');

  IF NOT v_is_service_role THEN
    IF NOT public.is_platform_admin() AND NOT EXISTS (
      SELECT 1 FROM public.tenant_memberships
      WHERE user_id = uid AND tenant_id = public.current_tenant_id() AND is_active = true
    ) THEN
      RAISE EXCEPTION 'Not authorized: target user is not in the current tenant' USING ERRCODE = '42501';
    END IF;
  END IF;

  -- Support tickets
  PERFORM public._safe_delete_user_where('support_ticket_messages', 'sender_id = $1', uid);
  PERFORM public._safe_delete_user_where('support_ticket_status_history', 'changed_by = $1', uid);
  PERFORM public._safe_delete_user_where('support_tickets', 'user_id = $1', uid);

  -- Support articles and feedback
  PERFORM public._safe_delete_user_where('support_article_feedback', 'user_id = $1', uid);
  PERFORM public._safe_delete_user_where('support_search_logs', 'user_id = $1', uid);

  -- Messaging & groups
  PERFORM public._safe_delete_user_where('messages', 'sender_id = $1 OR recipient_id = $1', uid);
  PERFORM public._safe_delete_user_where('conversation_participants', 'user_id = $1', uid);
  PERFORM public._safe_delete_user_where('conversation_members', 'user_id = $1', uid);
  PERFORM public._safe_delete_user_where('dm_messages', 'sender_id = $1', uid);
  PERFORM public._safe_delete_user_where('dm_participants', 'user_id = $1', uid);
  PERFORM public._safe_delete_user_where('connections', 'requester_id = $1 OR recipient_id = $1', uid);
  PERFORM public._safe_delete_user_where('group_members', 'user_id = $1', uid);
  PERFORM public._safe_delete_user_where('group_memberships', 'user_id = $1', uid);
  PERFORM public._safe_delete_user_where('group_posts', 'user_id = $1', uid);
  PERFORM public._safe_delete_user_where('group_comments', 'author_id = $1', uid);
  PERFORM public._safe_delete_user_where('group_poll_votes', 'user_id = $1', uid);
  PERFORM public._safe_delete_user_where('group_post_reactions', 'user_id = $1', uid);

  -- Events
  PERFORM public._safe_delete_user_where('event_attendees', 'user_id = $1', uid);
  PERFORM public._safe_delete_user_where('event_feedback', 'user_id = $1', uid);
  PERFORM public._safe_delete_user_where('event_rsvps', 'user_id = $1', uid);
  PERFORM public._safe_delete_user_where('event_payment_records', 'user_id = $1', uid);

  -- Jobs
  PERFORM public._safe_delete_user_where('job_applications', 'applicant_id = $1', uid);
  PERFORM public._safe_delete_user_where('job_bookmarks', 'user_id = $1', uid);
  PERFORM public._safe_delete_user_where('job_alerts', 'user_id = $1', uid);

  -- Mentorship
  PERFORM public._safe_delete_user_where('mentorship_requests', 'mentee_id = $1 OR mentor_id = $1', uid);
  PERFORM public._safe_delete_user_where('mentorship_relationships', 'mentee_id = $1 OR mentor_id = $1', uid);
  PERFORM public._safe_delete_user_where('mentors', 'user_id = $1', uid);
  PERFORM public._safe_delete_user_where('mentees', 'user_id = $1', uid);
  PERFORM public._safe_delete_user_where('mentor_profiles', 'user_id = $1', uid);
  PERFORM public._safe_delete_user_where('mentee_profiles', 'user_id = $1', uid);
  PERFORM public._safe_delete_user_where('mentor_calendar_auth', 'mentor_id = $1', uid);
  PERFORM public._safe_delete_user_where('mentorship_plans', 'mentor_id = $1 OR mentee_id = $1', uid);
  PERFORM public._safe_delete_user_where('mentorship_rate_limits', 'user_id = $1', uid);

  -- Resumes/notifications
  PERFORM public._safe_delete_user_where('user_resumes', 'user_id = $1', uid);
  PERFORM public._safe_delete_user_where('notifications', 'profile_id = $1', uid);
  PERFORM public._safe_delete_user_where('notification_preferences', 'user_id = $1', uid);

  -- Privacy & consent
  PERFORM public._safe_delete_user_where('cookie_consent_logs', 'user_id = $1', uid);
  PERFORM public._safe_delete_user_where('email_preferences', 'user_id = $1', uid);
  PERFORM public._safe_delete_user_where('email_suppression', 'user_id = $1', uid);
  PERFORM public._safe_delete_user_where('email_consent_audit', 'user_id = $1', uid);
  PERFORM public._safe_delete_user_where('data_subject_requests', 'user_id = $1', uid);
  PERFORM public._safe_delete_user_where('user_data_exports', 'user_id = $1', uid);

  -- Activity & audit logs
  PERFORM public._safe_delete_user_where('user_activity_logs', 'user_id = $1', uid);
  PERFORM public._safe_delete_user_where('activity_log', 'user_id = $1', uid);
  PERFORM public._safe_delete_user_where('dashboard_preferences', 'user_id = $1', uid);
  PERFORM public._safe_delete_user_where('dashboard_rate_limits', 'user_id = $1', uid);
  PERFORM public._safe_delete_user_where('user_rate_limits', 'user_id = $1', uid);
  PERFORM public._safe_delete_user_where('user_feedback', 'user_id = $1', uid);

  -- Company team memberships
  PERFORM public._safe_delete_user_where('company_team_members', 'user_id = $1', uid);

  -- Education history
  PERFORM public._safe_delete_user_where('education_history', 'user_id = $1', uid);

  -- AI usage logs
  PERFORM public._safe_delete_user_where('ai_usage_logs', 'user_id = $1', uid);

  -- Application insights
  PERFORM public._safe_delete_user_where('application_insights', 'user_id = $1', uid);

  -- Avatar upload log
  PERFORM public._safe_delete_user_where('avatar_upload_log', 'user_id = $1', uid);

  -- Blocked user actions log
  PERFORM public._safe_delete_user_where('blocked_user_actions_log', 'user_id = $1', uid);

  -- Alert transition suggestions
  PERFORM public._safe_delete_user_where('alert_transition_suggestions', 'user_id = $1', uid);

  -- Account deletion requests
  PERFORM public._safe_delete_user_where('account_deletion_requests', 'user_id = $1', uid);

  -- NOTE: Profile is NOT deleted here. Use hard_delete_user() for full deletion.
  -- Mark profile as data-purged instead.
  -- is_data_purged is a privileged/admin-only column, so it is intentionally
  -- excluded here. The purged state is implicit in the deleted user data.
  UPDATE public.profiles
  SET onboarding_completed_at = NULL,
      onboarding_skipped = false
  WHERE id = uid;
END;
$function$;

-- Revoke anon/PUBLIC execute on all SECURITY DEFINER functions added or
-- modified by this migration (P22-prevention: default grants leak to anon).
REVOKE EXECUTE ON FUNCTION public._safe_delete_user_where(text, text, uuid) FROM anon, PUBLIC;
REVOKE EXECUTE ON FUNCTION public.purge_user_data(uuid) FROM anon, PUBLIC;
REVOKE EXECUTE ON FUNCTION public.request_my_data_export() FROM anon, PUBLIC;
REVOKE EXECUTE ON FUNCTION public.execute_approved_export(uuid) FROM anon, PUBLIC;
REVOKE EXECUTE ON FUNCTION public.execute_account_deletion(uuid) FROM anon, PUBLIC;

COMMIT;
