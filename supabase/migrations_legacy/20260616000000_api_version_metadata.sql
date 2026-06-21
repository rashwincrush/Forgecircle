-- ============================================================================
-- API Version Metadata Table
-- Tracks deployed API versions for governance and deprecation management
-- ============================================================================

BEGIN;

CREATE TABLE IF NOT EXISTS public.api_versions (
  id           serial PRIMARY KEY,
  version      text NOT NULL UNIQUE,
  status       text NOT NULL DEFAULT 'active' CHECK (status IN ('active', 'deprecated', 'retired')),
  released_at  timestamptz NOT NULL DEFAULT now(),
  deprecated_at timestamptz,
  retired_at   timestamptz,
  notes        text,
  created_at   timestamptz NOT NULL DEFAULT now()
);

-- Seed current version
INSERT INTO public.api_versions (version, status, notes)
VALUES ('1.0', 'active', 'Initial production API version')
ON CONFLICT (version) DO NOTHING;

-- Only admins can manage API versions
ALTER TABLE public.api_versions ENABLE ROW LEVEL SECURITY;

CREATE POLICY "api_versions_admin_only" ON public.api_versions
  FOR ALL USING (public.is_site_admin());

CREATE POLICY "api_versions_public_read" ON public.api_versions
  FOR SELECT USING (true);

COMMIT;
