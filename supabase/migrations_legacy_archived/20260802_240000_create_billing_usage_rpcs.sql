-- 20260802_240000_create_billing_usage_rpcs.sql
-- CIRCLE-1268 + CIRCLE-1269: Billing history + Usage summary RPCs
-- Read-only RPCs for tenant-facing Package & Billing tab

-- =============================================================================
-- CIRCLE-1268: get_tenant_invoices
-- Derives billing history from tenant_entitlements (each entitlement = 1 period)
-- =============================================================================
CREATE OR REPLACE FUNCTION public.get_tenant_invoices(p_tenant_id uuid)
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
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
  SELECT
    'INV-' || UPPER(SUBSTRING(te.id::text, 1, 8)) AS invoice_id,
    p.package_key,
    p.display_name,
    te.billing_cycle,
    te.current_period_start,
    COALESCE(te.current_period_end, te.expires_at) AS period_end,
    CASE
      WHEN te.billing_cycle = 'annual' THEN p.price_annual_cents
      ELSE p.price_monthly_cents
    END AS amount_cents,
    COALESCE(p.currency, 'INR') AS currency,
    te.status,
    te.is_addon,
    te.created_at
  FROM public.tenant_entitlements te
  JOIN public.packages p ON p.id = te.package_id
  WHERE te.tenant_id = p_tenant_id
  ORDER BY te.created_at DESC;
$function$;

-- =============================================================================
-- CIRCLE-1269: get_tenant_usage
-- Aggregates AI usage logs by feature for the current tenant
-- =============================================================================
CREATE OR REPLACE FUNCTION public.get_tenant_usage(
  p_tenant_id uuid,
  p_period_days integer DEFAULT 30
)
RETURNS TABLE (
  feature text,
  total_calls bigint,
  successful_calls bigint,
  failed_calls bigint,
  total_input_tokens bigint,
  total_output_tokens bigint,
  last_used timestamptz
)
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
  SELECT
    aul.feature,
    COUNT(*)::bigint AS total_calls,
    COUNT(*) FILTER (WHERE aul.status = 'success')::bigint AS successful_calls,
    COUNT(*) FILTER (WHERE aul.status = 'error' OR aul.status = 'failed')::bigint AS failed_calls,
    COALESCE(SUM(aul.input_tokens), 0)::bigint AS total_input_tokens,
    COALESCE(SUM(aul.output_tokens), 0)::bigint AS total_output_tokens,
    MAX(aul.created_at) AS last_used
  FROM public.ai_usage_logs aul
  WHERE aul.tenant_id = p_tenant_id
    AND aul.created_at >= NOW() - (p_period_days || ' days')::interval
  GROUP BY aul.feature
  ORDER BY total_calls DESC;
$function$;

-- Grant anon EXECUTE (PostgREST schema cache requirement — security via auth.uid() in callers)
GRANT EXECUTE ON FUNCTION public.get_tenant_invoices(uuid) TO anon, authenticated;
GRANT EXECUTE ON FUNCTION public.get_tenant_usage(uuid, integer) TO anon, authenticated;

-- =============================================================================
-- RLS policies: tenant_entitlements already has RLS; ai_usage_logs needs tenant filter
-- The RPCs are SECURITY DEFINER so they bypass RLS, but we add explicit tenant_id
-- filters in the function bodies (already done above).
-- =============================================================================
