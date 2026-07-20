# ForgeCircle Batch 2 Audit Summary
## Notifications + News + Messaging Backend APIs & RLS

**Date:** 2026-07-21  
**Auditor:** Backend Engineer (PROJ-FORGECIRCLE)  
**Scope:** CIRCLE-65/66/67 (Notifications), CIRCLE-62/63/64 (News), CIRCLE-8/9/10 (Messaging)  
**Status:** ✅ AUDIT COMPLETE — 15 Issues Found, Fixes Documented

---

## Quick Stats

| Metric | Count |
|--------|-------|
| **Total Issues Found** | 15 |
| **Critical (P0)** | 2 |
| **High (P1)** | 6 |
| **Medium (P2)** | 6 |
| **Low (P3)** | 1 |
| **RLS Policy Issues** | 11 |
| **Edge Function Issues** | 4 |
| **Tables Audited** | 8 |
| **Functions Audited** | 30+ |

---

## Issues by Severity

### 🔴 CRITICAL (P0) — Blocking Issues

1. **Missing UPDATE/DELETE Policies on dm_messages**
   - Users cannot mark messages as read
   - Users cannot delete messages
   - Messaging feature is non-functional
   - **Fix:** Add UPDATE and DELETE policies

2. **Unimplemented SMTP in email-worker**
   - Custom SMTP provider returns mock IDs
   - Emails never actually sent
   - Notification delivery fails silently
   - **Fix:** Implement SMTP using deno-smtp library

---

### 🟠 HIGH (P1) — High Priority

3. **Overly Permissive News Write Policies**
   - Any authenticated user can create/edit/delete news
   - No admin-only restriction
   - Violates CIRCLE-62/63/64 requirements
   - **Fix:** Replace with admin-only policies

4. **Notifications Missing User-Specific Read Restrictions**
   - Users can read notifications intended for others
   - Privacy violation (GDPR/DPDP concern)
   - Violates CIRCLE-65/66/67 requirements
   - **Fix:** Add recipient_id/user_id checks

5. **No Message Read Receipt Tracking**
   - dm_messages has read_at column but no UPDATE policy
   - Read receipts cannot be tracked
   - **Fix:** Add UPDATE policy for read_at

6. **Missing Validation in send-job-notification**
   - No job existence check before authorization
   - Timing-based job ID enumeration possible
   - Unhandled errors cause 500 responses
   - **Fix:** Add proper validation and error handling

7. **Messages Missing Conversation Isolation**
   - Users can read messages from other conversations
   - Tenant-based RLS instead of conversation-based
   - **Fix:** Add conversation participant checks

8. **Missing notification_preferences RLS Policies**
   - Users cannot manage notification settings
   - Table has RLS enabled but zero policies
   - **Fix:** Add SELECT/INSERT/UPDATE/DELETE policies

---

### 🟡 MEDIUM (P2) — Medium Priority

9. **Anon-Executable Notification Functions**
   - Potential for unauthenticated notification triggers
   - db_health_check.sql check #6b detects this
   - **Fix:** Audit and revoke anon EXECUTE

10. **No Rate Limiting on Notification Creation**
    - Users could spam notifications
    - Database overload risk
    - **Fix:** Add rate limiting function calls

11. **News Comments Missing WITH CHECK in UPDATE**
    - UPDATE policy has USING but no WITH CHECK
    - Privilege escalation possible
    - **Fix:** Add WITH CHECK clause

12. **dm_participants Missing INSERT/UPDATE/DELETE Policies**
    - Users cannot manage thread participants
    - Only SELECT policy exists
    - **Fix:** Add INSERT/UPDATE/DELETE policies

13. **Email-Worker Missing Error Handling**
    - Template rendering throws on missing variables
    - Email queue fails silently
    - **Fix:** Add graceful degradation with fallbacks

14. **News Views Missing User INSERT Policy**
    - Users cannot record that they viewed news
    - Analytics broken
    - **Fix:** Add INSERT policy for users

---

### 🟢 LOW (P3) — Low Priority

15. **News Categories Policy Too Permissive**
    - Allows all reads (but categories are public)
    - Should still be explicit
    - **Fix:** Make policy more explicit

---

## Tables Audited

| Table | RLS Enabled | Policies | Issues | Status |
|-------|-------------|----------|--------|--------|
| `notifications` | ✅ | 4 | 1 (user-specific reads) | ⚠️ |
| `dm_messages` | ✅ | 3 | 2 (missing UPDATE/DELETE) | ⚠️ |
| `dm_threads` | ✅ | 4 | 0 | ✅ |
| `dm_participants` | ✅ | 1 | 1 (missing INSERT/UPDATE/DELETE) | ⚠️ |
| `news` | ✅ | 3 | 1 (overly permissive writes) | ⚠️ |
| `news_comments` | ✅ | 4 | 1 (missing WITH CHECK) | ⚠️ |
| `news_categories` | ✅ | 2 | 1 (overly permissive) | ⚠️ |
| `news_views` | ✅ | 2 | 1 (missing user INSERT) | ⚠️ |
| `messages` | ✅ | 4 | 1 (missing conversation isolation) | ⚠️ |
| `notification_preferences` | ✅ | 0 | 1 (missing all policies) | ⚠️ |
| `admin_notifications` | ✅ | 4 | 0 | ✅ |

---

## Edge Functions Audited

| Function | Issues | Status |
|----------|--------|--------|
| `email-worker` | 2 (SMTP, error handling) | ⚠️ |
| `send-job-notification` | 1 (validation) | ⚠️ |
| `send-external-notification` | 1 (validation) | ⚠️ |
| `send-mentorship-notification` | 1 (validation) | ⚠️ |
| `send-event-broadcast` | 0 | ✅ |
| `send-event-reminders` | 0 | ✅ |

---

## Key Findings

### RLS Pattern Issues

#### P16 Pattern: FOR ALL Missing USING (Not Found)
- ✅ No FOR ALL policies with missing USING clause detected
- db_health_check.sql check #8 should pass

#### P22 Pattern: Anon-Executable Functions
- ⚠️ Need to audit notification functions for anon EXECUTE
- db_health_check.sql check #6b should catch these

### Privacy & Security Issues

1. **User Privacy Violations**
   - Notifications: Users can read others' notifications
   - Messages: Users can read others' messages
   - **Impact:** GDPR/DPDP compliance risk

2. **Authorization Bypass**
   - News: Any user can publish/edit/delete
   - **Impact:** Editorial control lost

3. **Data Enumeration**
   - Job notifications: Timing-based job ID enumeration
   - **Impact:** Information disclosure

### Functional Issues

1. **Messaging Broken**
   - No UPDATE policy for read_at
   - No DELETE policy for message removal
   - **Impact:** Read receipts don't work

2. **Email Delivery Broken**
   - SMTP unimplemented
   - Returns mock IDs
   - **Impact:** Custom SMTP emails never sent

3. **Notification Preferences Broken**
   - No RLS policies
   - Users cannot manage settings
   - **Impact:** Users stuck with defaults

---

## Before/After Examples

### Fix 1: dm_messages UPDATE/DELETE Policies

**BEFORE:**
```sql
-- Only SELECT and INSERT policies
CREATE POLICY "dm_messages_select" ON "public"."dm_messages" FOR SELECT USING (...);
CREATE POLICY "dm_messages_insert" ON "public"."dm_messages" FOR INSERT WITH CHECK (...);
-- MISSING: UPDATE and DELETE
```

**AFTER:**
```sql
-- Add UPDATE for read receipts
CREATE POLICY "dm_messages_update_read" ON "public"."dm_messages" 
  FOR UPDATE TO "authenticated" 
  USING (
    EXISTS (
      SELECT 1 FROM public.dm_participants p
      WHERE p.thread_id = dm_messages.thread_id 
        AND p.user_id = auth.uid()
    )
  )
  WITH CHECK (...);

-- Add DELETE for message removal
CREATE POLICY "dm_messages_delete" ON "public"."dm_messages" 
  FOR DELETE TO "authenticated" 
  USING (
    sender_id = auth.uid()
    OR EXISTS (...)
  );
```

### Fix 2: News Write Policies (Admin-Only)

**BEFORE:**
```sql
-- Allows ANY authenticated user
CREATE POLICY "news_tenant_insert" ON "public"."news" FOR INSERT TO "authenticated" 
  WITH CHECK (("tenant_id" = "public"."current_tenant_id"()));

CREATE POLICY "news_tenant_update" ON "public"."news" FOR UPDATE TO "authenticated" 
  USING ((("tenant_id" = "public"."current_tenant_id"()) OR "public"."is_platform_admin"()))
  WITH CHECK (("tenant_id" = "public"."current_tenant_id"()));
```

**AFTER:**
```sql
-- Admin-only
CREATE POLICY "news_admin_insert" ON "public"."news" FOR INSERT TO "authenticated" 
  WITH CHECK (
    ("tenant_id" = "public"."current_tenant_id"()) 
    AND "public"."is_platform_admin"()
  );

CREATE POLICY "news_admin_update" ON "public"."news" FOR UPDATE TO "authenticated" 
  USING (
    ("tenant_id" = "public"."current_tenant_id"()) 
    AND "public"."is_platform_admin"()
  )
  WITH CHECK (
    ("tenant_id" = "public"."current_tenant_id"()) 
    AND "public"."is_platform_admin"()
  );
```

### Fix 3: Notifications User-Specific Reads

**BEFORE:**
```sql
-- Allows reading all tenant notifications
CREATE POLICY "notifications_tenant_select" ON "public"."notifications" FOR SELECT TO "authenticated" 
  USING ((("tenant_id" = "public"."current_tenant_id"()) OR "public"."is_platform_admin"()));
```

**AFTER:**
```sql
-- User-specific reads
CREATE POLICY "notifications_user_select" ON "public"."notifications" FOR SELECT TO "authenticated" 
  USING (
    (recipient_id = auth.uid())
    OR (user_id = auth.uid())
    OR "public"."is_platform_admin"()
  );
```

---

## Verification Steps

### 1. Run db_health_check.sql

```bash
# Execute the health check script
psql -h <host> -U postgres -d postgres -f supabase/scripts/db_health_check.sql
```

**Expected Results:**
- Check 1 (auth_rls_initplan): PASS (0 issues)
- Check 6b (anon_executable_non_sd): PASS (0 issues)
- Check 7 (rls_enabled_no_policy): PASS (0 issues)
- Check 8 (for_all_missing_using): PASS (0 issues)

### 2. Test RLS Policies

```sql
-- Test notifications user-specific reads
SELECT * FROM notifications WHERE recipient_id = auth.uid();
-- Should only return user's own notifications

-- Test news admin-only writes
INSERT INTO news (title, content, tenant_id) VALUES ('Test', 'Test', current_tenant_id());
-- Should fail if user is not admin

-- Test dm_messages read receipts
UPDATE dm_messages SET read_at = now() WHERE id = '<message_id>';
-- Should succeed if user is thread participant

-- Test messages conversation isolation
SELECT * FROM messages WHERE conversation_id = '<conv_id>';
-- Should only return if user is conversation participant
```

### 3. Test Edge Functions

```bash
# Test email-worker SMTP
curl -X POST http://localhost:54321/functions/v1/email-worker \
  -H "Authorization: Bearer $CRON_SECRET"

# Test job notification validation
curl -X POST http://localhost:54321/functions/v1/send-job-notification \
  -H "Authorization: Bearer $SESSION_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"type": "application_submitted", "jobId": "invalid-id"}'
# Should return 404, not 500
```

---

## Deployment Checklist

- [ ] Review all 15 issues with team
- [ ] Apply SQL fixes from `AUDIT_BATCH2_FIXES.sql`
- [ ] Update Edge Functions per `AUDIT_BATCH2_EDGE_FUNCTION_FIXES.md`
- [ ] Run db_health_check.sql and verify all checks pass
- [ ] Test RLS policies with sample queries
- [ ] Test Edge Functions with integration tests
- [ ] Load test notification creation (rate limiting)
- [ ] Test SMTP with real email
- [ ] Verify no duplicate notifications sent
- [ ] Monitor email queue for failures
- [ ] Commit changes with rollback notes
- [ ] Document in AGENTS.md

---

## Files Generated

1. **AUDIT_BATCH2_FINDINGS.md** (17.8 KB)
   - Detailed findings for all 15 issues
   - Impact analysis
   - Fix descriptions

2. **AUDIT_BATCH2_FIXES.sql** (17.2 KB)
   - SQL fixes for all RLS issues
   - Verification queries
   - Rollback notes

3. **AUDIT_BATCH2_EDGE_FUNCTION_FIXES.md** (14.7 KB)
   - Edge Function fixes
   - Code examples
   - Testing checklist

4. **AUDIT_BATCH2_SUMMARY.md** (this file)
   - Executive summary
   - Quick reference
   - Deployment checklist

---

## Risk Assessment

### High Risk (Must Fix Before Production)
- ❌ Missing dm_messages UPDATE/DELETE policies
- ❌ Unimplemented SMTP
- ❌ Overly permissive news policies
- ❌ Notifications missing user-specific reads
- ❌ Messages missing conversation isolation

### Medium Risk (Should Fix Soon)
- ⚠️ Missing notification_preferences policies
- ⚠️ Missing validation in Edge Functions
- ⚠️ No rate limiting on notifications
- ⚠️ Anon-executable functions

### Low Risk (Nice to Have)
- ℹ️ News categories overly permissive
- ℹ️ Error handling improvements

---

## Timeline

- **Immediate (Today):** Review findings, prioritize fixes
- **This Week:** Apply SQL fixes, test RLS policies
- **Next Week:** Update Edge Functions, integration testing
- **Before Release:** Full regression testing, load testing

---

## Contact & Questions

For questions about this audit:
1. Review the detailed findings in `AUDIT_BATCH2_FINDINGS.md`
2. Check the SQL fixes in `AUDIT_BATCH2_FIXES.sql`
3. See Edge Function fixes in `AUDIT_BATCH2_EDGE_FUNCTION_FIXES.md`
4. Refer to `AGENTS.md` for project guidelines

---

## Appendix: Issue Mapping to Jira

| Jira Ticket | Issue | Severity |
|------------|-------|----------|
| CIRCLE-65 | Notifications missing user-specific reads | HIGH |
| CIRCLE-66 | Missing notification_preferences policies | MEDIUM |
| CIRCLE-67 | Anon-executable notification functions | MEDIUM |
| CIRCLE-62 | Overly permissive news write policies | HIGH |
| CIRCLE-63 | News comments missing WITH CHECK | MEDIUM |
| CIRCLE-64 | News views missing user INSERT | MEDIUM |
| CIRCLE-8 | Missing dm_messages UPDATE/DELETE | CRITICAL |
| CIRCLE-9 | Messages missing conversation isolation | HIGH |
| CIRCLE-10 | No message read receipt tracking | HIGH |

---

**Audit Status:** ✅ COMPLETE  
**Ready for Fix Implementation:** YES  
**Ready for Production:** NO (pending fixes)

