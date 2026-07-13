-- Migration: Add feature flags for the unified reports/warnings lifecycle.
-- Date: 2026-07-15
-- Scope: Insert new feature flags, add is_feature_enabled helper, and gate
--         report/warning RPCs behind the new flags.
-- Roll-forward only; rollback is a separate artifact if needed.

-- ---------------------------------------------------------------------------
-- 1. Insert feature flags (default ON to preserve existing behavior)
-- ---------------------------------------------------------------------------
INSERT INTO public.feature_flags (key, enabled)
VALUES
  ('content_reports_enabled', true),
  ('user_warnings_enabled', true),
  ('support_assistant_enabled', true)
ON CONFLICT (key) DO NOTHING;

-- ---------------------------------------------------------------------------
-- 2. Helper: safely check a feature flag (missing row = false)
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.is_feature_enabled(p_key TEXT) RETURNS BOOLEAN
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = 'public', 'pg_temp'
AS $$
  SELECT COALESCE(enabled, false) FROM public.feature_flags WHERE key = p_key;
$$;

REVOKE EXECUTE ON FUNCTION public.is_feature_enabled(TEXT) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.is_feature_enabled(TEXT) TO authenticated, service_role;

-- ---------------------------------------------------------------------------
-- 3. Gate report/warning RPCs
-- ---------------------------------------------------------------------------

CREATE OR REPLACE FUNCTION public.create_report(
  p_source TEXT,
  p_target_user_id UUID,
  p_reason TEXT,
  p_details TEXT DEFAULT NULL,
  p_dm_message_id UUID DEFAULT NULL,
  p_group_post_id UUID DEFAULT NULL,
  p_group_id UUID DEFAULT NULL,
  p_screenshot_path TEXT DEFAULT NULL
) RETURNS UUID
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = 'public', 'pg_temp'
AS $$
DECLARE
  v_reporter_id UUID := auth.uid();
  v_report_id UUID;
  v_msg_sender UUID;
  v_post_author UUID;
  v_thread_id UUID;
  v_group_admin RECORD;
BEGIN
  IF NOT public.is_feature_enabled('content_reports_enabled') THEN
    RAISE EXCEPTION 'Content reporting is currently disabled' USING ERRCODE = '42501';
  END IF;

  IF v_reporter_id IS NULL THEN RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000'; END IF;
  IF NOT public.fc_is_fully_approved(v_reporter_id) THEN RAISE EXCEPTION 'Your account must be approved before you can report content.'; END IF;
  IF public.is_user_blocked(v_reporter_id) THEN RAISE EXCEPTION 'Your account is blocked and cannot report content.'; END IF;
  IF public.is_user_warned(v_reporter_id) THEN RAISE EXCEPTION 'Your account is currently warned and cannot report content.'; END IF;
  IF p_reason IS NULL OR length(trim(p_reason)) = 0 THEN RAISE EXCEPTION 'Reason is required'; END IF;
  IF p_target_user_id = v_reporter_id THEN RAISE EXCEPTION 'You cannot report yourself'; END IF;

  IF p_source = 'dm' THEN
    IF p_dm_message_id IS NULL THEN RAISE EXCEPTION 'dm_message_id is required for dm reports'; END IF;
    SELECT sender_id, thread_id INTO v_msg_sender, v_thread_id FROM public.dm_messages WHERE id = p_dm_message_id;
    IF v_thread_id IS NULL THEN RAISE EXCEPTION 'Message not found'; END IF;
    IF NOT EXISTS (SELECT 1 FROM public.dm_threads WHERE id = v_thread_id AND (user_a = v_reporter_id OR user_b = v_reporter_id)) THEN
      RAISE EXCEPTION 'You can only report messages in conversations you participate in';
    END IF;
    IF p_target_user_id <> v_msg_sender THEN RAISE EXCEPTION 'Target user must be the message sender'; END IF;
  ELSIF p_source = 'group_post' THEN
    IF p_group_post_id IS NULL THEN RAISE EXCEPTION 'group_post_id is required for group_post reports'; END IF;
    IF p_group_id IS NULL THEN RAISE EXCEPTION 'group_id is required for group_post reports'; END IF;
    SELECT user_id INTO v_post_author FROM public.group_posts WHERE id = p_group_post_id;
    IF v_post_author IS NULL THEN RAISE EXCEPTION 'Post not found'; END IF;
    IF NOT public.is_member_of_group(p_group_id, v_reporter_id) THEN RAISE EXCEPTION 'You can only report posts in groups you belong to'; END IF;
    IF p_target_user_id <> v_post_author THEN RAISE EXCEPTION 'Target user must be the post author'; END IF;
  ELSIF p_source = 'profile' THEN
    IF NOT EXISTS (SELECT 1 FROM public.profiles WHERE id = p_target_user_id) THEN RAISE EXCEPTION 'Target user not found'; END IF;
    IF p_dm_message_id IS NOT NULL OR p_group_post_id IS NOT NULL THEN RAISE EXCEPTION 'Profile reports should not include content IDs'; END IF;
  ELSE
    RAISE EXCEPTION 'Invalid source. Must be one of: dm, group_post, profile';
  END IF;

  IF p_source = 'dm' AND EXISTS (SELECT 1 FROM public.reports WHERE dm_message_id = p_dm_message_id AND reporter_id = v_reporter_id AND status = 'open') THEN
    RAISE EXCEPTION 'You have already reported this message';
  END IF;
  IF p_source = 'group_post' AND EXISTS (SELECT 1 FROM public.reports WHERE group_post_id = p_group_post_id AND reporter_id = v_reporter_id AND status = 'open') THEN
    RAISE EXCEPTION 'You have already reported this post';
  END IF;
  IF p_source = 'profile' AND EXISTS (SELECT 1 FROM public.reports WHERE target_user_id = p_target_user_id AND source = 'profile' AND reporter_id = v_reporter_id AND status = 'open') THEN
    RAISE EXCEPTION 'You have already reported this user';
  END IF;

  INSERT INTO public.reports (reporter_id, target_user_id, dm_message_id, group_post_id, source, group_id, reason, details, screenshot_path)
  VALUES (v_reporter_id, p_target_user_id, p_dm_message_id, p_group_post_id, p_source, p_group_id, p_reason, p_details, p_screenshot_path)
  RETURNING id INTO v_report_id;

  INSERT INTO public.notifications (recipient_id, type, type_enum, module, title, body, message, metadata)
  SELECT p.id, 'moderation_reported', 'moderation_reported'::public.notification_type_enum, 'moderation'::public.notification_module,
    'New content report', 'A ' || p_source || ' was reported for: ' || p_reason, 'A ' || p_source || ' was reported for: ' || p_reason,
    jsonb_build_object('report_id', v_report_id, 'source', p_source, 'reason', p_reason)
  FROM public.profiles p WHERE p.role IN ('admin', 'super_admin') AND p.is_active = true AND COALESCE(p.is_deleted, false) = false;

  IF p_source = 'group_post' AND p_group_id IS NOT NULL THEN
    FOR v_group_admin IN
      SELECT gm.user_id FROM public.group_members gm
      WHERE gm.group_id = p_group_id AND gm.role IN ('admin', 'moderator') AND (gm.status = 'active' OR gm.status IS NULL)
    LOOP
      IF NOT EXISTS (SELECT 1 FROM public.profiles WHERE id = v_group_admin.user_id AND role IN ('admin', 'super_admin')) THEN
        INSERT INTO public.notifications (recipient_id, type, type_enum, module, title, body, message, metadata)
        VALUES (v_group_admin.user_id, 'moderation_reported', 'moderation_reported'::public.notification_type_enum, 'moderation'::public.notification_module,
          'Report in your group', 'A post in your group was reported for: ' || p_reason, 'A post in your group was reported for: ' || p_reason,
          jsonb_build_object('report_id', v_report_id, 'source', p_source, 'group_id', p_group_id, 'reason', p_reason));
      END IF;
    END LOOP;
  END IF;

  RETURN v_report_id;
END;
$$;

REVOKE EXECUTE ON FUNCTION public.create_report(TEXT, UUID, TEXT, TEXT, UUID, UUID, UUID, TEXT) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.create_report(TEXT, UUID, TEXT, TEXT, UUID, UUID, UUID, TEXT) TO authenticated, service_role;

CREATE OR REPLACE FUNCTION public.admin_list_reports(
  p_status TEXT DEFAULT NULL,
  p_source TEXT DEFAULT NULL,
  p_group_id UUID DEFAULT NULL,
  p_target_user_id UUID DEFAULT NULL,
  p_limit INT DEFAULT 50,
  p_offset INT DEFAULT 0
) RETURNS TABLE (
  id UUID,
  reporter_id UUID,
  target_user_id UUID,
  reporter_name TEXT,
  target_name TEXT,
  dm_message_id UUID,
  group_post_id UUID,
  source TEXT,
  group_id UUID,
  group_name TEXT,
  reason TEXT,
  details TEXT,
  status TEXT,
  resolution TEXT,
  resolved_by UUID,
  resolution_notes TEXT,
  resolved_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ
)
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = 'public', 'pg_temp'
AS $$
DECLARE
  v_admin_id UUID := auth.uid();
  v_is_platform_admin BOOLEAN;
BEGIN
  IF NOT public.is_feature_enabled('content_reports_enabled') THEN
    RAISE EXCEPTION 'Content reporting is currently disabled' USING ERRCODE = '42501';
  END IF;

  IF v_admin_id IS NULL THEN RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000'; END IF;
  v_is_platform_admin := public.is_platform_admin(v_admin_id);

  RETURN QUERY
  SELECT
    r.id, r.reporter_id, r.target_user_id,
    rp.full_name AS reporter_name,
    tp.full_name AS target_name,
    r.dm_message_id, r.group_post_id,
    r.source, r.group_id,
    g.name AS group_name,
    r.reason, r.details, r.status, r.resolution,
    r.resolved_by, r.resolution_notes, r.resolved_at,
    r.created_at
  FROM public.reports r
  LEFT JOIN public.profiles rp ON rp.id = r.reporter_id
  LEFT JOIN public.profiles tp ON tp.id = r.target_user_id
  LEFT JOIN public.groups g ON g.id = r.group_id
  WHERE
    (v_is_platform_admin OR (r.group_id IS NOT NULL AND public.can_manage_group(r.group_id, v_admin_id)))
    AND (p_status IS NULL OR r.status = p_status)
    AND (p_source IS NULL OR r.source = p_source)
    AND (p_group_id IS NULL OR r.group_id = p_group_id)
    AND (p_target_user_id IS NULL OR r.target_user_id = p_target_user_id)
  ORDER BY r.created_at DESC
  LIMIT LEAST(p_limit, 200) OFFSET p_offset;
END;
$$;

REVOKE EXECUTE ON FUNCTION public.admin_list_reports(TEXT, TEXT, UUID, UUID, INT, INT) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.admin_list_reports(TEXT, TEXT, UUID, UUID, INT, INT) TO authenticated, service_role;

CREATE OR REPLACE FUNCTION public.admin_resolve_report(
  p_report_id UUID,
  p_resolution TEXT,
  p_notes TEXT DEFAULT NULL
) RETURNS VOID
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = 'public', 'pg_temp'
AS $$
DECLARE
  v_admin_id UUID := auth.uid();
  v_is_platform_admin BOOLEAN;
  v_report RECORD;
  v_can_resolve BOOLEAN := false;
BEGIN
  IF NOT public.is_feature_enabled('content_reports_enabled') THEN
    RAISE EXCEPTION 'Content reporting is currently disabled' USING ERRCODE = '42501';
  END IF;

  IF v_admin_id IS NULL THEN RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000'; END IF;
  IF p_resolution NOT IN ('warning', 'blocked', 'dismissed') THEN RAISE EXCEPTION 'Invalid resolution. Must be: warning, blocked, or dismissed'; END IF;

  SELECT * INTO v_report FROM public.reports WHERE id = p_report_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'Report not found'; END IF;

  v_is_platform_admin := public.is_platform_admin(v_admin_id);
  IF v_is_platform_admin THEN
    v_can_resolve := true;
  ELSIF v_report.group_id IS NOT NULL THEN
    v_can_resolve := public.can_manage_group(v_report.group_id, v_admin_id);
  END IF;

  IF NOT v_can_resolve THEN RAISE EXCEPTION 'You do not have permission to resolve this report' USING ERRCODE = '42501'; END IF;

  UPDATE public.reports
  SET status = CASE WHEN p_resolution = 'dismissed' THEN 'dismissed' ELSE 'actioned' END,
      resolution = p_resolution, resolved_by = v_admin_id, resolution_notes = p_notes, resolved_at = NOW(), updated_at = NOW()
  WHERE id = p_report_id;

  INSERT INTO public.admin_actions (admin_id, action_type, target_type, target_id, description, metadata)
  VALUES (v_admin_id, 'resolve_report', 'report', p_report_id, 'Resolved report as: ' || p_resolution,
    jsonb_build_object('report_id', p_report_id, 'resolution', p_resolution, 'notes', p_notes));
END;
$$;

REVOKE EXECUTE ON FUNCTION public.admin_resolve_report(UUID, TEXT, TEXT) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.admin_resolve_report(UUID, TEXT, TEXT) TO authenticated, service_role;

CREATE OR REPLACE FUNCTION public.admin_warn_user(
  p_target_user_id UUID,
  p_reason TEXT,
  p_report_id UUID DEFAULT NULL,
  p_group_id UUID DEFAULT NULL
) RETURNS JSONB
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = 'public', 'pg_temp'
AS $$
DECLARE
  v_admin_id UUID := auth.uid();
  v_is_platform_admin BOOLEAN;
  v_can_warn BOOLEAN := false;
  v_target_role TEXT;
  v_current_warning_count INT;
  v_warning_id UUID;
  v_warned_until TIMESTAMPTZ := NOW() + INTERVAL '7 days';
  v_escalated BOOLEAN := false;
BEGIN
  IF NOT public.is_feature_enabled('user_warnings_enabled') THEN
    RAISE EXCEPTION 'User warnings are currently disabled' USING ERRCODE = '42501';
  END IF;

  IF v_admin_id IS NULL THEN RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000'; END IF;

  v_is_platform_admin := public.is_platform_admin(v_admin_id);
  IF v_is_platform_admin THEN
    v_can_warn := true;
  ELSIF p_group_id IS NOT NULL THEN
    v_can_warn := public.can_manage_group(p_group_id, v_admin_id);
  END IF;
  IF NOT v_can_warn THEN RAISE EXCEPTION 'You do not have permission to issue warnings' USING ERRCODE = '42501'; END IF;

  SELECT role INTO v_target_role FROM public.profiles WHERE id = p_target_user_id;
  IF v_target_role = 'super_admin' THEN RAISE EXCEPTION 'Super admins cannot be warned'; END IF;
  IF v_target_role = 'admin' AND NOT v_is_platform_admin THEN RAISE EXCEPTION 'Only platform admins can warn other admins'; END IF;
  IF p_reason IS NULL OR length(trim(p_reason)) = 0 THEN RAISE EXCEPTION 'Reason is required'; END IF;

  SELECT COALESCE(warning_count, 0) INTO v_current_warning_count FROM public.profiles WHERE id = p_target_user_id;

  UPDATE public.profiles SET warned_until = v_warned_until, warning_reason = p_reason, warned_at = NOW(), warning_count = v_current_warning_count + 1 WHERE id = p_target_user_id;

  INSERT INTO public.user_warnings (user_id, reason, report_id, warned_by, warned_until)
  VALUES (p_target_user_id, p_reason, p_report_id, v_admin_id, v_warned_until) RETURNING id INTO v_warning_id;

  IF p_report_id IS NOT NULL THEN
    UPDATE public.reports SET status = 'actioned', resolution = 'warning', resolved_by = v_admin_id, resolution_notes = 'Warning issued: ' || p_reason, resolved_at = NOW(), updated_at = NOW() WHERE id = p_report_id;
  END IF;

  INSERT INTO public.notifications (recipient_id, type, type_enum, module, title, body, message, metadata)
  VALUES (p_target_user_id, 'moderation_warning', 'moderation_warning'::public.notification_type_enum, 'moderation'::public.notification_module,
    'You have received a warning', 'Your messaging and group access has been suspended for 7 days. Reason: ' || p_reason,
    'Your messaging and group access has been suspended for 7 days. Reason: ' || p_reason,
    jsonb_build_object('warning_id', v_warning_id, 'reason', p_reason, 'warned_until', v_warned_until));

  IF v_current_warning_count + 1 >= 3 THEN
    v_escalated := true;
    INSERT INTO public.notifications (recipient_id, type, type_enum, module, title, body, message, metadata)
    SELECT p.id, 'moderation_escalation', 'moderation_escalation'::public.notification_type_enum, 'moderation'::public.notification_module,
      'User has 3 warnings — review for block', 'User has received ' || (v_current_warning_count + 1) || ' warnings. Consider blocking this user.',
      'User has received ' || (v_current_warning_count + 1) || ' warnings. Consider blocking this user.',
      jsonb_build_object('target_user_id', p_target_user_id, 'warning_count', v_current_warning_count + 1)
    FROM public.profiles p WHERE p.role IN ('admin', 'super_admin') AND p.is_active = true AND COALESCE(p.is_deleted, false) = false;
  END IF;

  INSERT INTO public.admin_actions (admin_id, action_type, target_type, target_id, description, metadata)
  VALUES (v_admin_id, 'warn_user', 'user', p_target_user_id, 'Issued 7-day warning for: ' || p_reason,
    jsonb_build_object('warning_id', v_warning_id, 'reason', p_reason, 'report_id', p_report_id, 'group_id', p_group_id, 'warning_count', v_current_warning_count + 1, 'escalated', v_escalated));

  INSERT INTO public.activity_events (actor_id, category, action_code, action_label, entity_type, entity_id, metadata)
  VALUES (v_admin_id, 'moderation', 'user_warned', 'Warned user', 'user', p_target_user_id,
    jsonb_build_object('reason', p_reason, 'warned_until', v_warned_until, 'warning_count', v_current_warning_count + 1));

  RETURN jsonb_build_object('success', true, 'warning_id', v_warning_id, 'warned_until', v_warned_until, 'warning_count', v_current_warning_count + 1, 'escalated', v_escalated);
END;
$$;

REVOKE EXECUTE ON FUNCTION public.admin_warn_user(UUID, TEXT, UUID, UUID) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.admin_warn_user(UUID, TEXT, UUID, UUID) TO authenticated, service_role;
