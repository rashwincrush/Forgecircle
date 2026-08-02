-- Missing module RPCs extracted from draft_module_rpcs_consolidation.sql

CREATE OR REPLACE FUNCTION "public"."admin_create_invitation"("p_email" "text", "p_role" "public"."app_role_enum", "p_first_name" "text" DEFAULT NULL::"text", "p_last_name" "text" DEFAULT NULL::"text", "p_department_id" "uuid" DEFAULT NULL::"uuid", "p_metadata" "jsonb" DEFAULT '{}'::"jsonb", "p_expires_days" integer DEFAULT 7) RETURNS "jsonb"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_admin_id uuid := auth.uid();
  v_invitation public.user_invitations;
  v_token text;
BEGIN
  IF NOT public.app_is_admin() THEN
    RAISE EXCEPTION 'Only admins can create invitations' USING ERRCODE = '42501';
  END IF;

  -- Check for existing pending invitation
  SELECT * INTO v_invitation FROM public.user_invitations
  WHERE email = lower(trim(p_email)) AND status = 'pending'
  LIMIT 1;

  IF FOUND THEN
    RAISE EXCEPTION 'A pending invitation already exists for %', p_email
      USING ERRCODE = 'P0001';
  END IF;

  v_token := encode(gen_random_bytes(32), 'hex');

  INSERT INTO public.user_invitations (
    email, role, inviter_id, token, status,
    first_name, last_name, department_id, metadata, expires_at
  ) VALUES (
    lower(trim(p_email)), p_role, v_admin_id, v_token, 'pending',
    p_first_name, p_last_name, p_department_id, p_metadata,
    now() + (p_expires_days || ' days')::interval
  ) RETURNING * INTO v_invitation;

  -- Log activity
  INSERT INTO public.activity_events (
    actor_id, actor_role, category, action_code, action_label,
    entity_type, entity_id, entity_name, metadata, source
  )
  SELECT
    v_admin_id,
    p_role::text,
    'permission'::public.activity_category,
    'invitation_created',
    'Admin invited ' || v_invitation.email,
    'profile'::public.activity_entity_type,
    v_invitation.id,
    v_invitation.email,
    jsonb_build_object(
      'invitee_email', v_invitation.email,
      'invited_role', v_invitation.role::text
    ),
    'backend'
  FROM public.profiles p
  WHERE p.id = v_admin_id;

  RETURN jsonb_build_object(
    'id', v_invitation.id,
    'email', v_invitation.email,
    'role', v_invitation.role::text,
    'token', v_invitation.token,
    'status', v_invitation.status,
    'expires_at', v_invitation.expires_at
  );
END;
$$;



CREATE OR REPLACE FUNCTION "public"."admin_resend_invitation"("p_invitation_id" "uuid") RETURNS "jsonb"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_admin_id uuid := auth.uid();
  v_invitation public.user_invitations;
  v_new_token text;
BEGIN
  IF NOT public.app_is_admin() THEN
    RAISE EXCEPTION 'Only admins can resend invitations' USING ERRCODE = '42501';
  END IF;

  SELECT * INTO v_invitation FROM public.user_invitations WHERE id = p_invitation_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Invitation not found' USING ERRCODE = 'P0002';
  END IF;

  IF v_invitation.status NOT IN ('pending', 'expired') THEN
    RAISE EXCEPTION 'Only pending or expired invitations can be resent (current: %)', v_invitation.status
      USING ERRCODE = 'P0001';
  END IF;

  -- Generate new token and reset expiry
  v_new_token := encode(gen_random_bytes(32), 'hex');

  UPDATE public.user_invitations
  SET token = v_new_token,
      status = 'pending',
      expires_at = now() + interval '7 days',
      updated_at = now()
  WHERE id = p_invitation_id
  RETURNING * INTO v_invitation;

  -- Log activity
  INSERT INTO public.activity_events (
    actor_id, actor_role, category, action_code, action_label,
    entity_type, entity_id, entity_name, metadata, source
  )
  SELECT
    v_admin_id,
    p.role::text,
    'permission'::public.activity_category,
    'invitation_resent',
    'Admin resent invitation for ' || v_invitation.email,
    'profile'::public.activity_entity_type,
    v_invitation.id,
    v_invitation.email,
    jsonb_build_object(
      'invitee_email', v_invitation.email,
      'invited_role', v_invitation.role::text,
      'new_token', v_new_token
    ),
    'backend'
  FROM public.profiles p
  WHERE p.id = v_admin_id;

  RETURN jsonb_build_object(
    'id', v_invitation.id,
    'email', v_invitation.email,
    'role', v_invitation.role::text,
    'token', v_invitation.token,
    'status', v_invitation.status,
    'expires_at', v_invitation.expires_at
  );
END;
$$;



CREATE OR REPLACE FUNCTION "public"."admin_revoke_invitation"("p_invitation_id" "uuid", "p_reason" "text" DEFAULT NULL::"text") RETURNS "jsonb"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_admin_id uuid := auth.uid();
  v_invitation public.user_invitations;
BEGIN
  IF NOT public.app_is_admin() THEN
    RAISE EXCEPTION 'Only admins can revoke invitations' USING ERRCODE = '42501';
  END IF;

  SELECT * INTO v_invitation FROM public.user_invitations WHERE id = p_invitation_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Invitation not found' USING ERRCODE = 'P0002';
  END IF;

  IF v_invitation.status != 'pending' THEN
    RAISE EXCEPTION 'Only pending invitations can be revoked (current: %)', v_invitation.status
      USING ERRCODE = 'P0001';
  END IF;

  UPDATE public.user_invitations
  SET status = 'revoked', revoked_at = now(), revoked_by = v_admin_id,
      metadata = metadata || jsonb_build_object('revoke_reason', p_reason)
  WHERE id = p_invitation_id
  RETURNING * INTO v_invitation;

  -- Log activity
  INSERT INTO public.activity_events (
    actor_id, actor_role, category, action_code, action_label,
    entity_type, entity_id, entity_name, metadata, source
  )
  SELECT
    v_admin_id,
    p.role::text,
    'permission'::public.activity_category,
    'invitation_revoked',
    'Admin revoked invitation for ' || v_invitation.email,
    'profile'::public.activity_entity_type,
    v_invitation.id,
    v_invitation.email,
    jsonb_build_object(
      'invitee_email', v_invitation.email,
      'invited_role', v_invitation.role::text,
      'reason', p_reason
    ),
    'backend'
  FROM public.profiles p
  WHERE p.id = v_admin_id;

  RETURN jsonb_build_object('id', v_invitation.id, 'status', v_invitation.status);
END;
$$;



CREATE OR REPLACE FUNCTION public.approve_super_admin_change(
  p_request_id uuid,
  p_rejection_reason text DEFAULT NULL
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_actor uuid := auth.uid();
  v_request public.super_admin_role_changes%ROWTYPE;
  v_default_tenant_id uuid;
  v_result jsonb;
BEGIN
  IF v_actor IS NULL THEN
    RAISE EXCEPTION 'Authentication required'
      USING ERRCODE = '42501';
  END IF;

  IF NOT public.is_admin_like(v_actor) THEN
    RAISE EXCEPTION 'Admin access required'
      USING ERRCODE = '42501';
  END IF;

  IF p_request_id IS NULL THEN
    RAISE EXCEPTION 'request_id is required'
      USING ERRCODE = '23502';
  END IF;

  SELECT * INTO v_request
  FROM public.super_admin_role_changes
  WHERE id = p_request_id;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Request not found'
      USING ERRCODE = 'P0002';
  END IF;

  IF v_request.status != 'pending' THEN
    RAISE EXCEPTION 'Request is not pending'
      USING ERRCODE = '23503';
  END IF;

  IF v_request.requested_by = v_actor THEN
    RAISE EXCEPTION 'Cannot approve your own request'
      USING ERRCODE = '42501';
  END IF;

  IF v_request.expires_at < now() THEN
    RAISE EXCEPTION 'Request has expired'
      USING ERRCODE = '23503';
  END IF;

  IF p_rejection_reason IS NOT NULL AND p_rejection_reason <> '' THEN
    UPDATE public.super_admin_role_changes
    SET
      status     = 'rejected',
      reason     = p_rejection_reason,
      updated_at = now()
    WHERE id = p_request_id
    RETURNING to_jsonb(public.super_admin_role_changes.*) INTO v_result;

    RETURN v_result;
  END IF;

  SELECT default_tenant_id INTO v_default_tenant_id
  FROM public.profiles
  WHERE id = v_request.target_user_id;

  IF v_request.new_role = 'super_admin' THEN
    UPDATE public.platform_memberships
    SET is_active = false
    WHERE user_id = v_request.target_user_id;

    INSERT INTO public.platform_memberships (
      user_id,
      platform_role,
      is_active,
      granted_by
    )
    VALUES (
      v_request.target_user_id,
      'platform_owner',
      true,
      v_actor
    )
    ON CONFLICT (user_id, platform_role) DO UPDATE
    SET is_active = true,
        granted_by = v_actor;

    IF v_default_tenant_id IS NOT NULL THEN
      UPDATE public.tenant_memberships
      SET tenant_role = 'admin',
          is_active   = true
      WHERE user_id = v_request.target_user_id
        AND tenant_id = v_default_tenant_id;
    END IF;

  ELSIF v_request.new_role = 'admin' THEN
    UPDATE public.platform_memberships
    SET is_active = false
    WHERE user_id = v_request.target_user_id;

    IF v_default_tenant_id IS NOT NULL THEN
      UPDATE public.tenant_memberships
      SET tenant_role = 'tenant_admin',
          is_active   = true
      WHERE user_id = v_request.target_user_id
        AND tenant_id = v_default_tenant_id;
    END IF;
  END IF;

  UPDATE public.super_admin_role_changes
  SET
    status     = 'approved',
    updated_at = now()
  WHERE id = p_request_id
  RETURNING to_jsonb(public.super_admin_role_changes.*) INTO v_result;

  RETURN v_result;
END;
$$;



CREATE OR REPLACE FUNCTION "public"."check_account_lockout"("p_email" "text") RETURNS TABLE("is_locked" boolean, "remaining_seconds" integer, "failed_count" bigint)
    LANGUAGE "sql" SECURITY DEFINER
    SET "search_path" TO 'public', 'auth', 'extensions', 'pg_temp'
    AS $$
  SELECT
    COALESCE(locked_until > now(), false) AS is_locked,
    GREATEST(0, EXTRACT(EPOCH FROM (COALESCE(locked_until, now()) - now()))::integer) AS remaining_seconds,
    COALESCE(attempt_count, 0)::bigint AS failed_count
  FROM failed_login_attempts
  WHERE email = lower(p_email)
  LIMIT 1;
$$;



CREATE OR REPLACE FUNCTION "public"."check_password_history"("p_password_hash" "text", "p_history_count" integer DEFAULT 5) RETURNS boolean
    LANGUAGE "sql" SECURITY DEFINER
    SET "search_path" TO 'public', 'auth', 'extensions', 'pg_temp'
    AS $$
  SELECT NOT EXISTS(
    SELECT 1 FROM password_history
    WHERE user_id = auth.uid()
      AND password_hash = p_password_hash
    ORDER BY created_at DESC
    LIMIT p_history_count
  );
$$;



CREATE OR REPLACE FUNCTION "public"."confirm_event_payment"("p_payment_id" "uuid") RETURNS "public"."event_payment_records"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public'
    AS $$
DECLARE
  v_record public.event_payment_records;
  v_old_status public.event_payment_status;
BEGIN
  IF NOT public.app_is_admin_of(auth.uid()) THEN
    RAISE EXCEPTION 'Admin access required';
  END IF;

  SELECT * INTO v_record FROM public.event_payment_records WHERE id = p_payment_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Payment record not found';
  END IF;
  IF v_record.status != 'admin_verified' THEN
    RAISE EXCEPTION 'Can only confirm admin_verified payments. Current: %', v_record.status;
  END IF;

  -- SELF-VERIFICATION BLOCK — must happen before any writes
  IF auth.uid() = v_record.user_id THEN
    RAISE EXCEPTION 'You cannot confirm your own payment';
  END IF;

  v_old_status := v_record.status;

  UPDATE public.event_payment_records
  SET status = 'confirmed', updated_at = now()
  WHERE id = p_payment_id
  RETURNING * INTO v_record;

  INSERT INTO public.activity_events (
    actor_id, actor_role, category, action_code, action_label,
    entity_type, entity_id, old_values, new_values, source, metadata
  ) VALUES (
    auth.uid(), public.get_user_role(auth.uid()), 'permission',
    'event_payment_confirmed', 'Event payment confirmed',
    'rsvp', v_record.id,
    jsonb_build_object('status', v_old_status),
    jsonb_build_object('status', 'confirmed'), 'rpc',
    jsonb_build_object('payment_id', p_payment_id, 'event_id', v_record.event_id)
  );

  RETURN v_record;
END;
$$;



CREATE OR REPLACE FUNCTION "public"."get_user_sessions"() RETURNS TABLE("id" "uuid", "device_info" "text", "ip_address" "inet", "last_active_at" timestamp with time zone, "created_at" timestamp with time zone)
    LANGUAGE "sql" SECURITY DEFINER
    SET "search_path" TO 'public', 'auth', 'extensions', 'pg_temp'
    AS $$
  SELECT id, device_info, ip_address, last_active_at, created_at
  FROM user_sessions
  WHERE user_id = (SELECT auth.uid() AS uid)
    AND last_active_at > now() - interval '24 hours'
  ORDER BY last_active_at DESC;
$$;



CREATE OR REPLACE FUNCTION "public"."submit_event_feedback"("p_event_id" "uuid", "p_overall_rating" smallint, "p_content_rating" smallint DEFAULT NULL::smallint, "p_speakers_rating" smallint DEFAULT NULL::smallint, "p_logistics_rating" smallint DEFAULT NULL::smallint, "p_venue_rating" smallint DEFAULT NULL::smallint, "p_communication_rating" smallint DEFAULT NULL::smallint, "p_worked_well" "text" DEFAULT NULL::"text", "p_could_improve" "text" DEFAULT NULL::"text", "p_interest_level" "text" DEFAULT NULL::"text", "p_future_suggestions" "text" DEFAULT NULL::"text") RETURNS "jsonb"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_user_id uuid := auth.uid();
  v_interest feedback_interest_level;
  v_interest_text text;
  v_result_id uuid;
  v_rsvp text;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Auth required' USING ERRCODE = '28000';
  END IF;

  -- Already submitted? Disallow edits entirely
  IF EXISTS (
    SELECT 1 FROM public.event_feedback ef
    WHERE ef.event_id = p_event_id AND ef.user_id = v_user_id
  ) THEN
    RAISE EXCEPTION 'Feedback already submitted and cannot be edited' USING ERRCODE = '23505';
  END IF;

  -- Check user has RSVP/attendance
  IF NOT EXISTS (
    SELECT 1 FROM public.event_rsvps WHERE event_id = p_event_id AND user_id = v_user_id
  ) AND NOT EXISTS (
    SELECT 1 FROM public.event_attendees WHERE event_id = p_event_id AND user_id = v_user_id
  ) THEN
    RAISE EXCEPTION 'Only attendees can submit feedback' USING ERRCODE = '42501';
  END IF;

  -- Check event started
  IF NOT EXISTS (
    SELECT 1 FROM public.events e
    WHERE e.id = p_event_id AND (e.start_date < now() OR e.start_at < now())
  ) THEN
    RAISE EXCEPTION 'Feedback can only be submitted after the event starts' USING ERRCODE = 'check_violation';
  END IF;

  -- Validate rating
  IF p_overall_rating IS NULL OR p_overall_rating < 1 OR p_overall_rating > 5 THEN
    RAISE EXCEPTION 'Overall rating must be between 1 and 5' USING ERRCODE = 'check_violation';
  END IF;

  -- Normalize interest level aliases
  IF p_interest_level IS NOT NULL THEN
    v_interest_text := lower(replace(trim(p_interest_level), ' ', '_'));
    IF v_interest_text IN ('maybe', 'interested') THEN
      v_interest_text := 'somewhat_interested';
    END IF;
    IF v_interest_text NOT IN ('very_interested', 'somewhat_interested', 'not_interested') THEN
      RAISE EXCEPTION 'Invalid interest level' USING ERRCODE = '23514';
    END IF;
    v_interest := v_interest_text::feedback_interest_level;
  ELSE
    v_interest := NULL;
  END IF;

  -- Snapshot RSVP status at submit time (for admin reports)
  SELECT a.attendance_status
  INTO v_rsvp
  FROM public.event_attendees a
  WHERE a.event_id = p_event_id AND a.user_id = v_user_id
  LIMIT 1;
  IF v_rsvp IS NULL THEN
    SELECT r.attendance_status
    INTO v_rsvp
    FROM public.event_rsvps r
    WHERE r.event_id = p_event_id AND r.user_id = v_user_id
    LIMIT 1;
  END IF;

  -- Insert only (no updates allowed)
  INSERT INTO public.event_feedback (
    event_id, user_id,
    overall_rating, content_rating, speakers_rating, logistics_rating, venue_rating, communication_rating,
    worked_well, could_improve, interest_level, future_suggestions, rsvp_status
  ) VALUES (
    p_event_id, v_user_id,
    p_overall_rating, p_content_rating, p_speakers_rating, p_logistics_rating, p_venue_rating, p_communication_rating,
    p_worked_well, p_could_improve, v_interest, p_future_suggestions, v_rsvp
  )
  RETURNING id INTO v_result_id;

  RETURN jsonb_build_object('success', true, 'id', v_result_id);
END;
$$;



CREATE OR REPLACE FUNCTION "public"."upsert_my_achievement"("p_id" "uuid" DEFAULT NULL::"uuid", "p_category" "text" DEFAULT NULL::"text", "p_title" "text" DEFAULT NULL::"text", "p_issuer" "text" DEFAULT NULL::"text", "p_date_awarded" "date" DEFAULT NULL::"date", "p_url" "text" DEFAULT NULL::"text", "p_description" "text" DEFAULT NULL::"text") RETURNS "jsonb"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_profile_id uuid := auth.uid();
  v_result_id uuid;
  v_category achievement_category;
  v_year int;
BEGIN
  -- Validate title
  IF p_title IS NULL OR trim(p_title) = '' THEN
    RAISE EXCEPTION 'Title is required' USING ERRCODE = 'check_violation';
  END IF;

  -- Validate / cast category
  IF p_category IS NOT NULL THEN
    BEGIN
      v_category := p_category::achievement_category;
    EXCEPTION WHEN invalid_text_representation THEN
      RAISE EXCEPTION 'Invalid category. Must be: award, publication, patent, or certification' USING ERRCODE = 'check_violation';
    END;
  END IF;

  -- Derive year from date_awarded if present
  IF p_date_awarded IS NOT NULL THEN
    v_year := EXTRACT(YEAR FROM p_date_awarded)::int;
  ELSE
    v_year := NULL;
  END IF;

  -- Validate year if derived
  IF v_year IS NOT NULL AND (v_year < 1900 OR v_year > EXTRACT(YEAR FROM now())::int + 5) THEN
    RAISE EXCEPTION 'Invalid year' USING ERRCODE = 'check_violation';
  END IF;

  -- Validate URL format if provided
  IF p_url IS NOT NULL AND p_url !~ '^https?://' THEN
    RAISE EXCEPTION 'URL must start with http:// or https://' USING ERRCODE = 'check_violation';
  END IF;

  IF p_id IS NOT NULL THEN
    -- Update existing
    UPDATE public.profile_achievements
    SET category     = COALESCE(v_category, category),
        title        = COALESCE(trim(p_title), title),
        organization = p_issuer,
        year         = v_year,
        url          = p_url,
        description  = p_description,
        updated_at   = now()
    WHERE id = p_id AND profile_id = v_profile_id
    RETURNING id INTO v_result_id;

    IF v_result_id IS NULL THEN
      RAISE EXCEPTION 'Achievement not found or not owned by you' USING ERRCODE = '42501';
    END IF;
  ELSE
    -- Insert new (category required for insert)
    IF v_category IS NULL THEN
      RAISE EXCEPTION 'Category is required for new achievements' USING ERRCODE = 'check_violation';
    END IF;

    INSERT INTO public.profile_achievements (
      profile_id,
      category,
      title,
      organization,
      year,
      url,
      description
    )
    VALUES (
      v_profile_id,
      v_category,
      trim(p_title),
      p_issuer,
      v_year,
      p_url,
      p_description
    )
    RETURNING id INTO v_result_id;
  END IF;

  RETURN jsonb_build_object('success', true, 'id', v_result_id);
END;
$$;



CREATE OR REPLACE FUNCTION "public"."validate_invitation_token"("p_token" "text") RETURNS "jsonb"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_invitation public.user_invitations;
BEGIN
  -- Auto-expire
  PERFORM public.auto_expire_invitations();

  SELECT * INTO v_invitation
  FROM public.user_invitations
  WHERE token = p_token
  LIMIT 1;

  IF NOT FOUND THEN
    RETURN jsonb_build_object('valid', false, 'reason', 'Token not found');
  END IF;

  IF v_invitation.status = 'accepted' THEN
    RETURN jsonb_build_object('valid', false, 'reason', 'This invitation has already been used');
  END IF;

  IF v_invitation.status = 'revoked' THEN
    RETURN jsonb_build_object('valid', false, 'reason', 'This invitation has been revoked');
  END IF;

  IF v_invitation.status = 'expired' OR v_invitation.expires_at < now() THEN
    RETURN jsonb_build_object('valid', false, 'reason', 'This invitation has expired');
  END IF;

  -- Valid invitation
  RETURN jsonb_build_object(
    'valid', true,
    'email', v_invitation.email,
    'role', v_invitation.role::text,
    'first_name', v_invitation.first_name,
    'last_name', v_invitation.last_name,
    'department_id', v_invitation.department_id,
    'invitation_id', v_invitation.id,
    'expires_at', v_invitation.expires_at
  );
END;
$$;



CREATE OR REPLACE FUNCTION "public"."verify_event_payment"("p_payment_id" "uuid", "p_decision" "text", "p_notes" "text" DEFAULT NULL::"text") RETURNS "public"."event_payment_records"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public'
    AS $$
DECLARE
  v_record public.event_payment_records;
  v_old_status public.event_payment_status;
  v_new_status public.event_payment_status;
BEGIN
  IF NOT public.app_is_admin_of(auth.uid()) THEN
    RAISE EXCEPTION 'Admin access required';
  END IF;

  SELECT * INTO v_record FROM public.event_payment_records WHERE id = p_payment_id;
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

  -- Canonical audit trail (activity_events) — this INSERT survives because
  -- the self-verify check already passed and no exception follows it.
  INSERT INTO public.activity_events (
    actor_id, actor_role, category, action_code, action_label,
    entity_type, entity_id, old_values, new_values, source, metadata
  ) VALUES (
    auth.uid(), public.get_user_role(auth.uid()), 'permission',
    'event_payment_' || p_decision,
    'Event payment ' || p_decision || ' by admin',
    'rsvp', v_record.id,
    jsonb_build_object('status', v_old_status),
    jsonb_build_object('status', v_new_status, 'verified_by', auth.uid()),
    'rpc',
    jsonb_build_object('payment_id', p_payment_id, 'event_id', v_record.event_id,
                       'user_id', v_record.user_id, 'notes', p_notes)
  );

  -- Notify user on verify or refund
  IF v_new_status IN ('admin_verified','refunded') THEN
    INSERT INTO public.notifications (
      recipient_id, sender_id, title, message, type,
      event_id, module, metadata, is_bell_visible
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
      true
    );
  END IF;

  RETURN v_record;
END;
$$;



