# Payment Foundation Implementation Plan

**Repository:** ForgeCircle (Alumni-Standalone-CLEAN-RESCUE)
**Branch:** feature/payment-foundation-manual-mock
**Goal:** Implement a provider-free Payment Foundation supporting manual/mock Event Payments and feature-flagged Group Campaigns / ForgeCircle Giving
**Date:** 2026-06-09
**Persona Stack:** ProductArchitect + RevenueArchitect + DatabaseRLS + SecurityAudit + ComplianceRiskReviewer + QAEngineer + FounderRealityCheck

---

## 0. Principles

1. No provider integration in Phase 1-3. Razorpay and Stripe are explicitly out of scope.
2. No real money processing without client readiness. Manual/mock only.
3. No compliance claims. 80G, FCRA, tax benefits are disabled by default and flagged as future-only.
4. Security-first. Every new table gets RLS. Frontend cannot directly mark payment as successful.
5. Audit everything. Every status transition logged to `activity_events` with `old_values`/`new_values`.
6. Feature-flagged. Both Event Payments and Group Campaigns are disabled by default.
7. Follow existing patterns. Reuse `feature_flags`, `activity_events`, `notifications`, `admin_update_profile_approval` patterns.

---

## PHASE 1 — Payment Foundation (Database + Backend Only)

**Scope:** Migrations, RLS, RPC functions, feature flags, payment settings, audit logging. No UI changes.

### 1.1 Migration: Create Types

File: `supabase/migrations/20260609_01_payment_types.sql`

```sql
BEGIN;

CREATE TYPE public.event_payment_status AS ENUM (
  'not_required', 'pending_payment', 'payment_submitted',
  'admin_verified', 'confirmed', 'failed', 'cancelled', 'refunded'
);

CREATE TYPE public.campaign_status AS ENUM (
  'draft', 'admin_review', 'active', 'paused', 'completed', 'rejected', 'cancelled'
);

CREATE TYPE public.contribution_status AS ENUM (
  'pending', 'payment_submitted', 'admin_verified', 'confirmed', 'failed', 'cancelled', 'refunded'
);

CREATE TYPE public.payment_mode AS ENUM (
  'none', 'manual', 'mock', 'provider'
);

COMMIT;
```

### 1.2 Migration: Create Tables

File: `supabase/migrations/20260609_02_payment_tables.sql`

```sql
BEGIN;

CREATE TABLE public.event_payment_settings (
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

CREATE TABLE public.event_payment_records (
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
  updated_at timestamptz DEFAULT now(),
  CONSTRAINT event_payment_no_duplicate_active
    UNIQUE NULLS NOT DISTINCT (event_id, user_id, status)
    DEFERRABLE INITIALLY DEFERRED
);
ALTER TABLE public.event_payment_records ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.event_payment_records FORCE ROW LEVEL SECURITY;
CREATE INDEX idx_event_payment_records_event_id ON public.event_payment_records(event_id);
CREATE INDEX idx_event_payment_records_user_id ON public.event_payment_records(user_id);
CREATE INDEX idx_event_payment_records_status ON public.event_payment_records(status);

-- Partial unique index: only one active payment record per user per event.
CREATE UNIQUE INDEX idx_event_payment_active_unique
  ON public.event_payment_records(event_id, user_id)
  WHERE status IN ('pending_payment', 'payment_submitted', 'admin_verified', 'confirmed');

CREATE TABLE public.group_campaigns (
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
CREATE INDEX idx_group_campaigns_group_id ON public.group_campaigns(group_id);
CREATE INDEX idx_group_campaigns_status ON public.group_campaigns(status);

CREATE TABLE public.campaign_contributions (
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
CREATE INDEX idx_campaign_contributions_campaign_id ON public.campaign_contributions(campaign_id);
CREATE INDEX idx_campaign_contributions_contributor_id ON public.campaign_contributions(contributor_id);
CREATE INDEX idx_campaign_contributions_status ON public.campaign_contributions(status);

CREATE TABLE public.payment_settings (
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
```

### 1.3 Migration: RLS Policies

File: `supabase/migrations/20260609_03_payment_rls.sql`

See full policy set in the Discovery Report. Key principles:
- `event_payment_settings`: readable by all; writable by event organizer or admin.
- `event_payment_records`: users read own; organizers read theirs; admins read all. Users can insert own. Users can update only proof fields while status is pending/submitted/failed. Status transitions to verified/confirmed/refunded/cancelled require RPC.
- `group_campaigns`: active campaigns visible to members; draft visible to creator/group admin. Group admins insert. Group admins + platform admins update.
- `campaign_contributions`: users read own; campaign admins read theirs; admins read all. Users insert own. Status transitions require RPC.
- `payment_settings`: readable by all; writable by admin only.

### 1.4 Migration: RPC Functions

File: `supabase/migrations/20260609_04_payment_rpc.sql`

Key functions:
- `verify_event_payment(p_payment_id, p_decision, p_notes)` — admin only; validates status transitions; writes audit log; notifies user.
- `confirm_event_payment(p_payment_id)` — admin only; transitions `admin_verified` to `confirmed`.
- `submit_event_payment(p_event_id, p_proof_reference, ...)` — user-facing; checks feature flag; prevents duplicate active submissions; creates record with `payment_submitted`.
- `verify_campaign_contribution(p_contribution_id, p_decision, p_notes)` — admin or group admin; same pattern as event payments.
- `confirm_campaign_contribution(p_contribution_id)` — admin or group admin.
- `submit_campaign_contribution(p_campaign_id, p_amount, ...)` — user-facing; checks feature flag and campaign status.

Every function:
- Validates caller role.
- Validates state machine (no illegal transitions).
- Updates `verified_by` and `verified_at`.
- Inserts into `activity_events` with `old_values`/`new_values`.
- Sends notification to user on verify/refund.

### 1.5 Migration: Feature Flags & Defaults

File: `supabase/migrations/20260609_05_payment_defaults.sql`

```sql
BEGIN;

INSERT INTO public.feature_flags (key, enabled) VALUES
  ('event_payments_enabled', false),
  ('group_campaigns_enabled', false),
  ('mock_payments_enabled', false),
  ('provider_payments_enabled', false),
  ('foreign_donations_enabled', false),
  ('tax_benefit_enabled', false)
ON CONFLICT (key) DO NOTHING;

INSERT INTO public.payment_settings (key, value, value_type, description) VALUES
  ('manual_payments_enabled', 'true', 'boolean', 'Allow manual payment collection'),
  ('mock_payments_enabled', 'false', 'boolean', 'Allow mock payments (local/staging/demo only)'),
  ('provider_payments_enabled', 'false', 'boolean', 'Allow provider payment integration'),
  ('foreign_donations_enabled', 'false', 'boolean', 'Allow contributions from foreign donors'),
  ('tax_benefit_enabled', 'false', 'boolean', 'Enable tax-benefit receipts (80G ready)'),
  ('default_currency', 'INR', 'text', 'Default currency for all payments'),
  ('compliance_disclaimer', 'Contributions are voluntary and do not qualify for tax deductions unless explicitly stated.', 'text', 'Shown on all campaign pages')
ON CONFLICT (key) DO UPDATE SET value = EXCLUDED.value, value_type = EXCLUDED.value_type;

COMMIT;
```

### 1.6 Phase 1 Deliverables

| # | Deliverable | File(s) |
|---|-------------|---------|
| 1 | Payment types/enums | `supabase/migrations/20260609_01_payment_types.sql` |
| 2 | Payment tables | `supabase/migrations/20260609_02_payment_tables.sql` |
| 3 | RLS policies | `supabase/migrations/20260609_03_payment_rls.sql` |
| 4 | RPC functions | `supabase/migrations/20260609_04_payment_rpc.sql` |
| 5 | Feature flags & defaults | `supabase/migrations/20260609_05_payment_defaults.sql` |
| 6 | QA checklist | See Section 6 |
| 7 | Security checklist | See Section 7 |
| 8 | Compliance disclaimer copy | See Section 8 |

---

## PHASE 2 — Event Payments UI

**Prerequisite:** Phase 1 merged and deployed. Feature flag `event_payments_enabled` toggled per environment.

### 2.1 Frontend Changes

- `frontend/src/components/Events/CreateEvent.js` — Add `paymentMode` selector (none/manual/mock). Wire existing `price`/`priceType` fields to create `event_payment_settings` row. Show manual instructions, reference label, requires proof fields when mode is manual/mock.
- `frontend/src/components/Events/EditEvent.js` — Update existing event payment settings.
- `frontend/src/components/Events/EventDetail.js` — Display payment badge if paid. Show manual instructions. Show "Submit Payment Proof" form (reference + notes + optional upload). Display current payment status. Show confirmed registration only after `status = 'confirmed'`.
- `frontend/src/components/Events/MyRegistrationsList.js` — Show payment status column; link to complete payment if pending.
- `frontend/src/components/Admin/PaymentVerificationQueue.jsx` — **NEW.** Clone `UserApprovalDashboard.js` pattern. List `event_payment_records` with `status = 'payment_submitted'`. Allow verify/reject/cancel with notes. Show proof_reference and proof_upload_url.
- `frontend/src/components/Admin/AdminSettings.js` — Add "Payment Settings" tab to toggle `manual_payments_enabled`, edit `compliance_disclaimer`, view `mock_payments_enabled` (read-only warning if production).
- `frontend/src/api/payments.js` — **NEW.** `submitEventPayment()`, `getMyEventPayments()`, `getEventPaymentsForVerification()`, `adminVerifyEventPayment()`, `confirmEventPayment()`.
- `frontend/src/hooks/usePayments.js` — **NEW.** React Query hooks for payment data.

### 2.2 Backend Additions

- Storage bucket: `payment_proofs` with RLS (users upload own, admins read all).
- Optional view: `v_event_payment_stats` for admin dashboard counts.

### 2.3 Compliance & Security

- Manual payment instructions are plain text; no sensitive account numbers stored.
- Proof uploads go to dedicated storage bucket.
- Mock payment button visible only when `mock_payments_enabled = true`.
- Frontend cannot mark payment as successful. Only `verify_event_payment` RPC can.

---

## PHASE 3 — Group Campaigns UI

**Prerequisite:** Phase 2 stable. Feature flag `group_campaigns_enabled` toggled.

### 3.1 Frontend Changes

- `frontend/src/components/Groups/GroupDetail.js` — Add "Campaigns" tab next to Resources. Conditional on feature flag + membership.
- `frontend/src/components/Groups/GroupCampaignsTab.jsx` — **NEW.** List active/past campaigns. Progress bar counts only `confirmed` contributions. Group admin sees "Create Campaign" button.
- `frontend/src/components/Groups/CreateCampaignModal.jsx` — **NEW.** Title, description, goal_amount, ends_at, compliance_disclaimer (prefilled), allow_anonymous. Creates campaign in `draft` or `admin_review`.
- `frontend/src/components/Groups/CampaignDetail.jsx` — **NEW.** Campaign detail with progress, donor list (anonymous masking), contribution form (amount + donor_note + anonymous toggle + proof reference). Manual/mock only.
- `frontend/src/components/Admin/CampaignReviewQueue.jsx` — **NEW.** Admin approval queue for campaigns in `admin_review`.
- `frontend/src/components/Admin/ContributionVerificationQueue.jsx` — **NEW.** Similar to PaymentVerificationQueue but for campaign contributions.
- `frontend/src/api/groups.ts` — Add campaign RPC wrappers.

### 3.2 Backend Additions

- Storage bucket: `campaign_proofs` with RLS.
- Optional RPC: `get_campaign_stats(campaign_id)` returns total, verified amount, donor count.
- Optional RPC: `pause_campaign()`, `complete_campaign()` for group admins.

### 3.3 Compliance & Security

- `compliance_disclaimer` displayed on every campaign page. Cannot be hidden.
- `allow_anonymous` masks contributor in public lists; admins still see real identity.
- Verified contribution amount ONLY counts `status = 'confirmed'` toward progress bar.
- CSV export available to group admin and platform admin.

---

## PHASE 4 — Provider Adapter (Document Only)

**Not implemented now.**

Create `docs/payments/PROVIDER_ADAPTER_FUTURE.md` documenting:

- Razorpay first for India; Stripe later for international alumni.
- Backend-only API keys stored in Supabase Vault or environment secrets.
- Webhook signature verification with idempotent processing.
- No card/bank data stored in ForgeCircle DB.
- Provider feature flags: `provider_payments_enabled` already exists.
- Future enum value: `payment_mode = 'provider'`.
- Future tables: `provider_webhooks`, `provider_transactions` (linked by provider_ref).

---

## 5. Security Requirements

| # | Requirement | Implementation |
|---|-------------|----------------|
| 1 | No secrets in frontend | No API keys, no webhook secrets, no service role key. |
| 2 | No provider keys in repo | Keys stored in Supabase Vault or env vars only. |
| 3 | No service role key in frontend | Standard anon/service split; frontend uses anon key + RLS. |
| 4 | No frontend direct status update to paid/verified/confirmed | RLS UPDATE policy blocks status changes. Only RPC functions with SECURITY DEFINER can transition status. |
| 5 | Every status transition audited | `activity_events` inserted on every verify/confirm/reject/cancel/refund. |
| 6 | Every admin verification tied to authenticated admin user | `verified_by = auth.uid()` set by RPC, not client. |
| 7 | Duplicate payment/contribution prevention | `UNIQUE NULLS NOT DISTINCT (event_id, user_id, status)` partial constraint + application-level idempotency check in RPC. |
| 8 | RLS test cases required | Admin can read all; user can read own; non-member cannot read. |
| 9 | Feature flags disabled by default | `event_payments_enabled`, `group_campaigns_enabled` default false. |
| 10 | Mock payments environment-gated | `mock_payments_enabled` flag + environment check. |

---

## 6. QA Checklist

### Phase 1 QA

- [ ] Migrations apply cleanly in local Supabase.
- [ ] All new tables have `FORCE ROW LEVEL SECURITY`.
- [ ] `feature_flags` rows inserted with correct defaults (all false except manual_payments_enabled in settings).
- [ ] `payment_settings` rows inserted with correct defaults.
- [ ] Enum values match required statuses exactly.
- [ ] `event_payment_records` unique constraint prevents duplicate active submissions.
- [ ] Indexes exist on foreign keys and status columns.
- [ ] RPC functions reject unauthorized callers.
- [ ] RPC functions reject invalid status transitions.
- [ ] RPC functions write `activity_events` on every call.
- [ ] RPC functions set `verified_by` and `verified_at`.
- [ ] RLS policies tested:
  - [ ] User A cannot read User B's payment record.
  - [ ] Event organizer can read all payments for their event.
  - [ ] Admin can read all payment records.
  - [ ] User can insert own payment record.
  - [ ] User cannot UPDATE status to `confirmed` directly.
- [ ] Build passes (`npm run build` or equivalent).

### Phase 2 QA

- [ ] CreateEvent shows payment mode selector only when feature flag enabled.
- [ ] EventDetail shows "Submit Payment Proof" form for paid events.
- [ ] Mock payment button appears only when mock flag enabled.
- [ ] Admin verification queue lists only `payment_submitted` records.
- [ ] Verify action transitions status to `admin_verified`.
- [ ] Confirm action transitions status to `confirmed`.
- [ ] Reject action transitions status to `failed`.
- [ ] User receives notification after admin verification.
- [ ] MyRegistrationsList shows payment status.
- [ ] CSV export of payment records works.

### Phase 3 QA

- [ ] Campaigns tab appears only when feature flag enabled.
- [ ] Group admin can create campaign.
- [ ] Campaign starts in `draft` or `admin_review`.
- [ ] Admin review queue shows campaigns in `admin_review`.
- [ ] Approved campaign transitions to `active`.
- [ ] Contribution form visible on active campaign.
- [ ] Anonymous contribution hides name in public list.
- [ ] Progress bar counts only `confirmed` contributions.
- [ ] Admin verification queue shows submitted contributions.
- [ ] Compliance disclaimer visible on every campaign page.
- [ ] CSV export of contributions works.

---

## 7. Security Checklist

- [ ] No payment provider SDKs added to frontend package.json.
- [ ] No API keys committed to repo.
- [ ] No service role key exposed in frontend.
- [ ] All new tables have RLS enabled with restrictive policies.
- [ ] Status transitions gated by RPC (not direct table UPDATE from client).
- [ ] `verified_by` set server-side, never client-side.
- [ ] `mock_payments_enabled` cannot be true in production unless explicitly overridden.
- [ ] Proof uploads stored in dedicated bucket with RLS.
- [ ] SQL injection prevented via parameterized RPC.
- [ ] Activity audit logs contain no raw PII in metadata (only IDs, not names/emails).

---

## 8. Compliance Disclaimer Copy

**Default campaign disclaimer (stored in `payment_settings` and shown on every campaign):**

> Contributions are voluntary and do not qualify for tax deductions unless explicitly stated. ForgeCircle is not registered under Section 80G of the Income Tax Act, 1961, and no tax benefit receipts are issued. All contributions are processed in manual or mock mode only; no real-time payment gateway is active. By contributing, you acknowledge that your payment is subject to admin verification and may be refunded if not confirmed. Foreign contributions are not supported at this time.

**Event payment disclaimer (shown on event detail when manual mode is active):**

> This event requires a manual payment. Please follow the payment instructions provided by the organizer. Your registration will be confirmed only after an admin verifies your payment. If you have questions, contact the organizer directly.

---

## 9. Final Report Template

After all phases complete, produce a final report containing:

- Files changed (list all modified and new files).
- Migrations added (list all migration files with descriptions).
- Tests run (list test commands and results).
- Build result (pass/fail with command used).
- What is implemented (summary per phase).
- What is intentionally not implemented (provider integration, 80G, FCRA, real money processing).
- What requires client/legal/payment-provider readiness (provider adapter, tax receipts, foreign donations, compliance registration).

---

## 10. Stop and Approval Gate

**Discovery Mode is complete. Implementation must not begin until:**

1. Human review of `PAYMENT_FOUNDATION_DISCOVERY.md`.
2. Human review of `PAYMENT_FOUNDATION_IMPLEMENTATION_PLAN.md`.
3. Explicit go-ahead for Phase 1 migrations.
4. Confirmation that branch `feature/payment-foundation-manual-mock` is created and isolated from `main` and UAT branches.

**Schema risk assessment: LOW.** Existing patterns are mature and consistent. No prior payment work conflicts. Proceeding with Phase 1 is safe once approved.
