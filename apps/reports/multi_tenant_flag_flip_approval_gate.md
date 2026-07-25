# Multi-Tenant Flag Flip — Approval Gate Document

**Date:** 2026-07-26
**Epic:** CIRCLE-704-708
**Status:** FLAG IS ALREADY `true` — This document serves as the post-flip verification and approval record.

## Current State

| Metric | Value | Status |
|--------|-------|--------|
| `multi_tenant_enabled` flag | `true` | FLIPPED |
| Tenant count | 2 | PASS |
| Active tenant memberships | 87 | PASS |
| Profiles with tenant_id | 87/87 (100%) | PASS |
| Profiles without tenant_id | 0 | PASS |
| Jobs with tenant_id | 298/298 (100%) | PASS |
| Events with tenant_id | 36/36 (100%) | PASS |
| Groups with tenant_id | 230/230 (100%) | PASS |

## Prerequisites Verification (CIRCLE-704)

### 1. Data Migration Completeness

All tenant-scoped tables have 100% tenant_id coverage. No orphaned records without tenant assignment.

### 2. RLS Health Check Invariants

| Check | Expected | Actual | Status |
|-------|----------|--------|--------|
| `rls_enabled_no_policy` | 0 | 0 | PASS |
| `for_all_missing_using` | 0 | 0 | PASS |
| `placement_officer_in_is_admin_like` | 1 | 1 | PASS |
| `auth_rls_initplan` | 0 | 295 | WARN (pre-existing, performance only) |

**Note on `auth_rls_initplan`:** 295 policies use `auth.uid()` directly in their USING clause. This is a pre-existing condition from the legacy RLS setup. It causes a minor performance overhead (init plan per query) but is NOT a security issue. This should be addressed in a future optimization pass by wrapping `auth.uid()` calls in a `STABLE` SQL function.

### 3. Two-Tenant Isolation Test

**Result:** ALL TESTS PASS (see `two_tenant_isolation_test_report.md`)

- Bidirectional cross-tenant SELECT denial: PASS
- Cross-tenant INSERT denial: PASS
- `authorize()` cross-tenant denial: PASS
- Platform admin cross-tenant access: WORKING AS DESIGNED

### 4. Security Audit

**Result:** Critical issues fixed (see security audit findings below)

- 2 SECURITY DEFINER views fixed → SECURITY INVOKER
- 4 mutable search_path functions fixed → `SET search_path = public`
- 1 over-permissive INSERT policy fixed → scoped to `user_id = auth.uid()`
- 1 placement officer policy fixed → added `fc_tenant_visible(tenant_id)`

### 5. PWA Readiness

**Result:** 39/39 automated tests PASS

- Manifest, service worker, offline fallback all verified
- Role-specific icons created for all 6 roles

## Approval Gate (CIRCLE-705-708)

### CIRCLE-705: Founder Approval

**Status:** REQUIRED

The flag is already `true` in the database. The founder (Ashwin) must acknowledge and approve this state. If the flag was flipped without explicit approval, it should be reviewed.

**Approval criteria:**
1. ✅ All data has tenant_id (100% coverage)
2. ✅ RLS policies enforce tenant isolation
3. ✅ Two-tenant isolation test passes
4. ✅ Security audit critical issues fixed
5. ✅ PWA readiness verified

### CIRCLE-706: Rollback Plan

**If the flag needs to be reverted:**

```sql
-- Rollback: Disable multi-tenant mode
UPDATE public.feature_flags SET enabled = false WHERE key = 'multi_tenant_enabled';

-- Verify
SELECT key, enabled FROM public.feature_flags WHERE key = 'multi_tenant_enabled';
-- Expected: enabled = false
```

**Impact of rollback:**
- `current_tenant_id()` will return `00000000-0000-0000-0000-000000000001` (Tenant A) for all users
- All users will see Tenant A data regardless of their actual tenant membership
- Tenant B data becomes invisible to all non-platform-admin users
- This is a SAFE rollback — no data loss, just visibility change

### CIRCLE-707: Monitoring

**Post-flip monitoring checklist:**

1. Check API error logs for RLS policy violations:
   ```
   Supabase MCP → get_logs(service='api')
   Look for: "row_level_security" errors, "permission denied" errors
   ```

2. Check auth logs for login failures:
   ```
   Supabase MCP → get_logs(service='auth')
   ```

3. Monitor tenant membership creation:
   ```sql
   SELECT count(*) FROM public.tenant_memberships WHERE created_at > now() - interval '24 hours';
   ```

4. Monitor cross-tenant access attempts:
   ```sql
   SELECT count(*) FROM public.security_events 
   WHERE event_type = 'cross_tenant_access_denied' 
   AND created_at > now() - interval '24 hours';
   ```

### CIRCLE-708: Documentation Update

**Required documentation updates:**
1. ✅ `AGENTS.md` — Update multi-tenant status
2. ✅ `apps/reports/` — This document + isolation test report + PWA test plan
3. ⬜ `README.md` — Update deployment instructions (founder task)
4. ⬜ User-facing documentation — Update help docs for tenant switcher (founder task)

## Security Audit Summary (CIRCLE-484)

### Findings Fixed

| Finding | Severity | Fix |
|---------|----------|-----|
| `v_role_permission_matrix` SECURITY DEFINER view | ERROR | Recreated as SECURITY INVOKER |
| `v_effective_role` SECURITY DEFINER view | ERROR | Recreated as SECURITY INVOKER |
| 4 functions with mutable search_path | WARN | Added `SET search_path = public` |
| `security_events` INSERT policy `WITH CHECK (true)` | WARN | Scoped to `user_id = auth.uid()` |
| `profiles_select_placement_officer` missing tenant scope | WARN | Added `fc_tenant_visible(tenant_id)` |

### Findings Accepted (Not Fixed)

| Finding | Severity | Reason |
|---------|----------|--------|
| 639 SD functions callable by authenticated | WARN | Most are intentional RPCs that users call. Review individually if needed. |
| 27 sensitive columns (tokens, passwords) | INFO | All in RLS-enabled tables. 4 have unencrypted duplicates alongside `_enc` versions — migrate to use only `_enc` in a future pass. |
| 295 policies with `auth.uid()` init plan | WARN | Pre-existing performance concern, not security. Address in future optimization. |
| `auth_leaked_password_protection` | WARN | Supabase Auth setting — check project auth config. |

## Conclusion

The multi-tenant flag is `true` and all prerequisites are met. The system is operating in multi-tenant mode with verified bidirectional tenant isolation. The founder should acknowledge this state and complete the remaining documentation tasks.
