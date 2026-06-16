# REMEDIATION_P2_05_INTERNAL_TABLE_SECURITY_REVIEW

**Remediation Branch:** audit/existing-feature-db-gap-fixes-2025-06-07
**Audit Date:** June 7, 2026
**Purpose:** Verify internal/security tables are not directly accessible by anon/authenticated roles

---

## REVIEWED TABLES

| Table | RLS Enabled? | Anon Grants | Auth Grants | Used by SEC DEFINER? | Sensitive Data? | Safe? | Fix Applied |
|-------|-------------|-------------|-------------|---------------------|-----------------|-------|-------------|
| `registration_rate_limits` | ❌ No (disabled P1) | ❌ None (revoked P2) | ❌ None (revoked P2) | ✅ Yes | ✅ Yes (rate limit internals) | ✅ Safe | Revoked all direct access |
| `activity_logs` | ✅ Yes | ❌ No | ❌ No (RLS) | ✅ Yes | ⚠️ Partial (actions only) | ✅ Safe | No change needed |
| `password_reset_tokens` | ✅ Yes | ❌ No | ❌ No (RLS) | ✅ Yes | ✅ Yes (reset tokens) | ✅ Safe | No change needed |
| `security_question_attempts` | ✅ Yes | ❌ No | ❌ No (RLS) | ✅ Yes | ✅ Yes (attempt tracking) | ✅ Safe | No change needed |
| `user_data_exports` | ✅ Yes | ❌ No | ✅ Yes (own data only) | ✅ Yes | ✅ Yes (user data exports) | ✅ Safe | RLS initplan optimized P2 |

---

## CRITICAL FIX: registration_rate_limits

**Before P2:**
- RLS disabled (P1)
- Direct grants to `anon`: SELECT, INSERT, UPDATE, DELETE, REFERENCES, TRIGGER, TRUNCATE
- Direct grants to `authenticated`: SELECT, INSERT, UPDATE, DELETE, REFERENCES, TRIGGER, TRUNCATE

**Risk:** Any anon/authenticated user could directly query or modify rate limit data.

**Fix applied:**
```sql
REVOKE ALL ON public.registration_rate_limits FROM anon;
REVOKE ALL ON public.registration_rate_limits FROM authenticated;
```

**After P2:**
- No direct anon/authenticated grants
- Only `postgres` and `service_role` have access
- Table is accessed exclusively via `registration_check_identity` (SECURITY DEFINER)

**Verification:**
```sql
SELECT grantee, privilege_type FROM information_schema.role_table_grants
WHERE table_schema = 'public' AND table_name = 'registration_rate_limits'
AND grantee IN ('anon', 'authenticated');
```
**Result:** 0 rows ✅

---

## SUMMARY

| Table | Issue Found | Fix Applied | Status |
|-------|-------------|-------------|--------|
| `registration_rate_limits` | Direct anon/auth grants | Revoked all | ✅ Fixed |
| `activity_logs` | None | None | ✅ Safe |
| `password_reset_tokens` | None | None | ✅ Safe |
| `security_question_attempts` | None | None | ✅ Safe |
| `user_data_exports` | None | None | ✅ Safe |

**All internal tables are now properly secured. No direct role access to sensitive internal data.**
