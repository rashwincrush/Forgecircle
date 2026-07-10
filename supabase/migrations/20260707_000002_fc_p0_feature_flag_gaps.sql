-- ============================================================================
-- FC-P0: Close feature flag enforcement gaps
-- Findings: #2 (partially confirmed)
-- Gaps:
--   1. confirm_event_payment() — no event_payments_enabled check
--   2. news table INSERT — no news_enabled feature flag check
-- Safety: Additive guards. Adds flag checks where none existed.
-- ============================================================================

BEGIN;

-- ---------------------------------------------------------------------------
-- 1. Add feature flag guard to confirm_event_payment()
--    Currently only checks app_is_admin_of() but not the feature flag
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.confirm_event_payment(p_payment_id uuid)
RETURNS public.event_payment_records
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $$
DECLARE
  v_record public.event_payment_records;
  v_old_status public.event_payment_status;
BEGIN
  -- FC-P0: require event payments feature flag
  PERFORM public.require_feature_flag('event_payments_enabled');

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

-- ---------------------------------------------------------------------------
-- 2. Add news_enabled feature flag (default ON) and INSERT guard trigger
-- ---------------------------------------------------------------------------
INSERT INTO public.feature_flags (key, enabled) VALUES
  ('news_enabled', true)
ON CONFLICT (key) DO NOTHING;

-- Trigger function: block news INSERT when news_enabled is OFF
CREATE OR REPLACE FUNCTION public.guard_news_insert_by_feature_flag()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
BEGIN
  PERFORM public.require_feature_flag('news_enabled');
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_news_insert_feature_flag ON public.news;
CREATE TRIGGER trg_news_insert_feature_flag
  BEFORE INSERT ON public.news
  FOR EACH ROW
  EXECUTE FUNCTION public.guard_news_insert_by_feature_flag();

COMMIT;
