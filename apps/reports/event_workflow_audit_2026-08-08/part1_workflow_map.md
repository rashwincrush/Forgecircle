# Events Module — Workflow Map (Assumed vs. Actual)

**Audit lens:** WorkflowRealityChecker — does the product's assumed event workflow match how the system actually behaves?

**Scope:** Create → approve → publish → discover → RSVP/pay → attend → feedback, plus moderation, reminders, cancellations, and notifications.

**Date:** 2026-08-08

**Companion report:** `../event_logic_flow_audit_2026-08-08/` (logic-flow and forensic findings).

---

## 1. Feature-flag and notification scaffolding

### 1.1 Feature flags used by Events

| Flag | Where checked | Purpose |
|---|---|---|
| `events_enabled` | `EventsRoutes.jsx`, `send-event-reminders` edge, `create_event_safe`, `update_event_safe` | Master kill switch for the events module. |
| `event_payments_enabled` | `CreateEvent.js`, `EditEvent.js`, `EventDetail.js`, `get_event_payment_info`, `submit_event_payment` | Enable paid event flow. |
| `event_rsvps_enabled` | `send-event-reminders` edge | Enable reminder cron. |
| `notifications_enabled` | `send-event-reminders` edge | Master notifications switch. |

### 1.2 Notification type registry (event-related)

| Type | Default channels | Email template key | Active | Used by |
|---|---|---|---|---|
| `event` | in_app | null | true | Trigger `trg_fn_dispatch_event_attendees` (organizer "New RSVP") |
| `event_created` | in_app, email | `events_admin_new_pending` | true | **Dead — not triggered** |
| `event_published` | in_app, email | `events_approved` | true | **Dead — not triggered** |
| `event_reminder` | in_app, email | `events_reminder` | true | **Dead — cron does not use `dispatch_notification`** |
| `event_updated` | in_app, email | `events_updated` | true | **Dead — not triggered on edit** |

`event_rsvp`, `event_feedback`, `event_cancelled` are **not in `notification_type_registry`**, so they fall back to in-app-only with no email.

### 1.3 Email templates in `email_templates` table

| Template key | Active | Sent by current code? | Path |
|---|---|---|---|
| `events_created_confirmation` | true | No | — |
| `events_admin_new_pending` | true | No | — |
| `events_approved` | true | Yes (`EventModerationPanel` → `notifyEventApproved`) | `apps/web/src/utils/emailService.js:290` |
| `events_rejected` | true | Yes (`EventModerationPanel` → `notifyEventRejected`) | `apps/web/src/utils/emailService.js:311` |
| `events_rsvp_confirmation` | true | Yes, but from attendee client (`EventDetail.js:488` → `confirmEventRsvp`) | `apps/web/src/utils/emailService.js:330` |
| `events_reminder` | true | No | — |
| `events_updated` | true | No | — |
| `events_cancelled` | true | No | — |
| `event_feedback_submitted` | true | Yes, but from attendee client (`EventDetail.js:728` → `notifyEventFeedbackSubmitted`) | `apps/web/src/utils/emailService.js:356` |
| `event_broadcast` | true | Yes (`EventModerationPanel` → `broadcastEventEmail` → `send-event-broadcast` edge) | `apps/web/src/utils/emailService.js:102` |

---

## 2. Workflow: event creation and moderation

### 2.1 Assumed flow

```
Organizer fills form → submits → "submitted" email to organizer
                        → admin notification (email + in-app) → admin reviews
                        → approve → "approved" email to organizer + broadcast to tenant
                        → reject → "rejected" email to organizer with reason
                        → edit (if pending) → back in queue
```

### 2.2 Actual flow

1. **Submit** — `CreateEvent.js` calls `create_event_safe`.
   - Email to organizer: **not sent**.
   - Admin notification: **not sent**.
   - In-app notification: **not sent**.

2. **Admin review** — Two UIs: `/admin/events/moderation` and `/admin/content`.

3. **Approve from `EventModerationPanel`**:
   - `admin_approve_event` updates DB.
   - `notifyEventApproved` sends `events_approved` to organizer.
   - `broadcastEventEmail` sends `event_broadcast` to all `profiles` with `tenant_id = event.tenant_id`.
   - No in-app `event_published` notification.
   - **Approve from `ContentApproval` (`approveAdminContentItem`)**: only updates DB.

4. **Reject from `EventModerationPanel`**:
   - `admin_reject_event` updates DB.
   - `notifyEventRejected` sends `events_rejected` to organizer.
   - **Reject from `ContentApproval`**: only updates DB.

5. **Edit while pending** — works, but no new admin notification or `events_updated`.

6. **Edit while approved** — works, but `update_event_safe` does not reset approval status. No re-moderation.

### 2.3 Key workflow reality gaps

| Assumed | Actual | User pain |
|---|---|---|
| Organizer gets immediate confirmation after submit | No email, no in-app | "Did my event go through?" |
| Admin is notified a new event needs review | No email, no in-app | Events sit unreviewed |
| Approval triggers in-app + email broadcast | Only email; not from `ContentApproval` | In-app bell users miss event |
| Rejection includes a reason | Yes, but only from `EventModerationPanel` | Organizer may not know why |
| Editing an approved event triggers re-review | Event stays approved | Moderated content can be silently altered |

---

## 3. Workflow: discover and register

### 3.1 Assumed flow

```
User visits /events → sees approved public events → clicks card
→ sees event detail, audience badge, capacity
→ clicks "I'm going" or "Join waitlist"
→ receives RSVP confirmation email + in-app notification
→ sees countdown / reminders
→ attends
```

### 3.2 Actual flow

1. **Discovery** — `EventsList` filters `is_published` and `approval_status='approved'`. No `allow_students` badge.
2. **Event detail** — `v_events_with_end_at` does not filter by `is_published` or `approval_status` for alumni. URL can load pending/rejected events. No student-audience badge.
3. **RSVP click** — `updateRsvpStatus` checks capacity and inserts `event_attendees` + `event_rsvps` in two separate calls.
4. **RLS reality** — `event_attendees` / `event_rsvps` `INSERT/UPDATE/DELETE` require `tenant.members.manage`. Only institute admin/owner can insert.
5. **RSVP confirmation email** — `EventDetail.js` calls `confirmEventRsvp`, which calls `send-templated-email` edge function. That edge function requires `tenant.messaging` permission. Attendee does not have it. Email fails.
6. **In-app RSVP notification** — `trg_fn_dispatch_event_attendees` fires. `event_rsvp` is not in registry, so in-app-only and no email. It tells waitlisted users "You are attending".

### 3.3 Key workflow reality gaps

| Assumed | Actual | User pain |
|---|---|---|
| Any approved user can RSVP | RLS blocks non-admin users | "RSVP button does nothing" |
| RSVP confirmation email arrives | Attendee lacks `send-templated-email` permission | No confirmation |
| Waitlisted user is told they are on the waitlist | In-app says "You are attending" | User travels to event they cannot attend |
| Waitlist auto-promotes | No promotion logic | Users wait forever |
| Paid user pays, then is confirmed | Payment is gated to `alumni`; RSVP does not check payment | Students cannot pay; users can RSVP without paying |

---

## 4. Workflow: paid events

### 4.1 Assumed flow

```
Organizer creates paid event → sets amount, instructions
User RSVPs → sees "Payment Required" banner → submits proof
Admin verifies proof → admin confirms payment
User receives confirmation → attendance is confirmed
```

### 4.2 Actual flow

1. **Create paid event** — `CreateEvent.js` calls `create_event_safe`, then `upsertEventPaymentSettings`. Direct `event_payment_settings.upsert` is RLS-blocked for non-admin organizers.
2. **Attendee sees payment UI** — `get_event_payment_info` requires `tenant_role='alumni'`. Students see payment UI but cannot retrieve settings or submit.
3. **Attendee submits payment** — `submit_event_payment` requires `tenant_role='alumni'`, does not verify RSVP, capacity, or waitlist.
4. **Admin verifies/confirms payment** — `verify_event_payment` / `confirm_event_payment` flip record status but do not update `event_attendees` or waitlist.
5. **Attendee sees confirmation** — `EventDetail.js` checks payment status, but `iAmAttendee` may already be true from an unpaid RSVP.

### 4.3 Key workflow reality gaps

| Assumed | Actual | User pain |
|---|---|---|
| Organizer can set payment | RLS blocks | Paid event creation fails for primary creators |
| Student can pay for student-allowed paid event | Payment gate rejects non-alumni | Student sees payment UI but cannot complete |
| Payment and RSVP are coupled | Decoupled | User pays but not registered; or registers without paying |
| Payment confirmation updates attendance/waitlist | No update | Confirmed payer may still be waitlisted |

---

## 5. Workflow: reminders and attendance

### 5.1 Assumed flow

```
24h before event → email + in-app reminder to registered users
1h before event → email + in-app reminder
User attends → organizer checks in
After event → feedback request
```

### 5.2 Actual flow

1. **Cron edge** — `send-event-reminders` calls `send_event_reminders()` RPC.
2. **`send_event_reminders()` SQL** — Uses `event_rsvps.status IN ('going','maybe')`. Column does not exist; function errors. It has no tenant filter (cross-tenant). It inserts `notifications` directly without email queue and without `tenant_id`.
3. **Alternative `notify_event_reminders_24h`** — Uses `event_attendees` correctly, but not wired to cron. `create_notification` overload used does not set `tenant_id`; fails in a service context.
4. **Attendance / check-in** — No UI/API for QR check-in found. `event_attendees.attendee_id` is not populated.
5. **Feedback request** — `EventDetail.js` shows form after event. `submitEventFeedback` in `api/events.js` does direct table insert. `event_feedback` `INSERT/UPDATE` requires `tenant.members.manage`, so non-admin attendees cannot submit. The DB `submit_event_feedback` RPC is not used.

### 5.3 Key workflow reality gaps

| Assumed | Actual | User pain |
|---|---|---|
| 24h / 1h reminders fire | Cron RPC errors; no email queue | Users forget events |
| Reminders respect tenant and audience | Cross-tenant; uses `event_rsvps` | Cross-tenant spam if fixed |
| Waitlisted users don't get "attending" confirmation | Trigger says "You are attending" for waitlisted | Misleading communication |
| Feedback is open to attendees | RLS blocks non-admin | Attendees cannot leave feedback |
| Organizer gets in-app feedback alert | `event_feedback` not in registry; email not sent | Organizer may miss feedback |

---

## 6. Workflow: cancel / delete

### 6.1 Assumed flow

```
Organizer/admin cancels event → attendees notified
Organizer/admin deletes event → removed from all lists
```

### 6.2 Actual flow

1. **Cancel** — No "Cancel" UI action found. `notify_event_cancelled` trigger fires only when `events.status` changes to `'cancelled'`. `events.status` is a legacy text column not set by create/edit. `events_cancelled` template is never sent.
2. **Delete** — `EventDetail.js` and `ContentApproval.js` call `delete_event_safe`. It tries to set `events.is_deleted / deleted_at` which do not exist. Legacy `admin_delete_event` hard-deletes but leaves orphan `event_attendees`, `event_payment_records`, `event_payment_settings`.

### 6.3 Key workflow reality gaps

| Assumed | Actual | User pain |
|---|---|---|
| Organizer can cancel and notify attendees | No cancel UI; trigger dead | Cancellations not handled |
| Organizer can delete their event | Delete fails | Event stays visible |
| Delete cleans up related data | Hard delete leaves orphan rows | Data leakage and analytics pollution |

---

## 7. Workflow: admin analytics and moderation

### 7.1 Assumed flow

```
Admin opens moderation queue → sees pending events
→ clicks approve/reject/delete
→ sees event analytics (RSVPs, attendance, feedback)
→ exports feedback CSV
```

### 7.2 Actual flow

1. **Moderation queues** — `EventModerationPanel` and `ContentApproval` both show pending events. `ContentApproval` does not send organizer emails or broadcast on approve, and delete is broken.
2. **RSVP counts for hosts** — `EmployerHostedEvents` counts all `event_rsvps` rows per event (no `attendance_status` filter, no `is_waitlisted` filter). `get_event_attendance_counts` uses `events.status='approved'` (wrong column) and `event_rsvps`.
3. **Feedback export** — `admin_get_event_feedback_csv` selects `ef.rating` and `ef.feedback_text` (columns do not exist); export fails.
4. **Volunteer / attendee export** — Client-side CSV; `admin_get_event_volunteers` uses legacy authz.

---

## 8. Workflow: cross-cutting concerns

### 8.1 Tenant / package context

- `allow_students` is forced by `create_event_safe` / `update_event_safe` based on `packages.metadata->>'supports_student_audience'`.
- Verified: `alumni_connect=true`, `complete_campus=true`, `placements=false`.
- Frontend uses `!['placements'].includes(tenantPlan)` instead of package metadata.

### 8.2 Time zone

- `CreateEvent.js` / `EditEvent.js` convert local form input to UTC before sending RPC.
- `EventCard.js` / `EventDetail.js` display dates in IST (`Asia/Kolkata`).
- `send_event_reminders` compares `events.start_date` with `now()` server time. If the server time is not UTC, windows may drift.

### 8.3 Mobile / offline

- No offline RSVP or payment handling. `EventCalendar` has a local error boundary but no offline state.

---

## 9. Workflow summary verdict

The Events module has the **interface shape** of a complete event lifecycle, but the **operational plumbing is broken or incomplete** in almost every stage. The biggest workflow fractures are:

1. **Self-service is blocked by RLS** — the intended alumni/employer/student flows cannot complete without admin permissions.
2. **Notifications are a patchwork** — some templates exist but are not triggered; some are triggered from the wrong actor (attendee client trying to send email); the cron is broken.
3. **Moderation is inconsistent** — `ContentApproval` and `EventModerationPanel` produce different side effects.
4. **Paid events are decoupled from registration** — payment does not guarantee a seat, and students cannot pay.
5. **Waitlist is a dead end** — no auto-promotion, misleading copy, and no link to payment.
6. **Delete/cancel is broken** — no cancel UI, delete fails, and cleanup is incomplete.
