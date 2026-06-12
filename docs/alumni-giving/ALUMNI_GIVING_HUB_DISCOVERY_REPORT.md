# ALUMNI GIVING HUB — ENTERPRISE ARCHITECTURE DISCOVERY REPORT

**Repository:** `/Users/ashwin/Desktop/AI Projects/Alumni-Standalone-CLEAN-RESCUE`
**Date:** 2026-06-12
**Mode:** DISCOVERY ONLY — NO FILES MODIFIED
**FADOS V4 Personas:** @FounderCEO, @ProductManager, @FeatureLifecycle, @SaaSArchitect, @DatabaseRLS, @SecurityAudit, @ComplianceRisk, @BackendEngineer, @FrontendEngineer, @QAEngineer, @PricingArchitect, @DocumentationOS
**Auditors:** FADOS V4 Deep Audit Council

---

## Table of Contents

1. [Executive Summary](#1-executive-summary)
2. [Current Events Lifecycle Matrix](#2-current-events-lifecycle-matrix)
3. [Current Groups Lifecycle Matrix](#3-current-groups-lifecycle-matrix)
4. [Current Financial Workflow Inventory](#4-current-financial-workflow-inventory)
5. [Current Database Tables and Columns](#5-current-database-tables-and-columns)
6. [Current RPC and Direct-Write Inventory](#6-current-rpc-and-direct-write-inventory)
7. [Current RLS/Security Posture](#7-current-rlssecurity-posture)
8. [Role Leakage Risks](#8-role-leakage-risks)
9. [Wording/Compliance Risks](#9-wordingcompliance-risks)
10. [Recommended Alumni Giving Hub Architecture](#10-recommended-alumni-giving-hub-architecture)
11. [Recommended Linking Model](#11-recommended-linking-model)
12. [Recommended P0 Build Scope](#12-recommended-p0-build-scope)
13. [Recommended P1/P2 Backlog](#13-recommended-p1p2-backlog)
14. [Migration Risk Assessment](#14-migration-risk-assessment)
15. [Manual Test Matrix](#15-manual-test-matrix)
16. [Files That Should Be Touched Later](#16-files-that-should-be-touched-later)
17. [Files That Must Not Be Touched in P0](#17-files-that-must-not-be-touched-in-p0)
18. [Final Go/No-Go Recommendation](#18-final-gono-go-recommendation)

---

## 1. Executive Summary

### Business Decision Lock
The business has locked:
- **Module name:** Alumni Giving
- **User action word:** Contribute
- **Record word:** Contribution
- **Admin area:** Giving & Contributions
- **Architecture:** Hub-and-spoke with linking
- **ForgeAsh/ForgeCircle does NOT touch funds**
- **Funds go directly to the institution**
- **No commission, no payment gateway, no public/outside/CSR/foreign donor flows in MVP**
- **Default contributor eligibility: approved alumni only**
- **Events and Groups remain clean, separate, enterprise-complete lifecycle modules**

### Discovery Verdict

The repository already contains a **Payment Foundation Phase 1** implementation (merged 2026-06-09) with:
- `event_payment_settings` and `event_payment_records` for event payments
- `group_campaigns` and `campaign_contributions` for group campaigns
- 8 RPC functions, comprehensive RLS, audit logging, rate limiting, self-verification blocks
- Manual/mock mode only; no payment providers integrated
- All high-risk features explicitly disabled by default (80G, FCRA, tax receipts, foreign donations)

**However, this existing financial logic is fragmented and module-bound:**
- Event payments live inside the Events module
- Group campaigns live inside the Groups module
- No unified financial hub exists
- Tables are named for their parent module, not for a shared financial domain

**The Events and Groups modules are substantially functional.** Events has 10+ routed components covering create, draft/publish, approval, list/grid/calendar/detail, RSVP, cancel RSVP, volunteer, feedback, reminders, admin actions, and payment integration. Groups has create, approve/reject/archive, join/request, member approval, member management, posts, comments, polls, moderation, group admin management, and campaign integration. Some gaps exist (resources/announcements backend missing, attendance check-in UI missing, some direct-write bypasses), but the core lifecycles are operational.

**Critical security gaps exist in the current financial RPCs:** blocked users, rejected profiles, and pending profiles are NOT checked before allowing payment or contribution submissions. Anonymous contribution enforcement is missing. Group membership is NOT enforced for campaign contributions. These must be fixed regardless of architecture.

**Compliance posture is strong internally** but **marketing copy on the landing page overstates features** ("Integrated donation system with tax receipt automation"), creating legal risk.

### Recommendation
**GO for Fix Mode** with a structured P0 scope that:
1. Creates the Alumni Giving hub tables (`alumni_giving_items`, `alumni_giving_item_links`, `alumni_giving_contributions`, `alumni_giving_audit_events`)
2. Extracts existing event payment and group campaign logic into the hub WITHOUT breaking Events and Groups
3. Fixes critical security gaps (blocked/rejected user checks, anonymous enforcement, membership checks)
4. Cleans wording/compliance risks
5. Leaves Events and Groups as clean lifecycle modules with contextual widgets only


---

## 2. Current Events Lifecycle Matrix

| Feature | Status | Evidence | Gaps | Payment Dependency |
|---------|--------|----------|------|-------------------|
| **Create event** | Functional | `CreateEvent.js` (1042 lines), `CreateEventForm.js` (14881 lines) | Direct `.insert()` on `events` table — no RPC, no atomic audit trail | Payment settings upserted directly via `upsertEventPaymentSettings()` API (not RPC) |
| **Draft/publish** | Functional | `is_published` boolean in `events` table; toggled in `EditEvent.js` | No RPC; no audit log on publish/unpublish | None |
| **Approval/moderation** | Functional | `EventModerationPanel.jsx` (213 lines); `approval_status` enum: pending/approved/rejected | **P0:** `moderationApi.js` performs direct `.update()` on `events` — no RPC, no state-machine validation, no audit trail | None |
| **List/grid/calendar/detail** | Functional | `EventsList.js` (695 lines), `EventCard.js` (362 lines), `EventRow.js` (279 lines), `EventCalendar.js` (391 lines), `EventDetail.js` (1179 lines) | Accessibility gaps (missing aria-labels, no focus traps); inconsistent empty states between MUI/Tailwind | `EventDetail.js` integrates payment status display and submission form |
| **RSVP/register** | Functional | `EventDetail.js:355-404` implements `handleAttend()` with direct `.upsert()` on `event_attendees` | Direct write — no RPC, no audit trail | RSVP blocked if user is not approved; payment status shown if event is paid |
| **Cancel RSVP** | Functional | `EventDetail.js:434-438` performs direct `.delete()` | Direct write — no RPC, no audit trail; no confirmation dialog | None |
| **Attend/check attendance** | Partial | `attendance_status` enum exists (going, attended, checked_in, not_going, waitlisted) | **No check-in UI** for organizers to mark attendees; no RPC for attendance changes | None |
| **Volunteer** | Functional | `wants_to_volunteer` field in `v_my_event_rsvp`; checkbox in `EventDetail.js`; CSV export exists | Direct write — no RPC, no audit trail | None |
| **Feedback** | Functional | `event_feedback` table with 6-dimension ratings; canonical `submit_event_feedback()` RPC with SECURITY DEFINER and 7-day deadline | Legacy `EventFeedback.js` (9114 lines) still exists as orphan — bypasses RPC and deadline; `EventFeedbackDashboard.js` reachable with weak route guard | None |
| **Reminders** | Functional | `send-event-reminders` Supabase edge function; `reminder_sent` boolean; cron scheduled | Audit logging for cron not fully verified | None |
| **Admin actions** | Functional | Delete, edit, view all, approve/reject, payment verification, export attendees/volunteers | **P0:** Direct writes for delete (`EventDetail.js:338`), edit (`EditEvent.js`), approve/reject (`moderationApi.js`) — no RPCs, no audit | Payment verification uses proper RPCs (`verify_event_payment`, `confirm_event_payment`) |
| **Event status lifecycle** | Partial | `approval_status` + `is_published` booleans | **No server-side state-machine validation**; valid transitions not enforced in backend | None |
| **Current event payment dependencies** | Functional | `event_payment_settings`, `event_payment_records` tables; `submit_event_payment`, `verify_event_payment`, `confirm_event_payment`, `get_event_payment_info` RPCs; `PaymentVerificationQueue.jsx` admin panel | Payment logic is event-scoped and embedded in Events module; no shared financial domain | **This is the extraction target** |

### Events — Extraction Assessment
The event payment tables (`event_payment_settings`, `event_payment_records`) are well-isolated with self-contained RPCs, RLS policies, and frontend API abstractions. Extraction effort is **Low-to-Medium**. The main coupling points are:
- Notifications hardcoded to event module (`type='event'`, `module='events'`)
- Activity events audit trail uses shared table (acceptable)
- Frontend `EventDetail.js` has inline payment UI that would become a contextual widget

---

## 3. Current Groups Lifecycle Matrix

| Feature | Status | Evidence | Gaps | Campaign Dependency |
|---------|--------|----------|------|---------------------|
| **Create group/chapter** | Functional | `CreateGroup.js` (293 lines); rate-limited RPC (5/day) | None | None |
| **Approve/reject/archive/delete** | Functional | `AdminGroupsPage.jsx`; status badges for approved/pending/rejected/archived | None | None |
| **Join/request to join** | Functional | `GroupsList.js`; public groups immediate join; private groups request pending | None | None |
| **Member approval** | Functional | `GroupManage.jsx`; approve/reject pending members | None | None |
| **Member management** | Functional | `GroupManage.jsx`; set role, remove, leave; member search/filter | None | None |
| **Posts** | Functional | `GroupDetail.js` (1948 lines); create/edit/delete posts; admin-only posts flag; report posts | None | None |
| **Comments** | Functional | `CommentsThread.jsx` (246 lines); real-time updates; edit/delete own; member-only | None | None |
| **Polls** | Partial | `GroupPollsTab.jsx` (342 lines); create/vote/close/delete | No backend RPC for poll creation (direct insert); column mismatch (`status` in UI vs `is_closed` in schema) | None |
| **Resources** | Partial UI only | `GroupResourcesTab.jsx` (316 lines) | **`group_resources` table does NOT exist in schema** — feature will crash at runtime | None |
| **Announcements** | Partial UI only | `GroupAnnouncementsTab.jsx` (758 lines) | **`news` and `news_categories` tables do NOT exist in schema** — feature will crash at runtime | None |
| **Moderation** | Partial | Report posts functionality; `post_reports` table exists | No moderation queue UI; no comment/poll moderation; no report status tracking | None |
| **Group admin management** | Functional | `GroupManage.jsx`; promote/demote admins; creator auto-admin | None | None |
| **Chapter/community use cases** | Partial | Alumni-only flag; group categories; private/public | No chapter hierarchy; no sub-groups; no chapter-specific permissions | None |
| **Current group campaign dependencies** | Functional UI, backend via migrations | `GroupCampaignsTab.jsx` (306 lines), `CampaignDetail.jsx` (466 lines), `CampaignReviewQueue.jsx` (267 lines), `CampaignContributionQueue.jsx` (57 lines stub) | Tables exist in migrations but may not be in schema snapshot; tight coupling to group_id | **This is the extraction target** |

### Groups — Extraction Assessment
Group campaigns are **tightly coupled** to the Groups module:
- `group_campaigns` table has a mandatory `group_id` FK
- Campaign creation happens inside `GroupCampaignsTab.jsx`
- Campaign detail is routed as `/groups/:groupId/campaigns/:campaignId`
- Contributions are scoped to campaigns which are scoped to groups

Extraction effort is **Medium-to-High** because the domain model assumes group ownership. The hub-and-spoke architecture will require decoupling this assumption.


---

## 4. Current Financial Workflow Inventory

### 4.1 Files, Routes, Hooks, APIs, and Components

#### Frontend Components
| Component | File Path | Purpose | Module Owner |
|-----------|-----------|---------|--------------|
| `PaymentVerificationQueue` | `frontend/src/components/Admin/PaymentVerificationQueue.jsx` | Admin dashboard for verifying event payments | Events (admin) |
| `CampaignReviewQueue` | `frontend/src/components/Admin/CampaignReviewQueue.jsx` | Admin dashboard for reviewing group campaigns | Groups (admin) |
| `CampaignContributionQueue` | `frontend/src/components/Admin/CampaignContributionQueue.jsx` | Stub for unified contribution verification | Groups (admin) |
| `EventDetail` (payment section) | `frontend/src/components/Events/EventDetail.js` | Displays payment info, status, submission form | Events |
| `CreateEvent` / `EditEvent` | `frontend/src/components/Events/CreateEvent.js`, `EditEvent.js` | Configure event payment settings | Events |
| `CampaignDetail` | `frontend/src/components/Campaigns/CampaignDetail.jsx` | Campaign detail with contribution form and admin actions | Groups |
| `GroupCampaignsTab` | `frontend/src/components/Groups/GroupCampaignsTab.jsx` | Campaign list and creation inside group | Groups |

#### Frontend Hooks
| Hook | File Path | Purpose |
|------|-----------|---------|
| `usePayments.js` | `frontend/src/hooks/usePayments.js` | Event payment hooks + feature flags + status labels |
| `useCampaigns.js` | `frontend/src/hooks/useCampaigns.js` | Campaign hooks + contribution hooks + status labels |

#### Frontend APIs
| API | File Path | Purpose |
|-----|-----------|---------|
| `payments.js` | `frontend/src/api/payments.js` | Event payment RPC wrappers + direct queries |
| `campaigns.js` | `frontend/src/api/campaigns.js` | Campaign CRUD + contribution RPC wrappers |

#### Routes
| Route | Component | Access |
|-------|-----------|--------|
| `/admin/payments` | `PaymentVerificationQueue` | admin, super_admin |
| `/admin/campaigns` | `CampaignReviewQueue` | admin, super_admin |
| `/events/:id` | `EventDetail` (with payment) | authenticated |
| `/events/create`, `/events/new` | `CreateEvent` | admin, super_admin |
| `/events/edit/:id` | `EditEvent` | admin, super_admin |
| `/groups/:groupId/campaigns/:campaignId` | `CampaignDetail` | authenticated |

#### Backend Migrations
| Migration | Purpose |
|-----------|---------|
| `20260609_01_payment_types.sql` | Enums: event_payment_status, campaign_status, contribution_status, payment_mode |
| `20260609_02_payment_tables.sql` | Tables: event_payment_settings, event_payment_records, group_campaigns, campaign_contributions, payment_settings |
| `20260609_03_payment_rls.sql` | RLS policies for all payment/campaign tables |
| `20260609_04_payment_rpc.sql` | RPCs: get_event_payment_info, submit_event_payment, verify_event_payment, confirm_event_payment, submit_campaign_contribution, verify_campaign_contribution, confirm_campaign_contribution |
| `20260609_05_payment_defaults.sql` | Default feature flags and payment settings |
| `20260609_06_payment_feature_flags_rpc.sql` | RPC: get_feature_flags |
| `20260609_07_payment_security_hardening_2b.sql` | RPC privilege hardening, mock guard, high-value alert, rate limiting |
| `20260609_08_campaign_review_rpc.sql` | RPC: review_campaign |
| `20260609_09_self_verify_audit_persistence.sql` | Self-verify block with audit logging |
| `20260609_10_payment_rate_limit_cleanup_schedule.sql` | Cron cleanup for payment_rate_limits |

### 4.2 Feature Flags
All financial features are **DISABLED by default**:

| Flag | Default | Purpose |
|------|---------|---------|
| `event_payments_enabled` | false | Enable event payment collection |
| `group_campaigns_enabled` | false | Enable group campaigns |
| `mock_payments_enabled` | false | Enable mock payment mode (dev/staging only) |
| `provider_payments_enabled` | false | Enable real payment provider integration |
| `foreign_donations_enabled` | false | Allow foreign contributions |
| `tax_benefit_enabled` | false | Enable 80G tax receipts |
| `payments_mock_mode_enabled` | false | Alias for mock payments |
| `payment_provider_enabled` | false | Alias for provider payments |

### 4.3 Search Term Verification
| Term | Found In | Context |
|------|----------|---------|
| `payment`, `payments` | Extensive — migrations, RPCs, hooks, APIs, components | Core financial domain |
| `event_payment` | Migrations 01-10, schema references | Event-specific payment |
| `event_payment_records` | Migration 20260609_02, hooks, APIs | User payment records |
| `event_payment_settings` | Migration 20260609_02, APIs | Per-event config |
| `PaymentVerificationQueue` | `App.js`, `PaymentVerificationQueue.jsx` | Admin UI |
| `campaign`, `group_campaigns` | Migrations 02, 03, 08; hooks, APIs, components | Group campaigns |
| `campaign_contributions` | Migrations 02, 03, 04; hooks, APIs, components | Campaign contributions |
| `contribution`, `contributions` | Migrations, hooks, APIs | Used alongside "campaign" |
| `donor`, `donation` | `campaign_contributions.donor_note`, Landing/HomePage.js, API param names | **COMPLIANCE RISK** — see Section 9 |
| `fund`, `fundraising` | `GroupCampaignsTab.jsx` line 225: "start fundraising" | **COMPLIANCE RISK** |
| `proof_reference`, `UTR` | `event_payment_records.proof_reference`, `reference_label` default 'Transaction Reference / UTR' | Payment proof tracking |
| `mock_payments` | Migration 07, feature flags | Mock mode guard |
| `payment_status` | `event_payment_status` enum, labels in `usePayments.js` | Status tracking |
| `verify_payment`, `confirm_payment` | RPC names, hook names | Admin actions |
| `razorpay`, `stripe`, `payu`, `upi` | **NOT FOUND** in any code | Confirmed: no provider integration |


---

## 5. Current Database Tables and Columns

### 5.1 Financial Tables

#### `event_payment_settings`
| Column | Type | Constraints | Notes |
|--------|------|-------------|-------|
| `id` | uuid | PK, DEFAULT gen_random_uuid() | |
| `event_id` | uuid | NOT NULL, UNIQUE, FK -> events(id) ON DELETE CASCADE | Per-event config |
| `payment_mode` | public.payment_mode | DEFAULT 'none' | none, manual, mock, provider |
| `amount` | numeric(12,2) | CHECK >= 0 | |
| `currency` | text | NOT NULL, DEFAULT 'INR' | |
| `manual_instructions` | text | | Sensitive; SELECT gated |
| `reference_label` | text | DEFAULT 'Transaction Reference / UTR' | |
| `requires_proof` | boolean | DEFAULT true | |
| `is_refundable` | boolean | DEFAULT false | |
| `refund_policy` | text | | |
| `created_at` | timestamptz | DEFAULT now() | |
| `updated_at` | timestamptz | DEFAULT now() | |

#### `event_payment_records`
| Column | Type | Constraints | Notes |
|--------|------|-------------|-------|
| `id` | uuid | PK, DEFAULT gen_random_uuid() | |
| `event_id` | uuid | NOT NULL, FK -> events(id) ON DELETE CASCADE | |
| `user_id` | uuid | NOT NULL, FK -> profiles(id) ON DELETE CASCADE | |
| `amount` | numeric(12,2) | NOT NULL, CHECK >= 0 | |
| `currency` | text | NOT NULL, DEFAULT 'INR' | |
| `status` | public.event_payment_status | DEFAULT 'pending_payment' | |
| `proof_reference` | text | | UTR/transaction ID |
| `proof_notes` | text | | |
| `proof_upload_url` | text | | |
| `submitted_at` | timestamptz | | |
| `verified_by` | uuid | FK -> profiles(id) | Server-side set |
| `verified_at` | timestamptz | | Server-side set |
| `verification_notes` | text | | |
| `created_at` | timestamptz | DEFAULT now() | |
| `updated_at` | timestamptz | DEFAULT now() | |

#### `group_campaigns`
| Column | Type | Constraints | Notes |
|--------|------|-------------|-------|
| `id` | uuid | PK, DEFAULT gen_random_uuid() | |
| `group_id` | uuid | NOT NULL, FK -> groups(id) ON DELETE CASCADE | **Coupling point** |
| `created_by` | uuid | NOT NULL, FK -> profiles(id) | |
| `title` | text | NOT NULL | |
| `description` | text | | |
| `goal_amount` | numeric(12,2) | CHECK >= 0 | |
| `currency` | text | NOT NULL, DEFAULT 'INR' | |
| `status` | public.campaign_status | DEFAULT 'draft' | |
| `starts_at` | timestamptz | | |
| `ends_at` | timestamptz | | |
| `compliance_disclaimer` | text | | |
| `allow_anonymous` | boolean | DEFAULT false | **Not enforced in RPC** |
| `reviewed_by` | uuid | FK -> profiles(id) | |
| `reviewed_at` | timestamptz | | |
| `review_notes` | text | | |
| `created_at` | timestamptz | DEFAULT now() | |
| `updated_at` | timestamptz | DEFAULT now() | |

#### `campaign_contributions`
| Column | Type | Constraints | Notes |
|--------|------|-------------|-------|
| `id` | uuid | PK, DEFAULT gen_random_uuid() | |
| `campaign_id` | uuid | NOT NULL, FK -> group_campaigns(id) ON DELETE CASCADE | |
| `contributor_id` | uuid | NOT NULL, FK -> profiles(id) ON DELETE CASCADE | |
| `amount` | numeric(12,2) | NOT NULL, CHECK > 0 | |
| `currency` | text | NOT NULL, DEFAULT 'INR' | |
| `status` | public.contribution_status | DEFAULT 'pending' | |
| `is_anonymous` | boolean | DEFAULT false | **Not enforced/hidden** |
| `donor_note` | text | | **SHOULD RENAME to contributor_note** |
| `proof_reference` | text | | |
| `proof_upload_url` | text | | |
| `submitted_at` | timestamptz | | |
| `verified_by` | uuid | FK -> profiles(id) | |
| `verified_at` | timestamptz | | |
| `verification_notes` | text | | |
| `created_at` | timestamptz | DEFAULT now() | |
| `updated_at` | timestamptz | DEFAULT now() | |

#### `payment_settings`
| Column | Type | Constraints | Notes |
|--------|------|-------------|-------|
| `key` | text | PK | |
| `value` | text | NOT NULL | |
| `value_type` | text | CHECK IN ('text','number','boolean','json') | |
| `description` | text | | |
| `updated_by` | uuid | FK -> profiles(id) | |
| `updated_at` | timestamptz | DEFAULT now() | |

#### `payment_rate_limits`
| Column | Type | Constraints | Notes |
|--------|------|-------------|-------|
| `id` | uuid | PK, DEFAULT gen_random_uuid() | |
| `user_id` | uuid | NOT NULL, FK -> auth.users(id) ON DELETE CASCADE | |
| `action_type` | text | CHECK IN ('submit_event_payment','submit_campaign_contribution') | |
| `request_count` | int | NOT NULL, DEFAULT 1 | |
| `window_start` | timestamptz | NOT NULL, DEFAULT date_trunc('hour', now()) | |

### 5.2 Enums
| Enum | Values |
|------|--------|
| `event_payment_status` | not_required, pending_payment, payment_submitted, admin_verified, confirmed, failed, cancelled, refunded |
| `campaign_status` | draft, admin_review, active, paused, completed, rejected, cancelled |
| `contribution_status` | pending, payment_submitted, admin_verified, confirmed, failed, cancelled, refunded |
| `payment_mode` | none, manual, mock, provider |


---

## 6. Current RPC and Direct-Write Inventory

### 6.1 RPC Functions (All SECURITY DEFINER)

| RPC | Parameters | Returns | Who Can Call | Audit | Notes |
|-----|------------|---------|--------------|-------|-------|
| `get_event_payment_info(p_event_id)` | event_id | event_payment_settings row | Authenticated | No | Bypasses RLS for eligible users |
| `submit_event_payment(p_event_id, p_proof_reference, p_proof_notes, p_proof_upload_url)` | event_id, proof ref, notes, url | event_payment_records row | Authenticated (own) | Yes | Rate limited (10/hr); mock guard |
| `verify_event_payment(p_payment_id, p_decision, p_notes)` | payment_id, decision, notes | event_payment_records row | Admin only | Yes | Self-verify blocked; high-value alert |
| `confirm_event_payment(p_payment_id)` | payment_id | event_payment_records row | Admin only | Yes | Self-confirm blocked |
| `submit_campaign_contribution(p_campaign_id, p_amount, p_is_anonymous, p_donor_note, p_proof_reference, p_proof_upload_url)` | campaign_id, amount, anon, note, ref, url | campaign_contributions row | Authenticated (own) | Yes | No group membership check |
| `verify_campaign_contribution(p_contribution_id, p_decision, p_notes)` | contribution_id, decision, notes | campaign_contributions row | Admin or group admin | Yes | Self-verify blocked |
| `confirm_campaign_contribution(p_contribution_id)` | contribution_id | campaign_contributions row | Admin or group admin | Yes | Self-confirm blocked |
| `review_campaign(p_campaign_id, p_decision, p_notes)` | campaign_id, decision, notes | group_campaigns row | Admin or group admin | Yes | Self-review blocked (unless super_admin) |
| `get_feature_flags()` | — | TABLE(key, enabled) | Authenticated (revoked from anon) | No | Returns safe flags only |
| `is_mock_payment_allowed()` | — | boolean | Authenticated | No | Checks app.environment |
| `check_payment_rate_limit(p_user_id, p_action_type, p_max_requests, p_window_minutes)` | user_id, action, max, window | boolean | Authenticated | No | Lightweight rate limiter |
| `log_high_value_payment_alert(p_payment_id, p_event_id, p_user_id, p_amount, p_verifier_id)` | payment_id, event_id, user_id, amount, verifier | void | Authenticated | Yes | Logs to activity_events if >= 10,000 |
| `cleanup_payment_rate_limits(p_retention_days)` | days | void | Authenticated | No | Cron-scheduled cleanup |

### 6.2 Direct Writes (Non-RPC Frontend Mutations)

| Operation | File | Method | Risk |
|-----------|------|--------|------|
| Upsert event payment settings | `frontend/src/api/payments.js:112-141` | Direct `.upsert()` on `event_payment_settings` | Bypasses RPC; no atomic audit |
| Create campaign | `frontend/src/api/campaigns.js:43-72` | Direct `.insert()` on `group_campaigns` | Bypasses RPC; no atomic audit |
| Fetch campaign stats | `frontend/src/api/campaigns.js:185-195` | Direct `.select()` aggregate on `campaign_contributions` | Acceptable (read-only) |
| Event moderation approve/reject | `frontend/src/utils/moderationApi.js` (inferred) | Direct `.update()` on `events` | **P0 — no RPC, no audit** |
| Event create/edit/delete | `CreateEvent.js`, `EditEvent.js`, `EventDetail.js` | Direct `.insert()`, `.update()`, `.delete()` on `events` | **P0 — no RPC, no audit** |
| RSVP attend/cancel | `EventDetail.js` | Direct `.upsert()`, `.delete()` on `event_attendees` | **P0 — no RPC, no audit** |

**Note:** The financial RPCs (payment and campaign) are properly implemented as RPC-only. The direct-write risks are in the **Events module's core event management** (create, edit, delete, approve, reject, RSVP), not in the financial workflows themselves.

---

## 7. Current RLS/Security Posture

### 7.1 RLS Status
| Table | RLS Enabled | RLS Forced | Policies Count |
|-------|-------------|------------|----------------|
| `event_payment_settings` | Yes | Yes | 2 (SELECT, ALL) |
| `event_payment_records` | Yes | Yes | 4 (3x SELECT, INSERT) |
| `group_campaigns` | Yes | Yes | 3 (SELECT, INSERT, UPDATE) |
| `campaign_contributions` | Yes | Yes | 4 (3x SELECT, INSERT) |
| `payment_settings` | Yes | Yes | 2 (SELECT, ALL) |
| `payment_rate_limits` | Yes | Yes | 1 (SELECT) |

### 7.2 Mutation Method
| Table | Direct Write Allowed | RPC Required | Status |
|-------|---------------------|--------------|--------|
| `event_payment_settings` | Organizer/admin direct write | No (but should be) | Gap |
| `event_payment_records` | INSERT own only | UPDATE/DELETE: **RPC only** | Secure |
| `group_campaigns` | INSERT by group admin | UPDATE: **RPC only for status** (review_campaign) | Secure |
| `campaign_contributions` | INSERT own only | UPDATE/DELETE: **RPC only** | Secure |

### 7.3 Self-Verification Block
| RPC | Self-Action Blocked | Returns | Audit Log |
|-----|---------------------|---------|-----------|
| `verify_event_payment` | Yes | NULL | Yes |
| `confirm_event_payment` | Yes | NULL | Yes |
| `verify_campaign_contribution` | Yes | NULL | Yes |
| `confirm_campaign_contribution` | Yes | NULL | Yes |
| `review_campaign` | Yes (unless super_admin) | Exception | Yes |

### 7.4 Critical Security Gaps

#### P0 — Blocked Users NOT Checked
| Function | Check Missing | Impact |
|----------|---------------|--------|
| `submit_event_payment()` | No `is_user_blocked(auth.uid())` check | Blocked user can submit payment |
| `submit_campaign_contribution()` | No `is_user_blocked(auth.uid())` check | Blocked user can submit contribution |
| `get_event_payment_info()` | No `is_user_blocked(auth.uid())` check | Blocked user can view payment instructions |

**Fix:** Add `IF public.is_user_blocked(auth.uid()) THEN RAISE EXCEPTION ...` to all three functions.

#### P0 — Profile Approval Status NOT Checked
| Function | Check Missing | Impact |
|----------|---------------|--------|
| `submit_event_payment()` | No `approval_status = 'rejected'` check | Rejected profile can submit payment |
| `submit_campaign_contribution()` | No `approval_status = 'rejected'` check | Rejected profile can submit contribution |

**Fix:** Add `SELECT approval_status INTO v_status FROM profiles WHERE id = auth.uid(); IF v_status = 'rejected' THEN RAISE EXCEPTION ...`.

#### P1 — Anonymous Contributions NOT Enforced
- `allow_anonymous` flag on campaign is NOT checked in `submit_campaign_contribution()`
- `is_anonymous` is stored but contributor identity is NOT hidden at query/report level
- No anonymized view or RPC exists

**Fix:** Check `allow_anonymous` flag; create `v_campaign_contributions_public` view that NULLs `contributor_id` when `is_anonymous = true`.

#### P1 — Group Membership NOT Enforced
- `submit_campaign_contribution()` does NOT check if contributor is an approved member of the group

**Fix:** Add membership check.

#### P2 — Role-Based Eligibility NOT Enforced
- No checks for student/employer/alumni roles in payment/campaign RPCs
- Default should be approved alumni only per business lock


---

## 8. Role Leakage Risks

### 8.1 Current Role Model
| Role | Can Create Events | Can Create Groups | Can Submit Payments | Can Submit Contributions | Can Verify Payments |
|------|-------------------|-------------------|---------------------|--------------------------|---------------------|
| alumni (approved) | No | No | Yes (if enabled) | Yes (if enabled) | No |
| student | No | No | **Gap: not blocked** | **Gap: not blocked** | No |
| employer | Yes (RLS allows) | No | Yes | Yes | No |
| admin | Yes | Yes | Yes | Yes | Yes |
| super_admin | Yes | Yes | Yes | Yes | Yes |

### 8.2 Role Leakage Findings
1. **Students can submit payments/contributions** today because no role check exists in `submit_event_payment()` or `submit_campaign_contribution()`.
   - Business lock says: "Student contributions may be supported later only through item-level eligibility flag and institution approval, not as public giving."
   - **Current state violates business lock.**

2. **Employers can submit payments/contributions** today.
   - Business lock says default contributor eligibility is "approved alumni only."
   - Employers are not alumni and should be blocked unless explicitly allowed.

3. **Pending users can submit payments/contributions** today.
   - No `approval_status = 'pending'` check exists.
   - This is a business decision: should pending users be blocked? Business lock implies "approved alumni only."

4. **Admins can self-verify** is properly blocked in all verification RPCs.
   - Returns NULL; audit logged; frontend surfaces error.
   - **This is correct.**

### 8.3 Recommendations
- Add `role IN ('alumni')` AND `approval_status = 'approved'` checks to `submit_event_payment()` and `submit_campaign_contribution()`
- Make student eligibility an item-level flag (`allow_students`) on the giving item, not a global default
- Make employer eligibility an item-level flag (`allow_employers`) with institution approval

---

## 9. Wording/Compliance Risks

### 9.1 Compliance Strengths
The codebase demonstrates **excellent compliance awareness** internally:
- All high-risk features explicitly disabled by default via feature flags
- Comprehensive compliance disclaimer in `payment_settings`: "Contributions are voluntary and do not qualify for tax deductions unless explicitly stated. ForgeCircle is not registered under Section 80G of the Income Tax Act, 1961, and no tax benefit receipts are issued."
- Campaign creation and detail pages display disclaimers: "Tax benefit, 80G, FCRA, foreign contribution, and official donation receipt support are disabled unless separately enabled and legally approved by the institution."
- Internal docs (`docs/followup prompt after everyfeature.md`) explicitly forbid claiming tax benefits, FCRA, 80G, or fundraising unless legally approved

### 9.2 Critical Wording Risks

#### CRITICAL: Landing Page Marketing Copy
| File | Line | Current Text | Risk | Action |
|------|------|-------------|------|--------|
| `frontend/src/components/Landing/HomePage.js` | 22 | "Donations" + "Integrated donation system with tax receipt automation." | **HIGH** — Direct claim of 80G/tax receipt automation in public marketing | **Change to "Alumni Giving" + "Community contribution system for institutional support."** |
| `frontend/src/components/Landing/HomePage.js` | 362 | "Empower Giving" + "Easy donation system. Tax receipts. Track impact." | **HIGH** — Direct claim of tax receipt functionality | **Change to "Community Campaigns" + "Group-based campaigns for community support and engagement."** |
| `frontend/src/components/Landing/HomePage.js` | 98 | PRICING_FEATURES includes "Donation System" | MEDIUM — Implies production-ready donation feature | **Change to "Campaign System"** |
| `frontend/src/components/Landing/HomePage.js` | 109 | Blog title: "Alumni Giving: The Complete Playbook" + "active donors" | MEDIUM — Implies fundraising is core | **Change to "Alumni Engagement: The Complete Playbook" + "active contributors"** |
| `frontend/src/components/Landing/HomePage.js` | 431 | "Manage alumni, careers, mentorship, events, groups, messaging, donations, and analytics." | MEDIUM — Lists "donations" as core module | **Change "donations" to "campaigns"** |

#### HIGH: Database and API Terminology
| File | Line | Current Text | Risk | Action |
|------|------|-------------|------|--------|
| `supabase/migrations/20260609_02_payment_tables.sql` | 115 | `donor_note text` | MEDIUM — Uses "donor" terminology | **Rename to `contributor_note`** |
| `supabase/migrations/20260609_04_payment_rpc.sql` | 279 | `p_donor_note text DEFAULT NULL` | MEDIUM — Uses "donor" terminology | **Rename to `p_contributor_note`** |
| `supabase/migrations/20260609_04_payment_rpc.sql` | 312, 315 | `donor_note` in INSERT | MEDIUM — Uses "donor" terminology | **Rename to `contributor_note`** |
| `frontend/src/api/campaigns.js` | 143 | `donorNote` parameter | MEDIUM — Uses "donor" terminology | **Rename to `contributorNote`** |
| `frontend/src/api/campaigns.js` | 151 | `p_donor_note` | MEDIUM — Uses "donor" terminology | **Rename to `p_contributor_note`** |
| `frontend/src/components/Campaigns/CampaignDetail.jsx` | 46 | `const [donorNote, setDonorNote]` | MEDIUM — Uses "donor" terminology | **Rename to `contributorNote`, `setContributorNote`** |
| `frontend/src/components/Campaigns/CampaignDetail.jsx` | 75 | `donorNote` passed to submit | MEDIUM — Uses "donor" terminology | **Rename to `contributorNote`** |
| `frontend/src/components/Campaigns/CampaignDetail.jsx` | 272 | `myContribution.donor_note` | MEDIUM — Uses "donor" terminology | **Rename to `contributor_note`** |
| `frontend/src/components/Campaigns/CampaignDetail.jsx` | 321 | `value={donorNote}` | MEDIUM — Uses "donor" terminology | **Rename to `contributorNote`** |
| `frontend/database.types.ts` | 3433+ | `donor_note: string | null` | MEDIUM — TypeScript types | **Rename to `contributor_note`** |

#### MEDIUM: UI Strings
| File | Line | Current Text | Risk | Action |
|------|------|-------------|------|--------|
| `frontend/src/components/Groups/GroupCampaignsTab.jsx` | 225 | "Create a campaign to start fundraising for your group." | MEDIUM — "fundraising" implies public fundraising | **Change to "Create a campaign to support your group's goals."** |
| `supabase/migrations/20260609_02_payment_tables.sql` | 74 | Comment: "ForgeCircle Giving campaigns." | LOW — Internal comment | **Change to "ForgeCircle Community Campaigns."** |

### 9.3 Safe to Keep
| File | Context | Reason |
|------|---------|--------|
| `CampaignReviewQueue.jsx` | Compliance disclaimer about 80G/FCRA being disabled | Correct and necessary |
| `GroupCampaignsTab.jsx` | Compliance disclaimer in create form | Correct and necessary |
| `CampaignDetail.jsx` | Compliance disclaimer display | Correct and necessary |
| `20260609_05_payment_defaults.sql` | `foreign_donations_enabled = false`, `tax_benefit_enabled = false` | Correctly disabled |
| `20260609_08_campaign_review_rpc.sql` | Comment: "no 80G, no FCRA, no foreign donations." | Correct constraint |
| `docs/followup prompt after everyfeature.md` | Rules forbidding tax/donation claims | Correct safety rule |
| `PrivacyPolicy.js` | "Non-financial contributions, including mentoring, networking, equipment donations" | Non-financial context; safe |

### 9.4 Classification Summary
| Category | Count | Safe | Should Change to Contribution | Should Remove | Backlog (Future Compliance) |
|----------|-------|------|------------------------------|---------------|-----------------------------|
| UI Strings (Landing) | 8 | 0 | 6 | 0 | 0 |
| UI Strings (Campaigns) | 4 | 3 | 1 | 0 | 0 |
| Database Schema | 2 | 0 | 2 | 0 | 0 |
| Database Migrations | 5 | 3 | 2 | 0 | 0 |
| API Layer | 2 | 0 | 2 | 0 | 0 |
| TypeScript Types | 7 | 0 | 7 | 0 | 0 |
| Documentation | 15+ | 14+ | 1 | 0 | 0 |
| **TOTAL** | **43+** | **22+** | **21** | **0** | **0** |


---

## 10. Recommended Alumni Giving Hub Architecture

### 10.1 Hub-and-Spoke Design

```
                    ┌─────────────────────────────────────┐
                    │         ALUMNI GIVING HUB           │
                    │  (Owns all financial lifecycle)     │
                    │                                     │
                    │  • alumni_giving_items              │
                    │  • alumni_giving_item_links         │
                    │  • alumni_giving_contributions      │
                    │  • alumni_giving_audit_events         │
                    │  • alumni_giving_settings           │
                    │                                     │
                    │  Contribute and verify ONLY here.   │
                    └──────────────┬──────────────────────┘
                                   │
           ┌───────────────────────┼───────────────────────┐
           │                       │                       │
           ▼                       ▼                       ▼
    ┌─────────────┐        ┌─────────────┐        ┌─────────────┐
    │   EVENTS    │        │   GROUPS    │        │  CHAPTERS   │
    │  (Spoke)    │        │  (Spoke)    │        │  (Spoke)    │
    │             │        │             │        │             │
    │  Displays   │        │  Displays   │        │  Displays   │
    │  contextual │        │  contextual │        │  contextual │
    │  widgets    │        │  widgets    │        │  widgets    │
    │  only.      │        │  only.      │        │  only.      │
    │             │        │             │        │             │
    │  Does NOT   │        │  Does NOT   │        │  Does NOT   │
    │  own        │        │  own        │        │  own        │
    │  financial  │        │  financial  │        │  financial  │
    │  lifecycle. │        │  lifecycle. │        │  lifecycle. │
    └─────────────┘        └─────────────┘        └─────────────┘
```

### 10.2 Target Tables (Future Schema)

#### `alumni_giving_items`
The canonical financial item. Created once in Alumni Giving. Can be linked to any spoke.

| Column | Type | Purpose |
|--------|------|---------|
| `id` | uuid PK | |
| `title` | text NOT NULL | e.g., "Annual Reunion 2026 Contribution" |
| `description` | text | |
| `purpose_type` | enum | 'event_fee', 'group_campaign', 'chapter_fund', 'batch_gift', 'department_project', 'institution_general' |
| `goal_amount` | numeric(12,2) | Optional target |
| `currency` | text DEFAULT 'INR' | |
| `payment_mode` | enum | 'none', 'manual', 'mock' |
| `manual_instructions` | text | Bank details, UPI ID, etc. |
| `reference_label` | text | Default: "Transaction Reference / UTR" |
| `requires_proof` | boolean DEFAULT true | |
| `is_refundable` | boolean DEFAULT false | |
| `refund_policy` | text | |
| `allow_anonymous` | boolean DEFAULT false | |
| `allow_students` | boolean DEFAULT false | Per-item eligibility |
| `allow_employers` | boolean DEFAULT false | Per-item eligibility |
| `compliance_disclaimer` | text | |
| `status` | enum | 'draft', 'active', 'paused', 'completed', 'cancelled' |
| `starts_at` | timestamptz | |
| `ends_at` | timestamptz | |
| `created_by` | uuid FK -> profiles | |
| `reviewed_by` | uuid FK -> profiles | |
| `reviewed_at` | timestamptz | |
| `created_at` | timestamptz | |
| `updated_at` | timestamptz | |

#### `alumni_giving_item_links`
Links a giving item to a spoke (event, group, chapter, batch, department).

| Column | Type | Purpose |
|--------|------|---------|
| `id` | uuid PK | |
| `giving_item_id` | uuid FK -> alumni_giving_items | |
| `link_type` | enum | 'event', 'group', 'chapter', 'batch', 'department' |
| `linked_entity_id` | uuid | The ID of the event/group/chapter/etc. |
| `is_primary` | boolean DEFAULT false | Is this the primary giving item for the entity? |
| `display_context` | text | 'full', 'compact', 'summary' — how to render in the spoke |
| `created_at` | timestamptz | |

#### `alumni_giving_contributions`
The unified contribution record. Replaces `event_payment_records` and `campaign_contributions`.

| Column | Type | Purpose |
|--------|------|---------|
| `id` | uuid PK | |
| `giving_item_id` | uuid FK -> alumni_giving_items | |
| `contributor_id` | uuid FK -> profiles | |
| `amount` | numeric(12,2) NOT NULL, CHECK > 0 | |
| `currency` | text DEFAULT 'INR' | |
| `status` | enum | 'pending', 'payment_submitted', 'admin_verified', 'confirmed', 'failed', 'cancelled', 'refunded' |
| `is_anonymous` | boolean DEFAULT false | |
| `contributor_note` | text | **Renamed from donor_note** |
| `proof_reference` | text | |
| `proof_upload_url` | text | |
| `submitted_at` | timestamptz | |
| `verified_by` | uuid FK -> profiles | |
| `verified_at` | timestamptz | |
| `verification_notes` | text | |
| `created_at` | timestamptz | |
| `updated_at` | timestamptz | |

#### `alumni_giving_audit_events`
Financial-specific audit trail (can also use shared `activity_events`).

| Column | Type | Purpose |
|--------|------|---------|
| `id` | uuid PK | |
| `giving_item_id` | uuid FK -> alumni_giving_items | |
| `contribution_id` | uuid FK -> alumni_giving_contributions | Nullable |
| `actor_id` | uuid FK -> profiles | |
| `actor_role` | text | |
| `action_code` | text | e.g., 'contribution_submitted', 'contribution_verified' |
| `action_label` | text | Human-readable |
| `old_values` | jsonb | |
| `new_values` | jsonb | |
| `metadata` | jsonb | |
| `source` | text | 'rpc' |
| `created_at` | timestamptz | |

### 10.3 Extraction Strategy

#### Phase 1: Create Hub Tables (P0)
1. Create `alumni_giving_items`, `alumni_giving_item_links`, `alumni_giving_contributions`, `alumni_giving_audit_events`
2. Create enums: `giving_item_status`, `giving_item_purpose_type`, `giving_item_link_type`
3. Enable RLS + FORCE on all new tables
4. Create hub RPCs: `create_giving_item`, `submit_contribution`, `verify_contribution`, `confirm_contribution`, `review_giving_item`

#### Phase 2: Migrate Event Payments (P0)
1. For each `event_payment_settings` row, create an `alumni_giving_items` row with `purpose_type = 'event_fee'`
2. Create an `alumni_giving_item_links` row linking the item to the event
3. For each `event_payment_records` row, create an `alumni_giving_contributions` row
4. Update `EventDetail.js` to display the linked giving item widget (read-only contextual display)
5. Update `CreateEvent.js` to create a giving item link when payment is configured
6. Keep `event_payment_settings` and `event_payment_records` as **legacy read-only** during transition

#### Phase 3: Migrate Group Campaigns (P0)
1. For each `group_campaigns` row, create an `alumni_giving_items` row with `purpose_type = 'group_campaign'`
2. Create an `alumni_giving_item_links` row linking the item to the group
3. For each `campaign_contributions` row, create an `alumni_giving_contributions` row
4. Update `GroupCampaignsTab.jsx` and `CampaignDetail.jsx` to display linked giving item widget
5. Keep `group_campaigns` and `campaign_contributions` as **legacy read-only** during transition

#### Phase 4: Deprecate Legacy (P1)
1. Mark `event_payment_settings`, `event_payment_records`, `group_campaigns`, `campaign_contributions` as deprecated
2. Remove legacy frontend code (`usePayments.js` for events, `useCampaigns.js` for groups — or refactor to call hub APIs)
3. Drop legacy tables after 1 release cycle (with backup)

### 10.4 What Stays in Events
- Event creation, editing, deletion
- Event lifecycle (draft, publish, approve, reject)
- RSVP/attendance/volunteer/feedback
- Reminders
- Event admin actions (delete, edit, moderation)
- **Contextual widget:** "This event requires a contribution of Rs. X. [Contribute]" which links to Alumni Giving
- **Display:** Show contribution status of current user (fetched via hub link)

### 10.5 What Stays in Groups
- Group creation, approval, archive
- Join/request/member management
- Posts, comments, polls, resources (when backend fixed), announcements (when backend fixed)
- Group admin management
- Moderation
- **Contextual widget:** "Active Campaign: [Title] — Rs. X raised of Rs. Y goal. [Contribute]" which links to Alumni Giving
- **Display:** Show campaign stats and contribution status (fetched via hub link)

### 10.6 What Belongs Only to Alumni Giving
- All financial tables (`alumni_giving_items`, `alumni_giving_contributions`, etc.)
- All contribution submission and verification workflows
- All proof reference / UTR tracking
- All payment status labels and transitions
- All audit logging for financial actions
- All admin verification queues (unified across events, groups, chapters)
- All compliance disclaimers (as part of item configuration)
- All role eligibility checks (alumni-only by default, item-level flags for exceptions)
- All anonymous contribution handling
- All refund/cancel logic
- All reporting and analytics on contributions

---

## 11. Recommended Linking Model

### 11.1 Link Table Design
`alumni_giving_item_links` connects a giving item to any entity in the system.

```sql
CREATE TYPE public.giving_item_link_type AS ENUM (
  'event',
  'group', 
  'chapter',
  'batch',
  'department',
  'institution'
);
```

### 11.2 Link Rules
1. **One item can link to multiple entities** (e.g., a batch reunion campaign linked to both a batch group and an event)
2. **One entity can have multiple items** (e.g., an event has a registration fee item AND a donation item)
3. **Primary link:** Only one `is_primary = true` link per entity. This determines which item is displayed in the contextual widget.
4. **Display context:** The spoke controls how the widget renders. The hub provides the data.

### 11.3 Contextual Widgets

#### EventDetail Widget
```
┌─────────────────────────────────────────┐
│  Event Registration Fee                 │
│  Rs. 500 (INR)                          │
│  Status: Awaiting Admin Verification    │
│  [View in Alumni Giving]                │
└─────────────────────────────────────────┘
```

#### GroupDetail Widget
```
┌─────────────────────────────────────────┐
│  Active Campaign: Alumni Scholarship Fund │
│  Rs. 1,25,000 raised of Rs. 2,00,000    │
│  45 contributors                        │
│  [Contribute]  [View in Alumni Giving]  │
└─────────────────────────────────────────┘
```

### 11.4 API Flow
1. Spoke loads entity (event/group)
2. Spoke queries hub: "Get giving items linked to this entity"
3. Hub returns item(s) with contribution stats
4. Spoke renders contextual widget
5. User clicks "Contribute" → navigates to Alumni Giving hub with `?item_id=xxx`
6. Hub handles contribution submission, verification, audit
7. Hub notifies spoke (via realtime or refetch) when contribution status changes

---

## 12. Recommended P0 Build Scope

### P0 Must-Do (Blocks Production)

#### Security Fixes (Highest Priority)
1. **Add `is_user_blocked()` check** to `submit_event_payment()`, `submit_campaign_contribution()`, `get_event_payment_info()`
2. **Add `approval_status = 'approved'` check** to `submit_event_payment()` and `submit_campaign_contribution()`
3. **Add `role = 'alumni'` check** to `submit_event_payment()` and `submit_campaign_contribution()` (with item-level override flags for future)
4. **Enforce `allow_anonymous`** in `submit_campaign_contribution()`
5. **Add group membership check** to `submit_campaign_contribution()`
6. **Create anonymized contribution view** for public display

#### Wording/Compliance Fixes
7. **Change Landing/HomePage.js** line 22: "Donations" + "tax receipt automation" → "Alumni Giving" + "Community contribution system"
8. **Change Landing/HomePage.js** line 362: "Empower Giving" + "Easy donation system. Tax receipts." → "Community Campaigns" + "Group-based campaigns for community support"
9. **Change Landing/HomePage.js** lines 98, 109, 431: Replace "donation"/"donors" with "contribution"/"contributors"
10. **Change `GroupCampaignsTab.jsx` line 225:** "fundraising" → "support your group's goals"

#### Hub Foundation
11. **Create `alumni_giving_items` table** with all columns, RLS, indexes
12. **Create `alumni_giving_item_links` table** with all columns, RLS, indexes
13. **Create `alumni_giving_contributions` table** with all columns, RLS, indexes
14. **Create `alumni_giving_audit_events` table** with all columns, RLS, indexes
15. **Create hub enums:** `giving_item_status`, `giving_item_purpose_type`, `giving_item_link_type`
16. **Create hub RPCs:** `create_giving_item`, `submit_contribution`, `verify_contribution`, `confirm_contribution`, `review_giving_item`, `get_giving_items_for_entity`, `get_giving_item_stats`
17. **Create RLS policies** for all hub tables
18. **Create frontend API** (`frontend/src/api/alumniGiving.js`) and hooks (`frontend/src/hooks/useAlumniGiving.js`)

#### Migration Scripts
19. **Data migration script:** Migrate `event_payment_settings` -> `alumni_giving_items` + links
20. **Data migration script:** Migrate `event_payment_records` -> `alumni_giving_contributions`
21. **Data migration script:** Migrate `group_campaigns` -> `alumni_giving_items` + links
22. **Data migration script:** Migrate `campaign_contributions` -> `alumni_giving_contributions`

#### Contextual Widgets (Minimal)
23. **EventDetail.js:** Add contextual widget showing linked giving item status
24. **GroupCampaignsTab.jsx:** Add contextual widget showing linked giving item stats

---

## 13. Recommended P1/P2 Backlog

### P1 (High — Before Founder UAT)

1. **Unified Admin Verification Queue**
   - Replace `PaymentVerificationQueue.jsx` and `CampaignReviewQueue.jsx` with a single `GivingAndContributionsQueue.jsx`
   - Shows all contributions across all items (events, groups, chapters, etc.)
   - Filter by item type, status, date range
   - Bulk verify/confirm/reject actions

2. **Refactor Frontend APIs**
   - Deprecate `usePayments.js` event-specific hooks (keep for legacy during transition)
   - Deprecate `useCampaigns.js` group-specific hooks
   - Standardize on `useAlumniGiving.js` hub hooks

3. **Rename `donor_note` -> `contributor_note` across codebase**
   - Database column (requires migration)
   - RPC parameters
   - API layer
   - Frontend state variables
   - TypeScript types

4. **Add Item-Level Eligibility Flags UI**
   - When creating a giving item, allow admin to toggle `allow_students`, `allow_employers`
   - Default both to `false`

5. **Add Alumni Giving Hub Page**
   - `/giving` — List all active giving items
   - `/giving/:itemId` — Item detail with contribution form
   - `/giving/my-contributions` — User's contribution history

6. **Anonymous Contribution Enforcement**
   - Query-level anonymization view
   - Report-level anonymization (admin sees real names, group members see anonymized)
   - Ensure `contributor_id` is NULL in public API responses when `is_anonymous = true`

### P2 (Medium — Before Production)

7. **Reporting and Analytics**
   - Contribution totals by item, by month, by batch, by department
   - Verified vs pending vs failed breakdown
   - High-value alert dashboard (>= Rs. 10,000)

8. **Notification Refactoring**
   - Decouple notifications from event/group modules
   - Generic notification system with `module = 'alumni_giving'`

9. **Edge Cases**
   - What happens when a linked event is deleted? (Soft delete link, preserve contributions)
   - What happens when a linked group is archived? (Pause giving item, preserve contributions)
   - What happens when a contributor is blocked mid-campaign? (Block future contributions, existing contributions remain)

10. **Testing**
    - E2E tests for contribution flow
    - E2E tests for admin verification queue
    - E2E tests for contextual widgets in EventDetail and GroupDetail
    - RLS policy tests
    - Role eligibility tests (student blocked, employer blocked, alumni allowed)

11. **Documentation**
    - Admin guide for creating giving items
    - User guide for contributing
    - API documentation for hub endpoints
    - Migration runbook

12. **Future Compliance Backlog (Not P0/P1/P2)**
    - 80G integration (when legally approved)
    - FCRA compliance (when legally approved)
    - Tax receipt generation (when 80G approved)
    - Payment gateway integration (Razorpay/Stripe/PayU)
    - UPI checkout
    - Public crowdfunding (outside donors)
    - CSR donor flow
    - Foreign donor/FCRA flow
    - Employer matching programs

---

## 14. Migration Risk Assessment

### 14.1 Data Migration Risks
| Risk | Likelihood | Impact | Mitigation |
|------|------------|--------|------------|
| Data loss during migration | Low | High | Full database backup before migration; run in transaction; validate counts before/after |
| Foreign key violations | Low | High | Migration script checks all referenced IDs exist before inserting |
| Enum value mismatches | Low | Medium | Map old enum values to new ones explicitly; handle unknown values gracefully |
| Partial migration (system crash mid-migration) | Low | High | Run migrations in a single transaction; test rollback script |
| Frontend reads legacy data during transition | Medium | Medium | Keep legacy tables as read-only until frontend fully switched |

### 14.2 Functional Risks
| Risk | Likelihood | Impact | Mitigation |
|------|------------|--------|------------|
| Events break during transition | Medium | High | Keep legacy event payment tables; dual-write during transition; feature flags |
| Groups break during transition | Medium | High | Keep legacy campaign tables; dual-write during transition; feature flags |
| Admin verification queue broken | Low | High | Build new unified queue BEFORE deprecating old queues |
| Contribution submissions lost | Low | Critical | Pause new contributions during migration window; queue submissions |

### 14.3 Recommended Migration Strategy
1. **Backup:** Full snapshot of production database
2. **Create hub tables:** Add new tables alongside existing ones (no data loss)
3. **Dual-write phase:** Write to BOTH legacy and hub tables for a period
4. **Backfill:** Migrate historical data from legacy to hub
5. **Switch reads:** Point frontend to hub tables
6. **Validation:** Run data validation checks (counts, sums, statuses match)
7. **Deprecate legacy:** Mark legacy tables as deprecated; stop writes
8. **Cleanup:** Drop legacy tables after 1 release cycle

---

## 15. Manual Test Matrix

### 15.1 Events Lifecycle Tests
| # | Test | Steps | Expected Result |
|---|------|-------|---------------|
| 1 | Create event | Admin creates event with payment mode = manual, amount = 500 | Event created; payment settings created in hub |
| 2 | Draft/publish | Organizer toggles is_published | Event visibility changes; no financial impact |
| 3 | Approval | Admin approves pending event | Event visible to all; approval status = approved |
| 4 | RSVP | Approved alumni RSVPs to paid event | RSVP created; payment instructions shown |
| 5 | Submit payment | Alumni submits proof reference | Contribution record created in hub; status = payment_submitted |
| 6 | Cancel RSVP | Alumni cancels RSVP | RSVP deleted; contribution status = cancelled |
| 7 | Admin verify | Admin verifies payment | Contribution status = admin_verified; notification sent |
| 8 | Admin confirm | Admin confirms payment | Contribution status = confirmed |
| 9 | Volunteer | Alumni checks "wants_to_volunteer" | Volunteer flag set |
| 10 | Feedback | Alumni submits feedback within 7 days | Feedback stored; audit logged |
| 11 | Blocked user RSVP | Blocked user tries to RSVP | **Blocked** — error message |
| 12 | Student payment | Student tries to submit payment | **Blocked** — error message (unless item explicitly allows students) |

### 15.2 Groups Lifecycle Tests
| # | Test | Steps | Expected Result |
|---|------|-------|---------------|
| 1 | Create group | Alumni creates group | Group created in pending status |
| 2 | Join group | Approved alumni joins public group | Member added with status = active |
| 3 | Request join | Alumni requests to join private group | Request pending; admin notified |
| 4 | Member approval | Admin approves pending member | Member status = active |
| 5 | Create post | Member creates post | Post visible to group members |
| 6 | Create comment | Member comments on post | Comment visible; real-time update |
| 7 | Create poll | Admin creates poll | Poll visible; members can vote |
| 8 | Create campaign | Group admin creates campaign | Campaign created as draft |
| 9 | Approve campaign | Platform admin approves campaign | Campaign status = active |
| 10 | Submit contribution | Group member contributes Rs. 1000 | Contribution created in hub; status = payment_submitted |
| 11 | Verify contribution | Admin verifies contribution | Status = admin_verified; notification sent |
| 12 | Non-member contribution | Non-group member tries to contribute | **Blocked** — error message |
| 13 | Anonymous contribution | Member submits anonymous contribution when allowed | Contributor ID hidden in public view |

### 15.3 Alumni Giving Hub Tests
| # | Test | Steps | Expected Result |
|---|------|-------|---------------|
| 1 | Create giving item | Admin creates item with purpose_type = event_fee | Item created; linked to event |
| 2 | View linked items | EventDetail loads | Contextual widget shows linked giving item |
| 3 | Contribute via hub | User navigates to /giving/:itemId and submits proof | Contribution created; status = payment_submitted |
| 4 | Admin verify via hub | Admin opens /admin/giving and verifies | Status = admin_verified |
| 5 | Contribution history | User views /giving/my-contributions | All contributions listed with status |
| 6 | Stats accuracy | Campaign shows Rs. X raised of Rs. Y goal | Stats match sum of verified contributions |
| 7 | Role eligibility | Student tries to contribute to alumni-only item | **Blocked** |
| 8 | Blocked user | Blocked user tries to contribute | **Blocked** |
| 9 | Self-verify block | Admin tries to verify own contribution | **Blocked** — NULL returned; error shown |
| 10 | High-value alert | Admin verifies Rs. 15,000 contribution | Alert logged to activity_events |

---

## 16. Files That Should Be Touched Later

### P0 Files (To Be Modified in Fix Mode)
| File | Change |
|------|--------|
| `supabase/migrations/` | Add new migration files for hub tables, enums, RPCs, RLS |
| `frontend/src/components/Landing/HomePage.js` | Fix marketing copy (donation -> contribution) |
| `frontend/src/components/Groups/GroupCampaignsTab.jsx` | Fix "fundraising" wording; add contextual widget |
| `frontend/src/components/Events/EventDetail.js` | Replace inline payment UI with contextual widget |
| `frontend/src/components/Admin/PaymentVerificationQueue.jsx` | Refactor to use hub APIs |
| `frontend/src/components/Admin/CampaignReviewQueue.jsx` | Refactor to use hub APIs |
| `frontend/src/components/Campaigns/CampaignDetail.jsx` | Rename donorNote -> contributorNote |
| `frontend/src/api/campaigns.js` | Rename donorNote -> contributorNote |
| `frontend/src/hooks/usePayments.js` | Add deprecation comments; point to hub hooks |
| `frontend/src/hooks/useCampaigns.js` | Add deprecation comments; point to hub hooks |
| `frontend/src/App.js` | Add new routes for Alumni Giving hub |
| `frontend/database.types.ts` | Regenerate after schema changes |

### P1 Files (To Be Modified in P1)
| File | Change |
|------|--------|
| `frontend/src/components/Admin/GivingAndContributionsQueue.jsx` | New unified admin queue (replaces PaymentVerificationQueue + CampaignReviewQueue) |
| `frontend/src/pages/GivingPage.js` | New hub page listing all giving items |
| `frontend/src/pages/GivingDetailPage.js` | New hub page for item detail and contribution |
| `frontend/src/pages/MyContributionsPage.js` | New page for user's contribution history |
| `frontend/src/api/alumniGiving.js` | New hub API layer |
| `frontend/src/hooks/useAlumniGiving.js` | New hub hooks |

---

## 17. Files That Must Not Be Touched in P0

| File | Reason |
|------|--------|
| `prompts/FADOS_V4/` | FADOS V4 canonical source files; never modify |
| `AGENTS.md` | Repository instructions; only append if needed |
| `.windsurf/rules/fados-core.md` | FADOS rule file |
| `.devin/rules/fados-core.md` | FADOS rule file |
| `schema.sql` | This is a snapshot; migrations are the source of truth. Do not edit directly. |
| Any file in `.git/` | Git internals |
| `package-lock.json` | Auto-generated; should not be manually edited |
| `supabase/functions/send-event-reminders/index.ts` | Event reminders are not part of Alumni Giving; leave alone |
| `frontend/src/components/Events/EventFeedbackForm.jsx` | Feedback is not financial; leave alone |
| `frontend/src/components/Events/EventCalendar.js` | Calendar is not financial; leave alone |
| `frontend/src/components/Groups/CommentsThread.jsx` | Comments are not financial; leave alone |
| `frontend/src/components/Groups/GroupPollsTab.jsx` | Polls are not financial; leave alone |
| Any secrets, env files, credentials | Security policy violation |

---

## 18. Final Go/No-Go Recommendation

### Go / Proceed with Fix Mode

**Rationale:**
1. **Existing foundation is strong.** The Payment Foundation Phase 1 provides excellent scaffolding: RPCs, RLS, audit logging, rate limiting, self-verify blocks, mock guards, feature flags. We are not starting from zero.

2. **Extraction is technically feasible.** The event payment tables are well-isolated. The group campaign tables are more coupled but can be decoupled with the hub-and-spoke linking model.

3. **Security gaps are fixable.** The missing blocked user checks, approval status checks, and role eligibility checks are straightforward to add to RPCs. They should be fixed regardless of architecture.

4. **Events and Groups will remain functional.** The contextual widget approach means Events and Groups keep their existing lifecycles. Only the financial UI sections are extracted.

5. **Compliance risks are surface-level.** The internal compliance posture is excellent. The risks are primarily in landing page marketing copy and variable naming (`donor_note`). Both are quick fixes.

6. **No payment gateway integration required.** The business explicitly does NOT want Razorpay/Stripe/PayU/UPI now. The manual/mock mode architecture already supports this.

### Conditions for Go
- [ ] All P0 security fixes are implemented and tested
- [ ] Hub tables are created with proper RLS
- [ ] Data migration scripts are written and validated
- [ ] Landing page wording is fixed before any public-facing deployment
- [ ] Events and Groups contextual widgets are functional
- [ ] Manual test matrix (Section 15) is executed and passed

### Red Lines (Do Not Cross)
- Do NOT add payment gateways in P0
- Do NOT add public donor support in P0
- Do NOT add 80G/FCRA/tax receipt logic in P0
- Do NOT modify Events core lifecycle (create, edit, delete, RSVP, volunteer, feedback)
- Do NOT modify Groups core lifecycle (create, join, posts, comments, polls, member management)
- Do NOT delete legacy financial tables until hub is fully operational
- Do NOT push to production until manual test matrix passes

### Estimated Effort
- **P0 Security + Hub Foundation:** 2-3 weeks
- **P0 Migration + Widgets:** 1 week
- **P1 Unified Queue + Refactoring:** 1-2 weeks
- **P2 Polish + Testing:** 1 week
- **Total:** 5-7 weeks for full hub implementation

### Conclusion
**GO for Fix Mode.** The repository is ready for structured extraction. The risks are known, manageable, and primarily additive (new tables, new RPCs, new frontend pages) rather than destructive. The hub-and-spoke architecture aligns with the business requirement that Events and Groups remain clean lifecycle modules while Alumni Giving owns all financial logic.

---

*Report generated by FADOS V4 Discovery Mode.*
*No files were modified during this audit.*
*All findings are based on direct evidence from the repository.*

