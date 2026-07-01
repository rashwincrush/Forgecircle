import { useState, useEffect, useCallback, useMemo } from 'react';
import { useFeatureFlags } from './usePayments';
import { useAuth } from '../contexts/AuthContext';
import logger from '../utils/logger';

/**
 * Tier gates for plan-aware feature flags.
 * Maps flag names to arrays of allowed plans.
 * Admin/super_admin bypass plan checks.
 */
export const TIER_GATES = {
  // Alumni Giving — Enterprise or Giving Pack add-on
  alumni_giving_enabled: ['plus', 'enterprise', 'employer_pro'],
  alumni_giving_mock_mode_enabled: ['enterprise'],
  alumni_giving_analytics_export_enabled: ['enterprise'],
  alumni_giving_audit_siem_export_enabled: ['enterprise'],
  alumni_giving_recurring_enabled: ['enterprise'],
  alumni_giving_white_label_enabled: ['enterprise'],
  alumni_giving_leaderboard_enabled: [], // Available to all tiers when giving is enabled

  // Directory
  directory_advanced_filters_enabled: ['plus', 'enterprise', 'employer_pro'],
  directory_profile_analytics_enabled: ['plus', 'enterprise', 'employer_pro'],

  // Mentorship
  mentorship_enabled: ['plus', 'enterprise', 'employer_pro'],
  mentorship_scheduling: ['plus', 'enterprise', 'employer_pro'],
  mentor_match_ai_enabled: ['enterprise'],

  // Messaging
  group_messaging_enabled: ['plus', 'enterprise', 'employer_pro'],
  dm_attachments_enabled: ['plus', 'enterprise', 'employer_pro'],
  message_search_enabled: ['enterprise'],
  read_receipts_enabled: ['plus', 'enterprise', 'employer_pro'],

  // Events
  event_payments_enabled: ['plus', 'enterprise', 'employer_pro'],
  event_rsvps_enabled: ['plus', 'enterprise', 'employer_pro'],
  events_early_access_enabled: ['plus', 'enterprise', 'employer_pro'],
  event_waitlist_enabled: ['plus', 'enterprise', 'employer_pro'],
  event_feedback_enabled: ['plus', 'enterprise', 'employer_pro'],
  mock_payments_enabled: [], // Admin-only, no tier restriction
  payments_mock_mode_enabled: [], // Admin-only, no tier restriction

  // Groups
  group_management_enabled: ['plus', 'enterprise', 'employer_pro'],
  group_posts_enabled: ['plus', 'enterprise', 'employer_pro'],
  group_campaigns_enabled: ['enterprise'],
  alumni_only_groups_enabled: ['plus', 'enterprise', 'employer_pro'],

  // Jobs
  job_alerts_enabled: ['plus', 'enterprise', 'employer_pro'],
  priority_job_alerts_enabled: ['plus', 'enterprise', 'employer_pro'],
  offer_letters_enabled: ['plus', 'enterprise', 'employer_pro'],
  employer_jobs_enabled: ['enterprise', 'employer_pro'],

  // AI
  ai_features_enabled: ['enterprise'],
  profile_genie_enabled: ['plus', 'enterprise', 'employer_pro'],
  career_fit_enabled: ['enterprise'],
  smart_digest_enabled: ['plus', 'enterprise', 'employer_pro'],

  // Admin / Enterprise
  admin_console_enabled: ['enterprise'],
  outcome_evidence_center_enabled: ['enterprise'],
  analytics_enabled: ['enterprise'],
  sso_provider_enabled: ['enterprise'],
  custom_branding_enabled: ['enterprise'],
  api_access_enabled: ['enterprise'],
  bulk_operations_enabled: ['enterprise'],
  data_export_enabled: ['enterprise'],
  audit_siem_export_enabled: ['enterprise'],
  white_label_enabled: ['enterprise'],
  saml_sso_enabled: ['enterprise'],
  scim_provisioning_enabled: ['enterprise'],
  advanced_analytics_enabled: ['enterprise'],

  // News
  news_push_notifications_enabled: ['plus', 'enterprise', 'employer_pro'],

  // Profile Settings
  viewProfileAsPreview: ['plus', 'enterprise', 'employer_pro'],
};

/**
 * Single feature flag hook with hydration safety and optional tier enforcement.
 * Always returns false during SSR/hydration, loading, or error states.
 * Fail-closed: only true when the flag is explicitly enabled === true.
 */
export function useFeatureFlag(flagName) {
  const { data: featureFlags, isLoading, error } = useFeatureFlags();
  const { profile } = useAuth();
  const [hydrated, setHydrated] = useState(false);

  useEffect(() => {
    setHydrated(true);
  }, []);

  const plan = profile?.plan || 'starter';
  const role = profile?.role || '';
  const isAdminLike = role === 'admin' || role === 'super_admin';

  const requiredTiers = TIER_GATES[flagName];

  return useMemo(() => {
    if (!hydrated || isLoading || error) return false;
    if (!flagName) return false;
    if (featureFlags?.[flagName] !== true) return false;

    // Tier enforcement (admins bypass)
    if (requiredTiers && !isAdminLike && !requiredTiers.includes(plan)) {
      // Telemetry: log tier-gate denial for product analytics
      logger.metric('feature_flag_tier_denied', 1, {
        flag: flagName,
        user_plan: plan,
        required_tiers: requiredTiers.join(','),
      });
      return false;
    }

    return true;
  }, [hydrated, isLoading, error, flagName, featureFlags, requiredTiers, isAdminLike, plan]);
}

/**
 * Bulk feature flag checker for route-level gating.
 * Returns a stable isEnabled function that is safe to call during render.
 * Respects tier gates from TIER_GATES.
 */
export function useFeatureFlagChecker() {
  const { data: featureFlags, isLoading, error } = useFeatureFlags();
  const { profile } = useAuth();
  const [hydrated, setHydrated] = useState(false);

  useEffect(() => {
    setHydrated(true);
  }, []);

  const plan = profile?.plan || 'starter';
  const role = profile?.role || '';
  const isAdminLike = role === 'admin' || role === 'super_admin';

  const isEnabled = useCallback(
    (flag) => {
      const result = (() => {
        if (!flag) return false;
        if (!hydrated || isLoading || error) return false;
        if (featureFlags === undefined || featureFlags === null) return false;
        if (featureFlags[flag] !== true) return false;

        const requiredTiers = TIER_GATES[flag];
        if (requiredTiers && !isAdminLike && !requiredTiers.includes(plan)) {
          return false;
        }

        return true;
      })();
      return result;
    },
    [hydrated, isLoading, error, featureFlags, plan, isAdminLike]
  );

  return isEnabled;
}
