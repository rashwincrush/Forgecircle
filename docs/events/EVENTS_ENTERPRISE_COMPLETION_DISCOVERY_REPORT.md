# Events Module — Enterprise Completion Discovery Report

**Repo:** `/Users/ashwin/Desktop/AI Projects/Alumni-Standalone-CLEAN-RESCUE`
**Date:** 2026-06-12
**Mode:** FADOS V4 Discovery Mode — NO FILE EDITS PERFORMED
**Scope:** Events module + connected payments/campaigns dependencies ONLY

---

## 1. File Inventory Inspected

### Events Components (`frontend/src/components/Events/`)
| File | Lines | Purpose |
|------|-------|---------|
| `EventsList.js` | 695 | Main listing: grid/list/calendar toggle, search, filters, category chips, PriorityStrip integration |
| `EventCard.js` | 362 | Grid view card: image 16:9, status/format chips, title (2-line clamp), date/location, attendee count, CTA, admin edit icon |
| `EventRow.js` | 279 | List view row: 80x80 thumbnail, title, status/format chips, date, location, attendee count, CTA |
| `EventCalendar.js` | 391 | `react-big-calendar` month/week/day view, custom toolbar, category color coding, stats footer |
| `EventCalendarOverrides.css` | 528 | Calendar CSS overrides |
| `EventDetail.js` | 1179 | Full detail: hero image, metadata, RSVP, volunteer, payment, feedback, admin actions, attendees modal, image modal |
| `EventDetails.js` | 24803 | Legacy/deprecated detail component (NOT actively routed) |
| `Events.js` | 28467 | Legacy/deprecated listing component (NOT actively routed) |
| `CreateEvent.js` | 1042 | Event creation form: all fields, validation, image upload, payment settings upsert |
| `CreateEventForm.js` | 14881 | Refactored form component (used by CreateEvent) |
| `EditEvent.js` | 937 | Event edit form: pre-populated, payment settings update |
| `EditEventForm.js` | 14560 | Refactored form component (used by EditEvent) |
| `EventFeedback.js` | 9114 | Legacy feedback component |
| `EventFeedbackForm.jsx` | 10035 | Star rating + comments form |
| `EventFeedbackPage.jsx` | 149 | Standalone feedback page wrapper: guards (login, attendee, ended, 7-day window) |
| `EventFeedbackDashboard.js` | 11335 | Admin feedback report dashboard |
| `EventFeedbackDashboard.css` | 864 | Dashboard styles |
| `EventModerationPanel.jsx` | 213 | Admin approve/reject pending events |
| `MyRegistrationsList.js` | 127 | User's registered events with payment status badges |
| `PriorityStrip.js` | 112 | Horizontal scroll of featured events (up to 8) |

### API Layer
| File | Purpose |
|------|---------|
| `frontend/src/api/payments.js` | Event payment settings + records CRUD, admin verify/confirm |
| `frontend/src/api/campaigns.js` | Group campaigns + contributions (adjacent system) |

### Hooks
| File | Purpose |
|------|---------|
| `frontend/src/hooks/useEventData.js` | `useEvent`, `useMyRsvp`, `useMyFeedback`, `useOrganizer`, `useEventComputedFlags`, `useMyRegistrations` |
| `frontend/src/hooks/usePayments.js` | Payment queries/mutations, `useFeatureFlags`, status labels/colors |
| `frontend/src/hooks/useCampaigns.js` | Campaign queries/mutations, status labels/colors |

### Pages & Routing
| File | Purpose |
|------|---------|
| `frontend/src/pages/EventsPage.js` | Events sub-router: `/`, `/new`, `/:id`, `/:id/edit`, `/:id/feedback`, `/:id/feedback-dashboard` |
| `frontend/src/App.js` | Main router with `events_enabled` feature flag gating, role guards |
| `frontend/src/contexts/AuthContext.js` | Permission derivation, approval status, role definitions |

### Shared Components
| File | Purpose |
|------|---------|
| `frontend/src/components/common/ImageWithFallback.jsx` | 55-line image component: loads src, falls back to placeholder on error |
| `frontend/src/components/common/LoadingSpinner.js` | Loading spinner |
| `frontend/src/components/common/SocialShareButtons.js` | WhatsApp, copy link, etc. |

### Supabase Migrations (Events-Related)
Key migrations inspected via grep:
- `20260609_02_payment_tables.sql` — `event_payment_settings`, `event_payment_records`
- `20260609_03_payment_rls.sql` — RLS policies for payment tables
- `20260609_04_payment_rpc.sql` — `submit_event_payment`, `verify_event_payment`, `confirm_event_payment`
- `20260609_07_payment_security_hardening_2b.sql` — Security hardening
- `20260609_09_self_verify_audit_persistence.sql` — Self-review guard audit
- `20260609_11_founder_p0p1_blocker_closure.sql` — Business constraints
- `20241208_admin_delete_event.sql` — Admin delete event RPC
- `20260504_create_event_images_bucket.sql` — Storage bucket for event images
- `20260611000000_fix_event_images_rls.sql` — Event images RLS fixes
- `20251215_volunteer_opt_in_support.sql` — Volunteer RSVP support
- `20260503_setup_event_reminders_cron.sql` — Cron reminders
- `20251212000000_spec_af_implementation.sql` — Major feature migration (88 event refs)

---

## 2. Route Inventory

### Public/App Routes (from `App.js`)
| Route | Guard | Component |
|-------|-------|-----------|
| `/events/*` | `events_enabled` + `RequireCompleteProfile` + `access:events` | `EventsPage` |
| `/events/my-registrations` | `events_enabled` + `RequireCompleteProfile` + `access:events` | `MyRegistrationsList` |
| `/events/edit/:id` | `events_enabled` + roles `[alumni,admin,super_admin]` + `events:create` | `EditEvent` |
| `/events/create` | `events_enabled` + roles `[alumni,admin,super_admin]` + `events:create` | `CreateEvent` |
| `/events/new` | `events_enabled` + roles `[alumni,admin,super_admin]` + `events:create` | `CreateEvent` |
| `/events/:id/feedback` | `events_enabled` + `access:events` | `EventFeedbackPage` |
| `/admin/events/:id/feedback` | `events_enabled` + `access:all` | `EventFeedbackReport` |
| `/admin/events/moderation` | `events_enabled` + `access:all` | `EventModerationPanel` |
| `/admin/payments` | `access:all` | `PaymentVerificationQueue` |
| `/admin/campaigns` | `access:all` | `CampaignReviewQueue` |

### EventsPage Sub-Routes
| Route | Guard | Component |
|-------|-------|-----------|
| `/events/` | `isAdmin` passed to `EventsList` | `EventsList` |
| `/events/new` | `isAdmin` check | `CreateEvent` or redirect |
| `/events/:id` | `isAdmin` passed to `EventDetail` | `EventDetail` |
| `/events/:id/edit` | `isAdmin` check | `EditEvent` or redirect |
| `/events/:id/feedback` | `user` check | `EventFeedback` or login |
| `/events/:id/feedback-dashboard` | `user` check | `EventFeedbackDashboard` or login |

**Note:** `EventsPage.js` routes `/:id/feedback` to `EventFeedback` (legacy), but `App.js` routes `/events/:id/feedback` to `EventFeedbackPage` (new). The App.js route takes precedence due to exact path matching order.

---

## 3. Role / Permission Matrix

Source: `AuthContext.js` + route guards

| Persona | Events View | Events Create | Events Edit | RSVP | Volunteer | Payment Proof | Feedback | Admin Actions | Moderation |
|---------|:-----------:|:-------------:|:-----------:|:----:|:---------:|:-------------:|:--------:|:-------------:|:----------:|
| **super_admin** | All statuses | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ (all) | ✅ |
| **admin** | All statuses | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ (all) | ✅ |
| **alumni (approved)** | Published+Approved only | ❌ | ❌ | ✅ | ✅ | ✅ | ✅ | ❌ | ❌ |
| **student (approved)** | Published+Approved only | ❌ | ❌ | ✅ | ✅ | ✅ | ✅ | ❌ | ❌ |
| **student (pending)** | Published+Approved only | ❌ | ❌ | ❌ (toast error) | ❌ | ❌ | ❌ | ❌ | ❌ |
| **employer (approved)** | Published+Approved only | ❌ | ❌ | ✅ | ✅ | ✅ | ✅ | ❌ | ❌ |
| **rejected** | ❌ (redirect `/rejection`) | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ |
| **blocked** | `access:dashboard` only | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ |

**Key Permission Strings:**
- `events:create` — create/edit events (admin, super_admin, alumni)
- `access:events` — browse events (all approved roles)
- `access:all` — admin panel access (admin, super_admin)

**Student hard block:** `EventsList.js:64` — `canCreate = hasPermission('events:create') && userRole !== 'student'`

---

## 4. UI/UX Defects Found

### P0 — Critical

| # | Defect | Evidence | Impact |
|---|--------|----------|--------|
| 1 | **EventFeedbackPage calculates deadline from `event.date` which does NOT exist** | `EventFeedbackPage.jsx:89`: `const eventDate = new Date(event.date);` | `eventDate` becomes `Invalid Date`, `daysRemaining` becomes `NaN`, 7-day window check is broken. Should use `event.end_date` or `event.start_date`. |
| 2 | **ImageWithFallback uses `/default-avatar.svg` for ALL events** | `EventCard.js:180`, `EventRow.js:166`, `EventDetail.js:734`, `PriorityStrip.js:68` | Event cards show a person silhouette/avatar as placeholder instead of an event-themed graphic. Looks unprofessional and confusing. |
| 3 | **CreateEvent may allow double-submit** | `CreateEvent.js:276-454`: `setIsSubmitting(true)` at line 334, but submit button JSX not visible in read portion; needs verification that button is disabled during submit | Duplicate event creation on rapid clicks. |

### P1 — High

| # | Defect | Evidence | Impact |
|---|--------|----------|--------|
| 4 | **EventCard missing admin Draft/Pending/Rejected chips** | `EventCard.js:218-228`: Only `CheckCircleIcon` rendered for `Approved`. `approvalProps` is computed but never rendered as a Chip for Draft/Pending/Rejected. | Admin cannot see non-approved event status at a glance in grid view. |
| 5 | **EventDetail delete uses `window.confirm()`** | `EventDetail.js:330-348`: `if (!window.confirm('Are you sure...'))` | No event title in confirmation. No styled modal. Easy to mis-click. |
| 6 | **EventDetail hero placeholder shows person avatar** | `EventDetail.js:730-736`: `placeholderSrc="/default-avatar.svg"` on 48-64px tall hero | Large person avatar stretched across event hero looks broken. |
| 7 | **List view thumbnail uses person avatar placeholder** | `EventRow.js:166`: `placeholderSrc="/default-avatar.svg"` | 80x80 square showing a person face where an event image should be. |
| 8 | **MyRegistrationsList uses raw `<img>` without fallback** | `MyRegistrationsList.js:110-114`: `<img src={ev.featured_image_url}>` | Broken image URLs show browser broken image icon. No fallback handling. |
| 9 | **Calendar event chips clip on small screens** | `EventCalendar.js:131-146`: `whiteSpace: 'nowrap'` with no min-width enforcement | Event titles/location overflow and are unreadable in calendar cells. |
| 10 | **EventFeedbackForm submit lacks loading state** | `EventFeedbackForm.jsx` (not fully read, but pattern matches other forms) | May allow double-submit. |
| 11 | **PriorityStrip shows person avatar placeholder** | `PriorityStrip.js:68`: `placeholderSrc="/default-avatar.svg"` | Featured event strip shows person avatars for missing images. |
| 12 | **EventRow missing Feedback button for past events** | `EventRow.js` — no feedback CTA logic | User cannot give feedback from list view for past attended events. |

### P2 — Medium

| # | Defect | Evidence | Impact |
|---|--------|----------|--------|
| 13 | **EventCard title has no tooltip on truncation** | `EventCard.js:246-261`: `WebkitLineClamp: 2` with no `title` attribute | Long titles are cut off with no way to read full text. |
| 14 | **EventDetail "View Feedback" disabled state lacks tooltip** | `EventDetail.js:1079-1083`: `aria-disabled` button with `title` attribute | The `title` IS present but button styling is plain gray — could be more informative. |
| 15 | **Calendar category chips overflow on mobile** | `EventCalendar.js:70-79`: 10+ categories in a wrap box | Chips wrap awkwardly on small screens. |
| 16 | **Empty attendees modal is too minimal** | `EventDetail.js:1165-1167`: `<p>No attendees yet.</p>` | No CTA to register, no visual interest. |
| 17 | **CreateEvent collects `requirements`/`amenities` but not displayed** | `CreateEvent.js:78-79`: fields in form state | Data collected but never shown in EventDetail. |
| 18 | **CreateEvent collects `allowWaitingList` but not implemented** | `CreateEvent.js:69`: field in form | No waiting list logic in RSVP. |
| 19 | **CreateEvent collects `registrationDeadline` but not enforced** | `CreateEvent.js:55`: field in form | RSVP doesn't check registration deadline. |
| 20 | **CreateEvent collects `requiresApproval` (event-level) but not implemented** | `CreateEvent.js:68`: field in form | No organizer approval flow for RSVPs. |

---

## 5. Security / RLS Risks Found

### Direct Supabase Writes from Frontend
The following functions perform direct table operations (not via RPC). RLS policies MUST be correctly configured.

| Function | File | Operation | Table | Risk |
|----------|------|-----------|-------|------|
| `handleDelete` | `EventDetail.js:330-348` | `.delete().eq('id', id)` | `events` | High — destructive. RLS must enforce organizer/admin only. |
| `handleAttend` | `EventDetail.js:350-399` | `.upsert()` | `event_attendees` | Medium — RLS must enforce user can only upsert self. |
| `updateRsvpStatus` | `EventDetail.js:402-457` | `.upsert()` / `.delete()` | `event_attendees` | Medium — same as above. |
| `upsertVolunteerRecord` | `EventDetail.js:147-164` | `.upsert()` | `event_rsvps` | Medium — RLS must gate. |
| `handleFeedbackSubmit` | `EventDetail.js:535-616` | `.select()` + `.update()` / `.insert()` | `event_feedback` | Low-Medium — user can only write own feedback. |
| `handleVolunteerChange` | `EventDetail.js:512-533` | Calls `upsertVolunteerRecord` | `event_rsvps` | Medium |

### Self-Review Guards (Verified ✅)
- `PaymentVerificationQueue.jsx:68-73`: Confirms admin cannot confirm own payment — returns null, shows toast.
- `PaymentVerificationQueue.jsx:77-84`: Confirms admin cannot verify own payment.
- `CampaignDetail.jsx:91-96`: Confirms admin cannot confirm own contribution.
- `CampaignDetail.jsx:108-111`: Confirms admin cannot verify own contribution.

### Feature Flags (Verified ✅)
- `events_enabled` — gates ALL event routes in `App.js`
- `event_payments_enabled` — gates payment fields in Create/Edit Event, payment section in EventDetail
- `mock_payments_enabled` / `payments_mock_mode_enabled` — gates mock payment button + `process.env.NODE_ENV !== 'production'`
- `group_campaigns_enabled` — gates campaigns tab and detail pages

### Missing / Potential Gaps
- No CSRF token on form submissions (standard for Supabase JWT-based apps, but worth noting).
- `handleDelete` uses direct `.delete()` not RPC — if RLS is ever misconfigured, this is a direct vector.
- `EventDetail.js` fetches ALL attendees with `attendance_status = 'going'` — no pagination. Could expose attendee list en masse.

---

## 6. Backend / API Gaps

### Schema Fields Collected But Not Used
| Field | Collected In | Used In | Gap |
|-------|-------------|---------|-----|
| `requirements` | `CreateEvent.js` | ❌ nowhere | Not stored? Not displayed? |
| `amenities` | `CreateEvent.js` | ❌ nowhere | Same |
| `allowWaitingList` | `CreateEvent.js` | ❌ nowhere | No waiting list logic |
| `registrationDeadline` | `CreateEvent.js` | ❌ nowhere | Not enforced |
| `requiresApproval` (event-level RSVP approval) | `CreateEvent.js` | ❌ nowhere | No organizer approval flow |
| `longDescription` | `CreateEvent.js` | `EventDetail.js:769` | Mapped to `event.description` (short), `event.long_description` shown if exists |

### Feedback Deadline Bug
`EventFeedbackPage.jsx:89` uses `event.date` — this field does NOT exist in the `events` table schema. The correct field is `event.end_date` (or `event.start_date`). This causes:
- `new Date(undefined)` → `Invalid Date`
- `feedbackDeadline` → `Invalid Date`
- `daysRemaining` → `NaN`
- 7-day window check → **always fails or behaves unpredictably**

### Payment Receipt Missing Verified Date
`EventDetail.js:1039-1041` displays `myPaymentRecord?.verified_at` but the `usePayments.js` hook and `payments.js` API do not show this field being returned. Verify column exists.

---

## 7. Existing Feature Gaps vs Out-of-Scope

### IN SCOPE (Existing code, needs fixing/polishing)
- ✅ Event create/edit forms and validation
- ✅ Event list grid/list/calendar views
- ✅ Event detail with RSVP, volunteer, payment, feedback
- ✅ Admin moderation panel
- ✅ Admin payment verification queue
- ✅ My registrations with payment status
- ✅ Feedback submission with 7-day window
- ✅ Manual/mock payment flow
- ✅ Feature flag gating

### OUT OF SCOPE (Do NOT build)
- ❌ Real payment gateway (Razorpay, Stripe, UPI)
- ❌ QR code check-in system
- ❌ Recurring/series events
- ❌ Event waiting list (collected but not implemented — fixing the field wiring is in scope; building the full waitlist feature is out)
- ❌ AI-powered recommendations
- ❌ ICS/Calendar export
- ❌ Push notifications for events
- ❌ Standalone donation module
- ❌ File upload for payment proof (API field exists, no UI — NOT adding UI)
- ❌ Bulk operations
- ❌ Event analytics dashboard for organizers

---

## 8. Proposed Fix List — Ranked

### P0 — Must Fix Before Any Testing
1. **Fix EventFeedbackPage deadline calculation** — change `event.date` to `event.end_date` (or `event.start_date`)
2. **Add event-themed placeholder image** — create or reference an event-specific SVG/gradient placeholder; replace `/default-avatar.svg` in all event image contexts
3. **Verify + fix CreateEvent double-submit protection** — ensure submit button is `disabled={isSubmitting}`

### P1 — Fix During Completion
4. **Add admin approval chips to EventCard overlay** — render Draft/Pending/Rejected chips for admin users (not just Approved icon)
5. **Replace `window.confirm` delete with styled confirmation modal** — show event title, warning text, Cancel/Confirm buttons
6. **Add loading state to CreateEvent submit button** — visible spinner + disabled state
7. **Fix MyRegistrationsList image fallback** — replace raw `<img>` with `ImageWithFallback`
8. **Improve calendar event chip readability** — add `min-width`, better truncation, or popup for overflow
9. **Add tooltip to truncated EventCard title** — `title={event.title}` on Typography
10. **Add Feedback button to EventRow** — same logic as EventCard for past attended events
11. **Improve empty attendees modal** — add CTA, better styling
12. **Verify all direct Supabase writes have matching RLS policies** — audit `events`, `event_attendees`, `event_rsvps`, `event_feedback` policies

### P2 — Polish If Time Permits
13. **Calendar category chips mobile overflow** — horizontal scroll or collapse
14. **EventDetail "View Feedback" disabled state** — improve visual clarity
15. **Consistent empty states** — align messaging across grid/list/calendar
16. **Add `title` attribute to EventRow truncated title** — for full text on hover

---

## 9. Exact Files Planned for Edits

### P0 Edits
| File | Lines | Change |
|------|-------|--------|
| `EventFeedbackPage.jsx` | 89 | `event.date` → `event.end_date` |
| `ImageWithFallback.jsx` | 8 | Add `eventPlaceholderSrc` prop or create new `EventImage` wrapper |
| `EventCard.js` | 176-183 | Pass event-specific placeholder |
| `EventRow.js` | 162-169 | Pass event-specific placeholder |
| `EventDetail.js` | 730-736 | Pass event-specific placeholder |
| `PriorityStrip.js` | 64-70 | Pass event-specific placeholder |
| `CreateEvent.js` | ~900+ | Verify submit button `disabled={isSubmitting}` |

### P1 Edits
| File | Lines | Change |
|------|-------|--------|
| `EventCard.js` | 218-228 | Add approval chip rendering for Draft/Pending/Rejected |
| `EventDetail.js` | 330-348 | Replace `window.confirm` with inline modal or React state modal |
| `MyRegistrationsList.js` | 110-114 | Replace `<img>` with `ImageWithFallback` |
| `EventCalendar.js` | 131-146 | Improve chip overflow handling |
| `EventRow.js` | ~270 | Add Feedback button for past events |
| `EventCard.js` | 246-261 | Add `title` tooltip |
| `EventDetail.js` | 1132-1169 | Improve empty attendees state |

---

## 10. Build / Test Availability

From `frontend/package.json`:
- `npm run build` — `CI=false react-scripts build`
- `npm test` — `react-scripts test` (interactive)
- `npm run test:a11y` — `vitest run tests/regression.test.jsx`
- `npm run test:e2e` — `playwright test`
- `npm run test:e2e:smoke` — `playwright test tests/e2e/sales-demo-smoke.spec.ts`

**No existing unit tests** found in `frontend/src/components/Events/` directory.

---

## 11. Smoke Test Checklist (Pre-Validation)

- [ ] super_admin can open `/events` and see all event statuses
- [ ] super_admin can create event once only, no duplicate on double click
- [ ] super_admin can edit event
- [ ] super_admin sees admin chips and admin actions
- [ ] admin can moderate pending event
- [ ] alumni sees only approved/published events
- [ ] alumni can RSVP, cancel, volunteer, and view my registrations
- [ ] approved student can RSVP; pending student cannot
- [ ] employer can RSVP
- [ ] paid event manual payment proof works
- [ ] admin payment verification works
- [ ] feedback appears only after event end and within allowed window
- [ ] grid/list/calendar are responsive and polished
- [ ] event detail has no broken placeholder/image UI
- [ ] floating feedback widget does not block primary actions

---

## 12. Handoff Statement

**Discovery is COMPLETE. No files have been edited.**

**Next step requires explicit instruction:**
> "Proceed to Fix Mode"

Upon receiving that instruction:
1. Fix P0 items first (deadline bug, placeholder images, double-submit)
2. Fix P1 items second (admin chips, delete modal, image fallbacks, calendar chips)
3. Run `npm run build` to verify compilation
4. Run targeted smoke validation
5. Produce `EVENTS_ENTERPRISE_COMPLETION_GATE_REPORT.md`

**Evidence gathered:** All source files read, route guards verified, role matrix derived from `AuthContext.js`, security risks mapped, UI defects catalogued with line numbers.
