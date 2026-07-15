/**
 * @fileoverview Unit tests for useFeatureFlag and useFeatureFlagChecker
 * Covers: hydration safety, loading/error states, fail-closed behavior,
 *        admin bypass, entitlement resolution, and feature dependency checking.
 *
 * NOTE: Tier gates (TIER_GATES) were REMOVED on 2026-07-08. All features are now
 * available to all plans. The DB feature_flags table + can_access_feature RPC +
 * feature_role_permissions are the single source of truth. These tests reflect
 * that reality — with TIER_GATES={}, all enabled flags are accessible regardless
 * of plan.
 *
 * Personas: @QAEngineer + @SecurityAudit + @PricingArchitect
 * Date: 2026-06-16 (updated 2026-07-16 for tier-gate removal)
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

// Mock useFeatureDependencies to avoid React Query setup
const { useFeatureDependencies } = require('../useFeatureDependencies');
jest.mock('../useFeatureDependencies', () => ({
  useFeatureDependencies: jest.fn(),
  useAllFeatureDependencies: jest.fn(),
}));

describe('useFeatureFlag', () => {
  beforeEach(() => {
    jest.clearAllMocks();
    // Default: no entitlements (fall back to global flags — backward compat)
    useEntitledFeatures.mockReturnValue({ data: {}, isLoading: false, error: null });
    // Phase 6: default access check returns true so legacy tests still pass
    useCanAccessFeature.mockReturnValue({ isEnabled: true, isLoading: false, error: null, rpcResult: true, legacyEnabled: true });
    // Feature dependencies: no missing requires by default
    useFeatureDependencies.mockReturnValue({
      missingRequires: [],
      missingRecommends: [],
      isReady: true,
      isLoading: false,
    });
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

  // ─── Tier gates removed: all plans access all features ───

  it('allows mentorship for starter user (tier gates removed)', async () => {
    useFeatureFlags.mockReturnValue({ data: { mentorship_enabled: true }, isLoading: false, error: null });
    useAuth.mockReturnValue({ profile: { plan: 'starter', role: 'alumni' } });

    const { result } = renderHook(() => useFeatureFlag('mentorship_enabled'));
    await waitFor(() => expect(result.current).toBe(true));
  });

  it('allows mentorship for plus user (tier gates removed)', async () => {
    useFeatureFlags.mockReturnValue({ data: { mentorship_enabled: true }, isLoading: false, error: null });
    useAuth.mockReturnValue({ profile: { plan: 'plus', role: 'alumni' } });

    const { result } = renderHook(() => useFeatureFlag('mentorship_enabled'));
    await waitFor(() => expect(result.current).toBe(true));
  });

  it('allows mentorship for enterprise user (tier gates removed)', async () => {
    useFeatureFlags.mockReturnValue({ data: { mentorship_enabled: true }, isLoading: false, error: null });
    useAuth.mockReturnValue({ profile: { plan: 'enterprise', role: 'alumni' } });

    const { result } = renderHook(() => useFeatureFlag('mentorship_enabled'));
    await waitFor(() => expect(result.current).toBe(true));
  });

  it('allows mentorship for employer_pro user (tier gates removed)', async () => {
    useFeatureFlags.mockReturnValue({ data: { mentorship_enabled: true }, isLoading: false, error: null });
    useAuth.mockReturnValue({ profile: { plan: 'employer_pro', role: 'employer' } });

    const { result } = renderHook(() => useFeatureFlag('mentorship_enabled'));
    await waitFor(() => expect(result.current).toBe(true));
  });

  // ─── Admin bypass tests (admins still bypass everything) ───

  it('allows admin to access features on starter plan', async () => {
    useFeatureFlags.mockReturnValue({ data: { mentorship_enabled: true }, isLoading: false, error: null });
    useAuth.mockReturnValue({ profile: { plan: 'starter', role: 'admin' } });

    const { result } = renderHook(() => useFeatureFlag('mentorship_enabled'));
    await waitFor(() => expect(result.current).toBe(true));
  });

  it('allows super_admin to access features on starter plan', async () => {
    useFeatureFlags.mockReturnValue({ data: { mentorship_enabled: true }, isLoading: false, error: null });
    useAuth.mockReturnValue({ profile: { plan: 'starter', role: 'super_admin' } });

    const { result } = renderHook(() => useFeatureFlag('mentorship_enabled'));
    await waitFor(() => expect(result.current).toBe(true));
  });

  // ─── Fallback plan tests ───

  it('falls back to starter when plan is missing (still allows with no tier gate)', async () => {
    useFeatureFlags.mockReturnValue({ data: { mentorship_enabled: true }, isLoading: false, error: null });
    useAuth.mockReturnValue({ profile: { role: 'alumni' } }); // no plan field

    const { result } = renderHook(() => useFeatureFlag('mentorship_enabled'));
    await waitFor(() => expect(result.current).toBe(true));
  });

  it('falls back to empty role when role is missing', async () => {
    useFeatureFlags.mockReturnValue({ data: { jobs_enabled: true }, isLoading: false, error: null });
    useAuth.mockReturnValue({ profile: {} }); // no role field

    const { result } = renderHook(() => useFeatureFlag('jobs_enabled'));
    await waitFor(() => expect(result.current).toBe(true));
  });

  // ─── Specific flag coverage (tier gates removed) ───

  it('allows viewProfileAsPreview for starter (tier gates removed)', async () => {
    useFeatureFlags.mockReturnValue({ data: { viewProfileAsPreview: true }, isLoading: false, error: null });
    useAuth.mockReturnValue({ profile: { plan: 'starter', role: 'alumni' } });

    const { result } = renderHook(() => useFeatureFlag('viewProfileAsPreview'));
    await waitFor(() => expect(result.current).toBe(true));
  });

  it('allows viewProfileAsPreview for plus user', async () => {
    useFeatureFlags.mockReturnValue({ data: { viewProfileAsPreview: true }, isLoading: false, error: null });
    useAuth.mockReturnValue({ profile: { plan: 'plus', role: 'alumni' } });

    const { result } = renderHook(() => useFeatureFlag('viewProfileAsPreview'));
    await waitFor(() => expect(result.current).toBe(true));
  });

  it('allows AI feature for plus user (tier gates removed)', async () => {
    useFeatureFlags.mockReturnValue({ data: { ai_features_enabled: true }, isLoading: false, error: null });
    useAuth.mockReturnValue({ profile: { plan: 'plus', role: 'alumni' } });

    const { result } = renderHook(() => useFeatureFlag('ai_features_enabled'));
    await waitFor(() => expect(result.current).toBe(true));
  });

  it('allows AI feature for enterprise user', async () => {
    useFeatureFlags.mockReturnValue({ data: { ai_features_enabled: true }, isLoading: false, error: null });
    useAuth.mockReturnValue({ profile: { plan: 'enterprise', role: 'alumni' } });

    const { result } = renderHook(() => useFeatureFlag('ai_features_enabled'));
    await waitFor(() => expect(result.current).toBe(true));
  });

  // ─── Phase 6: can_access_feature RPC enforcement ───

  it('returns false when can_access_feature RPC returns false', async () => {
    useFeatureFlags.mockReturnValue({ data: { jobs_enabled: true }, isLoading: false, error: null });
    useAuth.mockReturnValue({ profile: { plan: 'starter', role: 'alumni' } });
    useCanAccessFeature.mockReturnValue({ isEnabled: false, isLoading: false, error: null, rpcResult: false, legacyEnabled: true });

    const { result } = renderHook(() => useFeatureFlag('jobs_enabled'));
    await waitFor(() => expect(result.current).toBe(false));
  });

  it('returns true when can_access_feature RPC returns true', async () => {
    useFeatureFlags.mockReturnValue({ data: { jobs_enabled: true }, isLoading: false, error: null });
    useAuth.mockReturnValue({ profile: { plan: 'starter', role: 'alumni' } });
    useCanAccessFeature.mockReturnValue({ isEnabled: true, isLoading: false, error: null, rpcResult: true, legacyEnabled: true });

    const { result } = renderHook(() => useFeatureFlag('jobs_enabled'));
    await waitFor(() => expect(result.current).toBe(true));
  });

  // ─── Entitlement resolution tests ───

  it('entitlements override global flags (entitlement false blocks feature)', async () => {
    useFeatureFlags.mockReturnValue({ data: { jobs_enabled: true }, isLoading: false, error: null });
    useEntitledFeatures.mockReturnValue({ data: { jobs_enabled: false }, isLoading: false, error: null });
    useAuth.mockReturnValue({ profile: { plan: 'starter', role: 'alumni' } });

    const { result } = renderHook(() => useFeatureFlag('jobs_enabled'));
    await waitFor(() => expect(result.current).toBe(false));
  });

  it('entitlements override global flags (entitlement true allows feature)', async () => {
    useFeatureFlags.mockReturnValue({ data: { jobs_enabled: false }, isLoading: false, error: null });
    useEntitledFeatures.mockReturnValue({ data: { jobs_enabled: true }, isLoading: false, error: null });
    useAuth.mockReturnValue({ profile: { plan: 'starter', role: 'alumni' } });

    const { result } = renderHook(() => useFeatureFlag('jobs_enabled'));
    await waitFor(() => expect(result.current).toBe(true));
  });

  // ─── TIER_GATES is empty (tier gates removed) ───

  it('TIER_GATES is an empty object (tier gates removed)', () => {
    expect(Object.keys(TIER_GATES)).toHaveLength(0);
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

  it('allows mentorship for starter (tier gates removed)', async () => {
    useFeatureFlags.mockReturnValue({ data: { mentorship_enabled: true }, isLoading: false, error: null });
    useAuth.mockReturnValue({ profile: { plan: 'starter', role: 'alumni' } });

    const { result } = renderHook(() => useFeatureFlagChecker());
    await waitFor(() => expect(result.current('mentorship_enabled')).toBe(true));
  });

  it('allows mentorship for plus (tier gates removed)', async () => {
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

  it('allows viewProfileAsPreview for starter in checker (tier gates removed)', async () => {
    useFeatureFlags.mockReturnValue({ data: { viewProfileAsPreview: true }, isLoading: false, error: null });
    useAuth.mockReturnValue({ profile: { plan: 'starter', role: 'alumni' } });

    const { result } = renderHook(() => useFeatureFlagChecker());
    await waitFor(() => expect(result.current('viewProfileAsPreview')).toBe(true));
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

  it('returns false for explicitly false flag', async () => {
    useFeatureFlags.mockReturnValue({ data: { ai_features_enabled: false }, isLoading: false, error: null });
    useAuth.mockReturnValue({ profile: { plan: 'enterprise', role: 'alumni' } });

    const { result } = renderHook(() => useFeatureFlagChecker());
    await waitFor(() => expect(result.current('ai_features_enabled')).toBe(false));
  });
});
