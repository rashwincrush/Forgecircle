# Eagle View: Notification & Email Workflow Map — Part 3
## System + Moderation + Channel Architecture + Mobile Push

**Generated:** 2026-08-03

---

## MODULE 6: SYSTEM (Account, Auth, News, Alumni Giving)

### 6.1 Account Approval / Rejection

| # | Action | Triggered By | Recipient | Notif Type | Internal (In-App) | External (Email) | Push | WhatsApp | Telegram |
|---|--------|-------------|-----------|------------|-------------------|------------------|------|----------|----------|
| 85 | User completes registration | User (new) | User (self) | `welcome_email` (no notif type) | ➖ | ✅ `welcome_email` (via `emailService.js` → `sendWelcomeEmail()` → `send-templated-email` edge function) | ➖ | ➖ | ➖ |
| 86 | Admin approves user profile | Admin / Super Admin | User | `profile_approved` | ✅ Bell + toast (success) | ✅ `account_approved` (via `emailService.js` → `sendAccountApprovedEmail()`) | ➖ | ➖ | ➖ |
| 87 | Admin rejects user profile | Admin / Super Admin | User | `profile_rejected` | ✅ Bell + toast (warning) | ✅ `account_rejected` (via `emailService.js` → `sendAccountRejectedEmail()`) | ➖ | ➖ | ➖ |
| 88 | Rejected user submits clarification | Rejected User | Admins | `clarification_submitted` | ✅ Bell (direct INSERT from `ClarificationModal.js`) | ➖ (in-app only) | ➖ | ➖ | ➖ |

### 6.2 Admin Invites

| # | Action | Triggered By | Recipient | Notif Type | Internal (In-App) | External (Email) | Push | WhatsApp | Telegram |
|---|--------|-------------|-----------|------------|-------------------|------------------|------|----------|----------|
| 89 | Admin invites another admin | Admin | Invitee | (no notif type — email only) | ➖ | ✅ `admin_invite` (via `emailService.js` → `sendAdminInviteEmail()` → `admin-invite-user` edge function) | ➖ | ➖ | ➖ |
| 90 | Platform owner provisions tenant | Platform Owner | New tenant owner | (no notif type — email only) | ➖ | ✅ (via `provision-tenant-owner` edge function) | ➖ | ➖ | ➖ |

### 6.3 Resume Updates

| # | Action | Triggered By | Recipient | Notif Type | Internal (In-App) | External (Email) | Push | WhatsApp | Telegram |
|---|--------|-------------|-----------|------------|-------------------|------------------|------|----------|----------|
| 91 | User updates resume | User | User (self) | `resume` | ➖ (NOT bell-worthy, P3_low) | ➖ (in-app only) | ➖ | ➖ | ➖ |

### 6.4 Content Moderation (System-level)

| # | Action | Triggered By | Recipient | Notif Type | Internal (In-App) | External (Email) | Push | WhatsApp | Telegram |
|---|--------|-------------|-----------|------------|-------------------|------------------|------|----------|----------|
| 92 | Content approved (generic) | System / Admin | Content creator | `content_approved` | ✅ Bell | ➖ (in-app only, P3_low) | ➖ | ➖ | ➖ |
| 93 | Content rejected (generic) | System / Admin | Content creator | `content_rejected` | ✅ Bell | ➖ (in-app only, P3_low) | ➖ | ➖ | ➖ |

### 6.5 News / Articles

| # | Action | Triggered By | Recipient | Notif Type | Internal (In-App) | External (Email) | Push | WhatsApp | Telegram |
|---|--------|-------------|-----------|------------|-------------------|------------------|------|----------|----------|
| 94 | News article published | Admin / Editor | All approved users | `news_published` | ➖ (NOT bell-worthy, P4_bulk) | ✅ `news_published` (via `notify_user` RPC from `news.js`) | ➖ | ➖ | ➖ |
| 95 | Group announcement (news) | Group Admin | Group members | `group` (announcement) | ✅ Bell (via `notify_user` RPC from `news.js`) | ➖ (in-app only) | ➖ | ➖ | ➖ |

### 6.6 Alumni Giving

| # | Action | Triggered By | Recipient | Notif Type | Internal (In-App) | External (Email) | Push | WhatsApp | Telegram |
|---|--------|-------------|-----------|------------|-------------------|------------------|------|----------|----------|
| 96 | Alumni submits contribution | Alumni | Admins | `alumni_giving_contribution` | ✅ Bell (via `notify_user` RPC from `alumniGiving.js`) | ✅ `alumni_giving_contribution` (in registry, but RPC doesn't enqueue email) | ➖ | ➖ | ➖ |

### 6.7 Security Alerts

| # | Action | Triggered By | Recipient | Notif Type | Internal (In-App) | External (Email) | Push | WhatsApp | Telegram |
|---|--------|-------------|-----------|------------|-------------------|------------------|------|----------|----------|
| 97 | Security anomaly detected | System (cron, every 5 min, via `security-alert` edge function) | Admins | `alert` | ✅ Bell + toast (critical, action required) | ➖ (optional for critical, via `detect_security_anomalies()` RPC) | ➖ | ➖ | ➖ |
| 98 | Incident notification | System | Affected users | (incident-specific) | ➖ | ✅ (via `send_incident_notification()` → `email_queue`) | ➖ | ➖ | ➖ |

---

## MODULE 7: MODERATION

### 7.1 User Moderation Lifecycle

| # | Action | Triggered By | Recipient | Notif Type | Internal (In-App) | External (Email) | Push | WhatsApp | Telegram |
|---|--------|-------------|-----------|------------|-------------------|------------------|------|----------|----------|
| 99 | User receives moderation warning | Admin / System | User | `moderation_warning` | ✅ Bell + toast (action required) | ✅ `moderation_warning` (in registry, but no trigger sends it) | ➖ | ➖ | ➖ |
| 100 | User is blocked/suspended | Admin / System | User | `moderation_blocked` | ✅ Bell + toast (warning) | ✅ `moderation_blocked` (in registry, but no trigger sends it) | ➖ | ➖ | ➖ |
| 101 | User is reinstated | Admin | User | `moderation_reinstated` | ✅ Bell + toast (success) | ✅ `moderation_reinstated` (in registry, but no trigger sends it) | ➖ | ➖ | ➖ |

### 7.2 Content Reporting

| # | Action | Triggered By | Recipient | Notif Type | Internal (In-App) | External (Email) | Push | WhatsApp | Telegram |
|---|--------|-------------|-----------|------------|-------------------|------------------|------|----------|----------|
| 102 | User reports content | Any user | Admins | `moderation_reported` | ✅ Bell (admin only, action required) | ➖ (in-app only, no email template) | ➖ | ➖ | ➖ |
| 103 | Moderation case escalated | System / Admin | Admins | `moderation_escalation` | ✅ Bell + toast (critical, action required) | ➖ (in-app only, no email template) | ➖ | ➖ | ➖ |

### 7.3 Risky Job Actions

| # | Action | Triggered By | Recipient | Notif Type | Internal (In-App) | External (Email) | Push | WhatsApp | Telegram |
|---|--------|-------------|-----------|------------|-------------------|------------------|------|----------|----------|
| 104 | Mass job deletions detected | System (scheduled `detect_risky_job_actions()`) | Admins | `alert` (High volume deletions) | ✅ Bell (via `notify_admin()`) | ➖ (in-app only) | ➖ | ➖ | ➖ |
| 105 | Unusual spike in rejections | System (scheduled) | Admins | `alert` (Unusual spike) | ✅ Bell (via `notify_admin()`) | ➖ (in-app only) | ➖ | ➖ | ➖ |

### ⚠️ MODERATION GAPS

1. **`moderation_warning`, `moderation_blocked`, `moderation_reinstated`:** Email templates exist in registry, but **no trigger or function sends these notifications**. They would need to be triggered by admin action (block/unblock user) — but no trigger is wired to the `profiles` table status changes.
2. **`moderation_reported`, `moderation_escalation`:** No email templates. Admin-only in-app. This is intentional — admins see these in the admin worklist.

---

## CHANNEL ARCHITECTURE — HOW EACH CHANNEL WORKS

### 1. INTERNAL: In-App Notifications (Bell + Toast)

**How it works:**
```
User Action → DB Trigger / RPC → INSERT INTO notifications → Supabase Realtime → Frontend
```

**Components:**
- **`notifications` table** — stores all in-app notifications
- **Supabase Realtime** — `postgres_changes` on `notifications` table, filtered by `user_id=eq.${userId}`
- **`Bell.tsx`** — notification bell component, shows unread count badge
- **`NotificationsPanel.tsx`** — dropdown panel showing paginated notifications (12 per page)
- **`useNotifications.ts`** — React Query hook for fetching + realtime subscription
- **`get_unread_notification_count` RPC** — for bell badge
- **`get_notifications_paginated` RPC** — for panel list
- **`react-hot-toast`** — toast notifications for `toast_worthy` types

**Bell visibility logic (`is_bell_worthy`):**
- Role-based filtering: admins see admin-audience types, students/alumni see general + group types, employers see general only, mentors see mentorship + message + event types
- `is_bell_visible` flag in registry controls whether notification appears in panel

**Toast logic:**
- `toast_worthy` flag in registry determines if a toast popup appears
- Frontend has hardcoded `toastWorthyTypes` Set that may diverge from registry
- Toast types: success (green), warning (amber), error (red), info (blue)

**Admin notifications:**
- Separate `admin_notifications` table (legacy) + `notifications` table with `audience='admin'` in metadata
- `get_admin_unread_count` RPC for admin bell
- Admins see both user-audience and admin-audience notifications

### 2. EXTERNAL: Email

**How it works (3 paths):**

#### Path A: Frontend → Edge Function → email_queue → email-worker (cron)
```
User Action → emailService.js → fetch('/functions/send-templated-email') 
  → INSERT INTO email_queue → email-worker (cron, every 1 min) 
  → SMTP/Resend → User's inbox
```

**Edge functions that send email:**
| Edge Function | Trigger | Templates |
|---------------|---------|-----------|
| `send-templated-email` | Manual (from emailService.js) | Any template from email_templates table |
| `send-event-broadcast` | Manual (admin approves event) | `event_broadcast` |
| `send-job-notification` | Manual (from emailService.js) | `jobs_application_submitted`, `jobs_application_confirmation`, `jobs_application_status_changed`, `jobs_approved`, `jobs_rejected` |
| `send-mentorship-notification` | Manual (from RequestMentorshipButton.jsx) | `mentorship_request`, `mentorship_response` |
| `send-resend-email` | Manual (admin only) | Custom HTML |
| `send-weekly-digest` | Cron (weekly) | Custom AI-generated |
| `admin-invite-user` | Manual (from InviteUsersPageNew.jsx) | `admin_invite` |
| `provision-tenant-owner` | Manual (from PlatformTenantSetupPage) | Tenant owner invitation |

**`email-worker` edge function (the queue processor):**
- Runs every 1 minute via Supabase cron
- Batch processes 50 emails per run
- Reads from `smtp_settings` table for provider config (SMTP/SendGrid/Resend/Plunk)
- Rate limiting via `email_rate_limits` table
- Quiet hours support (reschedules non-transactional emails)
- Suppression list checking (`email_suppression` table)
- Template rendering from `email_templates` table (mustache `{{variable}}` syntax)
- Idempotency key deduplication
- Feature flag guards per category (jobs_enabled, events_enabled, etc.)
- Delivery logging to `email_logs` table

#### Path B: DB Trigger → direct INSERT into email_queue
```
DB Trigger → INSERT INTO email_queue → email-worker (cron) → SMTP/Resend → User's inbox
```
**Only one trigger does this:** `trg_fn_notify_mentor_new_request` (mentorship request email)

#### Path C: dispatch_notification() → email_queue (NEW, not yet wired)
```
dispatch_notification() → should_send_via_channel_v2() → INSERT INTO email_queue 
  → email-worker (cron) → SMTP/Resend → User's inbox
```
**This is the new central function.** It auto-enqueues email based on `notification_type_registry.email_template_key`. But triggers/RPCs haven't been migrated to use it yet.

**Email webhooks (delivery tracking):**
- `email-webhook` edge function receives webhooks from Resend
- Handles: `email.delivered`, `email.bounced`, `email.complained`, `email.opened`, `email.clicked`
- Updates `email_logs` table
- Adds bounced/complained addresses to `email_suppression`

**Unsubscribe:**
- `email-unsubscribe` edge function handles unsubscribe links
- HMAC-SHA256 signature verification
- Adds to `email_suppression`, disables marketing in `email_preferences`
- Logs to `email_consent_audit` (GDPR compliance)

**Email action links:**
- `process-email-action` edge function handles approve/reject actions from email links
- High-entropy tokens, single-use enforcement

### 3. EXTERNAL: Push Notifications (Mobile — Android + iOS)

**Status: PARTIALLY IMPLEMENTED — backend in mock mode**

#### Mobile App (Flutter)
**File:** `apps/mobile/lib/core/notifications/push_notification_service.dart`

**Dependencies:**
- `firebase_core: ^3.0.0`
- `firebase_messaging: ^15.0.0`
- `flutter_local_notifications`

**How it works (mobile side):**
```
App starts → PushNotificationService.init() 
  → Request notification permissions 
  → Get FCM token (Android) / APNs token (iOS) 
  → Send token to backend via push_tokens table 
  → Listen for incoming push notifications
```

**Android notification channels:**
| Channel ID | Purpose |
|-----------|---------|
| `forgecircle_default` | General notifications |
| `forgecircle_messages` | Direct messages and group mentions |
| `forgecircle_jobs` | Job application updates and new job postings |
| `forgecircle_events` | Event reminders and start notifications |
| `forgecircle_admin` | Administrative announcements |

**iOS APNs:**
- Configured via `DarwinInitializationSettings`
- Uses Firebase unified API for both FCM and APNs
- APNs certificate must be configured in Firebase Console

**Notification types supported by mobile app:**
```dart
enum NotificationType {
  message, jobApplication, jobPosted, eventReminder, eventStarting,
  groupPost, groupMention, adminAnnouncement, mentorshipRequest, mentorshipAccepted
}
```

**Deep linking routes:**
| Type | Route |
|------|-------|
| message | `/messages/{conversationId}` |
| jobApplication / jobPosted | `/jobs/{jobId}` |
| eventReminder / eventStarting | `/events/{eventId}` |
| groupPost / groupMention | `/groups/{groupId}` |
| adminAnnouncement | `/dashboard` |
| mentorshipRequest / mentorshipAccepted | `/profile` |

**Token management:**
- `push_tokens` table: user_id, token, platform (android/ios), tenant_id, is_active
- RLS: tenant-scoped with platform admin override

**Backend dispatch (THE PROBLEM):**
- `send-external-notification` edge function can dispatch push
- **BUT:** When `notification_provider_configs.is_mock = true` for push, it logs to `push_mock_outbox` table instead of sending via FCM
- **No live FCM sending exists in the codebase**
- The `push_mock_outbox` is marked for retirement in EAGLE2 audit

**What's needed for live push:**
1. Set `notification_provider_configs.is_mock = false` for push channel
2. Implement FCM API call in `send-external-notification` edge function (or a dedicated push-worker)
3. Configure Firebase Server Key / Service Account in edge function secrets
4. Only `offer_letter_received` has push in `default_channels` — need to add push to more types

### 4. EXTERNAL: WhatsApp

**Status: STUB/MOCK MODE — not live**

**Edge functions:**
- `send-whatsapp-notification` — stub mode, logs to `whatsapp_mock_outbox`
- `whatsapp-webhook` — stub mode, logs to `whatsapp_webhook_log`

**Category-to-template mapping (defined but not active):**
```
account_security → security_alert
messages → new_message
connections → new_connection
jobs_applications → job_update
mentorship → mentorship_update
events → event_reminder
groups → group_notification
admin_system → admin_notice
```

**What's needed for live:**
- `WHATSAPP_PHONE_NUMBER_ID`, `WHATSAPP_ACCESS_TOKEN`, `WHATSAPP_BUSINESS_ID`
- `WHATSAPP_APP_SECRET`, `WHATSAPP_VERIFY_TOKEN`
- Meta WhatsApp Business API approval for template messages
- Set `notification_provider_configs.is_mock = false` for whatsapp

**Profile fields:** `whatsapp_phone`, `whatsapp_connected_at`

### 5. EXTERNAL: Telegram

**Status: SCHEMA-ONLY — no implementation**

**What exists:**
- `profiles` table fields: `telegram_chat_id`, `telegram_connected_at`, `telegram_username`
- `notification_provider_configs` table supports 'telegram' as channel key
- `trg_send_telegram_notification()` trigger function in schema (uses `pg_net` to HTTP POST)
- `should_send_via_channel_v2()` checks telegram preferences

**What's missing:**
- No Telegram edge function exists
- No Telegram bot implementation
- No webhook handler for Telegram
- The `trg_send_telegram_notification()` trigger would fail (no endpoint to POST to)
- `telegram_template` column in registry is NULL for all types

**What's needed:**
1. Create Telegram bot via BotFather
2. Implement `send-telegram-notification` edge function
3. Implement `telegram-webhook` edge function for inbound messages
4. Set bot token in secrets
5. Populate `telegram_template` column in registry for types that should use Telegram
6. Set `notification_provider_configs.enabled = true` for telegram

---

## CHANNEL PREFERENCE SYSTEM

### How user preferences work (`should_send_via_channel_v2()`)

```
dispatch_notification() → should_send_via_channel_v2(user_id, type, channel) 
  → Check notification_preferences table 
  → Check email_preferences table (for email channel)
  → Return boolean
```

**Severity bypass:**
- `P0_critical` and `P1_high` → **always sent** regardless of user preferences
- `P4_bulk` + email → **never sent** (bulk emails blocked)
- `P2_medium` and `P3_low` → respect user preferences

**Email-specific logic:**
- If user active within 5 minutes → skip email (they're in the app)
- If unread notification of same type exists → skip email (avoid spam)
- Quiet hours check (timezone-aware, default Asia/Kolkata)
- Admin default: `admin_system` category → in_app=true, email=false, telegram=true

**Per-category email preferences (`email_preferences` table):**
| Column | Controls |
|--------|---------|
| `transactional_enabled` | All transactional emails |
| `marketing_enabled` | Marketing emails |
| `job_alerts_enabled` | Job-related emails |
| `event_updates_enabled` | Event-related emails |
| `mentorship_enabled` | Mentorship emails |
| `messaging_enabled` | Message/connection emails |
| `newsletter_enabled` | Newsletter emails |

**Per-type preferences (`notification_preferences` table):**
| Column | Controls |
|--------|---------|
| `email_enabled` | Email for this specific type |
| `push_enabled` | Push for this specific type |
| `in_app_enabled` | In-app for this specific type |
| `telegram_enabled` | Telegram for this specific type |
| `digest_enabled` | Digest for this specific type |
| `frequency` | immediate, hourly, daily, weekly |
| `priority` | normal, high |

---

## ROLE-BASED NOTIFICATION MATRIX

### Who sees what in the bell?

| Role | Admin Status | Bell: User Types | Bell: Admin Types | Email: Admin System | Special |
|------|-------------|-----------------|-------------------|---------------------|--------|
| **Student** | No | General + Groups | ❌ | N/A | Job alerts, event updates |
| **Alumni** | No | General + Groups | ❌ | N/A | Connections, mentorship, giving |
| **Employer** | No | General only (no groups) | ❌ | N/A | Job applications, offers |
| **Mentor** (deprecated) | No | Mentorship + Message + Event + System + Alert | ❌ | N/A | Mentorship requests |
| **Placement Officer** | Yes (via perms) | General + Groups + Admin | ✅ | ❌ (in-app only) | `notify_admin()` with `p_include_placement_officer=true` |
| **Admin** | Yes | General + Groups + Admin | ✅ (alert, system, group_admin_risk, group_deleted, group_approved, group_rejected) | ❌ (in-app only for admin_system) | Full admin access |
| **Super Admin** | Yes | Same as Admin | ✅ | ❌ | Same as Admin |
| **Institute Owner** | Yes | Same as Admin | ✅ | ❌ | Tenant management |
| **Tenant Admin** | Yes | Same as Admin | ✅ | ❌ | Tenant management |
| **Platform Owner** | Yes | All | ✅ | ✅ (all channels) | Cross-tenant |
| **Platform Admin** | Yes | All | ✅ | ✅ | Cross-tenant |
| **Implementation Officer** | Yes | All | ✅ | ✅ | Platform operations |

### Role-specific email routing:

| Role | Default Email Behavior |
|------|----------------------|
| Student | Job alerts + event updates + transactional (welcome, profile approved/rejected) |
| Alumni | Connections + events + mentorship + giving + transactional |
| Employer | Job applications + offers + transactional |
| Mentor | Mentorship requests + responses |
| Placement Officer | Placement drives + job approvals (via `notify_admin` with flag) |
| Admin | ❌ No email for admin_system (in-app only, telegram=true) |
| Platform Owner/Admin | All channels enabled |

---

## COMPLETE EDGE FUNCTION INVENTORY (NOTIFICATION-RELATED)

| # | Edge Function | Trigger | Channels | Status |
|---|---------------|---------|----------|--------|
| 1 | `email-worker` | Cron (1 min) | Email | ✅ Live |
| 2 | `send-weekly-digest` | Cron (weekly) | Email | ✅ Live |
| 3 | `send-event-reminders` | Cron | Multi (via RPC) | ✅ Live |
| 4 | `send-event-broadcast` | Manual | Email | ✅ Live |
| 5 | `send-job-notification` | Manual | Email | ✅ Live |
| 6 | `send-mentorship-notification` | Manual | Email | ✅ Live |
| 7 | `send-templated-email` | Manual | Email | ✅ Live |
| 8 | `send-resend-email` | Manual (admin) | Email | ✅ Live |
| 9 | `send-external-notification` | Manual | Multi (email, push, whatsapp, sms, in_app) | ✅ Live (but push/whatsapp in mock) |
| 10 | `send-whatsapp-notification` | Manual | WhatsApp | ⏳ Stub |
| 11 | `whatsapp-webhook` | Webhook | WhatsApp inbound | ⏳ Stub |
| 12 | `email-webhook` | Webhook | Email status | ✅ Live |
| 13 | `email-unsubscribe` | Link click | Email action | ✅ Live |
| 14 | `process-email-action` | Link click | Email action | ✅ Live |
| 15 | `configure-smtp` | Manual | Config | ✅ Live |
| 16 | `security-alert` | Cron (5 min) | In-app | ✅ Live |
| 17 | `smart-digest-summary` | Manual | In-app (AI) | ✅ Live |
| 18 | `admin-invite-user` | Manual | Email | ✅ Live |
| 19 | `provision-tenant-owner` | Manual | Email | ✅ Live |

---

## SCHEDULED/CRON JOBS

| # | Job | Schedule | What it does |
|---|-----|----------|--------------|
| 1 | `email-worker` | Every 1 minute | Process email queue (50 emails/batch) |
| 2 | `send-weekly-digest` | Weekly | Send job alert digest emails |
| 3 | `send-event-reminders` | Daily/hourly | Trigger event reminder notifications |
| 4 | `security-alert` | Every 5 minutes | Detect security anomalies, alert admins |
| 5 | `detect_risky_job_actions()` | Scheduled | Detect mass deletions/rejections |
| 6 | `notify_mentorship_sessions_due_in_2h()` | Scheduled | Send 2-hour session reminders |
| 7 | `detect_security_anomalies()` | Scheduled (pg_cron) | Security anomaly detection |
