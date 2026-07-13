/**
 * @fileoverview Unit tests for useFeatureFlag and useFeatureFlagChecker
 * Covers: hydration safety, loading/error states, tier gating, admin bypass,
 *        fail-closed behavior, and all TIER_GATES entries.
 * Personas: @QAEngineer + @SecurityAudit + @PricingArchitect
 * Date: 2026-06-16
 */

import { renderHook, waitFor } from '@testing-library/react';
import { useFeatureFlag, useFeatureFlagChecker, TIER_GATES } from '../useFeatureFlag';
import { useFeatureFlags, useEntitledFeatures } from '../usePayments';
import { useAuth } from '../../contexts/AuthContext';
import { useCanAccessFeature } from '../useFeatureAccess';

jest.mock('../usePayments', () => ({
  useFeatureFlags: jest.fn(),
  useEntitledFeatures: jest.fn(),
}));

jest.mock('../../contexts/AuthContext', () => ({
  useAuth: jest.fn(),
}));

jest.mock('../useFeatureAccess', () => ({
  useCanAccessFeature: jest.fn(),
}));

describe('useFeatureFlag', () => {
  beforeEach(() => {
    jest.clearAllMocks();
    // Default: no entitlements (fall back to global flags — backward compat)
    useEntitledFeatures.mockReturnValue({ data: {}, isLoading: false, error: null });
    // Phase 6: default access check returns true so legacy tests still pass
    useCanAccessFeature.mockReturnValue({ isEnabled: true, isLoading: false, error: null, rpcResult: true, legacyEnabled: true });
  });

  // ─── Core safety tests ───

  it('returns false while loading', () => {
    useFeatureFlags.mockReturnValue({ data: {}, isLoading: true, error: null });
    useAuth.mockReturnValue({ profile: { plan: 'starter', role: 'alumni' } });

    const { result } = renderHook(() => useFeatureFlag('jobs_enabled'));
    expect(result.current).toBe(false);
  });

  it('returns false on error', () => {
    useFeatureFlags.mockReturnValue({ data: {}, isLoading: false, error: new Error('network') });
    useAuth.mockReturnValue({ profile: { plan: 'starter', role: 'alumni' } });

    const { result } = renderHook(() => useFeatureFlag('jobs_enabled'));
    expect(result.current).toBe(false);
  });

  it('returns false when flagName is empty', async () => {
    useFeatureFlags.mockReturnValue({ data: { jobs_enabled: true }, isLoading: false, error: null });
    useAuth.mockReturnValue({ profile: { plan: 'starter', role: 'alumni' } });

    const { result } = renderHook(() => useFeatureFlag(''));
    await waitFor(() => expect(result.current).toBe(false));
  });

  it('returns false when flag is missing from featureFlags map', async () => {
    useFeatureFlags.mockReturnValue({ data: {}, isLoading: false, error: null });
    useAuth.mockReturnValue({ profile: { plan: 'starter', role: 'alumni' } });

    const { result } = renderHook(() => useFeatureFlag('jobs_enabled'));
    await waitFor(() => expect(result.current).toBe(false));
  });

  it('returns false when flag is explicitly false', async () => {
    useFeatureFlags.mockReturnValue({ data: { jobs_enabled: false }, isLoading: false, error: null });
    useAuth.mockReturnValue({ profile: { plan: 'starter', role: 'alumni' } });

    const { result } = renderHook(() => useFeatureFlag('jobs_enabled'));
    await waitFor(() => expect(result.current).toBe(false));
  });

  it('returns true when flag is enabled and no tier gate exists', async () => {
    useFeatureFlags.mockReturnValue({ data: { jobs_enabled: true }, isLoading: false, error: null });
    useAuth.mockReturnValue({ profile: { plan: 'starter', role: 'alumni' } });

    const { result } = renderHook(() => useFeatureFlag('jobs_enabled'));
    await waitFor(() => expect(result.current).toBe(true));
  });

  // ─── Tier gating tests ───

  it('blocks tier-gated feature for starter user', async () => {
    useFeatureFlags.mockReturnValue({ data: { mentorship_enabled: true }, isLoading: false, error: null });
    useAuth.mockReturnValue({ profile: { plan: 'starter', role: 'alumni' } });

    const { result } = renderHook(() => useFeatureFlag('mentorship_enabled'));
    await waitFor(() => expect(result.current).toBe(false));
  });

  it('allows tier-gated feature for plus user', async () => {
    useFeatureFlags.mockReturnValue({ data: { mentorship_enabled: true }, isLoading: false, error: null });
    useAuth.mockReturnValue({ profile: { plan: 'plus', role: 'alumni' } });

    const { result } = renderHook(() => useFeatureFlag('mentorship_enabled'));
    await waitFor(() => expect(result.current).toBe(true));
  });

  it('allows tier-gated feature for enterprise user', async () => {
    useFeatureFlags.mockReturnValue({ data: { mentorship_enabled: true }, isLoading: false, error: null });
    useAuth.mockReturnValue({ profile: { plan: 'enterprise', role: 'alumni' } });

    const { result } = renderHook(() => useFeatureFlag('mentorship_enabled'));
    await waitFor(() => expect(result.current).toBe(true));
  });

  it('allows tier-gated feature for employer_pro user', async () => {
    useFeatureFlags.mockReturnValue({ data: { mentorship_enabled: true }, isLoading: false, error: null });
    useAuth.mockReturnValue({ profile: { plan: 'employer_pro', role: 'employer' } });

    const { result } = renderHook(() => useFeatureFlag('mentorship_enabled'));
    await waitFor(() => expect(result.current).toBe(true));
  });

  // ─── Admin bypass tests ───

  it('allows admin to bypass tier gate even on starter plan', async () => {
    useFeatureFlags.mockReturnValue({ data: { mentorship_enabled: true }, isLoading: false, error: null });
    useAuth.mockReturnValue({ profile: { plan: 'starter', role: 'admin' } });

    const { result } = renderHook(() => useFeatureFlag('mentorship_enabled'));
    await waitFor(() => expect(result.current).toBe(true));
  });

  it('allows super_admin to bypass tier gate even on starter plan', async () => {
    useFeatureFlags.mockReturnValue({ data: { mentorship_enabled: true }, isLoading: false, error: null });
    useAuth.mockReturnValue({ profile: { plan: 'starter', role: 'super_admin' } });

    const { result } = renderHook(() => useFeatureFlag('mentorship_enabled'));
    await waitFor(() => expect(result.current).toBe(true));
  });

  // ─── Fallback plan tests ───

  it('falls back to starter when plan is missing', async () => {
    useFeatureFlags.mockReturnValue({ data: { mentorship_enabled: true }, isLoading: false, error: null });
    useAuth.mockReturnValue({ profile: { role: 'alumni' } }); // no plan field

    const { result } = renderHook(() => useFeatureFlag('mentorship_enabled'));
    await waitFor(() => expect(result.current).toBe(false));
  });

  it('falls back to empty role when role is missing', async () => {
    useFeatureFlags.mockReturnValue({ data: { jobs_enabled: true }, isLoading: false, error: null });
    useAuth.mockReturnValue({ profile: {} }); // no role field

    const { result } = renderHook(() => useFeatureFlag('jobs_enabled'));
    await waitFor(() => expect(result.current).toBe(true));
  });

  // ─── Specific flag coverage ───

  it('blocks viewProfileAsPreview for starter (Plus/Enterprise gated)', async () => {
    useFeatureFlags.mockReturnValue({ data: { viewProfileAsPreview: true }, isLoading: false, error: null });
    useAuth.mockReturnValue({ profile: { plan: 'starter', role: 'alumni' } });

    const { result } = renderHook(() => useFeatureFlag('viewProfileAsPreview'));
    await waitFor(() => expect(result.current).toBe(false));
  });

  it('allows viewProfileAsPreview for plus user', async () => {
    useFeatureFlags.mockReturnValue({ data: { viewProfileAsPreview: true }, isLoading: false, error: null });
    useAuth.mockReturnValue({ profile: { plan: 'plus', role: 'alumni' } });

    const { result } = renderHook(() => useFeatureFlag('viewProfileAsPreview'));
    await waitFor(() => expect(result.current).toBe(true));
  });

  it('blocks enterprise-only AI feature for plus user', async () => {
    useFeatureFlags.mockReturnValue({ data: { ai_features_enabled: true }, isLoading: false, error: null });
    useAuth.mockReturnValue({ profile: { plan: 'plus', role: 'alumni' } });

    const { result } = renderHook(() => useFeatureFlag('ai_features_enabled'));
    await waitFor(() => expect(result.current).toBe(false));
  });

  it('allows enterprise-only AI feature for enterprise user', async () => {
    useFeatureFlags.mockReturnValue({ data: { ai_features_enabled: true }, isLoading: false, error: null });
    useAuth.mockReturnValue({ profile: { plan: 'enterprise', role: 'alumni' } });

    const { result } = renderHook(() => useFeatureFlag('ai_features_enabled'));
    await waitFor(() => expect(result.current).toBe(true));
  });

  // ─── TIER_GATES completeness sanity check ───

  it('has TIER_GATES for every known tier-gated flag', () => {
    const knownGatedFlags = [
      'alumni_giving_enabled',
      'alumni_giving_mock_mode_enabled',
      'alumni_giving_analytics_export_enabled',
      'alumni_giving_audit_siem_export_enabled',
      'alumni_giving_recurring_enabled',
      'alumni_giving_white_label_enabled',
      'directory_advanced_filters_enabled',
      'directory_profile_analytics_enabled',
      'mentorship_enabled',
      'mentor_match_ai_enabled',
      'dm_attachments_enabled',
      'message_search_enabled',
      'read_receipts_enabled',
      'event_payments_enabled',
      'events_early_access_enabled',
      'event_waitlist_enabled',
      'event_feedback_enabled',
      'group_management_enabled',
      'group_campaigns_enabled',
      'alumni_only_groups_enabled',
      'job_alerts_enabled',
      'priority_job_alerts_enabled',
      'offer_letters_enabled',
      'employer_jobs_enabled',
      'ai_features_enabled',
      'profile_genie_enabled',
      'career_fit_enabled',
      'smart_digest_enabled',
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
      'news_push_notifications_enabled',
      'viewProfileAsPreview',
    ];

    knownGatedFlags.forEach((flag) => {
      expect(TIER_GATES[flag]).toBeDefined();
      expect(Array.isArray(TIER_GATES[flag])).toBe(true);
      expect(TIER_GATES[flag].length).toBeGreaterThan(0);
    });
  });
});

describe('useFeatureFlagChecker', () => {
  beforeEach(() => {
    jest.clearAllMocks();
    // Default: no entitlements (fall back to global flags — backward compat)
    useEntitledFeatures.mockReturnValue({ data: {}, isLoading: false, error: null });
  });

  it('returns false for empty flag', async () => {
    useFeatureFlags.mockReturnValue({ data: { jobs_enabled: true }, isLoading: false, error: null });
    useAuth.mockReturnValue({ profile: { plan: 'starter', role: 'alumni' } });

    const { result } = renderHook(() => useFeatureFlagChecker());
    await waitFor(() => expect(result.current('')).toBe(false));
  });

  it('returns false while loading', () => {
    useFeatureFlags.mockReturnValue({ data: {}, isLoading: true, error: null });
    useAuth.mockReturnValue({ profile: { plan: 'starter', role: 'alumni' } });

    const { result } = renderHook(() => useFeatureFlagChecker());
    expect(result.current('jobs_enabled')).toBe(false);
  });

  it('returns true for enabled flag with no tier gate', async () => {
    useFeatureFlags.mockReturnValue({ data: { jobs_enabled: true }, isLoading: false, error: null });
    useAuth.mockReturnValue({ profile: { plan: 'starter', role: 'alumni' } });

    const { result } = renderHook(() => useFeatureFlagChecker());
    await waitFor(() => expect(result.current('jobs_enabled')).toBe(true));
  });

  it('returns false when featureFlags is null/undefined', () => {
    useFeatureFlags.mockReturnValue({ data: null, isLoading: false, error: null });
    useAuth.mockReturnValue({ profile: { plan: 'starter', role: 'alumni' } });

    const { result } = renderHook(() => useFeatureFlagChecker());
    expect(result.current('jobs_enabled')).toBe(false);
  });

  it('blocks tier-gated flag for starter', async () => {
    useFeatureFlags.mockReturnValue({ data: { mentorship_enabled: true }, isLoading: false, error: null });
    useAuth.mockReturnValue({ profile: { plan: 'starter', role: 'alumni' } });

    const { result } = renderHook(() => useFeatureFlagChecker());
    await waitFor(() => expect(result.current('mentorship_enabled')).toBe(false));
  });

  it('allows tier-gated flag for plus', async () => {
    useFeatureFlags.mockReturnValue({ data: { mentorship_enabled: true }, isLoading: false, error: null });
    useAuth.mockReturnValue({ profile: { plan: 'plus', role: 'alumni' } });

    const { result } = renderHook(() => useFeatureFlagChecker());
    await waitFor(() => expect(result.current('mentorship_enabled')).toBe(true));
  });

  it('allows admin bypass in checker', async () => {
    useFeatureFlags.mockReturnValue({ data: { mentorship_enabled: true }, isLoading: false, error: null });
    useAuth.mockReturnValue({ profile: { plan: 'starter', role: 'admin' } });

    const { result } = renderHook(() => useFeatureFlagChecker());
    await waitFor(() => expect(result.current('mentorship_enabled')).toBe(true));
  });

  it('blocks viewProfileAsPreview for starter in checker', async () => {
    useFeatureFlags.mockReturnValue({ data: { viewProfileAsPreview: true }, isLoading: false, error: null });
    useAuth.mockReturnValue({ profile: { plan: 'starter', role: 'alumni' } });

    const { result } = renderHook(() => useFeatureFlagChecker());
    await waitFor(() => expect(result.current('viewProfileAsPreview')).toBe(false));
  });

  it('allows viewProfileAsPreview for plus in checker', async () => {
    useFeatureFlags.mockReturnValue({ data: { viewProfileAsPreview: true }, isLoading: false, error: null });
    useAuth.mockReturnValue({ profile: { plan: 'plus', role: 'alumni' } });

    const { result } = renderHook(() => useFeatureFlagChecker());
    await waitFor(() => expect(result.current('viewProfileAsPreview')).toBe(true));
  });

  it('returns false for non-existent flag', async () => {
    useFeatureFlags.mockReturnValue({ data: {}, isLoading: false, error: null });
    useAuth.mockReturnValue({ profile: { plan: 'enterprise', role: 'alumni' } });

    const { result } = renderHook(() => useFeatureFlagChecker());
    await waitFor(() => expect(result.current('nonexistent_flag')).toBe(false));
  });
});
