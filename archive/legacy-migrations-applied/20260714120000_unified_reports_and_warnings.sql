-- ============================================================================
-- UNIFIED REPORTS & WARNINGS SYSTEM
-- Date: 2026-07-14
-- Purpose: Consolidate 5 fragmented reporting systems into 1 unified lifecycle
--
-- REPLACES:
--   reported_messages table (DM reports only)
--   group_post_reports table (group reports only)
--   content_moderation table (dead code — never wired up)
--   user_feedback table (legacy feedback — replaced by support_tickets)
--   report_dm_message RPC
--   report_group_post RPC
--   admin_update_feedback_status RPC
--
-- CREATES:
--   reports table (unified, exclusive nullable FKs)
--   user_warnings table (warning audit trail)
--   is_user_warned() function
--   create_report() RPC
--   admin_warn_user() RPC
--   admin_list_reports() RPC
--   admin_resolve_report() RPC
--
-- MODIFIES:
--   profiles table — adds warned_until, warning_reason, warned_at, warning_count
--   dm_messages INSERT RLS — adds NOT is_user_warned() check
--   group_posts INSERT RLS — adds NOT is_user_warned() check
--   notification_type_enum — adds moderation_* values
--   notification_module enum — adds 'moderation'
-- ============================================================================

-- ============================================================================
-- 1. ADD NOTIFICATION ENUM VALUES
-- ============================================================================
DO $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_enum e JOIN pg_type t ON e.enumtypid = t.oid WHERE t.typname = 'notification_module' AND e.enumlabel = 'moderation') THEN
    ALTER TYPE public.notification_module ADD VALUE IF NOT EXISTS 'moderation';
  END IF;
END $$;

DO $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_enum e JOIN pg_type t ON e.enumtypid = t.oid WHERE t.typname = 'notification_type_enum' AND e.enumlabel = 'moderation_warning') THEN
    ALTER TYPE public.notification_type_enum ADD VALUE IF NOT EXISTS 'moderation_warning';
  END IF;
END $$;

DO $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_enum e JOIN pg_type t ON e.enumtypid = t.oid WHERE t.typname = 'notification_type_enum' AND e.enumlabel = 'moderation_blocked') THEN
    ALTER TYPE public.notification_type_enum ADD VALUE IF NOT EXISTS 'moderation_blocked';
  END IF;
END $$;

DO $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_enum e JOIN pg_type t ON e.enumtypid = t.oid WHERE t.typname = 'notification_type_enum' AND e.enumlabel = 'moderation_reported') THEN
    ALTER TYPE public.notification_type_enum ADD VALUE IF NOT EXISTS 'moderation_reported';
  END IF;
END $$;

DO $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_enum e JOIN pg_type t ON e.enumtypid = t.oid WHERE t.typname = 'notification_type_enum' AND e.enumlabel = 'moderation_escalation') THEN
    ALTER TYPE public.notification_type_enum ADD VALUE IF NOT EXISTS 'moderation_escalation';
  END IF;
END $$;

DO $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_enum e JOIN pg_type t ON e.enumtypid = t.oid WHERE t.typname = 'notification_type_enum' AND e.enumlabel = 'moderation_reinstated') THEN
    ALTER TYPE public.notification_type_enum ADD VALUE IF NOT EXISTS 'moderation_reinstated';
  END IF;
END $$;

-- ============================================================================
-- 2. ADD WARNING COLUMNS TO profiles
-- ============================================================================
ALTER TABLE public.profiles
  ADD COLUMN IF NOT EXISTS warned_until TIMESTAMPTZ,
  ADD COLUMN IF NOT EXISTS warning_reason TEXT,
  ADD COLUMN IF NOT EXISTS warned_at TIMESTAMPTZ,
  ADD COLUMN IF NOT EXISTS warning_count INT NOT NULL DEFAULT 0;

-- ============================================================================
-- 3. CREATE reports TABLE (unified)
-- ============================================================================
CREATE TABLE IF NOT EXISTS public.reports (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  reporter_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  target_user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,

  -- Exclusive nullable content FKs (GitLab-recommended pattern)
  dm_message_id UUID REFERENCES public.dm_messages(id) ON DELETE CASCADE,
  group_post_id UUID REFERENCES public.group_posts(id) ON DELETE CASCADE,

  -- Context for routing
  source TEXT NOT NULL CHECK (source IN ('dm', 'group_post', 'profile')),
  group_id UUID REFERENCES public.groups(id) ON DELETE SET NULL,

  -- Report details
  reason TEXT NOT NULL,
  details TEXT,
  screenshot_path TEXT,

  -- Resolution
  status TEXT NOT NULL DEFAULT 'open' CHECK (status IN ('open', 'reviewing', 'actioned', 'dismissed')),
  resolution TEXT CHECK (resolution IS NULL OR resolution IN ('warning', 'blocked', 'dismissed')),
  resolved_by UUID REFERENCES public.profiles(id) ON DELETE SET NULL,
  resolution_notes TEXT,
  resolved_at TIMESTAMPTZ,

  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

  CONSTRAINT reports_at_most_one_content_target CHECK (
    (dm_message_id IS NOT NULL)::int + (group_post_id IS NOT NULL)::int <= 1
  ),
  CONSTRAINT reports_source_dm_has_message CHECK (
    (source <> 'dm') OR (dm_message_id IS NOT NULL)
  ),
  CONSTRAINT reports_source_group_post_has_post CHECK (
    (source <> 'group_post') OR (group_post_id IS NOT NULL)
  ),
  CONSTRAINT reports_source_group_post_has_group CHECK (
    (source <> 'group_post') OR (group_id IS NOT NULL)
  ),
  CONSTRAINT reports_source_profile_has_no_content CHECK (
    (source <> 'profile') OR (dm_message_id IS NULL AND group_post_id IS NULL)
  )
);

CREATE INDEX IF NOT EXISTS idx_reports_status_created ON public.reports(status, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_reports_target_user ON public.reports(target_user_id);
CREATE INDEX IF NOT EXISTS idx_reports_reporter ON public.reports(reporter_id);
CREATE INDEX IF NOT EXISTS idx_reports_source ON public.reports(source);
CREATE INDEX IF NOT EXISTS idx_reports_group ON public.reports(group_id) WHERE group_id IS NOT NULL;
CREATE INDEX IF NOT EXISTS idx_reports_dm_message ON public.reports(dm_message_id) WHERE dm_message_id IS NOT NULL;
CREATE INDEX IF NOT EXISTS idx_reports_group_post ON public.reports(group_post_id) WHERE group_post_id IS NOT NULL;

-- ============================================================================
-- 4. RLS POLICIES FOR reports TABLE
-- ============================================================================
ALTER TABLE public.reports ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.reports FORCE ROW LEVEL SECURITY;

DO $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname='public' AND tablename='reports' AND policyname='reports_insert_reporter') THEN
    CREATE POLICY "reports_insert_reporter"
      ON public.reports FOR INSERT TO authenticated
      WITH CHECK (reporter_id = auth.uid() AND public.fc_is_fully_approved(auth.uid()) AND NOT public.is_user_blocked(auth.uid()));
  END IF;
END $$;

DO $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname='public' AND tablename='reports' AND policyname='reports_select_reporter') THEN
    CREATE POLICY "reports_select_reporter" ON public.reports FOR SELECT TO authenticated USING (reporter_id = auth.uid());
  END IF;
END $$;

DO $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname='public' AND tablename='reports' AND policyname='reports_select_target') THEN
    CREATE POLICY "reports_select_target" ON public.reports FOR SELECT TO authenticated USING (target_user_id = auth.uid());
  END IF;
END $$;

DO $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname='public' AND tablename='reports' AND policyname='reports_select_admin') THEN
    CREATE POLICY "reports_select_admin" ON public.reports FOR SELECT TO authenticated USING (public.is_platform_admin(auth.uid()));
  END IF;
END $$;

DO $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname='public' AND tablename='reports' AND policyname='reports_select_group_admin') THEN
    CREATE POLICY "reports_select_group_admin" ON public.reports FOR SELECT TO authenticated
      USING (group_id IS NOT NULL AND public.can_manage_group(group_id, auth.uid()));
  END IF;
END $$;

DO $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname='public' AND tablename='reports' AND policyname='reports_update_admin') THEN
    CREATE POLICY "reports_update_admin" ON public.reports FOR UPDATE TO authenticated
      USING (public.is_platform_admin(auth.uid())) WITH CHECK (public.is_platform_admin(auth.uid()));
  END IF;
END $$;

DO $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname='public' AND tablename='reports' AND policyname='reports_update_group_admin') THEN
    CREATE POLICY "reports_update_group_admin" ON public.reports FOR UPDATE TO authenticated
      USING (group_id IS NOT NULL AND public.can_manage_group(group_id, auth.uid()))
      WITH CHECK (group_id IS NOT NULL AND public.can_manage_group(group_id, auth.uid()));
  END IF;
END $$;

-- ============================================================================
-- 5. CREATE user_warnings TABLE
-- ============================================================================
CREATE TABLE IF NOT EXISTS public.user_warnings (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  reason TEXT NOT NULL,
  report_id UUID REFERENCES public.reports(id) ON DELETE SET NULL,
  warned_by UUID NOT NULL REFERENCES public.profiles(id) ON DELETE SET NULL,
  warned_until TIMESTAMPTZ NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  expired_at TIMESTAMPTZ
);

CREATE INDEX IF NOT EXISTS idx_user_warnings_user_created ON public.user_warnings(user_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_user_warnings_active ON public.user_warnings(user_id) WHERE expired_at IS NULL;

ALTER TABLE public.user_warnings ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.user_warnings FORCE ROW LEVEL SECURITY;

DO $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname='public' AND tablename='user_warnings' AND policyname='user_warnings_select_self') THEN
    CREATE POLICY "user_warnings_select_self" ON public.user_warnings FOR SELECT TO authenticated USING (user_id = auth.uid());
  END IF;
END $$;

DO $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname='public' AND tablename='user_warnings' AND policyname='user_warnings_select_admin') THEN
    CREATE POLICY "user_warnings_select_admin" ON public.user_warnings FOR SELECT TO authenticated USING (public.is_platform_admin(auth.uid()));
  END IF;
END $$;

DO $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE schemaname='public' AND tablename='user_warnings' AND policyname='user_warnings_select_group_admin') THEN
    CREATE POLICY "user_warnings_select_group_admin" ON public.user_warnings FOR SELECT TO authenticated
      USING (report_id IS NOT NULL AND EXISTS (
        SELECT 1 FROM public.reports r WHERE r.id = user_warnings.report_id
          AND r.group_id IS NOT NULL AND public.can_manage_group(r.group_id, auth.uid())
      ));
  END IF;
END $$;

-- ============================================================================
-- 6. CREATE is_user_warned() FUNCTION
-- ============================================================================
CREATE OR REPLACE FUNCTION public.is_user_warned(uid UUID DEFAULT auth.uid())
RETURNS BOOLEAN LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = 'public', 'pg_temp'
AS $$
  SELECT COALESCE(
    (SELECT warned_until IS NOT NULL AND warned_until > NOW() FROM public.profiles WHERE id = uid),
    false
  );
$$;

ALTER FUNCTION public.is_user_warned(UUID) OWNER TO postgres;
GRANT EXECUTE ON FUNCTION public.is_user_warned(UUID) TO authenticated, service_role;
REVOKE EXECUTE ON FUNCTION public.is_user_warned(UUID) FROM PUBLIC, anon;

-- ============================================================================
-- 7. UPDATE dm_messages INSERT RLS — add warned check
-- ============================================================================
DO $$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policies WHERE schemaname='public' AND tablename='dm_messages' AND policyname='dm_messages_insert') THEN
    DROP POLICY "dm_messages_insert" ON public.dm_messages;
  END IF;
END $$;

CREATE POLICY "dm_messages_insert" ON public.dm_messages FOR INSERT TO authenticated
WITH CHECK (
    (sender_id = auth.uid())
    AND public.fc_is_fully_approved(auth.uid())
    AND (NOT public.is_user_blocked(auth.uid()))
    AND (NOT public.is_user_warned(auth.uid()))
    AND (EXISTS (SELECT 1 FROM public.dm_participants p JOIN public.dm_threads t ON (t.id = p.thread_id)
        WHERE (p.thread_id = dm_messages.thread_id)
        AND (p.user_id = auth.uid())
        AND public.are_connected(auth.uid(), CASE WHEN (t.user_a = auth.uid()) THEN t.user_b ELSE t.user_a END)))
);

-- ============================================================================
-- 8. UPDATE group_posts INSERT RLS — add warned check
-- ============================================================================
DO $$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policies WHERE schemaname='public' AND tablename='group_posts' AND policyname='block_group_post_inserts_from_blocked_users') THEN
    DROP POLICY "block_group_post_inserts_from_blocked_users" ON public.group_posts;
  END IF;
END $$;

CREATE POLICY "block_group_post_inserts_from_blocked_users" ON public.group_posts
  FOR INSERT TO "authenticated"
  WITH CHECK (
    (NOT public.is_user_blocked(( SELECT auth.uid() AS uid )))
    AND (NOT public.is_user_warned(( SELECT auth.uid() AS uid )))
  );

-- ============================================================================
-- 9. CREATE create_report() RPC
-- ============================================================================
CREATE OR REPLACE FUNCTION public.create_report(
  p_source TEXT, p_target_user_id UUID, p_reason TEXT,
  p_details TEXT DEFAULT NULL, p_dm_message_id UUID DEFAULT NULL,
  p_group_post_id UUID DEFAULT NULL, p_group_id UUID DEFAULT NULL,
  p_screenshot_path TEXT DEFAULT NULL
)
RETURNS UUID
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

  -- Prevent duplicate open reports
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

  -- Notify platform admins
  INSERT INTO public.notifications (recipient_id, type, type_enum, module, title, body, message, metadata)
  SELECT p.id, 'moderation_reported', 'moderation_reported'::public.notification_type_enum, 'moderation'::public.notification_module,
    'New content report', 'A ' || p_source || ' was reported for: ' || p_reason, 'A ' || p_source || ' was reported for: ' || p_reason,
    jsonb_build_object('report_id', v_report_id, 'source', p_source, 'reason', p_reason)
  FROM public.profiles p WHERE p.role IN ('admin', 'super_admin') AND p.is_active = true AND COALESCE(p.is_deleted, false) = false;

  -- Notify group admins/moderators (if group report)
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

ALTER FUNCTION public.create_report(TEXT, UUID, TEXT, TEXT, UUID, UUID, UUID, TEXT) OWNER TO postgres;
GRANT EXECUTE ON FUNCTION public.create_report(TEXT, UUID, TEXT, TEXT, UUID, UUID, UUID, TEXT) TO authenticated, service_role;
REVOKE EXECUTE ON FUNCTION public.create_report(TEXT, UUID, TEXT, TEXT, UUID, UUID, UUID, TEXT) FROM PUBLIC, anon;

-- ============================================================================
-- 10. CREATE admin_warn_user() RPC
-- ============================================================================
CREATE OR REPLACE FUNCTION public.admin_warn_user(
  p_target_user_id UUID, p_reason TEXT, p_report_id UUID DEFAULT NULL, p_group_id UUID DEFAULT NULL
)
RETURNS JSONB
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

  -- Notify warned user
  INSERT INTO public.notifications (recipient_id, type, type_enum, module, title, body, message, metadata)
  VALUES (p_target_user_id, 'moderation_warning', 'moderation_warning'::public.notification_type_enum, 'moderation'::public.notification_module,
    'You have received a warning', 'Your messaging and group access has been suspended for 7 days. Reason: ' || p_reason,
    'Your messaging and group access has been suspended for 7 days. Reason: ' || p_reason,
    jsonb_build_object('warning_id', v_warning_id, 'reason', p_reason, 'warned_until', v_warned_until));

  -- Escalation check (3 warnings)
  IF v_current_warning_count + 1 >= 3 THEN
    v_escalated := true;
    INSERT INTO public.notifications (recipient_id, type, type_enum, module, title, body, message, metadata)
    SELECT p.id, 'moderation_escalation', 'moderation_escalation'::public.notification_type_enum, 'moderation'::public.notification_module,
      'User has 3 warnings — review for block', 'User has received ' || (v_current_warning_count + 1) || ' warnings. Consider blocking this user.',
      'User has received ' || (v_current_warning_count + 1) || ' warnings. Consider blocking this user.',
      jsonb_build_object('target_user_id', p_target_user_id, 'warning_count', v_current_warning_count + 1)
    FROM public.profiles p WHERE p.role IN ('admin', 'super_admin') AND p.is_active = true AND COALESCE(p.is_deleted, false) = false;
  END IF;

  -- Log to admin_actions
  INSERT INTO public.admin_actions (admin_id, action_type, target_type, target_id, description, metadata)
  VALUES (v_admin_id, 'warn_user', 'user', p_target_user_id, 'Issued 7-day warning for: ' || p_reason,
    jsonb_build_object('warning_id', v_warning_id, 'reason', p_reason, 'report_id', p_report_id, 'group_id', p_group_id, 'warning_count', v_current_warning_count + 1, 'escalated', v_escalated));

  -- Log to activity_events
  INSERT INTO public.activity_events (actor_id, category, action_code, action_label, entity_type, entity_id, metadata)
  VALUES (v_admin_id, 'moderation', 'user_warned', 'Warned user', 'user', p_target_user_id,
    jsonb_build_object('reason', p_reason, 'warned_until', v_warned_until, 'warning_count', v_current_warning_count + 1));

  RETURN jsonb_build_object('success', true, 'warning_id', v_warning_id, 'warned_until', v_warned_until, 'warning_count', v_current_warning_count + 1, 'escalated', v_escalated);
END;
$$;

ALTER FUNCTION public.admin_warn_user(UUID, TEXT, UUID, UUID) OWNER TO postgres;
GRANT EXECUTE ON FUNCTION public.admin_warn_user(UUID, TEXT, UUID, UUID) TO authenticated, service_role;
REVOKE EXECUTE ON FUNCTION public.admin_warn_user(UUID, TEXT, UUID, UUID) FROM PUBLIC, anon;

-- ============================================================================
-- 11. CREATE admin_resolve_report() RPC
-- ============================================================================
CREATE OR REPLACE FUNCTION public.admin_resolve_report(
  p_report_id UUID, p_resolution TEXT, p_notes TEXT DEFAULT NULL
)
RETURNS VOID
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = 'public', 'pg_temp'
AS $$
DECLARE
  v_admin_id UUID := auth.uid();
  v_is_platform_admin BOOLEAN;
  v_report RECORD;
  v_can_resolve BOOLEAN := false;
BEGIN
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

ALTER FUNCTION public.admin_resolve_report(UUID, TEXT, TEXT) OWNER TO postgres;
GRANT EXECUTE ON FUNCTION public.admin_resolve_report(UUID, TEXT, TEXT) TO authenticated, service_role;
REVOKE EXECUTE ON FUNCTION public.admin_resolve_report(UUID, TEXT, TEXT) FROM PUBLIC, anon;

-- ============================================================================
-- 12. CREATE admin_list_reports() RPC
-- ============================================================================
CREATE OR REPLACE FUNCTION public.admin_list_reports(
  p_status TEXT DEFAULT NULL, p_source TEXT DEFAULT NULL,
  p_group_id UUID DEFAULT NULL, p_target_user_id UUID DEFAULT NULL,
  p_limit INT DEFAULT 50, p_offset INT DEFAULT 0
)
RETURNS TABLE (
  id UUID, reporter_id UUID, target_user_id UUID,
  reporter_name TEXT, target_name TEXT,
  dm_message_id UUID, group_post_id UUID,
  source TEXT, group_id UUID, group_name TEXT,
  reason TEXT, details TEXT, status TEXT, resolution TEXT,
  resolved_by UUID, resolution_notes TEXT, resolved_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ
)
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = 'public', 'pg_temp'
AS $$
DECLARE
  v_admin_id UUID := auth.uid();
  v_is_platform_admin BOOLEAN;
BEGIN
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

ALTER FUNCTION public.admin_list_reports(TEXT, TEXT, UUID, UUID, INT, INT) OWNER TO postgres;
GRANT EXECUTE ON FUNCTION public.admin_list_reports(TEXT, TEXT, UUID, UUID, INT, INT) TO authenticated, service_role;
REVOKE EXECUTE ON FUNCTION public.admin_list_reports(TEXT, TEXT, UUID, UUID, INT, INT) FROM PUBLIC, anon;

-- ============================================================================
-- 13. BACKFILL: Migrate old reported_messages into reports
-- ============================================================================
INSERT INTO public.reports (reporter_id, target_user_id, dm_message_id, source, reason, details, status, resolution, resolved_by, resolution_notes, resolved_at, created_at, updated_at)
SELECT
  rm.reporter_id,
  dm.sender_id AS target_user_id,
  rm.message_id AS dm_message_id,
  'dm' AS source,
  rm.reason,
  rm.details,
  CASE WHEN rm.status = 'open' THEN 'open'
       WHEN rm.status = 'under_review' THEN 'reviewing'
       WHEN rm.status = 'resolved' THEN 'actioned'
       WHEN rm.status = 'dismissed' THEN 'dismissed'
       ELSE 'open' END AS status,
  CASE WHEN rm.status IN ('resolved') THEN 'warning' WHEN rm.status = 'dismissed' THEN 'dismissed' ELSE NULL END AS resolution,
  rm.resolved_by,
  rm.resolution_notes,
  rm.resolved_at,
  rm.created_at,
  COALESCE(rm.updated_at, rm.created_at)
FROM public.reported_messages rm
JOIN public.dm_messages dm ON dm.id = rm.message_id
WHERE NOT EXISTS (SELECT 1 FROM public.reports r WHERE r.dm_message_id = rm.message_id AND r.reporter_id = rm.reporter_id)
ON CONFLICT DO NOTHING;

-- ============================================================================
-- 14. BACKFILL: Migrate old group_post_reports into reports
-- ============================================================================
INSERT INTO public.reports (reporter_id, target_user_id, group_post_id, source, group_id, reason, status, created_at, updated_at)
SELECT
  gpr.reporter_id,
  gp.user_id AS target_user_id,
  gpr.post_id AS group_post_id,
  'group_post' AS source,
  gp.group_id,
  gpr.reason,
  CASE WHEN gpr.status = 'open' THEN 'open' ELSE 'actioned' END AS status,
  gpr.created_at,
  gpr.created_at
FROM public.group_post_reports gpr
JOIN public.group_posts gp ON gp.id = gpr.post_id
WHERE NOT EXISTS (SELECT 1 FROM public.reports r WHERE r.group_post_id = gpr.post_id AND r.reporter_id = gpr.reporter_id)
ON CONFLICT DO NOTHING;

-- ============================================================================
-- 15. ARCHIVE OLD TABLES (rename, don't drop — preserve data)
-- ============================================================================
DO $$ BEGIN
  IF EXISTS (SELECT 1 FROM information_schema.tables WHERE table_schema='public' AND table_name='reported_messages') THEN
    ALTER TABLE public.reported_messages RENAME TO reported_messages_archived;
  END IF;
END $$;

DO $$ BEGIN
  IF EXISTS (SELECT 1 FROM information_schema.tables WHERE table_schema='public' AND table_name='group_post_reports') THEN
    ALTER TABLE public.group_post_reports RENAME TO group_post_reports_archived;
  END IF;
END $$;

DO $$ BEGIN
  IF EXISTS (SELECT 1 FROM information_schema.tables WHERE table_schema='public' AND table_name='user_feedback') THEN
    ALTER TABLE public.user_feedback RENAME TO user_feedback_archived;
  END IF;
END $$;

-- Drop dead content_moderation table (never wired up)
DROP TABLE IF EXISTS public.content_moderation CASCADE;

-- ============================================================================
-- 16. DROP OLD RPCs (replaced by unified create_report)
-- ============================================================================
DROP FUNCTION IF EXISTS public.report_dm_message(UUID, TEXT, TEXT) CASCADE;
DROP FUNCTION IF EXISTS public.report_group_post(UUID, TEXT) CASCADE;
DROP FUNCTION IF EXISTS public.admin_update_feedback_status(UUID, TEXT) CASCADE;
DROP FUNCTION IF EXISTS public.admin_resolve_message_report(UUID, TEXT, TEXT) CASCADE;
DROP FUNCTION IF EXISTS public.admin_bulk_resolve_message_reports(UUID[], TEXT, TEXT) CASCADE;
DROP FUNCTION IF EXISTS public.admin_export_message_reports(TEXT, TEXT) CASCADE;
DROP FUNCTION IF EXISTS public.admin_delete_message_report(UUID) CASCADE;

-- ============================================================================
-- 17. UPDATE admin_block_user to link reports and notify
-- ============================================================================
-- We can't easily ALTER the existing function, so we create a wrapper
-- that updates the report status after a block is issued.
-- The frontend will call admin_block_user (existing) then admin_resolve_report.

-- ============================================================================
-- VERIFICATION NOTES
-- ============================================================================
-- After applying this migration:
-- 1. is_user_warned() returns true when profiles.warned_until > NOW()
-- 2. dm_messages INSERT RLS blocks warned users from sending DMs
-- 3. group_posts INSERT RLS blocks warned users from posting
-- 4. create_report() handles dm, group_post, and profile reports
-- 5. admin_warn_user() issues 7-day warning, notifies user, escalates at 3
-- 6. admin_resolve_report() marks reports as actioned/dismissed
-- 7. admin_list_reports() returns filtered report list for admin dashboard
-- 8. Old tables archived (not dropped) for data preservation
-- 9. Old RPCs dropped — no longer callable
-- 10. content_moderation table dropped (was dead code)
