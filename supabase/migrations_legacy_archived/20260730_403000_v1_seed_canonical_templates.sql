-- Migration: 20260730_403000_v1_seed_canonical_templates
-- Date: 2026-07-30
-- Purpose: Epic 3 Phase 2 — seed canonical disciplines, packs, module templates,
--          profile field templates, and pack items so apply_template_pack has data
--          to copy when an institution is created.
-- Safety: Re-runnable via ON CONFLICT; table locks on empty tables only.

BEGIN;

-- Ensure the canonical disciplines exist (created by 401000, idempotent here).
INSERT INTO public.disciplines (code, name, description, is_active, display_order)
VALUES
  ('generic',     'Generic Alumni Network',     'Base pack for all institution types.',              true, 1),
  ('engineering', 'Engineering College',        'For engineering institutes and technology alumni.', true, 2),
  ('medical',     'Medical College / Hospital', 'For medical and healthcare institutions.',          true, 3),
  ('law',         'Law School / Bar Association','For law schools and legal alumni networks.',       true, 4),
  ('management',  'Business / Management School','For business and management schools.',             true, 5),
  ('marine',      'Maritime Academy',           'For marine and nautical institutions.',             true, 6)
ON CONFLICT (code) DO UPDATE SET
  name = EXCLUDED.name,
  description = EXCLUDED.description,
  is_active = EXCLUDED.is_active,
  display_order = EXCLUDED.display_order,
  updated_at = now();

-- Ensure the canonical discipline themes exist.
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
-- Seed one published pack per discipline.
-- =============================================================================
INSERT INTO public.template_packs (code, name, description, discipline, status, version, is_public, is_active)
VALUES
  ('generic',     'Generic Alumni Network Pack',     'Core alumni modules and fields for any institution.',           'generic',     'published', 1, true, true),
  ('engineering', 'Engineering College Pack',        'Engineering-focused fields and popular alumni modules.',        'engineering', 'published', 1, true, true),
  ('medical',     'Medical College / Hospital Pack', 'Medical-specific profile fields and community modules.',        'medical',     'published', 1, true, true),
  ('law',         'Law School Pack',                 'Law-specific profile fields and professional modules.',         'law',         'published', 1, true, true),
  ('management',  'Business School Pack',            'Management-specific profile fields and networking modules.',    'management',  'published', 1, true, true),
  ('marine',      'Maritime Academy Pack',           'Maritime-specific profile fields and career modules.',          'marine',      'published', 1, true, true)
ON CONFLICT (code) DO UPDATE SET
  name = EXCLUDED.name,
  description = EXCLUDED.description,
  discipline = EXCLUDED.discipline,
  status = EXCLUDED.status,
  version = EXCLUDED.version,
  is_public = EXCLUDED.is_public,
  is_active = EXCLUDED.is_active,
  updated_at = now();

-- =============================================================================
-- Seed module templates for every active module_catalog entry.
-- Generic gets the canonical module_key as template_key; discipline copies are
-- keyed with a suffix so the unique template_key constraint is respected.
-- =============================================================================
INSERT INTO public.module_templates (
  module_key, template_key, name, description, config_schema, default_config,
  is_active, discipline, status, module
)
SELECT
  mc.module_key,
  mc.module_key,
  mc.display_name,
  mc.description,
  '{}'::jsonb,
  '{}'::jsonb,
  true,
  'generic',
  'published',
  mc.module_key
FROM public.module_catalog mc
WHERE mc.is_active = true
ON CONFLICT (template_key) DO UPDATE SET
  name = EXCLUDED.name,
  description = EXCLUDED.description,
  default_config = EXCLUDED.default_config,
  discipline = EXCLUDED.discipline,
  status = EXCLUDED.status,
  module = EXCLUDED.module,
  updated_at = now();

-- Copy the generic module template definitions into discipline-scoped variants.
INSERT INTO public.module_templates (
  module_key, template_key, name, description, config_schema, default_config,
  is_active, discipline, status, module
)
SELECT
  mt.module_key,
  mt.module_key || '_' || d.code,
  mt.name,
  mt.description,
  mt.config_schema,
  mt.default_config,
  true,
  d.code,
  'published',
  mt.module
FROM public.module_templates mt
CROSS JOIN public.disciplines d
WHERE mt.discipline = 'generic'
  AND d.code != 'generic'
  AND mt.is_active = true
ON CONFLICT (template_key) DO UPDATE SET
  name = EXCLUDED.name,
  description = EXCLUDED.description,
  default_config = EXCLUDED.default_config,
  discipline = EXCLUDED.discipline,
  status = EXCLUDED.status,
  module = EXCLUDED.module,
  updated_at = now();

-- =============================================================================
-- Seed the canonical set of generic profile field templates.
-- =============================================================================
WITH base_fields (field_key, label, field_type, is_required, placeholder, help_text, display_order, options, validation_rule) AS (
  VALUES
    ('full_name',       'Full Name',           'text',     true,  'e.g. Rahul Sharma',                'Your full name as you want it to appear.',                    1, '[]'::jsonb, '{"pattern":"^[\\p{L}\\s]+$"}'::jsonb),
    ('email',           'Email',               'email',    true,  'you@example.com',                  'Primary email address.',                                      2, '[]'::jsonb, '{}'::jsonb),
    ('phone',           'Phone Number',        'text',     false, '+91 98765 43210',                  'Mobile or landline number.',                                  3, '[]'::jsonb, '{}'::jsonb),
    ('graduation_year', 'Graduation Year',     'number',   false, '2018',                             'Year you graduated from the institution.',                    4, '[]'::jsonb, '{"min":1900,"max":2100}'::jsonb),
    ('degree',          'Degree',              'text',     false, 'e.g. B.Tech / MBBS / LLB',         'Highest or relevant degree.',                                 5, '[]'::jsonb, '{}'::jsonb),
    ('major',           'Major / Specialisation','text',    false, 'e.g. Computer Science',            'Primary area of study.',                                      6, '[]'::jsonb, '{}'::jsonb),
    ('location',        'Location',            'text',     false, 'Mumbai, India',                    'Current city or region.',                                     7, '[]'::jsonb, '{}'::jsonb),
    ('company',         'Current Company',     'text',     false, 'e.g. Google',                      'Organisation you currently work for.',                        8, '[]'::jsonb, '{}'::jsonb),
    ('job_title',       'Job Title',           'text',     false, 'e.g. Senior Software Engineer',    'Your current role.',                                          9, '[]'::jsonb, '{}'::jsonb),
    ('linkedin_url',    'LinkedIn URL',        'url',      false, 'https://linkedin.com/in/username', 'Link to your LinkedIn profile.',                             10, '[]'::jsonb, '{"pattern":"^https?://(www\\.)?linkedin\\.com/.*"}'::jsonb)
)
INSERT INTO public.profile_field_templates (
  field_key, label, field_type, is_required, placeholder, help_text,
  display_order, options, validation_rule, discipline, status
)
SELECT
  bf.field_key,
  bf.label,
  bf.field_type,
  bf.is_required,
  bf.placeholder,
  bf.help_text,
  bf.display_order,
  bf.options,
  bf.validation_rule,
  'generic',
  'published'
FROM base_fields bf
WHERE NOT EXISTS (
  SELECT 1 FROM public.profile_field_templates pft
  WHERE pft.field_key = bf.field_key AND pft.discipline = 'generic'
);

-- Copy the generic profile field templates into each discipline.
INSERT INTO public.profile_field_templates (
  field_key, label, field_type, is_required, placeholder, help_text,
  display_order, options, validation_rule, discipline, status
)
SELECT
  pft.field_key,
  pft.label,
  pft.field_type,
  pft.is_required,
  pft.placeholder,
  pft.help_text,
  pft.display_order,
  pft.options,
  pft.validation_rule,
  d.code,
  pft.status
FROM public.profile_field_templates pft
CROSS JOIN public.disciplines d
WHERE pft.discipline = 'generic'
  AND d.code != 'generic'
  AND NOT EXISTS (
    SELECT 1 FROM public.profile_field_templates existing
    WHERE existing.field_key = pft.field_key AND existing.discipline = d.code
  );

-- =============================================================================
-- Back-fill template_pack_items so every pack is a complete artifact.
-- Modules first, then profile fields.
-- =============================================================================
INSERT INTO public.template_pack_items (
  template_pack_id, module_template_id, item_type, display_order, is_active
)
SELECT
  tp.id,
  mt.id,
  'module',
  ROW_NUMBER() OVER (PARTITION BY tp.id ORDER BY mt.module),
  true
FROM public.template_packs tp
JOIN public.module_templates mt ON mt.discipline = tp.discipline AND mt.status = 'published' AND mt.is_active = true
WHERE NOT EXISTS (
  SELECT 1 FROM public.template_pack_items tpi
  WHERE tpi.template_pack_id = tp.id
    AND tpi.module_template_id = mt.id
    AND tpi.item_type = 'module'
);

-- Allow pack items to reference either a module or a profile field, not both.
ALTER TABLE public.template_pack_items
  ALTER COLUMN module_template_id DROP NOT NULL;

INSERT INTO public.template_pack_items (
  template_pack_id, profile_field_template_id, item_type, display_order, is_active
)
SELECT
  tp.id,
  pft.id,
  'field',
  100 + ROW_NUMBER() OVER (PARTITION BY tp.id ORDER BY pft.display_order),
  true
FROM public.template_packs tp
JOIN public.profile_field_templates pft ON pft.discipline = tp.discipline AND pft.status = 'published' AND pft.is_active = true
WHERE NOT EXISTS (
  SELECT 1 FROM public.template_pack_items tpi
  WHERE tpi.template_pack_id = tp.id
    AND tpi.profile_field_template_id = pft.id
    AND tpi.item_type = 'field'
);

COMMIT;
