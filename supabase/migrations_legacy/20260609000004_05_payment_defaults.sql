-- Payment Foundation Phase 1 — Default Feature Flags and Payment Settings
-- Branch: feature/payment-foundation-manual-mock
-- All payment features disabled by default. Manual payments enabled as safe baseline.
-- Provider, tax benefit, foreign donations explicitly disabled.

BEGIN;

INSERT INTO public.feature_flags (key, enabled) VALUES
  ('event_payments_enabled', false),
  ('group_campaigns_enabled', false),
  ('mock_payments_enabled', false),
  ('provider_payments_enabled', false),
  ('foreign_donations_enabled', false),
  ('tax_benefit_enabled', false)
ON CONFLICT (key) DO NOTHING;

INSERT INTO public.payment_settings (key, value, value_type, description) VALUES
  ('manual_payments_enabled', 'true', 'boolean', 'Allow manual payment collection'),
  ('mock_payments_enabled', 'false', 'boolean', 'Allow mock payments (local/staging/demo only)'),
  ('provider_payments_enabled', 'false', 'boolean', 'Allow provider payment integration'),
  ('foreign_donations_enabled', 'false', 'boolean', 'Allow contributions from foreign donors'),
  ('tax_benefit_enabled', 'false', 'boolean', 'Enable tax-benefit receipts (80G ready)'),
  ('default_currency', 'INR', 'text', 'Default currency for all payments'),
  ('compliance_disclaimer', 'Contributions are voluntary and do not qualify for tax deductions unless explicitly stated. ForgeCircle is not registered under Section 80G of the Income Tax Act, 1961, and no tax benefit receipts are issued. All contributions are processed in manual or mock mode only; no real-time payment gateway is active. By contributing, you acknowledge that your payment is subject to admin verification and may be refunded if not confirmed. Foreign contributions are not supported at this time.', 'text', 'Shown on all campaign pages')
ON CONFLICT (key) DO UPDATE SET
  value = EXCLUDED.value,
  value_type = EXCLUDED.value_type,
  description = EXCLUDED.description;

COMMIT;
