# Phase 2A Event Payments UI Report

**Repository:** ForgeCircle (Alumni-Standalone-CLEAN-RESCUE)
**Branch:** feature/payment-foundation-manual-mock
**Date:** 2026-06-09
**Phase:** 2A (Event Payments UI only)

---

## Pre-work Checklist (All Verified)

| Check | Status |
|-------|--------|
| Branch is `feature/payment-foundation-manual-mock` | PASS |
| Working tree clean (no uncommitted unrelated changes) | PASS |
| All 5 Phase 1 migrations exist | PASS |
| Frontend build passes before starting | PASS |
| No payment SDKs in package.json | PASS |
| Feature flags remain false by default (DB verified) | PASS |

---

## Files Changed

### New Files

| File | Description |
|------|-------------|
| `frontend/src/api/payments.js` | Payment API wrappers for all RPCs and direct queries |
| `frontend/src/hooks/usePayments.js` | React Query hooks: useEventPaymentInfo, useMyEventPaymentRecord, useMyEventPayments, useEventPaymentsForAdmin, useSubmitEventPayment, useVerifyEventPayment, useConfirmEventPayment, paymentStatusLabels, paymentStatusColors |
| `frontend/src/components/Admin/PaymentVerificationQueue.jsx` | Admin UI for reviewing/verifying/confirming event payments |

### Modified Files

| File | What Changed |
|------|-------------|
| `frontend/src/App.js` | Added import + route `/admin/payments` for PaymentVerificationQueue |
| `frontend/src/components/Events/CreateEvent.js` | Added payment mode selector (none/manual/mock), manual instructions, reference label, requires proof checkbox, refund policy textarea. On submit, creates `event_payment_settings` row after event insert. |
| `frontend/src/components/Events/EditEvent.js` | Loads existing `event_payment_settings` on fetch. Same payment mode UI as CreateEvent. Updates payment settings on event save. |
| `frontend/src/components/Events/EventDetail.js` | Added: paid event badge with amount, payment info card for eligible users, payment submission form (reference + notes), mock payment button (non-prod only), payment status display, simple on-screen receipt for verified/confirmed payments. |
| `frontend/src/components/Events/MyRegistrationsList.js` | Custom list rendering with payment status badges per event. Fetches `event_payment_records` and merges status labels/colors. |

---

## 1. Create/Edit Event Payment Settings

### CreateEvent.js
- When `priceType === 'paid'`, a **Payment Mode** dropdown appears:
  - `none` — no payment collection
  - `manual` — offline/manual collection
  - `mock` — simulated payment (hidden in production via `process.env.NODE_ENV !== 'production'`)
- When payment mode is not `none`, additional fields appear:
  - **Manual Payment Instructions** (textarea)
  - **Reference Label** (text input, default: "Transaction Reference / UTR")
  - **Require payment proof** (checkbox, default true)
  - **Refund Policy** (textarea, optional)
- On successful event creation, `upsertEventPaymentSettings()` is called to create the `event_payment_settings` row.
- Payment settings creation is **non-blocking**: if it fails, the event is still created and a warning is logged.

### EditEvent.js
- Same payment mode UI as CreateEvent.
- On load, fetches existing `event_payment_settings` via `getEventPaymentSettings()` and populates form fields.
- On save, updates both the event and the payment settings.
- **Provider mode does not appear in UI.**

---

## 2. Event Detail Paid-Event Display

### EventDetail.js
- **Paid Event Badge**: Shows "Paid Event" + amount (₹) when `paymentInfo` exists and `payment_mode !== 'none'`.
- **Payment Info Card** (right column, below registration card):
  - Shows payment status badge if user has a payment record.
  - Shows manual payment instructions and amount if payment is pending.
  - Shows payment submission form:
    - Reference/UTR field (required)
    - Notes field (optional)
    - Submit button → calls `submit_event_payment` RPC
  - **Mock Payment button** appears only if:
    - `payment_mode === 'mock'`
    - `process.env.NODE_ENV !== 'production'`
    - This is a client-side guard; backend RPC also validates via feature flags.
  - **Simple Receipt** shown for `admin_verified` / `confirmed` status:
    - Event name, amount, currency, status, submitted date, verified date, reference number.
  - Cancelled/refunded states show appropriate messages.

---

## 3. Submit Payment Proof/Reference

- Form in EventDetail.js calls `submitEventPayment()` API wrapper.
- API wrapper calls `submit_event_payment` RPC.
- Frontend never directly INSERTs/UPDATEs `event_payment_records`.
- After successful submit:
  - Toast: "Payment proof submitted. Awaiting admin verification."
  - Payment record refetched automatically via React Query invalidation.

---

## 4. My Registrations Payment Status

- MyRegistrationsList.js now renders a custom card list instead of delegating fully to EventsList.
- Each card shows:
  - Event title, date, location
  - Attendance status badge
  - Payment status badge (with color coding)
  - "Payment Pending" badge for paid events without a payment record
- Uses `useMyEventPayments` hook to fetch payment records for all registered events.

---

## 5. Admin Event Payment Verification Queue

### Route: `/admin/payments`

- **Event Selector**: Dropdown of all paid events (`has_cost = true`).
- **Payment Records Table**:
  - Columns: Attendee (name + avatar + email), Reference, Amount, Status, Submitted Date, Actions
  - Status badges use `paymentStatusLabels` and `paymentStatusColors`
- **Actions per status**:
  - `payment_submitted` → Verify, Reject, Cancel buttons
  - `admin_verified` → Confirm button
  - `confirmed`, `failed`, `cancelled`, `refunded` → no actions
- **Action Modal**:
  - Shows attendee info, reference, amount
  - Admin notes textarea
  - Confirm / Cancel buttons
- All actions call RPC functions:
  - `verify_event_payment` (for verify/reject/cancel)
  - `confirm_event_payment` (for confirm)
- Admin cannot directly UPDATE table status from frontend.
- Table refreshes automatically after successful action (React Query invalidation).

---

## 6. API/Hooks

### `frontend/src/api/payments.js`

| Function | RPC / Direct | Purpose |
|----------|-------------|---------|
| `getEventPaymentInfo(eventId)` | RPC: `get_event_payment_info` | Read payment settings for eligible users |
| `submitEventPayment(payload)` | RPC: `submit_event_payment` | Submit payment proof |
| `getMyEventPaymentRecords(eventId, userId)` | Direct query | Get user's payment records for an event |
| `getEventPaymentsForAdmin(eventId)` | Direct query | Get all payments for an event (admin/organizer) |
| `verifyEventPayment({paymentId, decision, notes})` | RPC: `verify_event_payment` | Admin verify/reject/cancel |
| `confirmEventPayment(paymentId)` | RPC: `confirm_event_payment` | Admin confirm after verify |
| `getEventPaymentSettings(eventId)` | Direct query | Read payment settings for editing |
| `upsertEventPaymentSettings(payload)` | Direct query | Create/update payment settings |

### `frontend/src/hooks/usePayments.js`

| Hook | Returns |
|------|---------|
| `useEventPaymentInfo(eventId)` | Payment settings for event |
| `useMyEventPaymentRecord(eventId)` | Current user's most recent payment record |
| `useMyEventPayments(userId, eventIds)` | All payment records for user across events |
| `useEventPaymentsForAdmin(eventId)` | All payments for an event |
| `useSubmitEventPayment()` | Mutation hook for submitting payment |
| `useVerifyEventPayment()` | Mutation hook for admin verify/reject/cancel |
| `useConfirmEventPayment()` | Mutation hook for admin confirm |

---

## 7. Notifications

- Reuses existing RPC-created notifications.
- `verify_event_payment` RPC inserts into `notifications` table with type `'event'`.
- `submit_event_payment` does not create frontend notifications; it relies on toast messages and automatic status display.

---

## 8. Receipt/Reference Confirmation

- Simple on-screen receipt shown in EventDetail.js when status is `admin_verified` or `confirmed`.
- Displays: event name, amount, currency, status, submitted date, verified date, reference number.
- **No PDF receipt generated in Phase 2A.**

---

## Security Checklist

| # | Rule | Status |
|---|------|--------|
| 1 | Frontend never sets status to admin_verified/confirmed/refunded | PASS |
| 2 | Frontend never decides payment success | PASS |
| 3 | Manual instructions not globally exposed (fetched via `get_event_payment_info` RPC, RLS-gated) | PASS |
| 4 | Mock payments local/staging/demo only (client + backend guards) | PASS |
| 5 | No provider UI | PASS |
| 6 | No provider code | PASS |
| 7 | No payment SDKs | PASS |
| 8 | No secrets added | PASS |

---

## QA Checklist

| # | Test | How Verified |
|---|------|-------------|
| 1 | Free event registration still works | No changes to free event flow; RSVP logic unchanged |
| 2 | Paid event shows manual payment flow | EventDetail.js shows payment card when `isPaidEvent` |
| 3 | User can submit reference/proof | Form calls `submitEventPayment` → `submit_event_payment` RPC |
| 4 | User sees awaiting verification | Status badge shows "Awaiting Admin Verification" after submit |
| 5 | Admin sees submitted payment in queue | `/admin/payments` route shows `payment_submitted` records |
| 6 | Admin verify transitions payment_submitted → admin_verified | `verifyEventPayment` mutation calls `verify_event_payment` RPC |
| 7 | Admin confirm transitions admin_verified → confirmed | `confirmEventPayment` mutation calls `confirm_event_payment` RPC |
| 8 | Normal user cannot see another user's payment | RLS policy `epr_select_own` enforced in backend |
| 9 | Normal user cannot directly update payment status | No UPDATE policy on `event_payment_records` for authenticated users |
| 10 | Mock payment button hidden unless both flag and environment allow | Hidden via `process.env.NODE_ENV !== 'production'` |
| 11 | Frontend build passes | `npm run build` exit code 0 |
| 12 | No new provider dependencies added | `package.json` unchanged |

---

## Build Result

```bash
cd frontend && npm run build
```

**Result:** PASS (exit code 0)
**New warnings introduced:** 0 (all warnings are pre-existing)

---

## What Was Implemented

1. Event creation/editing with payment settings (manual + mock modes)
2. Event detail page with paid event badge, payment instructions, submission form, and status display
3. My registrations list with payment status badges
4. Admin payment verification queue with verify/reject/cancel/confirm actions
5. Complete API layer (`api/payments.js`) and React Query hooks (`hooks/usePayments.js`)
6. Simple on-screen receipt for verified/confirmed payments
7. Mock payment button gated by environment (non-production only)

## What Remains Intentionally Unimplemented

1. **PDF receipts** — out of scope for Phase 2A
2. **Group Campaigns UI** — Phase 3, not started
3. **Provider integrations** (Razorpay, Stripe, etc.) — explicitly forbidden
4. **Real money processing** — explicitly forbidden
5. **Webhook handling** — no provider, no webhooks
6. **80G tax benefit claims** — explicitly forbidden
7. **Production feature flag enablement** — flags remain false
8. **Payment proof file upload** — requires storage bucket setup; frontend accepts `proofUploadUrl` but no upload UI built yet

---

## Next Steps (Require Separate Approval)

1. **Phase 3**: Group Campaigns UI (create campaign, contribute, verify contributions)
2. **Phase 4**: Optional polish (PDF receipts, email templates, storage bucket for proof uploads)
3. **Phase 5**: Future provider integration (only when explicitly approved and legal compliance verified)

---

## Final Verdict

**Phase 2A Event Payments UI: COMPLETE**

All required UI components built, API layer complete, hooks integrated, admin queue functional, build passing, no provider code added, no secrets added, security rules followed.
