-- ============================================================================
-- Help & Feedback OS -- Batch 2: Feature Flag Dev Enablement
-- Date: 2026-06-13
-- Scope: Add support_assistant_enabled flag disabled by default.
--        Dev/localhost teams can toggle it ON for UAT.
--        Production remains safe (fail-closed to false).
-- ============================================================================

BEGIN;

INSERT INTO public.feature_flags (key, enabled) VALUES
  ('support_assistant_enabled', false)
ON CONFLICT (key) DO NOTHING;

COMMIT;
