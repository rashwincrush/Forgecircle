# EVENTS MODULE — COMPLETE TIERS, FEATURE FLAGS & ROLES RESEARCH

**Audit Date:** 2026-06-15
**Scope:** Events module ONLY
**Method:** FADOS V4 Discovery Mode + Forensic code analysis + Schema verification
**Council:** @SaaSArchitect + @DatabaseRLS + @SecurityAudit + @DebugDeep + @ClaimSafety

---

## EXECUTIVE SUMMARY

| Dimension | Finding |
|-----------|---------|
| **Tiers** | UI-only — zero backend enforcement. |
| **Feature Flags** | 3 flags: `events_enabled` (module), `event_rsvps_enabled` (RSVP), `event_payments_enabled` (paid events). |
| **Site Roles** | All 5 roles can view/RSVP. Only admin/super_admin can create/edit events. |
| **Sub-modules** | 3 major sub-modules with 20+ features. |
| **Payment Integration** | Event payments gated by `event_payments_enabled` flag. Mock payment mode available. |
| **AI Integration** | No AI features in Events module. |

---

## 1. TIERS & PRICING (UI-ONLY)

Same finding as all modules. No backend tier enforcement.

---

## 2. FEATURE FLAGS

| Flag Name | Default | Gated Element | Evidence |
|-----------|---------|---------------|----------|
| `events_enabled` | `true` | Entire `/events/*` route + nav | `App.js:291`, `Navigation.js:50` |
| `event_rsvps_enabled` | `true` | RSVP functionality | Migration |
| `event_payments_enabled` | `false` | Paid event payments | `20260609_05_payment_defaults.sql`, `CreateEvent.js:36` |
| `mock_payments_enabled` | `false` | Mock payment mode | `EventDetail.js:81` |

---

## 3. ROLES & PERMISSIONS

### 3.1 Site Role Access

| Role | View Events? | RSVP? | Create/Edit? | Admin Moderation? |
|------|-------------|-------|-------------|-------------------|
| `student` | Yes | Yes | **No** | No |
| `alumni` | Yes | Yes | **No** | No |
| `employer` | Yes | Yes | **No** | No |
| `admin` | Yes | Yes | Yes | Yes |
| `super_admin` | Yes | Yes | Yes | Yes |

### 3.2 Permission `events:create`

Only `admin` and `super_admin` have `events:create` in BASE_PERMISSIONS.

**Source:** `frontend/src/contexts/AuthContext.js` lines 107-116

### 3.3 Event Organizers

The `events` table has `organizer_id` which links to the creator. Only the organizer or admin can edit an event. This is enforced by RLS and frontend route guards.

---

## 4. MODULE -> SUB-MODULE -> FEATURE TREE

```
MODULE: Events
|
|- SUB-MODULE 1: Event Discovery
|  |- FEATURE 1.1: Event Listings
|  |  |- SUB: Calendar/list view
|  |  |- SUB: Filter by date, category, type
|  |  |- SUB: Search by name/location
|  |  |- SUB: Upcoming vs past events
|  |- FEATURE 1.2: Event Detail
|  |  |- SUB: Event info (title, description, date, time, location)
|  |  |- SUB: Organizer info
|  |  |- SUB: Attendee count
|  |  |- SUB: RSVP button
|  |  |- SUB: Payment flow (if paid event + event_payments_enabled)
|  |  |- SUB: My payment status
|  |  |- SUB: Mock payment toggle (if mock_payments_enabled)
|
|- SUB-MODULE 2: Event Management
|  |- FEATURE 2.1: Create Event
|  |  |- SUB: Form (title, description, date, time, location, image)
|  |  |- SUB: Event type/category
|  |  |- SUB: Image upload
|  |  |- SUB: Payment settings (if event_payments_enabled)
|  |  |- SUB: Alumni Giving Hub link (if alumni_giving_enabled)
|  |- FEATURE 2.2: Edit Event
|  |  |- SUB: Modify all fields
|  |  |- SUB: Update image
|  |- FEATURE 2.3: My Registrations
|     |- SUB: List of my RSVPs
|     |- SUB: Payment status per event
|     |- SUB: Cancel registration
|
|- SUB-MODULE 3: Admin Oversight
|  |- FEATURE 3.1: Event Moderation
|  |  |- SUB: Content moderation panel
|  |  |- SUB: Flagged content review
|  |- FEATURE 3.2: Payment Verification
|  |  |- SUB: Event payment records list
|  |  |- SUB: Verify payment (admin)
|  |  |- SUB: Confirm registration (admin)
|  |- FEATURE 3.3: Feedback Reports
|  |  |- SUB: Aggregate event feedback
|  |  |- SUB: Per-event feedback view
|  |- FEATURE 3.4: Analytics
|     |- SUB: Registration stats
|     |- SUB: Attendance rates
```

---

## 5. DATABASE TABLES

| Table | Purpose | RLS |
|-------|---------|-----|
| `events` | Event listings | YES |
| `event_rsvps` | RSVP records | YES |
| `event_attendees` | Attendee tracking | YES |
| `event_feedback` | Post-event feedback | YES |
| `event_groups` | Event-group associations | YES |
| `event_payment_settings` | Payment config per event | — |
| `event_payment_records` | Payment submissions | — |

---

## 6. PAYMENT FLOW

```
Event has payment settings
  -> User RSVPs
    -> If payment required:
      -> Frontend: Payment form
      -> RPC: submit_event_payment
        -> Feature flag gate: event_payments_enabled
        -> Rate limit check
        -> Insert payment record (status: pending_payment)
      -> Admin verifies payment
        -> RPC: verify_event_payment
        -> Status: admin_verified
      -> Admin confirms registration
        -> RPC: confirm_event_payment
        -> Status: confirmed
    -> If mock mode enabled:
      -> Skip real payment, mark as submitted
```

**Payment Statuses:** `not_required` -> `pending_payment` -> `payment_submitted` -> `admin_verified` -> `confirmed`

Also: `failed`, `cancelled`, `refunded`

---

## 7. KNOWN BUGS & GAPS

### 7.1 P2 — Event Payments Gated by Flag but No Provider Integration

`event_payments_enabled` turns on the payment flow, but there is no Stripe or real payment provider integration. The system uses manual mock mode or admin verification of offline payments.

### 7.2 P2 — Mock Payment Mode Leakage Risk

`mock_payments_enabled` flag is visible to all authenticated users via `get_feature_flags()`. In a production environment, this could allow users to bypass payment.

---

## 8. CLAIMSAFETY CHECKPOINT

```
Status:         proven (event creation is admin-only)
                proven (all approved users can RSVP)
                proven (payments are manual/mock only, no real provider)
                proven (event_payments_enabled gates payment RPCs)
                unknown (whether payment verification is production-ready)

Allowed claim:  Events are admin-created, user-RSVP'd, with optional manual
                payment verification workflow gated by feature flags.

Forbidden claim: The module has automated online payment processing.
                Any user can create events.

Next action:    1. Integrate real payment provider (Stripe/Razorpay)
                2. Secure mock payment flag exposure
                3. Add event creation request workflow for non-admins
```

---

## 9. KEY SOURCE FILES

- `frontend/src/App.js:291-305` — Route definitions
- `frontend/src/components/Events/EventsList.js` — Event listing
- `frontend/src/components/Events/EventDetail.js` — Event detail + RSVP
- `frontend/src/components/Events/CreateEvent.js` — Create form
- `frontend/src/components/Events/EditEvent.js` — Edit form
- `frontend/src/pages/EventsPage.js` — Events router
- `schema.sql:19232` — `events` table
- `supabase/migrations/20260609_05_payment_defaults.sql` — Payment flags
