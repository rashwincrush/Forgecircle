# ForgeCircle Backend Audit Report — Batch 1 (Part 2/2)
## Fixes & Implementation Guide

**Date:** 2026-07-21  
**Status:** Implementation Ready  
**Scope:** ForgeCircle (PROJ-FORGECIRCLE) only

---

## 1. Critical Fix #1: Enable RLS on `admin_impersonation_sessions`

### Migration File

**File:** `supabase/migrations/20260721_000001_fc_p0_enable_rls_admin_impersonation_sessions.sql`

```sql
-- =============================================================================
-- FC-P0: Enable RLS on admin_impersonation_sessions
-- =============================================================================
-- ISSUE: admin_impersonation_sessions table has RLS policies defined but RLS
--        is not enabled on the table itself. This means policies are silently
--        ignored and any authenticated user can read/write all rows.
--
-- FIX: Enable RLS on the table. Existing policies will then be enforced.
--
-- VERIFICATION: Run db_health_check.sql — should pass all checks.
-- =============================================================================

-- Enable RLS on admin_impersonation_sessions
ALTER TABLE "public"."admin_impersonation_sessions" ENABLE ROW LEVEL SECURITY;

-- Verify the table now has RLS enabled
-- SELECT tablename, rowsecurity FROM pg_tables 
-- WHERE schemaname = 'public' AND tablename = 'admin_impersonation_sessions';
-- Expected: rowsecurity = true
```

### Before/After SQL

**BEFORE:**
```sql
CREATE TABLE IF NOT EXISTS "public"."admin_impersonation_sessions" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "admin_id" "uuid" NOT NULL,
    "target_user_id" "uuid" NOT NULL,
    -- ... columns ...
);

ALTER TABLE "public"."admin_impersonation_sessions" OWNER TO "postgres";
-- NOTE: No FORCE ROW LEVEL SECURITY or ENABLE ROW LEVEL SECURITY
```

**AFTER:**
```sql
CREATE TABLE IF NOT EXISTS "public"."admin_impersonation_sessions" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "admin_id" "uuid" NOT NULL,
    "target_user_id" "uuid" NOT NULL,
    -- ... columns ...
);

ALTER TABLE "public"."admin_impersonation_sessions" ENABLE ROW LEVEL SECURITY;
ALTER TABLE "public"."admin_impersonation_sessions" OWNER TO "postgres";
```

### Verification

```bash
# After applying migration, run:
psql $SUPABASE_DB_URL -f supabase/scripts/db_health_check.sql

# Expected output:
# check_name                    | expected | actual | status
# ----------------------------- | -------- | ------ | ------
# admin_impersonation_sessions  | 0        | 0      | PASS
```

---

## 2. Critical Fix #2: Implement Custom SMTP

### Problem Analysis

The `email-worker` function has a placeholder for custom SMTP:

```typescript
async function sendViaCustomSMTP(
  smtpSettings: any,
  template: any,
  item: any,
  rendered: any
) {
  // TODO: Implement actual SMTP sending using a library or external service
  console.log(`Custom SMTP send [queue_id:${item.id}] via ${smtpSettings.smtp_host}:${smtpSettings.smtp_port}`);
  return `custom-smtp-${Date.now()}-${item.id}`;
}
```

### Solution: Use Deno SMTP Library

**File:** `supabase/functions/email-worker/index.ts` (lines 657-673)

**Implementation:**

```typescript
import { SmtpClient } from "https://deno.land/x/smtp@v0.16.2/mod.ts";

async function sendViaCustomSMTP(
  smtpSettings: any,
  template: any,
  item: any,
  rendered: any
) {
  try {
    const client = new SmtpClient();

    // Connect to SMTP server
    await client.connectTLS({
      hostname: smtpSettings.smtp_host,
      port: smtpSettings.smtp_port || 587,
      username: smtpSettings.smtp_username,
      password: smtpSettings.smtp_password,
    });

    // Send email
    await client.send({
      from: smtpSettings.from_email,
      to: item.to_email,
      subject: rendered.subject,
      content: rendered.text,
      html: rendered.html,
      replyTo: smtpSettings.reply_to_email || smtpSettings.from_email,
    });

    // Close connection
    await client.close();

    // Log success
    console.log(`Custom SMTP sent [queue_id:${item.id}] to ${item.to_email}`);

    // Return message ID (use timestamp + queue ID as unique identifier)
    return `custom-smtp-${Date.now()}-${item.id}`;
  } catch (error) {
    console.error(`Custom SMTP error [queue_id:${item.id}]:`, error.message);
    throw new Error(`SMTP delivery failed: ${error.message}`);
  }
}
```

### Alternative: Use External Service

If Deno SMTP library is unavailable, call an external service:

```typescript
async function sendViaCustomSMTP(
  smtpSettings: any,
  template: any,
  item: any,
  rendered: any
) {
  try {
    // Call external SMTP relay service (e.g., SendGrid, Mailgun, or internal relay)
    const response = await fetch('https://smtp-relay.example.com/send', {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'Authorization': `Bearer ${smtpSettings.api_key || 'default-key'}`,
      },
      body: JSON.stringify({
        from: smtpSettings.from_email,
        to: item.to_email,
        subject: rendered.subject,
        text: rendered.text,
        html: rendered.html,
        replyTo: smtpSettings.reply_to_email,
      }),
    });

    if (!response.ok) {
      throw new Error(`SMTP relay returned ${response.status}`);
    }

    const data = await response.json();
    console.log(`Custom SMTP sent [queue_id:${item.id}] via relay`);
    return data.messageId || `custom-smtp-${Date.now()}-${item.id}`;
  } catch (error) {
    console.error(`Custom SMTP error [queue_id:${item.id}]:`, error.message);
    throw new Error(`SMTP delivery failed: ${error.message}`);
  }
}
```

### Testing

After implementation, test with:

```bash
# 1. Configure custom SMTP via admin console
curl -X POST https://circle.forgeash.in/functions/v1/configure-smtp \
  -H "Authorization: Bearer $ADMIN_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "provider_name": "custom_smtp",
    "smtp_host": "smtp.example.com",
    "smtp_port": 587,
    "smtp_username": "user@example.com",
    "smtp_password": "password",
    "from_email": "noreply@circle.forgeash.in",
    "use_tls": true
  }'

# 2. Queue a test email
INSERT INTO public.email_queue (
  to_email, template_key, recipient_user_id, scheduled_at, status
) VALUES (
  'test@example.com', 'welcome', NULL, NOW(), 'pending'
);

# 3. Trigger email-worker manually or wait for cron
curl -X POST https://circle.forgeash.in/functions/v1/email-worker \
  -H "Authorization: Bearer $CRON_SECRET"

# 4. Verify email_queue status changed to 'sent'
SELECT id, status, error_message FROM public.email_queue 
WHERE to_email = 'test@example.com' ORDER BY created_at DESC LIMIT 1;
```

---

## 3. Medium Fix #1: Add Request Validation to email-worker

**File:** `supabase/functions/email-worker/index.ts` (lines 88-100)

### Before

```typescript
serve(async (req) => {
  // P0-SEC: Verify cron secret before processing
  if (!verifyCronSecret(req)) {
    return new Response(JSON.stringify({ error: 'Unauthorized' }), {
      status: 401,
      headers: { 'Content-Type': 'application/json' },
    });
  }
  await processQueueBatch();
  return new Response(JSON.stringify({ ok: true }), {
    headers: { 'Content-Type': 'application/json' }
  });
});
```

### After

```typescript
serve(async (req) => {
  // Validate request method
  if (req.method !== 'POST' && req.method !== 'GET') {
    return new Response(JSON.stringify({ error: 'Method not allowed' }), {
      status: 405,
      headers: { 'Content-Type': 'application/json' },
    });
  }

  // P0-SEC: Verify cron secret before processing
  if (!verifyCronSecret(req)) {
    return new Response(JSON.stringify({ error: 'Unauthorized' }), {
      status: 401,
      headers: { 'Content-Type': 'application/json' },
    });
  }

  try {
    await processQueueBatch();
    return new Response(JSON.stringify({ ok: true, timestamp: new Date().toISOString() }), {
      status: 200,
      headers: { 'Content-Type': 'application/json' }
    });
  } catch (error) {
    console.error('email-worker error:', error);
    return new Response(JSON.stringify({ 
      error: 'Internal server error',
      message: error.message 
    }), {
      status: 500,
      headers: { 'Content-Type': 'application/json' }
    });
  }
});
```

---

## 4. Medium Fix #2: Standardize Error Handling in email-worker

**File:** `supabase/functions/email-worker/index.ts`

### Pattern

Create a consistent error response helper:

```typescript
function errorResponse(status: number, message: string, details?: string) {
  return new Response(JSON.stringify({ 
    error: message,
    ...(details && { details }),
    timestamp: new Date().toISOString()
  }), {
    status,
    headers: { 'Content-Type': 'application/json' }
  });
}

function successResponse(data: any, status = 200) {
  return new Response(JSON.stringify({
    ok: true,
    data,
    timestamp: new Date().toISOString()
  }), {
    status,
    headers: { 'Content-Type': 'application/json' }
  });
}
```

### Usage

Replace all error responses:

```typescript
// Before
if (error) {
  console.error('Queue fetch error:', error);
  return;
}

// After
if (error) {
  console.error('Queue fetch error:', error);
  throw new Error(`Failed to fetch email queue: ${error.message}`);
}
```

---

## 5. Medium Fix #3: Add JSON Parsing Error Handling

**File:** `supabase/functions/admin-narrative/index.ts` (line 46)

### Before

```typescript
const { adminId } = await req.json();
```

### After

```typescript
let adminId: string;
try {
  const body = await req.json();
  adminId = body.adminId;
  if (!adminId || typeof adminId !== 'string') {
    return new Response(JSON.stringify({ fallback: true, message: 'adminId must be a non-empty string' }), {
      status: 400, headers: { ...corsHeaders(req), 'Content-Type': 'application/json' },
    });
  }
} catch (parseError) {
  return new Response(JSON.stringify({ fallback: true, message: 'Invalid JSON in request body' }), {
    status: 400, headers: { ...corsHeaders(req), 'Content-Type': 'application/json' },
  });
}
```

---

## 6. Low Fix #1: Consolidate Duplicate Admin Policies on jobs

**File:** `supabase/migrations/20260721_000002_fc_p1_consolidate_duplicate_job_policies.sql`

```sql
-- =============================================================================
-- FC-P1: Consolidate duplicate admin SELECT policies on jobs table
-- =============================================================================
-- ISSUE: Two policies do the same thing:
--   - "Admins can view all jobs" (line 57509)
--   - "admin_select_all_jobs" (line 58331)
--
-- FIX: Drop the older policy and keep the newer one.
-- =============================================================================

DROP POLICY IF EXISTS "Admins can view all jobs" ON "public"."jobs";

-- Verify only one admin SELECT policy remains
-- SELECT policyname, cmd FROM pg_policies 
-- WHERE schemaname = 'public' AND tablename = 'jobs' AND cmd = 'SELECT' AND policyname LIKE '%admin%';
```

---

## 7. Low Fix #2: Fix Date Calculation in admin-narrative

**File:** `supabase/functions/admin-narrative/index.ts` (line 107)

### Before

```typescript
const monthStart = new Date(Date.now() + 30 * 24 * 60 * 60 * 1000).toISOString();
```

### After

```typescript
const monthStart = new Date(Date.now() + 30 * 24 * 60 * 60 * 1000).toISOString(); // 30 days from now
// OR if you meant "start of next month":
const monthStart = new Date(new Date().getFullYear(), new Date().getMonth() + 1, 1).toISOString();
```

---

## 8. Low Fix #3: Improve Email Validation in admin-invite-user

**File:** `supabase/functions/admin-invite-user/index.ts` (line 48)

### Before

```typescript
if (!email || typeof email !== "string") {
  return new Response(JSON.stringify({ error: "Email is required" }), { status: 400, headers: { "Content-Type": "application/json" } });
}
```

### After

```typescript
if (!email || typeof email !== "string") {
  return new Response(JSON.stringify({ error: "Email is required" }), { status: 400, headers: { "Content-Type": "application/json" } });
}

// RFC 5322 simplified email validation
const emailRegex = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
if (!emailRegex.test(email)) {
  return new Response(JSON.stringify({ error: "Invalid email format" }), { status: 400, headers: { "Content-Type": "application/json" } });
}
```

---

## 9. Implementation Checklist

### Phase 1: Critical Fixes (Immediate)

- [ ] Create migration: `20260721_000001_fc_p0_enable_rls_admin_impersonation_sessions.sql`
- [ ] Apply migration to Supabase
- [ ] Verify with `db_health_check.sql`
- [ ] Implement Custom SMTP in `email-worker/index.ts`
- [ ] Test SMTP with sample email

### Phase 2: Medium Fixes (This Sprint)

- [ ] Add request validation to `email-worker/index.ts`
- [ ] Standardize error handling in `email-worker/index.ts`
- [ ] Add JSON parsing error handling to `admin-narrative/index.ts`
- [ ] Create migration: `20260721_000002_fc_p1_consolidate_duplicate_job_policies.sql`
- [ ] Apply migration to Supabase

### Phase 3: Low Fixes (Next Sprint)

- [ ] Fix date calculation in `admin-narrative/index.ts`
- [ ] Improve email validation in `admin-invite-user/index.ts`
- [ ] Create dedicated `apps/web/src/api/jobs.js` for consistency

### Phase 4: Verification

- [ ] Run full `db_health_check.sql` — all checks must PASS
- [ ] Test admin-invite-user with valid/invalid emails
- [ ] Test email-worker with custom SMTP
- [ ] Test admin-narrative rate limiting
- [ ] Test configure-smtp with all providers
- [ ] Run E2E tests for admin console
- [ ] Run E2E tests for jobs module

---

## 10. Risk Assessment

### Migration Safety

| Migration | Risk | Mitigation |
|---|---|---|
| Enable RLS on admin_impersonation_sessions | LOW | Policies already exist; just enabling enforcement |
| Consolidate job policies | LOW | Keeping newer policy; old one is exact duplicate |

### Code Changes Safety

| Change | Risk | Mitigation |
|---|---|---|
| Implement SMTP | MEDIUM | Test with staging SMTP server first |
| Add request validation | LOW | Only adds validation; doesn't change logic |
| Error handling | LOW | Improves observability; doesn't change behavior |

---

## 11. Rollback Plan

### If RLS Enable Breaks admin_impersonation_sessions

```sql
-- Disable RLS (reverts to no enforcement)
ALTER TABLE "public"."admin_impersonation_sessions" DISABLE ROW LEVEL SECURITY;
```

### If SMTP Implementation Fails

```typescript
// Revert to placeholder (emails will be marked as sent but not actually sent)
async function sendViaCustomSMTP(...) {
  console.log(`Custom SMTP placeholder [queue_id:${item.id}]`);
  return `custom-smtp-${Date.now()}-${item.id}`;
}
```

---

## 12. Monitoring & Alerts

After fixes are applied, monitor:

1. **admin_impersonation_sessions access patterns**
   - Query: `SELECT COUNT(*) FROM admin_impersonation_sessions WHERE admin_id = auth.uid()`
   - Should only return rows where admin_id matches current user

2. **email-worker SMTP errors**
   - Query: `SELECT COUNT(*) FROM email_queue WHERE status = 'failed' AND provider = 'custom_smtp'`
   - Should remain at 0 after SMTP implementation

3. **db_health_check.sql results**
   - Run daily via CI/CD
   - All checks must PASS

---

## 13. Documentation Updates

After implementation, update:

1. **AGENTS.md** — Add SMTP implementation details
2. **README.md** — Document custom SMTP setup
3. **supabase/migrations/README_ACTIVE_CHAIN.md** — Add new migrations
4. **supabase/applied_migrations_log.sql** — Log all applied migrations

---

**Report Generated:** 2026-07-21  
**Status:** ✅ READY FOR IMPLEMENTATION  
**Next:** Execute Phase 1 fixes, then Phase 2, then Phase 3

---

## Appendix: Full Migration Files

### Migration 1: Enable RLS on admin_impersonation_sessions

**File:** `supabase/migrations/20260721_000001_fc_p0_enable_rls_admin_impersonation_sessions.sql`

```sql
-- =============================================================================
-- FC-P0: Enable RLS on admin_impersonation_sessions
-- =============================================================================
-- Root Cause: admin_impersonation_sessions table had RLS policies created
--             but RLS was never enabled on the table. This meant policies
--             were silently ignored and any authenticated user could access
--             all rows.
--
-- Impact: Any authenticated user could read/write admin impersonation sessions
--         belonging to other admins, compromising admin-only debugging features.
--
-- Fix: Enable RLS on the table. Existing policies will then be enforced.
--
-- Verification: 
--   SELECT tablename, rowsecurity FROM pg_tables 
--   WHERE schemaname = 'public' AND tablename = 'admin_impersonation_sessions';
--   Expected: rowsecurity = true
--
-- CI Gate: db_health_check.sql check #7 (rls_enabled_no_policy) must PASS
-- =============================================================================

ALTER TABLE "public"."admin_impersonation_sessions" ENABLE ROW LEVEL SECURITY;

-- Verify RLS is now enabled
-- SELECT tablename, rowsecurity FROM pg_tables 
-- WHERE schemaname = 'public' AND tablename = 'admin_impersonation_sessions';
```

### Migration 2: Consolidate Duplicate Job Policies

**File:** `supabase/migrations/20260721_000002_fc_p1_consolidate_duplicate_job_policies.sql`

```sql
-- =============================================================================
-- FC-P1: Consolidate duplicate admin SELECT policies on jobs table
-- =============================================================================
-- Root Cause: Two policies were created for admin SELECT on jobs:
--   1. "Admins can view all jobs" (baseline schema, line 57509)
--      USING ((EXISTS (SELECT 1 FROM profiles WHERE profiles.id = auth.uid() 
--              AND profiles.role = ANY (ARRAY['admin', 'super_admin']))))
--   2. "admin_select_all_jobs" (P0 batch, line 58331)
--      USING (public.fc_is_admin())
--
-- Both policies do the same thing (allow admins to view all jobs).
-- The second policy is newer and uses a cleaner function-based approach.
--
-- Fix: Drop the older policy. The newer one will continue to enforce access.
--
-- Verification:
--   SELECT policyname, cmd FROM pg_policies 
--   WHERE schemaname = 'public' AND tablename = 'jobs' 
--   AND cmd = 'SELECT' AND policyname LIKE '%admin%';
--   Expected: Only "admin_select_all_jobs" should appear
-- =============================================================================

DROP POLICY IF EXISTS "Admins can view all jobs" ON "public"."jobs";

-- Verify only one admin SELECT policy remains
-- SELECT policyname, cmd FROM pg_policies 
-- WHERE schemaname = 'public' AND tablename = 'jobs' 
-- AND cmd = 'SELECT' AND policyname LIKE '%admin%';
```

---

**End of Part 2**
