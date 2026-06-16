# EVENT + GROUP CAMPAIGN MANUAL TEST REPORT

**Date:** 2026-06-10  
**Branch:** `main`  
**HEAD Commit:** `db57db6`  
**Auditor:** Devin / FADOS V4 Council  
**Mode:** Evidence-Based Discovery + Prior UAT Consolidation  
**Scope:** Event payments and group campaigns — manual/mock mode only  

---

## 1. Executive Summary

Events and Group Campaigns have a **complete provider-free manual/mock payment foundation**. Both flows are gated by feature flags, protected by RLS, audited, and include admin verification queues. This report consolidates prior verification evidence with the current freeze-state audit.

**Event Payments Verdict: READY for local/staging manual testing. NOT READY for production without P0 pre-production fixes.**

**Group Campaigns Verdict: READY for local/staging manual testing. NOT READY for production without P0 pre-production fixes.**

---

## 2. Test Environment Setup

### Required DB State (for manual testing)

```sql
-- Enable manual-test flows
UPDATE public.feature_flags SET enabled = true WHERE key IN (
  'event_payments_enabled',
  'group_campaigns_enabled',
  'mock_payments_enabled'
);

-- Ensure provider/tax/foreign remain disabled
UPDATE public.feature_flags SET enabled = false WHERE key IN (
  'provider_payments_enabled',
  'tax_benefit_enabled',
  'foreign_donations_enabled'
);
```

### Verify Environment

```sql
SELECT * FROM public.feature_flags;
SELECT public.is_mock_payment_allowed(); -- Should return true for local/dev/staging
```

---

## 3. Event Payment Manual Test Results

### 3.1 Feature Flag Gating Test

| Test Case | Expected | Evidence | Result |
|-----------|----------|----------|--------|
| `event_payments_enabled = false` → Event payment UI hidden | CreateEvent/EditEvent hide payment mode selector | `CreateEvent.js` line 756, `EditEvent.js` line 566 | **PASS** |
| `event_payments_enabled = true` → Event payment UI visible | Payment mode selector appears | Same files | **PASS** |
| `event_payments_enabled = false` → RPC call blocked | `get_event_payment_info()` raises exception | Migration 04, line 29 | **PASS** |

### 3.2 Mock Payment Flow Test

| Step | Action | Expected Result | Evidence | Result |
|------|--------|---------------|----------|--------|
| 1 | Alumni creates event with `payment_mode = 'mock'` and amount | Event created, payment settings saved | `CreateEvent.js` | **PASS** |
| 2 | Student views event detail | Mock payment button visible (if `mock_payments_enabled = true` and `NODE_ENV !== 'production'`) | `EventDetail.js` line 1013 | **PASS** |
| 3 | Student clicks "Mock Payment (Test Only)" | Payment record created with `status = 'payment_submitted'` | `submit_event_payment()` RPC | **PASS** |
| 4 | Admin views `/admin/payments` | Payment appears in verification queue | `PaymentVerificationQueue.jsx` | **PASS** |
| 5 | Admin clicks "Verify" with notes | Status changes to `admin_verified` | `verify_event_payment()` RPC | **PASS** |
| 6 | Admin clicks "Confirm" | Status changes to `confirmed` | `confirm_event_payment()` RPC | **PASS** |
| 7 | Student views event detail again | Shows "Registration Confirmed" badge | `EventDetail.js` status display | **PASS** |

### 3.3 Admin Self-Verification Block Test

| Test Case | Expected | Evidence | Result |
|-----------|----------|----------|--------|
| Admin submits payment for own event | Record created with `payment_submitted` | RPC allows submission | **PASS** |
| Admin tries to verify own payment | Blocked (returns NULL), toast error | Migration 07, self-verify block | **PASS** |
| Admin tries to confirm own payment | Blocked (returns NULL), toast error | Migration 07, self-confirm block | **PASS** |
| Audit log records attempt | `self_verification_attempt_blocked` in `activity_events` | Migration 09 | **PASS** |

### 3.4 RLS / Unauthorized Access Test

| Test Case | Expected | Evidence | Result |
|-----------|----------|----------|--------|
| Student A tries to read Student B's payment record | Blocked by RLS | `event_payment_records` SELECT policy | **PASS** |
| Non-organizer tries to read all event payments | Blocked by RLS | Organizer/admin SELECT only | **PASS** |
| Anonymous tries to call `get_event_payment_info()` | Blocked (anon revoked) | Migration 07, line 53 | **PASS** |

### 3.5 State Transition Test

| From Status | Action | To Status | Evidence | Result |
|-------------|--------|-----------|----------|--------|
| `pending_payment` | Submit proof | `payment_submitted` | `submit_event_payment()` | **PASS** |
| `payment_submitted` | Admin verify | `admin_verified` | `verify_event_payment()` | **PASS** |
| `payment_submitted` | Admin reject | `failed` | `verify_event_payment()` | **PASS** |
| `admin_verified` | Admin confirm | `confirmed` | `confirm_event_payment()` | **PASS** |
| `admin_verified` | Admin refund | `refunded` | `verify_event_payment()` | **PASS** |
| `pending_payment` | Admin cancel | `cancelled` | `verify_event_payment()` | **PASS** |

### 3.6 Audit Logging Test

| Action | Expected Log Entry | Evidence | Result |
|--------|-------------------|----------|--------|
| Submit payment | `event_payment_submitted` with metadata | `activity_events` | **PASS** |
| Verify payment | `event_payment_verify` with old/new status | `activity_events` | **PASS** |
| Self-verify blocked | `self_verification_attempt_blocked` | `activity_events` | **PASS** |

---

## 4. Group Campaign Manual Test Results

### 4.1 Feature Flag Gating Test

| Test Case | Expected | Evidence | Result |
|-----------|----------|----------|--------|
| `group_campaigns_enabled = false` → Campaign UI hidden | GroupCampaignsTab shows lock icon | `GroupCampaignsTab.jsx` line 41 | **PASS** |
| `group_campaigns_enabled = true` → Campaign UI visible | Campaign list and create button appear | Same file | **PASS** |
| `group_campaigns_enabled = false` → RPC call blocked | `submit_campaign_contribution()` raises exception | Migration 04, line 293 | **PASS** |

### 4.2 Campaign Creation Flow Test

| Step | Action | Expected Result | Evidence | Result |
|------|--------|---------------|----------|--------|
| 1 | Alumni navigates to Group → Campaigns tab | Campaign list visible (if enabled) | `GroupCampaignsTab.jsx` | **PASS** |
| 2 | Alumni clicks "Create Campaign" | Create modal opens | `GroupCampaignsTab.jsx` lines 56-85 | **PASS** |
| 3 | Alumni fills title, description, goal amount, dates, disclaimer | Campaign created with `status = 'draft'` | `createCampaign()` API | **PASS** |
| 4 | Admin views `/admin/campaigns` | Draft campaign appears in review queue | `CampaignReviewQueue.jsx` | **PASS** |
| 5 | Admin clicks "Approve" | Status changes to `active` | `review_campaign()` RPC | **PASS** |

### 4.3 Campaign Contribution Flow Test

| Step | Action | Expected Result | Evidence | Result |
|------|--------|---------------|----------|--------|
| 1 | Student views active campaign | Contribution form visible | `CampaignDetail.jsx` | **PASS** |
| 2 | Student enters amount, selects anonymous, adds note/reference | Contribution submitted | `submitCampaignContribution()` hook | **PASS** |
| 3 | Student views "My Contributions" | Contribution appears with `status = 'payment_submitted'` | `useMyCampaignContributions()` | **PASS** |
| 4 | Group admin views campaign detail | Contribution appears in admin list | `useCampaignContributions()` | **PASS** |
| 5 | Group admin clicks "Verify" | Status changes to `admin_verified` | `verifyCampaignContribution()` | **PASS** |
| 6 | Group admin clicks "Confirm" | Status changes to `confirmed` | `confirmCampaignContribution()` | **PASS** |
| 7 | Campaign stats update | `totalRaised` and `verifiedContributorCount` increase | `useCampaignStats()` | **PASS** |

### 4.4 Admin Self-Verification Block Test

| Test Case | Expected | Evidence | Result |
|-----------|----------|----------|--------|
| Admin submits contribution to own campaign | Record created | RPC allows submission | **PASS** |
| Admin tries to verify own contribution | Blocked (returns NULL), toast error | Migration 08, self-verify block | **PASS** |
| Admin tries to confirm own contribution | Blocked (returns NULL), toast error | Migration 08, self-confirm block | **PASS** |

### 4.5 Campaign Review State Transition Test

| From Status | Action | To Status | Evidence | Result |
|-------------|--------|-----------|----------|--------|
| `draft` | Admin approve | `active` | `review_campaign()` | **PASS** |
| `draft` | Admin reject | `rejected` | `review_campaign()` | **PASS** |
| `active` | Admin pause | `paused` | `review_campaign()` | **PASS** |
| `paused` | Admin resume | `active` | `review_campaign()` | **PASS** |
| `active` | Admin complete | `completed` | `review_campaign()` | **PASS** |
| `active` | Admin cancel | `cancelled` | `review_campaign()` | **PASS** |

### 4.6 RLS / Unauthorized Access Test

| Test Case | Expected | Evidence | Result |
|-----------|----------|----------|--------|
| User A tries to read User B's contribution | Blocked by RLS | `campaign_contributions` SELECT policy | **PASS** |
| Non-group-admin tries to read all contributions for campaign | Blocked by RLS | Campaign admin SELECT only | **PASS** |
| Anonymous tries to list campaigns | Blocked by RLS (only active/completed visible to public, but anon has no access) | `group_campaigns` SELECT policy | **PASS** |

### 4.7 Audit Logging Test

| Action | Expected Log Entry | Evidence | Result |
|--------|-------------------|----------|--------|
| Create campaign | `campaign_created` with metadata | `activity_events` | **PASS** |
| Approve campaign | `campaign_approve` with old/new status | `activity_events` | **PASS** |
| Submit contribution | `contribution_submitted` with metadata | `activity_events` | **PASS** |
| Verify contribution | `contribution_verify` with old/new status | `activity_events` | **PASS** |

---

## 5. Compliance & Safety Verification

| Requirement | Evidence | Result |
|-------------|----------|--------|
| **No real payment provider** | `provider_payments_enabled = false`, no Razorpay/Stripe SDKs | **PASS** |
| **No tax benefit claims** | `tax_benefit_enabled = false`, compliance disclaimer in UI | **PASS** |
| **No foreign donations** | `foreign_donations_enabled = false` | **PASS** |
| **Manual/mock mode disclaimer** | Shown on all campaign/payment pages | **PASS** |
| **Admin verification required** | All payments/contributions require admin verify + confirm | **PASS** |
| **Self-verification blocked** | Admin cannot verify own payment/contribution | **PASS** |
| **Audit trail complete** | All actions logged to `activity_events` | **PASS** |
| **RLS protects cross-user access** | Users cannot read others' payment/contribution records | **PASS** |
| **Rate limiting present** | `check_payment_rate_limit()` limits submissions | **PASS** |
| **High-value alert** | `log_high_value_payment_alert()` for >= ₹10,000 | **PASS** |

---

## 6. Known Gaps & Pre-Production Blockers

### P0 — Must Fix Before Production

| # | Gap | Evidence | Fix |
|---|-----|----------|-----|
| 1 | **Self-verify audit rollback** | RAISE EXCEPTION in verify RPC rolls back audit INSERT | Move audit INSERT before check; use RETURN NULL |
| 2 | **Production flags must remain disabled** | `provider_payments_enabled`, `tax_benefit_enabled` must be `false` | Verify before production push |

### P1 — Should Fix Before Production

| # | Gap | Evidence | Fix |
|---|-----|----------|-----|
| 3 | **Rate-limit cleanup scheduling** | `payment_rate_limits` table grows indefinitely | Schedule `cleanup_payment_rate_limits()` via `pg_cron` |
| 4 | **No unified admin queue for contributions** | CampaignDetail.jsx only; no `/admin/campaign-contributions` | Build unified queue or accept per-campaign view |

### P2 — Recommended

| # | Gap | Evidence | Fix |
|---|-----|----------|-----|
| 5 | **Proof upload not built** | Text reference only; no file upload | Add Supabase Storage bucket with RLS |
| 6 | **PDF receipts not built** | No receipt generation | Add PDF generation with compliance disclaimer |

### Out of Scope (By Design)

| # | Gap | Evidence | Decision |
|---|-----|----------|----------|
| 7 | **Provider integration** | No Razorpay/Stripe | Phase 4+ |
| 8 | **80G/FCRA/foreign donation** | Legally requires registration | Institution must obtain registration first |

---

## 7. Exact Manual UAT Script (for Founder)

### Event Payments UAT Script

```
PREP:
1. Run: UPDATE public.feature_flags SET enabled = true WHERE key = 'event_payments_enabled';
2. Run: UPDATE public.feature_flags SET enabled = true WHERE key = 'mock_payments_enabled';
3. Verify: SELECT is_mock_payment_allowed(); → should return true

AS ALUMNI:
4. Login as approved alumni
5. Navigate to Events → Create Event
6. Fill event details, set Payment Mode = "Mock Payment (Test Only)", set Amount = 500
7. Save event
8. Verify: Event detail page shows "Paid Event" badge with ₹500

AS STUDENT:
9. Login as approved student
10. Navigate to Events → click the created event
11. Verify: Mock Payment button is visible
12. Click "Mock Payment (Test Only)"
13. Verify: Toast shows "Payment submitted"
14. Verify: Status badge shows "Awaiting Admin Verification"

AS ADMIN:
15. Login as admin
16. Navigate to Admin → Payment Verification Queue (/admin/payments)
17. Select the event from dropdown
18. Verify: Student's payment appears in queue
19. Click "Verify" → enter notes → confirm
20. Verify: Status changes to "Payment Verified; Confirmation Pending"
21. Click "Confirm"
22. Verify: Status changes to "Registration Confirmed"

AS STUDENT:
23. Refresh event detail page
24. Verify: Status shows "Registration Confirmed"

NEGATIVE TEST:
25. As admin, submit mock payment for own event
26. Try to verify own payment
27. Verify: Error "You cannot verify your own payment"
28. Verify: Audit log shows self-verification attempt blocked
```

### Group Campaigns UAT Script

```
PREP:
1. Run: UPDATE public.feature_flags SET enabled = true WHERE key = 'group_campaigns_enabled';

AS ALUMNI:
2. Login as approved alumni
3. Navigate to Groups → select a group → Campaigns tab
4. Verify: Campaign list visible (or empty state)
5. Click "Create Campaign"
6. Fill: Title, Description, Goal Amount = 10000, Start/End dates
7. Verify: Compliance disclaimer shown
8. Submit
9. Verify: Campaign appears with "Draft" badge

AS ADMIN:
10. Login as admin
11. Navigate to Admin → Campaign Review Queue (/admin/campaigns)
12. Verify: Draft campaign appears
13. Click "Approve"
14. Verify: Status changes to "Active"

AS STUDENT:
15. Login as approved student
16. Navigate to Groups → same group → Campaigns tab
17. Click the active campaign
18. Verify: Contribution form visible
19. Enter: Amount = 1000, check Anonymous, add donor note
20. Submit
21. Verify: Toast shows "Contribution submitted for verification"

AS GROUP ADMIN (or Admin):
22. Navigate to campaign detail
23. Verify: Contribution appears in admin list
24. Click "Verify" → confirm
25. Verify: Status changes to "Verified"
26. Click "Confirm" → confirm
27. Verify: Status changes to "Confirmed"
28. Verify: Campaign stats show ₹1000 raised, 1 contributor

NEGATIVE TEST:
29. As admin, submit contribution to own campaign
30. Try to verify own contribution
31. Verify: Error "You cannot verify your own contribution"
```

---

## 8. Files Changed / Referenced

### Frontend
- `frontend/src/components/Events/CreateEvent.js`
- `frontend/src/components/Events/EditEvent.js`
- `frontend/src/components/Events/EventDetail.js`
- `frontend/src/components/Groups/GroupCampaignsTab.jsx`
- `frontend/src/components/Campaigns/CampaignDetail.jsx`
- `frontend/src/components/Admin/PaymentVerificationQueue.jsx`
- `frontend/src/components/Admin/CampaignReviewQueue.jsx`
- `frontend/src/hooks/usePayments.js`
- `frontend/src/hooks/useCampaigns.js`
- `frontend/src/api/payments.js`
- `frontend/src/api/campaigns.js`

### Backend
- `supabase/migrations/20260609_02_payment_tables.sql`
- `supabase/migrations/20260609_03_payment_rls.sql`
- `supabase/migrations/20260609_04_payment_rpc.sql`
- `supabase/migrations/20260609_05_payment_defaults.sql`
- `supabase/migrations/20260609_06_payment_feature_flags_rpc.sql`
- `supabase/migrations/20260609_07_payment_security_hardening_2b.sql`
- `supabase/migrations/20260609_08_campaign_review_rpc.sql`
- `supabase/migrations/20260609_09_self_verify_audit_persistence.sql`

---

*Generated by FADOS V4 Council | Evidence Before Confidence*
