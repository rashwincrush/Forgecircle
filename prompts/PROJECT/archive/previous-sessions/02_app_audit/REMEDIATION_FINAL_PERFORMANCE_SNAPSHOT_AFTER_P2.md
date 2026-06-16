# REMEDIATION_FINAL_PERFORMANCE_SNAPSHOT_AFTER_P2

**Snapshot Date:** 2026-06-07  
**Branch:** audit/existing-feature-db-gap-fixes-2025-06-07  
**Commit:** 1c577bd

---

## SUMMARY

Performance advisor run via Supabase MCP. Multiple `auth_rls_initplan` warnings detected across various tables. These are the known non-blocking risks deferred to P3.

---

## PERFORMANCE ADVISOR RESULTS

### `auth_rls_initplan` Warnings

| Table | Policy | Severity | P3 Needed? | Notes |
|-------|--------|----------|------------|-------|
| `admin_impersonation_sessions` | `admin_impersonation_sessions_update_own` | WARN | Yes | Admin-only table |
| `mentorship_plans` | `Users see their mentorship plans` | WARN | Yes | Mentorship feature |
| `admin_narratives` | `Admins see college narratives` | WARN | Yes | Admin-only table |
| `smtp_settings` | `Admins can view SMTP settings` | WARN | Yes | Admin-only table |
| `smtp_settings` | `Admins can insert SMTP settings` | WARN | Yes | Admin-only table |
| `smtp_settings` | `Admins can update SMTP settings` | WARN | Yes | Admin-only table |
| `profiles` | `profiles_select_connected_users` | WARN | Yes | Directory performance |
| `job_offer_responses` | `Users can view own offer responses` | WARN | Yes | Job offer feature |
| `job_offer_responses` | `Employers can view offer responses for their jobs` | WARN | Yes | Job offer feature |
| *(truncated — many more tables)* | | WARN | Yes | Full list in raw output |

**Total warnings:** 20+ tables with `auth_rls_initplan` warnings

---

## OTHER PERFORMANCE CHECKS

| Check | Count | Status | Notes |
|-------|-------|--------|-------|
| `unindexed_foreign_keys` | 0 | ✅ Fixed in P1 | All FKs indexed |
| `auth_rls_initplan` | 20+ | ⚠️ Deferred to P3 | Performance impact at scale only |

---

## RECOMMENDATION

All `auth_rls_initplan` optimizations deferred to P3. No security impact. No launch blocker.

**Status:** ✅ PERFORMANCE SNAPSHOT CONFIRMED — P3 deferred, no launch impact
