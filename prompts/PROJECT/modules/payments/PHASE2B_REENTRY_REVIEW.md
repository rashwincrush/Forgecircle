# Phase 2B Re-entry Review

## Crash Recovery Context

- **Resumed Work:** ForgeCircle Payment Security
- **Current Branch:** `feature/payment-foundation-manual-mock`
- **Review Date:** 2026-06-09
- **Migration Under Review:** `supabase/migrations/20260609_07_payment_security_hardening_2b.sql`
- **Constraint:** Do not start Phase 3. Do not build Group Campaigns UI. Do not add Razorpay, Stripe, payment SDKs, API keys, webhook secrets, real-money provider code, or schema rebuilds.

---

## 1. Git Status Summary

### Branch
```
feature/payment-foundation-manual-mock
```

### Changed Files (Modified)
```
M frontend/src/App.js
M frontend/src/components/Events/CreateEvent.js
M frontend/src/components/Events/EditEvent.js
M frontend/src/components/Events/EventDetail.js
M frontend/src/components/Events/MyRegistrationsList.js
```
- **Note:** These 5 frontend files contain Phase 2A Event Payments UI changes (+573 lines, -44 lines). They are unrelated to the migration under review.

### Untracked Files
```
?? FADOS_V4_REPO_AUDIT_COMPLETE_20260609.md
?? docs/payments/
?? frontend/src/api/payments.js
?? frontend/src/components/Admin/PaymentVerificationQueue.jsx
?? frontend/src/hooks/usePayments.js
?? supabase/migrations/20260609_01_payment_types.sql
?? supabase/migrations/20260609_02_payment_tables.sql
?? supabase/migrations/20260609_03_payment_rls.sql
?? supabase/migrations/20260609_04_payment_rpc.sql
?? supabase/migrations/20260609_05_payment_defaults.sql
?? supabase/migrations/20260609_06_payment_feature_flags_rpc.sql
?? supabase/migrations/20260609_07_payment_security_hardening_2b.sql
```
- **7 migration files** (01 through 07) are present and untracked.
- **3 frontend payment files** (`payments.js`, `PaymentVerificationQueue.jsx`, `usePayments.js`) are untracked and appear to be Phase 2A UI artifacts.

---

## 2. Migration 07 Content Summary

**File:** `supabase/migrations/20260609_07_payment_security_hardening_2b.sql`
**Size:** 685 lines, ~25 KB

### Sections
| Section | Content |
|---------|---------|
| 1 | RPC privilege hardening: revokes EXECUTE on 8 payment functions from `PUBLIC` and `anon`; grants to `authenticated` only. |
| 2 | `is_mock_payment_allowed()`: backend guard that returns `true` only when `app.environment` is `development`, `dev`, `staging`, `demo`, `local`, `test`, or `testing`. Defaults to `false` (production). |
| 3 | `log_high_value_payment_alert()`: inserts an `activity_events` alert when a payment >= INR 10,000 is verified. |
| 4 | `payment_rate_limits` table: lightweight per-user, per-action, per-hour rate-limit tracking. |
| 5 | `check_payment_rate_limit()`: helper that enforces max 10 requests per 60-minute window. |
| 6 | `submit_event_payment` (recreated): adds mock-production guard + rate-limit check to the original function. |
| 7 | `verify_event_payment` (recreated): adds self-verification block + admin-notes requirement for reject/cancel/refund. |
| 8 | `confirm_event_payment` (recreated): adds self-verification block. |
| 9 | `verify_campaign_contribution` (recreated): adds self-verification block + admin-notes requirement. |
| 10 | `confirm_campaign_contribution` (recreated): adds self-verification block. |
| 11 | Re-applies RPC privileges after function recreation. |

---

## 3. Classification

### Is it valid Phase 2B hardening?
**YES.** The header explicitly states "Phase 2B: Payment Security Hardening Gate" and the scope is "Harden existing provider-free Event Payments before Phase 3 Group Campaigns." The content matches this scope.

### Is it partial / crash residue?
**NO.** The migration is structurally complete. It has a `BEGIN;` ... `COMMIT;` wrapper, all 11 numbered sections are present, and the file ends cleanly with privilege re-application. There are no `TODO`, `FIXME`, or incomplete blocks.

### Does it duplicate earlier migrations?
**NO.** It uses `CREATE OR REPLACE` on functions originally defined in migration `04_payment_rpc.sql`. This is an update, not a duplication. It does not recreate tables, types, or policies from migrations 01-03.

### Does it modify existing verified Phase 1/2A behavior?
**ADDITIVE ONLY.** The state-machine transitions, audit-log shape, and notification logic from migration 04 are preserved exactly. New guards (mock check, rate limit, self-verify block, notes requirement) are layered on top without changing existing transition rules.

### Does it add new schema unnecessarily?
**MINIMAL.** It adds one table: `payment_rate_limits`. This is justified for lightweight rate-limit tracking and is the only new schema object. No new types, no new columns on existing tables, no new enums.

### Does it add Razorpay / Stripe / provider / webhook code?
**NO.** Zero references to Razorpay, Stripe, PayPal, webhooks, provider SDKs, or real-money gateways.

### Does it add Edge Functions, proof uploads, PDF receipts, or Group Campaign UI?
**NO.** It references `proof_upload_url` and `proof_reference` parameters that already exist in migration 04, but it does not add Edge Functions, file upload handlers, PDF receipt generation, or frontend UI code.

### Does it create risky policies or duplicate policies?
**NO RISKS.** Only one policy is created: `prl_select_own` on `payment_rate_limits`, which restricts SELECT to `user_id = auth.uid()`. No duplicate policies and no overly permissive policies.

### Does it break the "harden existing architecture, do not rebuild" rule?
**NO.** The migration hardens existing RPCs with `CREATE OR REPLACE` and adds one small helper table. It does not rebuild the schema, drop tables, or restructure relationships.

---

## 4. Security Requirement Checklist

| Requirement | Status | Evidence |
|-------------|--------|----------|
| RPC `search_path` hardening | **PASS** | Every recreated function includes `SET search_path = public`. |
| Function execute privilege changes | **PASS** | Section 1 revokes from `PUBLIC`/`anon`; Section 11 re-applies after recreation. |
| Admin self-verification prevention | **PASS** | All four verify/confirm functions raise `EXCEPTION` when `auth.uid() = user_id` (or `contributor_id`). |
| Admin notes required for reject/cancel/refund | **PASS** | Both `verify_event_payment` and `verify_campaign_contribution` enforce `p_notes IS NOT NULL AND trim(p_notes) != ''`. |
| Mock production guard | **PASS** | `is_mock_payment_allowed()` defaults to `false` (production); `submit_event_payment` rejects mock mode when guard returns `false`. |
| Audit immutability | **PASS** | Migration only `INSERT`s into `activity_events` and `notifications`. It does not alter `activity_events` schema or add update/delete paths. |
| Unauthorized access logging | **PASS** | Self-verification attempts are logged to `activity_events` with `category = 'alert'` and `action_code = 'self_verification_attempt_blocked'`. |
| No sensitive manual instruction logging | **PASS** | Audit metadata contains `event_id`, `amount`, `currency`, `payment_mode`. `manual_instructions` is never logged. |
| No provider code | **PASS** | Confirmed absent. |
| No secrets | **PASS** | Confirmed absent. |
| No schema rebuild | **PASS** | Only one new helper table added. |

---

## 5. Risks Found

| Risk | Severity | Description |
|------|----------|-------------|
| `app.environment` config key is new and unreferenced elsewhere | **Low** | The mock guard relies on `current_setting('app.environment', true)`. This key does not appear anywhere else in the repo. If unset, it safely defaults to `'production'` (mock blocked), which is the correct safe-by-default posture. However, the project must document how to set this in Supabase/PostgREST for non-production environments. |
| `payment_rate_limits` lacks TTL / cleanup | **Low** | The table will accumulate rows indefinitely. At low traffic this is harmless, but a periodic cleanup job or partial index on old rows should be planned for production. |
| Rate-limit window logic is slightly imprecise | **Very Low** | `window_start` is truncated to the hour, but the check uses a configurable `p_window_minutes`. If `p_window_minutes < 60`, entries from multiple hour buckets may still be counted, causing slightly stricter rate limiting than documented. This is safe (stricter, not looser). |
| `get_feature_flags` revoked from `anon` | **Very Low** | Migration 06 granted `get_feature_flags` to `anon`. Migration 07 revokes it. This is the correct security posture, but any unauthenticated public page relying on anonymous feature-flag reads will break. No such pages were found in the reviewed frontend diff. |

---

## 6. Recommended Next Action

1. **Approve migration 07 as-is.** No edits are required.
2. **Stage and commit** migrations 01-07 together with any accompanying frontend/API files that belong to the same logical phase.
3. **Run local Supabase migration verification** (`supabase db reset` or `supabase migration up`) to confirm all 7 migrations apply cleanly in sequence.
4. **Perform Phase 2B functional testing** (self-verify block, mock guard in "production" env, rate-limit enforcement, admin-notes rejection).
5. **Document `app.environment`** in project setup notes so staging/demo environments can enable mock mode intentionally.

---

## 7. Explicit Verdict

**KEEP_AND_CONTINUE**

Migration `20260609_07_payment_security_hardening_2b.sql` is a complete, valid Phase 2B security-hardening migration. It hardens existing architecture without rebuilding it, contains no provider code, no secrets, and no prohibited Phase 3 artifacts. The identified risks are low severity and do not block continuation.

---

*Report generated: 2026-06-09*
*Reviewer: Devin (FADOS V4 Discovery Mode)*
