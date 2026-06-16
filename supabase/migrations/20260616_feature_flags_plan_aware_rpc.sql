-- ============================================================================
-- Feature Flags — Plan-Aware Backend Tier Enforcement
-- Date: 2026-06-16
-- Scope:
--   1. Create get_feature_flags_for_user() RPC that filters flags by plan.
--   2. Keep get_feature_flags() for backward compatibility / admin tools.
--   3. Tier gates mirror frontend TIER_GATES (source of truth in useFeatureFlag.js).
-- Rules:
--   - SECURITY DEFINER with safe search_path.
--   - Authenticated only (no anon).
--   - Admins bypass plan checks and receive all enabled flags.
-- ============================================================================

BEGIN;

CREATE OR REPLACE FUNCTION public.get_feature_flags_for_user(
  p_user_id uuid DEFAULT auth.uid()
)
RETURNS TABLE(key text, enabled boolean)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_plan text;
  v_role text;
  v_is_admin_like boolean;
BEGIN
  -- Resolve effective plan (subscriptions > profile > starter)
  v_plan := public.get_user_plan(p_user_id);

  -- Resolve role from profiles
  SELECT role INTO v_role
  FROM public.profiles
  WHERE id = p_user_id;

  v_is_admin_like := v_role IN ('admin', 'super_admin');

  RETURN QUERY
  SELECT ff.key, ff.enabled
  FROM public.feature_flags ff
  WHERE ff.enabled = true
    AND (
      v_is_admin_like
      OR ff.key NOT IN (
        -- Alumni Giving
        'alumni_giving_enabled',
        'alumni_giving_mock_mode_enabled',
        'alumni_giving_analytics_export_enabled',
        'alumni_giving_audit_siem_export_enabled',
        'alumni_giving_recurring_enabled',
        'alumni_giving_white_label_enabled',
        -- Directory
        'directory_advanced_filters_enabled',
        'directory_profile_analytics_enabled',
        -- Mentorship
        'mentorship_enabled',
        'mentor_match_ai_enabled',
        -- Messaging
        'group_messaging_enabled',
        'dm_attachments_enabled',
        'message_search_enabled',
        'read_receipts_enabled',
        -- Events
        'event_payments_enabled',
        'events_early_access_enabled',
        'event_waitlist_enabled',
        'event_feedback_enabled',
        -- Groups
        'group_management_enabled',
        'group_campaigns_enabled',
        'alumni_only_groups_enabled',
        -- Jobs
        'job_alerts_enabled',
        'priority_job_alerts_enabled',
        'offer_letters_enabled',
        'employer_jobs_enabled',
        -- AI
        'ai_features_enabled',
        'profile_genie_enabled',
        'career_fit_enabled',
        'smart_digest_enabled',
        -- Admin / Enterprise
        'admin_console_enabled',
        'analytics_enabled',
        'sso_provider_enabled',
        'custom_branding_enabled',
        'api_access_enabled',
        'bulk_operations_enabled',
        'data_export_enabled',
        'audit_siem_export_enabled',
        'white_label_enabled',
        'saml_sso_enabled',
        'scim_provisioning_enabled',
        'advanced_analytics_enabled',
        -- News
        'news_push_notifications_enabled',
        -- Profile Settings
        'viewProfileAsPreview'
      )
      OR (
        ff.key = 'alumni_giving_enabled' AND v_plan IN ('plus', 'enterprise', 'employer_pro')
      )
      OR (
        ff.key = 'alumni_giving_mock_mode_enabled' AND v_plan IN ('enterprise')
      )
      OR (
        ff.key = 'alumni_giving_analytics_export_enabled' AND v_plan IN ('enterprise')
      )
      OR (
        ff.key = 'alumni_giving_audit_siem_export_enabled' AND v_plan IN ('enterprise')
      )
      OR (
        ff.key = 'alumni_giving_recurring_enabled' AND v_plan IN ('enterprise')
      )
      OR (
        ff.key = 'alumni_giving_white_label_enabled' AND v_plan IN ('enterprise')
      )
      OR (
        ff.key = 'directory_advanced_filters_enabled' AND v_plan IN ('plus', 'enterprise', 'employer_pro')
      )
      OR (
        ff.key = 'directory_profile_analytics_enabled' AND v_plan IN ('plus', 'enterprise', 'employer_pro')
      )
      OR (
        ff.key = 'mentorship_enabled' AND v_plan IN ('plus', 'enterprise', 'employer_pro')
      )
      OR (
        ff.key = 'mentor_match_ai_enabled' AND v_plan IN ('enterprise')
      )
      OR (
        ff.key = 'group_messaging_enabled' AND v_plan IN ('plus', 'enterprise', 'employer_pro')
      )
      OR (
        ff.key = 'dm_attachments_enabled' AND v_plan IN ('plus', 'enterprise', 'employer_pro')
      )
      OR (
        ff.key = 'message_search_enabled' AND v_plan IN ('enterprise')
      )
      OR (
        ff.key = 'read_receipts_enabled' AND v_plan IN ('plus', 'enterprise', 'employer_pro')
      )
      OR (
        ff.key = 'event_payments_enabled' AND v_plan IN ('plus', 'enterprise', 'employer_pro')
      )
      OR (
        ff.key = 'events_early_access_enabled' AND v_plan IN ('plus', 'enterprise', 'employer_pro')
      )
      OR (
        ff.key = 'event_waitlist_enabled' AND v_plan IN ('plus', 'enterprise', 'employer_pro')
      )
      OR (
        ff.key = 'event_feedback_enabled' AND v_plan IN ('plus', 'enterprise', 'employer_pro')
      )
      OR (
        ff.key = 'group_management_enabled' AND v_plan IN ('plus', 'enterprise', 'employer_pro')
      )
      OR (
        ff.key = 'group_campaigns_enabled' AND v_plan IN ('enterprise')
      )
      OR (
        ff.key = 'alumni_only_groups_enabled' AND v_plan IN ('plus', 'enterprise', 'employer_pro')
      )
      OR (
        ff.key = 'job_alerts_enabled' AND v_plan IN ('plus', 'enterprise', 'employer_pro')
      )
      OR (
        ff.key = 'priority_job_alerts_enabled' AND v_plan IN ('plus', 'enterprise', 'employer_pro')
      )
      OR (
        ff.key = 'offer_letters_enabled' AND v_plan IN ('plus', 'enterprise', 'employer_pro')
      )
      OR (
        ff.key = 'employer_jobs_enabled' AND v_plan IN ('enterprise', 'employer_pro')
      )
      OR (
        ff.key = 'ai_features_enabled' AND v_plan IN ('enterprise')
      )
      OR (
        ff.key = 'profile_genie_enabled' AND v_plan IN ('plus', 'enterprise', 'employer_pro')
      )
      OR (
        ff.key = 'career_fit_enabled' AND v_plan IN ('enterprise')
      )
      OR (
        ff.key = 'smart_digest_enabled' AND v_plan IN ('plus', 'enterprise', 'employer_pro')
      )
      OR (
        ff.key = 'admin_console_enabled' AND v_plan IN ('enterprise')
      )
      OR (
        ff.key = 'analytics_enabled' AND v_plan IN ('enterprise')
      )
      OR (
        ff.key = 'sso_provider_enabled' AND v_plan IN ('enterprise')
      )
      OR (
        ff.key = 'custom_branding_enabled' AND v_plan IN ('enterprise')
      )
      OR (
        ff.key = 'api_access_enabled' AND v_plan IN ('enterprise')
      )
      OR (
        ff.key = 'bulk_operations_enabled' AND v_plan IN ('enterprise')
      )
      OR (
        ff.key = 'data_export_enabled' AND v_plan IN ('enterprise')
      )
      OR (
        ff.key = 'audit_siem_export_enabled' AND v_plan IN ('enterprise')
      )
      OR (
        ff.key = 'white_label_enabled' AND v_plan IN ('enterprise')
      )
      OR (
        ff.key = 'saml_sso_enabled' AND v_plan IN ('enterprise')
      )
      OR (
        ff.key = 'scim_provisioning_enabled' AND v_plan IN ('enterprise')
      )
      OR (
        ff.key = 'advanced_analytics_enabled' AND v_plan IN ('enterprise')
      )
      OR (
        ff.key = 'news_push_notifications_enabled' AND v_plan IN ('plus', 'enterprise', 'employer_pro')
      )
      OR (
        ff.key = 'viewProfileAsPreview' AND v_plan IN ('plus', 'enterprise', 'employer_pro')
      )
    );
END;
$$;

-- Least-privilege grants
REVOKE EXECUTE ON FUNCTION public.get_feature_flags_for_user(uuid) FROM PUBLIC;
REVOKE EXECUTE ON FUNCTION public.get_feature_flags_for_user(uuid) FROM anon;
GRANT EXECUTE ON FUNCTION public.get_feature_flags_for_user(uuid) TO authenticated;

COMMIT;
