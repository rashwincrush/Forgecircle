-- Chunk 8: Tenant-scope reports, campaigns, event payments, and moderation mutators.
BEGIN;

-- 0. Extend notifications.type check constraint to include moderation values used by
--    create_report and admin_warn_user (they were pre-existing enum values but missing
--    from the text check constraint, causing runtime failures).
ALTER TABLE public.notifications DROP CONSTRAINT IF EXISTS chk_notifications_type;
ALTER TABLE public.notifications ADD CONSTRAINT chk_notifications_type CHECK (
  type = ANY(ARRAY[
    'system','message','new_message','connection','connection_request','connection_accepted',
    'event','event_created','event_published','event_updated','event_reminder',
    'job','job_posted','job_approved','job_applied','job_application','job_application_status_change','job_delete_request','job_approval','job_disabled','job_reactivated',
    'application','application_status','application_withdrawn',
    'offer_letter_received','offer_withdrawn','job_offer_response','offer_expired',
    'mentorship','mentorship_request','mentorship_accepted','mentorship_request_accepted','mentorship_request_rejected','mentorship_request_expired','mentorship_request_created','mentorship_request_confirmation','mentorship_request_cancelled_by_user','mentorship_relationship_started','mentorship_relationship_completed','mentorship_relationship_terminated','mentorship_capacity_full',
    'group','group_join_request','group_join_approved','group_join_rejected','group_membership_approved','group_membership_rejected','group_admin_risk','group_invite_received','group_invite_accepted','group_approved','group_rejected','group_deleted',
    'content_approved','content_rejected','resume','alert','interview_scheduled','referral_received','alumni_referral','alumni_giving_contribution','support_ticket_reply','support_ticket_status','placement_drive_published','mentor_approved','mentor_rejected','news_published','profile_approved','profile_rejected','batch_chapter_auto_add','batch_chapter_suggestion','reunion_reminder','job_deadline_alert',
    'moderation_warning','moderation_reported','moderation_escalation','moderation_blocked','moderation_reinstated'
  ]::text[])
);

-- 1. create_notification 5-arg helper: set tenant_id on every notification.
CREATE OR REPLACE FUNCTION public.create_notification(
  target_profile_id uuid,
  notif_title text,
  notif_message text,
  notif_link text,
  notif_type text DEFAULT 'system'::text
)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_type text := replace(btrim(lower(coalesce(notif_type,'system'))),'-','_');
  v_id   uuid;
BEGIN
  IF v_type NOT IN (
    'system','message','new_message',
    'event','event_created','event_published','event_updated','event_reminder',
    'job','job_posted','job_approved','job_applied','job_application','job_application_status_change','job_delete_request','job_approval',
    'application','application_status','application_withdrawn',
    'offer_letter_received','offer_withdrawn','job_offer_response',
    'mentorship','mentorship_request','mentorship_accepted',
    'mentorship_request_accepted','mentorship_request_rejected','mentorship_request_expired',
    'mentorship_request_created','mentorship_request_confirmation','mentorship_request_cancelled_by_user',
    'mentorship_relationship_started','mentorship_relationship_completed','mentorship_relationship_terminated',
    'mentorship_capacity_full',
    'group','group_join_request','group_join_approved','group_join_rejected',
    'group_membership_approved','group_membership_rejected',
    'group_admin_risk','group_invite_received','group_invite_accepted',
    'group_approved','group_rejected','group_deleted',
    'connection','connection_request','connection_accepted',
    'content_approved','content_rejected',
    'resume','alert'
  ) THEN
    v_type := 'system';
  END IF;

  INSERT INTO public.notifications (profile_id, title, message, link, type, tenant_id)
  VALUES (
    coalesce(target_profile_id, auth.uid()),
    notif_title,
    notif_message,
    notif_link,
    v_type,
    public.current_tenant_id()
  )
  RETURNING id INTO v_id;

  RETURN v_id;
END
$function$;

-- 2. create_report: scope all content lookups and inserts to the current tenant.
CREATE OR REPLACE FUNCTION public.create_report(
  p_source text,
  p_target_user_id uuid,
  p_reason text,
  p_details text DEFAULT NULL::text,
  p_dm_message_id uuid DEFAULT NULL::uuid,
  p_group_post_id uuid DEFAULT NULL::uuid,
  p_group_id uuid DEFAULT NULL::uuid,
  p_screenshot_path text DEFAULT NULL::text
)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_reporter_id UUID := auth.uid();
  v_report_id UUID;
  v_msg_sender UUID;
  v_post_author UUID;
  v_thread_id UUID;
  v_group_admin RECORD;
  v_tenant_id UUID := public.current_tenant_id();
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
    SELECT m.sender_id, m.thread_id INTO v_msg_sender, v_thread_id
    FROM public.dm_messages m
    JOIN public.dm_threads t ON t.id = m.thread_id
    WHERE m.id = p_dm_message_id
      AND t.tenant_id = v_tenant_id;
    IF v_thread_id IS NULL THEN RAISE EXCEPTION 'Message not found'; END IF;
    IF NOT EXISTS (
      SELECT 1 FROM public.dm_threads
      WHERE id = v_thread_id
        AND (user_a = v_reporter_id OR user_b = v_reporter_id)
        AND tenant_id = v_tenant_id
    ) THEN
      RAISE EXCEPTION 'You can only report messages in conversations you participate in';
    END IF;
    IF p_target_user_id <> v_msg_sender THEN RAISE EXCEPTION 'Target user must be the message sender'; END IF;
  ELSIF p_source = 'group_post' THEN
    IF p_group_post_id IS NULL THEN RAISE EXCEPTION 'group_post_id is required for group_post reports'; END IF;
    IF p_group_id IS NULL THEN RAISE EXCEPTION 'group_id is required for group_post reports'; END IF;
    SELECT user_id INTO v_post_author
    FROM public.group_posts
    WHERE id = p_group_post_id
      AND tenant_id = v_tenant_id;
    IF v_post_author IS NULL THEN RAISE EXCEPTION 'Post not found'; END IF;
    IF NOT public.is_member_of_group(p_group_id, v_reporter_id) THEN RAISE EXCEPTION 'You can only report posts in groups you belong to'; END IF;
    IF p_target_user_id <> v_post_author THEN RAISE EXCEPTION 'Target user must be the post author'; END IF;
  ELSIF p_source = 'profile' THEN
    IF NOT EXISTS (
      SELECT 1 FROM public.profiles
      WHERE id = p_target_user_id
        AND tenant_id = v_tenant_id
    ) THEN RAISE EXCEPTION 'Target user not found'; END IF;
    IF p_dm_message_id IS NOT NULL OR p_group_post_id IS NOT NULL THEN RAISE EXCEPTION 'Profile reports should not include content IDs'; END IF;
  ELSE
    RAISE EXCEPTION 'Invalid source. Must be one of: dm, group_post, profile';
  END IF;

  IF p_source = 'dm' AND EXISTS (
    SELECT 1 FROM public.reports
    WHERE dm_message_id = p_dm_message_id
      AND reporter_id = v_reporter_id
      AND status = 'open'
      AND tenant_id = v_tenant_id
  ) THEN
    RAISE EXCEPTION 'You have already reported this message';
  END IF;
  IF p_source = 'group_post' AND EXISTS (
    SELECT 1 FROM public.reports
    WHERE group_post_id = p_group_post_id
      AND reporter_id = v_reporter_id
      AND status = 'open'
      AND tenant_id = v_tenant_id
  ) THEN
    RAISE EXCEPTION 'You have already reported this post';
  END IF;
  IF p_source = 'profile' AND EXISTS (
    SELECT 1 FROM public.reports
    WHERE target_user_id = p_target_user_id
      AND source = 'profile'
      AND reporter_id = v_reporter_id
      AND status = 'open'
      AND tenant_id = v_tenant_id
  ) THEN
    RAISE EXCEPTION 'You have already reported this user';
  END IF;

  INSERT INTO public.reports (reporter_id, target_user_id, dm_message_id, group_post_id, source, group_id, reason, details, screenshot_path, tenant_id)
  VALUES (v_reporter_id, p_target_user_id, p_dm_message_id, p_group_post_id, p_source, p_group_id, p_reason, p_details, p_screenshot_path, v_tenant_id)
  RETURNING id INTO v_report_id;

  INSERT INTO public.notifications (recipient_id, type, type_enum, module, title, body, message, metadata, tenant_id)
  SELECT p.id, 'moderation_reported', 'moderation_reported'::public.notification_type_enum, 'moderation'::public.notification_module,
    'New content report', 'A ' || p_source || ' was reported for: ' || p_reason, 'A ' || p_source || ' was reported for: ' || p_reason,
    jsonb_build_object('report_id', v_report_id, 'source', p_source, 'reason', p_reason),
    v_tenant_id
  FROM public.profiles p
  WHERE p.role IN ('admin', 'super_admin')
    AND p.is_active = true
    AND COALESCE(p.is_deleted, false) = false
    AND p.tenant_id = v_tenant_id;

  IF p_source = 'group_post' AND p_group_id IS NOT NULL THEN
    FOR v_group_admin IN
      SELECT gm.user_id
      FROM public.group_members gm
      WHERE gm.group_id = p_group_id
        AND gm.role IN ('admin', 'moderator')
        AND (gm.status = 'active' OR gm.status IS NULL)
        AND gm.tenant_id = v_tenant_id
    LOOP
      IF NOT EXISTS (
        SELECT 1 FROM public.profiles
        WHERE id = v_group_admin.user_id
          AND role IN ('admin', 'super_admin')
          AND tenant_id = v_tenant_id
      ) THEN
        INSERT INTO public.notifications (recipient_id, type, type_enum, module, title, body, message, metadata, tenant_id)
        VALUES (v_group_admin.user_id, 'moderation_reported', 'moderation_reported'::public.notification_type_enum, 'moderation'::public.notification_module,
          'Report in your group', 'A post in your group was reported for: ' || p_reason, 'A post in your group was reported for: ' || p_reason,
          jsonb_build_object('report_id', v_report_id, 'source', p_source, 'group_id', p_group_id, 'reason', p_reason),
          v_tenant_id);
      END IF;
    END LOOP;
  END IF;

  RETURN v_report_id;
END;
$function$;

-- 3. review_campaign: tenant-scope campaign lookup/update and audit.
CREATE OR REPLACE FUNCTION public.review_campaign(p_campaign_id uuid, p_decision text, p_notes text DEFAULT NULL::text)
RETURNS group_campaigns
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $function$
DECLARE
  v_campaign public.group_campaigns%ROWTYPE;
  v_old_status public.campaign_status;
  v_new_status public.campaign_status;
  v_reviewer uuid;
  v_is_super_admin boolean;
  v_is_platform_admin boolean;
  v_is_group_admin boolean;
  v_valid boolean := false;
  v_group_name text;
  v_tenant_id UUID := public.current_tenant_id();
BEGIN
  v_reviewer := auth.uid();
  IF v_reviewer IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = 'insufficient_privilege';
  END IF;

  SELECT gc.* INTO v_campaign
  FROM public.group_campaigns gc
  JOIN public.groups g ON g.id = gc.group_id
  WHERE gc.id = p_campaign_id
    AND g.tenant_id = v_tenant_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Campaign not found' USING ERRCODE = 'P0002';
  END IF;

  v_old_status := v_campaign.status;

  v_is_super_admin := public.is_super_admin(v_reviewer);
  v_is_platform_admin := public.is_platform_admin(v_reviewer) OR public.app_is_admin_of(v_reviewer);
  v_is_group_admin := public.is_group_admin(v_campaign.group_id, v_reviewer);

  IF NOT (v_is_super_admin OR v_is_platform_admin OR v_is_group_admin) THEN
    RAISE EXCEPTION 'Permission denied: campaign review requires group admin or platform admin' USING ERRCODE = 'insufficient_privilege';
  END IF;

  -- SELF-REVIEW BLOCK: audit persists, then return NULL (super_admin can override)
  IF v_campaign.created_by = v_reviewer AND NOT v_is_super_admin THEN
    BEGIN
      SELECT g.name INTO v_group_name
      FROM public.groups g
      WHERE g.id = v_campaign.group_id
        AND g.tenant_id = v_tenant_id;

      INSERT INTO public.activity_events (
        actor_id,
        actor_role,
        category,
        action_code,
        action_label,
        entity_type,
        entity_id,
        entity_name,
        metadata,
        old_values,
        new_values,
        route,
        source,
        impact,
        tenant_id
      ) VALUES (
        v_reviewer,
        CASE WHEN v_is_super_admin THEN 'super_admin' WHEN v_is_platform_admin THEN 'admin' ELSE 'group_admin' END,
        'campaigns'::public.activity_category,
        'self_review_attempt_blocked',
        'Self-review attempt blocked',
        'campaign'::public.activity_entity_type,
        p_campaign_id,
        v_campaign.title,
        jsonb_build_object('group_id', v_campaign.group_id, 'group_name', v_group_name, 'decision', p_decision, 'reviewer_is_super_admin', v_is_super_admin),
        jsonb_build_object('status', v_old_status::text),
        jsonb_build_object('status', v_old_status::text, 'blocked_reason', 'Self-review not permitted'),
        '/campaigns/' || p_campaign_id,
        'review_campaign RPC',
        jsonb_build_object('severity', 'high', 'category', 'campaign_review'),
        v_tenant_id
      );
    EXCEPTION WHEN OTHERS THEN
      NULL;
    END;
    RETURN NULL;
  END IF;

  IF p_decision IS NULL OR p_decision NOT IN ('approve','reject','pause','resume','complete','cancel') THEN
    RAISE EXCEPTION 'Invalid decision. Allowed: approve, reject, pause, resume, complete, cancel' USING ERRCODE = 'check_violation';
  END IF;

  CASE p_decision
    WHEN 'approve' THEN
      IF v_old_status IN ('draft','admin_review') THEN
        v_new_status := 'active';
        v_valid := true;
      END IF;
    WHEN 'reject' THEN
      IF v_old_status IN ('draft','admin_review') THEN
        v_new_status := 'rejected';
        v_valid := true;
      END IF;
    WHEN 'pause' THEN
      IF v_old_status = 'active' THEN
        v_new_status := 'paused';
        v_valid := true;
      END IF;
    WHEN 'resume' THEN
      IF v_old_status = 'paused' THEN
        v_new_status := 'active';
        v_valid := true;
      END IF;
    WHEN 'complete' THEN
      IF v_old_status = 'active' THEN
        v_new_status := 'completed';
        v_valid := true;
      END IF;
    WHEN 'cancel' THEN
      IF v_old_status IN ('active','paused') THEN
        v_new_status := 'cancelled';
        v_valid := true;
      END IF;
  END CASE;

  IF NOT v_valid THEN
    RAISE EXCEPTION 'Invalid status transition: % -> % is not allowed', v_old_status, p_decision USING ERRCODE = 'check_violation';
  END IF;

  IF p_decision IN ('reject','pause','cancel') AND (p_notes IS NULL OR trim(p_notes) = '') THEN
    RAISE EXCEPTION 'Notes are required for % actions', p_decision USING ERRCODE = 'not_null_violation';
  END IF;

  UPDATE public.group_campaigns
  SET status        = v_new_status,
      reviewed_by   = v_reviewer,
      reviewed_at   = now(),
      review_notes  = coalesce(trim(p_notes), v_campaign.review_notes),
      updated_at    = now()
  WHERE id = p_campaign_id
  RETURNING * INTO v_campaign;

  BEGIN
    SELECT g.name INTO v_group_name
    FROM public.groups g
    WHERE g.id = v_campaign.group_id
      AND g.tenant_id = v_tenant_id;

    INSERT INTO public.activity_events (
      actor_id,
      actor_role,
      category,
      action_code,
      action_label,
      entity_type,
      entity_id,
      entity_name,
      metadata,
      old_values,
      new_values,
      route,
      source,
      impact,
      tenant_id
    ) VALUES (
      v_reviewer,
      CASE WHEN v_is_super_admin THEN 'super_admin' WHEN v_is_platform_admin THEN 'admin' ELSE 'group_admin' END,
      'campaigns'::public.activity_category,
      p_decision,
      initcap(p_decision) || ' campaign',
      'campaign'::public.activity_entity_type,
      p_campaign_id,
      v_campaign.title,
      jsonb_build_object('group_id', v_campaign.group_id, 'group_name', v_group_name, 'decision', p_decision, 'reviewer_is_super_admin', v_is_super_admin),
      jsonb_build_object('status', v_old_status::text),
      jsonb_build_object('status', v_new_status::text),
      '/campaigns/' || p_campaign_id,
      'review_campaign RPC',
      jsonb_build_object('severity', 'medium', 'category', 'campaign_review'),
      v_tenant_id
    );
  EXCEPTION WHEN OTHERS THEN
    NULL;
  END;

  BEGIN
    PERFORM public.create_notification(
      v_campaign.created_by,
      'Campaign ' || initcap(p_decision),
      'Your campaign "' || v_campaign.title || '" has been ' || p_decision || '.',
      '/groups/' || v_campaign.group_id || '/campaigns/' || p_campaign_id
    );
  EXCEPTION WHEN OTHERS THEN
    NULL;
  END;

  RETURN v_campaign;
END;
$function$;

-- 4. verify_campaign_contribution: tenant-scope contribution/campaign/group lookups and audit/notify.
CREATE OR REPLACE FUNCTION public.verify_campaign_contribution(p_contribution_id uuid, p_decision text, p_notes text DEFAULT NULL::text)
RETURNS campaign_contributions
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $function$
DECLARE
  v_record public.campaign_contributions;
  v_campaign public.group_campaigns;
  v_old_status public.contribution_status;
  v_new_status public.contribution_status;
  v_tenant_id UUID := public.current_tenant_id();
BEGIN
  SELECT cc.* INTO v_record
  FROM public.campaign_contributions cc
  JOIN public.group_campaigns gc ON gc.id = cc.campaign_id
  JOIN public.groups g ON g.id = gc.group_id
  WHERE cc.id = p_contribution_id
    AND g.tenant_id = v_tenant_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Contribution not found';
  END IF;

  SELECT * INTO v_campaign
  FROM public.group_campaigns
  WHERE id = v_record.campaign_id;

  IF NOT (
    public.app_is_admin_of(auth.uid())
    OR public.is_group_admin(v_campaign.group_id, auth.uid())
  ) THEN
    RAISE EXCEPTION 'Admin or group admin access required';
  END IF;

  -- SELF-VERIFICATION BLOCK — must happen before any writes
  IF auth.uid() = v_record.contributor_id THEN
    RAISE EXCEPTION 'You cannot verify your own contribution';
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

  INSERT INTO public.activity_events (
    actor_id, actor_role, category, action_code, action_label,
    entity_type, entity_id, old_values, new_values, source, metadata, tenant_id
  ) VALUES (
    auth.uid(), public.get_user_role(auth.uid()), 'permission',
    'campaign_contribution_' || p_decision,
    'Campaign contribution ' || p_decision,
    'group', v_record.id,
    jsonb_build_object('status', v_old_status),
    jsonb_build_object('status', v_new_status, 'verified_by', auth.uid()),
    'rpc',
    jsonb_build_object('campaign_id', v_record.campaign_id, 'contributor_id', v_record.contributor_id, 'notes', p_notes),
    v_tenant_id
  );

  IF v_new_status IN ('admin_verified','refunded') THEN
    INSERT INTO public.notifications (
      recipient_id, sender_id, title, message, type,
      module, metadata, is_bell_visible, tenant_id
    ) VALUES (
      v_record.contributor_id, auth.uid(),
      CASE WHEN v_new_status = 'admin_verified' THEN 'Contribution Verified' ELSE 'Contribution Refunded' END,
      CASE WHEN v_new_status = 'admin_verified'
           THEN 'Your contribution has been verified. Thank you!'
           ELSE 'Your contribution has been marked as refunded.' END,
      'group',
      'groups',
      jsonb_build_object('contribution_id', v_record.id, 'campaign_id', v_record.campaign_id,
                         'amount', v_record.amount, 'currency', v_record.currency,
                         'contribution_action', CASE WHEN v_new_status = 'admin_verified' THEN 'verified' ELSE 'refunded' END),
      true,
      v_tenant_id
    );
  END IF;

  RETURN v_record;
END;
$function$;

-- 5. verify_event_payment: tenant-scope payment/event lookups and audit/notify.
CREATE OR REPLACE FUNCTION public.verify_event_payment(p_payment_id uuid, p_decision text, p_notes text DEFAULT NULL::text)
RETURNS event_payment_records
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $function$
DECLARE
  v_record public.event_payment_records;
  v_old_status public.event_payment_status;
  v_new_status public.event_payment_status;
  v_tenant_id UUID := public.current_tenant_id();
BEGIN
  IF NOT public.app_is_admin_of(auth.uid()) THEN
    RAISE EXCEPTION 'Admin access required';
  END IF;

  SELECT epr.* INTO v_record
  FROM public.event_payment_records epr
  JOIN public.events e ON e.id = epr.event_id
  WHERE epr.id = p_payment_id
    AND e.tenant_id = v_tenant_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Payment record not found';
  END IF;

  -- SELF-VERIFICATION BLOCK — must happen before any writes
  IF auth.uid() = v_record.user_id THEN
    RAISE EXCEPTION 'You cannot verify your own payment';
  END IF;

  v_old_status := v_record.status;

  CASE p_decision
    WHEN 'verify' THEN
      IF v_record.status != 'payment_submitted' THEN
        RAISE EXCEPTION 'Can only verify payments with status payment_submitted. Current: %', v_record.status;
      END IF;
      v_new_status := 'admin_verified';
    WHEN 'reject' THEN
      IF v_record.status NOT IN ('payment_submitted','pending_payment') THEN
        RAISE EXCEPTION 'Cannot reject payment in status %', v_record.status;
      END IF;
      v_new_status := 'failed';
    WHEN 'cancel' THEN
      IF v_record.status NOT IN ('pending_payment','payment_submitted') THEN
        RAISE EXCEPTION 'Cannot cancel payment in status %', v_record.status;
      END IF;
      v_new_status := 'cancelled';
    WHEN 'refund' THEN
      IF v_record.status NOT IN ('admin_verified','confirmed') THEN
        RAISE EXCEPTION 'Cannot refund payment in status %', v_record.status;
      END IF;
      v_new_status := 'refunded';
    ELSE
      RAISE EXCEPTION 'Invalid decision: %', p_decision;
  END CASE;

  -- Require notes for reject/cancel/refund
  IF p_decision IN ('reject','cancel','refund') AND (p_notes IS NULL OR length(trim(p_notes)) < 3) THEN
    RAISE EXCEPTION 'Notes are required for reject, cancel, and refund decisions';
  END IF;

  UPDATE public.event_payment_records
  SET status = v_new_status,
      verified_by = auth.uid(),
      verified_at = now(),
      verification_notes = COALESCE(p_notes, verification_notes),
      updated_at = now()
  WHERE id = p_payment_id
  RETURNING * INTO v_record;

  -- Canonical audit trail (activity_events)
  INSERT INTO public.activity_events (
    actor_id, actor_role, category, action_code, action_label,
    entity_type, entity_id, old_values, new_values, source, metadata, tenant_id
  ) VALUES (
    auth.uid(), public.get_user_role(auth.uid()), 'permission',
    'event_payment_' || p_decision,
    'Event payment ' || p_decision || ' by admin',
    'rsvp', v_record.id,
    jsonb_build_object('status', v_old_status),
    jsonb_build_object('status', v_new_status, 'verified_by', auth.uid()),
    'rpc',
    jsonb_build_object('payment_id', p_payment_id, 'event_id', v_record.event_id,
                       'user_id', v_record.user_id, 'notes', p_notes),
    v_tenant_id
  );

  -- Notify user on verify or refund
  IF v_new_status IN ('admin_verified','refunded') THEN
    INSERT INTO public.notifications (
      recipient_id, sender_id, title, message, type,
      event_id, module, metadata, is_bell_visible, tenant_id
    ) VALUES (
      v_record.user_id, auth.uid(),
      CASE WHEN v_new_status = 'admin_verified' THEN 'Payment Verified' ELSE 'Payment Refunded' END,
      CASE WHEN v_new_status = 'admin_verified'
           THEN 'Your payment has been verified and your registration is confirmed.'
           ELSE 'Your payment has been marked as refunded.' END,
      'event',
      v_record.event_id, 'events',
      jsonb_build_object('payment_id', v_record.id, 'amount', v_record.amount, 'currency', v_record.currency,
                         'payment_action', CASE WHEN v_new_status = 'admin_verified' THEN 'verified' ELSE 'refunded' END),
      true,
      v_tenant_id
    );
  END IF;

  RETURN v_record;
END;
$function$;

-- 6. admin_warn_user: tenant-scope target/group/report lookups and writes.
CREATE OR REPLACE FUNCTION public.admin_warn_user(
  p_target_user_id uuid,
  p_reason text,
  p_report_id uuid DEFAULT NULL::uuid,
  p_group_id uuid DEFAULT NULL::uuid
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_admin_id UUID := auth.uid();
  v_is_platform_admin BOOLEAN;
  v_can_warn BOOLEAN := false;
  v_target_role TEXT;
  v_current_warning_count INT;
  v_warning_id UUID;
  v_warned_until TIMESTAMPTZ := NOW() + INTERVAL '7 days';
  v_escalated BOOLEAN := false;
  v_tenant_id UUID := public.current_tenant_id();
BEGIN
  IF NOT public.is_feature_enabled('user_warnings_enabled') THEN
    RAISE EXCEPTION 'User warnings are currently disabled' USING ERRCODE = '42501';
  END IF;

  IF v_admin_id IS NULL THEN RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000'; END IF;

  v_is_platform_admin := public.is_platform_admin(v_admin_id);
  IF v_is_platform_admin THEN
    v_can_warn := true;
  ELSIF p_group_id IS NOT NULL THEN
    PERFORM id FROM public.groups WHERE id = p_group_id AND tenant_id = v_tenant_id;
    IF FOUND THEN
      v_can_warn := public.can_manage_group(p_group_id, v_admin_id);
    ELSE
      RAISE EXCEPTION 'Group not found';
    END IF;
  END IF;
  IF NOT v_can_warn THEN RAISE EXCEPTION 'You do not have permission to issue warnings' USING ERRCODE = '42501'; END IF;

  SELECT role INTO v_target_role
  FROM public.profiles
  WHERE id = p_target_user_id
    AND tenant_id = v_tenant_id;
  IF v_target_role IS NULL THEN RAISE EXCEPTION 'Target user not found'; END IF;
  IF v_target_role = 'super_admin' THEN RAISE EXCEPTION 'Super admins cannot be warned'; END IF;
  IF v_target_role = 'admin' AND NOT v_is_platform_admin THEN RAISE EXCEPTION 'Only platform admins can warn other admins'; END IF;
  IF p_reason IS NULL OR length(trim(p_reason)) = 0 THEN RAISE EXCEPTION 'Reason is required'; END IF;

  SELECT COALESCE(warning_count, 0) INTO v_current_warning_count
  FROM public.profiles
  WHERE id = p_target_user_id
    AND tenant_id = v_tenant_id;

  UPDATE public.profiles
  SET warned_until = v_warned_until,
      warning_reason = p_reason,
      warned_at = NOW(),
      warning_count = v_current_warning_count + 1
  WHERE id = p_target_user_id
    AND tenant_id = v_tenant_id;

  INSERT INTO public.user_warnings (user_id, reason, report_id, warned_by, warned_until)
  VALUES (p_target_user_id, p_reason, p_report_id, v_admin_id, v_warned_until)
  RETURNING id INTO v_warning_id;

  IF p_report_id IS NOT NULL THEN
    UPDATE public.reports
    SET status = 'actioned',
        resolution = 'warning',
        resolved_by = v_admin_id,
        resolution_notes = 'Warning issued: ' || p_reason,
        resolved_at = NOW(),
        updated_at = NOW()
    WHERE id = p_report_id
      AND tenant_id = v_tenant_id;
  END IF;

  INSERT INTO public.notifications (recipient_id, type, type_enum, module, title, body, message, metadata, tenant_id)
  VALUES (p_target_user_id, 'moderation_warning', 'moderation_warning'::public.notification_type_enum, 'moderation'::public.notification_module,
    'You have received a warning', 'Your messaging and group access has been suspended for 7 days. Reason: ' || p_reason,
    'Your messaging and group access has been suspended for 7 days. Reason: ' || p_reason,
    jsonb_build_object('warning_id', v_warning_id, 'reason', p_reason, 'warned_until', v_warned_until),
    v_tenant_id);

  IF v_current_warning_count + 1 >= 3 THEN
    v_escalated := true;
    INSERT INTO public.notifications (recipient_id, type, type_enum, module, title, body, message, metadata, tenant_id)
    SELECT p.id, 'moderation_escalation', 'moderation_escalation'::public.notification_type_enum, 'moderation'::public.notification_module,
      'User has 3 warnings — review for block', 'User has received ' || (v_current_warning_count + 1) || ' warnings. Consider blocking this user.',
      'User has received ' || (v_current_warning_count + 1) || ' warnings. Consider blocking this user.',
      jsonb_build_object('target_user_id', p_target_user_id, 'warning_count', v_current_warning_count + 1),
      v_tenant_id
    FROM public.profiles p
    WHERE p.role IN ('admin', 'super_admin')
      AND p.is_active = true
      AND COALESCE(p.is_deleted, false) = false
      AND p.tenant_id = v_tenant_id;
  END IF;

  INSERT INTO public.admin_actions (admin_id, action_type, target_type, target_id, description, metadata, tenant_id)
  VALUES (v_admin_id, 'warn_user', 'user', p_target_user_id, 'Issued 7-day warning for: ' || p_reason,
    jsonb_build_object('warning_id', v_warning_id, 'reason', p_reason, 'report_id', p_report_id, 'group_id', p_group_id, 'warning_count', v_current_warning_count + 1, 'escalated', v_escalated),
    v_tenant_id);

  INSERT INTO public.activity_events (actor_id, category, action_code, action_label, entity_type, entity_id, metadata, tenant_id)
  VALUES (v_admin_id, 'permission', 'user_warned', 'Warned user', 'profile', p_target_user_id,
    jsonb_build_object('reason', p_reason, 'warned_until', v_warned_until, 'warning_count', v_current_warning_count + 1),
    v_tenant_id);

  RETURN jsonb_build_object('success', true, 'warning_id', v_warning_id, 'warned_until', v_warned_until, 'warning_count', v_current_warning_count + 1, 'escalated', v_escalated);
END;
$function$;

COMMIT;
