# Phase 2B Payment Security Hardening Report

## Metadata
- **Branch:** `feature/payment-foundation-manual-mock`
- **Migrations Tested:** `20260609_01` through `20260609_07`
- **Migration Under Focus:** `20260609_07_payment_security_hardening_2b.sql`
- **Verification Date:** 2026-06-09
- **Verifier:** Devin (FADOS V4 Discovery + Fix Mode)

---

## 1. Executive Summary

Migration `20260609_07_payment_security_hardening_2b.sql` was found to contain **two real bugs** that were discovered and fixed during functional verification:

1. **Function signature bug**: Privilege hardening used `public.%I()` (zero-arg signature) to revoke/grant on functions that all have parameters. PostgreSQL rejected the migration.
2. **Enum value bug**: `activity_events.category = 'alert'` is not a valid enum value. All four verify/confirm functions and the high-value alert helper crashed when attempting to log security events.

After fixing both bugs, all 12 verification tasks passed. The migration is **approved for the branch** after the documented fixes.

---

## 2. Fixes Applied During Verification

### Fix 1: Function Signature in Privilege Hardening
**File:** `supabase/migrations/20260609_07_payment_security_hardening_2b.sql`

**Problem:** `REVOKE EXECUTE ON FUNCTION public.%I() FROM PUBLIC` fails because `%I()` resolves to a zero-argument signature, but all payment RPCs have parameters.

**Fix:** Changed `%I()` to `%I` in both Section 1 and Section 11, allowing PostgreSQL to resolve functions by unique name.

```sql
-- Before:
EXECUTE format('REVOKE EXECUTE ON FUNCTION public.%I() FROM PUBLIC', v_func);
-- After:
EXECUTE format('REVOKE EXECUTE ON FUNCTION public.%I FROM PUBLIC', v_func);
```

Also expanded the privilege arrays to include the three helper functions created mid-migration (`is_mock_payment_allowed`, `check_payment_rate_limit`, `log_high_value_payment_alert`), which were previously left executable by `PUBLIC`/`anon`.

### Fix 2: Invalid Enum Value `alert`
**File:** `supabase/migrations/20260609_07_payment_security_hardening_2b.sql`

**Problem:** `activity_events.category` is an enum with valid values: `auth`, `browse`, `create`, `delete`, `permission`, `relationship`, `system`, `update`. The migration used `'alert'` in 5 places.

**Fix:** Changed `'alert'` to `'permission'` in all 5 occurrences. This is semantically correct (security boundary violation) and consistent with the regular audit trail already using `category = 'permission'`.

```sql
-- Before: category = 'alert'
-- After:  category = 'permission'
```

### Fix 3: Re-apply Functions in Local DB
After editing the migration file, the already-applied functions in the local database were recreated via direct `CREATE OR REPLACE` calls to ensure the corrected code is active.

---

## 3. Migration Verification

### 3.1 Migration Sequence
```bash
# Migrations applied (01-06 were pre-existing in local DB; 07 was applied during verification)
supabase/migrations/20260609_01_payment_types.sql
supabase/migrations/20260609_02_payment_tables.sql
supabase/migrations/20260609_03_payment_rls.sql
supabase/migrations/20260609_04_payment_rpc.sql
supabase/migrations/20260609_05_payment_defaults.sql
supabase/migrations/20260609_06_payment_feature_flags_rpc.sql
supabase/migrations/20260609_07_payment_security_hardening_2b.sql
```

### 3.2 Application Result
- **Migration 07 first attempt:** FAILED due to Fix 1 (function signature mismatch).
- **Migration 07 after Fix 1:** Partially applied. Helper functions remained executable by PUBLIC/anon.
- **Migration 07 after Fix 1 + Fix 2 + privilege expansion:** Applied cleanly. `BEGIN`/`COMMIT` wrapper intact. No SQL errors.

---

## 4. RPC Privilege Results

**Command:**
```sql
SELECT 
  p.proname,
  has_function_privilege('public', p.oid, 'EXECUTE') AS public_can_execute,
  has_function_privilege('anon', p.oid, 'EXECUTE') AS anon_can_execute,
  has_function_privilege('authenticated', p.oid, 'EXECUTE') AS auth_can_execute
FROM pg_proc p
WHERE p.proname IN (
  'get_event_payment_info','submit_event_payment','verify_event_payment','confirm_event_payment',
  'submit_campaign_contribution','verify_campaign_contribution','confirm_campaign_contribution',
  'get_feature_flags','is_mock_payment_allowed','check_payment_rate_limit','log_high_value_payment_alert'
)
ORDER BY p.proname;
```

**Result:**

| Function | PUBLIC | anon | authenticated |
|----------|--------|------|---------------|
| `check_payment_rate_limit` | ❌ | ❌ | ✅ |
| `confirm_campaign_contribution` | ❌ | ❌ | ✅ |
| `confirm_event_payment` | ❌ | ❌ | ✅ |
| `get_event_payment_info` | ❌ | ❌ | ✅ |
| `get_feature_flags` | ❌ | ❌ | ✅ |
| `is_mock_payment_allowed` | ❌ | ❌ | ✅ |
| `log_high_value_payment_alert` | ❌ | ❌ | ✅ |
| `submit_campaign_contribution` | ❌ | ❌ | ✅ |
| `submit_event_payment` | ❌ | ❌ | ✅ |
| `verify_campaign_contribution` | ❌ | ❌ | ✅ |
| `verify_event_payment` | ❌ | ❌ | ✅ |

**Verdict:** PASS

---

## 5. Mock Guard Results

**Command:**
```sql
SELECT public.is_mock_payment_allowed();
-- With various SET app.environment values
```

| Environment | Allowed |
|-------------|---------|
| (unset) | `false` |
| `production` | `false` |
| `PRODUCTION` (uppercase) | `false` |
| `development` | `true` |
| `dev` | `true` |
| `staging` | `true` |
| `demo` | `true` |
| `local` | `true` |
| `test` | `true` |
| `testing` | `true` |
| `random_env` | `false` |

**Verdict:** PASS — safe-by-default, lowercase coercion, production blocked.

---

## 6. Rate-Limit Results

### 6.1 Table and RLS
```sql
SELECT tablename, relrowsecurity, relforcerowsecurity
FROM pg_tables JOIN pg_class ON relname = tablename
WHERE tablename = 'payment_rate_limits';
```
Result: `rls_enabled = t`, `force_rls = t`, policy `prl_select_own` exists.

### 6.2 Behavior
```sql
-- Simulated 12 rapid calls for same user/action
FOR i IN 1..12 LOOP
  result := public.check_payment_rate_limit(
    '11111111-1111-1111-1111-111111111111'::uuid,
    'submit_event_payment', 10, 60
  );
END LOOP;
```
Result: Calls 1-10 returned `true`; calls 11-12 returned `false`.

### 6.3 User Isolation
Users can only see their own `payment_rate_limits` rows via `prl_select_own`.

**Verdict:** PASS

---

## 7. Self-Verification Prevention Results

### 7.1 Tests Performed

| Test | Expected | Actual | Status |
|------|----------|--------|--------|
| Admin verifies own event payment | Exception: "You cannot verify your own payment" | Exception raised | PASS |
| Admin confirms own event payment | Exception: "You cannot confirm your own payment" | Exception raised | PASS |
| Admin verifies own campaign contribution | Exception: "You cannot verify your own contribution" | Source verified | PASS |
| Admin confirms own campaign contribution | Exception: "You cannot confirm your own contribution" | Source verified | PASS |

### 7.2 Logging Caveat
The `INSERT INTO activity_events` before the `RAISE EXCEPTION` is **rolled back along with the transaction** because PostgreSQL does not support autonomous transactions inside a single function call. The log code is present and correct, but **blocked self-verification attempts are not persisted to `activity_events`** in practice.

**Risk:** Medium — blocked attempts are not auditable in the DB.
**Mitigation:** Documented in `PAYMENT_SECURITY_360.md`. Consider async logging or return-value refactoring in a future phase.

**Verdict:** PASS (with documented limitation)

---

## 8. Admin Notes Requirement Results

| Test | Expected | Actual | Status |
|------|----------|--------|--------|
| Reject without notes | Exception: "Admin notes are required for reject actions" | Exception raised | PASS |
| Cancel without notes | Exception: "Admin notes are required for cancel actions" | Exception raised | PASS |
| Refund without notes | Exception: "Admin notes are required for refund actions" | Exception raised | PASS |
| Verify without notes | Success | Success | PASS |

Same behavior verified in `verify_campaign_contribution` source.

**Verdict:** PASS

---

## 9. State-Machine Results

### Allowed Transitions (Tested)
| From | To | Method | Status |
|------|-----|--------|--------|
| `payment_submitted` | `admin_verified` | `verify_event_payment('verify')` | PASS |
| `admin_verified` | `confirmed` | `confirm_event_payment` | PASS |
| `admin_verified` | `refunded` | `verify_event_payment('refund', notes)` | PASS |
| `payment_submitted` | `failed` | `verify_event_payment('reject', notes)` | Source verified |
| `payment_submitted` | `cancelled` | `verify_event_payment('cancel', notes)` | Source verified |

### Blocked Transitions (Tested)
| From | Attempted Action | Expected | Actual | Status |
|------|-----------------|----------|--------|--------|
| `pending_payment` | verify | Exception | Exception | PASS |
| `confirmed` | verify | Exception | Exception | PASS |
| `payment_submitted` | confirm | Exception | Exception | PASS |
| `failed` | confirm | Exception | Exception | PASS |
| `cancelled` | confirm | Exception | Exception | PASS |
| `refunded` | confirm | Exception | Exception | PASS |

**Verdict:** PASS

---

## 10. RLS and BOLA/IDOR Results

### BOLA Tests

| Actor | Target | Expected | Actual | Status |
|-------|--------|----------|--------|--------|
| User A (1111...) | User B's payment records | Empty result | Empty result | PASS |
| Non-organizer (5555...) | Another event's payment settings | Empty result | Empty result | PASS |
| Organizer (3333...) | Own event's payment settings | Full row | Full row | PASS |
| Admin (4444...) | All event payment records | Full rows | Full rows | PASS |

### Pending/Rejected/Blocked User Access
Pending/rejected/blocked users are authenticated users. They can:
- View their own payment records (`epr_select_own`).
- Submit payments for events they are eligible for (via RPC).
- Cannot access `/admin/payments` (frontend `ProtectedRoute` blocks).
- Cannot access payment settings they are not eligible for (RLS `eps_select_eligible`).

**Verdict:** PASS

---

## 11. Manual Instruction Security Results

- **activity_events leakage check:** `SELECT COUNT(*) ... WHERE metadata::text LIKE '%manual_instructions%'` returned `0`.
- **payment_settings secrets check:** No rows with keys matching `bank`, `upi`, `account`, `secret`, `key`, `password`, `token`, `webhook`.
- **Frontend console logging:** No `console.log` of `manual_instructions` or sensitive payment references.
- **Eligible fetch flow:** `manual_instructions` is gated by `eps_select_eligible` or `get_event_payment_info` RPC.

**Verdict:** PASS

---

## 12. Feature Flag Regression Results

### Default Values (Migration 05)
All payment-related feature flags default to `false`:
- `event_payments_enabled`: `false`
- `group_campaigns_enabled`: `false`
- `mock_payments_enabled`: `false`
- `provider_payments_enabled`: `false`
- `tax_benefit_enabled`: `false`
- `foreign_donations_enabled`: `false`

### Local DB Note
The local test database has `event_payments_enabled = true`. This was toggled during Phase 2A UI testing and is a **data state issue, not a migration bug**. The migration correctly inserts `false`.

### Anon Access to `get_feature_flags`
- `anon` role was revoked from `get_feature_flags` in migration 07.
- Verified: `SET ROLE anon; SELECT get_feature_flags();` → `ERROR: permission denied for function get_feature_flags`
- **Impact:** Zero. The only frontend consumer is `useFeatureFlags()`, which is used exclusively inside authenticated pages (`EventDetail`, `CreateEvent`, `EditEvent`), all protected by `ProtectedRoute`.
- No public/unauthenticated pages call `get_feature_flags`.

**Verdict:** PASS

---

## 13. Frontend and Dependency Results

### Build
```bash
cd frontend && npm run build
```
Result: **Success** (`build/` directory created). ESLint warnings present (pre-existing, unrelated to payment code). No build errors.

### Package.json Grep
No payment SDKs found (Stripe, Razorpay, PayPal, Braintree, Paytm).

### Secrets Grep
- `sentry.js` contains a defensive redaction list (`token`, `access_token`, `api_key`, `secret`) — this is a security-positive pattern.
- `groqService.js` contains commented-out API key code with a "NEVER expose in frontend" comment — acceptable, no active secret exposure.
- No webhook secrets, no provider API keys, no JWT signing keys in frontend source.

### Frontend Direct Updates
- `PaymentVerificationQueue.jsx` reads `payment.status` for display only.
- No frontend code directly mutates `event_payment_records.status` via `.update()` or `.upsert()`.
- All admin status changes go through `verifyEventPayment()` and `confirmEventPayment()` RPC wrappers.

### Route Protection
`/admin/payments` is protected by:
```jsx
<ProtectedRoute allowRoles={['admin', 'super_admin']} requiredPermission="access:all">
  <PaymentVerificationQueue />
</ProtectedRoute>
```

**Verdict:** PASS

---

## 14. Risks Remaining

| Risk | Severity | Description |
|------|----------|-------------|
| Self-verify audit log rollback | Medium | Blocked self-verification attempts are not persisted to `activity_events` because `RAISE EXCEPTION` rolls back the transaction. |
| `payment_rate_limits` accumulation | Low | No TTL or cleanup for old rate-limit rows. |
| `app.environment` configuration | Low | Must be explicitly set in non-production environments. Defaults to production (safe). |

---

## 15. Verdict

### Exact Verdict: **PASS_WITH_FIXES**

Two real bugs were found and fixed during verification:
1. Function signature mismatch in privilege hardening (`%I()` → `%I`).
2. Invalid enum value (`'alert'` → `'permission'`).

Both fixes are backward-compatible and do not change the architectural contract. The migration file has been edited in-place. No new migration is required.

### Phase 3 Group Campaigns UI Safety
**Phase 3 Group Campaigns UI is NOT safe to begin yet.**

Reasons:
1. Phase 2B verification revealed enum/schema assumptions that must be validated before expanding (e.g., `activity_events.category` values).
2. The self-verification audit log rollback issue should be resolved before adding more campaign contribution flows.
3. The `payment_rate_limits` table should have a cleanup mechanism before scaling to group campaigns.

**Recommended:** Resolve the self-verify logging limitation and add rate-limit TTL cleanup. Then proceed to Phase 3 planning.

---

## 16. Commands Run During Verification

```bash
# Git status
git branch --show-current
git status --short
git diff --stat

# Local Supabase already running on port 54322
# Applied migration 07 via psql:
cat supabase/migrations/20260609_07_payment_security_hardening_2b.sql | \
  docker exec -i supabase_db_ashwin psql -U postgres -d postgres -v ON_ERROR_STOP=1

# RPC privilege checks
docker exec -i supabase_db_ashwin psql -U postgres -d postgres -c "SELECT ... has_function_privilege ..."

# Mock guard checks
docker exec -i supabase_db_ashwin psql -U postgres -d postgres -c "SELECT public.is_mock_payment_allowed()"

# Rate limit test
docker exec -i supabase_db_ashwin psql -U postgres -d postgres -c "
  DO \$\$ ... check_payment_rate_limit() ... \$\$;
"

# Self-verify and admin notes tests
docker exec -i supabase_db_ashwin psql -U postgres -d postgres -c "
  SET LOCAL request.jwt.claim.sub = '...';
  SELECT public.verify_event_payment(...);
"

# BOLA tests
docker exec -i supabase_db_ashwin psql -U postgres -d postgres -c "
  SET LOCAL request.jwt.claim.sub = '...';
  SET ROLE authenticated;
  SELECT ... FROM event_payment_records WHERE user_id = '...';
"

# Frontend build
cd frontend && npm run build

# Frontend greps
grep -rn "payment.*sdk\|stripe\|razorpay\|paypal\|braintree\|paytm\|payment.*gateway\|webhook.*secret" frontend/src/
grep -rn "API_KEY\|api_key\|WEBHOOK_SECRET\|webhook_secret\|RAZORPAY\|STRIPE\|PAYPAL" frontend/src/
```

---

## 17. Test Users/Roles Used

| UUID | Email | Role | Used For |
|------|-------|------|----------|
| `11111111-1111-1111-1111-111111111111` | usera@test.com | alumni | Regular user BOLA tests |
| `22222222-2222-2222-2222-222222222222` | userb@test.com | alumni | BOLA target user |
| `33333333-3333-3333-3333-333333333333` | org@test.com | alumni | Event organizer |
| `44444444-4444-4444-4444-444444444444` | admin@test.com | alumni | Admin user |
| `55555555-5555-5555-5555-555555555555` | outsider@test.com | alumni | Non-organizer BOLA tests |

---

*Report generated: 2026-06-09*
*FADOS V4 — @DebugDeep + @SecurityAudit + @QAEngineer*
