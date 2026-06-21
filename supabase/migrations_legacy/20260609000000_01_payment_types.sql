-- Payment Foundation Phase 1 — Type Definitions
-- Branch: feature/payment-foundation-manual-mock
-- Scope: provider-free, manual/mock mode only
-- Date: 2026-06-09

BEGIN;

DO $$ BEGIN
CREATE TYPE public.event_payment_status AS ENUM (
  'not_required',
  'pending_payment',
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
CREATE TYPE public.campaign_status AS ENUM (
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
CREATE TYPE public.contribution_status AS ENUM (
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
CREATE TYPE public.payment_mode AS ENUM (
  'none',
  'manual',
  'mock',
  'provider'
);
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

COMMIT;
