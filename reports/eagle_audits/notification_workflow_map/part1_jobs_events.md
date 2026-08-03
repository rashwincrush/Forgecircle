# Eagle View: Notification & Email Workflow Map — Part 1
## Jobs + Events Modules

**Generated:** 2026-08-03
**Source:** 4 parallel subagent investigations + live DB registry query (79 types, 68 templates)
**Scope:** Every action → every email → every notification → every channel, by role

---

## How to Read This Map

Each row = one user/system action. Columns show what fires across all channels.

| Column | Meaning |
|--------|--------|
| **Action** | What the user or system does |
| **Triggered By** | Which role performs the action |
| **Recipient** | Who receives the notification/email |
| **Notif Type** | The `type` in `notifications` table (registry key) |
| **Internal (In-App)** | Bell notification + toast — how it's delivered |
| **External (Email)** | Email template + how it's sent |
| **Push (Mobile)** | FCM/APNs push notification |
| **WhatsApp** | WhatsApp Business API (currently stub) |
| **Telegram** | Telegram bot (currently schema-only) |

**Channel legend:** ✅ = active, ⏳ = stub/mock, ❌ = not configured, ➖ = not applicable for this type

---

## MODULE 1: JOBS / APPLICATIONS

### 1.1 Job Posting Lifecycle

| # | Action | Triggered By | Recipient | Notif Type | Internal (In-App) | External (Email) | Push | WhatsApp | Telegram |
|---|--------|-------------|-----------|------------|-------------------|------------------|------|----------|----------|
| 1 | Employer posts a job | Employer / Admin | Admins | `job_posted` | ✅ Bell + admin worklist | ✅ `jobs_admin_new_pending` (via trigger `trg_jobs_notifications`) | ➖ | ➖ | ➖ |
| 2 | Employer posts a job | Employer / Admin | Employer (self) | `job_posted` (confirmation) | ✅ Bell | ✅ `jobs_posted_confirmation` (via `emailService.js` → `confirmJobPosted()`) | ➖ | ➖ | ➖ |
| 3 | Admin approves job | Admin / Super Admin | Employer | `job_approved` | ✅ Bell + toast (success) | ✅ `job_approved` (via trigger `trg_jobs_notifications`) | ➖ | ➖ | ➖ |
| 4 | Admin rejects job | Admin / Super Admin | Employer | `job_rejected` | ✅ Bell + toast (warning) | ✅ `job_rejected` (via trigger `trg_jobs_notifications`) | ➖ | ➖ | ➖ |
| 5 | Admin disables job | Admin / System | Employer | `job_disabled` | ✅ Bell | ✅ `job_disabled` (via trigger `trg_jobs_lifecycle_notifications`) | ➖ | ➖ | ➖ |
| 6 | Admin reactivates job | Admin | Employer | `job_reactivated` | ✅ Bell | ✅ `job_reactivated` (via trigger) | ➖ | ➖ | ➖ |
| 7 | Employer requests job deletion | Employer | Admins | `job_delete_request` | ✅ Bell (admin only) | ➖ (in-app only) | ➖ | ➖ | ➖ |
| 8 | Job linked to drive gets deactivated | System | Placement Officer / Admins | `alert` | ✅ Bell + toast (critical) | ➖ (in-app only) | ➖ | ➖ | ➖ |

### 1.2 Job Application Lifecycle

| # | Action | Triggered By | Recipient | Notif Type | Internal (In-App) | External (Email) | Push | WhatsApp | Telegram |
|---|--------|-------------|-----------|------------|-------------------|------------------|------|----------|----------|
| 9 | Student applies to job | Student / Alumni | Employer (job owner) | `job_applied` | ✅ Bell | ✅ `jobs_application_submitted` (via trigger `trg_job_applications_notifications`) | ➖ | ➖ | ➖ |
| 10 | Student applies to job | Student / Alumni | Employer (job owner) | `job_application` | ✅ Bell | ✅ `jobs_application_submitted` (via trigger `notify_new_job_application`) | ➖ | ➖ | ➖ |
| 11 | Student applies to job | Student / Alumni | Student (self) | `job_applied` (confirmation) | ✅ Bell | ✅ `jobs_application_submitted` (via edge function `send-job-notification`) | ➖ | ➖ | ➖ |
| 12 | Employer updates application status | Employer / Placement Officer | Student (applicant) | `application_status` | ✅ Bell + toast | ✅ `application_status_update` (via `notify_user` RPC from `placementApi.js`) | ➖ | ➖ | ➖ |
| 13 | Employer updates application status | Employer / Placement Officer | Student (applicant) | `job_application_status_change` | ✅ Bell + toast | ✅ `application_status_update` (via trigger `trg_job_applications_notifications`) | ➖ | ➖ | ➖ |
| 14 | Student withdraws application | Student | Employer | `application_withdrawn` | ✅ Bell | ✅ `application_withdrawn` (via trigger) | ➖ | ➖ | ➖ |

### 1.3 Interview Scheduling

| # | Action | Triggered By | Recipient | Notif Type | Internal (In-App) | External (Email) | Push | WhatsApp | Telegram |
|---|--------|-------------|-----------|------------|-------------------|------------------|------|----------|----------|
| 15 | Placement officer schedules interview | Placement Officer | Student (applicant) | `interview_scheduled` | ✅ Bell + toast (action required) | ✅ `interview_scheduled` (via `notify_user` RPC from `placementApi.js`) | ➖ | ➖ | ➖ |
| 16 | Placement officer reschedules interview | Placement Officer | Student (applicant) | `interview_scheduled` | ✅ Bell + toast | ✅ `interview_scheduled` (via `notify_user` RPC) | ➖ | ➖ | ➖ |

### 1.4 Offer Letters

| # | Action | Triggered By | Recipient | Notif Type | Internal (In-App) | External (Email) | Push | WhatsApp | Telegram |
|---|--------|-------------|-----------|------------|-------------------|------------------|------|----------|----------|
| 17 | Placement officer sends offer letter | Placement Officer | Student | `offer_letter_received` | ✅ Bell + toast (critical, action required) | ✅ `offer_letter_received` (via `notify_user` RPC) | ✅ **P0_critical → push channel** | ⏳ | ➖ |
| 18 | Employer withdraws offer | Employer / Placement Officer | Student | `offer_withdrawn` | ✅ Bell + toast (warning) | ✅ `offer_withdrawn` (via `notify_user` RPC) | ➖ | ➖ | ➖ |
| 19 | Offer expires (no response) | System (cron) | Student | `offer_expired` | ✅ Bell | ✅ `offer_expired` (in-app only, no email) | ➖ | ➖ | ➖ |
| 20 | Student accepts/rejects offer | Student | Employer / Placement Officer | `job_offer_response` | ✅ Bell + toast | ✅ `job_offer_response` (via `notify_user` RPC) | ➖ | ➖ | ➖ |

### 1.5 Placement Drives

| # | Action | Triggered By | Recipient | Notif Type | Internal (In-App) | External (Email) | Push | WhatsApp | Telegram |
|---|--------|-------------|-----------|------------|-------------------|------------------|------|----------|----------|
| 21 | Placement officer publishes drive | Placement Officer | All eligible students | `placement_drive_published` | ✅ Bell | ✅ `placement_drive_published` (via `notify_user` RPC) | ➖ | ➖ | ➖ |
| 22 | Placement officer sends bulk message | Placement Officer | Drive applicants | `alert` (via `send_drive_bulk_message` RPC) | ✅ Bell | ➖ (RPC handles messaging) | ➖ | ➖ | ➖ |

### 1.6 Job Deadline Alerts

| # | Action | Triggered By | Recipient | Notif Type | Internal (In-App) | External (Email) | Push | WhatsApp | Telegram |
|---|--------|-------------|-----------|------------|-------------------|------------------|------|----------|----------|
| 23 | Job deadline approaching (3 days) | System (cron) | Students who saved/bookmarked | `job_deadline_alert` | ✅ Bell + toast (warning) | ✅ `job_deadline_alert` | ➖ | ➖ | ➖ |

### 1.7 Job Referrals

| # | Action | Triggered By | Recipient | Notif Type | Internal (In-App) | External (Email) | Push | WhatsApp | Telegram |
|---|--------|-------------|-----------|------------|-------------------|------------------|------|----------|----------|
| 24 | Alumni refers student for a job | Alumni | Student | `referral_received` | ✅ Bell | ✅ `referral_received` (via `notify_user` RPC from `jobs.js`) | ➖ | ➖ | ➖ |
| 25 | Alumni refers student for a job | Alumni | Alumni (self, confirmation) | `alumni_referral` | ✅ Bell | ✅ `alumni_referral` (via `notify_user` RPC) | ➖ | ➖ | ➖ |

### 1.8 Weekly Job Digest

| # | Action | Triggered By | Recipient | Notif Type | Internal (In-App) | External (Email) | Push | WhatsApp | Telegram |
|---|--------|-------------|-----------|------------|-------------------|------------------|------|----------|----------|
| 26 | Weekly job alert digest | System (cron, weekly) | Users with active job alerts | `job_alert` (digest) | ➖ (no in-app) | ✅ Custom AI-generated email (via `send-weekly-digest` edge function, uses Resend API directly) | ➖ | ➖ | ➖ |

---

## MODULE 2: EVENTS

### 2.1 Event Creation & Approval

| # | Action | Triggered By | Recipient | Notif Type | Internal (In-App) | External (Email) | Push | WhatsApp | Telegram |
|---|--------|-------------|-----------|------------|-------------------|------------------|------|----------|----------|
| 27 | User creates event | Any authenticated user | Admins | `event_created` | ✅ Bell (admin) + admin worklist | ✅ `events_admin_new_pending` (via trigger `trg_fn_notify_admins_new_event` → digest) | ➖ | ➖ | ➖ |
| 28 | User creates event | Any authenticated user | Admins | `event_created` (admin_notifications table) | ✅ `admin_notifications` table (via `notify_admin_on_event_create`) | ➖ | ➖ | ➖ | ➖ |
| 29 | Admin approves event | Admin | Event organizer | `event_published` | ✅ Bell + toast (success) | ✅ `events_approved` (via `emailService.js` → `notifyEventApproved()`) | ➖ | ➖ | ➖ |
| 30 | Admin rejects event | Admin | Event organizer | `event_published` (rejected) | ✅ Bell | ✅ `events_rejected` (via `emailService.js` → `notifyEventRejected()`) | ➖ | ➖ | ➖ |
| 31 | Admin broadcasts approved event | Admin | All tenant members | (broadcast) | ➖ | ✅ `event_broadcast` (via `send-event-broadcast` edge function) | ➖ | ➖ | ➖ |

### 2.2 Event Updates

| # | Action | Triggered By | Recipient | Notif Type | Internal (In-App) | External (Email) | Push | WhatsApp | Telegram |
|---|--------|-------------|-----------|------------|-------------------|------------------|------|----------|----------|
| 32 | Event details updated | Organizer / Admin | Event organizer + Admins | `event_updated` | ✅ Bell | ✅ `events_updated` (via trigger `trg_event_owner_admin_notify`) | ➖ | ➖ | ➖ |
| 33 | Event cancelled/postponed | Organizer / Admin | All attendees | `event` (cancelled/postponed) | ✅ Bell (via trigger `trg_events_update_broadcast`) | ➖ (in-app only) | ➖ | ➖ | ➖ |
| 34 | Event time changed | Organizer / Admin | All attendees | `event` (time updated) | ✅ Bell | ➖ (in-app only) | ➖ | ➖ | ➖ |

### 2.3 Event RSVP

| # | Action | Triggered By | Recipient | Notif Type | Internal (In-App) | External (Email) | Push | WhatsApp | Telegram |
|---|--------|-------------|-----------|------------|-------------------|------------------|------|----------|----------|
| 35 | User RSVPs to event | Any authenticated user | User (self, confirmation) | `event` (RSVP confirmed) | ✅ Bell (via trigger `trg_event_attendee_invite_or_rsvp_notify`) | ✅ `events_rsvp_confirmation` (via `emailService.js` → `confirmEventRsvp()`) | ➖ | ➖ | ➖ |
| 36 | User cancels RSVP | User | User | `event` (RSVP cancelled) | ✅ Bell (via trigger `trg_event_attendee_cancel_notify`) | ➖ | ➖ | ➖ | ➖ |

### 2.4 Event Feedback

| # | Action | Triggered By | Recipient | Notif Type | Internal (In-App) | External (Email) | Push | WhatsApp | Telegram |
|---|--------|-------------|-----------|------------|-------------------|------------------|------|----------|----------|
| 37 | User submits event feedback | Attendee | Event organizer | `event` (feedback received) | ✅ Bell (via trigger `trg_event_feedback_notify`) | ✅ `event_feedback_submitted` (via `emailService.js` → `notifyEventFeedbackSubmitted()`) | ➖ | ➖ | ➖ |

### 2.5 Event Reminders

| # | Action | Triggered By | Recipient | Notif Type | Internal (In-App) | External (Email) | Push | WhatsApp | Telegram |
|---|--------|-------------|-----------|------------|-------------------|------------------|------|----------|----------|
| 38 | Event reminder (scheduled) | System (cron, via `send-event-reminders` edge function) | All attendees | `event_reminder` | ✅ Bell + toast | ✅ `events_reminder` (via `send_event_reminders()` RPC) | ➖ | ➖ | ➖ |

### 2.6 Reunion Reminders

| # | Action | Triggered By | Recipient | Notif Type | Internal (In-App) | External (Email) | Push | WhatsApp | Telegram |
|---|--------|-------------|-----------|------------|-------------------|------------------|------|----------|----------|
| 39 | Reunion reminder | System (cron) | Reunion participants | `reunion_reminder` | ✅ Bell + toast | ✅ `reunion_reminder` | ➖ | ➖ | ➖ |

---

## KEY FINDINGS — JOBS + EVENTS

### Email Sending Paths (3 distinct paths exist):

1. **DB Trigger → direct INSERT into `notifications`** (no email)
   - `trg_jobs_notifications`, `trg_job_applications_notifications`, `trg_jobs_lifecycle_notifications`
   - `trg_event_owner_admin_notify`, `trg_events_update_broadcast`, `trg_event_attendee_*`
   - These insert in-app notifications only. **Email is NOT sent** unless the frontend separately calls an email function.

2. **Frontend `emailService.js` → Edge Function → `email_queue`**
   - `confirmJobPosted()`, `notifyEventApproved()`, `notifyEventRejected()`, `confirmEventRsvp()`, `notifyEventFeedbackSubmitted()`
   - These call edge functions (`send-templated-email`, `send-event-broadcast`, `send-job-notification`) which insert into `email_queue`.
   - The `email-worker` edge function (cron, every minute) processes the queue and sends via SMTP/Resend.

3. **Frontend `notify_user` RPC → direct INSERT into `notifications`**
   - `placementApi.js` calls `notify_user` RPC for `application_status`, `interview_scheduled`, `offer_letter_received`, `placement_drive_published`, `referral_received`
   - These insert in-app notifications. **Email is NOT sent** by the RPC itself — email only fires if the frontend separately calls an email function OR if `dispatch_notification()` is used.

### ⚠️ GAP: Trigger functions do NOT enqueue emails

The DB trigger functions (`trg_jobs_notifications`, `trg_job_applications_notifications`, etc.) insert into `notifications` but do **NOT** insert into `email_queue`. This means:
- `job_approved` → in-app notification fires (trigger), but email only fires if frontend calls `emailService.js`
- `job_rejected` → same pattern
- `application_status` → same pattern

**The `dispatch_notification()` function we just built solves this** — it auto-enqueues email based on the registry's `email_template_key`. But the triggers haven't been migrated to use it yet.

### Push Notifications — Jobs/Events

- **Only `offer_letter_received`** has push in its `default_channels` (`['in_app', 'email', 'push']`)
- Mobile app supports `jobPosted`, `jobApplication`, `eventReminder`, `eventStarting` notification types
- **BUT:** Backend push dispatch is in **mock mode** (`push_mock_outbox`) — no live FCM sending
- The `send-external-notification` edge function can dispatch push, but it logs to mock outbox

### WhatsApp — Jobs/Events

- All job/event types have **no WhatsApp template** in the registry
- `send-whatsapp-notification` edge function is in **stub mode**
- Category mapping exists (`jobs_applications → job_update`, `events → event_reminder`) but not active

### Telegram — Jobs/Events

- `trg_send_telegram_notification()` trigger function exists in schema
- Uses `pg_net` to HTTP POST to an edge function
- **No Telegram edge function exists** — the HTTP call would fail
- Schema-only: `telegram_chat_id`, `telegram_username` fields on `profiles`
