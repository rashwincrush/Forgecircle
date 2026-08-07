# Events Module — Workflow Fix Handoff

This file translates the workflow reality gaps into a fix plan. It is intended to be consumed in Fix Mode. It builds on `../event_logic_flow_audit_2026-08-08/part3_events_risk_handoff.md` but adds the notification, cron, email, and UX fixes needed to make the end-to-end workflow coherent.

---

## 1. Design principles for the fix

1. **Stop using attendee client to send emails.** Email side effects must be server-side (DB trigger or service-role edge function) so the sender does not need `tenant.messaging` permission.
2. **Single source of truth for notifications.** Use `dispatch_notification` with `notification_type_registry` entries. Do not insert `notifications` rows directly in cron/functions unless absolutely necessary.
3. **RSVP and payment must be one atomic transaction.** Create a single RPC that inserts `event_attendees`, `event_rsvps`, and `event_payment_records` together.
4. **Waitlist must be a real queue.** Auto-promote on cancellation or capacity increase; show correct status to users.
5. **Soft-delete events.** Add `is_deleted`/`deleted_at` and a cleanup routine.
6. **Re-approval on edit.** Reset `approval_status='pending'` when a non-admin edits an approved event.
7. **Tenant-scoped, audience-scoped broadcasts and reminders.** Never select across tenants; respect `allow_students`.

---

## 2. Phase A — Unblock self-service (P0)

### 2.1 Fix `event_attendees` and `event_rsvps` RLS

Replace the blanket `tenant.members.manage` policies with event/user-scoped policies:

- `SELECT`: active tenant member.
- `INSERT`: `auth.uid() = user_id` AND the event is visible to this user (`allow_students` for students, `is_published`/`approval_status` for all) OR admin/owner.
- `UPDATE`: own row or admin/owner.
- `DELETE`: own row or admin/owner.

### 2.2 Fix `event_payment_settings` RLS

- `SELECT/INSERT/UPDATE/DELETE`: admin, event organizer (`organizer_id` or `created_by`), or `events.manage` permission.

### 2.3 Fix `event_feedback` RLS and frontend path

- `SELECT`: own row, event owner, admin.
- `INSERT/UPDATE`: own row, admin.
- Change `api/events.js` `submitEventFeedback` to call the DB `submit_event_feedback` RPC instead of direct table insert.
- Update `EventDetail.js` to use the RPC.

### 2.4 Create an atomic `upsert_event_rsvp` RPC

Replace the two separate `supabase.from(...).upsert()` calls in `EventDetail.js` with a single RPC:

```
upsert_event_rsvp(
  p_event_id,
  p_attendance_status,
  p_wants_to_volunteer,
  p_is_waitlisted,
  p_payment_record_id  -- optional, to couple payment and RSVP
)
```

This function should:
- Verify event visibility to caller.
- Check capacity and waitlist rules.
- Insert/update `event_attendees` and `event_rsvps` in one transaction.
- If `p_payment_record_id` is provided, verify the payment is confirmed before allowing `attendance_status='going'`.
- Trigger `dispatch_notification('event_rsvp', ...)`.

### 2.5 Add waitlist auto-promotion

- Create a function `promote_waitlisted_attendees(p_event_id)` and call it:
  - On `event_attendees` DELETE where `attendance_status='going'` and `is_waitlisted=false`.
  - On `UPDATE events SET max_attendees` where the new max is greater than the old.
- The function finds the oldest `is_waitlisted=true` row and sets `is_waitlisted=false`, then sends a promotion notification.

---

## 3. Phase B — Event lifecycle and moderation consistency (P1)

### 3.1 Soft delete and cleanup

- Add `events.is_deleted` (boolean, default false) and `events.deleted_at` (timestamptz).
- Rewrite `delete_event_safe` to set these flags and cascade to `event_attendees`, `event_rsvps`, `event_payment_settings`, `event_payment_records`, `event_feedback`, `event_groups`.
- Add `WHERE NOT is_deleted` to `v_events_with_end_at`, `events_moderation_queue`, and all list queries.
- Update `ContentApproval` to use `delete_event_safe` and show a spinner/result.

### 3.2 Cancel event workflow

- Add `events.status` enum or use `approval_status='rejected'` with `is_published=false` for cancellation.
- Add a "Cancel Event" button in `EventDetail.js` and `EditEvent.js` for organizer/admin.
- On cancel, set `is_published=false` and send `events_cancelled` to all attendees via `dispatch_notification('event_cancelled', ...)` (add to registry).

### 3.3 Re-approval on edit

- In `update_event_safe`, if the caller is not admin and the event is currently `approved`, reset `approval_status='pending'` and `is_published=false`.
- Send `events_updated` notification to admin queue (add to registry and use `event_created` registry for now, or create `event_updated`).

### 3.4 Unify moderation side effects

- Move `notifyEventApproved`, `notifyEventRejected`, and `broadcastEventEmail` logic into `admin_approve_event` and `admin_reject_event` RPCs (or into a new `moderate_event` RPC).
- Make `ContentApproval.js` and `EventModerationPanel.jsx` call the same moderation RPC.
- `approve` side effects: set `approval_status='approved'`, `is_published=true`, log `admin_actions`, send `events_approved` to organizer, send in-app `event_published` to allowed audience, optionally queue `event_broadcast` email.
- `reject` side effects: set `approval_status='rejected'`, `is_published=false`, log `admin_actions`, send `events_rejected` to organizer with reason.

### 3.5 Event submit confirmation

- On `create_event_safe`, after insert:
  - Send `events_created_confirmation` email to organizer.
  - Send `events_admin_new_pending` email and in-app notification to all tenant admins/moderators with `tenant.content.moderate`.

---

## 4. Phase C — Notifications, reminders, and email (P1)

### 4.1 Fix the notification registry

Add or correct types:

- `event_rsvp` → channels `in_app, email`, template `events_rsvp_confirmation`.
- `event_feedback` → channels `in_app, email`, template `event_feedback_submitted`.
- `event_cancelled` → channels `in_app, email`, template `events_cancelled`.
- `event_updated` → channels `in_app, email`, template `events_updated`.
- `event_reminder` already exists, but verify it uses `events_reminder`.

### 4.2 Move email side effects server-side

- Remove `confirmEventRsvp` and `notifyEventFeedbackSubmitted` calls from `EventDetail.js`.
- `trg_fn_dispatch_event_attendees` should call `dispatch_notification('event_rsvp', ...)` once `event_rsvp` is in the registry.
- `trg_fn_dispatch_event_feedback` should call `dispatch_notification('event_feedback', ...)` once `event_feedback` is in the registry.
- Ensure `dispatch_notification` with these types queues `email_queue` for the configured templates.

### 4.3 Fix reminder cron

- Replace the broken `send_event_reminders()` SQL with a new function that:
  - Iterates `events` in the tenant of the caller (or all tenants if cron, but one at a time) where `start_date` is in the 24h or 1h window, `is_published=true`, `approval_status='approved'`.
  - Uses `event_attendees` (not `event_rsvps`) where `is_waitlisted=false` and `attendance_status NOT IN ('cancelled','no_show')`.
  - Uses `dispatch_notification('event_reminder', recipient_id, ...)` for each attendee.
  - Updates `event_attendees.reminder_1day_sent_at` / `reminder_1hour_sent_at`.
  - Respects `allow_students` for students.
- The edge function `send-event-reminders` should call the new RPC.

### 4.4 Fix event broadcast

- `send-event-broadcast` edge function:
  - Filter recipients by active tenant membership, not `profiles.tenant_id`.
  - If `allow_students=false`, exclude students.
  - Exclude blocked/unapproved users.
  - Use the web app origin for `event_url` (e.g., from `WEB_APP_URL` env or `req.headers.get('origin')`), not `supabaseUrl` mangling.
  - Only allow broadcast for `approval_status='approved'` and `is_published=true`.

### 4.5 Fix `admin_get_event_feedback_csv`

- Change query to use real columns: `overall_rating`, `comments` / `comment`, `created_at`.
- Use `dispatch_notification` if feedback CSV export needs an audit log.

---

## 5. Phase D — Paid events and student audience (P1/P2)

### 5.1 Decide the paid-student policy

Two options:

**Option A: Students can attend paid events in `complete_campus`**
- Change `get_event_payment_info` and `submit_event_payment` to allow `tenant_role` in `('alumni','student')` when `allow_students=true`.
- UI remains the same.

**Option B: Paid events are alumni-only by design**
- Hide payment UI and block paid-student RSVP in `EventDetail.js`.
- Show a "This paid event is for alumni" badge.

Pick one before implementation. Do not leave the current contradictory state.

### 5.2 Couple payment and attendance

- `submit_event_payment` should:
  - Verify the user has an `event_attendees` row (or create one) with `attendance_status='registered'`.
  - If the event is at capacity and `allow_waitlist=true`, the user must be waitlisted before paying.
- `confirm_event_payment` should:
  - Verify the payment record.
  - If not already an attendee, insert `event_attendees` with `attendance_status='going'`.
  - If the attendee is waitlisted and a spot is available, promote them.

### 5.3 Package-aware UI

- Replace frontend `!['placements'].includes(tenantPlan)` with a call to `is_package_supporting_student_audience()` or a `tenantConfig` flag.
- Show `allow_students` badge on `EventCard` and `EventDetail`.

---

## 6. Phase E — Privacy and cross-tenant hardening (P1)

### 6.1 `event_attendees` RLS tenant enforcement

- Ensure `event_attendees` SELECT can only see rows where the linked `events.tenant_id` matches the user's current tenant.
- Same for `event_rsvps`, `event_payment_records`, `event_feedback`.

### 6.2 `event_payment_records` and `event_feedback` RLS

- `SELECT`: own row, event owner, admin.
- `INSERT/UPDATE`: own row (via RPC) or admin.

### 6.3 `request_connection_for_event`

- Verify `events.tenant_id = current_tenant_id()`.
- Verify event visibility to caller.
- Verify caller and organizer are not blocked.

---

## 7. Verification scenarios (workflow-level)

### Organizer flow

- [ ] Alumni with `events:create` creates an event and receives `events_created_confirmation` email.
- [ ] Admin receives `events_admin_new_pending` email + in-app notification.
- [ ] Admin approves from `/admin/content`; organizer gets `events_approved` and tenant gets in-app `event_published`.
- [ ] Organizer edits an approved event; it goes back to pending.
- [ ] Organizer cancels an approved event; attendees get `events_cancelled`.
- [ ] Organizer deletes an event; it disappears from all lists and related data is cleaned.

### Attendee flow

- [ ] Student in `complete_campus` sees only `allow_students=true` events with a badge.
- [ ] Alumni sees all approved events with a student-audience badge.
- [ ] User RSVPs to a free event; receives `events_rsvp_confirmation` email (sent server-side) and in-app `event_rsvp`.
- [ ] User RSVPs to a full event and joins waitlist; in-app message says "You are on the waitlist".
- [ ] Waitlisted user is promoted when another user cancels; receives promotion email.
- [ ] User receives 24h and 1h reminders.
- [ ] User submits feedback after the event; organizer receives `event_feedback_submitted` email.

### Paid event flow

- [ ] Organizer (employer) can set payment settings.
- [ ] Alumni RSVPs to paid event, sees "Payment Required", submits proof, gets `events_rsvp_confirmation`.
- [ ] Admin verifies and confirms payment; attendee is marked `going` (not waitlisted).
- [ ] If paid student events are allowed, a student in `complete_campus` can pay.
- [ ] If paid student events are not allowed, student sees a clear message and cannot pay.

### Admin flow

- [ ] Moderation queues have identical approve/reject/delete side effects.
- [ ] Feedback CSV export works.
- [ ] Attendee counts match reality.
- [ ] Broadcast email respects `allow_students`.

---

## 8. Rollback and staging notes

- **RLS changes:** Apply in a single migration; keep the old policy definitions in a comment for the first deploy. Test with an alumni and a student user before archiving.
- **Soft delete:** Add columns first, backfill, then update views. Do not drop old `DELETE` policy until the new `is_deleted` flow is verified.
- **Notification registry:** Add new types before changing triggers; old triggers will continue to fall back to in-app-only until the registry is updated.
- **RPC changes:** Add new `upsert_event_rsvp` and `confirm_event_payment` functions; do not drop old code until the frontend is switched over.
- **Cron:** Test `send-event-reminders` with a mock trigger before enabling the real cron schedule.
- **Broadcast:** Update `event_url` generation and `allow_students` filter in the edge function only; no DB migration needed.

---

## 9. Migration sequence

Following `AGENTS.md` Migration Workflow:

1. `20260808_02_events_rls_self_service.sql` — fix `event_attendees`, `event_rsvps`, `event_payment_settings`, `event_feedback` policies.
2. `20260808_03_events_add_soft_delete.sql` — add `is_deleted`/`deleted_at`, rewrite `delete_event_safe`.
3. `20260808_04_events_atomic_rsvp.sql` — create `upsert_event_rsvp` and waitlist promotion function.
4. `20260808_05_events_notification_registry.sql` — add `event_rsvp`, `event_feedback`, `event_cancelled`, `event_updated` to `notification_type_registry`; update triggers to use `dispatch_notification`.
5. `20260808_06_events_reminder_fix.sql` — rewrite `send_event_reminders` to use `event_attendees` and `dispatch_notification`.
6. `20260808_07_events_payment_coupling.sql` — update `submit_event_payment` and `confirm_event_payment` to couple with `event_attendees`.
7. `20260808_08_events_reapproval_edit.sql` — update `update_event_safe` to reset `approval_status` on non-admin edit of approved event.

---

## 10. Deliverables

- `apps/reports/event_workflow_audit_2026-08-08/part1_workflow_map.md`
- `apps/reports/event_workflow_audit_2026-08-08/part2_workflow_reality_gaps.md`
- `apps/reports/event_workflow_audit_2026-08-08/part3_workflow_fix_handoff.md`

These are discovery-only handoff artifacts. No source files were modified.
