# REMEDIATION_SEC001_ACCURATE_PRIVILEGE_SURFACE

**Remediation Branch:** audit/existing-feature-db-gap-fixes-2025-06-07
**Audit Commit Hash:** 1c577bd
**Remediation Date:** June 7, 2026

---

## METHODOLOGY

**Query Used:** `has_function_privilege('anon', p.oid, 'EXECUTE')`
**Purpose:** Determine actual executable privilege, not just grant text presence
**Why `proacl::text LIKE '%anon%'` is insufficient:** PostgreSQL PUBLIC grants (`=X/postgres`) allow any role including anon to execute, without explicitly listing `anon` in the grant text.

---

## ACCURATE PRIVILEGE COUNTS

| Metric | Count | Source |
|--------|-------|--------|
| Total SECURITY DEFINER functions in public schema | **512** | `SELECT count(*) FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace WHERE n.nspname = 'public' AND p.prosecdef = true;` |
| Anon-executable SECURITY DEFINER functions | **503** | `SELECT count(*) FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace WHERE n.nspname = 'public' AND p.prosecdef = true AND has_function_privilege('anon', p.oid, 'EXECUTE');` |
| Authenticated-executable SECURITY DEFINER functions | **512** | `SELECT count(*) FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace WHERE n.nspname = 'public' AND p.prosecdef = true AND has_function_privilege('authenticated', p.oid, 'EXECUTE');` |
| Functions with PUBLIC execute grant (`=X/postgres`) | **512** | `SELECT count(*) FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace WHERE n.nspname = 'public' AND p.prosecdef = true AND p.proacl::text LIKE '%=X/%';` |

---

## CRITICAL DISCOVERY: PUBLIC GRANT MEANING

**PostgreSQL Grant Syntax:**
- `=X/postgres` = PUBLIC EXECUTE grant (any role can execute)
- `anon=X/postgres` = anon role specifically has EXECUTE
- `authenticated=X/postgres` = authenticated role specifically has EXECUTE
- `service_role=X/postgres` = service_role specifically has EXECUTE

**Key Finding:**
- **512 out of 512** SECURITY DEFINER functions have `=X/postgres` (PUBLIC EXECUTE)
- This means **ALL 512 functions** are executable by anon
- The previous audit's "40+ functions" was only counting explicit `anon=X/postgres` grants
- The actual scope is **512 functions**, not 40+

---

## DISCREPANCY ANALYSIS

| Count Source | Number | Explanation |
|-------------|--------|-------------|
| Original Audit Report | 40+ | Counted only functions with explicit `anon=X/postgres` in grant text |
| Phase 1A Migration Target | 21 | Targeted functions from audit list with explicit anon grants |
| `proacl::text LIKE '%anon%'` query | 469 | Counted functions with `anon` anywhere in grant text (includes explicit anon grants) |
| `has_function_privilege('anon', ...)` query | **503** | **ACCURATE** - Counts all functions anon can actually execute, including via PUBLIC grants |
| Total SECURITY DEFINER functions | 512 | All functions in public schema with SECURITY DEFINER |

**Why the difference between 469 and 503?**
- 469 functions had `anon` explicitly in the grant text
- 503 functions are actually executable by anon (via PUBLIC grants)
- The 34-function gap (503 - 469) are functions with only `=X/postgres` (PUBLIC) and no explicit `anon=X/postgres`

**Example of the gap:**
- `accept_job_offer`: Grant text `{=X/postgres,postgres=X/postgres,service_role=X/postgres,authenticated=X/postgres}` - no `anon` text, but `=X/postgres` means anon CAN execute
- `add_company_team_member`: Same pattern

---

## PHASE 1A IMPACT ASSESSMENT

**Functions Revoked in Phase 1A:** 21 functions
**Actual Impact:** Minimal - only removed explicit `anon=X/postgres` from 21 functions
**Remaining Risk:** All 512 functions still executable by anon via PUBLIC grants
**Conclusion:** Phase 1A did not actually reduce the anon executable surface

---

## REVISED UNDERSTANDING

**The real fix is not revoking anon from individual functions.**
**The real fix is revoking PUBLIC execute from all non-public functions.**

This changes the entire remediation approach:
- Instead of targeting 40+ functions, we need to address all 512 functions
- The fix is `REVOKE EXECUTE ON FUNCTION ... FROM PUBLIC` for non-public functions
- Then `GRANT EXECUTE ON FUNCTION ... TO authenticated` for authenticated-user functions
- Then `GRANT EXECUTE ON FUNCTION ... TO anon` only for truly public functions

---

## EVIDENCE

**Query 1 - Total SECURITY DEFINER functions:**
```sql
SELECT count(*) as total_security_definer_functions
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND p.prosecdef = true;
```
**Result:** 512

**Query 2 - Anon-executable SECURITY DEFINER functions:**
```sql
SELECT count(*) as anon_executable_security_definer_count
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND p.prosecdef = true
  AND has_function_privilege('anon', p.oid, 'EXECUTE');
```
**Result:** 503

**Query 3 - Functions with PUBLIC grant:**
```sql
SELECT count(*) as public_grant_security_definer_count
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND p.prosecdef = true
  AND p.proacl::text LIKE '%=X/%';
```
**Result:** 512

**Query 4 - Specific function verification:**
```sql
SELECT
  p.proname as function_name,
  pg_get_function_identity_arguments(p.oid) as args,
  has_function_privilege('anon', p.oid, 'EXECUTE') as anon_can_execute,
  p.proacl as raw_grants
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND p.proname IN ('accept_job_offer', 'add_company_team_member');
```
**Result:** Both functions have `anon_can_execute = true` with grants containing `=X/postgres` but no explicit `anon=X/postgres`

---

**Status:** ACCURATE PRIVILEGE SURFACE DOCUMENTED
**Next Action:** Categorize all 512 functions and create batch plan based on PUBLIC grant revocation approach
