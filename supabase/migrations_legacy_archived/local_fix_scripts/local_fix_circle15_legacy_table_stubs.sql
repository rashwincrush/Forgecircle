-- Local compatibility stubs for legacy tables referenced by CIRCLE-15 Alumni Giving.
-- Applies only to local dev DB; NOT a migration.

BEGIN;

-- ============================================================================
-- 1. event_payment_settings: add columns expected by Alumni Giving bridge RPCs
-- ============================================================================
ALTER TABLE public.event_payment_settings
  ADD COLUMN IF NOT EXISTS amount numeric(12,2) DEFAULT 0,
  ADD COLUMN IF NOT EXISTS currency text DEFAULT 'INR',
  ADD COLUMN IF NOT EXISTS payment_mode text DEFAULT 'none',
  ADD COLUMN IF NOT EXISTS manual_instructions text,
  ADD COLUMN IF NOT EXISTS reference_label text DEFAULT 'Transaction Reference / UTR',
  ADD COLUMN IF NOT EXISTS requires_proof boolean DEFAULT true,
  ADD COLUMN IF NOT EXISTS is_refundable boolean DEFAULT false,
  ADD COLUMN IF NOT EXISTS refund_policy text;

-- ============================================================================
-- 2. events: add columns expected by Alumni Giving bridge RPCs
-- ============================================================================
ALTER TABLE public.events
  ADD COLUMN IF NOT EXISTS status text DEFAULT 'active';

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'events' AND column_name = 'short_description'
  ) THEN
    ALTER TABLE public.events ADD COLUMN short_description text GENERATED ALWAYS AS (description) STORED;
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'events' AND column_name = 'start_date'
  ) THEN
    ALTER TABLE public.events ADD COLUMN start_date timestamptz GENERATED ALWAYS AS (starts_at) STORED;
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'events' AND column_name = 'end_date'
  ) THEN
    ALTER TABLE public.events ADD COLUMN end_date timestamptz GENERATED ALWAYS AS (ends_at) STORED;
  END IF;
END $$;

-- ============================================================================
-- 3. group_campaigns: legacy source for group campaign bridge/backfill RPCs
-- ============================================================================
CREATE TABLE IF NOT EXISTS public.group_campaigns (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  group_id uuid NOT NULL REFERENCES public.groups(id) ON DELETE CASCADE,
  title text NOT NULL,
  description text,
  goal_amount numeric(12,2),
  currency text DEFAULT 'INR',
  status text DEFAULT 'active',
  compliance_disclaimer text,
  allow_anonymous boolean DEFAULT false,
  starts_at timestamptz,
  ends_at timestamptz,
  created_by uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

ALTER TABLE public.group_campaigns ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.group_campaigns FORCE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "group_campaigns_select_any" ON public.group_campaigns;
CREATE POLICY "group_campaigns_select_any"
  ON public.group_campaigns
  FOR SELECT TO authenticated
  USING (true);

CREATE INDEX IF NOT EXISTS idx_group_campaigns_group_id ON public.group_campaigns(group_id);
CREATE INDEX IF NOT EXISTS idx_group_campaigns_status ON public.group_campaigns(status);

-- ============================================================================
-- 4. campaign_contributions: legacy source for group campaign backfill RPCs
-- ============================================================================
CREATE TABLE IF NOT EXISTS public.campaign_contributions (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  campaign_id uuid NOT NULL REFERENCES public.group_campaigns(id) ON DELETE CASCADE,
  contributor_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  amount numeric(12,2) NOT NULL,
  currency text DEFAULT 'INR',
  status text DEFAULT 'pending',
  is_anonymous boolean DEFAULT false,
  contributor_note text,
  proof_reference text,
  proof_upload_url text,
  submitted_at timestamptz,
  verified_by uuid REFERENCES public.profiles(id),
  verified_at timestamptz,
  verification_notes text,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

ALTER TABLE public.campaign_contributions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.campaign_contributions FORCE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "campaign_contributions_select_any" ON public.campaign_contributions;
CREATE POLICY "campaign_contributions_select_any"
  ON public.campaign_contributions
  FOR SELECT TO authenticated
  USING (true);

CREATE INDEX IF NOT EXISTS idx_campaign_contributions_campaign_id ON public.campaign_contributions(campaign_id);
CREATE INDEX IF NOT EXISTS idx_campaign_contributions_contributor_id ON public.campaign_contributions(contributor_id);
CREATE INDEX IF NOT EXISTS idx_campaign_contributions_status ON public.campaign_contributions(status);

COMMIT;
