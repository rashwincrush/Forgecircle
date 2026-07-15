/**
 * @fileoverview Unit tests for useFeatureAccess (Phase 6 runtime enforcement)
 * Covers: RPC success, RPC auth/permission errors, fallback to legacy flags,
 *         loading state, and hook lifecycle.
 * Personas: @QAEngineer + @SecurityAudit
 * Date: 2026-07-13
 */

import { renderHook, waitFor } from '@testing-library/react';
import { useCanAccessFeature, useFeatureAccessChecker } from '../useFeatureAccess';
import { useFeatureFlags, useEntitledFeatures } from '../usePayments';
import { useAuth } from '../../contexts/AuthContext';
import { supabase } from '../../utils/supabase';

jest.mock('../usePayments', () => ({
  useFeatureFlags: jest.fn(),
  useEntitledFeatures: jest.fn(),
}));

jest.mock('../../contexts/AuthContext', () => ({
  useAuth: jest.fn(),
}));

jest.mock('../../utils/supabase', () => ({
  supabase: {
    rpc: jest.fn(),
  },
}));

// Mock useFeatureDependencies to avoid React Query setup
const { useFeatureDependencies } = require('../useFeatureDependencies');
jest.mock('../useFeatureDependencies', () => ({
  useFeatureDependencies: jest.fn(),
  useAllFeatureDependencies: jest.fn(),
}));

describe('useCanAccessFeature', () => {
  beforeEach(() => {
    jest.clearAllMocks();
    useFeatureFlags.mockReturnValue({ data: {}, isLoading: false, error: null });
    useEntitledFeatures.mockReturnValue({ data: {}, isLoading: false, error: null });
    useAuth.mockReturnValue({ user: { id: 'user-123' } });
    useFeatureDependencies.mockReturnValue({
      missingRequires: [],
      missingRecommends: [],
      isReady: true,
      isLoading: false,
    });
  });

  it('returns false while RPC is loading', () => {
    supabase.rpc.mockReturnValue(new Promise(() => {}));
    const { result } = renderHook(() => useCanAccessFeature('jobs_enabled'));
    expect(result.current.isEnabled).toBe(false);
    expect(result.current.isLoading).toBe(true);
  });

  it('returns true when RPC grants access', async () => {
    supabase.rpc.mockResolvedValue({ data: true, error: null });
    useFeatureFlags.mockReturnValue({ data: { jobs_enabled: true }, isLoading: false, error: null });

    const { result } = renderHook(() => useCanAccessFeature('jobs_enabled'));
    await waitFor(() => expect(result.current.isLoading).toBe(false));
    expect(result.current.isEnabled).toBe(true);
    expect(result.current.rpcResult).toBe(true);
  });

  it('returns false when RPC denies access', async () => {
    supabase.rpc.mockResolvedValue({ data: false, error: null });
    useFeatureFlags.mockReturnValue({ data: { jobs_enabled: true }, isLoading: false, error: null });

    const { result } = renderHook(() => useCanAccessFeature('jobs_enabled'));
    await waitFor(() => expect(result.current.isLoading).toBe(false));
    expect(result.current.isEnabled).toBe(false);
  });

  it('falls back to legacy feature flag when RPC errors with 42501', async () => {
    supabase.rpc.mockResolvedValue({
      data: null,
      error: { code: '42501', message: 'permission denied' },
    });
    useFeatureFlags.mockReturnValue({ data: { jobs_enabled: true }, isLoading: false, error: null });

    const { result } = renderHook(() => useCanAccessFeature('jobs_enabled'));
    await waitFor(() => expect(result.current.isLoading).toBe(false));
    expect(result.current.isEnabled).toBe(true);
    expect(result.current.error).not.toBeNull();
  });

  it('falls back to false when legacy flag is disabled and RPC errors', async () => {
    supabase.rpc.mockResolvedValue({
      data: null,
      error: { code: '42501', message: 'permission denied' },
    });
    useFeatureFlags.mockReturnValue({ data: { jobs_enabled: false }, isLoading: false, error: null });

    const { result } = renderHook(() => useCanAccessFeature('jobs_enabled'));
    await waitFor(() => expect(result.current.isLoading).toBe(false));
    expect(result.current.isEnabled).toBe(false);
  });

  it('falls back to entitledFeatures when RPC errors', async () => {
    supabase.rpc.mockResolvedValue({
      data: null,
      error: { status: 401, message: 'not authenticated' },
    });
    useEntitledFeatures.mockReturnValue({
      data: { jobs_enabled: true },
      isLoading: false,
      error: null,
    });

    const { result } = renderHook(() => useCanAccessFeature('jobs_enabled'));
    await waitFor(() => expect(result.current.isLoading).toBe(false));
    expect(result.current.isEnabled).toBe(true);
  });

  it('returns false when user is not authenticated', () => {
    useAuth.mockReturnValue({ user: null });
    supabase.rpc.mockResolvedValue({ data: true, error: null });

    const { result } = renderHook(() => useCanAccessFeature('jobs_enabled'));
    expect(result.current.isEnabled).toBe(false);
  });
});

describe('useFeatureAccessChecker', () => {
  beforeEach(() => {
    jest.clearAllMocks();
    useFeatureFlags.mockReturnValue({ data: {}, isLoading: false, error: null });
    useEntitledFeatures.mockReturnValue({ data: {}, isLoading: false, error: null });
    useAuth.mockReturnValue({ user: { id: 'user-123' } });
  });

  it('returns RPC result when granted', async () => {
    supabase.rpc.mockResolvedValue({ data: true, error: null });
    const { result } = renderHook(() => useFeatureAccessChecker());
    const enabled = await result.current('jobs_enabled');
    expect(enabled).toBe(true);
  });

  it('falls back to legacy flag when RPC errors', async () => {
    supabase.rpc.mockResolvedValue({ data: null, error: { code: '500' } });
    useFeatureFlags.mockReturnValue({ data: { jobs_enabled: true }, isLoading: false, error: null });

    const { result } = renderHook(() => useFeatureAccessChecker());
    const enabled = await result.current('jobs_enabled');
    expect(enabled).toBe(true);
  });

  it('returns false for empty flag', async () => {
    const { result } = renderHook(() => useFeatureAccessChecker());
    const enabled = await result.current('');
    expect(enabled).toBe(false);
  });
});
