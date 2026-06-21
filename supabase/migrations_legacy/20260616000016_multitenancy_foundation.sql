-- ============================================================================
-- Multi-Tenancy Foundation
-- Phase 1: Tenant configuration + feature flag scoping per tenant
-- Current deployment: single-tenant (tenant_id = default)
-- Future: multi-tenant with row-based isolation
-- ============================================================================

BEGIN;

-- Core tenant registry
CREATE TABLE IF NOT EXISTS public.tenants (
  id              uuid        PRIMARY KEY DEFAULT gen_random_uuid(),
  slug            text        NOT NULL UNIQUE,         -- e.g. 'mit', 'harvard', 'stanford'
  name            text        NOT NULL,                -- "MIT Alumni Network"
  domain          text        UNIQUE,                  -- 'alumni.mit.edu'
  logo_url        text,
  primary_color   text        DEFAULT '#2563EB',       -- brand color hex
  plan            text        NOT NULL DEFAULT 'starter' 
                              CHECK (plan IN ('starter', 'growth', 'enterprise')),
  is_active       boolean     NOT NULL DEFAULT true,
  settings        jsonb       NOT NULL DEFAULT '{}',   -- tenant-level overrides
  created_at      timestamptz NOT NULL DEFAULT now(),
  updated_at      timestamptz NOT NULL DEFAULT now()
);

-- Seed the default/current tenant
INSERT INTO public.tenants (id, slug, name, plan, is_active)
VALUES (
  '00000000-0000-0000-0000-000000000001',
  'default',
  'Alumni Network',
  'starter',
  true
) ON CONFLICT (slug) DO NOTHING;

-- Per-tenant feature flag overrides
-- Allows tenant A to have 'mentorship_enabled=true' while tenant B has it false
CREATE TABLE IF NOT EXISTS public.tenant_feature_flags (
  id          uuid        PRIMARY KEY DEFAULT gen_random_uuid(),
  tenant_id   uuid        NOT NULL REFERENCES public.tenants(id) ON DELETE CASCADE,
  flag_key    text        NOT NULL,
  enabled     boolean     NOT NULL DEFAULT false,
  overrides_global boolean NOT NULL DEFAULT true,
  created_at  timestamptz NOT NULL DEFAULT now(),
  UNIQUE (tenant_id, flag_key)
);

-- Index for fast tenant flag lookups
CREATE INDEX IF NOT EXISTS idx_tenant_flags_tenant 
  ON public.tenant_feature_flags(tenant_id, flag_key);

-- Tenant membership (which users belong to which tenant)
-- In single-tenant mode, all users belong to the default tenant
CREATE TABLE IF NOT EXISTS public.tenant_memberships (
  id          uuid        PRIMARY KEY DEFAULT gen_random_uuid(),
  tenant_id   uuid        NOT NULL REFERENCES public.tenants(id) ON DELETE CASCADE,
  user_id     uuid        NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  joined_at   timestamptz NOT NULL DEFAULT now(),
  UNIQUE (tenant_id, user_id)
);

-- Index for fast membership lookups
CREATE INDEX IF NOT EXISTS idx_tenant_memberships_user 
  ON public.tenant_memberships(user_id);
CREATE INDEX IF NOT EXISTS idx_tenant_memberships_tenant 
  ON public.tenant_memberships(tenant_id);

-- RLS: tenants visible to all authenticated users (public info)
ALTER TABLE public.tenants ENABLE ROW LEVEL SECURITY;
CREATE POLICY "tenants_read_all" ON public.tenants
  FOR SELECT USING (is_active = true);
CREATE POLICY "tenants_admin_write" ON public.tenants
  FOR ALL USING (
    EXISTS (SELECT 1 FROM public.profiles WHERE id = auth.uid() AND role = 'super_admin')
  );

-- RLS: tenant feature flags (admin only)
ALTER TABLE public.tenant_feature_flags ENABLE ROW LEVEL SECURITY;
CREATE POLICY "tenant_flags_read_authenticated" ON public.tenant_feature_flags
  FOR SELECT USING (auth.uid() IS NOT NULL);
CREATE POLICY "tenant_flags_admin_write" ON public.tenant_feature_flags
  FOR ALL USING (
    EXISTS (SELECT 1 FROM public.profiles WHERE id = auth.uid() AND role IN ('admin', 'super_admin'))
  );

-- RLS: tenant memberships
ALTER TABLE public.tenant_memberships ENABLE ROW LEVEL SECURITY;
CREATE POLICY "tenant_memberships_own_read" ON public.tenant_memberships
  FOR SELECT USING (user_id = auth.uid());
CREATE POLICY "tenant_memberships_admin_all" ON public.tenant_memberships
  FOR ALL USING (
    EXISTS (SELECT 1 FROM public.profiles WHERE id = auth.uid() AND role IN ('admin', 'super_admin'))
  );

-- Function: get effective feature flags for current tenant
-- Merges global flags with tenant overrides
CREATE OR REPLACE FUNCTION public.get_tenant_feature_flags(p_tenant_id uuid DEFAULT '00000000-0000-0000-0000-000000000001')
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_global  jsonb;
  v_tenant  jsonb;
BEGIN
  -- Get global flags
  SELECT jsonb_object_agg(key, enabled) INTO v_global
  FROM public.feature_flags;
  
  -- Get tenant-level overrides
  SELECT jsonb_object_agg(flag_key, enabled) INTO v_tenant
  FROM public.tenant_feature_flags
  WHERE tenant_id = p_tenant_id
    AND overrides_global = true;
  
  -- Merge: tenant overrides take precedence
  RETURN COALESCE(v_global, '{}'::jsonb) || COALESCE(v_tenant, '{}'::jsonb);
END;
$$;

GRANT EXECUTE ON FUNCTION public.get_tenant_feature_flags(uuid) TO anon, authenticated;

-- Updated_at triggers
CREATE OR REPLACE FUNCTION public.touch_tenants_updated_at()
RETURNS TRIGGER LANGUAGE plpgsql AS $$
BEGIN NEW.updated_at = now(); RETURN NEW; END;
$$;

CREATE TRIGGER trg_tenants_updated_at
  BEFORE UPDATE ON public.tenants
  FOR EACH ROW EXECUTE FUNCTION public.touch_tenants_updated_at();

COMMIT;
