# EVENTS MODULE DEEP FORENSIC ENTERPRISE DISCOVERY REPORT — PART 3

*Continued from PART 2*

---

## 8. UI/UX WORLD-CLASS AUDIT

### Visual Hierarchy & Spacing

| Component | Finding | Verdict |
|-----------|---------|---------|
| `EventsList.js` | Uses Tailwind with clear card layout. Good use of priority strip. | **GOOD** |
| `EventCard.js` | Clean card with image, title, date, location, badges. Responsive grid. | **GOOD** |
| `EventRow.js` | Table row view for list mode. Proper spacing. | **GOOD** |
| `EventDetail.js` | Hero image, clear sections (details, attendees, payment, feedback). | **GOOD** |
| `CreateEvent.js` | Form with proper field grouping. Good use of accordion sections. | **GOOD** |
| `EditEvent.js` | Similar to CreateEvent. Consistent. | **GOOD** |
| `EventFeedbackPage.jsx` | Clean feedback form with star ratings. | **GOOD** |
| `EventModerationPanel.jsx` | Tabbed interface (pending, approved, rejected). Clear action buttons. | **GOOD** |
| `PaymentVerificationQueue.jsx` | Table layout with status badges. Action buttons visible. | **GOOD** |
| `MyRegistrationsList.js` | Card layout for user's registrations. | **GOOD** |

### Responsive Design

| Component | Finding | Verdict |
|-----------|---------|---------|
| `EventsList.js` | Responsive grid (1 col mobile, 2 col tablet, 3 col desktop). | **GOOD** |
| `EventCard.js` | Responsive image sizing. Text truncation on long titles. | **GOOD** |
| `EventDetail.js` | Hero image responsive. Sections stack on mobile. | **GOOD** |
| Create/Edit forms | Full-width on mobile, centered container on desktop. | **GOOD** |
| Moderation panel | Tabs scrollable on mobile. Table responsive. | **GOOD** |

### Image Handling

| Component | Finding | Verdict |
|-----------|---------|---------|
| `EventDetail.js` | Uses `ImageWithFallback` for hero image. Fallback to gradient. | **GOOD** |
| `EventCard.js` | Uses `ImageWithFallback` for card image. | **GOOD** |
| `EventRow.js` | Small thumbnail with fallback. | **GOOD** |
| Priority strip | Uses `ImageWithFallback` for priority badges. | **GOOD** |
| Image modal | Full-screen lightbox for viewing images. | **GOOD** |

### Action Clarity

| Action | UI Implementation | Verdict |
|--------|------------------|---------|
| Attend event | Clear "Attend" button. Changes to "Going" after RSVP. | **GOOD** |
| Cancel RSVP | "Cancel Registration" button. Confirmation dialog. | **GOOD** |
| Volunteer | Checkbox with label "I want to volunteer". | **GOOD** |
| Submit payment | "Submit Payment Proof" button. Form with file upload. | **GOOD** |
| Mock payment | "Use Mock Payment" button (if enabled). | **GOOD** |
| Submit feedback | "Submit Feedback" button. Star rating UI. | **GOOD** |
| Edit event | "Edit Event" button (admin/organizer only). | **GOOD** |
| Delete event | "Delete Event" button (admin/organizer only). Confirmation modal. | **GOOD** |
| Approve/Reject event | "Approve" / "Reject" buttons in moderation panel. Reason input for reject. | **GOOD** |
| Verify payment | "Verify" / "Reject" buttons in payment queue. Notes input. | **GOOD** |
| Confirm payment | "Confirm" button after verification. | **GOOD** |

### Empty States

| Component | Empty State | Verdict |
|-----------|-------------|---------|
| `EventsList.js` | "No events found" message. | **ADEQUATE** — could add illustration |
| `EventDetail.js` | N/A (event detail always has content) | N/A |
| `MyRegistrationsList.js` | "You haven't registered for any events yet." | **ADEQUATE** |
| `EventModerationPanel.jsx` | "No pending events" / "No approved events" / "No rejected events" messages. | **ADEQUATE** |
| `PaymentVerificationQueue.jsx` | "No payment records found." | **ADEQUATE** |
| `EventFeedbackPage.jsx` | N/A (form always shown if feedback open) | N/A |

### Loading States

| Component | Loading State | Verdict |
|-----------|---------------|---------|
| `EventsList.js` | Spinner while fetching events. | **GOOD** |
| `EventDetail.js` | Spinner while fetching event data. | **GOOD** |
| `CreateEvent.js` | "Creating..." button text during submit. | **GOOD** |
| `EditEvent.js` | "Updating..." button text during submit. | **GOOD** |
| `EventFeedbackPage.jsx` | Spinner while fetching event and feedback status. | **GOOD** |
| `EventModerationPanel.jsx` | Spinner per action button during approve/reject. | **GOOD** |
| `PaymentVerificationQueue.jsx` | Spinner while fetching payments. | **GOOD** |

### Error States

| Component | Error Handling | Verdict |
|-----------|----------------|---------|
| `EventsList.js` | Toast on fetch error. | **GOOD** |
| `EventDetail.js` | Toast on fetch error. Error state for delete. | **GOOD** |
| `CreateEvent.js` | Form validation errors inline. Toast on submit error. | **GOOD** |
| `EditEvent.js` | Form validation errors inline. Toast on submit error. | **GOOD** |
| `EventFeedbackPage.jsx` | Toast on submit error. | **GOOD** |
| `EventModerationPanel.jsx` | Toast on approve/reject error. | **GOOD** |
| `PaymentVerificationQueue.jsx` | Toast on verify/confirm error. | **GOOD** |

### Admin-Only UI Leakage

| Component | Admin UI Check | Verdict |
|-----------|----------------|---------|
| `EventsList.js` | Draft/pending/rejected tabs hidden unless `isAdmin`. | **GOOD** |
| `EventDetail.js` | Edit/Delete buttons hidden unless `isOrganizerOrAdmin`. Attendees list hidden unless `isOrganizerOrAdmin`. | **GOOD** |
| `EventModerationPanel.jsx` | Route-level guard only. No internal role check. | **P1** — add internal admin check |
| `EventFeedbackReport.js` | Route-level guard only. No internal role check. | **P1** — add internal admin check |
| `PaymentVerificationQueue.jsx` | Route-level guard only. No internal role check. | **P1** — add internal admin check |

### Disabled States

| Component | Disabled State | Verdict |
|-----------|----------------|---------|
| `EventDetail.js` | Attend button disabled if already attending. Cancel button disabled if not attending. Volunteer checkbox disabled if event doesn't allow volunteering. | **GOOD** |
| `EventFeedbackForm.jsx` | Form disabled if already submitted feedback. | **GOOD** |
| Create/Edit forms | Submit button disabled during submit. | **GOOD** |
| Moderation panel | Approve/Reject buttons disabled during action. | **GOOD** |

### CTA Conflicts

| Conflict | Resolution | Verdict |
|----------|------------|---------|
| Attend vs Cancel | Mutually exclusive based on current state. | **GOOD** |
| Payment submit vs Mock payment | Both shown if `mockPaymentsEnabled` and `isPaidEvent`. User chooses. | **GOOD** |
| Feedback submit vs Edit | Feedback disabled after submit. No edit path. | **P2** — consider allowing edits within deadline |

### P2 UI/UX Improvements

1. **Add illustrations to empty states** (e.g., "No events found", "No registrations").
2. **Add retry buttons** to error states where applicable.
3. **Consistent loading skeletons** across all components (some use spinners, some could use skeletons).
4. **Add progress indicators** for multi-step forms (e.g., CreateEvent with payment settings).
5. **Add keyboard shortcuts** for common actions (e.g., 'A' to attend, 'C' to cancel).
6. **Add hover tooltips** for icon buttons without labels.

---

## 9. FEEDBACK SYSTEM AUDIT

### Two-Tier Architecture

| Tier | Component | Purpose |
|------|-----------|---------|
| User submission | `EventFeedbackPage.jsx` + `EventFeedbackForm.jsx` | Users submit feedback within 7-day window. Multi-dimensional ratings (overall, organization, content, networking). |
| Admin analytics | `EventFeedbackReport.js` | Admins view aggregated feedback, individual responses, export CSV. |

### Canonical Modern Path

| Aspect | Finding |
|--------|---------|
| Component | `EventFeedbackPage.jsx` |
| Route | `/events/:id/feedback` |
| Guard | `ProtectedRoute` `access:events` |
| Form | `EventFeedbackForm.jsx` |
| RPC | `submit_event_feedback` |
| Deadline | 7 days after event end (`EventFeedbackPage.jsx:40-45`) |
| Deadline enforcement | UI check in `EventFeedbackPage.jsx` (`daysRemaining > 0`). No server-side check in RPC. |
| Rating dimensions | Overall, Organization, Content, Networking (1-5 stars). |
| Comments | Optional text comment. |
| Duplicate prevention | `onConflict` on `(event_id, user_id)` in RPC. |
| Edit after submit | Not supported. Form disabled after submission. |
| Admin view | `EventFeedbackReport.js` with aggregated stats and individual responses. |
| CSV export | `admin_get_event_feedback_csv` RPC. |

### Legacy Path

| Aspect | Finding |
|--------|---------|
| Component | `EventFeedback.js` (deprecated, orphaned) |
| Route | None (not reachable via routing) |
| Guard | None (if manually navigated) |
| Form | Inline form in legacy component |
| API | Direct write to `event_feedback` (lines 142-163) |
| Deadline enforcement | **None** — legacy component does not check 7-day window |
| Rating dimensions | Single overall rating (1-5). |
| Comments | Optional text comment. |
| Duplicate prevention | None (direct write). |
| Edit after submit | Not supported. |
| Risk | **P1** — bypasses RPC, bypasses deadline check, potential for duplicate feedback |

### Feedback Dashboard (Legacy)

| Aspect | Finding |
|--------|---------|
| Component | `EventFeedbackDashboard.js` |
| Route | `/events/:id/feedback-dashboard` (nested in `EventsPage.js:50-58`) |
| Guard | Only checks `user` existence. No `RequireCompleteProfile`, no role check. |
| Internal check | Component checks `organizer_id` and redirects if not organizer. |
| Risk | **P0** — weak route guard. Any authenticated user can reach component before redirect. |

### Recommendations

1. **Remove legacy files:** `EventFeedback.js` and `EventFeedbackDashboard.js`.
2. **Remove legacy route:** Delete `/events/:id/feedback-dashboard` from `EventsPage.js`.
3. **Add server-side deadline check:** Enforce 7-day window in `submit_event_feedback` RPC.
4. **Add feedback edit support:** Allow edits within the 7-day window using upsert in RPC.

---

## 10. PAYMENT SYSTEM AUDIT

### Payment Mode Architecture

| Mode | Description | Implementation |
|------|-------------|----------------|
| none | No payment required | `payment_mode = 'none'` in `event_payment_settings` |
| manual | Manual payment verification | `payment_mode = 'manual'` + `submit_event_payment` RPC + admin queue |
| mock | Mock payment for testing | `mockPaymentsEnabled` feature flag + instant confirmation |

### Feature Flags

| Flag | Source | Usage |
|------|--------|-------|
| `mockPaymentsEnabled` | `get_feature_flags` RPC | Controls visibility of "Use Mock Payment" button in `EventDetail.js` |

### Payment Flow

1. **Event creation:** Admin sets `payment_mode` and `payment_amount` in `CreateEvent.js`.
2. **User RSVP:** User clicks "Attend" on paid event.
3. **Payment record created:** `useMyEventPaymentRecord` hook creates pending record.
4. **Payment submission:** User submits proof via `submit_event_payment` RPC.
5. **Admin verification:** Admin reviews in `PaymentVerificationQueue.jsx` and clicks "Verify" or "Reject".
6. **Self-review guard:** RPC returns `null` if admin tries to verify own payment.
7. **Confirmation:** Admin clicks "Confirm" after verification.
8. **Status update:** Record status becomes `confirmed` or `rejected`.

### Payment RPCs

| RPC | Purpose | Input | Output | Security |
|-----|---------|-------|--------|----------|
| `get_event_payment_info` | Get payment settings for event | `p_event_id` | Payment settings object | Authenticated read |
| `submit_event_payment` | Submit payment proof | `p_event_id, p_proof_reference, p_proof_notes, p_proof_upload_url` | Updated payment record | Authenticated self-insert |
| `verify_event_payment` | Verify payment (admin) | `p_payment_id, p_decision, p_notes` | Updated payment record | Admin only + self-review guard |
| `confirm_event_payment` | Confirm payment (admin) | `p_payment_id` | Updated payment record | Admin only + self-review guard |

### RLS for Payment Tables

| Table | SELECT | INSERT | UPDATE | DELETE |
|-------|--------|--------|--------|--------|
| `event_payment_settings` | Organizer + admin | Organizer + admin | Organizer + admin | Organizer + admin |
| `event_payment_records` | Self + organizer + admin | Self only | Admin only (via RPC) | Not exposed |

### Storage for Payment Proofs

| Bucket | Policy | SELECT | INSERT | DELETE |
|--------|--------|--------|--------|--------|
| `payment-proofs` | `event-payments/*` | Self + organizer + admin | Self only | Not exposed |

### Payment Queue UI

| Component | Route | Guard | Features |
|-----------|-------|-------|----------|
| `PaymentVerificationQueue.jsx` | `/admin/payments` | `allowRoles=[admin,super_admin]` + `access:all` | Table of payment records, status badges, verify/reject/confirm buttons, notes input |

### Recommendations

1. **Add payment cancellation:** Allow users to cancel pending payment submissions.
2. **Add refund flow:** Admin-initiated refund with audit trail.
3. **Add payment reminders:** Email notifications for pending payments.
4. **Add payment history:** User view of all payment records with status.

---

## 11. ACCESSIBILITY AUDIT

### P1 Accessibility Issues

| Issue | Location | Impact | Fix |
|-------|----------|--------|-----|
| Missing `aria-label` on icon buttons | `EventCard.js` (edit/delete icons), `EventRow.js` (action icons) | Screen reader users cannot understand button purpose | Add `aria-label` to all icon-only buttons |
| No focus trap for modals | `EventDetail.js` (image modal, delete confirmation, attendees modal) | Keyboard users can tab outside modal | Add focus trap to all modals |
| Form errors not linked via `aria-describedby` | `CreateEvent.js`, `EditEvent.js`, `EventFeedbackForm.jsx` | Screen reader users may not see error messages | Link error messages to form fields |
| No focus restoration after modal close | All modals | Keyboard focus lost after modal closes | Restore focus to trigger element after close |

### P2 Accessibility Issues

| Issue | Location | Impact | Fix |
|-------|----------|--------|-----|
| Missing `aria-live` for toast notifications | Global toast system | Screen reader users may miss non-critical toasts | Add `aria-live="polite"` to toast container |
| Color contrast issues | Some badge colors (e.g., light green on white) | Low-vision users may not distinguish badges | Ensure WCAG AA contrast ratio |
| Missing `alt` text on some images | Event images in cards/rows | Screen reader users miss image context | Ensure all images have descriptive alt text |
| Keyboard navigation for tabs | `EventModerationPanel.jsx` | Keyboard users may not know tabs are navigable | Add arrow key support for tabs |
| Missing skip navigation link | Global | Keyboard users must tab through nav to reach content | Add "Skip to main content" link |

### Accessibility Strengths

| Strength | Location |
|----------|----------|
| Semantic HTML structure | All components use proper heading hierarchy |
| Form labels | All form inputs have associated labels |
| Button text | Action buttons have descriptive text |
| Focus indicators | Visible focus styles on interactive elements |
| Responsive design | Works with screen resize and zoom |

---

## 12. TEST COVERAGE AUDIT

### E2E Tests (Playwright)

| Test | File | Coverage |
|------|------|----------|
| Create event (admin) | `frontend/tests/e2e/create-event-admin.spec.ts` | Event creation flow with admin permissions |
| Create event (mock) | `frontend/tests/e2e/create-event-mock.spec.ts` | Event creation with mock payments |

### Test Gaps

| Gap | Priority | Description |
|-----|----------|-------------|
| RSVP flow | P2 | Test attend/cancel RSVP for regular users |
| Volunteer flow | P2 | Test volunteer checkbox toggle |
| Feedback submission | P1 | Test feedback form within deadline and after deadline |
| Payment submission | P1 | Test payment proof submission and verification |
| Payment self-review guard | P1 | Test that admin cannot verify own payment |
| Moderation approve/reject | P1 | Test moderation panel with approve/reject actions |
| Role-based route access | P1 | Test that non-admins cannot access admin routes |
| Legacy route blocking | P1 | Test that `/events/:id/feedback-dashboard` is properly guarded |
| Direct write bypass detection | P0 | Test that direct writes are blocked by RLS |
| Deadline enforcement | P1 | Test that feedback submission is blocked after 7 days |

### Unit Test Gaps

| Gap | Priority | Description |
|-----|----------|-------------|
| Permission logic | P1 | Test `derivePermissions` for events-related permissions |
| Feedback deadline calculation | P1 | Test `useEventComputedFlags` deadline math |
| Payment self-review guard | P1 | Test RPC self-review guard logic |
| RLS policies | P0 | Test that RLS policies correctly block unauthorized access |
| Form validation | P2 | Test CreateEvent and EditEvent form validation logic |

### Recommendations

1. **Add E2E tests** for RSVP, feedback, payment, and moderation flows.
2. **Add unit tests** for permission logic, deadline calculation, and RLS policies.
3. **Add regression tests** for role-based route access and self-review guards.
4. **Add visual regression tests** for UI consistency across components.

---

## 13. NOTIFICATION / EMAIL AUDIT

### Email Triggers

| Trigger | Function | Email Type | Best Effort? |
|---------|----------|------------|--------------|
| Event approved | `notifyEventApproved` | Notification to organizer | Yes (`try/catch`) |
| Event rejected | `notifyEventRejected` | Notification to organizer with reason | Yes (`try/catch`) |
| Event broadcast | `broadcastEventEmail` | Broadcast to all users | Yes (`try/catch`) |

### Email Implementation

| Aspect | Finding |
|--------|---------|
| Email service | Supabase Edge Functions (`notifyEventApproved`, `notifyEventRejected`, `broadcastEventEmail`) |
| Error handling | Best-effort with `try/catch` in `EventModerationPanel.jsx` |
| Retry logic | None |
| Email templates | Not reviewed in this audit (Edge Functions) |
| Unsubscribe mechanism | Not reviewed in this audit |

### Recommendations

1. **Add email notifications** for RSVP confirmations.
2. **Add email reminders** for upcoming events.
3. **Add email notifications** for payment status changes.
4. **Add email notifications** for feedback submission confirmation.
5. **Review Edge Functions** for email template quality and unsubscribe mechanisms.

---

## 14. DATA QUALITY AND DUPLICATE EVENT AUDIT

### Duplicate Detection

| Aspect | Finding |
|--------|---------|
| Duplicate event prevention | None in UI. Users can create events with identical titles/dates. |
| Duplicate attendee prevention | `onConflict` on `(event_id, user_id)` in `event_attendees` upsert. |
| Duplicate feedback prevention | `onConflict` on `(event_id, user_id)` in `submit_event_feedback` RPC. |
| Duplicate payment prevention | `onConflict` on `(event_id, user_id)` in `submit_event_payment` RPC. |

### Data Quality Issues

| Issue | Priority | Description |
|-------|----------|-------------|
| Unpersisted form fields | P1 | `requirements` and `amenities` collected in `CreateEvent.js` but not persisted |
| Missing validation | P2 | No uniqueness check on event title + date combination |
| Orphaned records | P2 | If event is deleted, attendee/RSVP/feedback/payment records may become orphaned (no cascade delete) |
| Soft delete | P2 | Events use hard delete. No soft delete for audit trail |

### Recommendations

1. **Persist `requirements` and `amenities`** in event creation/edit forms.
2. **Add uniqueness constraint** on `(title, start_date)` to prevent duplicate events.
3. **Add cascade delete** or soft delete to handle related records when event is deleted.
4. **Add data cleanup job** to remove orphaned records.

---

## 15. LEGACY AND DUPLICATE ROUTE AUDIT

### Duplicate Routes Summary

| Duplicate Path | Locations | Risk | Action |
|----------------|-----------|------|--------|
| `/events/create` | `App.js:270` | Low (legacy redirect) | Remove or add `<Navigate replace to="/events/new">` |
| `/events/new` | `App.js:271`, `EventsPage.js:19` | None (canonical) | Keep |
| `/events/edit/:id` | `App.js:269` | None (top-level) | Keep |
| `/events/:id/edit` | `EventsPage.js:30` | None (nested) | Keep |
| `/admin/events/:id/feedback` | `App.js:273`, `App.js:446` | **P0** (duplicate) | Remove line 446 |

### Legacy Routes

| Route | Location | Risk | Action |
|-------|----------|------|--------|
| `/events/:id/feedback-dashboard` | `EventsPage.js:50-58` | **P0** (weak guard) | Remove route, redirect to canonical paths |

### Legacy Files

| File | Status | Action |
|------|--------|--------|
| `Events.js` | Deprecated, zero importers | Delete |
| `EventDetails.js` | Deprecated, zero importers | Delete |
| `CreateEventForm.js` | Deprecated, zero importers | Delete |
| `EditEventForm.js` | Deprecated, zero importers | Delete |
| `EventFeedback.js` | Legacy, zero importers | Delete |
| `EventFeedbackDashboard.js` | Legacy, imported by `EventsPage.js` | Delete after removing route |

---

## 16. FINAL RECOMMENDATIONS

### Immediate Actions (P0)

1. **Remove duplicate route** `/admin/events/:id/feedback` at `App.js:446`.
2. **Remove legacy route** `/events/:id/feedback-dashboard` from `EventsPage.js`.
3. **Add internal admin role check** to `EventModerationPanel.jsx`.
4. **Add internal admin role check** to `EventFeedbackReport.js`.
5. **Add internal admin role check** to `PaymentVerificationQueue.jsx`.
6. **Convert moderation approve/reject to RPC** (create `approve_event` and `reject_event` RPCs with `SECURITY DEFINER` and audit logging).
7. **Convert event delete to RPC** (create `delete_event` RPC with `SECURITY DEFINER` and audit logging).
8. **Convert event create/edit to RPC** (create `create_event` and `update_event` RPCs with server-side validation).

### Short-term Actions (P1)

1. **Delete 6 legacy files** (`Events.js`, `EventDetails.js`, `CreateEventForm.js`, `EditEventForm.js`, `EventFeedback.js`, `EventFeedbackDashboard.js`).
2. **Remove duplicate create route** `/events/create` or add redirect to `/events/new`.
3. **Remove inline feedback submit functions** from `EventDetail.js` (lines 560-673).
4. **Persist `requirements` and `amenities`** in `CreateEvent.js` and `EditEvent.js`.
5. **Add server-side deadline check** to `submit_event_feedback` RPC.
6. **Add E2E tests** for RSVP, feedback, payment, and moderation flows.
7. **Add unit tests** for permission logic, deadline calculation, and self-review guards.
8. **Fix accessibility P1 issues** (aria-labels, focus traps, error linking).

### Medium-term Actions (P2)

1. **Add feedback edit support** within 7-day window.
2. **Add payment cancellation and refund flows**.
3. **Add email notifications** for RSVP, payment, and feedback events.
4. **Add uniqueness constraint** on event title + date.
5. **Add cascade delete or soft delete** for events.
6. **Fix accessibility P2 issues** (aria-live, color contrast, keyboard navigation).
7. **Add illustrations to empty states**.
8. **Add loading skeletons** for consistency.
9. **Add data cleanup job** for orphaned records.

### Long-term Actions (P3)

1. **Add event check-in flow** (scan QR code, mark attendance).
2. **Add event analytics dashboard** (attendance rates, feedback trends).
3. **Add event recommendation engine** (based on user interests).
4. **Add event calendar sync** (Google Calendar, Outlook).
5. **Add event waitlist** (for full events).
6. **Add event series** (recurring events).

---

## 7. CREATE/EDIT FORM DATA INTEGRITY AUDIT

### Source Files

| File | Lines | Purpose |
|------|-------|---------|
| `CreateEvent.js` | 1-1042 | Event creation form |
| `EditEvent.js` | 1-937 | Event edit form |

### Methodology

This audit compares:
1. **Form state fields** — initialized in `useState`
2. **Rendered UI fields** — visible inputs in JSX
3. **Persisted to `events` table** — columns in insert/update payload
4. **Persisted to `event_payment_settings`** — payment config table
5. **Loaded back in Edit** — fetched and populated into edit form
6. **Schema allowed list** — `filterValidFields` in EditEvent.js

### Field-by-Field Classification

| # | Form Field | Rendered in UI? | Persisted to `events`? | Persisted to `event_payment_settings`? | Loaded in Edit? | Schema Allowed? | Classification | Risk |
|---|-----------|-----------------|------------------------|------------------------------------------|-----------------|-----------------|----------------|------|
| 1 | `title` | ✅ Yes | ✅ `title` | ❌ N/A | ✅ Yes | ✅ Yes | **Stored & Displayed** | None |
| 2 | `description` | ✅ Yes | ✅ `description` | ❌ N/A | ✅ Yes | ✅ Yes | **Stored & Displayed** | None |
| 3 | `longDescription` | ✅ Yes | ❌ **NOT in CreateEvent insert** | ❌ N/A | ✅ `long_description` | ✅ Yes | **Collected but NOT persisted in Create** | **P1** |
| 4 | `category` | ✅ Yes | ✅ `category` | ❌ N/A | ✅ Yes | ✅ Yes | **Stored & Displayed** | None |
| 5 | `type` | ✅ Yes | ✅ `event_type` | ❌ N/A | ✅ Yes | ✅ Yes | **Stored & Displayed** | None |
| 6 | `date` | ✅ Yes | ✅ `start_date` (combined with startTime) | ❌ N/A | ✅ Yes | ✅ Yes | **Stored & Displayed** | None |
| 7 | `startTime` | ✅ Yes | ✅ `start_date` (combined with date) | ❌ N/A | ✅ Yes | ✅ Yes | **Stored & Displayed** | None |
| 8 | `endTime` | ✅ Yes | ✅ `end_date` (combined with date) | ❌ N/A | ✅ Yes | ✅ Yes | **Stored & Displayed** | None |
| 9 | `registrationDeadline` | ✅ Yes | ✅ `registration_deadline` | ❌ N/A | ✅ Yes | ✅ Yes | **Stored & Displayed** | None |
| 10 | `venue` | ✅ Yes | ✅ `venue` | ❌ N/A | ✅ Yes | ✅ Yes | **Stored & Displayed** | None |
| 11 | `address` | ✅ Yes (in-person only) | ✅ `address` | ❌ N/A | ✅ Yes | ✅ Yes | **Stored & Displayed** | None |
| 12 | `virtualLink` | ✅ Yes (virtual only) | ✅ `virtual_link` | ❌ N/A | ✅ Yes | ✅ Yes | **Stored & Displayed** | None |
| 13 | `maxAttendees` | ✅ Yes | ✅ `max_attendees` | ❌ N/A | ✅ Yes | ✅ Yes | **Stored & Displayed** | None |
| 14 | `price` | ✅ Yes (paid only) | ⚠️ `cost` (string) in Create; `price` (number) in Edit | ❌ N/A | ✅ Yes | ✅ Yes | **Stored & Displayed** | **P1 — column mismatch** |
| 15 | `priceType` | ✅ Yes | ⚠️ Derived to `has_cost` | ❌ N/A | ✅ Derived from `price` | ✅ `has_cost` | **Derived, not stored directly** | None |
| 16 | `hasCost` | ❌ No (form state only) | ⚠️ `has_cost` | ❌ N/A | ❌ No | ✅ Yes | **Derived, not user-editable** | None |
| 17 | `paymentMode` | ✅ Yes (paid + feature enabled) | ❌ No | ✅ `payment_mode` | ✅ Yes (from payment settings) | ❌ No (separate table) | **Stored in payment_settings** | None |
| 18 | `manualInstructions` | ✅ Yes (paid + feature enabled) | ❌ No | ✅ `manual_instructions` | ✅ Yes | ❌ No | **Stored in payment_settings** | None |
| 19 | `referenceLabel` | ✅ Yes (paid + feature enabled) | ❌ No | ✅ `reference_label` | ✅ Yes | ❌ No | **Stored in payment_settings** | None |
| 20 | `requiresProof` | ✅ Yes (paid + feature enabled) | ❌ No | ✅ `requires_proof` | ✅ Yes | ❌ No | **Stored in payment_settings** | None |
| 21 | `refundPolicy` | ✅ Yes (paid + feature enabled) | ❌ No | ✅ `refund_policy` | ✅ Yes | ❌ No | **Stored in payment_settings** | None |
| 22 | `requiresApproval` | ❌ **No UI** | ❌ **No** | ❌ No | ❌ No | ❌ No | **Dead field** | **P2** |
| 23 | `allowWaitingList` | ❌ **No UI** | ❌ **No** | ❌ No | ❌ No | ❌ No | **Dead field** | **P2** |
| 24 | `allowVolunteering` | ✅ Yes | ❌ **NOT in CreateEvent insert** | ❌ No | ❌ Not loaded from DB | ✅ `allow_volunteering` | **Collected but NOT persisted in Create** | **P1** |
| 25 | `tags` | ✅ Yes | ✅ `tags` (array) | ❌ N/A | ✅ Yes | ✅ Yes | **Stored & Displayed** | None |
| 26 | `organizerName` | ✅ Yes | ✅ `organizer_name` | ❌ N/A | ✅ Yes | ✅ Yes | **Stored & Displayed** | None |
| 27 | `organizerEmail` | ✅ Yes | ✅ `organizer_email` | ❌ N/A | ✅ Yes | ✅ Yes | **Stored & Displayed** | None |
| 28 | `organizerPhone` | ✅ Yes | ✅ `organizer_phone` | ❌ N/A | ✅ Yes | ✅ Yes | **Stored & Displayed** | None |
| 29 | `sponsorInfo` | ✅ Yes | ✅ `sponsor_info` | ❌ N/A | ✅ Yes | ✅ Yes | **Stored & Displayed** | None |
| 30 | `image` | ✅ Yes (file upload) | ⚠️ Uploaded to storage; path returned | ❌ N/A | ✅ `featured_image_url` displayed | ✅ `featured_image_url` | **Stored in Storage + DB** | None |
| 31 | `agenda` | ✅ Yes (dynamic list) | ✅ `agenda` (JSON array) | ❌ N/A | ✅ Yes | ✅ Yes | **Stored & Displayed** | None |
| 32 | `requirements` | ❌ **No UI** | ❌ **No** | ❌ No | ❌ No | ❌ No | **Dead field** | **P2** |
| 33 | `amenities` | ❌ **No UI** | ❌ **No** | ❌ No | ❌ No | ❌ No | **Dead field** | **P2** |

### Critical Data Integrity Bugs

#### Bug 1: `longDescription` collected but not persisted in CreateEvent

| Aspect | Detail |
|--------|--------|
| **Location** | `CreateEvent.js:349-382` (insert payload) |
| **Evidence** | `longDescription` is in form state (line 49), rendered in UI (lines 582-595), but **absent** from `eventData` insert payload |
| **EditEvent behavior** | `long_description` IS correctly persisted in EditEvent update (line 337) and loaded from DB (line 154) |
| **Impact** | Users enter detailed descriptions during creation; data is silently lost. Event created with NULL `long_description`. |
| **Fix** | Add `long_description: formData.longDescription.trim() || null` to CreateEvent insert payload. |
| **Priority** | **P1** |

#### Bug 2: `allowVolunteering` collected but not persisted in CreateEvent

| Aspect | Detail |
|--------|--------|
| **Location** | `CreateEvent.js:349-382` (insert payload) |
| **Evidence** | `allowVolunteering` is in form state (line 70), rendered as checkbox (lines 883-896), but **absent** from `eventData` insert payload. Schema column `allow_volunteering` exists (confirmed by `filterValidFields` line 317). |
| **EditEvent behavior** | `allow_volunteering` IS correctly persisted in EditEvent update (line 354) but **NOT loaded** from DB into edit form state (missing from `eventData` at lines 151-181). |
| **Impact** | Volunteer checkbox is always reset to `false` when editing. New events never have volunteering enabled regardless of checkbox. |
| **Fix** | Add `allow_volunteering: !!formData.allowVolunteering` to CreateEvent insert; add `allow_volunteering: data.allow_volunteering ?? false` to EditEvent fetch mapping. |
| **Priority** | **P1** |

#### Bug 3: `cost` vs `price` column mismatch between Create and Edit

| Aspect | Detail |
|--------|--------|
| **Location** | `CreateEvent.js:364` vs `EditEvent.js:351` |
| **Evidence** | CreateEvent inserts `cost: formData.priceType === 'free' ? '0' : formData.price.toString()` (string). EditEvent updates `price: parseFloat(formData.price)` (number). `filterValidFields` allows `price` but NOT `cost`. |
| **Impact** | CreateEvent may write to a `cost` column that EditEvent's filter strips out. If `cost` and `price` are different columns, data is inconsistent. If only `price` exists, CreateEvent writes to wrong column. |
| **Fix** | Audit DB schema to confirm column name; standardize to `price` (numeric) in both Create and Edit. |
| **Priority** | **P1** |

### Dead Fields (Collected in State, No UI, No Persistence)

| Field | Location in Form State | Evidence |
|-------|------------------------|----------|
| `requiresApproval` | `CreateEvent.js:68` | Initialized as `false`. No JSX input. No DB column. Not in insert. |
| `allowWaitingList` | `CreateEvent.js:69` | Initialized as `true`. No JSX input. No DB column. Not in insert. |
| `requirements` | `CreateEvent.js:78` | Initialized as `['']`. No JSX input. No DB column. Not in insert. |
| `amenities` | `CreateEvent.js:79` | Initialized as `['']`. No JSX input. No DB column. Not in insert. |

**Recommendation:** Remove dead fields from form state or implement them fully.

### EditEvent `filterValidFields` Safety Analysis

| Aspect | Finding |
|--------|---------|
| **Purpose** | Prevents schema drift by stripping unknown fields before update |
| **Allowed list** | 18 columns explicitly listed (lines 312-318) |
| **Risk** | If a legitimate field is missing from `allowed`, it is silently dropped without error |
| **Current gaps in allowed list** | None for existing persisted fields |
| **Dangerous pattern** | If `cost` is the actual DB column (not `price`), EditEvent silently drops `cost` because `cost` is not in `allowed` |
| **Verdict** | **SAFE but masks the cost/price mismatch bug** |

### Image Upload Non-Blocking Behavior

| Aspect | Finding |
|--------|---------|
| **CreateEvent behavior** | Event inserted first (lines 385-388), then image uploaded (lines 424-440). If image fails, toast says "Event created! (Cover image could not be uploaded)" and navigates away. |
| **EditEvent behavior** | Event updated first (lines 369-372), then image uploaded (lines 397-404). |
| **Race condition?** | No — event row exists before image upload. |
| **Orphaned storage?** | If edit replaces image, old image path is passed to `saveEventImage` for cleanup. |
| **Verdict** | **SAFE** — non-blocking pattern is correct. |

### Double-Submit Prevention

| Aspect | Finding |
|--------|---------|
| **CreateEvent** | `isSubmitting` state disables submit button (line 1022). Set to `true` at line 334, `false` in `finally` at line 451. |
| **EditEvent** | `isSubmitting` state disables submit button. Set to `true` at line 331, `false` in `finally` at line 416. |
| **Verdict** | **SAFE** — button disabled during submit. |

### Validation Gaps

| Validation | CreateEvent | EditEvent | Verdict |
|------------|-------------|-----------|---------|
| Title required | ✅ Yes | ✅ Yes | **OK** |
| Description required | ✅ Yes | ✅ Yes | **OK** |
| Date required | ✅ Yes | ✅ Yes | **OK** |
| Start time required | ✅ Yes | ✅ Yes | **OK** |
| End time required | ✅ Yes | ✅ Yes | **OK** |
| End time > start time | ❌ No | ✅ Yes (UTC comparison) | **P2** — CreateEvent lacks this check |
| Venue required (in-person) | ✅ Yes | ✅ Yes | **OK** |
| Address required (in-person) | ✅ Yes | ✅ Yes | **OK** |
| Virtual link required (virtual) | ✅ Yes | ✅ Yes | **OK** |
| Max attendees required | ✅ Yes | ❌ No | **P2** — EditEvent allows empty maxAttendees |
| Max attendees >= 1 | ✅ Yes | ❌ No | **P2** |
| Price valid for paid | ✅ Yes | ✅ Yes | **OK** |
| Organizer name required | ✅ Yes | ✅ Yes | **OK** |
| Organizer email required | ✅ Yes | ✅ Yes | **OK** |
| Organizer email format | ❌ No | ✅ Yes (regex) | **P2** — CreateEvent lacks email format check |
| Registration deadline <= event date | ❌ No | ✅ Yes | **P2** — CreateEvent lacks this check |
| Date not in past | ✅ Yes | ❌ No | **P2** — EditEvent allows past dates |

### Navigation After Save

| Action | Navigation | Verdict |
|--------|------------|---------|
| Create success | `/events` (list page) | **OK** |
| Edit success | `/events/${id}` (detail page) | **OK** |

### Summary of P1 Data Integrity Issues

1. **`longDescription` silently lost on create** — form collects it, insert omits it.
2. **`allowVolunteering` silently lost on create** — checkbox has no effect for new events.
3. **`allowVolunteering` not loaded in edit** — edit form always resets checkbox to false.
4. **`cost` vs `price` column mismatch** — Create uses `cost` (string), Edit uses `price` (number); `filterValidFields` may strip `cost`.

### Summary of P2 Data Integrity Issues

1. **`requiresApproval` dead field** — in form state, no UI, no DB column.
2. **`allowWaitingList` dead field** — in form state, no UI, no DB column.
3. **`requirements` dead field** — in form state, no UI, no DB column.
4. **`amenities` dead field** — in form state, no UI, no DB column.
5. **CreateEvent missing end-time > start-time validation**.
6. **CreateEvent missing organizer email format validation**.
7. **CreateEvent missing registration deadline <= event date validation**.
8. **EditEvent missing maxAttendees validation**.
9. **EditEvent missing date-not-in-past validation**.

---

## 17. HANDOFF PACKET

### Summary

The Events module is functionally complete for its defined existing scope but requires security hardening, route cleanup, legacy file removal, and UI/UX polish before production deployment.

### Key Deliverables

1. **Deep forensic discovery report** (this document, split into 3 parts).
2. **File inventory** (35 files classified by usage).
3. **Route map** (canonical, duplicate, and legacy routes).
4. **Permission matrix** (persona-based and action-based).
5. **Lifecycle audit** (event, attendee, payment, moderation).
6. **Direct write/RPC audit** (23 direct writes identified, 11 RPCs audited).
7. **RLS/storage audit** (6 tables and 2 storage buckets audited).
8. **UI/UX audit** (visual hierarchy, responsiveness, accessibility).
9. **Feedback system audit** (canonical vs legacy paths).
10. **Payment system audit** (manual/mock architecture, self-review guard).
11. **Test coverage audit** (2 E2E tests, multiple gaps identified).
12. **Prioritized recommendations** (P0-P3).

### Next Steps

1. **Review this report** with @FounderCEO and @FounderCTO.
2. **Approve P0 fixes** before proceeding to P1.
3. **Enter Fix Mode** to implement recommendations.
4. **Run regression tests** after each fix.
5. **Update documentation** as fixes are completed.

### Risks

| Risk | Mitigation |
|------|------------|
| Direct writes bypass audit | Convert to RPCs with `SECURITY DEFINER` |
| Weak route guards | Add internal role checks to components |
| Legacy code confusion | Delete all deprecated files |
| Missing deadline enforcement | Add server-side check in RPC |
| Accessibility non-compliance | Fix P1 accessibility issues |
| Test coverage gaps | Add E2E and unit tests |

### Success Criteria

- [ ] All P0 blockers resolved
- [ ] All P1 issues resolved
- [ ] All P2 accessibility issues resolved
- [ ] Test coverage increased to >80% for Events module
- [ ] No legacy files remain in codebase
- [ ] No duplicate routes remain
- [ ] All direct writes converted to RPCs (except safe self-writes)
- [ ] Accessibility audit passes WCAG AA
- [ ] Founder manual testing approved

---

**Report Generated:** 2026-06-12
**Auditor:** FADOS V4 Council
**Mode:** DEEP DISCOVERY ONLY — NO FILES EDITED
**Status:** READY FOR FIX MODE

*END OF PART 3*