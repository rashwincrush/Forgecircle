-- ============================================================================
-- SSO/SAML Provider Configuration
-- Stores per-tenant SSO configuration for SAML 2.0, OIDC, and LDAP
-- Supabase Auth handles the SAML handshake natively on Enterprise plan
-- This table stores application-level SSO metadata and routing
-- ============================================================================

BEGIN;

CREATE TABLE IF NOT EXISTS public.sso_provider_configs (
  id              uuid        PRIMARY KEY DEFAULT gen_random_uuid(),
  provider_name   text        NOT NULL,          -- e.g. 'okta', 'azure_ad', 'google_workspace'
  protocol        text        NOT NULL CHECK (protocol IN ('saml2', 'oidc', 'ldap')),
  domain_hint     text,                           -- e.g. 'university.edu' for auto-routing
  entity_id       text,                           -- SAML EntityID / OIDC client_id
  metadata_url    text,                           -- SAML metadata URL (for auto-discovery)
  enabled         boolean     NOT NULL DEFAULT false,
  config          jsonb       NOT NULL DEFAULT '{}', -- provider-specific settings
  created_at      timestamptz NOT NULL DEFAULT now(),
  updated_at      timestamptz NOT NULL DEFAULT now()
);

-- Index on domain hint for fast SSO routing lookups
CREATE INDEX IF NOT EXISTS idx_sso_provider_domain 
  ON public.sso_provider_configs(domain_hint) 
  WHERE domain_hint IS NOT NULL;

-- Only super_admin can manage SSO configs (critical security gate)
ALTER TABLE public.sso_provider_configs ENABLE ROW LEVEL SECURITY;

CREATE POLICY "sso_config_super_admin_only" ON public.sso_provider_configs
  FOR ALL USING (
    EXISTS (
      SELECT 1 FROM public.profiles 
      WHERE id = auth.uid() AND role = 'super_admin'
    )
  );

-- Updated_at trigger
CREATE OR REPLACE FUNCTION public.touch_sso_config_updated_at()
RETURNS TRIGGER LANGUAGE plpgsql AS $$
BEGIN NEW.updated_at = now(); RETURN NEW; END;
$$;

CREATE TRIGGER trg_sso_config_updated_at
  BEFORE UPDATE ON public.sso_provider_configs
  FOR EACH ROW EXECUTE FUNCTION public.touch_sso_config_updated_at();

-- Function: resolve SSO provider by email domain
CREATE OR REPLACE FUNCTION public.resolve_sso_provider(p_email text)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_domain text;
  v_config record;
BEGIN
  -- Extract domain from email
  v_domain := split_part(p_email, '@', 2);
  
  SELECT * INTO v_config
  FROM public.sso_provider_configs
  WHERE domain_hint = v_domain
    AND enabled = true
  LIMIT 1;
  
  IF NOT FOUND THEN
    RETURN jsonb_build_object('sso_required', false);
  END IF;
  
  RETURN jsonb_build_object(
    'sso_required', true,
    'provider', v_config.provider_name,
    'protocol', v_config.protocol,
    'entity_id', v_config.entity_id
  );
END;
$$;

GRANT EXECUTE ON FUNCTION public.resolve_sso_provider(text) TO anon, authenticated;

COMMIT;