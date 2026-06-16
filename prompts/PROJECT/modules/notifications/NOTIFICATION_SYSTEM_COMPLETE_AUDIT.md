# Notification System Complete Audit

**Repository:** Alumni-Standalone-CLEAN-RESCUE (FADOS V4)
**Audit Date:** 2026-06-12
**Auditors:** @DebugDeep + @DatabaseRLS + @SecurityAudit + @QAEngineer + @SaaSArchitect + @ProductManager + @UIUXAudit
**Mode:** Discovery Only (no edits)

---

## Table of Contents

1. [Executive Summary](#1-executive-summary)
2. [Database Layer](#2-database-layer)
3. [Frontend Layer](#3-frontend-layer)
4. [Edge Functions](#4-edge-functions)
5. [Realtime / WebSocket](#5-realtime--websocket)
6. [Notification Types x Channel Matrix](#6-notification-types--channel-matrix)
7. [Critical Gaps](#7-critical-gaps)
8. [Telegram Integration Plan](#8-telegram-integration-plan)
9. [Overhaul Implementation Order](#9-overhaul-implementation-order)
10. [Handoff Packet](#10-handoff-packet)

---

## 1. Executive Summary

| Metric | Value |
|--------|-------|
| Total DB notification types | 54 |
| Types frontend recognizes | 27 |
| Types silently filtered out | **27** |
| Edge functions sending notifications | 10 |
| Edge functions with NO auth check | **5** |
| Cron jobs running | 3 |
| DB triggers auto-creating notifications | **27** |
| In-app notifications | Yes |
| Email notifications | Yes (Resend) |
| Telegram / WhatsApp / SMS | **None** |
| Schema drift (multiple ID columns) | 3 (`recipient_id`, `profile_id`, `user_id`) |

**Verdict:** Feature-rich but fragmented. Production-ready for in-app, but significant security gaps, type mismatches, and missing external channels.

---

## 2. Database Layer

### 2.1 Core Tables

| Table | Purpose | Key Columns |
|-------|---------|-------------|
| `public.notifications` | In-app notification store | `id, recipient_id, type, title, message, link, metadata, is_read, read_at, created_at` |
| `public.notification_preferences` | Per-user toggle settings | `user_id, notification_type, in_app_enabled` |
| `public.email_queue` | Outbound email queue | `id, to_email, template_key, template_data, status, scheduled_at, attempts, idempotency_key` |
| `public.email_logs` | Email audit trail | `queue_id, template_key, recipient_email, provider_message_id, status, subject` |
| `public.email_templates` | Templated emails with approval workflow | `template_key, subject, html_content, from_email, category, is_active, is_approved, version` |
| `public.email_template_versions` | Template version history | `template_id, version_number, subject, html_content, changed_by` |
| `public.smtp_settings` | SMTP/Resend provider config | `provider_name, api_key, from_email, rate_limit_per_second, is_active` |
| `public.email_preferences` | Per-user email settings (quiet hours, timezone, categories) | `user_id, quiet_hours_enabled, quiet_hours_start/end, timezone` |
| `public.email_suppression` | Bounce/complaint suppression | `email, reason, bounce_code, suppressed_by` |
| `public.email_rate_limits` | Rate limit tracking | `bucket_key, count, window_start, window_end` |
| `public.mentorship_audit_log` | Separate mentorship audit trail | `actor_id, entity_type, entity_id, action, old_status, new_status, reason` |
| `public.notification_events` | Canonical event log before fan-out | `event_type, module, actor_profile_id, entity_table, entity_id, metadata` |
| `public.notification_audit` | Audit trail for notification lifecycle | `notification_id, event_type, metadata` |
| `public.notification_audit_log` | Delivery channel audit | `recipient_id, notification_type, sent_via[], success, error_message` |
| `public.admin_notifications` | Separate admin alert table | `notification_type, entity_type, entity_id, message, is_read` |

### 2.2 Views

| View | Purpose |
|------|---------|
| `public.bell_notifications` | Filters by preferences + `is_bell_worthy()` + derived links |
| `public.v_notification_prefs` | User-scoped preference view |
| `public.notification_stats` | Analytics: total_sent, read_count, unread_count, avg_read_time by type |

### 2.3 Canonical Notification Types (54 Total)

**Core (7):** `system`, `message`, `new_message`, `connection`, `connection_request`, `connection_accepted`

**Events (5):** `event`, `event_created`, `event_published`, `event_updated`, `event_reminder`

**Jobs (8):** `job`, `job_posted`, `job_approved`, `job_applied`, `job_application`, `job_application_status_change`, `job_delete_request`, `job_approval`

**Applications/Offers (6):** `application`, `application_status`, `application_withdrawn`, `offer_letter_received`, `offer_withdrawn`, `job_offer_response`

**Mentorship (13):** `mentorship`, `mentorship_request`, `mentorship_accepted`, `mentorship_request_accepted`, `mentorship_request_rejected`, `mentorship_request_expired`, `mentorship_request_created`, `mentorship_request_confirmation`, `mentorship_request_cancelled_by_user`, `mentorship_relationship_started`, `mentorship_relationship_completed`, `mentorship_relationship_terminated`, `mentorship_capacity_full`

**Groups (11):** `group`, `group_join_request`, `group_join_approved`, `group_join_rejected`, `group_membership_approved`, `group_membership_rejected`, `group_admin_risk`, `group_invite_received`, `group_invite_accepted`, `group_approved`, `group_rejected`, `group_deleted`

**Content (2):** `content_approved`, `content_rejected`

**Misc (2):** `resume`, `alert`

### 2.4 Key RPCs / Functions

| Function | Purpose | Security |
|----------|---------|----------|
| `create_notification()` | Canonical insert with type allowlist | SECURITY DEFINER |
| `notify_validated()` | Insert with legacy type mapping + metadata validation | SECURITY DEFINER |
| `get_notifications_paginated()` | Fetch with RLS + preference filtering | SECURITY DEFINER |
| `mark_notification_read()` | Mark single read with ownership check | SECURITY DEFINER |
| `mark_all_notifications_read()` | Bulk mark read | SECURITY DEFINER |
| `mark_notification_unread()` | Mark single unread | SECURITY DEFINER |
| `derive_notification_link()` | DB-side link routing fallback | IMMUTABLE |
| `validate_notification_metadata()` | Soft validation (warnings only) | IMMUTABLE |
| `map_legacy_notification_type()` | Legacy type canonicalization | IMMUTABLE |
| `notify_admin()` | Admin alert creation | SECURITY DEFINER |
| `notify_job_rejected()` | Job rejection notification | SECURITY DEFINER |
| `notify_admins_new_job()` | Admin alert for pending jobs | SECURITY DEFINER |
| `notify_mentor_request()` | Mentor request notification | SECURITY DEFINER |
| `notify_mentee_response()` | Mentorship response notification | SECURITY DEFINER |
| `notify_admins_new_mentor()` | Admin alert for mentor applicants | SECURITY DEFINER |
| `notify_account_approved()` | Account approval notification | SECURITY DEFINER |
| `send_event_reminders()` | 24h + 1h event reminder batch | SECURITY DEFINER |
| `process_email_queue()` | **MOCKED** -- marks sent without actually sending | SECURITY DEFINER |
| `invite_member_by_email()` | Group invite + notification | SECURITY DEFINER |
| `queue_email()` | Queues email for sending | SECURITY DEFINER |
| `should_deliver_in_app()` | Checks user preferences before inserting | Standard |
| `is_bell_worthy()` | Determines bell visibility by role/type | Standard |

### 2.5 Triggers That Auto-Create Notifications (27 Total)

| Trigger | Table | Event | Notification Type |
|---------|-------|-------|-------------------|
| `trg_connections_notify` | `connections` | INSERT | New connection |
| `trg_notify_connection_request` | `connections` | INSERT | `connection_request` |
| `trg_notify_connection_accepted` | `connections` | UPDATE | `connection_accepted` |
| `trg_dm_message_notify` | `dm_messages` | INSERT | New DM message |
| `trg_notify_mentorship_request` | `mentorship_requests` | INSERT | `mentorship_request` |
| `trg_notify_on_request_update` | `mentorship_requests` | UPDATE | Request status change |
| `trg_job_applications_notifications` | `job_applications` | INSERT/UPDATE | `job_applied`, `application_status` |
| `trg_jobs_notifications` | `jobs` | INSERT/UPDATE | `job_posted`, `job_approved` |
| `trg_mentorship_requests_notifications` | `mentorship_requests` | INSERT/UPDATE | Mentorship lifecycle |
| `trg_mentorship_relationships_notifications` | `mentorship_relationships` | INSERT/UPDATE | Relationship lifecycle |
| `trg_notify_admins_event` | `events` | INSERT | Admin alert |
| `event_attendee_invite_or_rsvp_ins_trg` | `event_attendees` | INSERT | RSVP/invite |
| `event_attendee_invite_or_rsvp_upd_trg` | `event_attendees` | UPDATE | RSVP update |
| `event_attendee_cancel_notify_trg` | `event_attendees` | DELETE | RSVP cancel |
| `trg_notify_event_rsvp` | `event_rsvps` | INSERT | RSVP |
| `event_feedback_notify_trg` | `event_feedback` | INSERT | Feedback |
| `event_owner_admin_notify_trg` | `events` | DELETE/UPDATE | Event changes |
| `group_memberships_pending_notify` | `group_memberships` | INSERT | Membership pending |
| `group_admin_risk_notify_trg` | `group_members` | INSERT/DELETE/UPDATE | Admin risk |
| `trg_notify_admins_on_gpr` | `group_post_reports` | INSERT | Post report |
| `trg_notify_admin_new_mentor` | `mentors` | INSERT/UPDATE | New mentor application |
| `trg_notify_requests` | `mentors` | UPDATE | Mentor rejection |
| `trg_profile_approval_notifications` | `profiles` | UPDATE | `profile_approved`, `profile_rejected` |
| `trg_group_join_request_notifications` | `group_join_requests` | INSERT | `group_join_request` |
| `fn_notifications_audit_insert` | `notifications` | INSERT | Audit trail |
| `notifications_ensure_recipient` | `notifications` | BEFORE INSERT | Validate recipient |
| `tg_notification_events_mentorship_fanout` | `notification_events` | INSERT | Mentorship fan-out |

### 2.6 RLS Policies

**`public.notifications`:**
- `SELECT`: `auth.uid() = recipient_id OR profile_id` (dual column check = schema drift risk)
- `UPDATE`: Same ownership check
- `INSERT`: `service_role` only
- **CRITICAL GAP:** 14+ overlapping/conflicting policies on this table

**`public.notification_preferences`:**
- `SELECT/INSERT/UPDATE`: `auth.uid() = user_id`

**`public.admin_notifications`:**
- `SELECT/UPDATE`: `is_admin()` only

### 2.7 Cron Jobs

| Job | Schedule | Purpose |
|-----|----------|---------|
| `process-job-alerts-hourly` | Every hour | AI job matching + notification creation |
| `send-weekly-digest-sunday` | Sunday 9 AM IST | Weekly job digest with AI intro |
| `event-reminders` | Every 15 minutes | 24h + 1h event reminder checks |

### 2.8 Security Gaps in Database Layer

1. **No foreign key constraints** on notifications table (recipient_id, sender_id, event_id, group_id)
2. **14+ overlapping RLS policies** on notifications table
3. **No DELETE policy** for users on their own notifications
4. **Multiple recipient ID columns** (recipient_id, profile_id, user_id) with inconsistent usage
5. **process_email_queue() is mocked** -- marks emails as sent without actually calling any provider
6. **No rate limiting** in notify() function
7. **Trigger functions silently fail** -- all catch exceptions and return NULL
8. **SMTP password stored as plaintext** (comment says encrypted, code shows plaintext)

---

## 3. Frontend Layer

### 3.1 Components (14 files)

| Component | File | Purpose | Status |
|-----------|------|---------|--------|
| `Bell` | `Bell.jsx` | Icon + badge + pulse animation | Active |
| `Bell` | `Bell.tsx` | TypeScript variant | Active |
| `NotificationBell` | `NotificationBell.js` | **DEPRECATED** -- uses old RPCs | Remove |
| `NotificationItem` | `NotificationItem.jsx` | Individual notification card | Active |
| `NotificationItem` | `NotificationItem.tsx` | TypeScript variant | Active |
| `NotificationsPanel` | `NotificationsPanel.jsx` | Dropdown with time grouping + filters | Active |
| `NotificationsPanel` | `NotificationsPanel.tsx` | TypeScript variant (minimal) | Active |
| `NotificationsPage` | `NotificationsPage.js` | Full page with tabs + connections + digest | Active |
| `Notifications` | `Notifications.js` | Alternative page | Legacy |
| `NotificationIcons` | `NotificationIcons.jsx` | Heroicons mapping | Active |
| `NotificationIcons` | `NotificationIcons.tsx` | TypeScript variant | Active |
| `DigestCard` | `DigestCard.jsx` | AI digest display | Active |
| `NotificationCenter` | `NotificationCenter.js` | Toast provider (react-hot-toast) | Active |
| `AdminNarrativeCard` | `AdminNarrativeCard.jsx` | Admin dashboard narrative | Minimal |

### 3.2 Hooks

| Hook | File | Purpose |
|------|------|---------|
| `useNotifications()` | `useNotifications.ts` | React Query + realtime + pagination + optimistic updates (411 lines) |
| `useBellUnreadCount()` | `useNotifications.ts` | Badge count query + realtime invalidation |
| `useAdminNotifications()` | `useNotifications.ts` | Admin-only alerts with severity filtering |
| `useNotification()` | `useNotification.js` | Toast helper (showSuccess/showError/showInfo) |

### 3.3 API / Utilities

| File | Purpose |
|------|---------|
| `api/notifications.ts` | Canonical TS API (397 lines): fetch, mark read/unread, link sanitization + derivation, admin API |
| `api/notifications.js` | Legacy JS version (152 lines) -- uses `onPostgresChangesOnce` |
| `utils/notificationRealtime.ts` | Realtime channel manager (64 lines) |
| `utils/notifications.js` | Legacy helpers (24 lines) |
| `utils/emailService.js` | Email service integration (851 lines) |

### 3.4 Frontend ALLOWED_TYPES (CRITICAL GAP)

The frontend only recognizes **25 types**:

```typescript
'system', 'connection', 'message',
'event', 'event_created', 'event_published', 'event_updated',
'job', 'job_posted', 'job_approved', 'job_applied',
'application', 'application_status',
'mentorship',
'group', 'group_join_request', 'group_membership_approved', 'group_membership_rejected',
'group_admin_risk', 'group_invite_received', 'group_invite_accepted',
'group_approved', 'group_rejected', 'group_deleted',
'alert'
```

**Missing from frontend (29 types):**
- `new_message`
- `connection_request`, `connection_accepted`
- `job_application`, `job_application_status_change`, `job_delete_request`, `job_approval`
- `application_withdrawn`
- `offer_letter_received`, `offer_withdrawn`, `job_offer_response`
- `mentorship_request`, `mentorship_accepted`, `mentorship_request_accepted`, `mentorship_request_rejected`, `mentorship_request_expired`, `mentorship_request_created`, `mentorship_request_confirmation`, `mentorship_request_cancelled_by_user`, `mentorship_relationship_started`, `mentorship_relationship_completed`, `mentorship_relationship_terminated`, `mentorship_capacity_full`
- `group_join_rejected`
- `content_approved`, `content_rejected`
- `resume`

### 3.5 Notification Flow

```
DB INSERT -> Realtime payload -> useNotifications invalidates cache
                                           |
                                    Bell badge updates
                                    Panel auto-refreshes
                                    (NO toast popup)
                                    (NO sound)
```

---

## 4. Edge Functions

### 4.1 Email Senders

| Edge Function | Channel | Auth Required | Notes |
|---------------|---------|---------------|-------|
| `send-resend-email` | Resend API | Bearer token | Secured |
| `send-templated-email` | Resend API | Bearer token | Secured |
| `send-job-notification` | Resend API | **NONE** | P0: Unprotected |
| `send-mentorship-notification` | Resend API | **NONE** | P0: Unprotected |
| `send-event-broadcast` | Resend (indirect) | **NONE** | P0: Unprotected |
| `send-event-reminders` | Resend (indirect) | **NONE** | P0: Unprotected |
| `send-weekly-digest` | Resend + Groq AI | **NONE** | P0: Unprotected |
| `email-worker` | Resend/SendGrid/SMTP | Service role | Queue processor |
| `email-webhook` | Inbound (Resend) | HMAC-SHA256 | Delivery tracking |
| `email-unsubscribe` | Inbound | Queue ID | Unsubscribe handling |
| `configure-smtp` | Config | Bearer + auth | Secured |

### 4.2 Non-Notification Edge Functions

| Function | Purpose |
|----------|---------|
| `admin-narrative` | Admin dashboard AI narrative |
| `graduation-transition-agent` | Alumni transition automation |
| `find-mentor-match` | Mentor matching |
| `google-calendar-integration` | Calendar sync |
| `ai-job-post-assistant` | Job posting AI |
| `check-job-fit` | Job fit scoring |
| `generate-profile` | Profile generation |
| `tone-rewrite` | Text rewriting |
| `set-role` | Role assignment |
| `admin-invite-user` | User invitation |
| `process-job-alerts-ai` | AI job matching |
| `process-email-action` | Email action link handler |

---

## 5. Realtime / WebSocket

**Channel:** `notifications:${userId}`
**Subscription:** `postgres_changes` on `public.notifications` filtered by `recipient_id=eq.${userId}`
**Events:** INSERT, UPDATE, DELETE

**Frontend behavior:**
1. New DB row -> Realtime payload -> useNotifications invalidates React Query cache -> Panel auto-refreshes
2. useBellUnreadCount also invalidates -> Badge updates
3. Bell.jsx shows pulsing blue dot when count increases
4. **NO toast popup on arrival**
5. **NO sound notification**

---

## 6. Notification Types x Channel Matrix

| Type | Module | Created By | In-App | Email | Toggleable | Routed |
|------|--------|------------|--------|-------|------------|--------|
| `system` | system | Various | Yes | No | Yes | Yes |
| `message` | messages | **NO TRIGGER** | Yes | No | Yes | No |
| `connection` | connections | Triggers | Yes | No | Yes | Yes |
| `connection_request` | connections | Triggers | Yes | No | Yes | Yes |
| `connection_accepted` | connections | Triggers | Yes | No | Yes | Yes |
| `event` | events | Triggers | Yes | No | Yes | Yes |
| `event_created` | events | Triggers | Yes | No | Yes | Yes |
| `event_published` | events | Triggers | Yes | No | Yes | Yes |
| `event_updated` | events | Triggers | Yes | No | Yes | Yes |
| `event_reminder` | events | Cron | Yes | No | Yes | Partial |
| `job` | jobs | Triggers | Yes | No | Yes | Yes |
| `job_posted` | jobs | Triggers | Yes | No | Yes | Yes |
| `job_approved` | jobs | Triggers | Yes | No | Yes | Yes |
| `job_applied` | jobs | Triggers | Yes | No | Yes | Yes |
| `job_application` | jobs | RPC | Yes | No | **No** | Yes |
| `job_application_status_change` | jobs | RPC | Yes | No | **No** | Yes |
| `job_delete_request` | jobs | Trigger | Yes | No | **No** | Yes |
| `job_approval` | jobs | Trigger | Yes | No | **No** | Yes |
| `application` | jobs | Trigger | Yes | No | Yes | Yes |
| `application_status` | jobs | Trigger | Yes | No | Yes | Yes |
| `application_withdrawn` | jobs | RPC | Yes | No | **No** | Yes |
| `offer_letter_received` | jobs | RPC | Yes | No | **No** | Yes |
| `offer_withdrawn` | jobs | RPC | Yes | No | **No** | Yes |
| `job_offer_response` | jobs | RPC | Yes | No | **No** | Yes |
| `mentorship` | mentorship | Triggers | Yes | No | Yes | Yes |
| `mentorship_request` | mentorship | Triggers | Yes | No | **No** | Yes |
| `mentorship_accepted` | mentorship | Triggers | Yes | No | **No** | Yes |
| `mentorship_request_accepted` | mentorship | Triggers | Yes | No | **No** | Yes |
| `mentorship_request_rejected` | mentorship | Triggers | Yes | No | **No** | Yes |
| `mentorship_request_expired` | mentorship | Triggers | Yes | No | **No** | Yes |
| `mentorship_request_created` | mentorship | Triggers | Yes | No | **No** | Yes |
| `mentorship_request_confirmation` | mentorship | Triggers | Yes | No | **No** | Yes |
| `mentorship_request_cancelled_by_user` | mentorship | Triggers | Yes | No | **No** | Yes |
| `mentorship_relationship_started` | mentorship | Triggers | Yes | No | **No** | Yes |
| `mentorship_relationship_completed` | mentorship | Triggers | Yes | No | **No** | Yes |
| `mentorship_relationship_terminated` | mentorship | Triggers | Yes | No | **No** | Yes |
| `mentorship_capacity_full` | mentorship | Trigger | Yes | No | **No** | Yes |
| `group` | groups | Triggers | Yes | No | Yes | Yes |
| `group_join_request` | groups | Triggers | Yes | No | Yes | Yes |
| `group_join_approved` | groups | Triggers | Yes | No | **No** | Yes |
| `group_join_rejected` | groups | Triggers | Yes | No | **No** | Yes |
| `group_membership_approved` | groups | Triggers | Yes | No | Yes | Yes |
| `group_membership_rejected` | groups | Triggers | Yes | No | Yes | Yes |
| `group_admin_risk` | groups | Triggers | Yes | No | Yes | Yes |
| `group_invite_received` | groups | Triggers | Yes | No | Yes | Yes |
| `group_invite_accepted` | groups | Triggers | Yes | No | Yes | Yes |
| `group_approved` | groups | Admin | Yes | No | Yes | Yes |
| `group_rejected` | groups | Admin | Yes | No | Yes | Yes |
| `group_deleted` | groups | Admin | Yes | No | Yes | Yes |
| `content_approved` | moderation | Trigger | Yes | No | **No** | No |
| `content_rejected` | moderation | Trigger | Yes | No | **No** | No |
| `resume` | jobs | **NO TRIGGER** | Yes | No | **No** | No |
| `alert` | system | Admin RPC | Yes | No | Yes | Yes |
| `profile_approved` | profile | Trigger | Yes | No | **No** | Partial |
| `profile_rejected` | profile | Trigger | Yes | No | **No** | Partial |

---

## 7. Critical Gaps

### P0 -- Security

| # | Issue | Impact | File |
|---|-------|--------|------|
| 1 | 5 edge functions have **NO auth check** | Anyone can spam emails | `send-job-notification`, `send-mentorship-notification`, `send-event-broadcast`, `send-event-reminders`, `send-weekly-digest` |
| 2 | `send-job-notification` has **hardcoded from address** | Domain mismatch risk | `noreply@circle.forgeash.in` |
| 3 | `process_email_queue()` is **mocked** | Marks sent without actually sending | `20260603_harden_search_path_functions.sql` |
| 4 | **No FK constraints** on notifications table | Orphaned records possible | Schema drift |
| 5 | **14+ overlapping RLS policies** on notifications | Policy conflicts, unexpected access | `20241209_harden_notifications_rls.sql` |
| 6 | **SMTP password stored as plaintext** | Credential exposure | `configure-smtp/index.ts` |

### P0 -- Schema Drift

| # | Issue | Impact |
|---|-------|--------|
| 7 | `notifications` table uses 3 different ID columns: `recipient_id`, `profile_id`, `user_id` | RLS checks both columns; rows inserted via `user_id`-only paths may be invisible |
| 8 | 27 of 54 notification types missing from frontend `ALLOWED_TYPES` | Notifications silently filtered out |

### P1 -- UX / Missing Features

| # | Issue | Impact |
|---|-------|--------|
| 9 | No toast/snackbar on realtime notification arrival | Users miss new notifications |
| 10 | No sound notification | Silent arrival |
| 11 | No email preferences UI | `email_preferences` table exists but no frontend |
| 12 | No mobile/push/Telegram/WhatsApp/SMS | Only email + in-app |
| 13 | Admin notification UI is minimal | Admins can't easily see critical alerts |
| 14 | `NotificationBell.js` deprecated but still in codebase | Confusion, console warnings |
| 15 | `is_bell_worthy()` function referenced but definition not found | Bell visibility inconsistent |

### P2 -- Minor

| # | Issue | Impact |
|---|-------|--------|
| 16 | Digest only covers jobs | No mentorship/event/connection digest |
| 17 | Missing `is_bell_worthy()` function definition | Notifications may show/hide inconsistently |
| 18 | `smart-digest-summary` edge function referenced but not found | Digest may fail silently |
| 19 | No notification expiration / cleanup job | Database bloat over time |
| 20 | Message/chat notifications have **NO trigger** | Users never notified of new messages |

---

## 8. Telegram Integration Plan

### 8.1 Why Telegram vs WhatsApp

| Factor | Telegram | WhatsApp Business API |
|--------|----------|----------------------|
| Cost | **Free** (Bot API) | Paid per message |
| Setup | Bot token + chat ID | Business verification required |
| API | Simple HTTP POST | More complex, rate-limited |
| Categories | Hashtags, chat folders, search | Limited native categorization |
| User control | Mute, folders, search | Basic mute only |

### 8.2 Architecture

```
User sends /start to Telegram Bot
    |
    v
Bot receives chat_id
    |
    v
User connects account via app UI
    |
    v
Save telegram_chat_id to profiles table
    |
    v
On notification event:
    |
    +---> Create in-app notification (existing)
    |
    +---> Send email (existing)
    |
    +---> Send Telegram message (NEW)
          |
          +---> Include hashtags: #Jobs #Mentorship #Events
          +---> Include link back to app
          +---> Markdown formatting
```

### 8.3 User Categorization in Telegram

**In-App Control (Recommended):**
- Per-category toggles in `NotificationSettings`: Jobs, Mentorship, Events, Connections, System Alerts
- Global "Send to Telegram" on/off switch
- Users opt-in via bot, then control everything from app UI

**Telegram Native Control:**
- **Hashtags** in messages: Users can search `#Jobs` or `#Mentorship` to filter
- **Chat Folders**: Users can create a "Forgecircle" folder
- **Pinned Messages**: Users can pin important notifications
- **Mute/Unmute**: Standard Telegram control

**Alternative: Telegram Forum Topics**
- Private forum group with topics: #jobs, #mentorship, #events
- Users join and mute specific topics
- More communal, less personal

### 8.4 Implementation Files Needed

| File | Purpose |
|------|---------|
| `supabase/functions/send-telegram-notification/index.ts` | Edge function calling Telegram Bot API |
| `supabase/migrations/20260612_add_telegram_chat_id.sql` | Add `telegram_chat_id` to profiles |
| `supabase/migrations/20260612_add_telegram_preferences.sql` | Add `telegram_enabled`, `telegram_categories` to notification_preferences |
| `frontend/src/pages/Settings/TelegramSettings.jsx` | Telegram connection + category toggles |
| Updates to existing edge functions | Add Telegram dispatch alongside email |

---

## 9. Overhaul Implementation Order

### Phase 1: Security & Critical Fixes (Week 1)

| Task | Effort | Priority |
|------|--------|----------|
| Add auth checks to 5 unprotected edge functions | 1h | P0 |
| Sync frontend `ALLOWED_TYPES` with all 54 DB types | 30m | P0 |
| Fix `notifications` table schema drift (unify ID columns) | 2h | P0 |
| Remove deprecated `NotificationBell.js` | 15m | P1 |
| Add toast on realtime notification arrival | 1h | P1 |

### Phase 2: Telegram (Week 2)

| Task | Effort |
|------|--------|
| Create `send-telegram-notification` Edge Function | 2h |
| Add `telegram_chat_id` to `profiles` | 30m |
| Add Telegram category toggles in `NotificationSettings` | 1h |
| Send Telegram in parallel with email | 2h |
| Add Telegram bot setup UI | 2h |

### Phase 3: Email Preferences UI (Week 3)

| Task | Effort |
|------|--------|
| Build `EmailPreferences` component | 3h |
| Wire to `email_preferences` table | 1h |
| Add quiet hours, timezone, per-category toggles | 2h |

### Phase 4: Polish (Week 4)

| Task | Effort |
|------|--------|
| Add sound notification option | 1h |
| Expand digest to mentorship/events/connections | 3h |
| Add browser push notifications | 4h |
| Create admin notifications panel | 3h |

---

## 10. Handoff Packet

### Files Requiring Changes

**Security Fixes:**
- `supabase/functions/send-job-notification/index.js` -- Add auth check
- `supabase/functions/send-mentorship-notification/index.js` -- Add auth check
- `supabase/functions/send-event-broadcast/index.js` -- Add auth check
- `supabase/functions/send-event-reminders/index.ts` -- Add auth check
- `supabase/functions/send-weekly-digest/index.ts` -- Add auth check

**Type Sync:**
- `frontend/src/api/notifications.ts` -- Update `CANONICAL_NOTIFICATION_TYPES`
- `frontend/src/api/notifications.js` -- Update `ALLOWED_TYPES`

**Schema:**
- `supabase/migrations/` -- New migration to unify `recipient_id`

**Telegram (New):**
- `supabase/functions/send-telegram-notification/index.ts`
- `supabase/migrations/20260612_add_telegram_chat_id.sql`
- `frontend/src/pages/Settings/TelegramSettings.jsx`

### Testing Checklist

- [ ] Test each notification function with invalid auth
- [ ] Test rate limiting with burst requests
- [ ] Test email queue processing
- [ ] Test webhook signature verification
- [ ] Test unsubscribe flow
- [ ] Test quiet hours rescheduling
- [ ] Test retry logic
- [ ] Test Telegram bot /start flow
- [ ] Test Telegram category toggles
- [ ] Test notification type coverage (all 54 types)

### Environment Variables

| Variable | Required For |
|----------|-------------|
| `RESEND_API_KEY` | Email sending |
| `RESEND_WEBHOOK_SECRET` | Webhook verification |
| `GROQ_API_KEY` | AI digest intro |
| `SUPABASE_URL` | All edge functions |
| `SUPABASE_SERVICE_ROLE_KEY` | All edge functions |
| `TELEGRAM_BOT_TOKEN` | Telegram notifications (NEW) |

---

---

## 11. Push Notifications Todo List (Added 2026-06-16)

> **Context:** The News module has a `news_push_notifications_enabled` feature flag (TIER_GATES: Plus/Enterprise/Employer Pro). This flag is currently **not wired** to any delivery mechanism. The following todo list tracks the work needed to enable browser + mobile push notifications for breaking news.

### Phase A: Infrastructure Setup
- [ ] Add `push_subscriptions` table migration (user_id, endpoint, p256dh, auth, created_at)
- [ ] Add RLS policies on `push_subscriptions` (user can CRUD own subscriptions)
- [ ] Generate VAPID keypair for Web Push (store in env: `VAPID_PUBLIC_KEY`, `VAPID_PRIVATE_KEY`)
- [ ] Create `supabase/functions/send-push-notification/index.ts` Edge Function
  - Accepts `{ user_ids[], title, body, icon, url }`
  - Reads subscriptions from `push_subscriptions`
  - Sends via `web-push` library
  - Cleans up expired subscriptions (410 Gone)

### Phase B: Frontend Integration
- [ ] Add `usePushNotifications()` hook in `frontend/src/hooks/`
  - Register service worker on app mount
  - Request permission via `Notification.requestPermission()`
  - Subscribe to push via `pushManager.subscribe()`
  - Store subscription in `push_subscriptions` table
- [ ] Add toggle in `NotificationSettings` page for "Breaking News Push Alerts"
- [ ] Wire `news_push_notifications_enabled` flag to gate the toggle UI

### Phase C: News Module Integration
- [ ] Add `sendNewsPushNotification()` helper in `frontend/src/api/news.js`
- [ ] Call helper in `AdminNewsPage` after publishing an article with `featured=true` or "breaking" tag
- [ ] Call helper in scheduled publishing trigger (`publish_scheduled_news()`) for auto-published featured articles

### Phase D: Mobile (Future)
- [ ] Add Capacitor Push Notifications plugin (if mobile app)
- [ ] Integrate Firebase Cloud Messaging (FCM) for Android
- [ ] Integrate Apple Push Notification Service (APNs) for iOS

### Dependencies
| Resource | Status |
|----------|--------|
| `news_push_notifications_enabled` flag | ✅ Exists in TIER_GATES |
| `VAPID_PUBLIC_KEY` env var | 🔴 Not set |
| `VAPID_PRIVATE_KEY` env var | 🔴 Not set |
| `web-push` npm package | 🔴 Not installed |
| Service worker file (`sw.js`) | 🔴 Not created |

---

*Generated by FADOS V4 Council Audit -- Discovery Mode*
*Ready for Fix Mode implementation*
