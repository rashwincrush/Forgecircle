-- ============================================================================
-- LOCAL ONLY: Update Feature Flags for Founder UAT
-- Branch: chore/local-production-clone-founder-uat
-- Date: 2026-06-10
-- SAFETY: Must only run on local. Production flags must NOT be changed.
-- ============================================================================

DO $$
DECLARE
  env_name text;
  is_prod boolean;
BEGIN
  SELECT environment, is_production
  INTO env_name, is_prod
  FROM public.environment_marker
  WHERE id = 1;

  IF env_name IS DISTINCT FROM 'local' OR is_prod IS DISTINCT FROM false THEN
    RAISE EXCEPTION 'BLOCKED: This script must only run on the local UAT database.';
  END IF;
END $$;

-- Enable UAT modules
UPDATE public.feature_flags
SET enabled = true
WHERE key IN (
  'auth_enabled',
  'profiles_enabled',
  'directory_enabled',
  'jobs_enabled',
  'alumni_job_leads_enabled',
  'employer_jobs_enabled',
  'job_applications_enabled',
  'job_alerts_enabled',
  'events_enabled',
  'event_rsvps_enabled',
  'groups_enabled',
  'group_posts_enabled',
  'mentorship_enabled',
  'messaging_enabled',
  'notifications_enabled',
  'admin_console_enabled',
  'analytics_enabled',
  'event_payments_enabled',
  'group_campaigns_enabled',
  'mock_payments_enabled',
  'payments_mock_mode_enabled',
  'profile_genie_enabled',
  'ai_features_enabled'
);

-- Keep frozen/disabled per product requirements
UPDATE public.feature_flags
SET enabled = false
WHERE key IN (
  'placement_module_enabled',
  'payment_provider_enabled',
  'provider_payments_enabled',
  'foreign_donations_enabled',
  'tax_benefit_enabled',
  'career_fit_enabled',
  'mentor_match_ai_enabled',
  'smart_digest_enabled'
);

-- Verify
SELECT key, enabled FROM public.feature_flags ORDER BY key;
