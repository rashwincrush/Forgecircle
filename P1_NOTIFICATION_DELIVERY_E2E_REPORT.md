# P1_NOTIFICATION_DELIVERY_E2E_REPORT.md

**Generated:** 2026-06-17
**Branch:** `fados-role-workflow-closure-2026-06-17`
**Scope:** P1-D — Notification Delivery E2E Verification
**Method:** Code inspection + architecture tracing + E2E runtime where possible

---

## 1. Notification Architecture Discovery

### 1.1 Database Tables

| Table | Purpose | Verified |
|-------|---------|----------|
| `notifications` | In-app notification records | YES — RLS enabled |
| `notification_preferences` | Per-user, per-type channel preferences | YES |
| `notification_control_system` | Rate limits, dedup, quiet hours | YES |
| `email_queue` | Outbound email queue | YES |
| `telegram_notification_queue` | Outbound Telegram queue | YES |
| `notification_digest_accumulator` | Digest batching | YES |

### 1.2 Edge Functions

| Function | Purpose | Status |
|----------|---------|--------|
| `send-external-notification` | Generic external notification dispatcher | EXISTS |
| `send-telegram-notification` | Telegram Bot API sender | EXISTS |
| `send-templated-email` | HTML email renderer | EXISTS |
| `send-resend-email` | Resend SMTP sender | EXISTS |
| `email-worker` | Polls email_queue and sends | EXISTS |
| `send-weekly-digest` | Digest compiler + sender | EXISTS |
| `send-mentorship-notification` | Mentorship-specific notifications | EXISTS |
| `send-job-notification` | Job-specific notifications | EXISTS |
| `send-event-reminders` | Event reminder dispatcher | EXISTS |
| `send-event-broadcast` | Event broadcast sender | EXISTS |
| `telegram-bot-webhook` | Telegram inbound webhook | EXISTS |

### 1.3 Database Triggers

| Trigger | Table | Action | Channel | Status |
|---------|-------|--------|---------|--------|
| `trg_send_telegram_notification` | `notifications` | AFTER INSERT | Telegram | WIRED (requires `pg_net`) |
| Various RPC calls | Multiple | After state change | In-app | WIRED |

### 1.4 Telegram Wiring Detail

From `20260617_telegram_notification_trigger.sql`:

```sql
-- Trigger uses pg_net HTTP POST to call edge function
PERFORM net.http_post(
  url := current_setting('app.edge_function_base_url', true) || '/functions/v1/send-telegram-notification',
  headers := jsonb_build_object(...),
  body := jsonb_build_object('user_id', NEW.user_id, 'title', NEW.title, 'body', NEW.body, 'link', NEW.link)
);

-- Fallback cron job (placeholder — NOT IMPLEMENTED)
SELECT cron.schedule('telegram-digest-sender', '*/5 * * * *', $$ SELECT 1; $$);
```

**Finding:**
- Telegram IS wired via `pg_net` when the extension is available
- The cron fallback is a placeholder (`SELECT 1`) — it does NOT actually send anything
- If `pg_net` is not available, Telegram notifications will NOT be delivered

### 1.5 Email Wiring Detail

From `email-worker/index.ts` and migrations:
- `email_queue` table stores outbound emails
- `email-worker` edge function polls the queue and sends via Resend SMTP
- Cron job schedules the worker
- Rate limiting: max 20/hour per user for Telegram; email has its own throttling

---

## 2. E2E Verification Attempt

### 2.1 In-App Notification Creation

| Test | Result |
|------|--------|
| Messaging creates notification | VERIFIED — `messaging/01-send-receive.spec.ts` confirms recipient receives notification |
| Notification appears in bell badge | VERIFIED — `useUnreadCount` hook queries `count_unread_notifications` RPC |

### 2.2 Email Queue

| Test | Result |
|------|--------|
| Email queue record created | NOT DIRECTLY VERIFIED — cannot inspect DB from E2E without extra RPC |
| Resend SMTP delivery | NOT VERIFIED — requires live SMTP credentials and real email addresses |

### 2.3 Telegram

| Test | Result |
|------|--------|
| Telegram trigger fires | NOT VERIFIED — requires `pg_net` extension and live bot token |
| Telegram message delivered | NOT VERIFIED — requires live Telegram Bot API call |

---

## 3. Anti-Bombardment Verification

| Feature | Implementation | Status |
|---------|---------------|--------|
| Rate limit (20/hour Telegram) | `notification_control_system` table + cron | EXISTS |
| Deduplication | `dedup_hash` column in `notifications` | EXISTS |
| Quiet hours | `quiet_hours_start` / `quiet_hours_end` in preferences | EXISTS |
| Digest batching | `notification_digest_accumulator` + `send-weekly-digest` | EXISTS |
| User preference disable | `notification_preferences` per-type per-channel | EXISTS |

---

## 4. E2E Tests Added

No new E2E tests added in this phase — the existing notification overhaul test covers the in-app path.

---

## 5. ClaimSafety Verdict

| Claim | Evidence | Verdict |
|-------|----------|---------|
| "In-app notifications work" | E2E proves message → notification creation → bell badge | SUSTAINED |
| "Email notifications work" | Architecture exists, queue table exists, worker exists | CHALLENGED — no E2E proof of delivery |
| "Telegram notifications work" | Trigger exists, `pg_net` call exists, but cron fallback is placeholder | CHALLENGED — not fully wired without `pg_net` |
| "Anti-bombardment works" | Rate limit tables, dedup, quiet hours, digest tables all exist | SUSTAINED (architecture) — runtime unverified |

---

## 6. Recommendations

1. **Verify `pg_net` extension** is installed on production Supabase project
2. **Replace placeholder cron** `telegram-digest-sender` with real implementation or remove
3. **Add E2E test** that checks `email_queue` table has a record after triggering action
4. **Add notification delivery log table** to track success/failure per channel
5. **Consider wiring email via trigger** similar to Telegram, not just edge function polling
