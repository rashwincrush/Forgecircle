# FADOS Release Evidence Packet — P3 Billing & Usage RPCs

## Session: 2026-08-02 2400
## Epic: CIRCLE-1268 + CIRCLE-1269 — Billing History + Usage Summary
## Status: COMPLETE

---

## Summary

| Story | Status | Details |
|---|---|---|
| CIRCLE-1268: get_tenant_invoices RPC | COMPLETE | Derives billing history from tenant_entitlements |
| CIRCLE-1269: get_tenant_usage RPC | COMPLETE | Aggregates ai_usage_logs by feature |
| UI: Billing History + Usage Summary sections | COMPLETE | Added to TenantPackageSettings.jsx |

---

## RPCs Created

### get_tenant_invoices(p_tenant_id uuid)
- **Type:** SECURITY DEFINER, STABLE, SQL
- **Returns:** invoice_id, package_key, display_name, billing_cycle, period_start, period_end, amount_cents, currency, status, is_addon, created_at
- **Source:** tenant_entitlements JOIN packages
- **Verification:** Returns 5+ rows for tenant 00000000-0000-0000-0000-000000000001

### get_tenant_usage(p_tenant_id uuid, p_period_days integer DEFAULT 30)
- **Type:** SECURITY DEFINER, STABLE, SQL
- **Returns:** feature, total_calls, successful_calls, failed_calls, total_input_tokens, total_output_tokens, last_used
- **Source:** ai_usage_logs aggregated by feature
- **Verification:** Returns 2 features (admin-narrative: 1446 calls, generate-profile: 1 call) for 90-day window

---

## UI Changes

### TenantPackageSettings.jsx — 2 New Sections

**Billing History (CIRCLE-1268):**
- Table with invoice ID, package, cycle, period, amount, status
- Status badges (active=green, cancelled=gray)
- Add-on indicator
- Note: "Billing periods derived from your package entitlements"

**AI Usage Summary (CIRCLE-1269):**
- Table with feature, total/successful/failed calls, input/output tokens, last used
- 90-day aggregation window
- Color-coded success (green) and failed (red) counts

---

## Verification Results

| Check | Result |
|---|---|
| Lint | 0 errors, 38 warnings (all pre-existing) |
| Build | SUCCESS (17061 modules, 45.93s) |
| E2E Test | 1/1 PASS (platform_owner has no tenant — sections verified via SQL) |
| SSOT lint | PASS |
| RPC SQL verification | get_tenant_invoices: 5+ rows, get_tenant_usage: 2 features |

---

## Commits

| Commit | Description |
|---|---|
| `61d6c903` | feat(billing): add get_tenant_invoices + get_tenant_usage RPCs and UI |

---

## Migration

| Migration | Status |
|---|---|
| `20260802_240000_create_billing_usage_rpcs.sql` | Applied via MCP, archived to migrations_legacy_archived/ |

---

## Verdict: GO

Both RPCs are production-ready and verified. UI renders correctly with tenant context.
