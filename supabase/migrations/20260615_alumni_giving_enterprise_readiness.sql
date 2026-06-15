-- ============================================================================
-- Alumni Giving — Enterprise Readiness & Tier Enforcement
-- Date: 2026-06-15
-- Scope:
--   1. Add plan/tier column to profiles
--   2. Create user_subscriptions table
--   3. Add get_user_plan() helper
--   4. Secure get_alumni_giving_item_by_id RPC
--   5. Add export_alumni_giving_audit_events RPC (SIEM / GDPR export)
--   6. Seed new Alumni Giving enterprise feature flags
-- Rules:
--   - All changes reversible (ALTER ADD COLUMN, CREATE TABLE IF NOT EXISTS)
--   - No legacy table modifications
--   - RPCs are SECURITY DEFINER with safe search_path
-- ============================================================================

BEGIN;

-- ============================================================================
-- 1. Add plan column to profiles
-- ============================================================================

ALTER TABLE public.profiles
ADD COLUMN IF NOT EXISTS plan TEXT DEFAULT 'starter'
  CHECK (plan IN ('starter', 'plus', 'enterprise', 'employer_pro'));

-- Migration-safe default: all existing users = 'starter'
UPDATE public.profiles SET plan = 'starter' WHERE plan IS NULL;

-- ============================================================================
-- 2. Create user_subscriptions table
-- ============================================================================

CREATE TABLE IF NOT EXISTS public.user_subscriptions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  plan TEXT NOT NULL DEFAULT 'starter',
  add_ons JSONB NOT NULL DEFAULT '[]'::jsonb, -- e.g. ["ai_pack", "giving_pack"]
  status TEXT NOT NULL DEFAULT 'active' CHECK (status IN ('active', 'cancelled', 'past_due', 'trialing')),
  trial_ends_at TIMESTAMPTZ,
  current_period_start TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  current_period_end TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (user_id, plan)
);

ALTER TABLE public.user_subscriptions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.user_subscriptions FORCE ROW LEVEL SECURITY;

CREATE POLICY "user_subscriptions_self_all"
  ON public.user_subscriptions
  FOR ALL
  TO authenticated
  USING (user_id = auth.uid())
  WITH CHECK (user_id = auth.uid());

CREATE POLICY "user_subscriptions_admin_read"
  ON public.user_subscriptions
  FOR SELECT
  TO authenticated
  USING (public.app_is_admin_of(auth.uid()));

CREATE INDEX idx_user_subscriptions_user_id ON public.user_subscriptions(user_id);
CREATE INDEX idx_user_subscriptions_status ON public.user_subscriptions(status);

-- ============================================================================
-- 3. get_user_plan() helper
-- Returns the highest plan: active subscription > profile.plan > 'starter'
-- ============================================================================

CREATE OR REPLACE FUNCTION public.get_user_plan(p_user_id uuid DEFAULT auth.uid())
RETURNS TEXT
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = 'public', 'pg_temp'
AS $$
  SELECT COALESCE(
    (SELECT plan FROM public.user_subscriptions
     WHERE user_id = p_user_id AND status = 'active'
     ORDER BY current_period_end DESC NULLS LAST
     LIMIT 1),
    (SELECT plan FROM public.profiles WHERE id = p_user_id),
    'starter'
  );
$$;

REVOKE EXECUTE ON FUNCTION public.get_user_plan(uuid) FROM PUBLIC;
REVOKE EXECUTE ON FUNCTION public.get_user_plan(uuid) FROM anon;
GRANT EXECUTE ON FUNCTION public.get_user_plan(uuid) TO authenticated;

-- Convenience overload (no-arg)
CREATE OR REPLACE FUNCTION public.get_user_plan()
RETURNS TEXT
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = 'public', 'pg_temp'
AS $$
  SELECT public.get_user_plan(auth.uid());
$$;

REVOKE EXECUTE ON FUNCTION public.get_user_plan() FROM PUBLIC;
REVOKE EXECUTE ON FUNCTION public.get_user_plan() FROM anon;
GRANT EXECUTE ON FUNCTION public.get_user_plan() TO authenticated;

-- ============================================================================
-- 4. Secure get_alumni_giving_item_by_id RPC
-- Replaces frontend direct table access select('*')
-- ============================================================================

CREATE OR REPLACE FUNCTION public.get_alumni_giving_item_by_id(
  p_item_id uuid
)
RETURNS public.alumni_giving_items
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_item public.alumni_giving_items%ROWTYPE;
BEGIN
  SELECT * INTO v_item
  FROM public.alumni_giving_items
  WHERE id = p_item_id;

  IF NOT FOUND THEN
    RETURN NULL;
  END IF;

  -- Non-admin can only view active/completed/rejected/cancelled items
  IF NOT public.app_is_admin_of(auth.uid()) THEN
    IF v_item.status NOT IN ('active', 'completed', 'rejected', 'cancelled') THEN
      RETURN NULL;
    END IF;
  END IF;

  RETURN v_item;
END;
$$;

REVOKE EXECUTE ON FUNCTION public.get_alumni_giving_item_by_id(uuid) FROM PUBLIC;
REVOKE EXECUTE ON FUNCTION public.get_alumni_giving_item_by_id(uuid) FROM anon;
GRANT EXECUTE ON FUNCTION public.get_alumni_giving_item_by_id(uuid) TO authenticated;

-- ============================================================================
-- 5. export_alumni_giving_audit_events RPC
-- Enterprise / SIEM / GDPR export of audit trail.
-- Admin only. Supports date range + item filter.
-- ============================================================================

CREATE OR REPLACE FUNCTION public.export_alumni_giving_audit_events(
  p_start_date timestamptz DEFAULT NULL,
  p_end_date timestamptz DEFAULT NULL,
  p_item_id uuid DEFAULT NULL,
  p_limit integer DEFAULT 1000
)
RETURNS TABLE (
  audit_id uuid,
  giving_item_id uuid,
  contribution_id uuid,
  actor_id uuid,
  actor_role text,
  action_code text,
  action_label text,
  old_values jsonb,
  new_values jsonb,
  metadata jsonb,
  source text,
  created_at timestamptz
)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  IF NOT public.app_is_admin_of(auth.uid()) THEN
    RAISE EXCEPTION 'Admin access required';
  END IF;

  RETURN QUERY
  SELECT
    ae.id AS audit_id,
    ae.giving_item_id,
    ae.contribution_id,
    ae.actor_id,
    ae.actor_role,
    ae.action_code,
    ae.action_label,
    ae.old_values,
    ae.new_values,
    ae.metadata,
    ae.source,
    ae.created_at
  FROM public.alumni_giving_audit_events ae
  WHERE (p_item_id IS NULL OR ae.giving_item_id = p_item_id)
    AND (p_start_date IS NULL OR ae.created_at >= p_start_date)
    AND (p_end_date IS NULL OR ae.created_at <= p_end_date)
  ORDER BY ae.created_at DESC
  LIMIT p_limit;
END;
$$;

REVOKE EXECUTE ON FUNCTION public.export_alumni_giving_audit_events(timestamptz, timestamptz, uuid, integer) FROM PUBLIC;
REVOKE EXECUTE ON FUNCTION public.export_alumni_giving_audit_events(timestamptz, timestamptz, uuid, integer) FROM anon;
GRANT EXECUTE ON FUNCTION public.export_alumni_giving_audit_events(timestamptz, timestamptz, uuid, integer) TO authenticated;

-- ============================================================================
-- 6. Seed new Alumni Giving enterprise feature flags
-- ============================================================================

INSERT INTO public.feature_flags (key, enabled, description)
VALUES
  ('alumni_giving_analytics_export_enabled', false, 'Enable CSV/JSON export of giving analytics for admins'),
  ('alumni_giving_audit_siem_export_enabled', false, 'Enable SIEM-compatible export of Alumni Giving audit events'),
  ('alumni_giving_recurring_enabled', false, 'Enable recurring contribution scheduling'),
  ('alumni_giving_white_label_enabled', false, 'Enable white-label branding on giving pages')
ON CONFLICT (key) DO NOTHING;

COMMIT;
