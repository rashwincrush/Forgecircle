# Events Module — Forensic Findings

This file lists the concrete bugs, logic gaps, and inconsistencies discovered during the Events logic-flow audit. Each item includes the file/function reference, the observed behavior, and the user or business impact.

**Evidence sources:** live ForgeCircle DB (`pg_proc`, `pg_policies`, `pg_views`, `information_schema.columns`), `apps/web/src/components/Events/*`, `apps/web/src/api/*`, `apps/web/src/hooks/*`, `apps/web/src/utils/*`.

---

## 1. P0/P1 — broken or blocked core flows

### 1.1 Event deletion is broken

- **Reference:** `delete_event_safe(p_event_id uuid)` (DB function, SECURITY DEFINER).
- **Code:**
  ```sql
  UPDATE events SET is_deleted = true, deleted_at = now(), updated_at = now()
  WHERE id = p_event_id AND tenant_id = v_tenant;
  ```
- **Finding:** `events` does not have `is_deleted` or `deleted_at` columns (verified via `information_schema.columns` for `public.events`). The `UPDATE` will raise a `column "is_deleted" does not exist` error.
- **Impact:** Any delete path using `delete_event_safe` fails.
  - `EventDetail.js:450` `confirmDelete` → `deleteEventSafe(id)` → `delete_event_safe`.
  - `ContentApproval.js` `deleteAdminContentItem` for `content_type='event'` → `delete_event_safe`.
- **Severity:** P0. Organizers cannot delete their own events; admins cannot delete events from the moderation queue.

### 1.2 Self-service RSVP is blocked by RLS for `event_attendees` and `event_rsvps`

- **Reference:** `pg_policies` for `public.event_attendees` and `public.event_rsvps`.
- **Policy text (both tables, INSERT):**
  ```text
  WITH CHECK: (is_service_role() OR has_tenant_permission(tenant_id, 'tenant.members.manage'))
  ```
- **Finding:** `tenant.members.manage` is assigned only to `institute_admin`, `institute_owner`, and `super_admin` per `role_permissions` / `permission_catalog`. It is **not** granted to `alumni`, `employer`, `student`, or `placement_officer`.
- **Frontend calls:**
  - `EventDetail.js:558` → `upsertEventAttendee({ event_id, user_id, attendance_status:'going', is_waitlisted })`.
  - `EventDetail.js:564`/`573` → `upsertEventRsvp(...)` via `upsertVolunteerRecord`.
  - `getEventAttendeesWithProfiles` / `getEventAttendeeCount` / `getEventAttendeeStatuses` read from `event_attendees`.
  - `getEventRsvpStatuses` / `getEventRsvpStatusesForCounts` read from `event_rsvps`.
- **Impact:** Normal users (alumni/employer/student) cannot insert their own RSVP or volunteer records. The entire self-registration, waitlist, and volunteer flow is blocked unless the user is an institute owner/admin.
- **Severity:** P0. The Events feature is non-functional for the intended audience.
- **Note:** `event_attendees` SELECT/UPDATE/DELETE and `event_rsvps` SELECT/UPDATE/DELETE have the same `tenant.members.manage` gate, so even if the INSERT were fixed, a user could not update their own cancellation or read their own rsvp through direct Supabase calls.

### 1.3 Event payment settings cannot be created/read by non-admins

- **Reference:** `pg_policies` for `public.event_payment_settings`.
- **Policy text (INSERT/UPDATE/SELECT/DELETE):** all gated on `tenant.members.manage` (same as above).
- **Frontend calls:**
  - `CreateEvent.js:317` → `upsertEventPaymentSettings(...)`.
  - `EditEvent.js:150` → `getEventPaymentSettings(id)`.
  - `EditEvent.js:377` → `upsertEventPaymentSettings(...)`.
- **Impact:** An employer/alumni with `events:create` can create a paid event, but the subsequent `upsertEventPaymentSettings` call will fail. They cannot edit payment settings for an existing paid event.
- **Severity:** P0/P1. Paid event creation is broken for the primary creator role (employer/alumni).

### 1.4 Student payment flow is contradictory

- **Reference:** `get_event_payment_info(p_event_id uuid)` and `submit_event_payment(...)` (DB functions).
- **Code:**
  ```sql
  IF v_tenant_role != 'alumni' THEN
    RAISE EXCEPTION 'Event payments are restricted to approved alumni';
  END IF;
  ```
- **Finding:** Both functions explicitly reject any user whose `tenant_role` is not `alumni`.
- **Frontend behavior:** `EventDetail.js` renders the payment panel for any user when `isPaidEvent` is true. A student in a `complete_campus` package can see a paid `allow_students=true` event and the payment UI, but submission will be rejected.
- **Impact:** Confusing UX; students are shown a payment flow they cannot complete. If paid student events are intended, the payment gate is wrong. If not, the UI should hide payment requirements for students.
- **Severity:** P1.

### 1.5 Event reminder cron is broken

- **Reference:** `send_event_reminders()` in DB, `supabase/functions/send-event-reminders/index.ts`.
- **Code:**
  ```sql
  for v_rsvp in
    select r.user_id from event_rsvps r
    where r.event_id = v_event.id and r.status in ('going', 'maybe')
  loop
  ```
- **Finding:** `event_rsvps` has no column named `status`; it has `attendance_status`. Verified via `information_schema.columns` for `public.event_rsvps` (columns: `id`, `created_at`, `event_id`, `user_id`, `attendance_status`, `wants_to_volunteer`, `tenant_id`).
- **Impact:** The cron fails; 24h and 1h event reminders are not sent.
- **Severity:** P1.

---

## 2. DB schema / function mismatches and dead code

### 2.1 `admin_get_event_feedback_csv` references non-existent columns

- **Reference:** `admin_get_event_feedback_csv(p_event_id uuid)`.
- **Code:**
  ```sql
  SELECT u.first_name || ' ' || u.last_name AS user_name, ef.rating, ef.feedback_text, ef.created_at
  FROM event_feedback ef
  JOIN profiles u ON u.id = ef.user_id
  WHERE ef.event_id = p_event_id
  ```
- **Finding:** `event_feedback` columns do not include `rating` or `feedback_text`. The actual columns include `overall_rating`, `content_rating`, `comments`, `comment`, `worked_well`, `could_improve`, `future_suggestions` (verified via `information_schema.columns`).
- **Impact:** The CSV export in `EventFeedbackReport.js:78` will fail.
- **Severity:** P1.

### 2.2 `can_submit_event_feedback(uuid, uuid)` JSON overload is broken

- **Reference:** `can_submit_event_feedback(p_event_id uuid, p_user_id uuid DEFAULT NULL::uuid)`.
- **Findings:**
  - Uses `v_event.date > now()` and `v_event.date < ...` but `events` has no `date` column.
  - Uses `event_rsvps.status in ('going','maybe','attended')` but `event_rsvps.status` does not exist.
- **Impact:** This overload is unreliable if called. The frontend does not appear to call it directly (it uses client-side `canShowFeedback` in `EventDetail.js`), so the main risk is dead/broken RPC surface.
- **Severity:** P2.

### 2.3 `get_event_attendance_counts` uses wrong approval column and wrong source table

- **Reference:** `get_event_attendance_counts(p_event_ids uuid[])`.
- **Code:**
  ```sql
  WHERE app_is_admin() OR (e.is_public = true AND e.status = 'approved')
  ```
- **Findings:**
  - `events.status` is a legacy text column (default `'pending'`). The canonical approval column is `approval_status` (enum). This condition therefore rarely matches.
  - Counts from `event_rsvps` with `LOWER(attendance_status) = 'going'`, not from the primary `event_attendees` table where `is_waitlisted` lives.
  - Does not filter out waitlisted users.
- **Impact:** Attendance counts in UI/API are likely wrong or zero.
- **Severity:** P1/P2.

### 2.4 `notify_event_approved_broadcast` is cross-tenant

- **Reference:** `notify_event_approved_broadcast(p_event_id uuid)`.
- **Code:**
  ```sql
  for prof_rec in
    select id
    from profiles
    where coalesce(is_deleted, false) = false
      and coalesce(is_active, true) = true
  loop
    perform notify(prof_rec.id, ...)
  ```
- **Finding:** Selects from `profiles` without a `tenant_id` filter and without checking `allow_students`.
- **Impact:** If the function is used, notifications are sent to users across all tenants. It is currently invoked from the legacy `approve_event` function, not from `admin_approve_event` (used by current moderation UIs), so the immediate blast radius is limited.
- **Severity:** P1 ( latent P0 if `approve_event` is re-enabled).

### 2.5 `request_connection_for_event` is cross-tenant and under-gated

- **Reference:** `request_connection_for_event(p_event_id uuid)`.
- **Findings:**
  - Selects `created_by FROM events WHERE id = p_event_id` without `tenant_id = current_tenant_id()`.
  - Inserts `connections` using `current_tenant_id()` but does not verify the event belongs to the caller's tenant.
  - Does not check `is_user_blocked`, profile approval, or event visibility (`allow_students`/`is_published`/`approval_status`).
- **Impact:** A user from tenant A could request a connection to an event creator in tenant B, creating a connection in tenant A whose recipient is a foreign profile.
- **Severity:** P2.

### 2.6 `is_admin_or_event_owner` uses legacy `profiles.is_admin`

- **Reference:** `is_admin_or_event_owner(p_event_id uuid)`.
- **Code:**
  ```sql
  SELECT COALESCE(is_admin, false) INTO v_is_admin FROM profiles WHERE id = v_profile_id;
  ```
- **Finding:** Uses the legacy `profiles.is_admin` column. The DB health check and SSOT migration expect `profiles.is_admin` not to exist (`legacy_profile_authz_columns: expected 0`).
- **Impact:** Functions relying on `is_admin_or_event_owner` (`admin_get_event_feedback_csv`, `get_event_feedback_details`, `get_event_feedback_summary`, `admin_get_event_volunteers`) may fail to grant access correctly in a canonical-authz tenant.
- **Severity:** P1.

### 2.7 `delete_event_safe` uses legacy `is_site_admin()`

- **Reference:** `delete_event_safe(p_event_id uuid)`.
- **Finding:** Authorization uses `is_site_admin()` (legacy admin check) rather than canonical `has_tenant_permission` / `app_is_admin_of`.
- **Impact:** Inconsistent with the rest of the canonical authz migration.
- **Severity:** P2.

### 2.8 Legacy `admin_delete_event` orphans related rows

- **Reference:** `public_legacy.admin_delete_event(p_event_id uuid)`.
- **Code:** deletes `event_rsvps`, `event_groups`, `event_feedback`, `event_comments`; then deletes `events`.
- **Finding:** Does not delete or cascade `event_attendees`, `event_payment_records`, `event_payment_settings`.
- **Impact:** Hard-deleting an event leaves orphan payment records, attendees, and settings rows.
- **Severity:** P2.

### 2.9 Duplicate and divergent `can_submit_event_feedback` definitions

- **Reference:** `public.can_submit_event_feedback(p_event_id uuid)` (SQL, boolean) and `public.can_submit_event_feedback(p_event_id uuid, p_user_id uuid)` (plpgsql, jsonb).
- **Finding:** Two functions with the same name and different signatures. The SQL version checks `end_at/end_date` and `attendance_status`; the jsonb version checks `date` (missing column) and `r.status` (missing column) and enforces a 7-day feedback window.
- **Impact:** Overload can cause callers to hit the wrong function. The jsonb version is broken.
- **Severity:** P2.

### 2.10 `events` table still carries legacy `is_approved` / `is_rejected` booleans

- **Reference:** `events` schema.
- **Finding:** `is_approved` (default false) and `is_rejected` (default false) exist alongside canonical `approval_status` enum. `CreateEvent.js` and `EditEvent.js` only write `approval_status`. `EmployerHostedEvents.jsx:133` still selects `is_approved`.
- **Impact:** Risk of UI relying on stale legacy flags.
- **Severity:** P2.

### 2.11 `admin_approve_event` / `admin_reject_event` use `profiles.role`

- **Reference:** `admin_approve_event`, `admin_reject_event`.
- **Code:**
  ```sql
  SELECT role INTO v_caller_role FROM profiles WHERE id = v_caller_id;
  IF v_caller_role IS NULL OR v_caller_role NOT IN ('admin', 'super_admin') THEN ...
  ```
- **Finding:** Uses `profiles.role` (legacy constituent role) instead of canonical `tenant_memberships.tenant_role` + `role_permissions`.
- **Impact:** Admin moderation may be denied or incorrectly granted in tenants that rely on canonical authz.
- **Severity:** P1.

---

## 3. Visibility, privacy, and access-control gaps

### 3.1 Alumni can view pending / unpublished events by direct URL

- **Reference:** `v_events_with_end_at` view definition and `useEvent()` in `apps/web/src/hooks/useEventData.js:6`.
- **View predicate:**
  ```sql
  WHERE (COALESCE(current_user_is_student(), false) = false)
     OR is_content_visible_to_student(allow_students, (approval_status = 'approved'::approval_status), is_published)
  ```
- **Finding:** For non-students (alumni/employer/admin), the view returns every row it can find; it does **not** filter by `is_published` or `approval_status`.
- **Frontend:** `EventDetail.js:827` only checks `!event`, not `is_published` or `approval_status`.
- **Impact:** An alumni with an active tenant membership can navigate to `/events/<id>` for a pending, rejected, or unpublished event and see its details.
- **Severity:** P1.

### 3.2 `events_default_select` RLS does not enforce `is_published` for non-students

- **Reference:** `pg_policies` for `public.events`.
- **Policy text:**
  ```text
  SELECT qual: ... OR (tenant_memberships.is_active = true AND
    (current_user_is_student() = false OR is_content_visible_to_student(...)))
  ```
- **Finding:** The same pattern: for alumni, the policy only requires active tenant membership. It does not require `is_published = true` or `approval_status = 'approved'`.
- **Impact:** Direct Supabase reads (e.g., `getEvents` with `isAdmin=true`, `EmployerHostedEvents`, `useEvent`) can return draft/rejected events for any alumni.
- **Severity:** P1.

### 3.3 `is_public` and `is_published` are semantically dead

- **Reference:** `events` schema, `create_event_safe`, `update_event_safe`, `CreateEvent.js`, `EditEvent.js`.
- **Findings:**
  - `create_event_safe` and `CreateEvent.js` always set `is_public = true`, `is_published = true`.
  - `EditEvent.js` does not send `is_published` or `is_public` in `eventData`.
  - No UI toggle for draft / private exists.
  - `is_public` is never used in RLS or views.
- **Impact:** Private events are not implemented; all events are effectively public within the tenant.
- **Severity:** P2.

### 3.4 `requires_approval` form field is not persisted

- **Reference:** `CreateEvent.js:61` initial state, `EditEvent.js`.
- **Finding:** The form has `requiresApproval: false`, but `eventData` sent to `create_event_safe` / `update_event_safe` does not include `requires_approval`. The DB default is `true`, and every non-admin event goes to `approval_status='pending'`.
- **Impact:** Users cannot create "auto-approved" events even if the UI suggests the toggle exists.
- **Severity:** P2.

### 3.5 `EventDetail` fetches attendee list for any visible event

- **Reference:** `EventDetail.js:363` → `getEventAttendeesWithProfiles(id)`.
- **Finding:** `getEventAttendeesWithProfiles` returns `profiles(id, full_name, first_name, last_name, avatar_url, role, current_position)`. `event_attendees` SELECT RLS only requires active tenant membership, not event visibility.
- **Impact:** Any tenant member (including a student) who can read a single `event_attendees` row can enumerate attendees of an event even if the event is `allow_students=false`.
- **Severity:** P1.

### 3.6 `event_feedback` can be read by any tenant member

- **Reference:** `pg_policies` for `public.event_feedback`.
- **Policy SELECT qual:** active `tenant_membership` only.
- **Finding:** `event_feedback` SELECT does not restrict to the submitter or event owner. Any active tenant member can `supabase.from('event_feedback').select(...)` and see feedback for any event.
- **Impact:** Feedback (ratings, comments) leaks across the tenant.
- **Severity:** P1.

### 3.7 `event_payment_records` can be read by any tenant member

- **Reference:** `pg_policies` for `public.event_payment_records`.
- **Finding:** SELECT only requires active tenant membership.
- **Impact:** Payment records (amount, status, proof reference, upload URL) for all events in the tenant are visible to any member.
- **Severity:** P1.

### 3.8 `event_attendees_with_profiles` view exposes event data

- **Reference:** `event_attendees_with_profiles` view definition.
- **Finding:** Joins `event_attendees` with `events`. Because `event_attendees` RLS is tenant-membership only, a user who can see one attendee row can see the linked `events.title` and `events.start_date`.
- **Impact:** Information about alumni-only events can leak through the attendee table.
- **Severity:** P2.

---

## 4. Business logic and concurrency gaps

### 4.1 No capacity validation on edit

- **Reference:** `update_event_safe` and `EditEvent.js`.
- **Finding:** `max_attendees` can be reduced below the current number of `event_attendees` rows.
- **Impact:** Event can end up over-subscribed; waitlist auto-promotion does not exist anyway, so newly waitlisted users may never be promoted.
- **Severity:** P2.

### 4.2 Waitlist is not auto-promoted

- **Reference:** `updateRsvpStatus` in `EventDetail.js`, `trg_fn_dispatch_event_attendees`, `delete_event_safe`/`admin_delete_event`.
- **Finding:**
  - UI text: "You will be automatically promoted if a spot opens up".
  - No trigger, cron, or function promotes a waitlisted attendee when another attendee cancels or `max_attendees` is increased.
  - When a user cancels, `deleteEventAttendee` removes the `event_attendees` row but does not update other `is_waitlisted=true` rows.
- **Impact:** Users remain on the waitlist indefinitely; event capacity is under-utilized.
- **Severity:** P1.

### 4.3 RSVP + volunteer writes are not atomic

- **Reference:** `EventDetail.js:557-564`.
- **Finding:** `upsertEventAttendee` and `upsertVolunteerRecord` are two independent network calls. If the first succeeds and the second fails, `event_attendees` has a row but `event_rsvps` does not.
- **Impact:** Volunteer interest may be lost; `v_my_event_rsvp` may return inconsistent `wants_to_volunteer`.
- **Severity:** P2.

### 4.4 `event_rsvps` and `event_attendees` diverge on cancel

- **Reference:** `EventDetail.js:571-573`.
- **Finding:** Cancel deletes the `event_attendees` row but updates `event_rsvps` to `attendance_status='not_going'`.
- **Impact:** `EmployerHostedEvents` counts all `event_rsvps` rows (including `not_going`) as RSVPs, inflating the host's numbers.
- **Severity:** P2.

### 4.5 `checkCapacity` counts only `attendance_status='going'` and `is_waitlisted=false`

- **Reference:** `getEventAttendeeCount(eventId, { attendanceStatus:'going', waitlisted:false })`.
- **Finding:** Excludes `maybe`, `attended`, `checked_in` statuses. If an event uses statuses beyond `going`, the count is wrong.
- **Severity:** P2.

### 4.6 `handleRsvp` does not block unpaid users for paid events

- **Reference:** `EventDetail.js:1078-1083`.
- **Code:**
  ```js
  onClick={handleRsvp('going')}
  disabled={rsvpLoading || eventStarted || (isAtCapacity && !event?.allow_waitlist)}
  ```
- **Finding:** A user can click "I'm going" on a paid event before submitting payment. They become an attendee with `paymentStatus='not_required'` or `'pending_payment'`. The "Payment Required" banner appears only after the RSVP succeeds.
- **Impact:** Users can reserve a spot without paying; capacity can be consumed by unpaid attendees.
- **Severity:** P2.

### 4.7 `submit_event_payment` does not verify the user has RSVP'd

- **Reference:** `submit_event_payment` function.
- **Finding:** It checks `tenant_role='alumni'` and payment settings, but does not check an `event_attendees` / `event_rsvps` row.
- **Impact:** An alumni can submit a payment for an event without having registered; payment record and registration become decoupled.
- **Severity:** P2.

### 4.8 `update_event_safe` does not reset approval status after edit

- **Reference:** `update_event_safe`.
- **Finding:** When an approved event is edited (e.g., title, venue, `allow_students`, price), `approval_status` stays `approved`.
- **Impact:** A public event can be modified after approval without re-moderation. This is especially risky for `allow_students`, `has_cost`, `price`, `max_attendees`, `start_date`, `venue`.
- **Severity:** P1.

### 4.9 `saveEventImage` bypasses `update_event_safe` and uses `profiles.tenant_id`

- **Reference:** `apps/web/src/shared/utils/saveEventImage.js:15-19`.
- **Finding:** Reads `tenant_id` from `profiles.tenant_id` (legacy location) and then does a direct `supabase.from('events').update({ featured_image_url, featured_image_path })`.
- **Impact:**
  - If `profiles.tenant_id` is null, falls back to `authUserId`, creating an incorrect storage path.
  - The direct `events` update bypasses the `update_event_safe` audit log (`admin_actions`).
  - If the user is only the organizer and does not have `events.create`, the RLS UPDATE with_check would deny (it does not include `organizer_id`), but the route already requires `events:create`.
- **Severity:** P2.

---

## 5. `allow_students` package-aware UI — remaining gaps

### 5.1 Frontend hardcodes the package list

- **Reference:** `CreateEvent.js:31`, `EditEvent.js`.
- **Code:**
  ```js
  const showStudentAudience = !['placements'].includes(tenantPlan);
  ```
- **Finding:** The UI decides whether to show the `allow_students` toggle using a hardcoded deny-list. The DB canonical source is `packages.metadata->>'supports_student_audience'`.
- **Impact:**
  - A custom package with `supports_student_audience=false` will still show the toggle. If the user sets "Alumni only", the DB `create_event_safe` will override and force `true`, but the saved value returned to the user will be `true`, causing confusion.
  - A package that should hide the toggle (e.g., a future `placements_v2`) must be added to the hardcoded list.
- **Severity:** P2.

### 5.2 `is_package_supporting_student_audience` defaults to `true` for unknown packages

- **Reference:** `is_package_supporting_student_audience()`.
- **Code:**
  ```sql
  SELECT COALESCE((SELECT ... LIMIT 1), true)
  ```
- **Finding:** If a tenant's package is not in `packages` or has no `supports_student_audience` metadata, the function returns `true` (student audience allowed).
- **Impact:** Fail-open for packages that should not allow student access.
- **Severity:** P2.

### 5.3 `allow_students` is not shown on `EventDetail` / `EventCard`

- **Reference:** `EventDetail.js`, `EventCard.js`.
- **Finding:** There is no student-audience badge on the public event card or detail page for non-admin users. Students may click into an event and only find they cannot RSVP/pay because of backend restrictions.
- **Impact:** Poor UX and potential support tickets.
- **Severity:** P3.

---

## 6. Moderation / admin workflow gaps

### 6.1 `ContentApproval` admin delete for events fails

- **Reference:** `apps/web/src/api/adminContent.js:153-155`.
- **Finding:** `deleteAdminContentItem` for `content_type='event'` calls `delete_event_safe`, which is broken (see 1.1).
- **Impact:** Admins cannot delete events from the unified moderation queue.
- **Severity:** P0.

### 6.2 `approve_event` and `admin_approve_event` are both present and diverge

- **Reference:** `approve_event(p_event_id)` and `admin_approve_event(p_event_id)`.
- **Findings:**
  - `admin_approve_event` is used by current UIs (`moderationApi.js`, `adminContent.js`).
  - `approve_event` updates `content_approvals` and calls `notify_event_approved_broadcast` (cross-tenant). It uses `approved_at` (column does not exist) instead of `reviewed_at`.
  - `admin_approve_event` does not update `content_approvals` and does not trigger in-app broadcast notifications.
- **Impact:**
  - `content_approvals` is not maintained for events; any feature depending on it is out of sync.
  - New event in-app notifications are not sent when an admin approves from the current UI.
- **Severity:** P1.

### 6.3 `admin_reject_event` does not set `is_rejected` or log content approval

- **Reference:** `admin_reject_event`.
- **Finding:** Sets `approval_status='rejected'` but does not set legacy `is_rejected=true` or update `content_approvals`.
- **Impact:** Consistent with `is_approved/is_rejected` being legacy, but the `content_approvals` table becomes a dead store for events.
- **Severity:** P2.

### 6.4 `getAdminEvents` returns all event columns including `organizer_email`

- **Reference:** `apps/web/src/api/adminContent.js:5`.
- **Finding:** `EVENTS_SELECT = '*, profiles:user_id(first_name, last_name, full_name)'`. The `*` may include `organizer_email`, `organizer_phone`, and other fields intended for public display.
- **Impact:** Potential PII exposure in admin queue, though the audience is admin/owner.
- **Severity:** P3.

---

## 7. Notifications and cron

### 7.1 24h/1h reminder fields on `event_attendees` are unused

- **Reference:** `event_attendees` schema includes `reminder_1day_sent_at` and `reminder_1hour_sent_at`.
- **Finding:** `send_event_reminders()` uses the `notifications` table `metadata->>'reminder_type'` for de-duplication and does not update these columns. `notify_event_reminders_24h` does update them but is not called by the cron edge function.
- **Impact:** Two competing reminder implementations; columns are stale.
- **Severity:** P2.

### 7.2 `notify_event_cancelled` fires on legacy `status` text column

- **Reference:** `notify_event_cancelled()` trigger function.
- **Finding:** Fires when `events.status = 'cancelled'`. The UI does not expose a "cancel" action; only delete. `events.status` default is `'pending'` and is not set by `CreateEvent`/`EditEvent`.
- **Impact:** Cancel notifications are dead code.
- **Severity:** P3.

### 7.3 RSVP confirmation trigger sends "attending" to waitlisted users

- **Reference:** `trg_fn_dispatch_event_attendees`.
- **Code:**
  ```sql
  PERFORM dispatch_notification(
    p_recipient_id := new.user_id,
    p_title := 'RSVP confirmed',
    p_message := 'You are attending "' || ... || '"',
    ...
  );
  ```
- **Finding:** Does not check `new.is_waitlisted`. A waitlisted user receives "You are attending".
- **Impact:** Misleading user communication.
- **Severity:** P2.

### 7.4 `notify_event_reminders_24h` uses `event_attendees` but is not wired to cron

- **Reference:** `notify_event_reminders_24h(p_event_id uuid)`.
- **Finding:** This function correctly queries `event_attendees.is_waitlisted` and `attendance_status`, but the cron edge function calls the broken `send_event_reminders()` instead.
- **Impact:** Correct implementation is unreachable.
- **Severity:** P2.

---

## 8. Frontend data / rendering gaps

### 8.1 `EventsList` `isAdmin` prop is actually `events:create`

- **Reference:** `apps/web/src/pages/EventsPage.js:13`, `apps/web/src/components/Events/EventsList.js:151`.
- **Finding:** `canCreateEvents = hasPermission('events:create')` is passed as `isAdmin` to `EventsList` and `EventDetail`.
- **Impact:**
  - A user with `events:create` sees edit/delete UI and pending/rejected events in the list.
  - The attendee export button in `EventDetail.js` may enable for non-admins (gated by `canExport` from `useDataActionGuard`).
- **Severity:** P2.

### 8.2 `MyRegistrationsList` does not show payment status for all registrations

- **Reference:** `MyRegistrationsList.js:20`.
- **Finding:** Uses `useMyEventPayments` which queries `event_payment_records` only for the event IDs returned by `useMyRegistrations`. Since `useMyRegistrations` filters events by `approval_status='approved'` and `is_published=true`, it will not show a registration whose event was later rejected/unpublished.
- **Impact:** User may lose track of an active registration if the event is hidden.
- **Severity:** P3.

### 8.3 `EventCalendar` and `EventsList` ignore `allow_students` for alumni

- **Reference:** `EventsList.js`, `EventCalendar.js`.
- **Finding:** Alumni list/calendar views are not filtered by `allow_students`; they are only filtered by `is_published` and `approval_status` (or not at all for admin). This is correct for alumni but means the UI does not visually distinguish student-only events.
- **Severity:** P3.

### 8.4 `EmployerHostedEvents` counts all `event_rsvps` rows as RSVPs

- **Reference:** `EmployerHostedEvents.jsx:145-155`.
- **Finding:** Counts `event_rsvps` rows without filtering `attendance_status` or excluding `not_going` / `cancelled`.
- **Impact:** Hosts see inflated RSVP counts.
- **Severity:** P2.

---

## 9. Summary of `allow_students` implementation verdict

| Requirement | Current state | Verdict |
|---|---|---|
| Hide toggle in `placements` package | UI: `showStudentAudience = !['placements'].includes(tenantPlan)` | Working for exact package key, fragile for custom packages |
| Force `allow_students=true` in `placements` | DB: `create_event_safe` / `update_event_safe` force `true` when `NOT is_package_supporting_student_audience()` | Working, verified package metadata |
| Show toggle in `alumni_connect` / `complete_campus` | UI hardcode + DB metadata both true | Working |
| Student visibility enforced | RLS + `v_events_with_end_at` use `is_content_visible_to_student(...)` | Working at DB layer for students |
| Admin moderation queue badge | `ContentApproval.js`, `ContentDetailsModal.js` show "Students allowed / Alumni only" | Working |
| Public event detail badge | `EventDetail.js`, `EventCard.js` | **Missing** — P3 |

The `allow_students` core requirement is functionally **implemented at the DB and admin-moderation layers**, but the frontend package detection and public UX still have gaps.
