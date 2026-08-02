-- ============================================================================
-- Migration: dispatch_notification_function
-- Created: 2026-08-03
-- Purpose: Central dispatch function that validates notification types
--          against the notification_type_registry and routes to the correct
--          channels (in_app, email, push, whatsapp, telegram). Replaces the
--          90+ ad-hoc INSERT INTO notifications calls across the codebase.
-- ============================================================================

CREATE OR REPLACE FUNCTION public.dispatch_notification(
  p_recipient_id     UUID,
  p_type             TEXT,
  p_title            TEXT,
  p_message          TEXT,
  p_link             TEXT DEFAULT NULL,
  p_metadata         JSONB DEFAULT '{}'::jsonb,
  p_idempotency_key  TEXT DEFAULT NULL,
  p_sender_id        UUID DEFAULT NULL,
  p_override_channels TEXT[] DEFAULT NULL
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_reg          public.notification_type_registry%ROWTYPE;
  v_result       JSONB := '{}'::jsonb;
  v_channels     TEXT[];
  v_channel      TEXT;
  v_email        TEXT;
  v_notif_id     UUID;
  v_tenant_id    UUID := public.current_tenant_id();
  v_should_send  BOOLEAN;
  v_final_link   TEXT;
  v_type_enum    public.notification_type_enum;
BEGIN
  -- 1. Validate type exists in registry
  SELECT * INTO v_reg FROM public.notification_type_registry
  WHERE type = p_type AND is_active = true;

  IF NOT FOUND THEN
    -- Fallback: allow types in the chk_notifications_type CHECK constraint
    -- but not yet in the registry (backward compat during migration)
    -- Insert in-app only, no email/push routing
    BEGIN
      v_type_enum := p_type::public.notification_type_enum;
    EXCEPTION WHEN invalid_text_representation THEN
      v_type_enum := NULL;
    END;

    INSERT INTO public.notifications (
      recipient_id, type, type_enum, module, title, message, link, metadata,
      is_bell_visible, tenant_id, sender_id
    ) VALUES (
      p_recipient_id, p_type, v_type_enum, 'system'::public.notification_module,
      p_title, p_message, p_link, p_metadata, true, v_tenant_id, p_sender_id
    ) RETURNING id INTO v_notif_id;

    RETURN jsonb_build_object(
      'in_app', 'sent',
      'warning', 'type_not_in_registry_fallback',
      'notification_id', v_notif_id
    );
  END;

  -- 2. Determine channels (override or registry default)
  v_channels := COALESCE(p_override_channels, v_reg.default_channels);

  -- 3. Resolve link (override, metadata, or registry default)
  v_final_link := COALESCE(p_link, p_metadata->>'link', v_reg.default_link);

  -- 4. Cast type_enum safely
  BEGIN
    v_type_enum := p_type::public.notification_type_enum;
  EXCEPTION WHEN invalid_text_representation THEN
    v_type_enum := NULL;
  END;

  -- 5. IN_APP channel
  IF 'in_app' = ANY(v_channels) THEN
    INSERT INTO public.notifications (
      recipient_id, type, type_enum, module, title, message, link, metadata,
      is_bell_visible, tenant_id, sender_id
    ) VALUES (
      p_recipient_id, p_type, v_type_enum, v_reg.module,
      p_title, p_message, v_final_link, p_metadata,
      v_reg.is_bell_visible, v_tenant_id, p_sender_id
    ) RETURNING id INTO v_notif_id;

    v_result := v_result || jsonb_build_object('in_app', 'sent', 'notification_id', v_notif_id);
  END IF;

  -- 6. EMAIL channel
  IF 'email' = ANY(v_channels) AND v_reg.email_template_key IS NOT NULL THEN
    -- Check user email preferences
    SELECT email INTO v_email FROM public.profiles WHERE id = p_recipient_id;

    IF v_email IS NOT NULL THEN
      -- Check if user has email enabled for this category
      BEGIN
        v_should_send := public.should_send_via_channel_v2(
          p_recipient_id, v_reg.category::text, 'email', v_reg.severity
        );
      EXCEPTION WHEN OTHERS THEN
        -- If preference check fails, default to sending (fail-open for transactional)
        v_should_send := true;
      END;

      IF v_should_send THEN
        -- Idempotency check
        IF p_idempotency_key IS NOT NULL THEN
          IF EXISTS (
            SELECT 1 FROM public.notification_delivery_log
            WHERE idempotency_key = p_idempotency_key AND channel = 'email'
          ) THEN
            v_result := v_result || jsonb_build_object('email', 'duplicate');
          ELSE
            INSERT INTO public.email_queue (
              to_email, template_key, template_data, category, status, recipient_user_id
            ) VALUES (
              v_email, v_reg.email_template_key, p_metadata,
              v_reg.category::text, 'pending', p_recipient_id
            );
            v_result := v_result || jsonb_build_object('email', 'queued');
          END IF;
        ELSE
          INSERT INTO public.email_queue (
            to_email, template_key, template_data, category, status, recipient_user_id
          ) VALUES (
            v_email, v_reg.email_template_key, p_metadata,
            v_reg.category::text, 'pending', p_recipient_id
          );
          v_result := v_result || jsonb_build_object('email', 'queued');
        END IF;
      ELSE
        v_result := v_result || jsonb_build_object('email', 'skipped_preference');
      END IF;
    ELSE
      v_result := v_result || jsonb_build_object('email', 'failed_no_email');
    END IF;
  ELSIF 'email' = ANY(v_channels) AND v_reg.email_template_key IS NULL THEN
    v_result := v_result || jsonb_build_object('email', 'skipped_no_template');
  END IF;

  -- 7. PUSH channel
  IF 'push' = ANY(v_channels) THEN
    BEGIN
      v_should_send := public.should_send_via_channel_v2(
        p_recipient_id, v_reg.category::text, 'push', v_reg.severity
      );
    EXCEPTION WHEN OTHERS THEN
      v_should_send := true;
    END;

    IF v_should_send THEN
      INSERT INTO public.notification_delivery_log (
        notification_id, recipient_id, notification_type, channel,
        status, idempotency_key, error_message
      ) VALUES (
        v_notif_id, p_recipient_id, p_type, 'push',
        'pending', p_idempotency_key, 'Queued for FCM push'
      );
      v_result := v_result || jsonb_build_object('push', 'pending');
    ELSE
      v_result := v_result || jsonb_build_object('push', 'skipped_preference');
    END IF;
  END IF;

  -- 8. WHATSAPP channel
  IF 'whatsapp' = ANY(v_channels) THEN
    -- Check if whatsapp provider is enabled and in mock mode
    IF EXISTS (
      SELECT 1 FROM public.notification_provider_configs
      WHERE key = 'whatsapp' AND enabled = true AND is_mock = true
    ) THEN
      INSERT INTO public.whatsapp_mock_outbox (user_id, phone, template_key, context)
      VALUES (p_recipient_id, p_metadata->>'phone', v_reg.whatsapp_template_key, p_metadata);
      v_result := v_result || jsonb_build_object('whatsapp', 'mock_sent');
    ELSIF EXISTS (
      SELECT 1 FROM public.notification_provider_configs
      WHERE key = 'whatsapp' AND enabled = true
    ) THEN
      INSERT INTO public.notification_delivery_log (
        notification_id, recipient_id, notification_type, channel,
        status, idempotency_key
      ) VALUES (
        v_notif_id, p_recipient_id, p_type, 'whatsapp',
        'pending', p_idempotency_key
      );
      v_result := v_result || jsonb_build_object('whatsapp', 'pending');
    ELSE
      v_result := v_result || jsonb_build_object('whatsapp', 'skipped_disabled');
    END IF;
  END IF;

  -- 9. TELEGRAM channel
  IF 'telegram' = ANY(v_channels) THEN
    IF EXISTS (
      SELECT 1 FROM public.notification_provider_configs
      WHERE key = 'telegram' AND enabled = true
    ) THEN
      INSERT INTO public.notification_delivery_log (
        notification_id, recipient_id, notification_type, channel,
        status, idempotency_key, error_message
      ) VALUES (
        v_notif_id, p_recipient_id, p_type, 'telegram',
        'pending', p_idempotency_key, 'Queued for Telegram edge function'
      );
      v_result := v_result || jsonb_build_object('telegram', 'pending');
    ELSE
      v_result := v_result || jsonb_build_object('telegram', 'skipped_disabled');
    END IF;
  END IF;

  -- 10. Log delivery attempt
  IF p_idempotency_key IS NOT NULL AND v_notif_id IS NOT NULL THEN
    INSERT INTO public.notification_delivery_log (
      notification_id, recipient_id, notification_type, channel,
      status, idempotency_key
    ) VALUES (
      v_notif_id, p_recipient_id, p_type, 'in_app',
      'sent', p_idempotency_key
    ) ON CONFLICT DO NOTHING;
  END IF;

  RETURN v_result;
END;
$function$;

-- Grant EXECUTE to authenticated (PostgREST schema cache requires anon too)
REVOKE EXECUTE ON FUNCTION public.dispatch_notification FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.dispatch_notification TO authenticated;
GRANT EXECUTE ON FUNCTION public.dispatch_notification TO anon;

COMMENT ON FUNCTION public.dispatch_notification IS
  'Central notification dispatcher. Validates the type against notification_type_registry, then routes to in_app, email, push, whatsapp, and telegram channels based on the registry configuration and user preferences. Replaces ad-hoc INSERT INTO notifications across 90+ functions.';
