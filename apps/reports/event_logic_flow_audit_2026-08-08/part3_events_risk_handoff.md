# Events Module — Risk Register & Fix Handoff

This file prioritizes the findings from `part2_events_forensic_findings.md` and provides a concrete, role-specific fix plan. It is intended to be consumed in Fix Mode.

---

## 1. P0–P4 risk register

| ID | Finding | Severity | Owner role | Blast radius |
|---|---|---|---|---|
| EV-P0-1 | `delete_event_safe` fails because `events.is_deleted` / `deleted_at` columns do not exist | P0 | DB engineer | Event delete (organizer + admin) completely broken |
| EV-P0-2 | `event_attendees` / `event_rsvps` / `event_payment_settings` RLS uses `tenant.members.manage`, blocking normal user insert/select | P0 | Authz / RLS engineer | Self-service RSVP, volunteer, payment creation broken for all non-admin roles |
| EV-P0-3 | `submit_event_payment` / `get_event_payment_info` reject all non-`alumni` roles, but paid student events are allowed in `complete_campus` | P0 | Product / payments engineer | Paid events for students are unreachable |
| EV-P1-1 | `admin_get_event_feedback_csv` references `rating` / `feedback_text` columns that do not exist | P1 | DB / API engineer | Feedback CSV export broken |
| EV-P1-2 | `send_event_reminders` references `event_rsvps.status` (does not exist) | P1 | DB / edge engineer | 24h/1h event reminders not sent |
| EV-P1-3 | Alumni can view pending/rejected/unpublished events via `v_events_with_end_at` and `events_default_select` | P1 | Authz / RLS engineer | Unmoderated event content leaks |
| EV-P1-4 | `event_feedback` and `event_payment_records` SELECT RLS is tenant-membership only | P1 | Authz / RLS engineer | Feedback and payment data leak within tenant |
| EV-P1-5 | `update_event_safe` does not re-moderate an already-approved event when edited | P1 | Workflow engineer | Approved events can be silently altered |
| EV-P1-6 | `admin_approve_event` / `admin_reject_event` use `profiles.role` (legacy) | P1 | Authz engineer | Moderation access depends on legacy column |
| EV-P1-7 | Waitlist auto-promotion is not implemented | P1 | Workflow engineer | Users waitlisted forever; capacity not back-filled |
| EV-P1-8 | `ContentApproval` admin delete for events uses broken `delete_event_safe` | P1 | FE / API engineer | Admin cannot delete events from moderation queue |
| EV-P1-9 | `is_admin_or_event_owner` uses `profiles.is_admin` (legacy) | P1 | Authz engineer | Feedback/volunteer/CSV access incorrect |
| EV-P1-10 | `get_event_attendance_counts` uses `events.status = 'approved'` (wrong column) and `event_rsvps` (wrong table) | P1 | DB / API engineer | Attendance counts are wrong or zero |
| EV-P2-1 | `request_connection_for_event` is cross-tenant and under-gated | P2 | API engineer | Cross-tenant connection creation |
| EV-P2-2 | `saveEventImage` bypasses `update_event_safe` and uses `profiles.tenant_id` | P2 | FE / storage engineer | Audit trail missing; storage path may be wrong |
| EV-P2-3 | RSVP + volunteer writes are not atomic | P2 | FE / API engineer | Inconsistent `event_attendees` / `event_rsvps` state |
| EV-P2-4 | `event_rsvps` and `event_attendees` diverge on cancel | P2 | FE / API engineer | Inflated/deflated RSVP counts |
| EV-P2-5 | `checkCapacity` counts only `going` and non-waitlisted | P2 | FE engineer | Counts omit `attended`/`checked_in` |
| EV-P2-6 | `handleRsvp` does not block paid-but-unpaid users | P2 | FE engineer | Users can reserve capacity without paying |
| EV-P2-7 | `submit_event_payment` does not check user has RSVP'd | P2 | API engineer | Payment can be submitted without registration |
| EV-P2-8 | Frontend package detection for `allow_students` is hardcoded | P2 | FE engineer | Custom packages / future packages misbehave |
| EV-P2-9 | `notify_event_approved_broadcast` selects all `profiles` cross-tenant | P2 | DB engineer | In-app broadcast would be cross-tenant if used |
| EV-P2-10 | `admin_delete_event` (legacy) orphans `event_attendees`, `event_payment_records`, `event_payment_settings` | P2 | DB engineer | Orphan data after admin hard delete |
| EV-P2-11 | `is_public` / `is_published` / `requires_approval` are not wired in UI | P2 | Product / FE engineer | Draft/private events and skip-approval are missing |
| EV-P2-12 | Duplicate `can_submit_event_feedback` overload, one broken | P2 | DB engineer | Dead/broken function surface |
| EV-P2-13 | `events` table still has legacy `is_approved` / `is_rejected` booleans | P2 | DB engineer | Risk of stale flag usage |
| EV-P3-1 | `allow_students` badge missing on public `EventCard` / `EventDetail` | P3 | FE engineer | Poor student UX |
| EV-P3-2 | `notify_event_cancelled` uses legacy `events.status` and is not wired | P3 | DB / notifications engineer | Cancel notifications dead code |
| EV-P3-3 | `trg_fn_dispatch_event_attendees` tells waitlisted users they are "attending" | P3 | DB / notifications engineer | Misleading copy |
| EV-P3-4 | `EmployerHostedEvents` counts all `event_rsvps` rows | P3 | FE engineer | Inflated host analytics |
| EV-P3-5 | `MyRegistrationsList` filters events by `approval_status='approved'` / `is_published=true` | P3 | FE engineer | User loses track of registrations for rejected/unpublished events |

---

## 2. Recommended fix sequence

### Phase A — Stop the bleeding (P0)

1. **Fix `delete_event_safe` and admin delete**
   - Option A (canonical): add `is_deleted` / `deleted_at` columns to `events` and a `WHERE NOT is_deleted` predicate to all public views (`v_events_with_end_at`, `events_moderation_queue`, etc.).
   - Option B (simpler): make `delete_event_safe` call `admin_delete_event` (hard delete + cascade) for admins/organizers. Ensure `admin_delete_event` cleans `event_attendees`, `event_payment_records`, `event_payment_settings`.
   - Apply as a migration, archive, and log to `admin_actions`.

2. **Fix `event_attendees` / `event_rsvps` / `event_payment_settings` RLS**
   - Replace the blanket `tenant.members.manage` policies with event/user-scoped policies:
     - `SELECT`: tenant member.
     - `INSERT`/`UPDATE`/`DELETE`: own row (`user_id = auth.uid()`) OR admin (`events.manage` / `tenant.members.manage`) OR event organizer/owner.
     - For `event_payment_settings`: organizer of the linked event or admin.
   - Add `tenant_id` and `event_id` checks.

3. **Decide paid-student policy**
   - If `complete_campus` paid student events are a product requirement, change `get_event_payment_info` / `submit_event_payment` to allow `student` and `alumni` roles for paid events (or allow `student` only when the event `allow_students=true`).
   - If not, hide the payment UI for students in `EventDetail.js`.

### Phase B — Core correctness (P1)

4. **Fix `admin_get_event_feedback_csv` SQL**
   - Replace `ef.rating` with `ef.overall_rating` (or the correct weighted field) and `ef.feedback_text` with `COALESCE(ef.comments, ef.comment, ef.worked_well)`.

5. **Fix `send_event_reminders`**
   - Change `r.status in ('going','maybe')` to `r.attendance_status in ('going','maybe')` OR (preferred) switch the cron to use `event_attendees` with `is_waitlisted=false` and `attendance_status NOT IN ('cancelled','no_show')`.

6. **Tighten event visibility for non-students**
   - Update `v_events_with_end_at` and `events_default_select` to require `is_published = true` and `approval_status = 'approved'` for all non-admin, non-owner users.
   - Owners/organizers may still see their own draft/rejected events.

7. **Enforce re-approval on edit**
   - In `update_event_safe`, when the caller is not admin and the event is already `approved`, reset `approval_status = 'pending'` and optionally set `is_published = false` until re-approved.
   - Alternatively, introduce an `edit_requires_approval` check for changes to `allow_students`, `price`, `has_cost`, `max_attendees`, `start_date`, `venue`.

8. **Implement waitlist auto-promotion**
   - In `delete_event_attendee` (or a trigger on `event_attendees` DELETE/UPDATE), find the earliest `is_waitlisted=true` row for the event and flip it to `is_waitlisted=false`.
   - Also trigger on `UPDATE events SET max_attendees`.

9. **Fix admin authz in moderation functions**
   - Replace `profiles.role` / `profiles.is_admin` checks in `admin_approve_event`, `admin_reject_event`, `is_admin_or_event_owner`, `delete_event_safe`, `admin_delete_event` with `app_is_admin_of(auth.uid())` / `has_tenant_permission(current_tenant_id(), 'events.manage')` / `is_platform_admin()`.

10. **Fix `get_event_attendance_counts`**
    - Use `events.approval_status = 'approved'` and `is_published = true`.
    - Count from `event_attendees` with `attendance_status IN ('going','attended','checked_in')` and `is_waitlisted = false`.
    - Filter by `current_tenant_id()`.

### Phase C — Data integrity & privacy (P1/P2)

11. **Add row-level ownership to `event_feedback` and `event_payment_records` SELECT policies**
    - `event_feedback` SELECT: own row, event owner, admin.
    - `event_payment_records` SELECT: own row, event owner, admin.

12. **Make `saveEventImage` use `update_event_safe` or an RPC**
    - Move the `events.featured_image_url` update into `update_event_safe`/`create_event_safe` or a new `set_event_image` RPC.
    - Use `current_tenant_id()` (not `profiles.tenant_id`) for the storage path.

13. **Atomic RSVP write**
    - Replace the two `upsert` calls in `EventDetail.js` with a single RPC (e.g., `upsert_event_rsvp(p_event_id, p_attendance_status, p_wants_to_volunteer, p_is_waitlisted)`) that writes both tables in one transaction.

14. **Fix `request_connection_for_event`**
    - Add `AND tenant_id = current_tenant_id()` to the `events` lookup and to the `connections` insert.
    - Check event is visible to caller (published/approved/allow_students as appropriate).
    - Check `is_user_blocked` and profile approval.

15. **Clean dead/duplicate functions and columns**
    - Drop or fix `approve_event` and the broken jsonb `can_submit_event_feedback` overload.
    - Remove `is_approved` / `is_rejected` from `events` or stop exposing them in UI/API.
    - Remove or wire `events.status` column.

### Phase D — UX / product polish (P3)

16. **Add `allow_students` badge on `EventCard` and `EventDetail`**.
17. **Read package metadata for `showStudentAudience`** instead of hardcoded list.
18. **Fix `EmployerHostedEvents` RSVP count** to filter `attendance_status='going'` and exclude waitlisted.
19. **Fix waitlist confirmation message** or trigger copy.
20. **Fix `MyRegistrationsList` to show registrations regardless of event approval/publish state** (or at least communicate when an event is no longer available).

---

## 3. Verification checklist

### DB verification

- [ ] `delete_event_safe` runs without error and soft-deletes/hard-deletes event + children.
- [ ] `event_attendees` INSERT succeeds for the same user (`user_id = auth.uid()`).
- [ ] `event_rsvps` INSERT/UPDATE succeeds for the same user.
- [ ] `event_payment_settings` SELECT/INSERT/UPDATE succeeds for the event organizer or admin.
- [ ] `send_event_reminders` executes without `column "status" does not exist`.
- [ ] `admin_get_event_feedback_csv` returns CSV text with `overall_rating` and comments.
- [ ] `get_event_attendance_counts` returns correct counts from `event_attendees`.
- [ ] `v_events_with_end_at` returns no pending/rejected/unpublished events for an alumni test user.
- [ ] `get_event_payment_info` and `submit_event_payment` work for `student` role in `complete_campus` (if required) or are hidden in UI.
- [ ] `update_event_safe` resets `approval_status='pending'` when an approved event is edited by a non-admin.
- [ ] Waitlist auto-promotion: deleting a `going` attendee promotes the oldest `is_waitlisted=true` row to `is_waitlisted=false`.

### Frontend verification

- [ ] Student in `alumni_connect`/`complete_campus` sees `allow_students=true` events and can RSVP.
- [ ] Student in `placements` does not see `allow_students` toggle (or it is hidden and forced true).
- [ ] Alumni/employer can create, edit, and delete their own events.
- [ ] Admin can approve, reject, and delete events from `ContentApproval` and `/admin/events/moderation`.
- [ ] Paid event flow: user RSVPs, submits payment, admin verifies, admin confirms, user sees "confirmed".
- [ ] Waitlisted user receives waitlist message and is promoted on cancellation.
- [ ] Event reminder cron runs and creates notifications.
- [ ] Feedback submission and CSV export work.

### Security / privacy verification

- [ ] Alumni cannot view `/events/<id>` for a pending/rejected event.
- [ ] User cannot read another user's `event_payment_records`.
- [ ] User cannot read another user's `event_feedback`.
- [ ] Student cannot enumerate attendees of an `allow_students=false` event.
- [ ] `request_connection_for_event` rejects cross-tenant event IDs.

### Build / lint

- [ ] `pnpm build` passes for `apps/web`.
- [ ] `pnpm lint` passes for modified files.
- [ ] DB health check (`supabase/scripts/db_health_check.sql`) reports no new `rls_with_legacy_role_read` violations.

---

## 4. Rollback notes

- **RLS changes:** always stage in a separate migration and keep the old policies as comments or `OR REPLACE` only after testing in a non-production tenant.
- **Soft delete:** if adding `is_deleted`/`deleted_at`, first backfill existing rows with `is_deleted=false` and `deleted_at=null`.
- **Waitlist promotion:** implement as an `AFTER DELETE` trigger first; it is low risk and can be dropped if it causes churn.
- **Payment role gate:** if changing `submit_event_payment` to allow students, test in an isolated `complete_campus` tenant before wide rollout.
- **Event visibility RLS:** the `events_default_select` change is high impact. Test with an alumni user to ensure their own pending events are still visible in `/events/hosted`.

---

## 5. Migration file naming convention

Per `AGENTS.md` Migration Workflow (Locked 2026-07-04):

1. Create `supabase/migrations/20260808_01_events_rls_self_service.sql`.
2. Push via `apply_migration`.
3. Verify via `execute_sql`.
4. Archive to `supabase/migrations_legacy_archived/`.
5. Append to `supabase/applied_migrations_log.sql`.
6. Commit immediately.

---

## 6. Deliverables produced by this audit

- `apps/reports/event_logic_flow_audit_2026-08-08/part1_events_logic_flow_map.md`
- `apps/reports/event_logic_flow_audit_2026-08-08/part2_events_forensic_findings.md`
- `apps/reports/event_logic_flow_audit_2026-08-08/part3_events_risk_handoff.md`

These files are untracked and available for review or Jira attachment. They are intentionally read-only discovery artifacts.
