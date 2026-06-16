# Payment + Campaign Remote Staging DB Push Plan

## Metadata
- **Created:** 2026-06-09 22:04 IST
- **Last Updated:** 2026-06-09 22:04 IST
- **Branch:** main
- **Commit:** 76eb802
- **Mode:** Feature Freeze / Production Readiness
- **Status:** Pending
- **Gate:** `PAYMENT_CAMPAIGN_REMOTE_STAGING_PUSH_GATE` (requires separate approval)

---

## 1. Target Remote Staging Supabase Project

| Item | Value | Source |
|------|-------|--------|
| Supabase project ref | **TBD** — must be explicitly provided before push | User to provide |
| Supabase URL | **TBD** | User to provide |
| Environment | **staging** | Must be confirmed |
| Is this production? | **NO** | Explicit check required |
| Who approved this target? | **TBD** | User / FounderCEO approval required |

### Production Safety Checklist

Before any remote push, verify ALL of the following:

- [ ] Project URL does NOT contain `prod`, `production`, or live domain
- [ ] Project is explicitly labeled as `staging` in Supabase dashboard
- [ ] `anon` key is NOT the same as production
- [ ] Database contains non-production data (safe to reset if needed)
- [ ] Approval granted by `@FounderCEO` or `@SaaSArchitect`

**DO NOT PROCEED if any item cannot be confirmed.**

---

## 2. Migration List

Push migrations 01–10 in strict order:

| # | File | Description | Risk Level |
|---|------|-------------|-----------|
| 01 | `20260609_01_payment_types.sql` | CREATE TYPE enums | Low |
| 02 | `20260609_02_payment_tables.sql` | CREATE TABLE (6 tables) | Low |
| 03 | `20260609_03_payment_rls.sql` | RLS policies | Low |
| 04 | `20260609_04_payment_rpc.sql` | Payment RPCs v1 | Low |
| 05 | `20260609_05_payment_defaults.sql` | Feature flags (all false) + settings | Low |
| 06 | `20260609_06_payment_feature_flags_rpc.sql` | get_feature_flags RPC | Low |
| 07 | `20260609_07_payment_security_hardening_2b.sql` | RPC hardening, mock guard, rate limits | Medium |
| 08 | `20260609_08_campaign_review_rpc.sql` | review_campaign RPC | Low |
| 09 | `20260609_09_self_verify_audit_persistence.sql` | P0 fix: self-verify audit persistence | Low |
| 10 | `20260609_10_payment_rate_limit_cleanup_schedule.sql` | P1 fix: pg_cron schedule | Medium* |

*Migration 10 requires pg_cron extension. If unavailable on remote staging, skip the cron schedule and document manual fallback.

### Push Command (CLI)
```bash
# Link to the correct project first
supabase link --project-ref <STAGING_PROJECT_REF>

# Push all pending migrations
supabase db push
```

### Push Command (MCP / Dashboard)
If using MCP or Supabase dashboard, apply migrations 01–10 in order via SQL Editor or migration runner.

---

## 3. Rollback List

| Migration | Rollback File |
|-----------|---------------|
| 09 | `20260609_09_self_verify_audit_persistence_rollback.sql` |
| 10 | `20260609_10_payment_rate_limit_cleanup_schedule_rollback.sql` |

**Full rollback (if needed):**
```sql
-- Re-run rollback files in reverse order
\i 20260609_10_payment_rate_limit_cleanup_schedule_rollback.sql
\i 20260609_09_self_verify_audit_persistence_rollback.sql

-- For tables: drop in reverse order
DROP TABLE IF EXISTS public.campaign_contributions CASCADE;
DROP TABLE IF EXISTS public.group_campaigns CASCADE;
DROP TABLE IF EXISTS public.event_payment_records CASCADE;
DROP TABLE IF EXISTS public.event_payment_settings CASCADE;
DROP TABLE IF EXISTS public.payment_rate_limits CASCADE;
DROP TABLE IF EXISTS public.payment_settings CASCADE;

-- For types: drop after tables
DROP TYPE IF EXISTS public.event_payment_status CASCADE;
DROP TYPE IF EXISTS public.campaign_status CASCADE;
DROP TYPE IF EXISTS public.contribution_status CASCADE;
DROP TYPE IF EXISTS public.payment_mode CASCADE;
```

---

## 4. Feature Flag Expected State (Post-Push)

After migrations 01–10 apply, all payment/campaign flags must be `false`:

```sql
SELECT key, enabled
FROM public.feature_flags
WHERE key IN (
  'event_payments_enabled',
  'group_campaigns_enabled',
  'mock_payments_enabled',
  'provider_payments_enabled',
  'foreign_donations_enabled',
  'tax_benefit_enabled'
)
ORDER BY key;
```

**Expected result:**
| key | enabled |
|-----|---------|
| event_payments_enabled | **false** |
| foreign_donations_enabled | **false** |
| group_campaigns_enabled | **false** |
| mock_payments_enabled | **false** |
| provider_payments_enabled | **false** |
| tax_benefit_enabled | **false** |

**If any flag is `true`, STOP and investigate before proceeding.**

---

## 5. Remote Staging SQL Verification Checklist

After push, run ALL of these checks on the remote staging database:

### 5A. Tables Exist
```sql
SELECT table_name
FROM information_schema.tables
WHERE table_schema = 'public'
  AND table_name IN (
    'payment_settings',
    'event_payment_settings',
    'event_payment_records',
    'group_campaigns',
    'campaign_contributions',
    'payment_rate_limits'
  )
ORDER BY table_name;
```
**Expected:** 6 rows.

### 5B. RLS + FORCE RLS
```sql
SELECT relname, relrowsecurity, relforcerowsecurity
FROM pg_class
WHERE relname IN (
  'payment_settings','event_payment_settings','event_payment_records',
  'group_campaigns','campaign_contributions','payment_rate_limits'
)
ORDER BY relname;
```
**Expected:** All `relrowsecurity = true`, all `relforcerowsecurity = true`.

### 5C. RPC Privileges
```sql
SELECT p.proname,
  has_function_privilege('anon', p.oid, 'EXECUTE') AS anon_can_execute,
  has_function_privilege('authenticated', p.oid, 'EXECUTE') AS auth_can_execute
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND p.proname IN (
    'submit_event_payment','verify_event_payment','confirm_event_payment',
    'submit_campaign_contribution','verify_campaign_contribution','confirm_campaign_contribution',
    'review_campaign','is_mock_payment_allowed','cleanup_payment_rate_limits'
  )
ORDER BY p.proname;
```
**Expected:** anon = false, authenticated = true for all.

### 5D. Mock-Production Guard
```sql
SELECT public.is_mock_payment_allowed();
```
**Expected:** `false` (if staging is production-like) or `true` (if explicitly a dev/staging environment).

### 5E. pg_cron Schedule (if available)
```sql
SELECT jobname, schedule, command, active
FROM cron.job
WHERE jobname = 'cleanup-payment-rate-limits-daily';
```
**Expected:** 1 active job OR documented manual fallback.

### 5F. Self-Verify Audit Persistence
```sql
-- Verify the self-review block returns NULL
-- (Run with auth.uid set to campaign creator)
SELECT public.review_campaign('<draft_campaign_id>', 'approve');
-- Expected: NULL (no exception)

-- Verify audit row exists
SELECT action_code FROM public.activity_events
WHERE action_code = 'self_review_attempt_blocked'
ORDER BY created_at DESC LIMIT 1;
-- Expected: 1 row
```

---

## 6. Browser-Based Real-Account UAT Plan

After remote staging push is verified, the following persona UAT must be run:

| # | Persona | Test | Method |
|---|---------|------|--------|
| 1 | Visitor / anon | Cannot access admin routes | Browser: try `/admin/campaigns` without login |
| 2 | Approved student | Campaign tab gated | Browser: open group detail, verify lock state |
| 3 | Approved alumni | Campaign tab gated | Browser: open group detail, verify lock state |
| 4 | Group admin | Create draft campaign | Browser: group detail → campaigns tab → create → verify draft |
| 5 | Group admin | Self-review blocked | Browser: try to approve own campaign → verify error + audit |
| 6 | Group admin | Cannot manage other group | Browser: verify no cross-group campaign access |
| 7 | Platform admin | Review queue loads | Browser: `/admin/campaigns` → verify queue |
| 8 | Platform admin | Approve/reject campaign | Browser: perform review actions → verify status |
| 9 | Super admin | Can override self-review | Browser: verify super_admin can review own campaign |
| 10 | Alumni | Submit contribution | Browser: active campaign → contribute → verify pending |
| 11 | Contributor | Cannot self-verify | Browser: try to verify own contribution → verify blocked |
| 12 | Admin | Verify event payment | Browser: `/admin/payments` → verify → confirm |
| 13 | Payer | Cannot self-verify payment | Browser: try to verify own payment → verify blocked |
| 14 | Cross-role | BOLA test | Browser: Group A admin cannot see Group B admin queue |

---

## 7. Explicit No-Production Rule

**THIS PLAN IS FOR STAGING ONLY.**

Under no circumstances may this plan be executed against:
- Production Supabase project
- Live user database
- Any environment labeled `production`, `prod`, or `live`
- Any environment with real payment provider credentials

Production deployment requires a separate gate:
`PAYMENT_CAMPAIGN_PRODUCTION_DEPLOYMENT_GATE`

That gate must include:
1. Legal approval for 80G/FCRA/foreign donations (if applicable)
2. Payment provider security audit (if applicable)
3. Penetration test report
4. Full persona UAT report on production-like staging
5. Rollback plan tested
6. Feature flags confirmed all false before enablement
7. `@FounderCEO` + `@ComplianceRiskReviewer` sign-off

---

## 8. Remaining Blockers Before Enterprise/Payment-Production Claim

After remote staging push and UAT, the following blockers remain:

| # | Blocker | Severity | Status |
|---|---------|----------|--------|
| 1 | Remote staging DB push not yet executed | P0 | Waiting for approval |
| 2 | Browser-based real-account UAT on remote staging | P1 | Waiting for push |
| 3 | Provider integration not built | Expected | Out of scope |
| 4 | 80G/FCRA/legal approval not obtained | Expected | Legal required |
| 5 | Production environment configuration verified | P0 | Not started |
| 6 | Penetration test / security audit | P0 | Not started |

---

## Sign-Off

- **Plan created by:** Devin (FADOS V4)
- **Date:** 2026-06-09
- **Status:** Plan ready, awaiting staging project ref and approval

---

*Generated with [Devin](https://cli.devin.ai/docs)*
