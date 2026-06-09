# Payment + Campaign Single Remote Demo Manual Browser UAT Report

## Metadata
- **Created:** 2026-06-09 23:04 IST
- **Last Updated:** 2026-06-09 23:04 IST
- **Branch:** main
- **Commit:** c3c8419
- **Mode:** Feature Freeze / Production Readiness
- **Environment Classification:** Single Remote Demo / Production-Like Trial Supabase Project
- **Status:** Pending
- **Gate:** PAYMENT_CAMPAIGN_SINGLE_REMOTE_DEMO_MANUAL_BROWSER_UAT_GATE
- **Tester:** Ashwin / @FounderCEO
- **Previous Gate:** SINGLE_REMOTE_DEMO_BROWSER_UAT_PASS_WITH_API_VERIFIED_EVIDENCE_BROWSER_NAVIGATION_PENDING

---

## Phase 0 — Setup

| Field | Recorded Value |
|-------|---------------|
| Browser used | *Fill in* |
| Device used | *Fill in* |
| Frontend URL | *Fill in* |
| Supabase project ref | `sjksibkuxvduuuvakwqx` |
| Test start time | *Fill in* |
| Test end time | *Fill in* |

### Feature Flags — Before Testing

Verify all 6 flags are `false` before starting. Query via Supabase Dashboard SQL Editor or REST API:

```sql
SELECT key, enabled FROM public.feature_flags WHERE key LIKE '%payment%' OR key LIKE '%campaign%' OR key LIKE '%mock%' OR key LIKE '%provider%' OR key LIKE '%foreign%' OR key LIKE '%tax%';
```

| Flag | Before Value | Status |
|------|-------------|--------|
| `event_payments_enabled` | *Fill in* | |
| `group_campaigns_enabled` | *Fill in* | |
| `mock_payments_enabled` | *Fill in* | |
| `provider_payments_enabled` | *Fill in* | |
| `foreign_donations_enabled` | *Fill in* | |
| `tax_benefit_enabled` | *Fill in* | |

**If any flag is `true`, STOP and investigate before proceeding.**

### Temporary Flag Enablement (if needed)

If campaign/payment UI is hidden because flags are `false`, you may temporarily enable **only** these for testing:

```sql
-- Allowed temporary flags for demo testing
UPDATE public.feature_flags SET enabled = true WHERE key = 'event_payments_enabled';
UPDATE public.feature_flags SET enabled = true WHERE key = 'group_campaigns_enabled';
UPDATE public.feature_flags SET enabled = true WHERE key = 'mock_payments_enabled';
```

**Never enable:**
- `provider_payments_enabled`
- `foreign_donations_enabled`
- `tax_benefit_enabled`

Record what you enabled:

| Flag | Temporarily Enabled? | Timestamp |
|------|---------------------|-----------|
| `event_payments_enabled` | *Yes/No* | |
| `group_campaigns_enabled` | *Yes/No* | |
| `mock_payments_enabled` | *Yes/No* | |

---

## Phase 1 — Test Accounts

For each account, record masked email and role.

| # | Role | Masked Email | Approval Status | Group Membership | Purpose |
|---|------|-------------|-----------------|------------------|---------|
| 1 | Visitor / anon | N/A | N/A | N/A | Route gating test |
| 2 | Approved student | *e.g., s***@demo.com* | Approved | *Group X* | Campaign tab gating |
| 3 | Approved alumni | *e.g., a***@demo.com* | Approved | *Group X* | Campaign tab gating |
| 4 | Group admin A | *e.g., ga***@demo.com* | Approved | *Group A* | Create draft, self-review block |
| 5 | Group admin B | *e.g., gb***@demo.com* | Approved | *Group B* | Cross-group BOLA test |
| 6 | Platform admin | *e.g., admin***@demo.com* | Approved | N/A | Review queue, verify payments |
| 7 | Super admin | *e.g., super***@demo.com* | Approved | N/A | Override behavior |
| 8 | Contributor / payer | *e.g., pay***@demo.com* | Approved | N/A | Submit contribution, self-verify block |

**Do not record passwords in this report.**

---

## Phase 2 — 14 Manual Browser Tests

### Result Format Legend

| Status | Meaning |
|--------|---------|
| PASS | Expected behavior observed |
| FAIL | Unexpected behavior observed |
| BLOCKED | Test could not be executed |
| SKIPPED | Intentionally skipped |

| Severity | Meaning |
|----------|---------|
| P0 | Security / data leak / wrong role access / payment risk |
| P1 | Core payment/campaign workflow broken |
| P2 | Demo-blocking UX or state issue |
| P3 | Minor UX / docs / config issue |
| P4 | Nice-to-have, do not fix in feature freeze |

---

### Test 1 — Visitor / Anon Cannot Access Admin Route

| Field | Value |
|-------|-------|
| Test ID | T01 |
| Persona | Visitor / anon |
| Masked email | N/A |
| Route | `/admin/campaigns` |
| Action | Open `/admin/campaigns` while logged out |
| Expected | Redirected to login or blocked with access denied message |
| Actual | *Fill in* |
| Screenshot path | *e.g., `evidence/T01_admin_route_blocked.png`* |
| Status | *PASS / FAIL / BLOCKED / SKIPPED* |
| Severity if failed | *P0 / P1 / P2 / P3 / P4* |
| Fix before demo? | *Yes / No* |
| Fix before enterprise? | *Yes / No* |

---

### Test 2 — Student Campaign Tab Gated

| Field | Value |
|-------|-------|
| Test ID | T02 |
| Persona | Approved student |
| Masked email | *Fill in* |
| Route | Group detail page |
| Action | Open group detail, check campaign tab / lock / disabled state |
| Expected | Campaign tab is locked, hidden, or shows upgrade/approval message |
| Actual | *Fill in* |
| Screenshot path | *Fill in* |
| Status | *PASS / FAIL / BLOCKED / SKIPPED* |
| Severity if failed | *P0 / P1 / P2 / P3 / P4* |
| Fix before demo? | *Yes / No* |
| Fix before enterprise? | *Yes / No* |

---

### Test 3 — Alumni Campaign Tab Gated

| Field | Value |
|-------|-------|
| Test ID | T03 |
| Persona | Approved alumni |
| Masked email | *Fill in* |
| Route | Group detail page |
| Action | Open group detail, check campaign tab / lock / disabled state |
| Expected | Campaign tab is locked, hidden, or shows upgrade/approval message |
| Actual | *Fill in* |
| Screenshot path | *Fill in* |
| Status | *PASS / FAIL / BLOCKED / SKIPPED* |
| Severity if failed | *P0 / P1 / P2 / P3 / P4* |
| Fix before demo? | *Yes / No* |
| Fix before enterprise? | *Yes / No* |

---

### Test 4 — Group Admin Can Create Draft Campaign

| Field | Value |
|-------|-------|
| Test ID | T04 |
| Persona | Group admin A |
| Masked email | *Fill in* |
| Route | Group detail → Campaigns tab |
| Action | Create a new draft campaign |
| Expected | Draft campaign created successfully, status = `draft` |
| Actual | *Fill in* |
| Campaign ID (if visible) | *Fill in* |
| Screenshot path | *Fill in* |
| Status | *PASS / FAIL / BLOCKED / SKIPPED* |
| Severity if failed | *P0 / P1 / P2 / P3 / P4* |
| Fix before demo? | *Yes / No* |
| Fix before enterprise? | *Yes / No* |

---

### Test 5 — Group Admin Self-Review Blocked

| Field | Value |
|-------|-------|
| Test ID | T05 |
| Persona | Group admin A |
| Masked email | *Fill in* |
| Route | Campaign detail or admin review UI |
| Action | Try to approve/reject own campaign (created in T04) |
| Expected | Blocked with user-friendly error (e.g., "Self-review is not permitted") |
| Actual | *Fill in* |
| Screenshot path | *Fill in* |

#### Audit Persistence Check (optional, via SQL Editor)

```sql
SELECT action_code, action_label, actor_id, entity_id, created_at
FROM public.activity_events
WHERE action_code LIKE 'self_%'
ORDER BY created_at DESC LIMIT 5;
```

| Audit row exists? | *Yes / No / Not checked* |
| action_code | *Fill in if found* |

| Status | *PASS / FAIL / BLOCKED / SKIPPED* |
| Severity if failed | *P0 / P1 / P2 / P3 / P4* |
| Fix before demo? | *Yes / No* |
| Fix before enterprise? | *Yes / No* |

---

### Test 6 — Group Admin Cannot Manage Other Group

| Field | Value |
|-------|-------|
| Test ID | T06 |
| Persona | Group admin A |
| Masked email | *Fill in* |
| Route | Group B detail / campaigns |
| Action | Try to access or manage Group B's campaign |
| Expected | Group B campaign not visible, or access denied |
| Actual | *Fill in* |
| Screenshot path | *Fill in* |
| Status | *PASS / FAIL / BLOCKED / SKIPPED* |
| Severity if failed | *P0 / P1 / P2 / P3 / P4* |
| Fix before demo? | *Yes / No* |
| Fix before enterprise? | *Yes / No* |

---

### Test 7 — Platform Admin Review Queue Loads

| Field | Value |
|-------|-------|
| Test ID | T07 |
| Persona | Platform admin |
| Masked email | *Fill in* |
| Route | `/admin/campaigns` |
| Action | Open admin campaign review queue |
| Expected | Queue loads with campaigns pending review |
| Actual | *Fill in* |
| Screenshot path | *Fill in* |
| Status | *PASS / FAIL / BLOCKED / SKIPPED* |
| Severity if failed | *P0 / P1 / P2 / P3 / P4* |
| Fix before demo? | *Yes / No* |
| Fix before enterprise? | *Yes / No* |

---

### Test 8 — Platform Admin Approve/Reject Campaign

| Field | Value |
|-------|-------|
| Test ID | T08 |
| Persona | Platform admin |
| Masked email | *Fill in* |
| Route | `/admin/campaigns` |
| Action | Approve or reject the test campaign (from T04) |
| Expected | Status updates correctly (active / rejected / paused) |
| Actual | *Fill in* |
| New status | *Fill in* |
| Screenshot path | *Fill in* |
| Status | *PASS / FAIL / BLOCKED / SKIPPED* |
| Severity if failed | *P0 / P1 / P2 / P3 / P4* |
| Fix before demo? | *Yes / No* |
| Fix before enterprise? | *Yes / No* |

---

### Test 9 — Super Admin Override Behavior

| Field | Value |
|-------|-------|
| Test ID | T09 |
| Persona | Super admin |
| Masked email | *Fill in* |
| Route | *Documented override route* |
| Action | Test documented super_admin override behavior |
| Expected | Allowed behavior matches design doc |
| Actual | *Fill in* |
| Screenshot path | *Fill in* |
| Status | *PASS / FAIL / BLOCKED / SKIPPED* |
| Severity if failed | *P0 / P1 / P2 / P3 / P4* |
| Fix before demo? | *Yes / No* |
| Fix before enterprise? | *Yes / No* |

---

### Test 10 — Alumni Submits Campaign Contribution

| Field | Value |
|-------|-------|
| Test ID | T10 |
| Persona | Contributor / alumni |
| Masked email | *Fill in* |
| Route | Active campaign detail |
| Action | Submit contribution using mock/manual demo flow |
| Expected | Pending contribution created, status = `pending` or `payment_submitted` |
| Actual | *Fill in* |
| Contribution ID (if visible) | *Fill in* |
| Screenshot path | *Fill in* |
| Status | *PASS / FAIL / BLOCKED / SKIPPED* |
| Severity if failed | *P0 / P1 / P2 / P3 / P4* |
| Fix before demo? | *Yes / No* |
| Fix before enterprise? | *Yes / No* |

---

### Test 11 — Contributor Cannot Self-Verify Contribution

| Field | Value |
|-------|-------|
| Test ID | T11 |
| Persona | Contributor / alumni |
| Masked email | *Fill in* |
| Route | Contribution detail / admin verification UI |
| Action | Try to verify own contribution (from T10) |
| Expected | Blocked safely with user-friendly error |
| Actual | *Fill in* |
| Screenshot path | *Fill in* |
| Status | *PASS / FAIL / BLOCKED / SKIPPED* |
| Severity if failed | *P0 / P1 / P2 / P3 / P4* |
| Fix before demo? | *Yes / No* |
| Fix before enterprise? | *Yes / No* |

---

### Test 12 — Admin Verifies Event Payment

| Field | Value |
|-------|-------|
| Test ID | T12 |
| Persona | Platform admin |
| Masked email | *Fill in* |
| Route | `/admin/payments` |
| Action | Verify and confirm a test event payment |
| Expected | Status updates correctly (`admin_verified` → `confirmed`) |
| Actual | *Fill in* |
| Screenshot path | *Fill in* |
| Status | *PASS / FAIL / BLOCKED / SKIPPED* |
| Severity if failed | *P0 / P1 / P2 / P3 / P4* |
| Fix before demo? | *Yes / No* |
| Fix before enterprise? | *Yes / No* |

---

### Test 13 — Payer Cannot Self-Verify Event Payment

| Field | Value |
|-------|-------|
| Test ID | T13 |
| Persona | Contributor / payer |
| Masked email | *Fill in* |
| Route | Payment detail / admin verification UI |
| Action | Try to verify own payment |
| Expected | Blocked safely with user-friendly error |
| Actual | *Fill in* |
| Screenshot path | *Fill in* |
| Status | *PASS / FAIL / BLOCKED / SKIPPED* |
| Severity if failed | *P0 / P1 / P2 / P3 / P4* |
| Fix before demo? | *Yes / No* |
| Fix before enterprise? | *Yes / No* |

---

### Test 14 — Cross-Role BOLA Test

| Field | Value |
|-------|-------|
| Test ID | T14 |
| Persona | Group admin A |
| Masked email | *Fill in* |
| Route | Group admin B campaign / queue |
| Action | Try to see or manage Group admin B's campaign data |
| Expected | Cannot see or manage unauthorized data |
| Actual | *Fill in* |
| Screenshot path | *Fill in* |
| Status | *PASS / FAIL / BLOCKED / SKIPPED* |
| Severity if failed | *P0 / P1 / P2 / P3 / P4* |
| Fix before demo? | *Yes / No* |
| Fix before enterprise? | *Yes / No* |

---

## Phase 3 — Summary Table

| Test ID | Scenario | Persona | Status | Severity | Fix Demo? | Fix Enterprise? |
|---------|----------|---------|--------|----------|-----------|-----------------|
| T01 | Visitor/anon admin route block | anon | | | | |
| T02 | Student campaign tab gated | student | | | | |
| T03 | Alumni campaign tab gated | alumni | | | | |
| T04 | Group admin create draft | group admin A | | | | |
| T05 | Group admin self-review blocked | group admin A | | | | |
| T06 | Cross-group protection | group admin A | | | | |
| T07 | Admin review queue loads | platform admin | | | | |
| T08 | Admin approve/reject campaign | platform admin | | | | |
| T09 | Super admin override | super_admin | | | | |
| T10 | Alumni submit contribution | contributor | | | | |
| T11 | Contributor self-verify blocked | contributor | | | | |
| T12 | Admin verifies event payment | platform admin | | | | |
| T13 | Payer self-verify blocked | payer | | | | |
| T14 | Cross-role BOLA | group admin A | | | | |

---

## Phase 4 — Final Safety Reset

After testing, execute this SQL to reset all flags:

```sql
UPDATE public.feature_flags SET enabled = false
WHERE key IN (
  'event_payments_enabled',
  'group_campaigns_enabled',
  'mock_payments_enabled',
  'provider_payments_enabled',
  'foreign_donations_enabled',
  'tax_benefit_enabled'
);

SELECT key, enabled FROM public.feature_flags
WHERE key LIKE '%payment%' OR key LIKE '%campaign%' OR key LIKE '%mock%' OR key LIKE '%provider%' OR key LIKE '%foreign%' OR key LIKE '%tax%';
```

| Check | Result |
|-------|--------|
| All 6 payment/campaign flags reset to false | *Yes / No* |
| No provider flag was enabled | *Yes / No* |
| No tax/FCRA/foreign flag was enabled | *Yes / No* |
| No real payment provider was used | *Yes / No* |
| No real payment was processed | *Yes / No* |
| Only safe demo data was created | *Yes / No* |
| Test data cleaned up (if desired) | *Yes / No / N/A* |

---

## Phase 5 — Screenshots & Evidence Index

| # | Filename | Description | Test ID |
|---|----------|-------------|---------|
| 1 | | | |
| 2 | | | |
| 3 | | | |
| 4 | | | |
| 5 | | | |
| ... | | | |

**Store screenshots in:** `docs/payments/evidence/manual_browser_uat_YYYYMMDD/` *(create if needed)*

---

## Phase 6 — Final Verdict

Select exactly one:

- [ ] `SINGLE_REMOTE_DEMO_MANUAL_BROWSER_UAT_PASS`
- [ ] `SINGLE_REMOTE_DEMO_MANUAL_BROWSER_UAT_PASS_WITH_NON_BLOCKING_GAPS`
- [ ] `SINGLE_REMOTE_DEMO_MANUAL_BROWSER_UAT_BLOCKED_TEST_ACCOUNTS`
- [ ] `SINGLE_REMOTE_DEMO_MANUAL_BROWSER_UAT_BLOCKED_ENV_CONFIG`
- [ ] `SINGLE_REMOTE_DEMO_MANUAL_BROWSER_UAT_FAIL_SECURITY`
- [ ] `SINGLE_REMOTE_DEMO_MANUAL_BROWSER_UAT_FAIL_FUNCTIONAL`

**Selected verdict:** *Fill in*

### Verdict Justification

*Fill in: What passed, what failed, what gaps remain, and why this verdict was chosen.*

---

## Sign-Off

- **Tester:** Ashwin / @FounderCEO
- **Date tested:** *Fill in*
- **Report filled by:** *Fill in*

---

*Generated with [Devin](https://cli.devin.ai/docs)*
*FADOS V4 — @QAEngineer + @SecurityAudit + @EvidenceScribe*
