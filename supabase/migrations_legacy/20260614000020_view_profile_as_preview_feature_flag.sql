-- ============================================================================
-- View Profile As Preview — Feature Flag
-- Date: 2026-06-14
-- Scope: Add viewProfileAsPreview flag for "View Profile as" feature.
--        Disabled by default (fail-closed). Enable after testing.
-- ============================================================================

BEGIN;

INSERT INTO public.feature_flags (key, enabled, description) VALUES
  ('viewProfileAsPreview', false, 'Enables "View Profile as Public" toggle on Profile page for approved alumni to preview how their profile appears to others')
ON CONFLICT (key) DO NOTHING;

COMMIT;
