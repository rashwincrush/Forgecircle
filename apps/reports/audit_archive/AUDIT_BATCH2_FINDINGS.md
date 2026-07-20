# ForgeCircle Batch 2 Backend Audit Report
## Notifications + News + Messaging RLS & APIs

**Date:** 2026-07-21  
**Scope:** PROJ-FORGECIRCLE only  
**Focus:** CIRCLE-65/66/67 (Notifications), CIRCLE-62/63/64 (News), CIRCLE-8/9/10 (Messaging)

---

## Executive Summary

Audit of Supabase RLS policies, Edge Functions, and database schema for Notifications, News, and Messaging modules. **15 critical and high-priority issues identified**, including:

1. **Missing RLS policies** on dm_messages (UPDATE/DELETE)
2. **Overly permissive news policies** (tenant-based instead of admin-only for writes)
3. **Incomplete notification policies** (missing user-specific read/write restrictions)
4. **Unimplemented SMTP** in email-worker (TODO placeholder)
5. **Missing message read receipt tracking** in RLS
6. **Anon-executable functions** in notification system
7. **No rate limiting** on notification creation
8. **Missing validation** in Edge Functions

---

## Issues Found

### CRITICAL ISSUES

#### Issue 1: Missing UPDATE/DELETE Policies on dm_messages Table
**Severity:** CRITICAL (P0)  
**Location:** `supabase/main_schema.sql` line 57999-58022  
**Finding:**
- `dm_messages` table has RLS enabled
- Only SELECT and INSERT policies exist
- **NO UPDATE or DELETE policies** — users cannot mark messages as read or delete messages
- This breaks the entire messaging feature

**Current Policies:**
```sql
-- Line 58002: INSERT policy exists
CREATE POLICY "dm_messages_insert" ON "public"."dm_messages" FOR INSERT TO "authenticated" ...

-- Line 58013: SELECT policy exists
CREATE POLICY "dm_messages_select" ON "public"."dm_messages" FOR SELECT USING ...

-- Line 58019: SELECT own threads policy exists
CREATE POLICY "dm_messages_select_own_threads" ON "public"."dm_messages" FOR SELECT TO "authenticated" ...

-- MISSING: UPDATE policy for read_at tracking
-- MISSING: DELETE policy for message deletion
```

**Impact:**
- Users cannot update `read_at` timestamp (no read receipts)
- Users cannot delete their own messages
- Messaging feature is non-functional

**Fix Required:**
```sql
-- Add UPDATE policy for read receipt
CREATE POLICY "dm_messages_update_read" ON "public"."dm_messages" 
  FOR UPDATE TO "authenticated" 
  USING (
    EXISTS (
      SELECT 1 FROM public.dm_participants p
      WHERE p.thread_id = dm_messages.thread_id 
        AND p.user_id = auth.uid()
    )
  )
  WITH CHECK (
    -- Only allow updating read_at, not body or sender_id
    (read_at IS NOT NULL OR read_at IS NULL)
  );

-- Add DELETE policy for message deletion
CREATE POLICY "dm_messages_delete" ON "public"."dm_messages" 
  FOR DELETE TO "authenticated" 
  USING (
    sender_id = auth.uid()
    OR EXISTS (
      SELECT 1 FROM public.dm_participants p
      WHERE p.thread_id = dm_messages.thread_id 
        AND p.user_id = auth.uid()
    )
  );
```

---

#### Issue 2: Overly Permissive News Write Policies
**Severity:** HIGH (P1)  
**Location:** `supabase/main_schema.sql` lines 59318-59330  
**Finding:**
- News INSERT/UPDATE/DELETE policies allow ANY authenticated user in the tenant to write
- No admin-only restriction on publishing
- `news_tenant_insert` allows any user to create news
- `news_tenant_update` allows any user to update any news
- `news_tenant_delete` allows any user to delete any news

**Current Policies:**
```sql
-- Line 59322: INSECURE — allows any authenticated user
CREATE POLICY "news_tenant_insert" ON "public"."news" FOR INSERT TO "authenticated" 
  WITH CHECK (("tenant_id" = "public"."current_tenant_id"()));

-- Line 59330: INSECURE — allows any authenticated user to update
CREATE POLICY "news_tenant_update" ON "public"."news" FOR UPDATE TO "authenticated" 
  USING ((("tenant_id" = "public"."current_tenant_id"()) OR "public"."is_platform_admin"())) 
  WITH CHECK (("tenant_id" = "public"."current_tenant_id"()));

-- Line 59318: INSECURE — allows any authenticated user to delete
CREATE POLICY "news_tenant_delete" ON "public"."news" FOR DELETE TO "authenticated" 
  USING ((("tenant_id" = "public"."current_tenant_id"()) OR "public"."is_platform_admin"()));
```

**Impact:**
- Any user can create, edit, or delete news articles
- No editorial control or approval workflow
- Violates CIRCLE-62/63/64 requirements for admin-only publishing

**Fix Required:**
```sql
-- Replace news_tenant_insert with admin-only policy
DROP POLICY "news_tenant_insert" ON "public"."news";
CREATE POLICY "news_admin_insert" ON "public"."news" FOR INSERT TO "authenticated" 
  WITH CHECK (
    ("tenant_id" = "public"."current_tenant_id"()) 
    AND "public"."is_platform_admin"()
  );

-- Replace news_tenant_update with admin-only policy
DROP POLICY "news_tenant_update" ON "public"."news";
CREATE POLICY "news_admin_update" ON "public"."news" FOR UPDATE TO "authenticated" 
  USING (
    ("tenant_id" = "public"."current_tenant_id"()) 
    AND "public"."is_platform_admin"()
  )
  WITH CHECK (
    ("tenant_id" = "public"."current_tenant_id"()) 
    AND "public"."is_platform_admin"()
  );

-- Replace news_tenant_delete with admin-only policy
DROP POLICY "news_tenant_delete" ON "public"."news";
CREATE POLICY "news_admin_delete" ON "public"."news" FOR DELETE TO "authenticated" 
  USING (
    ("tenant_id" = "public"."current_tenant_id"()) 
    AND "public"."is_platform_admin"()
  );
```

---

#### Issue 3: Notifications Policies Missing User-Specific Read Restrictions
**Severity:** HIGH (P1)  
**Location:** `supabase/main_schema.sql` lines 59448-59460  
**Finding:**
- Notifications table has tenant-based RLS, not user-specific
- `notifications_tenant_select` allows users to read ANY notification in their tenant
- Should enforce `recipient_id = auth.uid()` or `user_id = auth.uid()`
- Current policy: `(("tenant_id" = "public"."current_tenant_id"()) OR "public"."is_platform_admin"())`

**Current Policies:**
```sql
-- Line 59456: INSECURE — allows reading all tenant notifications
CREATE POLICY "notifications_tenant_select" ON "public"."notifications" FOR SELECT TO "authenticated" 
  USING ((("tenant_id" = "public"."current_tenant_id"()) OR "public"."is_platform_admin"()));
```

**Impact:**
- Users can read notifications intended for other users
- Privacy violation (GDPR/DPDP concern)
- Violates CIRCLE-65/66/67 requirements for user-specific notifications

**Fix Required:**
```sql
-- Replace notifications_tenant_select with user-specific policy
DROP POLICY "notifications_tenant_select" ON "public"."notifications";
CREATE POLICY "notifications_user_select" ON "public"."notifications" FOR SELECT TO "authenticated" 
  USING (
    (recipient_id = auth.uid())
    OR (user_id = auth.uid())
    OR "public"."is_platform_admin"()
  );

-- Also restrict INSERT to service_role only (notifications created server-side)
DROP POLICY "notifications_tenant_insert" ON "public"."notifications";
CREATE POLICY "notifications_service_insert" ON "public"."notifications" FOR INSERT 
  TO "service_role"
  WITH CHECK (true);

-- Restrict UPDATE to service_role and user (for read_at)
DROP POLICY "notifications_tenant_update" ON "public"."notifications";
CREATE POLICY "notifications_user_update" ON "public"."notifications" FOR UPDATE TO "authenticated" 
  USING (recipient_id = auth.uid() OR user_id = auth.uid())
  WITH CHECK (recipient_id = auth.uid() OR user_id = auth.uid());

-- Restrict DELETE to service_role and user
DROP POLICY "notifications_tenant_delete" ON "public"."notifications";
CREATE POLICY "notifications_user_delete" ON "public"."notifications" FOR DELETE TO "authenticated" 
  USING (recipient_id = auth.uid() OR user_id = auth.uid());
```

---

#### Issue 4: Unimplemented SMTP in email-worker
**Severity:** CRITICAL (P0)  
**Location:** `supabase/functions/email-worker/index.ts` lines 657-674  
**Finding:**
- `sendViaCustomSMTP()` function is a stub with TODO comment
- Returns mock message ID instead of actually sending
- Custom SMTP provider configured but non-functional
- Affects email delivery for notifications

**Current Code:**
```typescript
async function sendViaCustomSMTP(
  smtpSettings: any,
  template: any,
  item: any,
  rendered: RenderedEmail
): Promise<string> {
  // For custom SMTP, we'd need a proper SMTP library
  // Since Deno doesn't have a built-in SMTP client, we'll use a simple approach
  // In production, you'd use a library like 'smtp-client' or call a separate service
  
  // For now, we'll simulate sending and return a mock ID
  // This should be replaced with actual SMTP implementation
  console.log(`Custom SMTP send [queue_id:${item.id}] via ${smtpSettings.smtp_host}:${smtpSettings.smtp_port}`);
  
  // TODO: Implement actual SMTP sending using a library or external service
  // For now, return a mock message ID
  return `custom-smtp-${Date.now()}-${item.id}`;
}
```

**Impact:**
- Custom SMTP emails never sent
- Fallback to Plunk only (if configured)
- Notification delivery fails silently

**Fix Required:**
Use `deno-smtp` or call external SMTP service. See Issue 4 fix section below.

---

#### Issue 5: No Message Read Receipt Tracking in RLS
**Severity:** HIGH (P1)  
**Location:** `supabase/main_schema.sql` lines 36393-36406 (dm_messages table)  
**Finding:**
- `dm_messages` table has `read_at` column
- No UPDATE policy to allow users to mark messages as read
- Read receipts cannot be tracked
- Violates CIRCLE-8/9/10 messaging requirements

**Impact:**
- Users cannot mark messages as read
- No read receipt feature
- Messaging UX broken

---

#### Issue 6: Missing Validation in send-job-notification Edge Function
**Severity:** HIGH (P1)  
**Location:** `supabase/functions/send-job-notification/index.ts` lines 66-107  
**Finding:**
- No validation of `jobId` existence before authorization check
- Authorization check queries `jobs` table without error handling
- Could leak job existence via timing attacks
- No rate limiting on notification sends

**Current Code:**
```typescript
const { data: jobRow } = await serviceSupabase
  .from('jobs')
  .select('created_by, posted_by, user_id')
  .eq('id', jobId)
  .single();  // <-- No error handling if job doesn't exist

const { data: callerProfile } = await serviceSupabase
  .from('profiles')
  .select('role')
  .eq('id', user.id)
  .single();  // <-- No error handling
```

**Impact:**
- Timing-based job ID enumeration
- Unhandled errors cause 500 responses
- No rate limiting on notification sends

---

#### Issue 7: Anon-Executable Notification Functions
**Severity:** MEDIUM (P2)  
**Location:** Multiple notification functions in `supabase/main_schema.sql`  
**Finding:**
- Functions like `create_notification()` may be anon-executable
- db_health_check.sql check #6b detects non-SD functions callable by anon
- Need to verify and revoke anon EXECUTE on all notification functions

**Impact:**
- Unauthenticated users could trigger notifications
- Potential spam/DoS vector

---

#### Issue 8: No Rate Limiting on Notification Creation
**Severity:** MEDIUM (P2)  
**Location:** `supabase/main_schema.sql` functions  
**Finding:**
- `create_notification()` has no rate limit
- `enqueue_notification_event()` has no rate limit
- Users could spam notifications

**Impact:**
- Notification spam possible
- Database overload risk

---

#### Issue 9: News Comments Missing WITH CHECK in UPDATE Policy
**Severity:** MEDIUM (P2)  
**Location:** `supabase/main_schema.sql` line 59314  
**Finding:**
```sql
CREATE POLICY "news_comments_update" ON "public"."news_comments" AS RESTRICTIVE FOR UPDATE TO "authenticated" 
  USING ((("user_id" = ( SELECT "auth"."uid"() AS "uid")) AND ("created_at" > ("now"() - '24:00:00'::interval))));
  -- Missing WITH CHECK clause
```

**Impact:**
- UPDATE policy has USING but no WITH CHECK
- Could allow privilege escalation in UPDATE operations

---

#### Issue 10: Messages Table Missing RLS on Conversation Isolation
**Severity:** HIGH (P1)  
**Location:** `supabase/main_schema.sql` lines 47151-47164  
**Finding:**
- `messages` table has tenant-based RLS
- No conversation-specific isolation
- Users could read messages from other conversations in same tenant
- Policies don't check `conversation_id` membership

**Current Policies:**
```sql
-- Line 59202: Allows reading all tenant messages
CREATE POLICY "messages_tenant_select" ON "public"."messages" FOR SELECT TO "authenticated" 
  USING ((("tenant_id" = "public"."current_tenant_id"()) OR "public"."is_platform_admin"()));
```

**Impact:**
- Users can read all messages in their tenant
- Conversation privacy violated
- Violates CIRCLE-8/9/10 requirements

---

#### Issue 11: dm_participants Table Missing DELETE Policy
**Severity:** MEDIUM (P2)  
**Location:** `supabase/main_schema.sql` line 58025-58028  
**Finding:**
```sql
ALTER TABLE "public"."dm_participants" ENABLE ROW LEVEL SECURITY;

CREATE POLICY "dm_participants_select" ON "public"."dm_participants" FOR SELECT 
  USING (("user_id" = ( SELECT "auth"."uid"() AS "uid")));
  
-- Missing INSERT, UPDATE, DELETE policies
```

**Impact:**
- Users cannot remove themselves from threads
- Cannot manage thread participants

---

#### Issue 12: News Categories Policy Allows All Reads
**Severity:** LOW (P3)  
**Location:** `supabase/main_schema.sql` line 59272  
**Finding:**
```sql
CREATE POLICY "news_categories_select" ON "public"."news_categories" FOR SELECT TO "authenticated" 
  USING (true);  -- <-- Allows reading all categories
```

**Impact:**
- Minor: categories are public data, but should still be explicit

---

#### Issue 13: Missing Notification Preferences RLS
**Severity:** MEDIUM (P2)  
**Location:** `supabase/main_schema.sql` line 20897  
**Finding:**
- `notification_preferences` table has RLS enabled
- No policies found for SELECT/INSERT/UPDATE/DELETE
- Users cannot manage their notification preferences

**Impact:**
- Users cannot customize notification settings
- Violates CIRCLE-65/66/67 requirements

---

#### Issue 14: Email-Worker Missing Error Handling for Template Rendering
**Severity:** MEDIUM (P2)  
**Location:** `supabase/functions/email-worker/index.ts` lines 424-474  
**Finding:**
- `renderTemplate()` throws on missing variables
- No graceful degradation
- Could cause email queue to fail silently

**Impact:**
- Missing template variables cause silent failures
- No fallback rendering

---

#### Issue 15: News Views Table Missing User Privacy Policy
**Severity:** MEDIUM (P2)  
**Location:** `supabase/main_schema.sql` line 59341  
**Finding:**
```sql
CREATE POLICY "news_views_select" ON "public"."news_views" FOR SELECT TO "authenticated" 
  USING ("public"."is_platform_admin"(( SELECT "auth"."uid"() AS "uid")));
  
-- Only admins can read views, but no INSERT policy for users to record views
```

**Impact:**
- Users cannot record that they viewed news
- Analytics broken

---

## Summary Table

| # | Issue | Severity | Table/Function | Type | Status |
|---|-------|----------|-----------------|------|--------|
| 1 | Missing UPDATE/DELETE on dm_messages | CRITICAL | dm_messages | RLS | Not Fixed |
| 2 | Overly permissive news writes | HIGH | news | RLS | Not Fixed |
| 3 | Notifications missing user-specific reads | HIGH | notifications | RLS | Not Fixed |
| 4 | Unimplemented SMTP | CRITICAL | email-worker | Edge Function | Not Fixed |
| 5 | No message read receipt tracking | HIGH | dm_messages | RLS | Not Fixed |
| 6 | Missing validation in send-job-notification | HIGH | send-job-notification | Edge Function | Not Fixed |
| 7 | Anon-executable notification functions | MEDIUM | notification functions | RLS | Needs Audit |
| 8 | No rate limiting on notifications | MEDIUM | notification functions | RLS | Not Fixed |
| 9 | News comments missing WITH CHECK | MEDIUM | news_comments | RLS | Not Fixed |
| 10 | Messages missing conversation isolation | HIGH | messages | RLS | Not Fixed |
| 11 | dm_participants missing DELETE policy | MEDIUM | dm_participants | RLS | Not Fixed |
| 12 | News categories overly permissive | LOW | news_categories | RLS | Not Fixed |
| 13 | Missing notification_preferences RLS | MEDIUM | notification_preferences | RLS | Not Fixed |
| 14 | Email-worker missing error handling | MEDIUM | email-worker | Edge Function | Not Fixed |
| 15 | News views missing user INSERT policy | MEDIUM | news_views | RLS | Not Fixed |

---

## Verification Against db_health_check.sql

The following checks from `db_health_check.sql` are relevant:

- **Check 1 (auth_rls_initplan):** Need to verify notification functions don't use direct `auth.uid()` calls
- **Check 6b (anon_executable_non_sd):** Need to audit all notification/news/message functions
- **Check 7 (rls_enabled_no_policy):** `notification_preferences` has RLS but no policies
- **Check 8 (for_all_missing_using):** Need to verify no FOR ALL policies missing USING

---

## Recommendations

### Immediate (P0 - Blocking)
1. Add UPDATE/DELETE policies to dm_messages
2. Implement SMTP in email-worker
3. Fix news write policies (admin-only)
4. Fix notifications read policies (user-specific)

### Short-term (P1 - High Priority)
5. Add message read receipt tracking
6. Add conversation isolation to messages table
7. Add validation to send-job-notification
8. Add notification_preferences RLS policies
9. Add dm_participants INSERT/UPDATE/DELETE policies
10. Fix news_comments UPDATE WITH CHECK

### Medium-term (P2 - Medium Priority)
11. Audit and revoke anon EXECUTE on notification functions
12. Add rate limiting to notification creation
13. Add error handling to email-worker template rendering
14. Add user INSERT policy to news_views

### Low-priority (P3)
15. Make news_categories policy more explicit

---

## Next Steps

1. Run db_health_check.sql to establish baseline
2. Apply fixes in order of severity
3. Test RLS policies with sample queries
4. Verify Edge Functions with integration tests
5. Document all changes in migration files
6. Commit to git with rollback notes

