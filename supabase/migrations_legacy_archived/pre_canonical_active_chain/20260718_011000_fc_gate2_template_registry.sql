-- ============================================================================
-- Gate 2: Governed Template Registry + Discipline Template Packs
-- ============================================================================
-- Scope:
--   - Create `profile_field_templates` and `module_templates` tables with
--     versioning, status, source, publisher, compatibility, and change summary.
--   - Create `template_packs` and `template_pack_items` to group templates by
--     discipline (engineering, medical, law, management, marine, generic).
--   - Seed six starter discipline packs. The generic pack is published; the
--     discipline-specific packs are seeded as drafts so Ashwin can review and
--     publish them without blocking the Gate 2 foundation.
--   - Enable RLS and set policies so any authenticated user can read published,
--     active templates, while only admin/super_admin can create/update/delete.
--
-- Safety:
--   - `multi_tenant_enabled` remains false; these tables are global/registry
--     tables, not tenant-scoped. Tenant selection happens at application layer.
-- ============================================================================

-- ─── 1. Governance status type ─────────────────────────────────────────────
-- Using a CHECK constraint instead of an enum so values can evolve without
-- an ALTER TYPE migration later.

-- ─── 2. profile_field_templates ─────────────────────────────────────────────

CREATE TABLE IF NOT EXISTS public.profile_field_templates (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  template_key text NOT NULL UNIQUE,
  discipline text NOT NULL,
  field_key text NOT NULL,
  field_type text NOT NULL CHECK (field_type IN ('text','number','date','select','multiselect','boolean','textarea','url','email','phone','jsonb')),
  label text NOT NULL,
  placeholder text,
  help_text text,
  default_value jsonb NOT NULL DEFAULT '{}'::jsonb,
  is_required boolean NOT NULL DEFAULT false,
  validation_rule jsonb NOT NULL DEFAULT '{}'::jsonb,
  display_order integer NOT NULL DEFAULT 0,
  is_active boolean NOT NULL DEFAULT true,
  version integer NOT NULL DEFAULT 1,
  status text NOT NULL DEFAULT 'draft' CHECK (status IN ('draft','published','deprecated')),
  source text,
  publisher text,
  compatibility jsonb NOT NULL DEFAULT '[]'::jsonb,
  change_summary text,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  updated_at timestamp with time zone NOT NULL DEFAULT now(),
  UNIQUE (discipline, field_key)
);

-- ─── 3. module_templates ────────────────────────────────────────────────────

CREATE TABLE IF NOT EXISTS public.module_templates (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  template_key text NOT NULL UNIQUE,
  discipline text NOT NULL,
  module text NOT NULL,
  config jsonb NOT NULL DEFAULT '{}'::jsonb,
  is_active boolean NOT NULL DEFAULT true,
  version integer NOT NULL DEFAULT 1,
  status text NOT NULL DEFAULT 'draft' CHECK (status IN ('draft','published','deprecated')),
  source text,
  publisher text,
  compatibility jsonb NOT NULL DEFAULT '[]'::jsonb,
  change_summary text,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  updated_at timestamp with time zone NOT NULL DEFAULT now(),
  UNIQUE (discipline, module)
);

-- ─── 4. template_packs ─────────────────────────────────────────────────────

CREATE TABLE IF NOT EXISTS public.template_packs (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  pack_key text NOT NULL UNIQUE,
  discipline text NOT NULL UNIQUE,
  display_name text NOT NULL,
  description text,
  is_active boolean NOT NULL DEFAULT true,
  version integer NOT NULL DEFAULT 1,
  status text NOT NULL DEFAULT 'draft' CHECK (status IN ('draft','published','deprecated')),
  source text,
  publisher text,
  compatibility jsonb NOT NULL DEFAULT '[]'::jsonb,
  change_summary text,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  updated_at timestamp with time zone NOT NULL DEFAULT now()
);

-- ─── 5. template_pack_items ─────────────────────────────────────────────────

CREATE TABLE IF NOT EXISTS public.template_pack_items (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  pack_id uuid NOT NULL REFERENCES public.template_packs(id) ON DELETE CASCADE,
  item_type text NOT NULL CHECK (item_type IN ('profile_field_template','module_template')),
  item_id uuid NOT NULL,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  UNIQUE (pack_id, item_type, item_id)
);

-- ─── 6. Indexes ─────────────────────────────────────────────────────────────

CREATE INDEX IF NOT EXISTS idx_profile_field_templates_discipline
  ON public.profile_field_templates (discipline);
CREATE INDEX IF NOT EXISTS idx_profile_field_templates_status
  ON public.profile_field_templates (status);
CREATE INDEX IF NOT EXISTS idx_module_templates_discipline
  ON public.module_templates (discipline);
CREATE INDEX IF NOT EXISTS idx_module_templates_status
  ON public.module_templates (status);
CREATE INDEX IF NOT EXISTS idx_template_pack_items_pack_id
  ON public.template_pack_items (pack_id);
CREATE INDEX IF NOT EXISTS idx_template_pack_items_item
  ON public.template_pack_items (item_type, item_id);

-- ─── 7. RLS ─────────────────────────────────────────────────────────────────

ALTER TABLE public.profile_field_templates ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.module_templates ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.template_packs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.template_pack_items ENABLE ROW LEVEL SECURITY;

-- All four tables share the same governance model:
--   - SELECT: published + active rows are visible to all authenticated users.
--   - ALL writes (INSERT/UPDATE/DELETE): admin/super_admin only.
-- is_admin_like() is the existing global admin check used across the app.

DROP POLICY IF EXISTS "profile_field_templates_governed" ON public.profile_field_templates;
CREATE POLICY "profile_field_templates_governed"
  ON public.profile_field_templates
  AS RESTRICTIVE
  FOR ALL
  TO authenticated
  USING (
    (status = 'published' AND is_active = true)
    OR public.is_admin_like(auth.uid()::uuid)
  )
  WITH CHECK (
    public.is_admin_like(auth.uid()::uuid)
  );

DROP POLICY IF EXISTS "module_templates_governed" ON public.module_templates;
CREATE POLICY "module_templates_governed"
  ON public.module_templates
  AS RESTRICTIVE
  FOR ALL
  TO authenticated
  USING (
    (status = 'published' AND is_active = true)
    OR public.is_admin_like(auth.uid()::uuid)
  )
  WITH CHECK (
    public.is_admin_like(auth.uid()::uuid)
  );

DROP POLICY IF EXISTS "template_packs_governed" ON public.template_packs;
CREATE POLICY "template_packs_governed"
  ON public.template_packs
  AS RESTRICTIVE
  FOR ALL
  TO authenticated
  USING (
    (status = 'published' AND is_active = true)
    OR public.is_admin_like(auth.uid()::uuid)
  )
  WITH CHECK (
    public.is_admin_like(auth.uid()::uuid)
  );

DROP POLICY IF EXISTS "template_pack_items_governed" ON public.template_pack_items;
CREATE POLICY "template_pack_items_governed"
  ON public.template_pack_items
  AS RESTRICTIVE
  FOR ALL
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM public.template_packs tp
      WHERE tp.id = template_pack_items.pack_id
        AND tp.status = 'published'
        AND tp.is_active = true
    )
    OR public.is_admin_like()
  )
  WITH CHECK (
    public.is_admin_like()
  );

-- ─── 8. Privileges ──────────────────────────────────────────────────────────
-- RLS is the row-level guard; table-level write grants are required for the
-- policy to enforce writes. All non-admins are blocked by WITH CHECK.

GRANT SELECT, INSERT, UPDATE, DELETE ON public.profile_field_templates TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.module_templates TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.template_packs TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.template_pack_items TO authenticated;

GRANT ALL ON public.profile_field_templates TO service_role;
GRANT ALL ON public.module_templates TO service_role;
GRANT ALL ON public.template_packs TO service_role;
GRANT ALL ON public.template_pack_items TO service_role;

-- ─── 9. Seed generic discipline pack (published) ────────────────────────────

INSERT INTO public.template_packs (pack_key, discipline, display_name, description, status, version, publisher, change_summary)
VALUES (
  'generic-alumni',
  'generic',
  'Generic Alumni Network',
  'Default pack for a general alumni/student/employer community.',
  'published',
  1,
  'ForgeCircle',
  'Initial generic pack seed'
)
ON CONFLICT (pack_key) DO NOTHING;

-- Generic profile fields
INSERT INTO public.profile_field_templates
  (template_key, discipline, field_key, field_type, label, placeholder, help_text, is_required, display_order, status, version, publisher, change_summary)
VALUES
  ('generic-full-name', 'generic', 'full_name', 'text', 'Full Name', 'John Doe', 'Your full name as you want it to appear.', true, 10, 'published', 1, 'ForgeCircle', 'Initial field'),
  ('generic-email', 'generic', 'email', 'email', 'Email', 'you@example.com', 'Primary email address.', true, 20, 'published', 1, 'ForgeCircle', 'Initial field'),
  ('generic-graduation-year', 'generic', 'graduation_year', 'number', 'Graduation Year', '2020', 'Year of graduation.', false, 30, 'published', 1, 'ForgeCircle', 'Initial field'),
  ('generic-degree', 'generic', 'degree', 'text', 'Degree', 'B.Tech', 'Degree earned.', false, 40, 'published', 1, 'ForgeCircle', 'Initial field'),
  ('generic-major', 'generic', 'major', 'text', 'Major / Specialization', 'Computer Science', 'Major or specialization.', false, 50, 'published', 1, 'ForgeCircle', 'Initial field'),
  ('generic-phone', 'generic', 'phone', 'phone', 'Phone', '+91 98765 43210', 'Contact phone number.', false, 60, 'published', 1, 'ForgeCircle', 'Initial field'),
  ('generic-location', 'generic', 'location', 'text', 'Location', 'Mumbai, India', 'Current city or country.', false, 70, 'published', 1, 'ForgeCircle', 'Initial field'),
  ('generic-bio', 'generic', 'bio', 'textarea', 'Bio', 'Tell us about yourself...', 'Short biography.', false, 80, 'published', 1, 'ForgeCircle', 'Initial field'),
  ('generic-linkedin', 'generic', 'linkedin_url', 'url', 'LinkedIn', 'https://linkedin.com/in/you', 'LinkedIn profile URL.', false, 90, 'published', 1, 'ForgeCircle', 'Initial field'),
  ('generic-website', 'generic', 'website_url', 'url', 'Website', 'https://yourwebsite.com', 'Personal or portfolio website.', false, 100, 'published', 1, 'ForgeCircle', 'Initial field')
ON CONFLICT (template_key) DO NOTHING;

-- Generic module config
INSERT INTO public.module_templates
  (template_key, discipline, module, config, status, version, publisher, change_summary)
VALUES
  ('generic-mod-directory', 'generic', 'directory', '{"enabled": true, "default_view": "grid", "show_bookmarks": true}', 'published', 1, 'ForgeCircle', 'Initial module config'),
  ('generic-mod-jobs', 'generic', 'jobs', '{"enabled": true, "sources": ["campus","employer","alumni"], "allow_saved_jobs": true}', 'published', 1, 'ForgeCircle', 'Initial module config'),
  ('generic-mod-events', 'generic', 'events', '{"enabled": true, "rsvp_required": true, "allow_guests": false}', 'published', 1, 'ForgeCircle', 'Initial module config'),
  ('generic-mod-mentorship', 'generic', 'mentorship', '{"enabled": true, "request_flow": "request_then_approve"}', 'published', 1, 'ForgeCircle', 'Initial module config'),
  ('generic-mod-groups', 'generic', 'groups', '{"enabled": true, "allow_public_groups": false}', 'published', 1, 'ForgeCircle', 'Initial module config'),
  ('generic-mod-news', 'generic', 'news', '{"enabled": true, "allow_comments": true}', 'published', 1, 'ForgeCircle', 'Initial module config')
ON CONFLICT (template_key) DO NOTHING;

-- Link generic pack to its items
DO $$
DECLARE
  v_pack_id uuid;
BEGIN
  SELECT id INTO v_pack_id FROM public.template_packs WHERE pack_key = 'generic-alumni';
  IF v_pack_id IS NULL THEN
    RAISE NOTICE 'Generic pack not found; skipping item linkage.';
    RETURN;
  END IF;

  INSERT INTO public.template_pack_items (pack_id, item_type, item_id)
  SELECT v_pack_id, 'profile_field_template', id
  FROM public.profile_field_templates
  WHERE discipline = 'generic'
  ON CONFLICT (pack_id, item_type, item_id) DO NOTHING;

  INSERT INTO public.template_pack_items (pack_id, item_type, item_id)
  SELECT v_pack_id, 'module_template', id
  FROM public.module_templates
  WHERE discipline = 'generic'
  ON CONFLICT (pack_id, item_type, item_id) DO NOTHING;
END $$;

-- ─── 10. Seed draft discipline packs ────────────────────────────────────────
-- These are intentionally light so Ashwin can curate them before publishing.

INSERT INTO public.template_packs (pack_key, discipline, display_name, description, status, version, publisher, change_summary)
VALUES
  ('engineering-alumni', 'engineering', 'Engineering Alumni Network', 'Pack for engineering colleges.', 'draft', 1, 'ForgeCircle', 'Initial draft'),
  ('medical-alumni', 'medical', 'Medical Alumni Network', 'Pack for medical colleges and hospitals.', 'draft', 1, 'ForgeCircle', 'Initial draft'),
  ('law-alumni', 'law', 'Law Alumni Network', 'Pack for law schools and bar associations.', 'draft', 1, 'ForgeCircle', 'Initial draft'),
  ('management-alumni', 'management', 'Management Alumni Network', 'Pack for B-schools and management institutes.', 'draft', 1, 'ForgeCircle', 'Initial draft'),
  ('marine-alumni', 'marine', 'Marine Alumni Network', 'Pack for maritime academies.', 'draft', 1, 'ForgeCircle', 'Initial draft')
ON CONFLICT (pack_key) DO NOTHING;

-- Engineering profile fields and module config
INSERT INTO public.profile_field_templates
  (template_key, discipline, field_key, field_type, label, placeholder, help_text, is_required, display_order, status, version, publisher, change_summary)
VALUES
  ('eng-skills', 'engineering', 'skills', 'multiselect', 'Technical Skills', 'React, Node.js, Python', 'Comma-separated or selected skills.', false, 110, 'draft', 1, 'ForgeCircle', 'Initial draft'),
  ('eng-github', 'engineering', 'github_url', 'url', 'GitHub', 'https://github.com/username', 'GitHub profile.', false, 120, 'draft', 1, 'ForgeCircle', 'Initial draft'),
  ('eng-specialization', 'engineering', 'specialization', 'select', 'Specialization', 'Computer Science, Mechanical, Civil, Electrical', 'Engineering branch.', false, 130, 'draft', 1, 'ForgeCircle', 'Initial draft')
ON CONFLICT (template_key) DO NOTHING;

INSERT INTO public.module_templates
  (template_key, discipline, module, config, status, version, publisher, change_summary)
VALUES
  ('eng-mod-placement', 'engineering', 'placement', '{"enabled": true, "drives_enabled": true}', 'draft', 1, 'ForgeCircle', 'Initial draft'),
  ('eng-mod-outcomes', 'engineering', 'outcomes', '{"enabled": true, "track_evidence": true}', 'draft', 1, 'ForgeCircle', 'Initial draft')
ON CONFLICT (template_key) DO NOTHING;

-- Medical profile fields and module config
INSERT INTO public.profile_field_templates
  (template_key, discipline, field_key, field_type, label, placeholder, help_text, is_required, display_order, status, version, publisher, change_summary)
VALUES
  ('med-license', 'medical', 'license_number', 'text', 'Medical License Number', 'MCI-12345', 'Medical Council license number.', false, 110, 'draft', 1, 'ForgeCircle', 'Initial draft'),
  ('med-specialization', 'medical', 'specialization', 'select', 'Specialization', 'Cardiology, Neurology, General Medicine', 'Medical specialization.', false, 120, 'draft', 1, 'ForgeCircle', 'Initial draft'),
  ('med-hospital', 'medical', 'hospital', 'text', 'Hospital / Clinic', 'Apollo Hospitals', 'Current hospital or clinic.', false, 130, 'draft', 1, 'ForgeCircle', 'Initial draft')
ON CONFLICT (template_key) DO NOTHING;

INSERT INTO public.module_templates
  (template_key, discipline, module, config, status, version, publisher, change_summary)
VALUES
  ('med-mod-mentorship', 'medical', 'mentorship', '{"enabled": true, "mentor_required_verification": true}', 'draft', 1, 'ForgeCircle', 'Initial draft')
ON CONFLICT (template_key) DO NOTHING;

-- Law profile fields and module config
INSERT INTO public.profile_field_templates
  (template_key, discipline, field_key, field_type, label, placeholder, help_text, is_required, display_order, status, version, publisher, change_summary)
VALUES
  ('law-bar', 'law', 'bar_number', 'text', 'Bar Registration Number', 'BAR-12345', 'Bar Council registration number.', false, 110, 'draft', 1, 'ForgeCircle', 'Initial draft'),
  ('law-firm', 'law', 'law_firm', 'text', 'Law Firm', 'XYZ & Associates', 'Current law firm.', false, 120, 'draft', 1, 'ForgeCircle', 'Initial draft'),
  ('law-practice', 'law', 'practice_area', 'select', 'Practice Area', 'Corporate, Litigation, IP, Criminal', 'Primary practice area.', false, 130, 'draft', 1, 'ForgeCircle', 'Initial draft')
ON CONFLICT (template_key) DO NOTHING;

-- Management profile fields and module config
INSERT INTO public.profile_field_templates
  (template_key, discipline, field_key, field_type, label, placeholder, help_text, is_required, display_order, status, version, publisher, change_summary)
VALUES
  ('mgmt-company', 'management', 'company_name', 'text', 'Company', 'McKinsey & Company', 'Current company.', false, 110, 'draft', 1, 'ForgeCircle', 'Initial draft'),
  ('mgmt-job-title', 'management', 'job_title', 'text', 'Job Title', 'Senior Consultant', 'Current job title.', false, 120, 'draft', 1, 'ForgeCircle', 'Initial draft'),
  ('mgmt-industry', 'management', 'industry', 'select', 'Industry', 'Consulting, Finance, Technology, FMCG', 'Primary industry.', false, 130, 'draft', 1, 'ForgeCircle', 'Initial draft')
ON CONFLICT (template_key) DO NOTHING;

INSERT INTO public.module_templates
  (template_key, discipline, module, config, status, version, publisher, change_summary)
VALUES
  ('mgmt-mod-jobs', 'management', 'jobs', '{"enabled": true, "sources": ["employer","alumni"], "highlight_executive_roles": true}', 'draft', 1, 'ForgeCircle', 'Initial draft')
ON CONFLICT (template_key) DO NOTHING;

-- Marine profile fields and module config
INSERT INTO public.profile_field_templates
  (template_key, discipline, field_key, field_type, label, placeholder, help_text, is_required, display_order, status, version, publisher, change_summary)
VALUES
  ('marine-license', 'marine', 'license_grade', 'select', 'License Grade', 'Deck Officer, Engine Officer, Rating', 'Maritime license grade.', false, 110, 'draft', 1, 'ForgeCircle', 'Initial draft'),
  ('marine-vessel', 'marine', 'vessel_type', 'select', 'Vessel Type', 'Container, Tanker, Cruise, Bulk Carrier', 'Primary vessel type.', false, 120, 'draft', 1, 'ForgeCircle', 'Initial draft'),
  ('marine-sea-service', 'marine', 'sea_service', 'textarea', 'Sea Service', 'List vessels and sea time...', 'Summary of sea service.', false, 130, 'draft', 1, 'ForgeCircle', 'Initial draft')
ON CONFLICT (template_key) DO NOTHING;

-- Link discipline pack items
DO $$
DECLARE
  v_pack record;
BEGIN
  FOR v_pack IN SELECT id, discipline FROM public.template_packs WHERE pack_key != 'generic-alumni' LOOP
    INSERT INTO public.template_pack_items (pack_id, item_type, item_id)
    SELECT v_pack.id, 'profile_field_template', id
    FROM public.profile_field_templates
    WHERE discipline = v_pack.discipline
    ON CONFLICT (pack_id, item_type, item_id) DO NOTHING;

    INSERT INTO public.template_pack_items (pack_id, item_type, item_id)
    SELECT v_pack.id, 'module_template', id
    FROM public.module_templates
    WHERE discipline = v_pack.discipline
    ON CONFLICT (pack_id, item_type, item_id) DO NOTHING;
  END LOOP;
END $$;

-- Refresh PostgREST schema cache.
NOTIFY pgrst, 'reload schema';
