# Notification Architecture & Anti-Bombardment Audit
**Date:** 2026-06-17
**Scope:** Full notification system audit, role/feature/channel mapping, anti-bombardment architecture, and addon-ready API roadmap
**Personas Used:** @DebugDeep + @DatabaseRLS + @SecurityAudit + @SaaSArchitect + @ProductManager + @QAEngineer
**Mode:** Discovery + Planning (no edits yet)

---

## 1. Executive Summary

| Component | Status | Evidence |
|-----------|--------|----------|
| In-app notifications | **Working** | `useNotifications.ts`, `Bell.tsx`, realtime subscriptions, preference panel, quiet hours, rate caps |
| Email (Resend API) | **Working** | `send-resend-email`, `email-worker`, `email_queue`, templates, quiet hours, suppression list |
| Telegram | **Integrated but UNWIRED** | Bot webhook exists, `send-telegram-notification` edge function exists, but **no trigger or RPC calls it** |
| WhatsApp | **Not present** | No code, no schema, no edge function |
| Push / FCM | **Not present** | Feature flag `news_push_notifications_enabled` exists, zero implementation |
| Admin batching / digest | **Not present** | Every trigger sends individually; 500 alumni registrations = potential 500 admin emails |
| Digest engine | **Partial schema only** | `daily_digest`/`weekly_digest` enum exists, but no cron job or aggregation logic consumes it |

**Verdict:** The foundation is enterprise-grade (preferences, delivery logs, rate limits, deduplication), but the **fan-out layer is incomplete**. Telegram is a "ghost channel" — all the pipes exist, nothing is connected. Admins are unprotected from volume spikes.

---

## 2. Current Roles & Their Notification Exposure

```
app_role_enum: student | alumni | employer | admin | super_admin
```

| Role | Volume Risk | Typical Trigger Sources |
|------|-------------|------------------------|
| `student` | Low | Mentorship requests, event RSVPs, job applications, group joins |
| `alumni` | Medium | Connection requests, mentorship lifecycle, job alerts, event reminders, group activity |
| `employer` | Medium | Job applications, offer letter responses, job approval/rejection |
| `admin` | **CRITICAL** | Pending user approvals, pending jobs, pending events, pending mentors, content flags, group risk alerts |
| `super_admin` | **CRITICAL** | Same as admin + system health, tenant alerts, security incidents |

### The 500-Alumni Scenario
If 500 students graduate and register as alumni on the same day:
- `profile_approved` / `profile_rejected` emails currently fire **per profile** via trigger
- Admin dashboard shows `pending_user_approvals` count, but **no batching prevents 500 individual email_queue inserts**
- No "digest window" exists to roll these into a single summary

---

## 3. WhatsApp Mock / Test APIs — Answered

### 3.1 Recommended: Twilio WhatsApp Sandbox (Dev/Test Only)
- **Cost:** Free. No time limit. 100 messages included on Twilio trial.
- **What it is:** A pre-configured test environment. You send messages to a shared Twilio number.
- **Limitations:** Cannot use custom business numbers. Messages include "Sent from a Twilio trial account."
- **Best for:** Prototyping your WhatsApp edge function, testing template formatting, validating user opt-in flow.
- **Docs:** https://www.twilio.com/docs/whatsapp/sandbox

### 3.2 Alternative: Meta WhatsApp Cloud API (Free Tier)
- **Cost:** Free for first 1,000 user-initiated conversations/month.
- **What it is:** The production API from Meta. Requires Facebook Business verification for full use, but developer mode works immediately.
- **Best for:** Production-like testing with real WhatsApp numbers.
- **Limitations:** Template messages must be pre-approved by Meta before sending.

### 3.3 For Automated Unit Tests: Mock Server Approach
```typescript
// Mock WhatsApp API for CI/testing (no external calls)
// You can spin this up as a local Deno/Node server during test runs

const mockWhatsAppApi = {
  sendMessage: async (phone: string, template: string, vars: object) => {
    // Store in test DB table `whatsapp_mock_outbox`
    // Return fake message_id
    return { messageId: `mock_${Date.now()}`, status: 'sent' };
  }
};
```

**Recommendation:** Use **Twilio Sandbox** for manual integration testing and **Meta Cloud API dev mode** for staging. Build a `whatsapp_mock_outbox` table for E2E tests so no real messages leave the system in CI.

---

## 4. FCM / Push Notification Configuration Roadmap

### 4.1 What You Need to Configure

| Step | Action | Effort |
|------|--------|--------|
| 1 | Create Firebase project + enable Cloud Messaging | 15 min |
| 2 | Add `firebase-messaging-sw.js` to frontend public folder | 30 min |
| 3 | Generate VAPID key pair (for web push) in Firebase Console | 5 min |
| 4 | Store `VAPID_PUBLIC_KEY` in frontend env, `VAPID_PRIVATE_KEY` in Supabase secrets | 5 min |
| 5 | Add `push_tokens` table: `user_id, token, device_type, created_at` | 15 min |
| 6 | Create `send-push-notification` edge function using `web-push` library or FCM HTTP v1 API | 2 hrs |
| 7 | Wire into `should_send_via_channel()` as channel = 'push' | 30 min |
| 8 | Add push toggle to `NotificationSettings.jsx` | 30 min |

### 4.2 Addon-Ready Pattern (So You Just "Plug In" Later)
Create a generic `send_external_notification` edge function now that accepts `channel` as a parameter:

```typescript
// supabase/functions/send-external-notification/index.ts
// Channels: 'email' | 'telegram' | 'push' | 'whatsapp' | 'sms'
// This function is a NO-OP for channels not yet configured.
// When you add a channel, you only add a handler here.
```

**Benefit:** When you want WhatsApp later, you add a `case 'whatsapp':` branch. No other code changes.

---

## 5. Anti-Bombardment Deep Dive — How the Best ERPs Handle This

### 5.1 What Salesforce / Workday / ERPNext Do

| Technique | How It Works | Where to Apply |
|-----------|--------------|----------------|
| **Queue-Based Digest** | Notifications accumulate in a queue for 15-60 min, then roll into one email | Admin approvals, job applications, event RSVPs |
| **Threshold Alerts** | "You have 47 items awaiting approval" instead of 47 emails | `admin_system` category |
| **Batch Window (Sliding)** | First event starts a timer; all similar events within window are batched | Mentorship requests, connection requests |
| **Silent Hours + Priority** | Critical = immediate. Normal = hold until 9 AM local time | Already partially implemented (quiet hours) |
| **Inbox-First, Email-Second** | Always create in-app notification. Email only if unread after X hours | All non-critical categories |
| **Admin Worklist Pattern** | No email at all for bulk items. Just update the dashboard badge count. | Pending approvals, flagged content |
| **Escalation Rules** | If admin ignores digest for 4 hours, escalate to immediate | High-priority security alerts |

### 5.2 Top 5 Recommendations for ForgeCircle

#### R1: Implement Sliding-Window Batching for Admin Alerts
Instead of `notify_admins_new_job()` sending one email per job, use this logic:

```
On first unapproved job:
  Start 30-minute window
  Do NOT send email yet
  
On window expiry:
  Count unapproved jobs in window
  Send ONE email: "You have 12 jobs awaiting approval"
  
On manual dashboard check:
  Cancel pending window email (already seen)
```

#### R2: Replace Per-Item Admin Emails with "Worklist Notifications"
For `pending_user_approvals`, `pending_job_approvals`, `pending_event_approvals`:
- **In-app:** Always show exact count on dashboard
- **Email:** Send at most ONE per day: "Daily Summary: 43 items need your attention"
- **Never:** Individual emails per registration

#### R3: Smart Digest for Non-Critical Categories
Categories `groups`, `events`, `connections` should default to `daily_digest` for email, not `immediate`.

#### R4: Alumni-Registration Flood Control
When bulk imports or graduation-day registrations happen:
- Cap admin emails to 1 per hour for `account_security` category
- Use `check_category_frequency_cap()` with `p_max_per_hour = 1` for admin email channel

#### R5: "Read Receipt Delay" for Email
Only send an email if the in-app notification remains unread after 30 minutes. This prevents email spam when the admin is already active in the app.

---

## 6. Role x Feature x Module Notification Matrix

### Legend
- **II** = In-app (Immediate)
- **EI** = Email (Immediate)
- **ED** = Email (Digest)
- **TG** = Telegram
- **P** = Push (future)
- **Crit** = Critical priority
- **Imp** = Important priority
- **Norm** = Normal priority
- **Low** = Low priority

---

### 6.1 Auth & Onboarding

| Event | Student | Alumni | Employer | Admin | Channels | Priority | Batch Strategy |
|-------|---------|--------|----------|-------|----------|----------|----------------|
| Registration submitted | II | II | II | II | in-app | Norm | Immediate |
| Profile approved | II, EI | II, EI | II, EI | — | in-app + email | Imp | Immediate (user only) |
| Profile rejected | II, EI | II, EI | II, EI | — | in-app + email | Imp | Immediate (user only) |
| 500 registrations pending | — | — | — | II, ED | in-app + digest | Norm | **Daily digest only** |
| Admin invite received | — | — | — | II, EI | in-app + email | Crit | Immediate |

---

### 6.2 Directory

| Event | Student | Alumni | Employer | Admin | Channels | Priority | Batch Strategy |
|-------|---------|--------|----------|-------|----------|----------|----------------|
| Profile viewed (analytics) | — | II | — | — | in-app | Low | Digest (weekly) |
| Privacy violation flagged | — | — | — | II, EI | in-app + email | Crit | Immediate |
| Bulk import complete | — | — | — | II, ED | in-app + digest | Norm | Immediate once |

---

### 6.3 Jobs & Applications

| Event | Student | Alumni | Employer | Admin | Channels | Priority | Batch Strategy |
|-------|---------|--------|----------|-------|----------|----------|----------------|
| Job posted (pending) | — | — | II | II, ED | in-app + digest | Norm | **Admin: digest** |
| Job approved | — | — | II, EI | — | in-app + email | Imp | Immediate |
| Job rejected | — | — | II, EI | — | in-app + email | Imp | Immediate |
| New application | — | II | II, EI | — | in-app + email | Imp | **Employer: 15-min batch** |
| Application status change | II, EI | II, EI | — | — | in-app + email | Imp | Immediate |
| Offer letter received | II, EI | II, EI | — | — | in-app + email | Crit | Immediate |
| Offer withdrawn | II, EI | II, EI | — | — | in-app + email | Imp | Immediate |
| Offer expired | II, EI | II, EI | — | — | in-app + email | Norm | Digest |

---

### 6.4 Mentorship

| Event | Student | Alumni | Employer | Admin | Channels | Priority | Batch Strategy |
|-------|---------|--------|----------|-------|----------|----------|----------------|
| Mentorship request received | — | II, EI (as mentor) | — | — | in-app + email | Imp | Immediate |
| Request accepted | II, EI | II, EI | — | — | in-app + email | Imp | Immediate |
| Request rejected | II | II | — | — | in-app | Norm | Immediate |
| Relationship started | II, EI | II, EI | — | — | in-app + email | Norm | Immediate |
| Capacity full | — | II | — | — | in-app | Low | Immediate |
| Mentor application pending | — | — | — | II, ED | in-app + digest | Norm | **Admin: digest** |

---

### 6.5 Events

| Event | Student | Alumni | Employer | Admin | Channels | Priority | Batch Strategy |
|-------|---------|--------|----------|-------|----------|----------|----------------|
| Event created (pending) | — | — | — | II, ED | in-app + digest | Norm | **Admin: digest** |
| Event approved/published | II, EI | II, EI | II, EI | — | in-app + email | Imp | Immediate |
| RSVP received | — | II (host) | — | — | in-app | Low | 30-min batch |
| Event reminder (24h) | II, EI | II, EI | II, EI | — | in-app + email | Imp | Cron batch |
| Waitlist promoted | II, EI | II, EI | — | — | in-app + email | Imp | Immediate |

---

### 6.6 Groups

| Event | Student | Alumni | Employer | Admin | Channels | Priority | Batch Strategy |
|-------|---------|--------|----------|-------|----------|----------|----------------|
| Join request received | II | II (admin) | — | — | in-app | Norm | Immediate |
| Membership approved | II | II | — | — | in-app | Norm | Immediate |
| Group risk alert | — | — | — | II, EI | in-app + email | Crit | Immediate |
| Content flagged | — | — | — | II, EI | in-app + email | Crit | Immediate |
| Invite received | II | II | — | — | in-app | Low | Immediate |

---

### 6.7 Messaging & Connections

| Event | Student | Alumni | Employer | Admin | Channels | Priority | Batch Strategy |
|-------|---------|--------|----------|-------|----------|----------|----------------|
| Connection request | II | II | — | — | in-app | Norm | Immediate |
| Connection accepted | II | II | — | — | in-app | Norm | Immediate |
| New DM received | II, EI? | II, EI? | — | — | in-app (+ email if offline) | Norm | **Read-receipt delay** |
| Message reported | — | — | — | II, EI | in-app + email | Crit | Immediate |

---

### 6.8 Alumni Giving

| Event | Student | Alumni | Employer | Admin | Channels | Priority | Batch Strategy |
|-------|---------|--------|----------|-------|----------|----------|----------------|
| Campaign launched | — | II, EI | — | — | in-app + email | Imp | Immediate |
| Contribution received | — | II (donor) | — | II (admin) | in-app + email | Norm | Immediate |
| Campaign milestone | — | II, ED | — | — | in-app + digest | Norm | Daily digest |
| Recurring reminder | — | II, EI | — | — | in-app + email | Norm | Cron batch |

---

### 6.9 News & Content

| Event | Student | Alumni | Employer | Admin | Channels | Priority | Batch Strategy |
|-------|---------|--------|----------|-------|----------|----------|----------------|
| News published | II, ED | II, ED | II, ED | — | in-app + digest | Low | Daily digest |
| Content approved | II | II | — | — | in-app | Norm | Immediate |
| Content rejected | II, EI | II, EI | — | — | in-app + email | Norm | Immediate |

---

## 7. Why Telegram Is "Integrated But Not Working"

### Root Cause Analysis

| Layer | Evidence | Status |
|-------|----------|--------|
| Bot registration | `telegram-bot-webhook` edge function handles `/start` + token verification | **Working** |
| User linking | `telegram_chat_id` stored in `profiles` table | **Working** |
| Preference storage | `telegram_enabled` column in `notification_preferences` | **Working** |
| Send function | `send-telegram-notification` edge function built, tested | **Working** |
| **Trigger wiring** | **ZERO triggers or RPCs invoke the send function** | **BROKEN** |
| **Email worker integration** | `email-worker` does not fall through to Telegram | **BROKEN** |
| **DB channel dispatch** | `should_send_via_channel()` only checks `in_app`, `email`; no `telegram` branch | **MISSING** |

### The Fix

`should_send_via_channel()` already handles `telegram`, but **nothing in the database layer actually dispatches to it**. You need:

1. A `dispatch_notification()` function that calls `send-telegram-notification` via `pg_net` or HTTP
2. OR: Update `email-worker` to also process a `telegram_queue` table
3. OR: Use Supabase Cron to poll pending Telegram messages every minute

**Recommended approach:** Create a `notification_outbox` table (channel-agnostic) and have `email-worker` renamed to `notification-worker` process all external channels.

---

## 8. Implementation Roadmap (P0-P3)

### P0 — Anti-Bombardment (Critical)
1. Add `admin_notification_digest` table (sliding window accumulator)
2. Modify `notify_admins_new_job()` and similar triggers to insert into digest table instead of `email_queue`
3. Create cron job `process_admin_digest` running every 30 minutes
4. Cap admin emails to 1 per hour per category using existing `check_category_frequency_cap()`
5. Fix Telegram wiring: create `notification_outbox` + update worker

### P1 — Channel Expansion
6. Build `send-external-notification` generic edge function (addon-ready)
7. Add WhatsApp mock endpoint using Twilio Sandbox
8. Add FCM push notification scaffold (`push_tokens` table + `send-push-notification` stub)
9. Update `NotificationSettings.jsx` to show WhatsApp and Push as "Coming Soon" with opt-in

### P2 — Smart Delivery
10. Implement "Read Receipt Delay" — only send email if in-app unread after 30 min
11. Enable `daily_digest` cron job for non-critical categories
12. Add per-category default frequencies (admin_system = digest, messages = immediate)

### P3 — Polish & Enterprise
13. Add webhook delivery status callbacks (Resend bounces, Telegram failures, FCM token expiry)
14. Add notification analytics dashboard (open rates, channel efficacy)
15. Add A/B testing framework for notification copy/timing

---

## 9. ClaimSafety Checkpoint

| Item | Status |
|------|--------|
| In-app notifications | **PROVEN** working (tests, realtime, UI) |
| Email (Resend) | **PROVEN** working (edge functions, queue, templates) |
| Telegram send function | **PROVEN** built, but **NOT TESTED** end-to-end |
| Telegram trigger wiring | **UNKNOWN** — no code path found that invokes it |
| WhatsApp | **NOT TESTED** — no implementation |
| Push / FCM | **NOT TESTED** — no implementation |
| Admin batching | **NOT TESTED** — no implementation |
| Digest engine | **PARTIAL** — schema exists, no cron logic |
| Rate limiting | **PROVEN** — `check_notification_rate_limit()` exists and is tested |
| Quiet hours | **PROVEN** — `email_preferences` quiet hours respected in `should_send_via_channel()` |

**Gate tag:** STAGE-HOLD
**Next action:** Implement P0 anti-bombardment + Telegram wiring before expanding channels.

---

## 10. Quick Reference: Mock API Contacts

| Service | Dev/Test Cost | Production Cost | Setup Time | Best For |
|---------|---------------|-----------------|------------|----------|
| Twilio WhatsApp Sandbox | Free | $0.005-0.025/msg | 10 min | Prototyping |
| Meta Cloud API | 1,000 convos free/mo | Per-conversation | 30 min | Production |
| Firebase FCM | Free | Free | 15 min | Push notifications |
| Resend (existing) | Free tier | $0.0009/email | Done | Email |
| Telegram Bot API | Free | Free | Done | Telegram |

---

*Generated with FADOS V4 Council: @DebugDeep + @SaaSArchitect + @SecurityAudit + @ProductManager*
*Do not claim production-ready until P0 items are implemented and E2E tested.*
