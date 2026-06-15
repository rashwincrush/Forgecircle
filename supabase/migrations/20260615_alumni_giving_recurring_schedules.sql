-- ============================================================================
-- Alumni Giving — Recurring Contribution Schedules (Reminder Model)
-- Date: 2026-06-15
-- Scope:
--   1. Create alumni_giving_recurring_schedules table
--   2. Add RLS policies
--   3. Add RPCs: create, list, cancel
-- Rules:
--   - No auto-charging; this is a reminder + one-click resubmit model
--   - Max 5 active schedules per user to prevent abuse
--   - SECURITY DEFINER RPCs with safe search_path
-- ============================================================================

BEGIN;

-- ============================================================================
-- 1. Recurring schedules table
-- ============================================================================

CREATE TABLE IF NOT EXISTS public.alumni_giving_recurring_schedules (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  giving_item_id UUID NOT NULL REFERENCES public.alumni_giving_items(id) ON DELETE CASCADE,
  amount NUMERIC(12,2) NOT NULL CHECK (amount > 0),
  currency TEXT NOT NULL DEFAULT 'INR',
  frequency TEXT NOT NULL DEFAULT 'monthly' CHECK (frequency IN ('weekly', 'monthly', 'quarterly', 'yearly')),
  status TEXT NOT NULL DEFAULT 'active' CHECK (status IN ('active', 'paused', 'cancelled', 'completed')),
  start_date TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  end_date TIMESTAMPTZ,
  next_reminder_date TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  reminder_count INTEGER NOT NULL DEFAULT 0,
  max_reminders INTEGER DEFAULT 12,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

ALTER TABLE public.alumni_giving_recurring_schedules ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.alumni_giving_recurring_schedules FORCE ROW LEVEL SECURITY;

CREATE POLICY "recurring_schedules_self_all"
  ON public.alumni_giving_recurring_schedules
  FOR ALL
  TO authenticated
  USING (user_id = auth.uid())
  WITH CHECK (user_id = auth.uid());

CREATE POLICY "recurring_schedules_admin_read"
  ON public.alumni_giving_recurring_schedules
  FOR SELECT
  TO authenticated
  USING (public.app_is_admin_of(auth.uid()));

CREATE INDEX idx_recurring_schedules_user_id ON public.alumni_giving_recurring_schedules(user_id);
CREATE INDEX idx_recurring_schedules_item_id ON public.alumni_giving_recurring_schedules(giving_item_id);
CREATE INDEX idx_recurring_schedules_status ON public.alumni_giving_recurring_schedules(status);
CREATE INDEX idx_recurring_schedules_next_reminder ON public.alumni_giving_recurring_schedules(next_reminder_date)
  WHERE status = 'active';

-- ============================================================================
-- 2. RPC: create_recurring_schedule
-- ============================================================================

CREATE OR REPLACE FUNCTION public.create_recurring_schedule(
  p_giving_item_id uuid,
  p_amount numeric,
  p_currency text DEFAULT 'INR',
  p_frequency text DEFAULT 'monthly',
  p_end_date timestamptz DEFAULT NULL,
  p_max_reminders integer DEFAULT 12
)
RETURNS public.alumni_giving_recurring_schedules
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_schedule public.alumni_giving_recurring_schedules%ROWTYPE;
  v_active_count integer;
BEGIN
  -- Rate limit: max 5 active schedules per user
  SELECT COUNT(*) INTO v_active_count
  FROM public.alumni_giving_recurring_schedules
  WHERE user_id = auth.uid() AND status = 'active';

  IF v_active_count >= 5 THEN
    RAISE EXCEPTION 'Maximum of 5 active recurring schedules reached';
  END IF;

  -- Validate item exists and is active
  IF NOT EXISTS (
    SELECT 1 FROM public.alumni_giving_items
    WHERE id = p_giving_item_id AND status = 'active'
  ) THEN
    RAISE EXCEPTION 'Giving item not found or not active';
  END IF;

  -- Check for duplicate active schedule on same item
  IF EXISTS (
    SELECT 1 FROM public.alumni_giving_recurring_schedules
    WHERE user_id = auth.uid()
      AND giving_item_id = p_giving_item_id
      AND status = 'active'
  ) THEN
    RAISE EXCEPTION 'Active recurring schedule already exists for this item';
  END IF;

  INSERT INTO public.alumni_giving_recurring_schedules (
    user_id,
    giving_item_id,
    amount,
    currency,
    frequency,
    status,
    start_date,
    end_date,
    next_reminder_date,
    max_reminders
  ) VALUES (
    auth.uid(),
    p_giving_item_id,
    p_amount,
    COALESCE(p_currency, 'INR'),
    COALESCE(p_frequency, 'monthly'),
    'active',
    NOW(),
    p_end_date,
    CASE COALESCE(p_frequency, 'monthly')
      WHEN 'weekly' THEN NOW() + INTERVAL '1 week'
      WHEN 'monthly' THEN NOW() + INTERVAL '1 month'
      WHEN 'quarterly' THEN NOW() + INTERVAL '3 months'
      WHEN 'yearly' THEN NOW() + INTERVAL '1 year'
    END,
    COALESCE(p_max_reminders, 12)
  )
  RETURNING * INTO v_schedule;

  RETURN v_schedule;
END;
$$;

REVOKE EXECUTE ON FUNCTION public.create_recurring_schedule(uuid, numeric, text, text, timestamptz, integer) FROM PUBLIC;
REVOKE EXECUTE ON FUNCTION public.create_recurring_schedule(uuid, numeric, text, text, timestamptz, integer) FROM anon;
GRANT EXECUTE ON FUNCTION public.create_recurring_schedule(uuid, numeric, text, text, timestamptz, integer) TO authenticated;

-- ============================================================================
-- 3. RPC: get_my_recurring_schedules
-- ============================================================================

CREATE OR REPLACE FUNCTION public.get_my_recurring_schedules()
RETURNS TABLE (
  schedule_id uuid,
  giving_item_id uuid,
  item_title text,
  item_purpose_type text,
  amount numeric,
  currency text,
  frequency text,
  status text,
  start_date timestamptz,
  end_date timestamptz,
  next_reminder_date timestamptz,
  reminder_count integer,
  max_reminders integer,
  created_at timestamptz
)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  RETURN QUERY
  SELECT
    rs.id AS schedule_id,
    rs.giving_item_id,
    i.title AS item_title,
    i.purpose_type::text AS item_purpose_type,
    rs.amount,
    rs.currency,
    rs.frequency,
    rs.status,
    rs.start_date,
    rs.end_date,
    rs.next_reminder_date,
    rs.reminder_count,
    rs.max_reminders,
    rs.created_at
  FROM public.alumni_giving_recurring_schedules rs
  JOIN public.alumni_giving_items i ON i.id = rs.giving_item_id
  WHERE rs.user_id = auth.uid()
  ORDER BY rs.next_reminder_date ASC;
END;
$$;

REVOKE EXECUTE ON FUNCTION public.get_my_recurring_schedules() FROM PUBLIC;
REVOKE EXECUTE ON FUNCTION public.get_my_recurring_schedules() FROM anon;
GRANT EXECUTE ON FUNCTION public.get_my_recurring_schedules() TO authenticated;

-- ============================================================================
-- 4. RPC: cancel_recurring_schedule
-- ============================================================================

CREATE OR REPLACE FUNCTION public.cancel_recurring_schedule(
  p_schedule_id uuid
)
RETURNS public.alumni_giving_recurring_schedules
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_schedule public.alumni_giving_recurring_schedules%ROWTYPE;
BEGIN
  UPDATE public.alumni_giving_recurring_schedules
  SET status = 'cancelled',
      updated_at = NOW()
  WHERE id = p_schedule_id
    AND user_id = auth.uid()
    AND status = 'active'
  RETURNING * INTO v_schedule;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Schedule not found, not active, or not owned by you';
  END IF;

  RETURN v_schedule;
END;
$$;

REVOKE EXECUTE ON FUNCTION public.cancel_recurring_schedule(uuid) FROM PUBLIC;
REVOKE EXECUTE ON FUNCTION public.cancel_recurring_schedule(uuid) FROM anon;
GRANT EXECUTE ON FUNCTION public.cancel_recurring_schedule(uuid) TO authenticated;

-- ============================================================================
-- 5. RPC: advance_recurring_schedule (mark reminder sent, update next date)
-- ============================================================================

CREATE OR REPLACE FUNCTION public.advance_recurring_schedule(
  p_schedule_id uuid
)
RETURNS public.alumni_giving_recurring_schedules
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_schedule public.alumni_giving_recurring_schedules%ROWTYPE;
  v_next_date timestamptz;
BEGIN
  SELECT * INTO v_schedule
  FROM public.alumni_giving_recurring_schedules
  WHERE id = p_schedule_id
    AND user_id = auth.uid()
    AND status = 'active';

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Schedule not found, not active, or not owned by you';
  END IF;

  -- Calculate next reminder date
  v_next_date := CASE v_schedule.frequency
    WHEN 'weekly' THEN v_schedule.next_reminder_date + INTERVAL '1 week'
    WHEN 'monthly' THEN v_schedule.next_reminder_date + INTERVAL '1 month'
    WHEN 'quarterly' THEN v_schedule.next_reminder_date + INTERVAL '3 months'
    WHEN 'yearly' THEN v_schedule.next_reminder_date + INTERVAL '1 year'
  END;

  -- Check if we've reached max reminders or end date
  IF v_schedule.reminder_count + 1 >= v_schedule.max_reminders
     OR (v_schedule.end_date IS NOT NULL AND v_next_date > v_schedule.end_date) THEN
    UPDATE public.alumni_giving_recurring_schedules
    SET status = 'completed',
        reminder_count = reminder_count + 1,
        updated_at = NOW()
    WHERE id = p_schedule_id
    RETURNING * INTO v_schedule;
  ELSE
    UPDATE public.alumni_giving_recurring_schedules
    SET next_reminder_date = v_next_date,
        reminder_count = reminder_count + 1,
        updated_at = NOW()
    WHERE id = p_schedule_id
    RETURNING * INTO v_schedule;
  END IF;

  RETURN v_schedule;
END;
$$;

REVOKE EXECUTE ON FUNCTION public.advance_recurring_schedule(uuid) FROM PUBLIC;
REVOKE EXECUTE ON FUNCTION public.advance_recurring_schedule(uuid) FROM anon;
GRANT EXECUTE ON FUNCTION public.advance_recurring_schedule(uuid) TO authenticated;

COMMIT;
