-- ============================================================================
-- ROLLBACK: FC-P1 notification digest locking
-- Reverts to the version without FOR UPDATE SKIP LOCKED
-- ============================================================================

BEGIN;

CREATE OR REPLACE FUNCTION public.process_notification_digests()
RETURNS integer
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = 'public'
AS $$
DECLARE
  v_row record;
  v_count integer := 0;
  v_profile record;
BEGIN
  PERFORM public.require_feature_flag('notifications_enabled');

  FOR v_row IN
    SELECT id, recipient_id, category, item_count, severity
    FROM public.notification_digest_queue
    WHERE digest_sent = false AND window_expires_at <= now()
    ORDER BY window_expires_at
    LIMIT 1000
  LOOP
    SELECT email, full_name INTO v_profile
    FROM public.profiles
    WHERE id = v_row.recipient_id;

    IF v_profile.email IS NOT NULL THEN
      INSERT INTO public.email_queue (
        to_email, template_key, template_data, category, status, recipient_user_id
      ) VALUES (
        v_profile.email,
        'admin_digest_summary',
        jsonb_build_object('name', v_profile.full_name, 'item_count', v_row.item_count, 'category', v_row.category),
        'admin_digest',
        'pending',
        v_row.recipient_id
      );
    END IF;

    INSERT INTO public.notifications (
      recipient_id, type, title, message, link, metadata, created_at
    ) VALUES (
      v_row.recipient_id,
      'system',
      'Pending approvals summary',
      format('You have %s %s items awaiting review.', v_row.item_count, v_row.category),
      '/admin/worklist?category=' || v_row.category,
      jsonb_build_object('digest_id', v_row.id, 'item_count', v_row.item_count, 'category', v_row.category),
      now()
    );

    UPDATE public.notification_digest_queue
    SET digest_sent = true
    WHERE id = v_row.id;

    v_count := v_count + 1;
  END LOOP;

  RETURN v_count;
END;
$$;

COMMIT;
