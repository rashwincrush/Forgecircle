-- ============================================================================
-- Feature Flag Module Coverage — Frozen Requirement Fix
-- Branch: main
-- Date: 2026-06-10
-- Scope: Add all missing module/submodule feature flags for safe gating.
-- DO NOT change existing flags; only insert missing ones with safe defaults.
-- ============================================================================

BEGIN;

INSERT INTO public.feature_flags (key, enabled) VALUES
  -- Core modules (enabled by default for current product state)
  ('auth_enabled', true),
  ('directory_enabled', true),
  ('profiles_enabled', true),
  ('jobs_enabled', true),
  ('alumni_job_leads_enabled', true),
  ('employer_jobs_enabled', true),
  ('job_applications_enabled', true),
  ('job_alerts_enabled', true),
  ('events_enabled', true),
  ('event_rsvps_enabled', true),
  ('groups_enabled', true),
  ('group_posts_enabled', true),
  ('mentorship_enabled', true),
  ('messaging_enabled', true),
  ('notifications_enabled', true),
  ('admin_console_enabled', true),
  ('analytics_enabled', true),
  ('ai_features_enabled', true),
  ('profile_genie_enabled', true),

  -- Future/AI features (disabled by default)
  ('career_fit_enabled', false),
  ('mentor_match_ai_enabled', false),
  ('smart_digest_enabled', false),

  -- Payment flag aliases (mirrors existing flags for requirement compliance)
  ('payments_mock_mode_enabled', false),
  ('payment_provider_enabled', false),

  -- Frozen-scope modules (must remain false)
  ('placement_module_enabled', false)

ON CONFLICT (key) DO NOTHING;

COMMIT;
