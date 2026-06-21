-- Payment Foundation Phase 1 — Table Definitions
-- Branch: feature/payment-foundation-manual-mock
-- Corrections applied:
--   1. Every table has both ENABLE and FORCE ROW LEVEL SECURITY.
--   2. Partial unique index on event_payment_records (active statuses only).
--   3. campaign_contributions.amount CHECK (amount > 0).
--   4. event_payment_settings.select is restricted (not globally readable).

BEGIN;

-- ============================================
-- event_payment_settings
-- Per-event payment configuration.
-- manual_instructions is sensitive; SELECT is gated by RLS.
-- ============================================
CREATE TABLE IF NOT EXISTS public.event_payment_settings (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  event_id uuid NOT NULL UNIQUE REFERENCES public.events(id) ON DELETE CASCADE,
  payment_mode public.payment_mode DEFAULT 'none',
  amount numeric(12,2) CHECK (amount >= 0),
  currency text NOT NULL DEFAULT 'INR',
  manual_instructions text,
  reference_label text DEFAULT 'Transaction Reference / UTR',
  requires_proof boolean DEFAULT true,
  is_refundable boolean DEFAULT false,
  refund_policy text,
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now()
);

ALTER TABLE public.event_payment_settings ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.event_payment_settings FORCE ROW LEVEL SECURITY;

CREATE INDEX IF NOT EXISTS idx_event_payment_settings_event_id ON public.event_payment_settings(event_id);

-- ============================================
-- event_payment_records
-- Individual user payment records for events.
-- Partial unique index prevents >1 active record per event/user.
-- ============================================
CREATE TABLE IF NOT EXISTS public.event_payment_records (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  event_id uuid NOT NULL REFERENCES public.events(id) ON DELETE CASCADE,
  user_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  amount numeric(12,2) NOT NULL CHECK (amount >= 0),
  currency text NOT NULL DEFAULT 'INR',
  status public.event_payment_status DEFAULT 'pending_payment',
  proof_reference text,
  proof_notes text,
  proof_upload_url text,
  submitted_at timestamptz,
  verified_by uuid REFERENCES public.profiles(id),
  verified_at timestamptz,
  verification_notes text,
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now()
);

ALTER TABLE public.event_payment_records ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.event_payment_records FORCE ROW LEVEL SECURITY;

CREATE INDEX IF NOT EXISTS idx_event_payment_records_event_id ON public.event_payment_records(event_id);
CREATE INDEX IF NOT EXISTS idx_event_payment_records_user_id ON public.event_payment_records(user_id);
CREATE INDEX IF NOT EXISTS idx_event_payment_records_status ON public.event_payment_records(status);

-- Partial unique index: only one active payment record per user per event.
-- Active statuses exclude terminal states (failed, cancelled, refunded).
CREATE UNIQUE INDEX IF NOT EXISTS idx_event_payment_active_unique
  ON public.event_payment_records(event_id, user_id)
  WHERE status IN ('pending_payment', 'payment_submitted', 'admin_verified', 'confirmed');

-- ============================================
-- group_campaigns
-- ForgeCircle Giving campaigns.
-- ============================================
CREATE TABLE IF NOT EXISTS public.group_campaigns (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  group_id uuid NOT NULL REFERENCES public.groups(id) ON DELETE CASCADE,
  created_by uuid NOT NULL REFERENCES public.profiles(id),
  title text NOT NULL,
  description text,
  goal_amount numeric(12,2) CHECK (goal_amount >= 0),
  currency text NOT NULL DEFAULT 'INR',
  status public.campaign_status DEFAULT 'draft',
  starts_at timestamptz,
  ends_at timestamptz,
  compliance_disclaimer text,
  allow_anonymous boolean DEFAULT false,
  reviewed_by uuid REFERENCES public.profiles(id),
  reviewed_at timestamptz,
  review_notes text,
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now()
);

ALTER TABLE public.group_campaigns ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.group_campaigns FORCE ROW LEVEL SECURITY;

CREATE INDEX IF NOT EXISTS idx_group_campaigns_group_id ON public.group_campaigns(group_id);
CREATE INDEX IF NOT EXISTS idx_group_campaigns_status ON public.group_campaigns(status);

-- ============================================
-- campaign_contributions
-- Individual contributions to group campaigns.
-- amount must be > 0 (not >= 0).
-- ============================================
CREATE TABLE IF NOT EXISTS public.campaign_contributions (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  campaign_id uuid NOT NULL REFERENCES public.group_campaigns(id) ON DELETE CASCADE,
  contributor_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  amount numeric(12,2) NOT NULL CHECK (amount > 0),
  currency text NOT NULL DEFAULT 'INR',
  status public.contribution_status DEFAULT 'pending',
  is_anonymous boolean DEFAULT false,
  donor_note text,
  proof_reference text,
  proof_upload_url text,
  submitted_at timestamptz,
  verified_by uuid REFERENCES public.profiles(id),
  verified_at timestamptz,
  verification_notes text,
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now()
);

ALTER TABLE public.campaign_contributions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.campaign_contributions FORCE ROW LEVEL SECURITY;

CREATE INDEX IF NOT EXISTS idx_campaign_contributions_campaign_id ON public.campaign_contributions(campaign_id);
CREATE INDEX IF NOT EXISTS idx_campaign_contributions_contributor_id ON public.campaign_contributions(contributor_id);
CREATE INDEX IF NOT EXISTS idx_campaign_contributions_status ON public.campaign_contributions(status);

-- ============================================
-- payment_settings
-- Typed global payment configuration (not just boolean flags).
-- readable by all authenticated users; writable by admin only.
-- ============================================
CREATE TABLE IF NOT EXISTS public.payment_settings (
  key text PRIMARY KEY,
  value text NOT NULL,
  value_type text NOT NULL CHECK (value_type IN ('text','number','boolean','json')),
  description text,
  updated_by uuid REFERENCES public.profiles(id),
  updated_at timestamptz DEFAULT now()
);

ALTER TABLE public.payment_settings ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.payment_settings FORCE ROW LEVEL SECURITY;

COMMIT;
