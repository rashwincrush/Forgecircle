# P3 Session 02 — Performance Snapshot

**Date:** 2026-06-07
**Phase:** C — Current Performance Snapshot
**Status:** COMPLETE

---

## Performance Advisor Run

Supabase Performance Advisor (`type=performance`) was executed via MCP.

**Primary warning type:** `auth_rls_initplan`

**Expected behavior:** These warnings were documented in the P2 certified baseline as deferred to P3.

---

## SQL Verification

To quantify the scope independently of the advisor parser, the following query was run:

```sql
with all_policies as (
  select schemaname, tablename, policyname,
         coalesce(qual,'') || coalesce(with_check,'') as expr
  from pg_policies
  where schemaname = 'public'
)
select
  count(*) as total_policies,
  count(*) filter (
    where expr ~ 'auth\.uid\(\)'
       or expr ~ 'auth\.role\(\)'
       or expr ~ 'current_setting\('
  ) as policies_using_auth_functions,
  count(*) filter (
    where (expr ~ 'auth\.uid\(\)'
        or expr ~ 'auth\.role\(\)'
        or expr ~ 'current_setting\(')
      and not (expr ~ 'SELECT auth\.uid\(\)'
            or expr ~ 'SELECT auth\.role\(\)')
  ) as unwrapped_auth_policies
from all_policies;
```

**Result:**

| Metric | Count |
|--------|-------|
| Total policies in `public` schema | **468** |
| Policies using `auth.uid()`, `auth.role()`, or `current_setting()` | **337** |
| Policies with **unwrapped** auth function calls (potential `auth_rls_initplan`) | **84** |

---

## Analysis

- **253 policies** already use the optimized `(SELECT auth.uid())` / `(SELECT auth.role())` pattern.
- **84 policies** still use unwrapped `auth.uid()`, `auth.role()`, or `current_setting()` calls.
- These 84 policies span **multiple tables** (exact table count to be catalogued in P3.1).
- The `auth_rls_initplan` warning is a **performance concern at scale**, not a security vulnerability.
- No other performance advisor warnings were detected (no `unindexed_foreign_keys`, etc.).

---

## Scope for P3.1

| # | Table | Policy (sample) | Issue |
|---|-------|-----------------|-------|
| 1 | `admin_impersonation_sessions` | `admin_impersonation_sessions_update_own` | `auth.uid()` unwrapped |
| 2 | `admin_narratives` | `Admins see college narratives` | `auth.uid()` unwrapped |
| 3 | `ai_usage_logs` | `ai_usage_logs_own_select` | `auth.uid()` unwrapped |
| 4 | `companies` | `companies_update_own` | `auth.uid()` unwrapped |
| 5 | `company_team_members` | `team_admins_can_add_members` | `auth.uid()` unwrapped |
| 6 | `conversations` | `conversations_participants_insert` | `auth.uid()` unwrapped |
| 7 | `dm_messages` | `dm_messages_insert` | `auth.uid()` unwrapped |
| 8 | `email_rate_limits` | `service_role_can_manage_rate_limits` | `auth.role()` unwrapped |
| 9 | `job_offer_responses` | `Users can view own offer responses` | `auth.uid()` unwrapped |
| 10 | `mentorship_plans` | *(various)* | `auth.uid()` unwrapped |
| 11 | `profiles` | `profiles_select_connected_users` | `auth.uid()` unwrapped |
| 12 | `smtp_settings` | `Admins can view SMTP settings` | `auth.uid()` unwrapped |
| *(and more)* | | | |

**Full list:** See `REMEDIATION_P2_04_RLS_INITPLAN_OPTIMIZATION.md` for the P2 baseline list. The current count (84 policies) is consistent with the P2 "20+ tables" estimate.

---

## Other Performance Checks

| Check | Count | Status | Notes |
|-------|-------|--------|-------|
| `unindexed_foreign_keys` | 0 | **PASS** | Fixed in P1 |
| `auth_rls_initplan` | 84 policies | **DEFERRED** | P3 work item |
| Missing sequential scans / table bloat | Not checked | — | No advisor warnings |

---

## Risk Assessment

| Risk | Level | Notes |
|------|-------|-------|
| Performance regression at scale | **LOW** | Only manifests under high concurrent load |
| Security impact | **NONE** | `auth_rls_initplan` is a planner optimization, not access control |
| New performance issues vs P2 | **NONE** | Count consistent with certified baseline |

---

## Conclusion

**Phase C is COMPLETE.**

- `auth_rls_initplan` scope: **84 policies** across the `public` schema require optimization.
- No new performance issues detected.
- This work is deferred to **P3.1 — RLS InitPlan Optimization**.
- **Safe to proceed to Phase D.**
