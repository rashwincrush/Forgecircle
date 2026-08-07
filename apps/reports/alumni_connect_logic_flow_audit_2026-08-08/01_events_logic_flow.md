# 01 — Events Logic Flow (Create → Edit → Approve → RSVP → Payments → Visibility)

## 1.1 Current Data Model

**Table:** `public.events`

| Key columns | Default | Purpose |
|-------------|---------|---------|
| `is_published` | `false` | Publish flag |
| `is_public` | `true` | Public/alumni visibility |
| `requires_approval` | `true` | Whether RSVPs require organizer approval |
| `approval_status` | `'pending'::approval_status` | Admin moderation status |
| `is_approved` | `false` | Legacy boolean |
| `status` | `'pending'::text` | Another state field |
| `has_cost` | `false` | Paid event flag |
| `price` / `cost` | `null` | Amount and text cost |
| `allow_waitlist` | `false` | Waitlist flag |
| `allow_volunteering` | `false` | Volunteer flag |
| `max_attendees` | `null` | Capacity |
| `group_id` | `null` | Linked group |

**No column** for `open_for_students`, `target_audience`, `allowed_roles`, or `student_only`.

## 1.2 Creation Flow

### Front-end: `apps/web/src/components/Events/CreateEvent.js`
- Permission gate: `hasPermission('events:create')`.
- Form collects: title, description, long description, category, type, date/times, registration deadline, venue, address, virtual link, max attendees, price/price type, `requiresApproval` checkbox, `allowWaitingList`, `allowVolunteering`, tags, sponsor info, agenda, requirements, amenities, organizer details, image.
- On submit it builds `eventData` and calls:
  ```js
  await supabase.rpc('create_event_safe', { p_event_data: eventData });
  ```
- **Critical:** the `eventData` object sets:
  ```js
  is_published: true,
  is_public: true,
  approval_status: isAdminLike ? 'approved' : 'pending',
  ```
  but it **does not include** `requires_approval` even though the form has a `requiresApproval` state. The DB default for `requires_approval` is `true`, so the checkbox is effectively ignored.
- It also sets `cost` as a string and `has_cost: formData.priceType === 'paid'`. For paid events it inserts `event_payment_settings` via `upsertEventPaymentSettings` (payment mode `manual`, `requiresProof: true`, currency `INR`).

### Back-end: `public.create_event_safe(p_event_data jsonb)`
- Calls `require_feature_flag('events_enabled')`.
- **P0 defect:** uses this auth check:
  ```sql
  SELECT role INTO v_caller_role
  FROM profiles
  WHERE id = v_caller_id AND tenant_id = current_tenant_id();

  IF v_caller_role IS NULL OR v_caller_role NOT IN ('admin','super_admin') THEN
    RAISE EXCEPTION 'Only admins can create events';
  END IF;
  ```
  `public.profiles` does **not** have a `role` column (only `primary_role`). The `SELECT` will fail at runtime with `column profiles.role does not exist`, so **event creation is currently broken for all users**.
- It hardcodes `is_published`, `is_public`, and `approval_status` from the payload, but it does **not** extract or store `requires_approval`.
- Inserts into `events` and `admin_actions`.

### Back-end: `public.update_event_safe(p_event_id uuid, p_event_data jsonb)`
- **Same P0 defect:** `SELECT role FROM profiles` (column missing).
- Allows updates if caller is `admin`/`super_admin` OR the event `organizer_id`.
- Does not validate that the new `start_date`/`end_date` are in the future, does not reset `approval_status` on edit, and does not store `requires_approval`.

## 1.3 Approval Flow

### `public.approve_event(p_event_id uuid)`
- Uses `current_role_text()` (canonical), not `profiles.role`.
- Requires `admin` or `super_admin`.
- Sets `events.approval_status = 'approved', approved_at = now()`.
- Updates `content_approvals` row where `content_type = 'event'` and `resolved_at IS NULL`.
- Calls `notify_event_approved_broadcast(p_event_id)`.
- **Missing:** there is no `reject_event` RPC in `public` schema (only `reject_group` was found). There is also no `events` trigger to reset `is_published` on rejection.

### `public.legacy` / `public_legacy` copies
- Both `public` and `public_legacy` schemas contain `create_event_safe`, `update_event_safe`, `approve_event`. The `public_legacy` versions also reference `public.profiles.role`. They are equally broken.

## 1.4 RSVP Flow

**Tables:** `event_rsvps`, `event_attendees`

- `event_rsvps` captures `attendance_status`, `wants_to_volunteer`, `user_id`, `event_id`.
- `event_attendees` is the canonical attendee record with `attendance_status`, `check_in_time`, `is_waitlisted`, `tenant_id`.
- RLS on both tables is generic tenant-membership check; it does **not** verify:
  - that the event is approved,
  - that the event is public or that the user is invited,
  - that the event has not reached `max_attendees` or that registration deadline passed.

## 1.5 Payment Flow

**Tables:** `event_payment_settings`, `event_payment_records`

- `event_payment_settings` stores `payment_mode` (enum, defaults to `none`), `amount`, `currency`, `manual_instructions`, `requires_proof`, `is_refundable`.
- `event_payment_records` stores `user_id`, `event_id`, `amount`, `status` (enum `pending_payment`/`verified`/`rejected`), `proof_upload_url`, `verified_by`, etc.
- `CreateEvent.js` configures paid events as:
  ```js
  paymentMode: 'manual',
  amount: parseFloat(formData.price),
  currency: 'INR',
  requiresProof: true
  ```
- The function `ensureAlumniGivingItemForEventPayment` is called to bridge event payments to the Alumni Giving hub; it is wrapped in a try/catch with a warning toast.
- There is no explicit paywall gate before RSVP; the event detail page presumably shows payment instructions but this was not verified.

## 1.6 Visibility / Student Access

- **No student-visibility field** exists in the table or in the creation form.
- `CreateEvent.js` always emits `is_public: true`.
- `v_events_with_end_at` returns all events with no filter on `is_public`, `approval_status`, or `is_published`.
- `events_default_select` RLS policy allows any active tenant member to select every event.
- **Conclusion:** any authenticated tenant member can currently see every event, including pending/non-public ones, and there is no mechanism for the creator to mark an event as "open for students".

## 1.7 Gaps vs. User Requirement

| User requirement | Current state | Gap |
|------------------|---------------|-----|
| Creator can set "open for students" | No such field or UI | Add `events.open_for_students` (or `target_audience`) and form toggle |
| Students see only approved events | No DB-level filter; listing view returns all | Enforce `approval_status = 'approved'` in view and RLS; front-end listing should also filter |
| Admin approval before public | Non-admins cannot create because of P0 bug; admin-created events are auto-approved | Fix auth check and set `approval_status = 'pending'` for non-admin creators; add `reject_event` |
| Payment collection for paid events | Manual UTR proof implemented, but paywall gating not verified | Verify payment proof is required before `event_attendees` insert |
| Organizer can require RSVP approval | UI checkbox exists but is not persisted | Persist `requires_approval` in `create_event_safe` / `update_event_safe` and use it in RSVP logic |

## 1.8 Latent / Related Findings

- `events` table has both `is_approved` (boolean) and `approval_status` (enum) plus `status` (text). Multiple sources of truth.
- `is_public` is always `true` in creation form and RPC; the `is_public` field in DB is redundant unless used in listing filters.
- No `events_moderation_queue` trigger inserts a `content_approvals` row automatically. `approve_event` updates `content_approvals` only if a row already exists, otherwise it is a no-op for that table.
