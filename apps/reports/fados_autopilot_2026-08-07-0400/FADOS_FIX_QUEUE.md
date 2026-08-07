# FADOS Fix Queue — Events Module

**Status:** Awaiting Approval Gate

Batch: `P0/P1 Events module self-service and lifecycle fixes`

---

## Batch 1 — Core self-service unblocking (P0)

1. **Add `events.is_deleted` and `events.deleted_at` columns** and rewrite `delete_event_safe` to soft-delete and cascade cleanup.
2. **Fix `event_attendees` RLS** (SELECT/INSERT/UPDATE/DELETE) to allow own rows and event organizer/admin.
3. **Fix `event_rsvps` RLS** to allow own rows and event organizer/admin.
4. **Fix `event_payment_settings` RLS** to allow event organizer and admin.
5. **Fix `event_feedback` RLS** and switch `EventDetail.js` to use the `submit_event_feedback` RPC.
6. **Create `upsert_event_rsvp` RPC** for atomic RSVP + volunteer write.

## Batch 2 — Moderation and lifecycle consistency (P1)

7. **Update `update_event_safe`** to reset `approval_status='pending'` when a non-admin edits an approved event.
8. **Unify moderation side effects** — ensure `admin_approve_event`/`admin_reject_event` send organizer email and broadcast.
9. **Add waitlist auto-promotion** trigger/function on attendee cancellation or capacity increase.
10. **Fix `admin_get_event_feedback_csv`** to use real columns (`overall_rating`, `comments`/`comment`).

## Batch 3 — Notifications and reminders (P1)

11. **Add `event_rsvp`, `event_feedback`, `event_cancelled`, `event_updated` to `notification_type_registry`.
12. **Rewrite `send_event_reminders`** to use `event_attendees` and `dispatch_notification`.
13. **Fix `send-event-broadcast` edge** to respect `allow_students` and fix `event_url`.

## Batch 4 — Paid events and package audience (P1/P2)

14. **Decide and implement paid-student policy** for `complete_campus`.
15. **Couple `confirm_event_payment`** with `event_attendees` and waitlist promotion.
16. **Show `allow_students` badge on `EventCard`/`EventDetail`** and use package metadata in `CreateEvent`/`EditEvent`.

## Verification

- Lint, build, typecheck, unit tests
- DB health check (`supabase/scripts/db_health_check.sql`)
- Full-stack pipeline (E2E smoke if available, manual scenario tests)
