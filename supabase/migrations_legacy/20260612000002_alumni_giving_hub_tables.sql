-- ============================================================================
-- P0A: Alumni Giving Hub — Table and Enum Foundation
-- Branch: feature/alumni-giving-hub-p0a
-- Date: 2026-06-12
-- Scope: Create canonical hub tables for Alumni Giving.
-- Rules:
--   - All tables have ENABLE + FORCE ROW LEVEL SECURITY.
--   - Enums are self-contained (do not reuse legacy payment enums).
--   - No data migration in this migration (foundation only).
--   - Do NOT drop or modify legacy tables.
-- ============================================================================

BEGIN;

-- ============================================================================
-- 1. ENUMS
-- ============================================================================

DO $$ BEGIN
CREATE TYPE public.alumni_giving_item_status AS ENUM (
  'draft',
  'admin_review',
  'active',
  'paused',
  'completed',
  'rejected',
  'cancelled'
);
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
CREATE TYPE public.alumni_giving_item_purpose_type AS ENUM (
  'event_fee',
  'group_campaign',
  'chapter_fund',
  'batch_gift',
  'department_project',
  'institution_general'
);
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
CREATE TYPE public.alumni_giving_item_link_type AS ENUM (
  'event',
  'group',
  'chapter',
  'batch',
  'department',
  'institution'
);
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
CREATE TYPE public.alumni_giving_contribution_status AS ENUM (
  'not_required',
  'pending',
  'payment_submitted',
  'admin_verified',
  'confirmed',
  'failed',
  'cancelled',
  'refunded'
);
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
CREATE TYPE public.alumni_giving_payment_mode AS ENUM (
  'none',
  'manual',
  'mock'
);
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

-- ============================================================================
-- 2. alumni_giving_items
-- Canonical financial item. Created once in Alumni Giving.
-- ============================================================================

CREATE TABLE IF NOT EXISTS public.alumni_giving_items (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  title text NOT NULL,
  description text,
  purpose_type public.alumni_giving_item_purpose_type NOT NULL DEFAULT 'institution_general',
  goal_amount numeric(12,2) CHECK (goal_amount >= 0),
  currency text NOT NULL DEFAULT 'INR',
  payment_mode public.alumni_giving_payment_mode NOT NULL DEFAULT 'none',
  manual_instructions text,
  reference_label text DEFAULT 'Transaction Reference / UTR',
  requires_proof boolean NOT NULL DEFAULT true,
  is_refundable boolean NOT NULL DEFAULT false,
  refund_policy text,
  allow_anonymous boolean NOT NULL DEFAULT false,
  allow_students boolean NOT NULL DEFAULT false,
  allow_employers boolean NOT NULL DEFAULT false,
  compliance_disclaimer text,
  status public.alumni_giving_item_status NOT NULL DEFAULT 'draft',
  starts_at timestamptz,
  ends_at timestamptz,
  created_by uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  reviewed_by uuid REFERENCES public.profiles(id),
  reviewed_at timestamptz,
  review_notes text,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

ALTER TABLE public.alumni_giving_items ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.alumni_giving_items FORCE ROW LEVEL SECURITY;

CREATE INDEX IF NOT EXISTS idx_alumni_giving_items_status ON public.alumni_giving_items(status);
CREATE INDEX IF NOT EXISTS idx_alumni_giving_items_purpose_type ON public.alumni_giving_items(purpose_type);
CREATE INDEX IF NOT EXISTS idx_alumni_giving_items_created_by ON public.alumni_giving_items(created_by);
CREATE INDEX IF NOT EXISTS idx_alumni_giving_items_dates ON public.alumni_giving_items(starts_at, ends_at);

-- ============================================================================
-- 3. alumni_giving_item_links
-- Connects a giving item to any spoke entity (event, group, chapter, etc.).
-- ============================================================================

CREATE TABLE IF NOT EXISTS public.alumni_giving_item_links (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  giving_item_id uuid NOT NULL REFERENCES public.alumni_giving_items(id) ON DELETE CASCADE,
  link_type public.alumni_giving_item_link_type NOT NULL,
  linked_entity_id uuid NOT NULL,
  is_primary boolean NOT NULL DEFAULT false,
  display_context text NOT NULL DEFAULT 'full',
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE(giving_item_id, link_type, linked_entity_id)
);

ALTER TABLE public.alumni_giving_item_links ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.alumni_giving_item_links FORCE ROW LEVEL SECURITY;

CREATE INDEX IF NOT EXISTS idx_alumni_giving_item_links_giving_item_id ON public.alumni_giving_item_links(giving_item_id);
CREATE INDEX IF NOT EXISTS idx_alumni_giving_item_links_entity ON public.alumni_giving_item_links(link_type, linked_entity_id);

-- ============================================================================
-- 4. alumni_giving_contributions
-- Unified contribution record. Replaces legacy event_payment_records
-- and campaign_contributions over time.
-- ============================================================================

CREATE TABLE IF NOT EXISTS public.alumni_giving_contributions (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  giving_item_id uuid NOT NULL REFERENCES public.alumni_giving_items(id) ON DELETE CASCADE,
  contributor_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  amount numeric(12,2) NOT NULL CHECK (amount > 0),
  currency text NOT NULL DEFAULT 'INR',
  status public.alumni_giving_contribution_status NOT NULL DEFAULT 'pending',
  is_anonymous boolean NOT NULL DEFAULT false,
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

ALTER TABLE public.alumni_giving_contributions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.alumni_giving_contributions FORCE ROW LEVEL SECURITY;

CREATE INDEX IF NOT EXISTS idx_alumni_giving_contributions_item_id ON public.alumni_giving_contributions(giving_item_id);
CREATE INDEX IF NOT EXISTS idx_alumni_giving_contributions_contributor_id ON public.alumni_giving_contributions(contributor_id);
CREATE INDEX IF NOT EXISTS idx_alumni_giving_contributions_status ON public.alumni_giving_contributions(status);

-- Partial unique: only one active contribution per user per item.
CREATE UNIQUE INDEX IF NOT EXISTS idx_alumni_giving_contributions_active_unique
  ON public.alumni_giving_contributions(giving_item_id, contributor_id)
  WHERE status IN ('pending', 'payment_submitted', 'admin_verified', 'confirmed');

-- ============================================================================
-- 5. alumni_giving_audit_events
-- Append-only financial audit trail.
-- ============================================================================

CREATE TABLE IF NOT EXISTS public.alumni_giving_audit_events (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  giving_item_id uuid REFERENCES public.alumni_giving_items(id) ON DELETE CASCADE,
  contribution_id uuid REFERENCES public.alumni_giving_contributions(id) ON DELETE CASCADE,
  actor_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  actor_role text,
  action_code text NOT NULL,
  action_label text NOT NULL,
  old_values jsonb,
  new_values jsonb,
  metadata jsonb,
  source text NOT NULL DEFAULT 'rpc',
  created_at timestamptz NOT NULL DEFAULT now()
);

ALTER TABLE public.alumni_giving_audit_events ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.alumni_giving_audit_events FORCE ROW LEVEL SECURITY;

CREATE INDEX IF NOT EXISTS idx_alumni_giving_audit_events_item_id ON public.alumni_giving_audit_events(giving_item_id);
CREATE INDEX IF NOT EXISTS idx_alumni_giving_audit_events_contribution_id ON public.alumni_giving_audit_events(contribution_id);
CREATE INDEX IF NOT EXISTS idx_alumni_giving_audit_events_actor_id ON public.alumni_giving_audit_events(actor_id);
CREATE INDEX IF NOT EXISTS idx_alumni_giving_audit_events_created_at ON public.alumni_giving_audit_events(created_at);

COMMIT;
