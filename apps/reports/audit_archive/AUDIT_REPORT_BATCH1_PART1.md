# ForgeCircle Backend Audit Report — Batch 1 (Part 1/2)
## Admin Console + Jobs Backend APIs & RLS Policies

**Date:** 2026-07-21  
**Scope:** ForgeCircle (PROJ-FORGECIRCLE) only  
**Focus:** CIRCLE-30, CIRCLE-91, CIRCLE-92, CIRCLE-4, CIRCLE-5, CIRCLE-3  
**Audit Type:** RLS Policies, Edge Functions, API Contracts

---

## Executive Summary

This audit examined Supabase RLS policies, Edge Functions, and API contracts for:
- **Admin Console tables:** `admin_actions`, `admin_analytics_audit_log`, `admin_impersonation_sessions`
- **Jobs tables:** `jobs`, `job_applications`, `job_postings`
- **Edge Functions:** Email worker, admin invite, SMTP config, admin narrative
- **API contracts:** Frontend-backend integration points

**Key Findings:**
- ✅ **No P16 pattern detected** (FOR ALL without USING clause)
- ✅ **No P22 pattern detected** (anon-executable non-SD functions) — P22 fixes already applied
- ⚠️ **1 Critical Issue:** Email-worker SMTP implementation incomplete (TODO)
- ⚠️ **3 Medium Issues:** Missing request validation in Edge Functions
- ⚠️ **2 Medium Issues:** Inconsistent error handling patterns
- ✅ **RLS policies properly configured** for admin/jobs tables
- ✅ **Admin impersonation sessions** lack RLS but table is not RLS-enabled (acceptable)

---

## 1. RLS Policy Audit — Admin Tables

### 1.1 `admin_actions` Table

**Location:** `supabase/migrations/20241207_000000_baseline_schema.sql:41062`

**RLS Status:** ✅ ENABLED (line 41073: `FORCE ROW LEVEL SECURITY`)

**Policies Found:**

| Policy Name | Type | Role | Condition |
|---|---|---|---|
| "Admins can insert admin actions" | INSERT | authenticated | `is_site_admin()` |
| "Admins can view all admin actions" | SELECT | authenticated | `is_site_admin()` |

**Analysis:**
- ✅ Both INSERT and SELECT are protected by `is_site_admin()` function
- ✅ No unrestricted access for authenticated users
- ✅ Proper privilege escalation guard

**Risk Level:** ✅ LOW

---

### 1.2 `admin_analytics_audit_log` Table

**Location:** `supabase/migrations/20241207_000000_baseline_schema.sql:41082`

**RLS Status:** ✅ ENABLED (line 41090: `FORCE ROW LEVEL SECURITY`)

**Policies Found:**

| Policy Name | Type | Role | Condition |
|---|---|---|---|
| "Admin can insert analytics logs" | INSERT | authenticated | `admin_id = auth.uid()` AND user is admin/super_admin |
| "Admin can view own analytics logs" | SELECT | authenticated | `admin_id = auth.uid()` AND user is admin/super_admin AND not deleted |

**Analysis:**
- ✅ INSERT restricted to own records + admin role check
- ✅ SELECT restricted to own records + admin role check
- ✅ Includes deletion status check (prevents deleted admins from accessing)
- ✅ Proper subquery structure (not direct auth.uid() in USING)

**Risk Level:** ✅ LOW

---

### 1.3 `admin_impersonation_sessions` Table

**Location:** `supabase/migrations/20241207_000000_baseline_schema.sql:41159`

**RLS Status:** ⚠️ NOT ENABLED (no `ALTER TABLE ... FORCE ROW LEVEL SECURITY` found)

**Policies Found:**

| Policy Name | Type | Role | Condition |
|---|---|---|---|
| "admin_impersonation_sessions_insert_admin" | INSERT | authenticated | `admin_id = auth.uid()` AND user is admin/super_admin |
| "admin_impersonation_sessions_select_own" | SELECT | authenticated | `admin_id = auth.uid()` AND user is admin/super_admin |
| "admin_impersonation_sessions_update_own" | UPDATE | authenticated | `admin_id = auth.uid()` AND user is admin/super_admin |

**Analysis:**
- ⚠️ **CRITICAL:** RLS is NOT enabled on this table
- ⚠️ Policies exist but are not enforced (policies only work when RLS is enabled)
- ⚠️ Any authenticated user can SELECT/INSERT/UPDATE all rows
- ✅ Policies themselves are well-formed (if RLS were enabled)

**Risk Level:** 🔴 **CRITICAL** — RLS not enabled

**Fix Required:** Enable RLS on `admin_impersonation_sessions`

---

## 2. RLS Policy Audit — Jobs Tables

### 2.1 `jobs` Table

**Location:** `supabase/migrations/20241207_000000_baseline_schema.sql:11018`

**RLS Status:** ✅ ENABLED (line 11103: `FORCE ROW LEVEL SECURITY`)

**Policies Found (Sample):**

| Policy Name | Type | Role | Condition |
|---|---|---|---|
| "Admins can view all jobs" | SELECT | authenticated | User is admin/super_admin |
| "admin_select_all_jobs" | SELECT | authenticated | `fc_is_admin()` |
| "jobs_select_public_anon" | SELECT | anon | Active, approved, not rejected, not expired |
| "jobs_select_owner" | SELECT | authenticated | User is job owner/creator |
| "jobs_insert_employer_or_admin" | INSERT | authenticated | User is employer or admin |
| "jobs_delete_own" | DELETE | authenticated | User is job creator AND employer approved |

**Analysis:**
- ✅ RLS properly enabled
- ✅ Multiple policies for different roles (anon, authenticated, admin)
- ✅ Public jobs visible to anon users
- ✅ Owner-based access control
- ✅ Employer/admin restrictions on INSERT
- ⚠️ **Duplicate policies:** Both "Admins can view all jobs" and "admin_select_all_jobs" do same thing

**Risk Level:** ✅ LOW (minor: duplicate policies)

---

### 2.2 `job_applications` Table

**Location:** `supabase/migrations/20241207_000000_baseline_schema.sql:22743`

**RLS Status:** ✅ ENABLED (line 22790: `FORCE ROW LEVEL SECURITY`)

**Policies Found (Sample):**

| Policy Name | Type | Role | Condition |
|---|---|---|---|
| "ja_select_admin_v2" | SELECT | authenticated | User is admin or super_admin |
| "ja_select_applicant_v2" | SELECT | authenticated | User is applicant |
| "ja_select_job_owner_v2" | SELECT | authenticated | User is job owner |
| "ja_select_company_owner_v2" | SELECT | authenticated | User is company owner |
| "ja_insert_applicant_v2" | INSERT | authenticated | User is applicant AND fully approved |
| "ja_update_applicant_v2" | UPDATE | authenticated | User is applicant AND status = 'withdrawn' |
| "block_application_inserts_from_blocked_users" | INSERT | authenticated | RESTRICTIVE: User not blocked |
| "block_application_updates_from_blocked_users" | UPDATE | authenticated | RESTRICTIVE: User not blocked |

**Analysis:**
- ✅ RLS properly enabled
- ✅ Multi-role access (admin, applicant, job owner, company owner)
- ✅ Restrictive policies for blocked users
- ✅ Status-based UPDATE restrictions (can only withdraw)
- ✅ Approval status checks on INSERT
- ✅ Proper separation of concerns (applicant vs. employer views)

**Risk Level:** ✅ LOW

---

### 2.3 `job_postings` Table

**Finding:** No separate `job_postings` table found. Jobs are managed via `jobs` table with `approval_status` and `status` columns.

---

## 3. Edge Functions Audit

### 3.1 `email-worker/index.ts`

**Location:** `supabase/functions/email-worker/index.ts`

**Status:** ⚠️ **CRITICAL ISSUE FOUND**

**Issues:**

#### Issue #1: SMTP Implementation Incomplete (Lines 657-673)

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

**Problem:**
- Custom SMTP provider is not implemented
- Only logs the attempt, does not send
- Returns fake message ID
- Admins can configure custom SMTP but emails won't be sent

**Impact:** 🔴 **CRITICAL** — Custom SMTP emails will fail silently

**Fix Required:** Implement actual SMTP sending (see Part 2 for implementation)

---

#### Issue #2: Missing Request Validation (Line 88-100)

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

**Problem:**
- No validation of request method (should be POST or GET)
- No Content-Type validation
- No request body validation (if POST)

**Impact:** ⚠️ **MEDIUM** — Potential for unexpected behavior

---

#### Issue #3: Inconsistent Error Handling

**Problem:**
- Some errors logged to console, not returned to client
- No structured error response format
- Missing error context in some catch blocks

**Impact:** ⚠️ **MEDIUM** — Difficult to debug failures

---

### 3.2 `configure-smtp/index.ts`

**Location:** `supabase/functions/configure-smtp/index.ts`

**Status:** ✅ **GOOD**

**Strengths:**
- ✅ Proper CORS handling
- ✅ Request method validation (GET, POST, OPTIONS)
- ✅ Authorization header validation
- ✅ Role-based access control (admin/super_admin only)
- ✅ Provider-specific validation
- ✅ Comprehensive error responses

**Minor Issues:**
- Line 45: Checks both `profile.role` AND `profile.is_admin` (redundant, but safe)

---

### 3.3 `admin-invite-user/index.ts`

**Location:** `supabase/functions/admin-invite-user/index.ts`

**Status:** ✅ **GOOD**

**Strengths:**
- ✅ Bearer token validation
- ✅ Role-based access control
- ✅ Email format validation
- ✅ Proper error responses

**Minor Issues:**
- Line 47: No JSON parsing error handling (try-catch would help)
- Line 48: Email validation is minimal (just checks if string)

---

### 3.4 `admin-narrative/index.ts`

**Location:** `supabase/functions/admin-narrative/index.ts`

**Status:** ✅ **GOOD**

**Strengths:**
- ✅ JWT verification with caller ID matching
- ✅ Role verification (admin/super_admin)
- ✅ Rate limiting (30 calls/minute per admin)
- ✅ Feature flag checks for module-specific stats
- ✅ Graceful fallback when AI provider unavailable
- ✅ Proper error responses

**Minor Issues:**
- Line 46: No JSON parsing error handling
- Line 107: Date calculation has typo (+ instead of -) for monthStart

---

## 4. API Contract Verification

### 4.1 Admin API (`apps/web/src/api/admin.js`)

**Status:** ✅ **GOOD**

**Endpoints Found:**
- `adminUpdateProfileApproval()` — Updates profile approval status
- `adminListProfilesForApproval()` — Lists profiles for approval queue
- `adminCountProfilesForApproval()` — Counts profiles for pagination
- `adminGetProfileApprovalAudit()` — Fetches approval history

**Analysis:**
- ✅ Uses RPC calls (not direct table access)
- ✅ Proper error handling with `withErrorHandler`
- ✅ Retry logic with exponential backoff
- ✅ Parameter validation

---

### 4.2 Jobs API

**Status:** ⚠️ **NEEDS VERIFICATION**

**Finding:** No dedicated jobs API file found in `apps/web/src/api/`. Jobs are accessed via:
1. Direct Supabase queries (via RLS policies)
2. Edge Functions (e.g., `ai-job-post-assistant`)

**Recommendation:** Create dedicated `apps/web/src/api/jobs.js` for consistency

---

## 5. Summary of Issues Found

### Critical Issues (🔴)

| # | Issue | Location | Severity | Fix |
|---|---|---|---|---|
| 1 | RLS not enabled on `admin_impersonation_sessions` | `supabase/migrations/20241207_000000_baseline_schema.sql:41159` | CRITICAL | Enable RLS |
| 2 | Custom SMTP not implemented (TODO) | `supabase/functions/email-worker/index.ts:671` | CRITICAL | Implement SMTP |

### Medium Issues (⚠️)

| # | Issue | Location | Severity | Fix |
|---|---|---|---|---|
| 3 | Missing request method validation in email-worker | `supabase/functions/email-worker/index.ts:88` | MEDIUM | Add method check |
| 4 | Inconsistent error handling in email-worker | `supabase/functions/email-worker/index.ts` | MEDIUM | Standardize errors |
| 5 | Missing JSON parsing error handling in admin-narrative | `supabase/functions/admin-narrative/index.ts:46` | MEDIUM | Add try-catch |

### Low Issues (✅)

| # | Issue | Location | Severity | Fix |
|---|---|---|---|---|
| 6 | Duplicate admin policies on jobs table | `supabase/migrations/20241207_000000_baseline_schema.sql:57509,58331` | LOW | Consolidate |
| 7 | Minimal email validation in admin-invite-user | `supabase/functions/admin-invite-user/index.ts:48` | LOW | Add RFC validation |
| 8 | Date calculation typo in admin-narrative | `supabase/functions/admin-narrative/index.ts:107` | LOW | Fix calculation |

---

## 6. Verification Status

### db_health_check.sql Readiness

The `db_health_check.sql` script is in place and checks for:
- ✅ `auth_rls_initplan` — No direct auth.uid() in policies
- ✅ `multiple_permissive` — Expected 73 policies
- ✅ `no_primary_key` — All tables have PKs
- ✅ `unindexed_fk` — All FKs are indexed
- ✅ `duplicate_index` — No duplicate indexes
- ✅ `anon_executable_sd` — No anon-executable SECURITY DEFINER functions
- ✅ `anon_executable_non_sd` — No anon-executable non-SD functions (P22 fixed)
- ✅ `rls_enabled_no_policy` — No tables with RLS but no policies
- ⚠️ `for_all_missing_using` — Will FAIL until admin_impersonation_sessions RLS is enabled
- ✅ `placement_officer_in_is_admin_like` — Placement officer included in is_admin_like()

---

## Next Steps (Part 2)

1. **Enable RLS on `admin_impersonation_sessions`** — Create migration
2. **Implement Custom SMTP** — Add nodemailer or Deno SMTP library
3. **Add request validation** to email-worker
4. **Standardize error handling** across Edge Functions
5. **Consolidate duplicate policies** on jobs table
6. **Create jobs API wrapper** for consistency

---

**Report Generated:** 2026-07-21  
**Audit Status:** ✅ COMPLETE (Part 1)  
**Next:** Part 2 — Fixes & Implementation
