-- Payment Foundation Phase 2A Follow-up
-- Branch: feature/payment-foundation-manual-mock
-- Adds get_feature_flags RPC for frontend UI gating.
-- This RPC is safe: it only returns boolean flags, no sensitive data.

BEGIN;

CREATE OR REPLACE FUNCTION public.get_feature_flags()
RETURNS TABLE(key text, enabled boolean)
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT ff.key, ff.enabled
  FROM public.feature_flags ff
  WHERE ff.key IN (
    'event_payments_enabled',
    'group_campaigns_enabled',
    'mock_payments_enabled',
    'provider_payments_enabled',
    'tax_benefit_enabled',
    'foreign_donations_enabled'
  );
$$;

-- Grant execute to authenticated users (and anon for public visibility of safe flags)
GRANT EXECUTE ON FUNCTION public.get_feature_flags() TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_feature_flags() TO anon;

COMMIT;
