# Payment Security 360

## Repository
ForgeCircle Alumni Platform

## Branch
`feature/payment-foundation-manual-mock`

## Scope
Phase 2B Payment Security Hardening — provider-free manual/mock event payments and group campaign contributions.

## Last Verified
2026-06-09

---

## 1. Architecture Security Model

### 1.1 Trust Boundaries
| Layer | Trust Level | Enforcement |
|-------|-------------|-------------|
| Frontend (React) | Untrusted | Must not decide payment success |
| Supabase PostgREST (API) | Semi-trusted | RLS + RPC privileges |
| PostgreSQL Functions (RPC) | Trusted | SECURITY DEFINER, state machine, auth checks |
| Database Tables | Trusted | RLS, FORCE, partial unique indexes |

### 1.2 Payment Modes
| Mode | Description | Production Allowed |
|------|-------------|-------------------|
| `none` | No payment required | Yes |
| `manual` | Admin provides instructions; user submits proof | Yes |
| `mock` | Simulated payment for testing | **No** (blocked by `is_mock_payment_allowed()`) |
| `provider` | Real payment gateway | **No** (not implemented in Phase 2B) |

### 1.3 State Machines

#### Event Payment
```
pending_payment → payment_submitted → admin_verified → confirmed
     ↓                ↓                    ↓
   failed          cancelled            refunded
```
- Only RPC functions can transition to terminal/admin statuses.
- `verified_by` and `verified_at` are set server-side.

#### Campaign Contribution
```
pending → payment_submitted → admin_verified → confirmed
     ↓          ↓                  ↓
   failed    cancelled            refunded
```

---

## 2. RPC Privilege Matrix

| Function | PUBLIC | anon | authenticated | search_path | secdef |
|----------|--------|------|---------------|-------------|--------|
| `get_event_payment_info` | ❌ | ❌ | ✅ | public | ✅ |
| `submit_event_payment` | ❌ | ❌ | ✅ | public | ✅ |
| `verify_event_payment` | ❌ | ❌ | ✅ | public | ✅ |
| `confirm_event_payment` | ❌ | ❌ | ✅ | public | ✅ |
| `submit_campaign_contribution` | ❌ | ❌ | ✅ | public | ✅ |
| `verify_campaign_contribution` | ❌ | ❌ | ✅ | public | ✅ |
| `confirm_campaign_contribution` | ❌ | ❌ | ✅ | public | ✅ |
| `get_feature_flags` | ❌ | ❌ | ✅ | public | ✅ |
| `is_mock_payment_allowed` | ❌ | ❌ | ✅ | public | ✅ |
| `check_payment_rate_limit` | ❌ | ❌ | ✅ | public | ✅ |
| `log_high_value_payment_alert` | ❌ | ❌ | ✅ | public | ✅ |
| `cleanup_payment_rate_limits` | ❌ | ❌ | ✅ | public | ✅ |

---

## 3. RLS Policy Summary

### event_payment_settings
- **eps_select_eligible**: SELECT for organizer, admin, or users with existing payment record only.
- **eps_write_organizer_or_admin**: ALL for event organizer or platform admin.

### event_payment_records
- **epr_select_own**: SELECT own records.
- **epr_select_organizer**: SELECT for event organizer.
- **epr_select_admin**: SELECT for platform admin.
- **epr_insert_own**: INSERT own record only.
- **No user UPDATE policy** — all updates via RPC.

### campaign_contributions
- **cc_select_own**: SELECT own contributions.
- **cc_select_campaign_admin**: SELECT for campaign creator or group admin.
- **cc_select_admin**: SELECT for platform admin.
- **cc_insert_own**: INSERT own contribution.
- **No user UPDATE policy** — all updates via RPC.

### group_campaigns
- **gc_select**: SELECT active/completed/rejected/cancelled for all authenticated; drafts for creator/group admin/admin.
- **gc_insert_group_admin**: INSERT for group admin or platform admin.
- **gc_update_group_admin_or_admin**: UPDATE for creator (own draft), group admin, or platform admin.

### payment_rate_limits
- **prl_select_own**: SELECT own rows only.
- No INSERT/UPDATE/DELETE policies; table is managed by SECURITY DEFINER RPC only.

### payment_settings
- **ps_select_any**: SELECT for all authenticated.
- **ps_write_admin**: ALL for admin only.

---

## 4. Mock Production Guard

Function: `public.is_mock_payment_allowed()`

| `app.environment` | Result |
|-------------------|--------|
| (unset) | `false` (defaults to production) |
| `production` | `false` |
| `PRODUCTION` (uppercase) | `false` (coerced to lowercase) |
| `development`, `dev`, `staging`, `demo`, `local`, `test`, `testing` | `true` |
| Any other value | `false` |

### How to Set `app.environment` for Local/Staging
**Default behavior:** Unset = `production` = mock payments are blocked. This is the correct safe-by-default posture.

**To enable mock payments in non-production environments:**
```sql
-- Option A: Database-level setting (persists across sessions)
ALTER DATABASE postgres SET app.environment = 'local';
SELECT pg_reload_conf();

-- Option B: Per-session for testing
SET app.environment = 'staging';
```

For local Supabase CLI, add to `config.toml` or set via migrations:
```sql
ALTER SYSTEM SET app.environment = 'local';
SELECT pg_reload_conf();
```

**⚠️ WARNING:** Never set `app.environment` to `local`, `staging`, `demo`, `dev`, `test`, or `testing` on a production database. Mock payments will be allowed if the feature flag is also enabled.

---

## 5. Rate Limiting

Table: `public.payment_rate_limits`
- Per-user, per-action, per-hour tracking.
- Default: 10 requests per 60-minute window.
- Enforced in `submit_event_payment` and `submit_campaign_contribution`.
- RLS ensures users can only view their own rate-limit rows.

### Cleanup
Function: `public.cleanup_payment_rate_limits(p_retention_days integer DEFAULT 7)`
- Admin-only execution (enforced by `app_is_admin_of(auth.uid())`).
- Deletes rows where `window_start < now() - make_interval(days => p_retention_days)`.
- Returns the count of deleted rows.
- No `pg_cron` dependency; schedule via application-level scheduler or Supabase cron if available.

```sql
-- Manual cleanup (admin only)
SELECT public.cleanup_payment_rate_limits(7);
```

**Optional pg_cron schedule (only if pg_cron is enabled):**
```sql
SELECT cron.schedule('payment-rate-limit-cleanup', '0 3 * * *', 
  $$SELECT public.cleanup_payment_rate_limits(7)$$);
```

---

## 6. Self-Verification Prevention

All four verify/confirm functions enforce:
```sql
IF auth.uid() = v_record.user_id THEN
  -- Log attempt
  INSERT INTO activity_events (...)
  RAISE EXCEPTION 'You cannot verify/confirm your own payment/contribution';
END IF;
```

**Phase 2C Decision: Deferred**

Changing from `RAISE EXCEPTION` to a structured return would be invasive because:
- The RPC return type is a table row type (`public.event_payment_records` / `public.campaign_contributions`), not JSON.
- The frontend relies on `throw error` patterns for all failure cases (see `frontend/src/api/payments.js` and `PaymentVerificationQueue.jsx`).
- All other validation failures (not found, wrong status, missing notes) use `RAISE EXCEPTION`; self-verify should not be the sole exception.
- A structured return would require frontend changes to all four verify/confirm flows.

**Status:**
- Blocked self-verification is **enforced** (the `RAISE EXCEPTION` prevents the action).
- The `INSERT INTO activity_events` before the `RAISE EXCEPTION` is **not persisted** because PostgreSQL rolls back the entire transaction.
- This is acceptable for the current manual/mock scope but **must be resolved before production payment enablement**.

**Future approaches (to be evaluated in pre-production hardening):**
1. Return a result row `{success: false, reason: 'self_verify'}` and handle it in the frontend API wrapper.
2. Use `dblink` or `pg_background` for an autonomous transaction (requires extension).
3. Log via an async application-layer queue (e.g., Supabase Edge Function or backend worker).

---

## 7. Admin Notes Requirement

For `reject`, `cancel`, and `refund` decisions on both event payments and campaign contributions:
```sql
IF p_decision IN ('reject','cancel','refund')
   AND (p_notes IS NULL OR trim(p_notes) = '') THEN
  RAISE EXCEPTION 'Admin notes are required for % actions', p_decision;
END IF;
```

The `verify`/`confirm` path does not require notes.

---

## 8. Sensitive Data Handling

| Data | Stored In | Access Control | Logged? |
|------|-----------|----------------|---------|
| `manual_instructions` | `event_payment_settings` | RLS: organizer/admin only | **No** |
| `proof_reference` | `event_payment_records` | RLS: own/organizer/admin | In metadata (safe) |
| `proof_notes` | `event_payment_records` | RLS: own/organizer/admin | In metadata (safe) |
| `proof_upload_url` | `event_payment_records` | RLS: own/organizer/admin | **Not logged** |
| `amount` | `event_payment_records` | RLS: own/organizer/admin | In metadata (safe) |
| Bank/UPI/account secrets | N/A | N/A | N/A (not stored) |
| Provider API keys | N/A | N/A | N/A (not stored) |

---

## 9. Feature Flags

Default state from migration 05:
| Flag | Default | Local DB State* |
|------|---------|-----------------|
| `event_payments_enabled` | `false` | `true` (toggled during Phase 2A testing) |
| `group_campaigns_enabled` | `false` | `false` |
| `mock_payments_enabled` | `false` | `false` |
| `provider_payments_enabled` | `false` | `false` |
| `foreign_donations_enabled` | `false` | `false` |
| `tax_benefit_enabled` | `false` | `false` |

*Local dev state may differ from migration defaults after manual toggling.

---

## 10. Known Risks and Limitations

| Risk | Severity | Description | Mitigation |
|------|----------|-------------|------------|
| Self-verify logs rolled back | Medium | `activity_events` insert for blocked self-verification is lost due to `RAISE EXCEPTION` rolling back the transaction. | Deferred in Phase 2C. Must be resolved before production payment enablement via async logging or return-value pattern. |
| `payment_rate_limits` accumulation | Low | Table accumulates rows indefinitely. | Mitigated by `cleanup_payment_rate_limits()` function. Schedule via application-level cron or pg_cron if available. |
| `app.environment` misconfiguration | Low | Defaults to `production` (safe). Non-prod must explicitly set. | Documented in setup guide above with explicit warning. |
| `get_feature_flags` revoked from anon | Very Low | No public pages use this hook. All consumers are behind `ProtectedRoute`. | Verified safe. |
| Rate-limit window imprecision | Very Low | Hour-bucket truncation vs. configurable minutes can cause slightly stricter limiting. | Acceptable — stricter is safer. |

---

## 11. Frontend Security Checklist

- [x] No payment SDKs in `package.json`
- [x] No provider secrets/API keys/webhook secrets in frontend code
- [x] Frontend never directly updates `event_payment_records.status`
- [x] Admin actions call RPC only (`verifyEventPayment`, `confirmEventPayment`)
- [x] Frontend never decides payment success
- [x] `/admin/payments` route is protected by `ProtectedRoute allowRoles={['admin', 'super_admin']}`
- [x] No `console.log` of `manual_instructions` or sensitive references
- [x] Build succeeds (warnings only, no errors)

---

*Generated by Phase 2B Functional Verification*
*FADOS V4 — @DebugDeep + @SecurityAudit + @QAEngineer*
