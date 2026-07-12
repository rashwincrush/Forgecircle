-- ============================================================================
-- Phase 3: Level 1 Tenant Customization (Config-Only)
--
-- Adds a structured tenant_customizations table for safe, config-only
-- customizations that don't require code changes per tenant:
--   - branding (primary/secondary colors, logo URL, favicon)
--   - nav_labels (rename sidebar items)
--   - dashboard_layout (reorder/hide widgets)
--   - email_template (subject/body overrides)
--   - report_template (header/footer/branding)
--
-- This is intentionally NOT an extension/plugin system (that's Phase 7+).
-- All values are JSONB so the schema stays simple while the app layer
-- defines the expected shape for each customization_type.
--
-- RLS:
--   - tenant members can read their own tenant's customizations
--   - admins can read all tenant customizations
--   - admin/super_admin/service_role can write
-- ============================================================================

-- ─── tenant_customizations table ────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS public.tenant_customizations (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  tenant_id uuid NOT NULL REFERENCES public.tenants (id) ON DELETE CASCADE,
  customization_type text NOT NULL
    CHECK (customization_type IN ('branding', 'nav_labels', 'dashboard_layout', 'email_template', 'report_template')),
  key text NOT NULL,
  value jsonb NOT NULL DEFAULT '{}'::jsonb,
  is_active boolean NOT NULL DEFAULT true,
  metadata jsonb NOT NULL DEFAULT '{}'::jsonb,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (tenant_id, customization_type, key)
);

-- Indexes
CREATE INDEX IF NOT EXISTS idx_tenant_customizations_tenant_id ON public.tenant_customizations (tenant_id);
CREATE INDEX IF NOT EXISTS idx_tenant_customizations_type_key ON public.tenant_customizations (customization_type, key);

-- ─── updated_at trigger ─────────────────────────────────────────────────────
CREATE OR REPLACE FUNCTION public.trg_tenant_customizations_updated_at()
RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN NEW.updated_at = now(); RETURN NEW; END; $$;

DROP TRIGGER IF EXISTS trg_tenant_customizations_updated_at ON public.tenant_customizations;
CREATE TRIGGER trg_tenant_customizations_updated_at
  BEFORE UPDATE ON public.tenant_customizations
  FOR EACH ROW EXECUTE FUNCTION public.trg_tenant_customizations_updated_at();

-- ─── RLS ────────────────────────────────────────────────────────────────────
ALTER TABLE public.tenant_customizations ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "tenant_customizations_select_own_or_admin" ON public.tenant_customizations;
CREATE POLICY "tenant_customizations_select_own_or_admin"
  ON public.tenant_customizations FOR SELECT
  TO authenticated
  USING (
    tenant_id = public.current_tenant_id()
    OR public.is_tenant_admin()
  );

DROP POLICY IF EXISTS "tenant_customizations_write_admin" ON public.tenant_customizations;
CREATE POLICY "tenant_customizations_write_admin"
  ON public.tenant_customizations FOR ALL
  TO authenticated
  USING (public.is_admin_or_super_admin_or_service())
  WITH CHECK (public.is_admin_or_super_admin_or_service());

-- ─── Helper: get_tenant_customization() ─────────────────────────────────────
-- Returns a single customization value for the current tenant, or fallback
-- if it doesn't exist. Safe default is NULL so callers can decide fallback.
CREATE OR REPLACE FUNCTION public.get_tenant_customization(
  p_type text,
  p_key text,
  p_default jsonb DEFAULT NULL
)
RETURNS jsonb
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path TO 'public'
AS $$
DECLARE
  v_tenant_id uuid;
  v_value jsonb;
BEGIN
  v_tenant_id := public.current_tenant_id();
  IF v_tenant_id IS NULL THEN
    RETURN p_default;
  END IF;

  SELECT value INTO v_value
  FROM public.tenant_customizations
  WHERE tenant_id = v_tenant_id
    AND customization_type = p_type
    AND key = p_key
    AND is_active = true;

  RETURN COALESCE(v_value, p_default);
END;
$$;

COMMENT ON FUNCTION public.get_tenant_customization IS
  'Fetch a single tenant customization for the current tenant. Returns p_default if not found or no tenant context.';

-- ─── Seed: default tenant branding ──────────────────────────────────────────
INSERT INTO public.tenant_customizations (tenant_id, customization_type, key, value)
VALUES
  ('00000000-0000-0000-0000-000000000001'::uuid, 'branding', 'primary_color', '{"value": "#0D9488"}'::jsonb),
  ('00000000-0000-0000-0000-000000000001'::uuid, 'branding', 'sidebar_background', '{"value": "#111b2e"}'::jsonb)
ON CONFLICT (tenant_id, customization_type, key) DO UPDATE SET
  value = EXCLUDED.value,
  updated_at = now();

-- ─── Comments ───────────────────────────────────────────────────────────────
COMMENT ON TABLE public.tenant_customizations IS
  'Level 1 tenant customizations (config-only: branding, nav labels, dashboard layout, email/report templates). RLS scoped by current_tenant_id().';
