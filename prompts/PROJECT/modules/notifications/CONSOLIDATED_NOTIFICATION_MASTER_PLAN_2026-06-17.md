# Consolidated Notification Master Plan
**Date:** 2026-06-17
**Scope:** Anti-bombardment architecture, channel addon-ready pattern, role×module notification matrix
**Evidence Sources:** Codebase audit (1041 notification-related files), competitive intelligence (Salesforce, Workday, SAP, ERPNext, ServiceNow, NetSuite), 4 AI synthesis passes
**Status:** Discovery Complete. Planning Mode. No code changes yet.
**Gate Tag:** STAGE-HOLD until P0 implemented and E2E tested.

---

## PART 1: THE SINGLE RULE THAT FIXES EVERYTHING

> **500 alumni registrations = 1 email. Not 500.**

Every enterprise ERP (Salesforce, Workday, SAP SuccessFactors, ServiceNow, NetSuite) learned this the hard way. The fix is not a setting. It is an architecture shift:

| Bad Design | Correct Design |
|-----------|----------------|
| Per-item trigger → immediate email | Per-item trigger → in-app badge + digest accumulator |
| Admin reads 500 emails | Admin sees 1 badge "500 pending" + gets 1 digest email at 9 AM |
| Email is the primary mechanism | In-app worklist is primary; email is a secondary reminder |
| All approvals have equal priority | Expiring in 24h = immediate. Routine = daily digest. Statistics = weekly. |

This plan applies that rule to ForgeCircle.

---

## PART 2: CONSOLIDATED ARCHITECTURE PRINCIPLES (Best of All Versions)

### Principle 1: In-App Is the Source of Truth
Every notification event creates an in-app notification. Email, Telegram, Push, WhatsApp, and SMS are all secondary. If a user is active in the app, they should never need an email for non-critical items. (From Kimi + Claude + Perplexity)

### Principle 2: One Generic Dispatcher, Not Five Edge Functions
Do not build `send-resend-email`, `send-telegram-notification`, `send-whatsapp-notification`, `send-push-notification`, and `send-sms-notification` as separate disconnected functions. Build ONE `send-external-notification` dispatcher that routes by channel parameter. When you add a channel later, you add one `case` block. (From Deepseek + Kimi)

### Principle 3: Sliding-Window Digest for All Bulk Admin Events
Any event type that can fire more than 10 times per hour for the same admin MUST accumulate in a digest window (30 minutes). When the window expires, send ONE summary email. Time-sensitive items (expires < 24h) bypass the window and go immediate. (From Claude + Perplexity)

### Principle 4: Priority-Based Routing, Not Role-Based Guessing
Use a 5-tier severity model. Channel and batching behavior are determined by severity, not by role alone:

| Severity | Meaning | Example | Channel Rule |
|----------|---------|---------|--------------|
| **P0 Critical** | Security, fraud, system failure | Account compromised, data breach | Immediate. All enabled channels. Bypass digest. |
| **P1 High** | Action required, time-sensitive | Offer expires in 12h, interview tomorrow | Immediate. Email + in-app. Bypass digest if < 24h to expiry. |
| **P2 Medium** | Important but not urgent | Application status changed, new connection | In-app immediate. Email only if unread after 30 min. |
| **P3 Low** | Informational, engagement | Event reminder 24h out, group post | In-app only. Email weekly digest. No push. |
| **P4 Bulk** | Batch operations, summaries | 500 registrations, daily metrics | In-app badge + digest ONLY. Never individual email. |

(From Kimi + Perplexity)

### Principle 5: Read-Receipt Delay for End-User Email
For P2/P3 categories, only send email if the in-app notification remains unread for 30 minutes AND the user is offline. Active users never get spammed. Inactive users get a gentle reminder. (From Claude)

### Principle 6: Feature Flags for Every Channel
Each external channel must be behind a feature flag:
- `email_resend_enabled` (true now)
- `telegram_enabled` (fix and enable now)
- `push_fcm_enabled` (false now, stub ready)
- `whatsapp_mock_enabled` (true in dev/test)
- `whatsapp_real_enabled` (false now)
- `sms_enabled` (false now)

This lets you turn off an entire channel instantly without redeploying. (From Kimi)

### Principle 7: Never Send Real Messages in Dev/Test
All external sends in development, CI, and QA must hit mock adapters:
- Mock Resend: logs to `email_mock_outbox` table
- Mock WhatsApp: logs to `whatsapp_mock_outbox` table
- Mock FCM: logs to `push_mock_outbox` table
- Mock SMS: logs to `sms_mock_outbox` table

Only production environment uses real provider credentials. (From Deepseek + Perplexity)

---

## PART 3: CURRENT STATE vs TARGET STATE

| Component | Current (Evidence) | Target | Gap |
|-----------|-------------------|--------|-----|
| In-app | **Working.** Realtime, bell, panel, preferences, quiet hours, rate caps | Same + analytics | Low |
| Email (Resend) | **Working.** Edge function, queue, worker cron, templates, suppression | Same + read-receipt delay | Low |
| Telegram | **Ghost channel.** Bot webhook, send function, preferences exist. **ZERO call sites found.** | Wired into dispatcher | High |
| WhatsApp | **None.** No code, no schema, no function | Mock adapter ready. Real adapter stubbed. | High |
| Push/FCM | **None.** Feature flag exists. Zero implementation. | Stubbed in dispatcher. Token table ready. | High |
| Admin batching | **None.** Every trigger sends individually. | Sliding-window digest for all bulk categories | Critical |
| Digest engine | **Partial.** `daily_digest`/`weekly_digest` enum exists. No cron job consumes it. | Cron job processes digest windows | High |
| Generic dispatcher | **None.** Each channel has its own disconnected edge function. | One `send-external-notification` dispatcher | High |
| Admin worklist | **None.** Approvals scattered across pages. | Consolidated batch-approve dashboard | Medium |

---

## PART 4: THE 500-ALUMNI SCENARIO — EXACT FIX

### The Problem
Graduation day: 500 students register. Each registration triggers `profile_created` event. Current system inserts 500 rows into `email_queue`. Admins get 500 emails in ~5 minutes.

### The Fix (Sliding-Window Digest)

**Step 1: New Table — `notification_digest_queue`**
```sql
CREATE TABLE public.notification_digest_queue (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  recipient_id uuid NOT NULL REFERENCES public.profiles(id),
  category text NOT NULL, -- 'profile_approval', 'job_approval', etc.
  severity text NOT NULL DEFAULT 'P4', -- P0, P1, P2, P3, P4
  item_count integer NOT NULL DEFAULT 1,
  first_item_at timestamptz NOT NULL DEFAULT now(),
  window_expires_at timestamptz NOT NULL DEFAULT (now() + interval '30 minutes'),
  digest_sent boolean NOT NULL DEFAULT false,
  created_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX idx_digest_queue_expires ON public.notification_digest_queue(window_expires_at) WHERE digest_sent = false;
CREATE INDEX idx_digest_queue_recipient ON public.notification_digest_queue(recipient_id, category) WHERE digest_sent = false;
```

**Step 2: Change the Trigger**
When `profile_created` fires:
- OLD: Insert into `email_queue` immediately.
- NEW: Insert into `notification_digest_queue` with `category = 'profile_approval'`, `severity = 'P4'`.
- If a row already exists for this admin + category with `digest_sent = false` and `window_expires_at > now()`, increment `item_count` instead of creating a new row.
- Create in-app notification (always): "You have pending profile approvals." Badge count increases.

**Step 3: Cron Job — `process_digest_windows`**
Runs every 5 minutes:
```sql
SELECT recipient_id, category, item_count
FROM notification_digest_queue
WHERE digest_sent = false AND window_expires_at <= now()
ORDER BY recipient_id, category;
```
For each expired window:
- Build ONE email: "You have {item_count} {category} items awaiting your attention. [Review All]"
- Insert into `email_queue`.
- Mark `digest_sent = true`.

**Step 4: Escalation Override**
If any individual item in the window has `severity = 'P0'` or `expires_at < now() + interval '24 hours'`, bypass the digest. Send immediate email for that item alone. The remaining items stay in the window.

**Result:** 500 registrations = 1 email after 30 minutes. Admin dashboard shows "500 pending" in real-time.

---

## PART 5: CHANNEL ROADMAP — ADDON-READY PATTERN

### Phase A: Working Now (Do Not Touch)
- In-app notifications
- Resend email

### Phase B: Fix Now (Week 1)
- **Telegram wiring:** Create `send-external-notification` dispatcher. Route Telegram through it. Verify end-to-end.
- **Admin digest:** Implement sliding-window digest for `profile_approval`, `job_approval`, `event_approval`, `mentor_approval`.

### Phase C: Stub Now, Enable Later (Week 2)
- **FCM Push:** Create `push_tokens` table. Add `send-push-notification` stub to dispatcher. Add toggle to UI marked "Coming Soon."
- **WhatsApp Mock:** Create `send-whatsapp-notification` mock adapter. Logs to `whatsapp_mock_outbox`. Never sends externally in dev/test.
- **SMS Mock:** Same pattern.

### Phase D: Real Channels (Post-Customer 2)
- **Real WhatsApp:** Migrate mock adapter to Meta Cloud API or Twilio. Requires business verification.
- **Real FCM Push:** Activate Firebase project, service worker, VAPID keys.
- **Real SMS:** Add Twilio or AWS SNS credentials.

### The Generic Dispatcher Pattern
```typescript
// send-external-notification (single edge function)
POST /send-external-notification
Body: {
  user_id: string,
  category: string,
  severity: 'P0' | 'P1' | 'P2' | 'P3' | 'P4',
  channels: ('email' | 'telegram' | 'push' | 'whatsapp' | 'sms')[]
  template_key: string,
  context: object,
  idempotency_key: string
}

Logic:
  for each channel in channels:
    if !feature_flag_enabled(channel): log skip, continue
    if !user_has_consent(channel): log skip, continue
    if !check_rate_limit(user_id, category, channel): queue for next window, continue
    if severity === 'P4' and channel === 'email': insert into digest_queue, continue
    call channel_adapter(channel, user_id, template_key, context)
    log delivery to notification_delivery_log
```

When you add WhatsApp later, you literally add one line: `case 'whatsapp': return whatsappAdapter.send(...)`. That's it.

---

## PART 6: ROLE × MODULE × SEVERITY MATRIX (CONDENSED)

This is the single source of truth for which roles get which notifications at what severity.

### Student
| Module | Event | Severity | Channel Default | Batch Rule |
|--------|-------|----------|-----------------|------------|
| Auth | Profile approved/rejected | P1 | In-app + Email | Immediate |
| Jobs | Application status changed | P1 | In-app + Email | Immediate |
| Jobs | Offer received | P0 | In-app + Email | Immediate |
| Mentorship | Request accepted | P1 | In-app + Email | Immediate |
| Events | Event reminder (24h) | P2 | In-app + Email (if offline) | Read-receipt delay 30 min |
| Events | Waitlist promoted | P1 | In-app + Email | Immediate |
| Groups | Invite received | P3 | In-app only | No email |
| Messaging | New message | P2 | In-app only | Email only if unread 30 min + offline |
| Giving | Campaign launched | P3 | In-app + Weekly digest | No immediate email |
| News | Article published | P3 | In-app + Weekly digest | No immediate email |

### Alumni
Same as Student, plus:
| Module | Event | Severity | Channel Default | Batch Rule |
|--------|-------|----------|-----------------|------------|
| Mentorship | Mentor matched | P2 | In-app + Email (if offline) | Read-receipt delay |
| Giving | Donation confirmed | P2 | In-app + Email | Immediate |
| Giving | Recurring pledge due | P2 | In-app + Email | Immediate |

### Employer
| Module | Event | Severity | Channel Default | Batch Rule |
|--------|-------|----------|-----------------|------------|
| Auth | Account approved | P1 | In-app + Email | Immediate |
| Jobs | Job approved/rejected | P1 | In-app + Email | Immediate |
| Jobs | New application | P2 | In-app + Email | **15-min sliding digest** |
| Jobs | Offer accepted/rejected | P1 | In-app + Email | Immediate |
| Events | RSVP received | P3 | In-app only | 1-hour batch |

### Admin (CRITICAL — Anti-Bombardment Zone)
| Module | Event | Severity | Channel Default | Batch Rule |
|--------|-------|----------|-----------------|------------|
| Auth | Profile pending approval | **P4** | In-app badge + **Daily digest** | **NEVER immediate email** |
| Jobs | Job pending approval | **P4** | In-app badge + **Daily digest** | **NEVER immediate email** |
| Events | Event pending approval | **P4** | In-app badge + **Daily digest** | **NEVER immediate email** |
| Mentorship | Mentor application pending | **P4** | In-app badge + **Daily digest** | **NEVER immediate email** |
| Moderation | Content flagged | **P0** | In-app + Email + Telegram | Immediate, bypass digest |
| Security | Security incident | **P0** | In-app + Email + Telegram | Immediate, bypass digest |
| System | Failed cron job | **P1** | In-app + Email | Immediate |
| System | Daily metrics report | **P4** | In-app + Weekly digest | No immediate email |

### Super Admin
Same as Admin, plus:
| Module | Event | Severity | Channel Default | Batch Rule |
|--------|-------|----------|-----------------|------------|
| System | DB CPU > 80% | **P0** | In-app + Email + Telegram | Immediate |
| System | Storage < 20% | **P0** | In-app + Email + Telegram | Immediate |
| System | Data breach detected | **P0** | In-app + Email + Telegram + SMS | Immediate + escalation |

---

## PART 7: P0-P3 IMPLEMENTATION PHASES

### P0 — STOP THE FLOOD (Week 1)
**Goal:** Ensure 500 alumni registrations = 1 email. Fix Telegram ghost channel.

| # | Task | Evidence / Source | Effort |
|---|------|-------------------|--------|
| 1 | Create `notification_digest_queue` table | Claude sliding-window + codebase existing enums | 1 hr |
| 2 | Modify `profile_created`, `job_submitted`, `event_created`, `mentor_applied` triggers to insert into digest_queue instead of `email_queue` | Perplexity "digest-first" + codebase trigger audit | 3 hrs |
| 3 | Create `process_digest_windows` cron job (5-min interval) | Salesforce/Workday pattern + Kimi dispatch model | 2 hrs |
| 4 | Add P0 bypass logic (items expiring < 24h or severity = P0 skip digest) | Kimi severity model + Claude escalation | 1 hr |
| 5 | Extend `check_category_frequency_cap` with daily caps + P0 bypass | Existing function in codebase | 1 hr |
| 6 | Build `send-external-notification` dispatcher. Wire email + telegram through it. | Deepseek generic pattern + Kimi addon-ready model | 4 hrs |
| 7 | Fix Telegram wiring: ensure dispatcher calls `send-telegram-notification` | Codebase audit: zero call sites found | 1 hr |
| 8 | Write E2E test: simulate 50 profile approvals, assert exactly 1 digest email + 1 telegram digest + in-app badge = 50 | FADOS QAEngineer test plan | 3 hrs |
| 9 | Add mock `whatsapp_mock_outbox` and `push_mock_outbox` tables for dev/test | Deepseek mock adapter + Perplexity sandbox approach | 1 hr |

**P0 Total Effort:** ~17 hours. **DO NOT SKIP P0.**

### P1 — SMART DELIVERY (Week 2)
**Goal:** Reduce email volume by 40% for active users. Add read-receipt delay.

| # | Task | Effort |
|---|------|--------|
| 10 | Add `last_active_at` tracking to profiles or sessions | 2 hrs |
| 11 | Implement read-receipt delay in `should_send_via_channel`: email only if unread 30 min + offline | 3 hrs |
| 12 | Add role-based default quiet hours (Admin: 10 PM-8 AM + lunch; Student: 11 PM-7 AM) | 2 hrs |
| 13 | Add per-category default frequency overrides in notification_preferences | 2 hrs |
| 14 | Add `push_tokens` table + `send-push-notification` stub in dispatcher | 3 hrs |
| 15 | Add WhatsApp mock adapter in dispatcher | 2 hrs |
| 16 | Update `NotificationSettings.jsx` to show channel status (Active / Coming Soon / Mock) | 3 hrs |

**P1 Total Effort:** ~17 hours.

### P2 — ADMIN WORKLIST + ANALYTICS (Week 3)
**Goal:** Admins never need to read approval emails. They use the worklist.

| # | Task | Effort |
|---|------|--------|
| 17 | Build Admin Worklist dashboard (consolidated pending approvals across all categories) | 12 hrs |
| 18 | Add batch select + bulk approve/reject API | 4 hrs |
| 19 | Add deep links from digest email to pre-filtered worklist | 2 hrs |
| 20 | Add notification analytics widget (email open rate, in-app read rate, channel comparison) | 6 hrs |

**P2 Total Effort:** ~24 hours.

### P3 — CHANNEL EXPANSION (Weeks 4-5, Parallel)
**Goal:** Real WhatsApp, real FCM push, real SMS.

| # | Task | Effort |
|---|------|--------|
| 21 | Create Firebase project, VAPID keys, service worker | 4 hrs |
| 22 | Activate real FCM push in dispatcher | 4 hrs |
| 23 | Set up Meta WhatsApp Cloud API dev mode or Twilio Sandbox | 4 hrs |
| 24 | Build WhatsApp template approval workflow | 4 hrs |
| 25 | Add GDPR phone number consent + deletion flow | 3 hrs |
| 26 | Add SMS provider (Twilio or AWS SNS) | 3 hrs |

**P3 Total Effort:** ~22 hours.

**Total Timeline:** P0+P1 = 2 weeks (critical path). P2 = 1 week. P3 = 2 weeks (parallel). **~5 weeks to full system.**

---

## PART 8: WHATAPPS MOCK API — SPECIFIC RECOMMENDATION

**For Development/CI (Right Now):**
Use an **internal mock adapter**, not a real API. All WhatsApp calls in dev/test write to `whatsapp_mock_outbox` table. Your E2E tests assert rows exist in this table. No real messages leave the system.

**For Manual Integration Testing:**
Use **Twilio WhatsApp Sandbox** (free, no business verification, 10-minute setup). Test your template rendering, error handling, and webhook callbacks. Messages show "Sent from a Twilio trial account."

**For Staging (Before Customer Launch):**
Use **Meta WhatsApp Cloud API** free tier (1,000 conversations/month). Test with your own phone number. Experience the template approval workflow (Meta requires templates to be pre-approved).

**For Production (After Customer 2):**
Enable Meta Cloud API full mode with WhatsApp Business account verification. Your second paying customer is your first real WhatsApp user.

---

## PART 9: FCM / PUSH — SPECIFIC CONFIGURATION CHECKLIST

1. Create Firebase project at console.firebase.google.com (5 min)
2. Enable Cloud Messaging. Copy `Server Key` and `Sender ID`. (5 min)
3. Generate VAPID key pair in Firebase Console > Project Settings > Cloud Messaging > Web Push Certificates. (5 min)
4. Store `VAPID_PUBLIC_KEY` in frontend `.env`. Store `VAPID_PRIVATE_KEY` + `FCM_SERVER_KEY` in Supabase secrets. (5 min)
5. Add `firebase-messaging-sw.js` to frontend `public/` folder. (30 min)
6. Create `push_tokens` table: `user_id, token, platform, is_active, created_at, updated_at`. (15 min)
7. Create `send-push-notification` edge function using FCM HTTP v1 API. (2 hrs)
8. Wire `push` channel into `send-external-notification` dispatcher. (30 min)
9. Add push toggle to `NotificationSettings.jsx`. On enable, request browser permission via `Notification.requestPermission()`, exchange for FCM token, store in `push_tokens`. (30 min)

**Total: ~5.5 hours. Fully stubbed and ready. Do NOT send to real users until P3.**

---

## PART 10: RISK ANALYSIS & MITIGATION

| Risk | Likelihood | Impact | Mitigation |
|------|-----------|--------|------------|
| Admins ignore digest emails and miss approvals | Medium | High | In-app badge is primary. Email is secondary. Add escalation for P0/P1. |
| Telegram becomes another spam channel | Medium | Medium | Apply same digest rules to Telegram. Default to digest, not immediate. |
| Dispatcher silently fails, no notifications sent | Low | Critical | Log every dispatch attempt. Alert if failure rate > 0.5%. Test every channel weekly. |
| Frequency capping blocks critical alerts | Low | High | P0/P1 always bypass frequency caps. Only cap P2-P4. |
| Quiet hours cause missed time-sensitive items | Medium | Medium | Items with `expires_at < now() + 4h` bypass quiet hours. |
| Notification settings UI overwhelms users | Medium | Low | Show top 10 categories grouped by feature. Hide advanced behind toggle. |

---

## PART 11: SUCCESS METRICS (Track These)

| Metric | Current | Target | How to Measure |
|--------|---------|--------|----------------|
| Admin email volume on bulk day | 500 emails | <= 10 emails | Count `email_queue` inserts per admin per day |
| Email unsubscribe rate | Unknown | < 2% | Resend webhook data |
| In-app notification read rate | Unknown | > 60% | `read_at` vs `created_at` in `notifications` table |
| Telegram adoption (admins) | 0% | > 15% | `telegram_enabled = true` / total admins |
| Notification delivery latency | 1-5 min | In-app < 1s, Email < 5 min, Telegram < 10s | `notification_delivery_log` timestamps |
| Support tickets about spam | Unknown | < 1/month | Ticket keyword search |

---

## PART 12: CLAIMSAFETY CHECKPOINT

| Claim | Status | Evidence |
|-------|--------|----------|
| In-app notifications work | **PROVEN** | `useNotifications.ts`, `Bell.tsx`, realtime, 27 frontend tests |
| Email (Resend) works | **PROVEN** | `send-resend-email`, `email-worker`, `email_queue`, templates |
| Rate limiting exists | **PROVEN** | `check_notification_rate_limit()` and `check_category_frequency_cap()` in DB |
| Quiet hours exist | **PROVEN** | `email_preferences.quiet_hours` respected in `should_send_via_channel()` |
| Telegram send function built | **PROVEN** | `send-telegram-notification/index.ts` exists |
| Telegram actually sends | **UNKNOWN / NOT TESTED** | Zero call sites found in codebase |
| Admin batching works | **NOT TESTED** | No digest queue, no cron job. Triggers send individually. |
| WhatsApp sends | **NOT PRESENT** | No implementation |
| Push/FCM sends | **NOT PRESENT** | No implementation |
| Mock adapters exist | **NOT PRESENT** | No mock outbox tables |
| Admin worklist exists | **NOT PRESENT** | No consolidated dashboard |

**Allowed Claim:** The notification foundation (in-app, email, preferences, rate limits) is solid and production-ready.
**Forbidden Claim:** The system is anti-bombardment safe, Telegram is working, or new channels are addon-ready.
**Next Action:** Implement P0 (digest + dispatcher + Telegram wiring). Test the 50-profile-approval E2E scenario.
**Gate Tag:** STAGE-HOLD

---

## PART 13: DECISIONS NEEDED FROM YOU

Before I start implementing P0, confirm these:

1. **Admin digest window:** 30 minutes? (Recommended. Options: 15/30/60 min)
2. **Escalation threshold:** Items expiring in < 24 hours bypass digest? (Recommended.)
3. **Read-receipt delay:** 30 minutes for non-critical email? (Recommended.)
4. **Admin email frequency cap:** Max 2 per hour, 10 per day for non-critical? (Recommended.)
5. **Channels to activate in P0:** Email + In-app + Telegram only? (Recommended. Push/WhatsApp/SMS as stubs.)

Reply with your choices and I'll begin P0 implementation immediately.

---

*Synthesized from Deepseek + Kimi K2.6 + Claude + Perplexity versions*
*Grounded in codebase audit: 1041 notification-related files, 27 triggers, 54 notification types, 5 roles*
*FADOS Council: @SaaSArchitect + @ProductManager + @SecurityAudit + @DebugDeep + @QAEngineer*
*All effort estimates are approximate. Actual time varies.*
