/**
 * @fileoverview Unit tests for useJobTierAccess hook
 * Covers: tier value mapping, flag checks, feature gates
 * Personas: @PricingArchitect + @QAEngineer
 */

import { renderHook } from '@testing-library/react';
import { useJobTierAccess } from '../useJobTierAccess';
import { useFeatureFlags } from '../usePayments';
import { useAuth } from '../../contexts/AuthContext';

jest.mock('../usePayments', () => ({
  useFeatureFlags: jest.fn(),
}));

jest.mock('../../contexts/AuthContext', () => ({
  useAuth: jest.fn(),
}));

describe('useJobTierAccess', () => {
  beforeEach(() => {
    jest.clearAllMocks();
  });

  test('Starter user can browse, apply, bookmark', () => {
    useFeatureFlags.mockReturnValue({ data: { jobs_enabled: true, job_alerts_enabled: true } });
    useAuth.mockReturnValue({ profile: { plan: 'starter' } });

    const { result } = renderHook(() => useJobTierAccess());

    expect(result.current.canBrowseJobs).toBe(true);
    expect(result.current.canApplyToJobs).toBe(true);
    expect(result.current.canBookmarkJobs).toBe(true);
    expect(result.current.canUseJobAlerts).toBe(false);
    expect(result.current.canUseAiJobAssistant).toBe(false);
  });

  test('Plus user can use job alerts and offer letters', () => {
    useFeatureFlags.mockReturnValue({
      data: {
        jobs_enabled: true,
        job_alerts_enabled: true,
        priority_job_alerts_enabled: true,
        offer_letters_enabled: true,
      },
    });
    useAuth.mockReturnValue({ profile: { plan: 'plus' } });

    const { result } = renderHook(() => useJobTierAccess());

    expect(result.current.canUseJobAlerts).toBe(true);
    expect(result.current.canUsePriorityAlerts).toBe(true);
    expect(result.current.canUseOfferLetters).toBe(true);
    expect(result.current.canUseAiJobAssistant).toBe(false);
  });

  test('Enterprise user can use AI assistant', () => {
    useFeatureFlags.mockReturnValue({
      data: {
        jobs_enabled: true,
        ai_features_enabled: true,
      },
    });
    useAuth.mockReturnValue({ profile: { plan: 'enterprise' } });

    const { result } = renderHook(() => useJobTierAccess());

    expect(result.current.canUseAiJobAssistant).toBe(true);
  });

  test('falls back to starter when plan is missing', () => {
    useFeatureFlags.mockReturnValue({ data: {} });
    useAuth.mockReturnValue({ profile: {} });

    const { result } = renderHook(() => useJobTierAccess());

    expect(result.current.userTier).toBe('starter');
    expect(result.current.canUseJobAlerts).toBe(false);
  });

  test('respects feature flags even for high tiers', () => {
    useFeatureFlags.mockReturnValue({
      data: { jobs_enabled: true, job_alerts_enabled: false },
    });
    useAuth.mockReturnValue({ profile: { plan: 'plus' } });

    const { result } = renderHook(() => useJobTierAccess());

    expect(result.current.canUseJobAlerts).toBe(false);
  });
});
