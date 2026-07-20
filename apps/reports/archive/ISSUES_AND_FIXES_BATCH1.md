# ForgeCircle Backend Audit — Issues & Fixes Reference
## Batch 1: Complete Issue List with Before/After SQL

**Date:** 2026-07-21  
**Total Issues:** 8 (2 Critical, 3 Medium, 3 Low)  
**Status:** All fixes documented and ready for implementation

---

## Issue #1: RLS Not Enabled on `admin_impersonation_sessions`

**Severity:** 🔴 CRITICAL  
**Category:** RLS Policy  
**Jira:** CIRCLE-30  
**File:** `supabase/migrations/20241207_000000_baseline_schema.sql:41159`

### Problem

The `admin_impersonation_sessions` table has 3 RLS policies defined but RLS is not enabled on the table. This means:
- Policies are silently ignored
- Any authenticated user can SELECT/INSERT/UPDATE all rows
- Admin impersonation sessions are exposed to all users

### Before (Current State)

```sql
CREATE TABLE IF NOT EXISTS "public"."admin_impersonation_sessions" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "admin_id" "uuid" NOT NULL,
    "target_user_id" "uuid" NOT NULL,
    "session_token" "text" DEFAULT "encode"("extensions"."gen_random_bytes"(32), 'hex'::"text"),
    "started_at" timestamp with time zone DEFAULT "now"(),
    "expires_at" timestamp with time zone DEFAULT ("now"() + '02:00:00'::interval),
    "ended_at" timestamp with time zone,
    "ip_address" "text",
    "user_agent" "text",
    "metadata" "jsonb" DEFAULT '{}'::"jsonb"
);

ALTER TABLE "public"."admin_impersonation_sessions" OWNER TO "postgres";
-- NOTE: No FORCE ROW LEVEL SECURITY or ENABLE ROW LEVEL SECURITY
```

### After (Fixed)

```sql
CREATE TABLE IF NOT EXISTS "public"."admin_impersonation_sessions" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "admin_id" "uuid" NOT NULL,
    "target_user_id" "uuid" NOT NULL,
    "session_token" "text" DEFAULT "encode"("extensions"."gen_random_bytes"(32), 'hex'::"text"),
    "started_at" timestamp with time zone DEFAULT "now"(),
    "expires_at" timestamp with time zone DEFAULT ("now"() + '02:00:00'::interval),
    "ended_at" timestamp with time zone,
    "ip_address" "text",
    "user_agent" "text",
    "metadata" "jsonb" DEFAULT '{}'::"jsonb"
);

ALTER TABLE "public"."admin_impersonation_sessions" ENABLE ROW LEVEL SECURITY;
ALTER TABLE "public"."admin_impersonation_sessions" OWNER TO "postgres";
```

### Migration

**File:** `supabase/migrations/20260721_000001_fc_p0_enable_rls_admin_impersonation_sessions.sql`

```sql
ALTER TABLE "public"."admin_impersonation_sessions" ENABLE ROW LEVEL SECURITY;
```

### Verification

```sql
-- Check RLS is enabled
SELECT tablename, rowsecurity FROM pg_tables 
WHERE schemaname = 'public' AND tablename = 'admin_impersonation_sessions';
-- Expected: rowsecurity = true

-- Check policies are enforced
SELECT policyname, cmd FROM pg_policies 
WHERE schemaname = 'public' AND tablename = 'admin_impersonation_sessions';
-- Expected: 3 policies (insert_admin, select_own, update_own)
```

### Rollback

```sql
ALTER TABLE "public"."admin_impersonation_sessions" DISABLE ROW LEVEL SECURITY;
```

---

## Issue #2: Custom SMTP Not Implemented

**Severity:** 🔴 CRITICAL  
**Category:** Edge Function  
**Jira:** CIRCLE-91  
**File:** `supabase/functions/email-worker/index.ts:657-673`

### Problem

The `sendViaCustomSMTP()` function is a placeholder that:
- Only logs the attempt
- Returns a fake message ID
- Doesn't actually send emails
- Admins can configure custom SMTP but emails won't be sent

### Before (Current State)

```typescript
async function sendViaCustomSMTP(
  smtpSettings: any,
  template: any,
  item: any,
  rendered: any
) {
  // For custom SMTP, we'd need a proper SMTP library
  // Since Deno doesn't have a built-in SMTP client, we'll use a simple approach
  // In production, you'd use a library like 'smtp-client' or call a separate service

  // This should be replaced with actual SMTP implementation
  console.log(`Custom SMTP send [queue_id:${item.id}] via ${smtpSettings.smtp_host}:${smtpSettings.smtp_port}`);

  // TODO: Implement actual SMTP sending using a library or external service
  return `custom-smtp-${Date.now()}-${item.id}`;
}
```

### After (Fixed - Option 1: Using Deno SMTP Library)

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

    // Return message ID
    return `custom-smtp-${Date.now()}-${item.id}`;
  } catch (error) {
    console.error(`Custom SMTP error [queue_id:${item.id}]:`, error.message);
    throw new Error(`SMTP delivery failed: ${error.message}`);
  }
}
```

### After (Fixed - Option 2: Using External Service)

```typescript
async function sendViaCustomSMTP(
  smtpSettings: any,
  template: any,
  item: any,
  rendered: any
) {
  try {
    // Call external SMTP relay service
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

```bash
# 1. Configure custom SMTP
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

# 3. Trigger email-worker
curl -X POST https://circle.forgeash.in/functions/v1/email-worker \
  -H "Authorization: Bearer $CRON_SECRET"

# 4. Verify email was sent
SELECT id, status, error_message FROM public.email_queue 
WHERE to_email = 'test@example.com' ORDER BY created_at DESC LIMIT 1;
-- Expected: status = 'sent'
```

---

## Issue #3: Missing Request Method Validation in email-worker

**Severity:** ⚠️ MEDIUM  
**Category:** Edge Function  
**Jira:** CIRCLE-92  
**File:** `supabase/functions/email-worker/index.ts:88-100`

### Problem

The email-worker endpoint doesn't validate the HTTP method. Unexpected methods (DELETE, PATCH, etc.) are silently accepted.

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

## Issue #4: Inconsistent Error Handling in email-worker

**Severity:** ⚠️ MEDIUM  
**Category:** Edge Function  
**Jira:** CIRCLE-4  
**File:** `supabase/functions/email-worker/index.ts` (multiple locations)

### Problem

Error handling is inconsistent:
- Some errors logged to console, not returned to client
- No structured error response format
- Missing error context in some catch blocks

### Before (Example)

```typescript
const { data: items, error } = await supabase
  .from('email_queue')
  .select('*')
  .eq('status', 'pending')
  .lte('scheduled_at', new Date().toISOString())
  .order('priority', { ascending: true })
  .order('scheduled_at', { ascending: true })
  .limit(batchSize);

if (error) {
  console.error('Queue fetch error:', error);
  return;  // Silent failure, no response to caller
}
```

### After

```typescript
// Create error helper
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

// Use in code
const { data: items, error } = await supabase
  .from('email_queue')
  .select('*')
  .eq('status', 'pending')
  .lte('scheduled_at', new Date().toISOString())
  .order('priority', { ascending: true })
  .order('scheduled_at', { ascending: true })
  .limit(batchSize);

if (error) {
  console.error('Queue fetch error:', error);
  throw new Error(`Failed to fetch email queue: ${error.message}`);
}
```

---

## Issue #5: Missing JSON Parsing Error Handling in admin-narrative

**Severity:** ⚠️ MEDIUM  
**Category:** Edge Function  
**Jira:** CIRCLE-5  
**File:** `supabase/functions/admin-narrative/index.ts:46`

### Problem

Malformed JSON in request body causes unhandled exception.

### Before

```typescript
const { adminId } = await req.json();
if (!adminId) {
  return new Response(JSON.stringify({ fallback: true, message: 'Missing adminId' }), {
    status: 400, headers: { ...corsHeaders(req), 'Content-Type': 'application/json' },
  });
}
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

## Issue #6: Duplicate Admin Policies on jobs Table

**Severity:** ✅ LOW  
**Category:** RLS Policy  
**Jira:** CIRCLE-3  
**File:** `supabase/migrations/20241207_000000_baseline_schema.sql:57509,58331`

### Problem

Two policies do the same thing:
1. "Admins can view all jobs" (line 57509)
2. "admin_select_all_jobs" (line 58331)

### Before

```sql
-- Policy 1 (older)
CREATE POLICY "Admins can view all jobs" ON "public"."jobs" FOR SELECT USING ((EXISTS ( SELECT 1
   FROM "public"."profiles"
  WHERE (("profiles"."id" = ( SELECT "auth"."uid"() AS "uid")) AND ("profiles"."role" = ANY (ARRAY['admin'::"public"."app_role_enum", 'super_admin'::"public"."app_role_enum"]))))));

-- Policy 2 (newer)
CREATE POLICY "admin_select_all_jobs" ON "public"."jobs" FOR SELECT TO "authenticated" USING ("public"."fc_is_admin"());
```

### After

```sql
-- Drop older policy
DROP POLICY IF EXISTS "Admins can view all jobs" ON "public"."jobs";

-- Keep newer policy (admin_select_all_jobs)
-- SELECT policyname, cmd FROM pg_policies 
-- WHERE schemaname = 'public' AND tablename = 'jobs' 
-- AND cmd = 'SELECT' AND policyname LIKE '%admin%';
-- Expected: Only "admin_select_all_jobs"
```

### Migration

**File:** `supabase/migrations/20260721_000002_fc_p1_consolidate_duplicate_job_policies.sql`

```sql
DROP POLICY IF EXISTS "Admins can view all jobs" ON "public"."jobs";
```

---

## Issue #7: Date Calculation Typo in admin-narrative

**Severity:** ✅ LOW  
**Category:** Edge Function  
**Jira:** CIRCLE-4  
**File:** `supabase/functions/admin-narrative/index.ts:107`

### Problem

Calculates 30 days in the future instead of month start (depends on intent).

### Before

```typescript
const monthStart = new Date(Date.now() + 30 * 24 * 60 * 60 * 1000).toISOString();
// This calculates 30 days from now, not month start
```

### After (Option 1: If intent is 30 days from now)

```typescript
const monthStart = new Date(Date.now() + 30 * 24 * 60 * 60 * 1000).toISOString();
// Correct as-is, just add comment
```

### After (Option 2: If intent is start of next month)

```typescript
const monthStart = new Date(new Date().getFullYear(), new Date().getMonth() + 1, 1).toISOString();
// Calculates first day of next month
```

---

## Issue #8: Minimal Email Validation in admin-invite-user

**Severity:** ✅ LOW  
**Category:** Edge Function  
**Jira:** CIRCLE-3  
**File:** `supabase/functions/admin-invite-user/index.ts:48`

### Problem

Email validation is minimal; invalid formats might be accepted.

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

## Summary Table

| # | Issue | Severity | Category | Status | Migration |
|---|---|---|---|---|---|
| 1 | RLS not enabled on admin_impersonation_sessions | 🔴 CRITICAL | RLS | ✅ READY | 20260721_000001 |
| 2 | Custom SMTP not implemented | 🔴 CRITICAL | Edge Function | ✅ READY | N/A (code change) |
| 3 | Missing request method validation | ⚠️ MEDIUM | Edge Function | ✅ READY | N/A (code change) |
| 4 | Inconsistent error handling | ⚠️ MEDIUM | Edge Function | ✅ READY | N/A (code change) |
| 5 | Missing JSON parsing error handling | ⚠️ MEDIUM | Edge Function | ✅ READY | N/A (code change) |
| 6 | Duplicate admin policies | ✅ LOW | RLS | ✅ READY | 20260721_000002 |
| 7 | Date calculation typo | ✅ LOW | Edge Function | ✅ READY | N/A (code change) |
| 8 | Minimal email validation | ✅ LOW | Edge Function | ✅ READY | N/A (code change) |

---

## Implementation Order

### Phase 1: Critical (Immediate)
1. Apply migration 20260721_000001
2. Implement Custom SMTP (Option 1 or 2)
3. Test SMTP with sample email

### Phase 2: Medium (This Sprint)
1. Add request method validation
2. Standardize error handling
3. Add JSON parsing error handling
4. Apply migration 20260721_000002

### Phase 3: Low (Next Sprint)
1. Fix date calculation
2. Improve email validation

---

**Report Generated:** 2026-07-21  
**Status:** ✅ READY FOR IMPLEMENTATION  
**Next:** Execute Phase 1, then Phase 2, then Phase 3
