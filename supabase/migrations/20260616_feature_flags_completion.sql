-- ============================================================================
-- Feature Flag Completion
-- Date: 2026-06-16
-- Scope: Add missing module flags referenced in App.js but absent from DB seeds.
-- DO NOT change existing flags; only insert missing ones with ON CONFLICT.
-- ============================================================================

BEGIN;

INSERT INTO public.feature_flags (key, enabled) VALUES
  -- Modules referenced in App.js route gating — were missing from seeds
  ('news_enabled', true),
  ('alumni_giving_enabled', true),
  ('support_assistant_enabled', false),   -- off by default; opt-in per deployment

  -- Tenant-aware feature management flags
  ('sso_enabled', false),                 -- requires Supabase Enterprise plan
  ('multi_tenant_enabled', false),        -- Phase 2: not yet active
  ('api_versioning_enabled', true),       -- API governance active

  -- Enterprise-only flags (default off, unlocked per tenant plan)
  ('white_label_enabled', false),
  ('saml_sso_enabled', false),
  ('scim_provisioning_enabled', false),
  ('advanced_analytics_enabled', false),
  ('data_export_enabled', false),         -- GDPR Art. 20 right to portability
  ('audit_siem_export_enabled', false),   -- SOC 2 SIEM integration
  ('ip_rate_limiting_enabled', true),     -- active after migration applied
  ('health_check_enabled', true)          -- health endpoint active

ON CONFLICT (key) DO NOTHING;

COMMIT;
