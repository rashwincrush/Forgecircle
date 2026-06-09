# Payment Foundation Discovery Report

**Repository:** ForgeCircle (Alumni-Standalone-CLEAN-RESCUE)  
**Branch:** feature/payment-foundation-manual-mock  
**Mode:** FADOS V4 Discovery Mode  
**Date:** 2026-06-09  
**Persona Stack:** ProductArchitect + RevenueArchitect + DatabaseRLS + SecurityAudit + ComplianceRiskReviewer + QAEngineer + FounderRealityCheck

---

## Executive Summary

ForgeCircle has **no existing payment infrastructure**, but the schema already contains unused price fields on events. The codebase has mature patterns for approvals, audit logging, notifications, RLS, and feature flags that we can reuse. The frontend already captures event pricing but displays only a "Contact organizer for payment terms" placeholder. This is a clean foundation build — no prior payment work to untangle.

**Key Verdict:** Schema risk is **LOW**. Existing patterns are strong and consistent. We can proceed to implementation planning.

---

## 1. Events Module

### 1.1 Existing Event Tables

| Table | Purpose | Key Columns |
|-------|---------|-------------|
| `events` | Event definitions | `price` (numeric), `price_type` (text), `cost` (text), `has_cost` (boolean), plus standard event fields |
| `event_attendees` | RSVP/attendance tracking | `event_id`, `user_id`, `attendance_status`, `is_waitlisted`, `registration_date` |
| `event_rsvps` | Volunteer/RSVP interest | `event_id`, `user_id`, `attendance_status`, `wants_to_volunteer` |
| `event_feedback` | Post-event feedback | Ratings, comments, interest level |
| `event_groups` | Event-to-group linkage | `event_id`, `group_id` |

**Verified in schema.sql:** `events` table lines 19232-19294 contain `price`, `price_type`, `cost`, `has_cost`. These fields are populated during event creation but never drive any business logic.

### 1.2 Event Creation Flow

- **Active component:** `frontend/src/components/Events/CreateEvent.js` (not the deprecated `CreateEventForm.js`)
- **Price capture:** Form already includes `price`, `priceType` (free/paid), and `hasCost` fields
- **Current behavior:** When `priceType === 'paid'`, a price input appears with placeholder text "Contact organizer for payment terms." (line 724)
- **No payment processing:** No payment status, no checkout, no verification queue

### 1.3 Event Detail / RSVP Flow

- **Active component:** `frontend/src/components/Events/EventDetail.js`
- **RSVP mechanism:** Direct Supabase insert to `event_rsvps` via `upsertVolunteerRecord()`
- **Attendance tracking:** `event_attendees` table updated separately
- **Real-time:** Supabase channel subscription on `event_attendees` changes
- **No payment gate:** RSVP flow is entirely free; price fields are displayed but non-functional

### 1.4 Event RLS Policies

- `events` table: `FORCE ROW LEVEL SECURITY` with restrictive block policies for rejected/blocked users
- `event_attendees`: Users can SELECT own records; organizers/admins can SELECT for their events
- `event_rsvps`: Users can manage own RSVPs; organizers/admins can view all for their events
- Pattern to follow: `block_*` restrictive policies + `*_select_own` + `*_select_for_my_events_or_admin`

### 1.5 Event Notifications

- `notifications` table has `event_id` column and `module = 'events'` support
- Existing event notification types: `event_created`, `event_published`, `event_updated`
- `notification_events` table logs notification-worthy events before fan-out
- Existing trigger: `trg_event_feedback_notify()` notifies organizer on feedback submission

---

## 2. Groups Module

### 2.1 Existing Group Tables

| Table | Purpose |
|-------|---------|
| `groups` | Group definitions with approval workflow |
| `group_members` | Active membership (role: admin/member, status: active/pending/left/removed) |
| `group_memberships` | Legacy/alternative membership table (owner/admin/member enum) |
| `group_posts`, `group_comments` | Discussion |
| `group_polls`, `group_poll_options`, `group_poll_votes` | Polls |
| `group_documents`, `group_document_pins` | Resources |
| `group_invitations` | Invitations with expiry |
| `group_audit_log` | Group-level changes |
| `group_membership_audit` | Membership changes |
| `group_rate_limits` | Rate limiting |

### 2.2 Group Permission Model

- **Platform Admin / Super Admin:** Site-wide access to all groups
- **Group Admin:** Specific to one group; can edit, archive, manage members, pin docs
- **Member:** Can post (unless admin-only), comment, vote in polls
- **Key RLS helper:** `is_group_admin(p_group_id, p_user_id)` checks platform admin OR group admin role with active status

### 2.3 Group Tabs (GroupDetail.js)

Current tabs in `frontend/src/components/Groups/GroupDetail.js` (lines 1448-1500):

1. **Posts** (icon: MessageSquare) — inline
2. **Members** (icon: Users) — inline
3. **About** (icon: Info) — inline
4. **Polls** (icon: BarChart3) — `GroupPollsTab.jsx`
5. **Resources** (icon: Link2) — `GroupResourcesTab.jsx`

**Pattern:** Tab buttons in a `<nav>` with `activeTab` state; conditional rendering of tab panels. A 6th "Campaigns" tab can follow this exact pattern.

### 2.4 Group API

- **Primary:** `frontend/src/api/groups.ts` (TypeScript, RPC-based, SECURITY DEFINER)
- **Legacy:** `frontend/src/api/groups.js` (JavaScript)
- **Pattern:** All mutations use `supabase.rpc('function_name', params)` rather than direct table writes

---

## 3. Admin Module

### 3.1 Existing Admin Tables

| Table | Purpose |
|-------|---------|
| `profile_approval_audit` | Profile approval decisions with old/new status |
| `admin_actions` | Generic admin action log |
| `activity_events` | **Canonical audit trail** (append-only, rich metadata) |
| `activity_logs` | Simpler activity variant |
| `user_activity_logs` | User-focused activity with IP/UA |
| `admin_analytics_audit_log` | Admin function call auditing |
| `admin_deletion_audit_log` | Deletion audit trail |
| `csv_import_history` | CSV import/export tracking |
| `data_validation_runs` | Data integrity checks |
| `admin_notifications` | Admin-only notifications |

### 3.2 Approval Queue Pattern

- **Frontend:** `frontend/src/components/Admin/UserApprovalDashboard.js`
- **RPC:** `admin_list_profiles_for_approval()`, `admin_count_profiles_for_approval()`, `admin_update_profile_approval()`
- **Audit:** Every decision writes to `profile_approval_audit` AND `admin_actions`
- **Pattern to replicate for payments:** List pending → count total → update status with notes → audit log → notify user

### 3.3 CSV Export Pattern

- **Component:** `frontend/src/components/Admin/CSVExport.js`
- **Supported tables:** profiles, events, companies, job_postings, mentorship_requests, group_posts
- **Pattern:** Fetch data → map to friendly headers → escape values → UTF-8 BOM → download with timestamp
- **Logging:** Every export recorded in `csv_import_history`

### 3.4 Role Checks

- **Frontend:** `AuthContext.js` provides `getUserRole()`, `isAdmin`, `isSuperAdminFn()`
- **Backend RLS helpers:**
  - `app_is_admin()` / `app_is_admin_of(uid)` — checks `user_roles` table
  - `is_super_admin()` / `is_super_admin(uid)` — checks `profiles.role = 'super_admin'`
  - `is_site_admin()` — checks `profiles.is_admin`
  - `is_group_admin(gid, uid)` — platform admin OR group member with admin role

---

## 4. Backend / Supabase

### 4.1 Feature Flags System

**CRITICAL FINDING:** `feature_flags` table **EXISTS** in schema.sql (line 25579):

```sql
CREATE TABLE IF NOT EXISTS "public"."feature_flags" (
    "key" "text" NOT NULL,
    "enabled" boolean DEFAULT false NOT NULL
);
ALTER TABLE "public"."feature_flags" ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Admins manage features" ON "public"."feature_flags"
    TO "authenticated"
    USING (public.get_user_role(auth.uid()) = ANY (ARRAY['admin','super_admin']))
    WITH CHECK (public.get_user_role(auth.uid()) = ANY (ARRAY['admin','super_admin']));
```

**No `app_settings` table exists** despite `AppSettings.js` referencing it. The existing `feature_flags` table (key + enabled) is sufficient for boolean toggles but lacks typed values. For payment settings we have two options:
1. Extend `feature_flags` with a `value`/`type` column
2. Create a dedicated `app_settings` or `payment_settings` table

**Recommendation:** Create a dedicated `payment_settings` table with typed columns for payment configuration, and reuse `feature_flags` for simple on/off toggles.

### 4.2 Existing RPC / RLS Helper Functions

Verified helper functions in schema.sql:
- `app_is_admin()` / `app_is_admin_of(uuid)` — SECURITY DEFINER
- `is_super_admin()` / `is_super_admin(uuid)` — SECURITY DEFINER
- `is_site_admin()` — checks `profiles.is_admin`
- `is_group_admin(gid, uid)` — platform admin OR active group admin
- `app_profile_is_approved()` — checks approval status
- `app_profile_is_deleted_or_inactive()` — soft-delete check
- `app_profile_is_rejected()` — rejection check
- `get_user_role()` / `get_user_role(uid)` — returns role text

### 4.3 Notifications System

```sql
CREATE TABLE "public"."notifications" (
    "id" uuid PRIMARY KEY,
    "title" text,
    "message" text NOT NULL,
    "link" text,
    "is_read" boolean DEFAULT false,
    "type" text DEFAULT 'system',
    "recipient_id" uuid NOT NULL,
    "sender_id" uuid,
    "event_id" uuid,
    "profile_id" uuid,
    "group_id" uuid,
    "metadata" jsonb DEFAULT '{}',
    "module" notification_module,  -- jobs, events, mentorship, groups, dm, system
    "type_enum" notification_type_enum,
    "idempotency_key" text,
    "audience" notification_audience_enum,  -- user, admin
    "is_bell_visible" boolean,
    "subject_user_id" uuid
);
```

**Reusable:** Yes. We can add new `notification_type_enum` values for payment events.

### 4.4 Activity / Audit Logging

```sql
CREATE TABLE "public"."activity_events" (
    "id" uuid PRIMARY KEY,
    "actor_id" uuid,
    "actor_role" text,
    "category" activity_category NOT NULL,  -- browse, create, update, delete, relationship, permission, auth, system
    "action_code" text NOT NULL,
    "action_label" text,
    "entity_type" activity_entity_type NOT NULL,
    "entity_id" uuid,
    "entity_name" text,
    "metadata" jsonb DEFAULT '{}',
    "old_values" jsonb,
    "new_values" jsonb,
    "route" text,
    "source" text DEFAULT 'backend',
    "impact" jsonb,
    "ip_address" inet,
    "user_agent" text,
    "created_at" timestamp DEFAULT now(),
    "idempotency_key" text
);
```

**Reusable:** Yes. This is the canonical audit trail. We will log all payment status transitions here.

### 4.5 Edge Functions

26 edge functions exist. None are payment-related. No payment webhooks, no provider integrations.

### 4.6 Migrations

No payment-related migrations exist. Naming convention: `YYYYMMDD_description.sql`.

---

## 5. Existing Tables to Reuse

| Table | Reuse For | How |
|-------|-----------|-----|
| `events` | Event price settings | `price`, `price_type`, `has_cost` already exist; add `payment_mode` if needed |
| `event_attendees` | Link user to event | Add `payment_status` column OR keep pure and link to new `event_payment_records` |
| `feature_flags` | Feature toggles | Insert rows: `event_payments_enabled`, `group_campaigns_enabled` |
| `notifications` | User/admin alerts | Add payment notification types |
| `activity_events` | Audit trail | Log all payment status transitions |
| `profiles` | Role checks | `role`, `is_admin` used by RLS helpers |
| `groups` | Campaign parent | `id`, `name`, `created_by` |
| `group_members` | Campaign permissions | `is_group_admin()` helper already works |
| `csv_import_history` | Export logging | Reuse pattern for payment/contribution CSV exports |

---

## 6. Existing RLS Patterns to Follow

1. **Block restrictive policies first** — `block_rejected_on_*`, `block_deleted_on_*`, `block_*_from_blocked_users`
2. **Self-access policies** — `*_select_own`, `*_insert_self`, `*_update_self`, `*_delete_self`
3. **Admin/organizer override** — `*_select_for_my_events_or_admin`, `*_for_my_events_or_admin`
4. **Helper function checks** — Use `app_is_admin()`, `is_super_admin()`, `is_group_admin()` in policy definitions
5. **FORCE ROW LEVEL SECURITY** — Always enabled on new tables
6. **No frontend direct status updates** — Enforced via restrictive UPDATE policies that only allow specific transitions

---

## 7. Exact Files Likely to Change

### Phase 1 (Database/Foundation)
- `supabase/migrations/20260609_payment_foundation_phase1.sql` — NEW
- `schema.sql` — Add new tables, types, policies, functions (or keep schema.sql as generated and use migrations)

### Phase 2 (Event Payments UI)
- `frontend/src/components/Events/CreateEvent.js` — Wire price fields to payment mode toggle
- `frontend/src/components/Events/EventDetail.js` — Add payment status display, manual payment instructions
- `frontend/src/components/Events/MyRegistrationsList.js` — Show payment status per registration
- `frontend/src/hooks/useEventData.js` — Add payment status hooks
- `frontend/src/components/Admin/` — Add payment verification queue component
- `frontend/src/api/` — Add payments API module

### Phase 3 (Group Campaigns UI)
- `frontend/src/components/Groups/GroupDetail.js` — Add Campaigns tab
- `frontend/src/components/Groups/GroupCampaignsTab.jsx` — NEW
- `frontend/src/api/groups.ts` — Add campaign RPC wrappers

### Phase 4 (Provider Adapter)
- Document only; no file changes.

---

## 8. Exact Migrations Likely to Add

1. **Payment types/enums** — `event_payment_status`, `campaign_status`, `contribution_status`, `payment_mode`
2. **`event_payment_settings`** — Per-event payment configuration
3. **`event_payment_records`** — Individual user payment records for events
4. **`group_campaigns`** — Campaign definitions
5. **`campaign_contributions`** — Individual contributions
6. **`payment_audit_logs`** — Canonical payment audit trail (or reuse `activity_events`)
7. **`payment_settings`** — Global payment configuration (feature flags + compliance)
8. **RLS policies** — For all new tables
9. **RPC functions** — `verify_event_payment()`, `verify_campaign_contribution()`, `get_payment_stats()`
10. **Notification types** — Extend enum or use text types

---

## 9. Feature Flags / Settings Status

- `feature_flags` table: **EXISTS** with `key` + `enabled`
- `app_settings` table: **DOES NOT EXIST** (referenced in AppSettings.js but not in schema)
- **Recommendation:** Use `feature_flags` for simple toggles (`event_payments_enabled`, `group_campaigns_enabled`, `mock_payments_enabled`). Create `payment_settings` for typed configuration (disclaimer text, manual payment instructions, mock mode environment mapping).

---

## 10. Audit Logs Status

- `activity_events`: **EXISTS** and is production-grade
- `profile_approval_audit`: **EXISTS** with old/new status pattern
- `admin_actions`: **EXISTS** with action_type/target_type/metadata
- **Recommendation:** Reuse `activity_events` for all payment status transitions. Create a dedicated `payment_verification_audit` table only if we need old/new value snapshots specific to payments. Given `activity_events` already has `old_values`/`new_values` JSONB columns, we can log everything there.

---

## 11. Notification Reusability

- **Fully reusable.** `notifications` table has `metadata` JSONB, `module` enum, `type` text, `link` text.
- We can add payment-specific `type` values without schema changes (type is `text`).
- `notification_preferences` allows users to opt out of payment notifications if desired.
- Existing email/notification edge functions can be extended or new ones created.

---

## 12. Implementation Risks

| Risk | Level | Mitigation |
|------|-------|------------|
| Schema drift between `schema.sql` and migrations | Medium | Use migrations as source of truth; regenerate `schema.sql` after build |
| `event_attendees` vs `event_rsvps` dual table confusion | Medium | Clarify: `event_attendees` is primary; `event_rsvps` is volunteer interest. Link payments to `event_attendees`. |
| Frontend bypassing RLS to mark payment successful | **High** | Enforce in RLS + RPC: frontend can only INSERT `pending_payment`; UPDATE to `confirmed` requires admin RPC |
| Duplicate payment submissions | Medium | Add `UNIQUE(event_id, user_id, status)` partial index or idempotency key in `event_payment_records` |
| Group campaign compliance (80G, FCRA) | Low | Explicitly disabled in Phase 1; compliance disclaimer required before activation |
| Mock payments leaking to production | Low | `mock_payments_enabled` tied to environment detection or explicit admin config |
| Feature flags table is too simple (no `value` column) | Low | Create `payment_settings` alongside `feature_flags` for typed config |

---

## 13. Recommended Minimal Schema (Phase 1)

### New Types
```sql
CREATE TYPE event_payment_status AS ENUM (
  'not_required', 'pending_payment', 'payment_submitted',
  'admin_verified', 'confirmed', 'failed', 'cancelled', 'refunded'
);

CREATE TYPE campaign_status AS ENUM (
  'draft', 'admin_review', 'active', 'paused', 'completed', 'rejected', 'cancelled'
);

CREATE TYPE contribution_status AS ENUM (
  'pending', 'payment_submitted', 'admin_verified', 'confirmed', 'failed', 'cancelled', 'refunded'
);

CREATE TYPE payment_mode AS ENUM (
  'none', 'manual', 'mock', 'provider'
);
```

### New Tables
```sql
-- Per-event payment configuration
CREATE TABLE event_payment_settings (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  event_id uuid NOT NULL UNIQUE REFERENCES events(id) ON DELETE CASCADE,
  payment_mode payment_mode DEFAULT 'none',
  amount numeric(12,2),
  currency text DEFAULT 'INR',
  manual_instructions text,
  reference_label text DEFAULT 'Transaction Reference / UTR',
  requires_proof boolean DEFAULT true,
  is_refundable boolean DEFAULT false,
  refund_policy text,
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now()
);

-- Individual event payment records
CREATE TABLE event_payment_records (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  event_id uuid NOT NULL REFERENCES events(id) ON DELETE CASCADE,
  user_id uuid NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  amount numeric(12,2) NOT NULL,
  currency text NOT NULL DEFAULT 'INR',
  status event_payment_status DEFAULT 'pending_payment',
  proof_reference text,
  proof_notes text,
  proof_upload_url text,
  submitted_at timestamptz,
  verified_by uuid REFERENCES profiles(id),
  verified_at timestamptz,
  verification_notes text,
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now()
);

-- Group campaigns (ForgeCircle Giving)
CREATE TABLE group_campaigns (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  group_id uuid NOT NULL REFERENCES groups(id) ON DELETE CASCADE,
  created_by uuid NOT NULL REFERENCES profiles(id),
  title text NOT NULL,
  description text,
  goal_amount numeric(12,2),
  currency text DEFAULT 'INR',
  status campaign_status DEFAULT 'draft',
  starts_at timestamptz,
  ends_at timestamptz,
  compliance_disclaimer text,
  allow_anonymous boolean DEFAULT false,
  reviewed_by uuid REFERENCES profiles(id),
  reviewed_at timestamptz,
  review_notes text,
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now()
);

-- Campaign contributions
CREATE TABLE campaign_contributions (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  campaign_id uuid NOT NULL REFERENCES group_campaigns(id) ON DELETE CASCADE,
  contributor_id uuid NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  amount numeric(12,2) NOT NULL,
  currency text NOT NULL DEFAULT 'INR',
  status contribution_status DEFAULT 'pending',
  is_anonymous boolean DEFAULT false,
  donor_note text,
  proof_reference text,
  proof_upload_url text,
  submitted_at timestamptz,
  verified_by uuid REFERENCES profiles(id),
  verified_at timestamptz,
  verification_notes text,
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now()
);

-- Global payment settings (typed, not just boolean flags)
CREATE TABLE payment_settings (
  key text PRIMARY KEY,
  value text NOT NULL,
  value_type text NOT NULL CHECK (value_type IN ('text','number','boolean','json')),
  description text,
  updated_by uuid REFERENCES profiles(id),
  updated_at timestamptz DEFAULT now()
);
```

### Feature Flag Rows (to insert)
```sql
INSERT INTO feature_flags (key, enabled) VALUES
  ('event_payments_enabled', false),
  ('group_campaigns_enabled', false),
  ('mock_payments_enabled', false),
  ('provider_payments_enabled', false),
  ('foreign_donations_enabled', false),
  ('tax_benefit_enabled', false);
```

### Default Payment Settings (to insert)
```sql
INSERT INTO payment_settings (key, value, value_type, description) VALUES
  ('manual_payments_enabled', 'true', 'boolean', 'Allow manual payment collection'),
  ('mock_payments_enabled', 'false', 'boolean', 'Allow mock payments (local/staging/demo only)'),
  ('provider_payments_enabled', 'false', 'boolean', 'Allow provider payment integration'),
  ('foreign_donations_enabled', 'false', 'boolean', 'Allow contributions from foreign donors'),
  ('tax_benefit_enabled', 'false', 'boolean', 'Enable tax-benefit receipts (80G ready)'),
  ('default_currency', 'INR', 'text', 'Default currency for all payments'),
  ('compliance_disclaimer', 'Contributions are voluntary and do not qualify for tax deductions unless explicitly stated.', 'text', 'Shown on all campaign pages');
```

---

## 14. What NOT to Build in Phase 1

Per the product decision, Phase 1 is **database/backend foundation only**:

- [ ] No Razorpay integration
- [ ] No Stripe integration
- [ ] No payment SDKs in frontend
- [ ] No API keys or webhook secrets in repo
- [ ] No real money processing
- [ ] No 80G/tax-benefit receipts
- [ ] No FCRA or foreign donation support
- [ ] No card/bank data storage
- [ ] No automated invoice generation (basic reference page only)
- [ ] No Event Payments UI (Phase 2)
- [ ] No Group Campaigns UI (Phase 3)
- [ ] No Provider Adapter (Phase 4)

---

## 15. Verification Checklist

Before proceeding to implementation, confirm:
- [x] Discovery inspected all required modules
- [x] Schema risk assessed as LOW
- [x] Existing tables, RLS, notifications, audit logs identified
- [x] Feature flags system exists and is usable
- [x] No prior payment work conflicts
- [x] Frontend price fields exist but are non-functional (safe to extend)
- [x] Implementation phases defined
- [x] "What NOT to build" documented

---

## Sign-off

**Discovery Mode Status:** COMPLETE  
**Recommendation:** Proceed to `PAYMENT_FOUNDATION_IMPLEMENTATION_PLAN.md` and request human approval before executing Phase 1 migrations.
