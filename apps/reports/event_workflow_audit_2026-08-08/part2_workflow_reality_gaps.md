# Events Module — Workflow Reality Gaps

This file lists the specific points where the assumed workflow diverges from the actual system behavior. Each item is written from the WorkflowRealityChecker lens: "What does the user expect, what does the system do, and what is the consequence?"

---

## Actor: Event organizer (alumni / employer)

### WKF-1. "I submitted my event" — no confirmation

- **Assumption:** After clicking "Create Event", the organizer receives a confirmation that the event is submitted and pending review.
- **Reality:**
  - `CreateEvent.js` calls `create_event_safe`. On success, it shows a toast and navigates to `/events`.
  - No email is sent (no code uses `events_created_confirmation`).
  - No in-app notification is sent.
  - No admin is notified that a new event needs review (no code uses `events_admin_new_pending`).
- **Consequence:** Organizer is unsure whether the event was saved. Admin has to manually check the queue.
- **Severity:** P1.

### WKF-2. "I can set up payments for my event" — blocked if not admin

- **Assumption:** An organizer with `events:create` can create a paid event and configure payment instructions.
- **Reality:**
  - `upsertEventPaymentSettings` in `CreateEvent.js` and `EditEvent.js` does a direct `supabase.from('event_payment_settings').upsert(...)`.
  - `event_payment_settings` RLS `INSERT/UPDATE` requires `tenant.members.manage`.
  - `tenant.members.manage` is assigned only to `institute_admin` / `institute_owner` (per `role_permissions`).
- **Consequence:** Employer/alumni organizer cannot save payment settings. Paid event creation is effectively admin-only.
- **Severity:** P0.

### WKF-3. "My event was approved" — only if admin used the right queue

- **Assumption:** Organizer receives an approval email whenever an admin approves the event.
- **Reality:**
  - `notifyEventApproved` is called only in `EventModerationPanel.jsx`.
  - `ContentApproval.js` calls `approveAdminContentItem` → `admin_approve_event` but does not call `notifyEventApproved` or `broadcastEventEmail`.
- **Consequence:** Approval from the unified content queue does not notify the organizer or the tenant.
- **Severity:** P1.

### WKF-4. "My event was rejected with a reason" — only from one queue

- **Assumption:** Organizer receives a rejection email with the reason.
- **Reality:**
  - `notifyEventRejected` is called only in `EventModerationPanel.jsx`.
  - `ContentApproval.js` does not call it.
- **Consequence:** Rejection from `ContentApproval` is silent to the organizer.
- **Severity:** P1.

### WKF-5. "I edited my approved event, it will be re-reviewed" — no re-review

- **Assumption:** Editing an approved event puts it back into pending for moderation.
- **Reality:**
  - `update_event_safe` does not reset `approval_status`.
  - No `events_updated` email is sent.
  - No `event_updated` in-app notification is sent.
- **Consequence:** A public event can be silently modified (title, venue, `allow_students`, price, capacity, date).
- **Severity:** P1.

### WKF-6. "I can delete my event" — delete fails

- **Assumption:** Organizer or admin can delete an event.
- **Reality:**
  - `delete_event_safe` tries to set `events.is_deleted = true, deleted_at = now()`.
  - `events` does not have these columns.
- **Consequence:** Delete button errors; the event remains in the system.
- **Severity:** P0.

### WKF-7. "I can cancel my event and notify attendees" — no cancel UI

- **Assumption:** Organizer/admin can cancel and attendees are notified.
- **Reality:**
  - No "Cancel" button or action in `EventDetail.js` or `EditEvent.js`.
  - `notify_event_cancelled` trigger exists but fires only on `events.status = 'cancelled'`.
  - `events.status` is a legacy text column not set by create/edit.
  - `events_cancelled` template is never used.
- **Consequence:** Cancellations are not a first-class workflow.
- **Severity:** P1.

### WKF-8. "My hosted events analytics are accurate" — inflated counts

- **Assumption:** Host sees a reliable RSVP count.
- **Reality:**
  - `EmployerHostedEvents` counts every `event_rsvps` row for the event.
  - It does not filter by `attendance_status` or exclude `not_going` / waitlisted.
  - `get_event_attendance_counts` uses `events.status = 'approved'` (wrong column).
- **Consequence:** Hosts see inflated or zero RSVP counts.
- **Severity:** P2.

---

## Actor: Attendee (alumni / employer / student)

### WKF-9. "I can RSVP" — RLS blocks normal users

- **Assumption:** Any approved tenant member can click "I'm going".
- **Reality:**
  - `event_attendees` and `event_rsvps` `INSERT` policies require `tenant.members.manage`.
  - Only admins can insert.
- **Consequence:** Self-service RSVP is broken for alumni, employer, student, placement officer.
- **Severity:** P0.

### WKF-10. "I got an RSVP confirmation email" — email fails for non-admin

- **Assumption:** After RSVP, the user gets an email confirmation.
- **Reality:**
  - `EventDetail.js:488` calls `confirmEventRsvp`.
  - `confirmEventRsvp` → `sendTemplatedEmail` → `send-templated-email` edge function.
  - The edge function requires `PERMISSIONS.tenant.messaging` or `PERMISSIONS.platform.emailTemplated`.
  - Attendees do not have these permissions.
- **Consequence:** RSVP confirmation email is silently rejected (403) for all non-admin attendees.
- **Severity:** P1.

### WKF-11. "I'm on the waitlist" — system says "You are attending"

- **Assumption:** Waitlisted users get a waitlist confirmation and a clear status.
- **Reality:**
  - `trg_fn_dispatch_event_attendees` sends `p_type := 'event_rsvp'` with title `RSVP confirmed` and message `You are attending ...`.
  - It does not check `new.is_waitlisted`.
- **Consequence:** Waitlisted users may believe they have a guaranteed spot.
- **Severity:** P2.

### WKF-12. "I'll be auto-promoted if a spot opens" — no promotion logic

- **Assumption:** When another attendee cancels, the next waitlisted person is promoted.
- **Reality:**
  - No trigger, function, or cron promotes waitlisted rows.
  - `deleteEventAttendee` deletes the row and updates `event_rsvps` to `not_going`.
  - No code flips `is_waitlisted` from `true` to `false`.
- **Consequence:** Users wait indefinitely; capacity is not back-filled.
- **Severity:** P1.

### WKF-13. "I found an event I want to attend" — might be unapproved

- **Assumption:** The events list and event detail only show approved, published events.
- **Reality:**
  - `EventsList` filters `is_published` and `approval_status='approved'`.
  - `v_events_with_end_at` (used by `useEvent`) does not filter by `is_published` / `approval_status` for non-students.
  - A user with an event URL can view a pending or rejected event.
- **Consequence:** Alumni can see unmoderated content.
- **Severity:** P1.

### WKF-14. "This event is for alumni only / open to students" — no public badge

- **Assumption:** Event card and detail show a clear student-audience badge.
- **Reality:**
  - `ContentApproval` and `ContentDetailsModal` show the badge.
  - `EventCard.js` and `EventDetail.js` do not render `allow_students`.
- **Consequence:** Students may click into an alumni-only event and only discover the restriction at RSVP/payment.
- **Severity:** P3.

---

## Actor: Student in `complete_campus`

### WKF-15. "I can see and pay for student-allowed paid events" — payment rejects students

- **Assumption:** A paid event with `allow_students=true` is reachable for students.
- **Reality:**
  - `get_event_payment_info` and `submit_event_payment` require `tenant_role = 'alumni'`.
  - The UI shows the payment panel because `isPaidEvent` is based on `event.price > 0`.
- **Consequence:** Students see payment UI but cannot complete payment.
- **Severity:** P0/P1.

### WKF-16. "I can discover student-allowed events" — visibility is correct at DB layer

- **Assumption:** Students see only `allow_students=true` events.
- **Reality:**
  - `events_default_select` RLS and `v_events_with_end_at` enforce `is_content_visible_to_student(...)`.
  - This part works.
- **Consequence:** None, but the public badge is missing (WKF-14).
- **Severity:** P3.

---

## Actor: Admin / moderator

### WKF-17. "Approving from any moderation queue has the same effect" — side effects differ

- **Assumption:** Approve/reject from `/admin/events/moderation` and `/admin/content` produce the same notifications and state.
- **Reality:**
  - `EventModerationPanel` sends `events_approved`/`events_rejected` and broadcast.
  - `ContentApproval` only calls `admin_approve_event` / `admin_reject_event`.
- **Consequence:** Moderation behavior is inconsistent.
- **Severity:** P1.

### WKF-18. "I can delete an event from the moderation queue" — delete is broken

- **Assumption:** Delete removes the event and related data.
- **Reality:**
  - `ContentApproval.js` → `deleteAdminContentItem` → `delete_event_safe`.
  - `delete_event_safe` fails because `is_deleted` / `deleted_at` columns do not exist.
- **Consequence:** Admin cannot delete events.
- **Severity:** P0.

### WKF-19. "I can export feedback to CSV" — export fails

- **Assumption:** Admin/organizer can download a feedback CSV.
- **Reality:**
  - `admin_get_event_feedback_csv` selects `ef.rating` and `ef.feedback_text`.
  - `event_feedback` columns are `overall_rating`, `content_rating`, etc. and `comments` / `comment`, not `rating` or `feedback_text`.
- **Consequence:** CSV export raises a column error.
- **Severity:** P1.

### WKF-20. "I can see who attended and who volunteered" — counts are wrong

- **Assumption:** Analytics show accurate attendance and volunteer numbers.
- **Reality:**
  - `get_event_attendance_counts` uses `events.status = 'approved'` (wrong column) and `event_rsvps`.
  - It does not exclude waitlisted or cancelled rows.
- **Consequence:** Admin/host sees unreliable numbers.
- **Severity:** P1/P2.

---

## Actor: Payment admin

### WKF-21. "Verifying a payment confirms the attendee" — status is decoupled

- **Assumption:** When admin verifies and confirms a payment, the user is marked as attending and, if waitlisted, promoted.
- **Reality:**
  - `verify_event_payment` and `confirm_event_payment` only update `event_payment_records.status`.
  - They do not create or update an `event_attendees` row.
  - They do not promote waitlisted users.
- **Consequence:** A paid user may still be waitlisted or not registered.
- **Severity:** P2.

### WKF-22. "Payment records are private" — visible to all tenant members

- **Assumption:** Only the payer, event owner, and admin can see a payment record.
- **Reality:**
  - `event_payment_records` SELECT RLS only requires active tenant membership.
- **Consequence:** Any tenant member can read payment records for any event.
- **Severity:** P1.

---

## Actor: System (cron, notifications)

### WKF-23. "24h and 1h reminders go out" — cron fails

- **Assumption:** A cron sends reminders to registered users.
- **Reality:**
  - `send_event_reminders` SQL uses `event_rsvps.status` (does not exist).
  - The function errors and no notifications are created.
- **Consequence:** Users receive no reminders.
- **Severity:** P1.

### WKF-24. "Reminders are tenant-scoped and audience-aware" — cross-tenant and unfiltered

- **Assumption:** Reminders only go to the right tenant and respect `allow_students`.
- **Reality:**
  - `send_event_reminders` selects all `events` with `start_date` in the window, across all tenants.
  - It queries `event_rsvps` for all matching events.
  - No `allow_students` filter.
- **Consequence:** If the function is fixed without tenant/audience filters, users get cross-tenant reminders.
- **Severity:** P1.

### WKF-25. "In-app notifications have type and module set" — direct inserts are partial

- **Assumption:** Notifications created by the cron are consistent with the registry.
- **Reality:**
  - `send_event_reminders` inserts `notifications(type, module, title, message, recipient_id, metadata)` without `tenant_id`, `type_enum`, `sender_id`, etc.
  - `tenant_id` has a default of `current_tenant_id()`; in a cron context this is null, causing a NOT NULL violation.
- **Consequence:** Reminder notifications cannot be inserted even if the rest of the query is fixed.
- **Severity:** P1.

### WKF-26. "Event broadcast respects the student audience" — it does not

- **Assumption:** Broadcasting an event to the tenant only reaches the allowed audience.
- **Reality:**
  - `send-event-broadcast` edge function selects all `profiles` where `tenant_id = event.tenant_id` and `email IS NOT NULL`.
  - It does not filter by `allow_students`.
  - The generated `event_url` uses `supabaseUrl.replace('.supabase.co', '')`, which is likely an invalid web URL.
- **Consequence:** Students may receive email about alumni-only events; link may not work.
- **Severity:** P1/P2.

---

## Actor: Cross-tenant / security

### WKF-27. "I can only see my own tenant's events and attendees" — attendee table leaks

- **Assumption:** A tenant member cannot enumerate attendees of events in other tenants.
- **Reality:**
  - `event_attendees` SELECT RLS only requires active tenant membership (any tenant).
  - A user who belongs to tenant A can, in theory, query `event_attendees` for events in tenant B if they know the event ID (RLS does not join `events` to enforce `event_attendees.tenant_id = events.tenant_id` and user tenant).
- **Consequence:** Cross-tenant attendee enumeration is possible.
- **Severity:** P1.

### WKF-28. "Connection requests to event organizers stay in the right tenant" — cross-tenant

- **Assumption:** A user can request a connection with an event organizer in the same tenant.
- **Reality:**
  - `request_connection_for_event` does not verify `events.tenant_id = current_tenant_id()`.
  - It creates a `connections` row using `current_tenant_id()` for `tenant_id`, but the organizer may be in a different tenant.
- **Consequence:** Cross-tenant connection records can be created.
- **Severity:** P2.

---

## Summary: top workflow reality breaks

| Rank | Break | Actors hurt | Severity |
|---|---|---|---|
| 1 | Self-service RSVP/registration is RLS-blocked | All non-admin attendees | P0 |
| 2 | Event delete fails | Organizer, admin | P0 |
| 3 | Paid event setup blocked for non-admin | Organizer | P0 |
| 4 | Payment gate rejects students | Students in `complete_campus` | P0/P1 |
| 5 | Moderation queues have different side effects | Organizer, admin | P1 |
| 6 | No event re-review on edit | All users | P1 |
| 7 | Reminder cron is broken | All registrants | P1 |
| 8 | Waitlist is a dead end with misleading copy | Waitlisted users | P1 |
| 9 | RSVP/feedback emails sent from attendee client fail | Attendees, organizers | P1 |
| 10 | Broadcast email does not respect `allow_students` | Students, alumni | P1 |
