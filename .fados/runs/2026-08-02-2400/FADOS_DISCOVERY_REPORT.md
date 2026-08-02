# FADOS Discovery Report — P3 Billing & Usage RPCs (CIRCLE-1268 + CIRCLE-1269)

## Target
Build `get_tenant_invoices` + `get_tenant_usage` RPCs and wire to TenantPackageSettings UI.

## Current State

### Existing Billing Infrastructure
- `tenant_entitlements` table: tracks active packages + add-ons with billing_cycle, current_period_start/end, status
- `packages` table: package_key, display_name, price_monthly_cents, price_annual_cents, currency, package_type (base/addon)
- `package_features` table: maps packages to feature_catalog entries (is_included, is_addon)
- `feature_catalog` table: feature_key, module, display_name, flag_key
- `get_tenant_billing_package(tenant_id)` RPC: returns the active base package_id
- `change_tenant_package` RPC: changes package (already wired to UI)

### Existing Usage Infrastructure
- `ai_usage_logs` table: feature, action, status, input_tokens, output_tokens, model_used, tenant_id, user_id, created_at
- Sample data: 1,446 logs across 3 features (admin-narrative, generate-profile)
- No aggregation table or RPC exists

### What's Missing
1. **`get_tenant_invoices` RPC** — No invoice history table or RPC exists. tenant_entitlements has billing data but no invoice records.
2. **`get_tenant_usage` RPC** — No usage aggregation RPC exists. ai_usage_logs has raw data but no summary view.
3. **UI** — TenantPackageSettings.jsx shows current package + change modal but no invoice history or usage dashboard.

## Approach

### CIRCLE-1268: get_tenant_invoices RPC
Since no `invoices` table exists, we have two options:
- **Option A:** Create an `invoices` table (heavy — needs payment gateway integration)
- **Option B:** Synthesize invoice records from `tenant_entitlements` (light — derives billing history from entitlement changes)

**Recommendation: Option B** — Derive invoice-like records from tenant_entitlements. Each entitlement with billing_cycle + current_period_start/end represents a billing period. This gives tenants a view of their billing history without requiring a payment gateway.

RPC signature:
```sql
get_tenant_invoices(p_tenant_id uuid)
RETURNS TABLE (
  invoice_id text,
  package_key text,
  display_name text,
  billing_cycle text,
  period_start timestamptz,
  period_end timestamptz,
  amount_cents integer,
  currency text,
  status text,
  is_addon boolean,
  created_at timestamptz
)
```

### CIRCLE-1269: get_tenant_usage RPC
Aggregate `ai_usage_logs` by feature for the current tenant.

RPC signature:
```sql
get_tenant_usage(p_tenant_id uuid, p_period_days integer DEFAULT 30)
RETURNS TABLE (
  feature text,
  total_calls integer,
  successful_calls integer,
  failed_calls integer,
  total_input_tokens bigint,
  total_output_tokens bigint,
  last_used timestamptz
)
```

### UI Changes
Add two new sections to `TenantPackageSettings.jsx`:
1. **Billing History** section — table of invoices from `get_tenant_invoices`
2. **Usage Summary** section — table of AI usage from `get_tenant_usage`

## Risk Assessment
- **P0:** None
- **P1:** None (new RPCs are read-only, no data mutation)
- **P2:** None (UI additions are additive)
- **P3:** Invoice records are derived, not real payment records — must label clearly in UI

## Files to Change
1. **New migration:** `supabase/migrations/20260802_240000_create_billing_usage_rpcs.sql`
2. **UI:** `apps/web/src/components/Admin/TenantPackageSettings.jsx` — add Billing History + Usage sections
