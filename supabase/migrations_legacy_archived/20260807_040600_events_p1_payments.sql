-- Migration: 20260807_040600_events_p1_payments
-- Purpose: Fix payment role gate and couple payment verification to attendance.

-- Helper: promote a waitlisted attendee to confirmed once payment is verified
CREATE OR REPLACE FUNCTION public.promote_event_attendee_after_payment(
  p_event_id uuid,
  p_user_id uuid
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
BEGIN
  UPDATE public.event_attendees
  SET attendance_status = 'going',
      is_waitlisted = false,
      updated_at = now()
  WHERE event_id = p_event_id
    AND user_id = p_user_id;

  UPDATE public.event_rsvps
  SET attendance_status = 'going',
      updated_at = now()
  WHERE event_id = p_event_id
    AND user_id = p_user_id;

  -- If no event_rsvps row exists, create one so the volunteer flag is preserved if needed later
  IF NOT FOUND THEN
    INSERT INTO public.event_rsvps (event_id, user_id, attendance_status, wants_to_volunteer, tenant_id)
    SELECT p_event_id, p_user_id, 'going', false, e.tenant_id
    FROM public.events e
    WHERE e.id = p_event_id;
  END IF;
END;
$$;

-- 1. Fix get_event_payment_info: allow students when event allows it and package supports it
CREATE OR REPLACE FUNCTION public.get_event_payment_info(p_event_id uuid)
RETURNS public.event_payment_settings
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
DECLARE
  v_settings public.event_payment_settings;
  v_event record;
  v_role text;
  v_approval_status text;
BEGIN
  IF public.is_user_blocked(auth.uid()) THEN
    RAISE EXCEPTION 'Your account is blocked';
  END IF;

  SELECT e.id, e.approval_status, e.is_published, e.tenant_id, e.allow_students
  INTO v_event
  FROM public.events e
  WHERE e.id = p_event_id AND e.is_deleted = false;

  IF v_event.id IS NULL THEN
    RAISE EXCEPTION 'Event not found';
  END IF;

  IF v_event.tenant_id IS DISTINCT FROM public.current_tenant_id() THEN
    RAISE EXCEPTION 'Cross-tenant access denied';
  END IF;

  -- Admin/owner can always get payment info
  IF NOT public.is_admin_or_event_owner(p_event_id) THEN
    IF NOT public.is_event_visible_to_user(p_event_id) THEN
      RAISE EXCEPTION 'Event is not visible to you';
    END IF;
  END IF;

  SELECT tm.tenant_role::text, p.approval_status::text
  INTO v_role, v_approval_status
  FROM public.tenant_memberships tm
  JOIN public.profiles p ON p.id = tm.user_id
  WHERE tm.user_id = auth.uid()
    AND tm.tenant_id = public.current_tenant_id()
    AND tm.is_active = true
  LIMIT 1;

  IF v_role IS NULL THEN
    RAISE EXCEPTION 'No active membership found';
  END IF;

  IF v_approval_status = 'rejected' THEN
    RAISE EXCEPTION 'Your profile has been rejected';
  END IF;

  IF v_approval_status = 'pending' THEN
    RAISE EXCEPTION 'Your profile is pending approval';
  END IF;

  -- Alumni are always allowed; students are allowed if the event and package support it
  IF v_role = 'student' THEN
    IF NOT public.is_content_visible_to_student(v_event.allow_students, true, true) THEN
      RAISE EXCEPTION 'Event payments are not open to students for this event';
    END IF;
  ELSIF v_role NOT IN ('alumni', 'admin', 'super_admin', 'platform_admin') THEN
    RAISE EXCEPTION 'Event payments are restricted to alumni and students';
  END IF;

  PERFORM public.require_feature_flag('event_payments_enabled');

  SELECT eps.* INTO v_settings
  FROM public.event_payment_settings eps
  WHERE eps.event_id = p_event_id;

  IF NOT FOUND OR v_settings.payment_mode = 'none' THEN
    RAISE EXCEPTION 'Payments are not required for this event';
  END IF;

  RETURN v_settings;
END;
$$;

-- 2. Fix submit_event_payment: allow students, verify visibility, use event tenant, enforce tenant
CREATE OR REPLACE FUNCTION public.submit_event_payment(
  p_event_id uuid,
  p_proof_reference text,
  p_proof_notes text DEFAULT NULL::text,
  p_proof_upload_url text DEFAULT NULL::text
)
RETURNS public.event_payment_records
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
DECLARE
  v_settings public.event_payment_settings;
  v_record public.event_payment_records;
  v_event record;
  v_role text;
  v_approval_status text;
  v_tenant uuid := public.current_tenant_id();
BEGIN
  PERFORM public.require_feature_flag('event_payments_enabled');

  IF NOT public.check_payment_rate_limit(auth.uid(), 'submit_event_payment', 10, 60) THEN
    RAISE EXCEPTION 'Too many payment submission attempts. Please try again later.';
  END IF;

  IF public.is_user_blocked(auth.uid()) THEN
    RAISE EXCEPTION 'Your account is blocked and cannot submit payments';
  END IF;

  SELECT e.id, e.approval_status, e.is_published, e.tenant_id, e.allow_students
  INTO v_event
  FROM public.events e
  WHERE e.id = p_event_id AND e.is_deleted = false;

  IF v_event.id IS NULL THEN
    RAISE EXCEPTION 'Event not found';
  END IF;

  IF v_event.tenant_id IS DISTINCT FROM v_tenant THEN
    RAISE EXCEPTION 'Cross-tenant access denied';
  END IF;

  IF NOT public.is_event_visible_to_user(p_event_id) AND NOT public.is_admin_or_event_owner(p_event_id) THEN
    RAISE EXCEPTION 'Event is not open for registration';
  END IF;

  SELECT tm.tenant_role::text, p.approval_status::text
  INTO v_role, v_approval_status
  FROM public.tenant_memberships tm
  JOIN public.profiles p ON p.id = tm.user_id
  WHERE tm.user_id = auth.uid()
    AND tm.tenant_id = v_tenant
    AND tm.is_active = true
  LIMIT 1;

  IF v_role IS NULL THEN
    RAISE EXCEPTION 'Profile not found';
  END IF;

  IF v_approval_status = 'rejected' THEN
    RAISE EXCEPTION 'Your profile has been rejected and cannot submit payments';
  END IF;

  IF v_approval_status = 'pending' THEN
    RAISE EXCEPTION 'Your profile is pending approval. Please wait for admin approval before making a payment.';
  END IF;

  IF v_role = 'student' THEN
    IF NOT public.is_content_visible_to_student(v_event.allow_students, true, true) THEN
      RAISE EXCEPTION 'Event payments are not open to students for this event';
    END IF;
  ELSIF v_role NOT IN ('alumni', 'admin', 'super_admin', 'platform_admin') THEN
    RAISE EXCEPTION 'Event payments are restricted to alumni and students';
  END IF;

  SELECT * INTO v_settings FROM public.event_payment_settings WHERE event_id = p_event_id;

  IF NOT FOUND OR v_settings.payment_mode = 'none' THEN
    RAISE EXCEPTION 'Payments are not required for this event';
  END IF;

  IF v_settings.payment_mode = 'mock' AND NOT public.is_mock_payment_allowed() THEN
    RAISE EXCEPTION 'Mock payments are not allowed in production';
  END IF;

  SELECT * INTO v_record FROM public.event_payment_records
  WHERE event_id = p_event_id AND user_id = auth.uid() AND status IN ('pending_payment','payment_submitted','admin_verified','confirmed');

  IF FOUND THEN
    UPDATE public.event_payment_records
    SET proof_reference = p_proof_reference,
        proof_notes = COALESCE(p_proof_notes, proof_notes),
        proof_upload_url = COALESCE(p_proof_upload_url, proof_upload_url),
        status = 'payment_submitted',
        submitted_at = now(),
        updated_at = now(),
        tenant_id = v_tenant
    WHERE id = v_record.id
    RETURNING * INTO v_record;
  ELSE
    INSERT INTO public.event_payment_records (
      event_id, user_id, amount, currency, status,
      proof_reference, proof_notes, proof_upload_url,
      submitted_at, tenant_id
    ) VALUES (
      p_event_id, auth.uid(), v_settings.amount, v_settings.currency, 'payment_submitted',
      p_proof_reference, p_proof_notes, p_proof_upload_url,
      now(), v_tenant
    )
    RETURNING * INTO v_record;
  END IF;

  -- Payment-attendance coupling: if user has already RSVPed, keep them waitlisted until verified
  UPDATE public.event_attendees
  SET is_waitlisted = true,
      attendance_status = 'registered',
      updated_at = now()
  WHERE event_id = p_event_id
    AND user_id = auth.uid()
    AND is_waitlisted = false;

  INSERT INTO public.activity_events (
    actor_id, actor_role, category, action_code, action_label,
    entity_type, entity_id, source, metadata
  ) VALUES (
    auth.uid(), v_role, 'create', 'event_payment_submitted', 'Event payment submitted',
    'rsvp', v_record.id, 'rpc',
    jsonb_build_object('event_id', p_event_id, 'amount', v_settings.amount, 'currency', v_settings.currency, 'payment_mode', v_settings.payment_mode)
  );

  RETURN v_record;
END;
$$;

-- 3. Fix verify_event_payment: promote attendee on verify, use dispatch_notification
CREATE OR REPLACE FUNCTION public.verify_event_payment(
  p_payment_id uuid,
  p_decision text,
  p_notes text DEFAULT NULL::text
)
RETURNS public.event_payment_records
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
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

  -- Payment-attendance coupling: promote on verify
  IF v_new_status = 'admin_verified' THEN
    PERFORM public.promote_event_attendee_after_payment(v_record.event_id, v_record.user_id);
  END IF;

  -- Notify user on verify or refund
  IF v_new_status IN ('admin_verified','refunded') THEN
    PERFORM public.dispatch_notification(
      p_recipient_id := v_record.user_id,
      p_type := 'event',
      p_title := CASE WHEN v_new_status = 'admin_verified' THEN 'Payment Verified' ELSE 'Payment Refunded' END,
      p_message := CASE WHEN v_new_status = 'admin_verified'
                        THEN 'Your payment has been verified and your registration is confirmed.'
                        ELSE 'Your payment has been marked as refunded.' END,
      p_link := '/events/' || v_record.event_id::text,
      p_metadata := jsonb_build_object('payment_id', v_record.id, 'amount', v_record.amount, 'currency', v_record.currency,
                                       'payment_action', CASE WHEN v_new_status = 'admin_verified' THEN 'verified' ELSE 'refunded' END),
      p_sender_id := auth.uid()
    );
  END IF;

  RETURN v_record;
END;
$$;

-- 4. Fix confirm_event_payment: promote attendee on confirm
CREATE OR REPLACE FUNCTION public.confirm_event_payment(p_payment_id uuid)
RETURNS public.event_payment_records
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
DECLARE
  v_record public.event_payment_records;
  v_old_status public.event_payment_status;
  v_tenant uuid := public.current_tenant_id();
BEGIN
  PERFORM public.require_feature_flag('event_payments_enabled');

  IF NOT public.app_is_admin_of(auth.uid()) THEN
    RAISE EXCEPTION 'Admin access required';
  END IF;

  SELECT * INTO v_record FROM public.event_payment_records
  WHERE id = p_payment_id AND tenant_id = v_tenant;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Payment record not found';
  END IF;
  IF v_record.status != 'admin_verified' THEN
    RAISE EXCEPTION 'Can only confirm admin_verified payments. Current: %', v_record.status;
  END IF;

  IF auth.uid() = v_record.user_id THEN
    RAISE EXCEPTION 'You cannot confirm your own payment';
  END IF;

  v_old_status := v_record.status;

  UPDATE public.event_payment_records
  SET status = 'confirmed', updated_at = now()
  WHERE id = p_payment_id AND tenant_id = v_tenant
  RETURNING * INTO v_record;

  INSERT INTO public.activity_events (
    actor_id, actor_role, category, action_code, action_label,
    entity_type, entity_id, old_values, new_values, source, metadata, tenant_id
  ) VALUES (
    auth.uid(), public.get_user_role(auth.uid()), 'permission',
    'event_payment_confirmed', 'Event payment confirmed',
    'rsvp', v_record.id,
    jsonb_build_object('status', v_old_status),
    jsonb_build_object('status', 'confirmed'), 'rpc',
    jsonb_build_object('payment_id', p_payment_id, 'event_id', v_record.event_id),
    v_tenant
  );

  -- Payment-attendance coupling: promote on confirm as well
  PERFORM public.promote_event_attendee_after_payment(v_record.event_id, v_record.user_id);

  RETURN v_record;
END;
$$;

-- 5. Update upsert_event_rsvp to enforce payment-before-attendance
CREATE OR REPLACE FUNCTION public.upsert_event_rsvp(
  p_event_id uuid,
  p_user_id uuid,
  p_attendance_status text,
  p_is_waitlisted boolean,
  p_wants_to_volunteer boolean
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
DECLARE
  v_event record;
  v_tenant uuid := public.current_tenant_id();
  v_current_count integer;
  v_payment_required boolean;
  v_paid boolean;
BEGIN
  IF v_tenant IS NULL THEN
    RAISE EXCEPTION 'Tenant context missing' USING ERRCODE = 'P0002';
  END IF;

  IF p_user_id IS DISTINCT FROM auth.uid()
     AND NOT public.is_admin_or_event_owner(p_event_id) THEN
    RAISE EXCEPTION 'Forbidden' USING ERRCODE = '42501';
  END IF;

  SELECT id, title, tenant_id, max_attendees, allow_waitlist,
         is_published, approval_status, allow_students, is_deleted
  INTO v_event
  FROM public.events
  WHERE id = p_event_id;

  IF v_event.id IS NULL OR v_event.is_deleted = true THEN
    RAISE EXCEPTION 'Event not found' USING ERRCODE = 'P0002';
  END IF;

  IF v_event.tenant_id IS DISTINCT FROM v_tenant THEN
    RAISE EXCEPTION 'Cross-tenant access denied' USING ERRCODE = '42501';
  END IF;

  IF NOT public.is_admin_or_event_owner(p_event_id) THEN
    IF v_event.approval_status IS DISTINCT FROM 'approved' OR v_event.is_published <> true THEN
      RAISE EXCEPTION 'Event is not open for registration' USING ERRCODE = '42501';
    END IF;
    IF public.current_user_is_student() AND
       NOT public.is_content_visible_to_student(v_event.allow_students, true, true) THEN
      RAISE EXCEPTION 'This event is not open to students' USING ERRCODE = '42501';
    END IF;
  END IF;

  IF p_attendance_status = 'not_going' THEN
    DELETE FROM public.event_attendees WHERE event_id = p_event_id AND user_id = p_user_id;
    DELETE FROM public.event_rsvps WHERE event_id = p_event_id AND user_id = p_user_id;
    RETURN;
  END IF;

  -- Payment check: paid events require a verified/confirmed payment to be fully registered
  v_payment_required := EXISTS (
    SELECT 1 FROM public.event_payment_settings
    WHERE event_id = p_event_id AND payment_mode IS DISTINCT FROM 'none'
  );

  v_paid := EXISTS (
    SELECT 1 FROM public.event_payment_records
    WHERE event_id = p_event_id
      AND user_id = p_user_id
      AND status IN ('admin_verified', 'confirmed')
  );

  IF v_payment_required AND NOT v_paid AND NOT public.is_admin_or_event_owner(p_event_id) THEN
    p_is_waitlisted := true;
  END IF;

  IF p_attendance_status = 'going' AND p_is_waitlisted = false THEN
    SELECT COUNT(*) INTO v_current_count
    FROM public.event_attendees
    WHERE event_id = p_event_id
      AND attendance_status = 'going'
      AND is_waitlisted = false;

    IF v_event.max_attendees IS NOT NULL AND v_current_count >= v_event.max_attendees THEN
      IF v_event.allow_waitlist THEN
        p_is_waitlisted := true;
      ELSE
        RAISE EXCEPTION 'Event is full' USING ERRCODE = 'P0002';
      END IF;
    END IF;
  END IF;

  INSERT INTO public.event_attendees (
    event_id, user_id, attendee_id, attendance_status, is_waitlisted, tenant_id
  ) VALUES (
    p_event_id, p_user_id, p_user_id, p_attendance_status, p_is_waitlisted, v_tenant
  )
  ON CONFLICT (event_id, user_id)
  DO UPDATE SET
    attendance_status = EXCLUDED.attendance_status,
    is_waitlisted = EXCLUDED.is_waitlisted,
    attendee_id = COALESCE(public.event_attendees.attendee_id, EXCLUDED.attendee_id),
    updated_at = now();

  INSERT INTO public.event_rsvps (
    event_id, user_id, attendance_status, wants_to_volunteer, tenant_id
  ) VALUES (
    p_event_id, p_user_id, p_attendance_status, p_wants_to_volunteer, v_tenant
  )
  ON CONFLICT (event_id, user_id)
  DO UPDATE SET
    attendance_status = EXCLUDED.attendance_status,
    wants_to_volunteer = EXCLUDED.wants_to_volunteer,
    updated_at = now();
END;
$$;
