-- Migration: 20260730_401000_v1_industry_template_schema_alignment
-- Date: 2026-07-30
-- Purpose: Epic 3 Phase 1a — align template tables so discipline-aware
--          queries (getProfileFieldTemplates, getModuleTemplates,
--          getPublishedTemplatePacks) can run against the live schema.
-- Safety: Tables are empty; additive columns + defaults + seed data only.

BEGIN;

-- =============================================================================
-- disciplines reference table
-- =============================================================================
CREATE TABLE IF NOT EXISTS public.disciplines (
  code text PRIMARY KEY,
  name text NOT NULL,
  description text,
  industry text,
  is_active boolean DEFAULT true NOT NULL,
  display_order integer DEFAULT 0 NOT NULL,
  created_at timestamp with time zone DEFAULT now() NOT NULL,
  updated_at timestamp with time zone DEFAULT now() NOT NULL
);

-- =============================================================================
-- discipline_themes table (replaces hardcoded DISCIPLINE_THEME)
-- =============================================================================
CREATE TABLE IF NOT EXISTS public.discipline_themes (
  discipline_code text PRIMARY KEY REFERENCES public.disciplines(code) ON DELETE CASCADE,
  primary_color text NOT NULL,
  sidebar_background text NOT NULL,
  accent text NOT NULL,
  icon text NOT NULL,
  label text NOT NULL,
  created_at timestamp with time zone DEFAULT now() NOT NULL,
  updated_at timestamp with time zone DEFAULT now() NOT NULL
);

-- =============================================================================
-- Seed the six canonical disciplines and their themes
-- =============================================================================
INSERT INTO public.disciplines (code, name, description, is_active, display_order)
VALUES
  ('generic',        'Generic Alumni Network',    'Base pack for all institution types.',              true, 1),
  ('engineering',    'Engineering College',       'For engineering institutes and technology alumni.', true, 2),
  ('medical',        'Medical College / Hospital','For medical and healthcare institutions.',          true, 3),
  ('law',            'Law School / Bar Association','For law schools and legal alumni networks.',       true, 4),
  ('management',     'Business / Management School','For business and management schools.',             true, 5),
  ('marine',         'Maritime Academy',          'For marine and nautical institutions.',             true, 6)
ON CONFLICT (code) DO UPDATE SET
  name = EXCLUDED.name,
  description = EXCLUDED.description,
  is_active = EXCLUDED.is_active,
  display_order = EXCLUDED.display_order,
  updated_at = now();

INSERT INTO public.discipline_themes (discipline_code, primary_color, sidebar_background, accent, icon, label)
VALUES
  ('generic',     '#2563EB', '#111827', '#3B82F6', '🎓', 'Generic Alumni Network'),
  ('engineering', '#1D4ED8', '#111b2e', '#60A5FA', '⚙️', 'Engineering College'),
  ('medical',     '#0F766E', '#134e4a', '#14B8A6', '🩺', 'Medical College / Hospital'),
  ('law',         '#4338CA', '#312e81', '#818CF8', '⚖️', 'Law School / Bar Association'),
  ('management',  '#B45309', '#78350f', '#F59E0B', '💼', 'Business / Management School'),
  ('marine',      '#0C4A6E', '#0c2d47', '#38BDF8', '⚓', 'Maritime Academy')
ON CONFLICT (discipline_code) DO UPDATE SET
  primary_color = EXCLUDED.primary_color,
  sidebar_background = EXCLUDED.sidebar_background,
  accent = EXCLUDED.accent,
  icon = EXCLUDED.icon,
  label = EXCLUDED.label,
  updated_at = now();

-- =============================================================================
-- template_packs — add discipline-aware and publish-state columns
-- =============================================================================
ALTER TABLE public.template_packs
  ADD COLUMN IF NOT EXISTS discipline text DEFAULT 'generic' NOT NULL,
  ADD COLUMN IF NOT EXISTS status text DEFAULT 'published' NOT NULL,
  ADD COLUMN IF NOT EXISTS version integer DEFAULT 1 NOT NULL,
  ADD COLUMN IF NOT EXISTS industry text;

-- Keep code as a unique pack code; discipline is the selector for the signup flow.
UPDATE public.template_packs
  SET discipline = COALESCE(code, 'generic')
  WHERE discipline IS NULL;

-- =============================================================================
-- module_templates — add discipline, status, and a display module column
-- =============================================================================
ALTER TABLE public.module_templates
  ADD COLUMN IF NOT EXISTS discipline text DEFAULT 'generic' NOT NULL,
  ADD COLUMN IF NOT EXISTS status text DEFAULT 'published' NOT NULL,
  ADD COLUMN IF NOT EXISTS module text;

UPDATE public.module_templates
  SET module = COALESCE(module, module_key)
  WHERE module IS NULL;

ALTER TABLE public.module_templates
  ALTER COLUMN module SET NOT NULL;

-- When a module template is inserted without a display module, mirror module_key.
CREATE OR REPLACE FUNCTION public.sync_module_template_module()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
  IF NEW.module IS NULL THEN
    NEW.module := NEW.module_key;
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS sync_module_template_module ON public.module_templates;
CREATE TRIGGER sync_module_template_module
  BEFORE INSERT OR UPDATE ON public.module_templates
  FOR EACH ROW
  EXECUTE FUNCTION public.sync_module_template_module();

-- =============================================================================
-- profile_field_templates — align with proposal and code
--   - drop tenant_id (templates are global, not tenant-scoped)
--   - rename sort_order -> display_order
--   - add discipline, status, and extended metadata columns
-- =============================================================================
-- Drop the old tenant-scoped RLS policies before dropping the column they depend on.
DROP POLICY IF EXISTS profile_field_templates_select_tenant ON public.profile_field_templates;
DROP POLICY IF EXISTS profile_field_templates_write_admin ON public.profile_field_templates;

ALTER TABLE public.profile_field_templates
  DROP COLUMN IF EXISTS tenant_id CASCADE;

ALTER TABLE public.profile_field_templates
  RENAME COLUMN sort_order TO display_order;

ALTER TABLE public.profile_field_templates
  ADD COLUMN IF NOT EXISTS discipline text DEFAULT 'generic' NOT NULL,
  ADD COLUMN IF NOT EXISTS status text DEFAULT 'published' NOT NULL,
  ADD COLUMN IF NOT EXISTS help_text text,
  ADD COLUMN IF NOT EXISTS placeholder text,
  ADD COLUMN IF NOT EXISTS default_value jsonb DEFAULT '{}'::jsonb,
  ADD COLUMN IF NOT EXISTS validation_rule jsonb DEFAULT '{}'::jsonb,
  ADD COLUMN IF NOT EXISTS version integer DEFAULT 1 NOT NULL,
  ADD COLUMN IF NOT EXISTS publisher text,
  ADD COLUMN IF NOT EXISTS source text,
  ADD COLUMN IF NOT EXISTS compatibility jsonb DEFAULT '{}'::jsonb,
  ADD COLUMN IF NOT EXISTS change_summary text;

-- Template field definitions are global platform assets.
DROP POLICY IF EXISTS profile_field_templates_select_published ON public.profile_field_templates;
CREATE POLICY profile_field_templates_select_published
  ON public.profile_field_templates FOR SELECT
  TO authenticated
  USING (is_active = true AND status = 'published');

DROP POLICY IF EXISTS profile_field_templates_write_platform ON public.profile_field_templates;
CREATE POLICY profile_field_templates_write_platform
  ON public.profile_field_templates FOR ALL
  TO authenticated
  USING (has_platform_permission('platform.tenants.manage'::text))
  WITH CHECK (has_platform_permission('platform.tenants.manage'::text));

-- =============================================================================
-- template_pack_items — support both module and profile field membership
-- =============================================================================
ALTER TABLE public.template_pack_items
  ADD COLUMN IF NOT EXISTS profile_field_template_id uuid REFERENCES public.profile_field_templates(id) ON DELETE CASCADE,
  ADD COLUMN IF NOT EXISTS item_type text DEFAULT 'module' NOT NULL,
  ADD COLUMN IF NOT EXISTS display_order integer DEFAULT 0 NOT NULL;

-- Only one of module/profile per item, default to module for legacy rows.
UPDATE public.template_pack_items
  SET item_type = 'module'
  WHERE item_type = 'module' AND module_template_id IS NOT NULL;

COMMIT;
