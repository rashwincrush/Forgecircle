-- CIRCLE-1029: Create disciplines table and seed canonical disciplines
-- Date: 2026-07-31
-- Issue: Hardcoded discipline lists in UI didn't match DB template_packs.
--        PlatformTenantSetupPage had 'business'/'medicine'/'arts' which don't exist in template_packs.

CREATE TABLE IF NOT EXISTS public.disciplines (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  discipline_key text NOT NULL UNIQUE,
  display_name text NOT NULL,
  icon text,
  primary_color text,
  sidebar_background text,
  accent_color text,
  sort_order integer NOT NULL DEFAULT 0,
  is_active boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

ALTER TABLE public.disciplines ENABLE ROW LEVEL SECURITY;

CREATE POLICY disciplines_read_all ON public.disciplines
  FOR SELECT USING (true);

CREATE POLICY disciplines_write_platform ON public.disciplines
  FOR ALL USING (
    public.has_platform_permission_for_user(auth.uid(), 'platform.tenants.manage')
    OR public.is_super_admin()
  ) WITH CHECK (
    public.has_platform_permission_for_user(auth.uid(), 'platform.tenants.manage')
    OR public.is_super_admin()
  );

INSERT INTO public.disciplines (discipline_key, display_name, icon, primary_color, sidebar_background, accent_color, sort_order)
VALUES
  ('generic', 'Generic / Other', '🎓', '#2563EB', '#111827', '#3B82F6', 0),
  ('engineering', 'Engineering', '⚙️', '#1D4ED8', '#111b2e', '#60A5FA', 1),
  ('management', 'Business / Management', '💼', '#B45309', '#78350f', '#F59E0B', 2),
  ('medical', 'Medicine / Healthcare', '🩺', '#0F766E', '#134e4a', '#14B8A6', 3),
  ('law', 'Law', '⚖️', '#4338CA', '#312e81', '#818CF8', 4),
  ('marine', 'Maritime', '⚓', '#0C4A6E', '#0c2d47', '#38BDF8', 5)
ON CONFLICT (discipline_key) DO UPDATE SET
  display_name = EXCLUDED.display_name,
  icon = EXCLUDED.icon,
  primary_color = EXCLUDED.primary_color,
  sidebar_background = EXCLUDED.sidebar_background,
  accent_color = EXCLUDED.accent_color,
  sort_order = EXCLUDED.sort_order,
  is_active = true,
  updated_at = now();

GRANT SELECT ON public.disciplines TO anon, authenticated;
