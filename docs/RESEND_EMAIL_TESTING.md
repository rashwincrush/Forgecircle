# Resend Email Integration Testing Guide

**Date:** 2026-06-17  
**Status:** P3-2 — Reliability Risk (50% tested)  
**Owner:** QA / DevOps

---

## Architecture Overview

The email system uses a multi-layer architecture:

```
App → notifications table → email_queue → email-worker edge function → Resend API
```

### Components

| Component | File | Status |
|-----------|------|--------|
| Resend edge function | `supabase/functions/send-resend-email/index.ts` | ✅ Exists |
| Email worker | `supabase/functions/email-worker/index.ts` | ✅ Exists |
| Email queue table | `email_queue` | ✅ Exists |
| Templates | `supabase/migrations/20260603_email_template_management.sql` | ✅ Exists |
| Quiet hours | `notification_preferences` | ✅ Exists |
| Suppression list | `email_suppressions` | ✅ Exists |
| Bounce handling | `email-webhook` edge function | ⚠️ Needs testing |

---

## Manual Test Cases

### TC-1: Basic Send
```bash
curl -X POST "$SUPABASE_URL/functions/v1/send-resend-email" \
  -H "Authorization: Bearer $ANON_KEY" \
  -H "Content-Type: application/json" \
  -d '{
    "to": "your-email@example.com",
    "subject": "Test from Devin",
    "html": "<h1>Hello</h1><p>This is a test.</p>"
  }'
```
**Expected:** Email received within 30 seconds.

### TC-2: Template Render
```bash
curl -X POST "$SUPABASE_URL/functions/v1/send-templated-email" \
  -H "Authorization: Bearer $ANON_KEY" \
  -H "Content-Type: application/json" \
  -d '{
    "template_key": "welcome",
    "to": "your-email@example.com",
    "variables": {"first_name":"Test User"}
  }'
```
**Expected:** Templated email received with variables substituted.

### TC-3: Quiet Hours
1. Set user preference: `quiet_hours_start = 22:00`, `quiet_hours_end = 08:00`
2. Trigger notification at 23:00
3. **Expected:** Email queued but not sent until 08:00

### TC-4: Suppression List
1. Add email to `email_suppressions` with `reason = 'bounce'`
2. Try sending to that email
3. **Expected:** Send skipped, logged in `email_queue.status = 'suppressed'`

### TC-5: Bounce Webhook
1. Send to a known bad email (e.g., `bounce@mailinator.com`)
2. Check Resend dashboard for bounce event
3. Verify `email-webhook` edge function processes it
4. **Expected:** Email added to `email_suppressions`

### TC-6: Rate Limiting
1. Send 100 emails in 1 minute to same recipient
2. **Expected:** After N emails (check Resend plan limit), subsequent sends fail gracefully

### TC-7: Digest Batch (P0-3)
1. Create 10 admin notification events rapidly
2. **Expected:** Only 1 digest email sent every 15 minutes, not 10 individual emails

---

## Automated Test Script

Create `tests/e2e/email/email-integration.spec.ts`:

```typescript
import { test, expect } from '@playwright/test';

test.describe('Resend Email Integration', () => {
  test('send basic email via edge function', async ({ request }) => {
    const res = await request.post('/functions/v1/send-resend-email', {
      data: {
        to: process.env.TEST_EMAIL,
        subject: 'E2E Test',
        html: '<p>E2E test body</p>',
      },
      headers: { Authorization: `Bearer ${process.env.ANON_KEY}` },
    });
    expect(res.ok()).toBe(true);
  });

  test('quiet hours suppress send', async () => {
    // Set quiet hours, trigger notification, assert queued not sent
  });

  test('suppression list blocks send', async () => {
    // Add to suppression, trigger, assert blocked
  });
});
```

---

## Known Gaps & Risks

| Gap | Risk | Fix |
|-----|------|-----|
| Bounce webhook not E2E tested | Invalid emails keep retrying | Run TC-5 |
| Rate limit handling untested | Could hit Resend limits | Run TC-6 |
| Template edge cases (Unicode, images) | Broken emails for non-ASCII names | Add unit tests |
| DKIM/SPF not verified | Emails go to spam | Verify DNS records in Resend dashboard |

---

## Resend Dashboard Checks

1. Go to [resend.com](https://resend.com) → Domains
2. Verify domain is verified (green checkmark)
3. Check **DMARC**, **SPF**, **DKIM** records are configured
4. Monitor **Deliverability** tab for bounce/spam rates
5. Target: < 1% bounce rate, < 0.1% spam complaint rate

---

*Generated with ForgeRouter V4*
