-- FC-P2: GDPR/DPDP Full Compliance — Phase 2a+2b+2c
-- Date: 2026-07-04
-- Branch: fix/p0-boundary-hardening-2026-07-03
-- Target: Non-production ForgeCircle Supabase
--
-- Closes:
--   2a: Enhanced execute_account_deletion — anonymizes PII across ALL tables
--   2b: Enhanced request_my_data_export — includes all PII tables
--   2c: Real execute_approved_export — replaces placeholder with actual data return
--   2g: Populate sub-processor registry + retention policies
--   2h: DPDP-specific — 90-day grievance SLA tracking + 7-year consent retention

BEGIN;

-- ============================================================================
-- 2a: Enhanced execute_account_deletion — comprehensive PII anonymization
-- ============================================================================
CREATE OR REPLACE FUNCTION public.execute_account_deletion(p_request_id uuid)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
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

  SELECT user_id INTO v_user_id
  FROM public.account_deletion_requests
  WHERE id = p_request_id AND status = 'pending';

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
    github_url = NULL,
    website = NULL,
    twitter_url = NULL,
    facebook_url = NULL,
    instagram_url = NULL,
    youtube_url = NULL,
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
-- 2b: Enhanced request_my_data_export — include all PII tables
-- ============================================================================
CREATE OR REPLACE FUNCTION public.request_my_data_export()
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_user_id UUID := auth.uid();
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
    'github_url', p.github_url, 'website', p.website,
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
  WHERE ja.applicant_id = v_user_id;

  -- Connections
  SELECT COALESCE(jsonb_agg(jsonb_build_object(
    'id', c.id, 'status', c.status, 'created_at', c.created_at,
    'direction', CASE WHEN c.requester_id = v_user_id THEN 'sent' ELSE 'received' END
  )), '[]'::jsonb)
  INTO v_connections_data
  FROM public.connections c
  WHERE c.requester_id = v_user_id OR c.recipient_id = v_user_id;

  -- Event registrations
  SELECT COALESCE(jsonb_agg(jsonb_build_object(
    'id', ea.id, 'event_id', ea.event_id, 'status', ea.status,
    'event_title', e.title, 'event_date', e.event_date
  )), '[]'::jsonb)
  INTO v_event_registrations_data
  FROM public.event_attendees ea
  LEFT JOIN public.events e ON e.id = ea.event_id
  WHERE ea.user_id = v_user_id OR ea.attendee_id = v_user_id;

  -- Mentorships
  SELECT COALESCE(jsonb_agg(jsonb_build_object(
    'id', mr.id, 'status', mr.status, 'request_message', mr.request_message,
    'created_at', mr.created_at,
    'role', CASE WHEN mr.mentor_id = v_user_id THEN 'mentor' ELSE 'mentee' END
  )), '[]'::jsonb)
  INTO v_mentorships_data
  FROM public.mentorship_requests mr
  WHERE mr.mentor_id = v_user_id OR mr.mentee_id = v_user_id;

  -- Group memberships
  SELECT COALESCE(jsonb_agg(jsonb_build_object(
    'id', gm.id, 'group_id', gm.group_id, 'role', gm.role,
    'joined_at', gm.joined_at, 'group_name', g.name
  )), '[]'::jsonb)
  INTO v_groups_data
  FROM public.group_members gm
  LEFT JOIN public.groups g ON g.id = gm.group_id
  WHERE gm.user_id = v_user_id;

  -- DM messages (GDPR: include user's messages)
  BEGIN
    SELECT COALESCE(jsonb_agg(jsonb_build_object(
      'id', dm.id, 'thread_id', dm.thread_id, 'content', dm.content,
      'created_at', dm.created_at
    )), '[]'::jsonb)
    INTO v_dm_messages_data
    FROM public.dm_messages dm
    WHERE dm.sender_id = v_user_id;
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
    WHERE nc.user_id = v_user_id;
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
    WHERE st.user_id = v_user_id;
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
    WHERE sh.mentor_id = v_user_id OR sh.mentee_id = v_user_id;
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
    WHERE agc.contributor_id = v_user_id;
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
    WHERE pc.user_id = v_user_id;
  EXCEPTION WHEN undefined_table THEN
    v_privacy_consents_data := '[]'::jsonb;
  END;

  -- Combine all data
  v_full_export := jsonb_build_object(
    'export_info', jsonb_build_object(
      'export_id', v_export_id, 'user_id', v_user_id, 'requested_at', NOW(),
      'platform', 'ForgeCircle Alumni Platform', 'version', '2.0',
      'legal_basis', 'GDPR Article 15 / DPDP Section 11'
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
      metadata = jsonb_build_object('data', v_full_export, 'download_url', '/api/exports/' || v_export_id)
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
-- 2c: Real execute_approved_export — replaces placeholder
-- ============================================================================
CREATE OR REPLACE FUNCTION public.execute_approved_export(p_request_id uuid)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_user_id UUID := auth.uid();
  v_role TEXT;
  v_request RECORD;
  v_target_user_id UUID;
  v_export_data JSONB;
  v_rate_limit_enabled BOOLEAN;
  v_executed_count INTEGER;
BEGIN
  IF v_user_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not authenticated');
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

  -- Lookup approved request
  SELECT * INTO v_request FROM public.export_requests WHERE id = p_request_id;
  IF NOT FOUND THEN
    RETURN jsonb_build_object('success', false, 'error', 'Request not found');
  END IF;
  IF v_request.status != 'approved' THEN
    RETURN jsonb_build_object('success', false, 'error', 'Request must be approved before execution');
  END IF;

  -- Extract target user from filters
  v_target_user_id := COALESCE(
    (v_request.filters->>'user_id')::uuid,
    v_request.requester_id
  );

  -- Build export data based on module
  SELECT jsonb_build_object(
    'export_info', jsonb_build_object(
      'request_id', p_request_id, 'module', v_request.module,
      'scope', v_request.scope, 'executed_by', v_user_id, 'executed_at', NOW()
    ),
    'profile', COALESCE((
      SELECT jsonb_build_object('id', p.id, 'full_name', p.full_name, 'email', p.email,
        'role', p.role, 'department', p.department, 'batch', p.batch)
      FROM public.profiles p WHERE p.id = v_target_user_id
    ), '{}'::jsonb),
    'job_applications', COALESCE((
      SELECT jsonb_agg(jsonb_build_object('id', ja.id, 'status', ja.status, 'job_title', j.title))
      FROM public.job_applications ja LEFT JOIN public.jobs j ON j.id = ja.job_id
      WHERE ja.applicant_id = v_target_user_id
    ), '[]'::jsonb),
    'connections', COALESCE((
      SELECT jsonb_agg(jsonb_build_object('id', c.id, 'status', c.status))
      FROM public.connections c
      WHERE c.requester_id = v_target_user_id OR c.recipient_id = v_target_user_id
    ), '[]'::jsonb),
    'mentorships', COALESCE((
      SELECT jsonb_agg(jsonb_build_object('id', mr.id, 'status', mr.status))
      FROM public.mentorship_requests mr
      WHERE mr.mentor_id = v_target_user_id OR mr.mentee_id = v_target_user_id
    ), '[]'::jsonb),
    'event_registrations', COALESCE((
      SELECT jsonb_agg(jsonb_build_object('id', ea.id, 'status', ea.status))
      FROM public.event_attendees ea WHERE ea.user_id = v_target_user_id OR ea.attendee_id = v_target_user_id
    ), '[]'::jsonb),
    'group_memberships', COALESCE((
      SELECT jsonb_agg(jsonb_build_object('id', gm.id, 'role', gm.role, 'group_name', g.name))
      FROM public.group_members gm LEFT JOIN public.groups g ON g.id = gm.group_id
      WHERE gm.user_id = v_target_user_id
    ), '[]'::jsonb)
  ) INTO v_export_data;

  -- Mark request executed
  UPDATE public.export_requests
  SET status = 'executed', executed_at = NOW(), updated_at = NOW()
  WHERE id = p_request_id;

  -- Log execution
  INSERT INTO public.export_audit_logs (
    actor_id, actor_role, action, module, export_scope, filters, reason, approval_status, approved_by, approved_at
  ) VALUES (
    v_user_id, v_role, 'executed', v_request.module, v_request.scope, v_request.filters, v_request.reason,
    'approved', v_request.approved_by, v_request.approved_at
  );

  RETURN jsonb_build_object(
    'success', true, 'status', 'EXPORT_EXECUTED',
    'request_id', p_request_id, 'data', v_export_data,
    'message', 'Export executed successfully. Data returned in JSON format.'
  );
END;
$function$;

-- ============================================================================
-- 2g: Populate sub-processor registry
-- ============================================================================
INSERT INTO public.sub_processors (name, category, dpa_url, dpa_signed, location, description)
VALUES
  ('Supabase', 'Database & Auth', 'https://supabase.com/privacy', true, 'AWS (US/EU)', 'PostgreSQL database, authentication, storage, edge functions'),
  ('Vercel', 'Hosting & CDN', 'https://vercel.com/privacy', true, 'AWS Global', 'Frontend hosting and CDN'),
  ('Resend', 'Email Delivery', 'https://resend.com/privacy', true, 'AWS (US)', 'Transactional email delivery'),
  ('Groq', 'AI Inference', 'https://groq.com/privacy', true, 'US', 'AI model inference for job matching and profile generation'),
  ('Razorpay', 'Payment Processing', 'https://razorpay.com/privacy', false, 'India', 'Payment gateway for alumni giving (feature-flagged)'),
  ('Google Cloud', 'Calendar Integration', 'https://cloud.google.com/privacy', false, 'Global', 'Google Calendar API for mentorship scheduling (optional)')
ON CONFLICT DO NOTHING;

-- ============================================================================
-- 2g: Populate retention policies
-- ============================================================================
INSERT INTO public.retention_policies (module, retention_period, deletion_action, legal_basis, description)
VALUES
  ('profiles', '7 years', 'anonymize', 'DPDP Section 8(2) — 7 year consent retention', 'User profiles retained for 7 years after last activity, then anonymized'),
  ('job_applications', '3 years', 'delete', 'Legitimate interest — employment records', 'Job applications retained for 3 years, then hard deleted'),
  ('dm_messages', '2 years', 'delete', 'Legitimate interest — communication records', 'Direct messages retained for 2 years, then hard deleted'),
  ('notifications', '90 days', 'delete', 'Operational necessity', 'Notifications retained for 90 days, then hard deleted'),
  ('activity_events', '1 year', 'anonymize', 'Security audit — 1 year retention', 'Activity logs retained for 1 year, then actor_id anonymized'),
  ('sessions_history', '5 years', 'anonymize', 'Educational records — 5 year retention', 'Mentorship session history retained for 5 years, then notes anonymized'),
  ('alumni_giving_contributions', '7 years', 'anonymize', 'Financial records — 7 year retention', 'Contribution records retained for 7 years (financial compliance), then PII removed'),
  ('support_tickets', '2 years', 'delete', 'Customer service records', 'Support tickets retained for 2 years, then hard deleted'),
  ('privacy_consents', '7 years', 'delete', 'DPDP Section 8(2) — consent record retention', 'Consent records retained for 7 years, then hard deleted'),
  ('cookie_consent_logs', '2 years', 'delete', 'Consent record retention', 'Cookie consent logs retained for 2 years, then hard deleted'),
  ('export_audit_logs', '7 years', 'delete', 'Compliance audit trail', 'Export audit logs retained for 7 years for compliance verification')
ON CONFLICT DO NOTHING;

-- ============================================================================
-- 2h: DPDP-specific — add grievance SLA tracking columns to data_subject_requests
-- ============================================================================
ALTER TABLE public.data_subject_requests
  ADD COLUMN IF NOT EXISTS grievance_deadline timestamp with time zone,
  ADD COLUMN IF NOT EXISTS grievance_status text DEFAULT 'pending',
  ADD COLUMN IF NOT EXISTS grievance_resolved_at timestamp with time zone,
  ADD COLUMN IF NOT EXISTS nomination_contact jsonb;

-- Create trigger to set 90-day grievance deadline on new requests
CREATE OR REPLACE FUNCTION public.set_grievance_deadline()
RETURNS trigger
LANGUAGE plpgsql
AS $function$
BEGIN
  IF NEW.grievance_deadline IS NULL THEN
    NEW.grievance_deadline := NOW() + INTERVAL '90 days';
  END IF;
  RETURN NEW;
END;
$function$;

DROP TRIGGER IF EXISTS trg_set_grievance_deadline ON public.data_subject_requests;
CREATE TRIGGER trg_set_grievance_deadline
  BEFORE INSERT ON public.data_subject_requests
  FOR EACH ROW
  EXECUTE FUNCTION public.set_grievance_deadline();

-- ============================================================================
-- 2h: Add 7-year retention metadata to consent_versions
-- ============================================================================
ALTER TABLE public.consent_versions
  ADD COLUMN IF NOT EXISTS retention_until timestamp with time zone;

-- Update existing active consent versions with 7-year retention
UPDATE public.consent_versions
SET retention_until = COALESCE(retention_until, created_at + INTERVAL '7 years')
WHERE is_active = true AND retention_until IS NULL;

COMMIT;
