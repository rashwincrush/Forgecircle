# Events Module — Logic Flow & Surface Map

**Audit scope:** Events, RSVPs, waitlist, payments, reminders, feedback, moderation, and the `allow_students` package-aware audience control.

**Evidence date:** 2026-08-08

**Main code paths audited:**

- `apps/web/src/routes/EventsRoutes.jsx`
- `apps/web/src/components/Events/CreateEvent.js`
- `apps/web/src/components/Events/EditEvent.js`
- `apps/web/src/components/Events/EventDetail.js`
- `apps/web/src/components/Events/EventsList.js`
- `apps/web/src/components/Events/EventCard.js`, `EventRow.js`, `EventCalendar.js`, `MyRegistrationsList.js`
- `apps/web/src/components/Events/EventModerationPanel.jsx`
- `apps/web/src/components/Events/EventFeedbackDashboard.js`
- `apps/web/src/components/Events/EmployerHostedEvents.jsx`
- `apps/web/src/components/Admin/ContentApproval.js`, `ContentDetailsModal.js`, `EventFeedbackReport.js`
- `apps/web/src/api/events.js`, `apps/web/src/api/payments.js`, `apps/web/src/api/adminContent.js`
- `apps/web/src/hooks/useEventData.js`, `apps/web/src/hooks/usePayments.js`
- `apps/web/src/utils/eventValidation.js`, `apps/web/src/utils/eventsStatus.js`
- `supabase/functions/send-event-reminders/index.ts`
- Live ForgeCircle DB: `events`, `event_attendees`, `event_rsvps`, `event_payment_records`, `event_payment_settings`, `event_feedback`, `event_groups`, `packages`, `tenant_entitlements`, `pg_policies`, `pg_proc`, `pg_views`, `pg_trigger`

---

## 1. Route / permission surface

| Route | Component | Permission gate (frontend) | Backend gate |
|---|---|---|---|
| `/events` | `EventsPage` → `EventsList` | `access:events` | `events_default_select` RLS / `v_events_with_end_at` |
| `/events/:id` | `EventsPage` → `EventDetail` | `access:events` | `v_events_with_end_at` + RLS |
| `/events/:id/edit` | `EventsPage` → `EditEvent` | `events:create` | `update_event_safe` RPC |
| `/events/create` | `EventsPage` → `CreateEvent` | `events:create` | `create_event_safe` RPC |
| `/events/my-registrations` | `MyRegistrationsList` | `access:events` | `event_attendees` RLS + `useMyRegistrations` filter |
| `/events/hosted` | `EmployerHostedEvents` | `access:events` | `events_default_select` RLS |
| `/admin/events/moderation` | `EventModerationPanel` | `tenant.content.moderate` | `admin_approve_event` / `admin_reject_event` RPC |
| `/admin/content` (events tab) | `ContentApproval` | `tenant.content.moderate` | `getAdminEvents` + `admin_approve_event` / `admin_reject_event` / `delete_event_safe` |
| `/events/:id/feedback-dashboard` | `EventFeedbackDashboard` | authenticated | `event_feedback` RLS / `get_event_feedback_details` |
| `/admin/events/:id/feedback` | `EventFeedbackReport` | `useDataActionGuard.canExport` | `admin_get_event_feedback_csv` |

**Key route notes:**

- `EventsRoutes.jsx` wraps the feature behind `events_enabled` feature flag (`useFeatureFlagChecker`).
- `EventsPage.jsx` re-uses `canCreateEvents = hasPermission('events:create')` for both the create route and the `isAdmin` prop passed to `EventsList` and `EventDetail`. This is a semantic leak: a user with only `events:create` is treated as an "admin" in list/detail UI (sees pending/draft events, edit buttons, approval chips).
- `/events/:id/feedback-dashboard` only checks `user` and then performs an organizer/admin check client-side after fetching the event (`EventFeedbackDashboard.js:80`).

---

## 2. DB surface (tables, views, functions, triggers)

### 2.1 Core tables

| Table | Key columns | Purpose |
|---|---|---|
| `events` | `title`, `description`, `start_date`/`end_date`, `start_at`/`end_at`, `venue`, `address`, `virtual_link`, `max_attendees`, `price`, `has_cost`, `cost`, `is_published`, `is_public`, `approval_status` (enum `pending`/`approved`/`rejected`), `requires_approval`, `allow_students`, `allow_waitlist`, `allow_volunteering`, `organizer_id`, `created_by`, `creator_id`, `user_id`, `group_id`, `tenant_id` | Canonical event master. |
| `event_attendees` | `event_id`, `user_id`, `attendance_status` (text, default `'registered'`), `is_waitlisted`, `check_in_time`, `attendee_id` (FK to `profiles.id`), `reminder_1day_sent_at`, `reminder_1hour_sent_at`, `tenant_id` | Primary registration/check-in table. |
| `event_rsvps` | `event_id`, `user_id`, `attendance_status` (text), `wants_to_volunteer` (bool), `tenant_id` | Secondary table used only for volunteer flag; has no `is_waitlisted` / reminder columns. |
| `event_payment_settings` | `event_id`, `payment_mode` (enum `'none'`/`'manual'`/`'mock'`), `amount`, `currency`, `manual_instructions`, `reference_label`, `requires_proof`, `is_refundable`, `refund_policy`, `tenant_id` | Payment configuration per event. |
| `event_payment_records` | `event_id`, `user_id`, `amount`, `currency`, `status` (enum), `proof_reference`, `proof_notes`, `proof_upload_url`, `verified_by`, `tenant_id` | User payment submissions. |
| `event_feedback` | `event_id`, `user_id`, `overall_rating`, `content_rating`, `speakers_rating`, `logistics_rating`, `venue_rating`, `communication_rating`, `worked_well`, `could_improve`, `interest_level` (enum), `future_suggestions`, `rsvp_status`, `tenant_id` | Post-event feedback. |
| `event_groups` | `event_id`, `group_id`, `created_by`, `tenant_id` | Many-to-many group linkage. |

### 2.2 Views

- `v_events_with_end_at`: exposes `events` with `computed_end_at = COALESCE(end_at, start_at)` and `allow_students`. Visibility predicate: `(current_user_is_student() = false) OR is_content_visible_to_student(allow_students, approval_status='approved', is_published)`.
- `v_my_event_rsvp`: joins `event_attendees` and `event_rsvps` for `auth.uid()`.
- `v_event_organizer`: exposes `public_profiles_view` for `COALESCE(organizer_id, created_by)`.
- `event_attendees_with_profiles`: join of `event_attendees`, `profiles`, `events`.
- `events_moderation_queue`: `events` where `requires_approval IS DISTINCT FROM false AND approval_status = 'pending'`.

### 2.3 Functions (selected)

- `create_event_safe(jsonb)` — SECURITY DEFINER; creates event, auto-approves for admin/super_admin, forces `allow_students` when package does not support student audience.
- `update_event_safe(uuid, jsonb)` — SECURITY DEFINER; updates event. Does NOT require re-approval when an approved event is edited.
- `delete_event_safe(uuid)` — SECURITY DEFINER; attempts to set `is_deleted = true, deleted_at = now()`. **These columns do not exist on `events`**, so the function will fail.
- `admin_approve_event(uuid)` / `admin_reject_event(uuid, text)` — SECURITY DEFINER; checks `profiles.role IN ('admin','super_admin')`.
- `approve_event(uuid)` — older SECURITY DEFINER that updates `content_approvals`; appears unused by current moderation UIs.
- `submit_event_payment(uuid, text, text, text)` — SECURITY DEFINER; restricts to alumni (`tenant_role = 'alumni'`) and `event_payments_enabled`.
- `verify_event_payment(uuid, text, text)` / `confirm_event_payment(uuid)` — admin payment verification/confirmation.
- `get_event_payment_info(uuid)` — returns `event_payment_settings`; also restricts to alumni.
- `send_event_reminders()` — cron RPC; iterates `event_rsvps` with `status in ('going','maybe')`.
- `notify_event_reminders_24h(uuid)` / `notify_event_cancelled()` — trigger/RPC for 24-hour and cancel notifications.
- `notify_event_approved_broadcast(uuid)` — in-app broadcast on approval; selects from `profiles` without tenant filter.
- `get_event_attendance_counts(uuid[])` — returns per-event counts, uses `events.status = 'approved'` (text column) and `LOWER(r.attendance_status) = 'going'` on `event_rsvps`.
- `request_connection_for_event(uuid)` — SECURITY DEFINER; creates `connections` row to event `created_by`.
- `is_content_visible_to_student(boolean, boolean, boolean)` — used by RLS + views.
- `is_package_supporting_student_audience()` — reads `packages.metadata->>'supports_student_audience'` from active tenant entitlement.

### 2.4 Triggers

- `trg_dispatch_event_attendees` on `event_attendees` INSERT → calls `trg_fn_dispatch_event_attendees()` (sends RSVP confirmation to attendee and "New RSVP" to organizer).
- `trg_notify_event_cancelled` on `events` UPDATE → `notify_event_cancelled()` (fires when `status` text = 'cancelled').
- `trg_dispatch_event_feedback` on `event_feedback` INSERT → `trg_fn_dispatch_event_feedback()`.

### 2.5 Edge functions / cron

- `supabase/functions/send-event-reminders/index.ts`: cron wrapper; requires `CRON_SECRET`; calls `send_event_reminders()` RPC; checks `events_enabled`, `event_rsvps_enabled`, `notifications_enabled`.

---

## 3. Persona logic flows

### 3.1 Alumni / employer event creation

1. User navigates `/events/create` (gated by `events:create`; employer, alumni with entitlement, admin).
2. `CreateEvent.js` builds `formData` with `allowStudents` default `false`, `allowWaitingList` default `true`, `priceType` default `free`.
3. `validateEventForm(formData, userRole)` runs client-side (`apps/web/src/utils/eventValidation.js`):
   - Requires title, description, date, start/end times, venue/address (in-person), virtual link (virtual), max attendees ≥ 1.
   - Paid event requires `price > 0`.
   - Date must not be in past; registration deadline must be before event date; end time after start time.
4. On submit:
   - Date/time converted from local form to UTC ISO.
   - `cost = priceType === 'free' ? '0' : price.toString()`.
   - `has_cost = priceType === 'paid'`.
   - `allow_students = showStudentAudience ? formData.allowStudents : true`, where `showStudentAudience = !['placements'].includes(tenantPlan)`.
   - `approval_status = isAdminLike ? 'approved' : 'pending'`.
   - Calls `supabase.rpc('create_event_safe', { p_event_data: eventData })`.
5. `create_event_safe` server-side:
   - Requires `events_enabled`.
   - Requires `fc_is_fully_approved` and `events.create` or admin.
   - Forces `allow_students = true` when `NOT is_package_supporting_student_audience()`.
   - Sets `is_published = true`, `is_public = true` by default.
   - Does **not** validate `start_date < end_date`, `registration_deadline < start_date`, capacity > 0, price > 0, or `max_attendees` against any existing count.
6. After creation, if paid:
   - `upsertEventPaymentSettings()` is called directly against `event_payment_settings`.
   - `ensureAlumniGivingItemForEventPayment()` bridges to Alumni Giving hub.
7. If image provided, `saveEventImage()` uploads to `event-images` bucket and then does a direct `supabase.from('events').update({ featured_image_url, featured_image_path })`.

### 3.2 Alumni / employer event edit

1. `/events/:id/edit` gated by `events:create`.
2. `EditEvent.js` loads event via `useEvent` (`v_events_with_end_at`) and payment settings via `getEventPaymentSettings(id)`.
3. `allowStudents` initialised from `data.allow_students ?? false`.
4. Submit calls `update_event_safe(id, eventData)`.
5. Server-side:
   - Allows admin, `events.create`, or `organizer_id = caller`.
   - Forces `allow_students` per package.
   - Does **not** reset `approval_status` on edit of an already-approved event.
   - Does **not** validate capacity against current `event_attendees` count.
6. Payment settings updated if paid; image uploaded via `saveEventImage()`.

### 3.3 RSVP / waitlist / volunteer flow

1. In `EventDetail.js`, `useEvent` returns `v_events_with_end_at` row.
2. `useMyRsvp` returns `v_my_event_rsvp` for `auth.uid()`.
3. `updateRsvpStatus(status)` (`EventDetail.js:528`):
   - Blocks if profile not approved, event ended.
   - Checks capacity via `getEventAttendeeCount(id)` (counts `event_attendees` with `attendance_status='going'` and `is_waitlisted=false`).
   - If at capacity and `allow_waitlist=true`, sets `is_waitlisted=true`; else blocks.
   - Inserts/upserts `event_attendees` row with `attendance_status='going'`, `is_waitlisted`.
   - Calls `upsertVolunteerRecord('going', volunteerInterest)`, which writes to `event_rsvps` with `attendance_status='going'` and `wants_to_volunteer`.
   - On cancel (`status='not_going'`), deletes `event_attendees` row and updates `event_rsvps.attendance_status='not_going'`.
4. `handleRsvp` button disabled only by `rsvpLoading`, `eventStarted`, or `(isAtCapacity && !allow_waitlist)`. It does **not** block paid-but-unpaid users; those see a "Payment Required" banner once `iAmAttendee` is true.
5. `volunteerInterest` checkbox updates `event_rsvps.wants_to_volunteer` only after an RSVP exists.
6. **Waitlist auto-promotion:** the UI claims "You will be automatically promoted if a spot opens up" but no trigger or cron promotes waitlisted attendees when another cancels.

### 3.4 Payment flow

1. `CreateEvent`/`EditEvent` set `event_payment_settings` with `payment_mode='manual'`, `requiresProof=true`, etc.
2. `EventDetail.js` uses `useEventPaymentInfo(id)` → RPC `get_event_payment_info`.
3. `get_event_payment_info` restricts to alumni (`tenant_role='alumni'`) and approved profiles.
4. User submits payment via `handlePaymentSubmit` → `submitPaymentMutation.mutateAsync` → `submit_event_payment` RPC.
5. `submit_event_payment` creates/updates `event_payment_records.status='payment_submitted'`.
6. Admin verifies via `verify_event_payment` (status → `admin_verified`) and confirms via `confirm_event_payment` (status → `confirmed`).
7. `EventDetail.js` treats `['confirmed','admin_verified']` as `paymentConfirmed`; hides "Payment Required" banner.

### 3.5 Student discover / RSVP / payment flow

1. `EventsList` fetches `getEvents({ isAdmin, ... })`, which for non-admin adds `.eq('is_published', true).eq('approval_status', 'approved')`. It does **not** add an `allow_students=true` filter, but `events_default_select` RLS enforces student visibility via `is_content_visible_to_student(...)`.
2. `useEvent` queries `v_events_with_end_at`, which uses the same predicate.
3. A student attempting a paid event sees payment UI but cannot submit because `get_event_payment_info` and `submit_event_payment` require `tenant_role='alumni'`.
4. Waitlist, volunteer, and RSVP for students follow the same `updateRsvpStatus` path — but are currently blocked at the RLS layer for `event_attendees`/`event_rsvps` (see Findings).

### 3.6 Admin moderation / analytics flow

1. `EventModerationPanel.jsx` calls `fetchPendingEvents()` → `supabase.from('events').select('*').eq('approval_status','pending')`.
2. `ContentApproval.js` calls `getAdminEvents(statusFilter)` from `api/adminContent.js` and maps rows with `content_type='event'`.
3. Approve:
   - `EventModerationPanel` calls `approveEvent(ev.id)` → `admin_approve_event`.
   - `ContentApproval` calls `approveAdminContentItem` → `admin_approve_event`.
   - `admin_approve_event` updates `events.approval_status='approved'`, `reviewed_by`, `reviewed_at`, logs `admin_actions`.
   - `EventModerationPanel` then calls `broadcastEventEmail` and `notifyEventApproved` (email to organizer).
4. Reject: `admin_reject_event` sets `approval_status='rejected'`, `rejection_reason`, logs `admin_actions`.
5. Delete: `deleteAdminContentItem` for `event` calls `delete_event_safe` (currently broken — see Findings).
6. Analytics:
   - `EmployerHostedEvents` counts all `event_rsvps` rows per event (not filtered by `attendance_status` or `is_waitlisted`).
   - `EventFeedbackDashboard` fetches `event_feedback` with `profiles` join and computes averages client-side.
   - `EventFeedbackReport` calls `admin_get_event_feedback_csv` for export.
   - `get_event_attendance_counts` is available as an RPC but uses legacy `events.status` and `event_rsvps`.

---

## 4. `allow_students` package-aware visibility — what is wired correctly

| Layer | Implementation | Status |
|---|---|---|
| Package metadata | `packages.metadata->>'supports_student_audience'`: `alumni_connect=true`, `complete_campus=true`, `placements=false` | Correct |
| Backend guard | `create_event_safe` / `update_event_safe` force `allow_students=true` when `NOT is_package_supporting_student_audience()` | Correct |
| RLS / views | `events_default_select` and `v_events_with_end_at` call `is_content_visible_to_student(allow_students, approval_status='approved', is_published)` for students | Correct |
| Admin badges | `ContentApproval.js` and `ContentDetailsModal.js` render `allow_students` as "Students allowed" / "Alumni only" | Correct |
| Create/Edit form | `CreateEvent.js:31` and `EditEvent.js` hide toggle for `placements`; otherwise pass `allow_students` | Partially correct (see Findings) |

The verified package values mean that, at the DB layer, the Events module is aligned with the requirement that `placements` always sees `allow_students=true` and `alumni_connect`/`complete_campus` can toggle it.
