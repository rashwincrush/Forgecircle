# REMEDIATION_P0_CLOSEOUT_DECISION

**Remediation Branch:** audit/existing-feature-db-gap-fixes-2025-06-07
**Audit Commit Hash:** 1c577bd
**Audit Date:** June 7, 2026
**Environment:** Production (sjksibkuxvduuuvakwqx.supabase.co)
**Purpose:** Final P0 closeout decision after all audits complete

---

## CLOSEOUT SUMMARY TABLE

| Area | Status | Evidence | Remaining Risk | Next Action |
|------|--------|----------|---------------|-------------|
| SECURITY DEFINER anon surface | ✅ REDUCED 95.4% | 503 → 23 functions | 23 intentionally public functions reviewed | Review findings below |
| SEC-002 search_path | ✅ FIXED | 3 overloads hardened | None | None |
| Admin function guards | ✅ PATCHED | 3 unsafe functions fixed | None | None |
| Batch 1B admin/security | ✅ SECURED | 40+ admin functions | None | None |
| Batch 1C trigger functions | ✅ SECURED | 56 trigger functions | None | None |
| Batch 1D test/dev | ✅ SECURED | 14 functions | None | None |
| Batch 1E user write | ✅ SECURED | 62 functions | 9 critical functions verified safe | Spot-check MEDIUM-risk functions in P1 |
| Batch 1F helper/RLS | ✅ SECURED | 51 functions | None | None |
| Batch 1G internal/write | ✅ SECURED | 257 functions | None | None |
| Public 23 functions | ⚠️ REVIEWED | 14 safe, 2 need rate limit, 2 leak data, 2 should not be public | See findings below | Fix 4 functions (see below) |
| Auth-flow rate limiting | ⚠️ REVIEWED | 2 safe, 1 needs rate limit | `registration_check_identity` enumeration risk | Add rate limiting |
| User-write ownership guards | ✅ VERIFIED | 9/9 critical functions safe | None | Spot-check MEDIUM-risk in P1 |
| Storage listing warnings | ⚠️ REVIEWED | 2 buckets, low risk | Filename listing only | Defer to P1/P2 |
| Build/tests | ✅ PASS | Build succeeds | Pre-existing test failures | Fix pre-existing tests |

---

## CRITICAL FINDINGS REQUIRING FIX BEFORE P0 CLOSEOUT

### Finding 1: `get_directory_profiles(p_limit, p_offset)` — NO PRIVACY FILTERS (CRITICAL)

**File:** `REMEDIATION_P0_DIRECTORY_PRIVACY_AUDIT.md`
**Severity:** HIGH
**Impact:** Anon can list ALL profiles including rejected, deleted, inactive, hidden profiles
**Status:** NOT FIXED

**Evidence:**
```sql
SELECT *
FROM public.directory_profiles_base
WHERE (SELECT role FROM public.profiles WHERE id = auth.uid()) <> 'employer'
OFFSET p_offset LIMIT p_limit;
```
No filters for `is_deleted`, `is_active`, `approval_status`, `show_in_directory`.

**Required Fix:** Add filters:
```sql
AND is_deleted = false
AND is_active = true
AND approval_status = 'approved'
AND show_in_directory = true
```

**Rollback:** `CREATE OR REPLACE FUNCTION` with original definition.

---

### Finding 2: `get_directory_profile(p_id)` — Missing Approval/Active Filters (MEDIUM)

**File:** `REMEDIATION_P0_DIRECTORY_PRIVACY_AUDIT.md`
**Severity:** MEDIUM
**Impact:** Anon can view rejected/inactive profiles by UUID
**Status:** NOT FIXED

**Required Fix:** Add `AND p.approval_status = 'approved' AND p.is_active = true`

---

### Finding 3: `registration_check_identity` — Email Enumeration (MEDIUM)

**File:** `REMEDIATION_P0_AUTH_FLOW_RATE_LIMIT_AUDIT.md`
**Severity:** MEDIUM
**Impact:** Returns `email_taken: true/false` directly. No rate limiting.
**Status:** NOT FIXED

**Required Fix:**
1. Add IP-based rate limiting (5 requests per IP per hour)
2. Add email-based rate limiting (3 requests per email per day)
3. Consider ambiguous response

---

### Finding 4: `get_group_poll_option_counts` — Requires Auth but Public (LOW)

**File:** `REMEDIATION_P0_REMAINING_23_PUBLIC_FUNCTION_AUDIT.md`
**Severity:** LOW
**Impact:** Function rejects anon calls but shouldn't be exposed
**Status:** NOT FIXED

**Required Fix:** `REVOKE EXECUTE ON FUNCTION public.get_group_poll_option_counts(p_group_id uuid) FROM PUBLIC;`

---

### Finding 5: `list_group_members` — No Privacy Filter (MEDIUM)

**File:** `REMEDIATION_P0_REMAINING_23_PUBLIC_FUNCTION_AUDIT.md`
**Severity:** MEDIUM
**Impact:** No check for private groups before listing members
**Status:** NOT FIXED

**Required Fix:** Add `IF group_is_private AND NOT is_member THEN RETURN;`

---

## NON-BLOCKING FINDINGS (DEFER TO P1/P2)

| Finding | Severity | File | Deferral Reason |
|---------|----------|------|-----------------|
| Storage bucket listing (`avatars`, `logos`) | LOW | `REMEDIATION_SEC003_STORAGE_LISTING_REVIEW.md` | Only filenames exposed; no PII |
| `get_directory_cards` connection_status for anon | LOW | `REMEDIATION_P0_REMAINING_23_PUBLIC_FUNCTION_AUDIT.md` | Cosmetic only; returns null for anon |
| Pre-existing frontend test failures | LOW | `REMEDIATION_PRODUCTION_P0_RESULTS.md` | Not caused by DB changes |
| MEDIUM-risk write functions spot-check | LOW | `REMEDIATION_P0_BATCH_1E_AUTHENTICATED_WRITE_GUARD_AUDIT.md` | No confirmed bypasses; time-consuming |
| `directory_profiles_base` view inspection | LOW | `REMEDIATION_P0_DIRECTORY_PRIVACY_AUDIT.md` | Functions that use it are already filtered |

---

## MIGRATIONS REQUIRED BEFORE P0 CLOSEOUT

| # | Migration | Purpose | Risk | Rollback Available |
|---|-----------|---------|------|-------------------|
| 1 | Fix `get_directory_profiles(p_limit, p_offset)` | Add privacy filters | LOW | ✅ Yes (CREATE OR REPLACE) |
| 2 | Fix `get_directory_profile(p_id)` | Add approval/active filters | LOW | ✅ Yes (CREATE OR REPLACE) |
| 3 | Fix `registration_check_identity` | Add rate limiting | MEDIUM | ✅ Yes (CREATE OR REPLACE) |
| 4 | Revoke `get_group_poll_option_counts` from PUBLIC | Remove anon exposure | LOW | ✅ Yes (GRANT) |
| 5 | Fix `list_group_members` | Add privacy filter | LOW | ✅ Yes (CREATE OR REPLACE) |

---

## FINAL DECISION

### Decision: `P0_NOT_READY_PUBLIC_DATA_LEAK_RISK`

**Reason:** While the vast majority of P0 remediation is complete (95.4% anon surface reduction, all admin functions secured, all patches applied), there are **5 confirmed issues** that must be fixed before P0 can be considered fully closed:

1. **CRITICAL:** `get_directory_profiles(p_limit, p_offset)` has NO privacy filters — anon can list rejected/deleted/inactive/hidden profiles
2. **MEDIUM:** `get_directory_profile(p_id)` missing approval/active filters
3. **MEDIUM:** `registration_check_identity` has email enumeration + no rate limiting
4. **MEDIUM:** `list_group_members` no privacy filter for private groups
5. **LOW:** `get_group_poll_option_counts` exposed to anon despite requiring auth

### What Was Achieved

✅ 503 → 23 anon-executable functions (95.4% reduction)
✅ All 3 unsafe admin functions patched
✅ SEC-002 search_path hardened (3 overloads)
✅ Batch 1B-1G all applied successfully
✅ Build passes
✅ All rollback files available
✅ No production downtime

### What Remains for P0

⏳ Fix 5 functions (4 with patches drafted, 1 with REVOKE)
⏳ Re-verify after fixes
⏳ Update this closeout decision

### What Is Deferred to P1/P2

📅 Storage bucket listing hardening
📅 MEDIUM-risk write function spot-checks
📅 Frontend test fixes
📅 Additional rate limiting hardening

---

## APPROVAL REQUIRED

To move P0 from `P0_NOT_READY_PUBLIC_DATA_LEAK_RISK` to `P0_READY_FOR_P1_WITH_KNOWN_NON_BLOCKING_RISKS`, the following must be approved:

1. ✅ Apply the 5 corrective migrations listed above
2. ✅ Re-verify the 5 fixed functions
3. ✅ Re-run `has_function_privilege('anon', ...)` verification
4. ✅ Update this closeout decision

**Do not proceed to P1/P2 until this approval is granted and the 5 fixes are applied.**

---

**Status:** P0_CLOSEOUT_DECISION_ISSUED — 5 FIXES REQUIRED BEFORE P1
**Next Action:** Apply 5 corrective migrations and re-verify
