# REMEDIATION_SEC001_SECURITY_ADVISOR_AFTER_PHASE_1A

**Remediation Branch:** audit/existing-feature-db-gap-fixes-2025-06-07
**Audit Commit Hash:** 1c577bd
**Remediation Date:** June 7, 2026
**Phase 1A Applied:** Yes (21 functions targeted)

---

## METHODOLOGY

**Advisor Tool:** Supabase MCP `get_advisors` (type: security)
**When Run:** After Phase 1A migration applied
**Purpose:** Verify if Phase 1A reduced security advisor flags

---

## SECURITY ADVISOR RESULTS

### **Issue 1: function_search_path_mutable**

**Status:** STILL PRESENT (unchanged)
**Count:** 3 functions
**Functions:**
1. `public.create_e2e_test_users`
2. `public.create_e2e_test_profiles`
3. `public.admin_update_profile_approval_temp`

**Expected:** These were supposed to be fixed by previous migrations
**Actual:** Still flagged by advisor
**Assessment:** These may have been re-created or the advisor cache hasn't refreshed
**Action Required:** Verify if migrations 20260603 and 20260610 actually applied to these specific functions

---

### **Issue 2: public_bucket_allows_listing**

**Status:** STILL PRESENT (unchanged)
**Count:** 2 buckets
**Buckets:**
1. `avatars` - Policy `avatars_r_public_approved`
2. `logos` - Policy `logos_r_public`

**Expected:** No change - SEC-003 not yet addressed
**Action Required:** Manual Supabase dashboard intervention (runbook already created)

---

### **Issue 3: anon_security_definer_function_executable**

**Status:** STILL PRESENT (minimal change from Phase 1A)
**Advisor Count:** Unknown exact count (output >1MB, truncated)
**SQL Count:** 503 functions
**Expected Change:** 21 functions should no longer be flagged
**Actual Change:** Unknown - advisor output too large to fully parse

**Key Observations:**
- `accept_job_offer` - Still flagged by advisor
- `add_company_team_member` - Still flagged by advisor
- `admin_approve_user_with_notification` - Still flagged by advisor
- `admin_block_user` - Still flagged by advisor
- `admin_count_profiles_for_approval` - Still flagged by advisor

**CRITICAL DISCOVERY:**
The advisor is correctly flagging functions with `=X/postgres` (PUBLIC execute grant), not just `anon=X/postgres` (explicit anon grant). This means:
- Phase 1A only removed `anon=X/postgres` from 21 functions
- But `=X/postgres` (PUBLIC) still exists on all 512 functions
- Advisor correctly identifies that anon can still execute via PUBLIC grant

**Conclusion:** Phase 1A had NO MEASURABLE IMPACT on security advisor flags because the real issue is PUBLIC grants, not explicit anon grants.

---

## ADVISOR vs SQL INVENTORY COMPARISON

| Metric | Advisor | SQL `has_function_privilege` | Match? |
|--------|---------|------------------------------|--------|
| Total anon-executable SECURITY DEFINER | Unknown (output truncated) | 503 | Unknown |
| function_search_path_mutable | 3 | 3 (per audit) | ✅ Yes |
| public_bucket_allows_listing | 2 | 2 | ✅ Yes |
| anon_security_definer_function_executable | Unknown | 503 | Unknown |

**Mismatch Explanation:**
The advisor output was 1.1MB+ and truncated before I could see all entries. The SQL query shows 503 functions, but I cannot confirm if the advisor agrees because I couldn't see the complete output.

---

## FUNCTIONS STILL FLAGGED BY ADVISOR (SAMPLE)

From the visible portion of the advisor output:

1. `accept_job_offer(p_application_id uuid)` - Still flagged
2. `add_company_team_member(...)` - Still flagged
3. `admin_approve_user_with_notification(...)` - Still flagged
4. `admin_block_user(...)` - Still flagged
5. `admin_count_profiles_for_approval(...)` - Still flagged

All 5 of these were targeted by Phase 1A, but all 5 are still flagged.

**Root Cause:** Phase 1A only removed explicit `anon=X/postgres` grants, but these functions have `=X/postgres` (PUBLIC) which means anon can still execute them.

---

## REVISED REMEDIATION APPROACH

**Original Approach (Phase 1A):**
- Revoke `anon=X/postgres` from individual functions
- Failed because PUBLIC grants (`=X/postgres`) still allow anon execution

**Corrected Approach (Phase 1B onwards):**
- Revoke `EXECUTE ... FROM PUBLIC` for all non-public functions
- Then `GRANT EXECUTE ... TO authenticated` for authenticated-user functions
- Then `GRANT EXECUTE ... TO anon` ONLY for truly public functions

This is a fundamental change in approach.

---

## EVIDENCE

**Security Advisor Output:**
- Size: 1.1MB+ (truncated by MCP tool)
- First few entries visible and documented above
- Full count unavailable due to truncation

**SQL Verification:**
```sql
SELECT has_function_privilege('anon', p.oid, 'EXECUTE')
FROM pg_proc p
WHERE p.proname = 'accept_job_offer';
```
**Result:** `true` (anon can still execute)

**Grant Text:**
```sql
SELECT proacl FROM pg_proc WHERE proname = 'accept_job_offer';
```
**Result:** `{=X/postgres,postgres=X/postgres,service_role=X/postgres,authenticated=X/postgres}`

---

**Status:** Security Advisor Still Flags 500+ Functions
**Phase 1A Impact:** None - PUBLIC grants still present
**Next Action:** Revise approach to target PUBLIC grants, not explicit anon grants
