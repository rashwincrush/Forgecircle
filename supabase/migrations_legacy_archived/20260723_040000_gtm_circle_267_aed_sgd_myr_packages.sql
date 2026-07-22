-- CIRCLE-267: Add AED, SGD, MYR packages for UAE, Singapore, and Malaysia markets
-- Pricing is locally appropriate (approximately equivalent to USD pricing)
-- Payment rail integration is deferred (DB packages only for now)

-- 1. Drop old unique constraint on package_key alone (prevents multi-currency)
ALTER TABLE public.packages DROP CONSTRAINT IF EXISTS packages_package_key_key;

-- 2. Add composite unique constraint on (package_key, currency)
DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'packages_package_key_currency_key' AND conrelid = 'public.packages'::regclass) THEN
    ALTER TABLE public.packages ADD CONSTRAINT packages_package_key_currency_key UNIQUE (package_key, currency);
  END IF;
END $$;

-- 3. Insert AED, SGD, MYR packages (5 tiers each)
-- AED (UAE): Growth 180/mo, Plus 33/mo, Employer Pro 180/mo
-- SGD (Singapore): Growth 69/mo, Plus 13/mo, Employer Pro 69/mo
-- MYR (Malaysia): Growth 219/mo, Plus 39/mo, Employer Pro 219/mo
INSERT INTO public.packages (package_key, display_name, description, tier_order, price_monthly_cents, price_annual_cents, currency, is_active, is_custom, metadata)
VALUES
  ('starter', 'Starter', 'Free tier for institutions up to 100 users', 0, 0, 0, 'AED', true, false, '{"max_users":100,"region":"uae"}'::jsonb),
  ('growth', 'Growth', 'For growing institutions up to 1000 users', 1, 18000, 180000, 'AED', true, false, '{"max_users":1000,"region":"uae"}'::jsonb),
  ('enterprise', 'Enterprise', 'Custom pricing for large institutions', 2, 0, 0, 'AED', true, true, '{"sso":true,"max_users":null,"custom_branding":true,"region":"uae"}'::jsonb),
  ('plus', 'Plus', 'Individual alumni premium', 10, 3300, 33000, 'AED', true, false, '{"is_individual":true,"region":"uae"}'::jsonb),
  ('employer_pro', 'Employer Pro', 'Premium for employers', 11, 18000, 180000, 'AED', true, false, '{"is_individual":true,"region":"uae"}'::jsonb),
  ('starter', 'Starter', 'Free tier for institutions up to 100 users', 0, 0, 0, 'SGD', true, false, '{"max_users":100,"region":"singapore"}'::jsonb),
  ('growth', 'Growth', 'For growing institutions up to 1000 users', 1, 6900, 69000, 'SGD', true, false, '{"max_users":1000,"region":"singapore"}'::jsonb),
  ('enterprise', 'Enterprise', 'Custom pricing for large institutions', 2, 0, 0, 'SGD', true, true, '{"sso":true,"max_users":null,"custom_branding":true,"region":"singapore"}'::jsonb),
  ('plus', 'Plus', 'Individual alumni premium', 10, 1300, 13000, 'SGD', true, false, '{"is_individual":true,"region":"singapore"}'::jsonb),
  ('employer_pro', 'Employer Pro', 'Premium for employers', 11, 6900, 69000, 'SGD', true, false, '{"is_individual":true,"region":"singapore"}'::jsonb),
  ('starter', 'Starter', 'Free tier for institutions up to 100 users', 0, 0, 0, 'MYR', true, false, '{"max_users":100,"region":"malaysia"}'::jsonb),
  ('growth', 'Growth', 'For growing institutions up to 1000 users', 1, 21900, 219000, 'MYR', true, false, '{"max_users":1000,"region":"malaysia"}'::jsonb),
  ('enterprise', 'Enterprise', 'Custom pricing for large institutions', 2, 0, 0, 'MYR', true, true, '{"sso":true,"max_users":null,"custom_branding":true,"region":"malaysia"}'::jsonb),
  ('plus', 'Plus', 'Individual alumni premium', 10, 3900, 39000, 'MYR', true, false, '{"is_individual":true,"region":"malaysia"}'::jsonb),
  ('employer_pro', 'Employer Pro', 'Premium for employers', 11, 21900, 219000, 'MYR', true, false, '{"is_individual":true,"region":"malaysia"}'::jsonb)
ON CONFLICT (package_key, currency) DO UPDATE SET
  display_name = EXCLUDED.display_name,
  description = EXCLUDED.description,
  tier_order = EXCLUDED.tier_order,
  price_monthly_cents = EXCLUDED.price_monthly_cents,
  price_annual_cents = EXCLUDED.price_annual_cents,
  is_active = EXCLUDED.is_active,
  is_custom = EXCLUDED.is_custom,
  metadata = EXCLUDED.metadata,
  updated_at = now();
