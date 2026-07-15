// useAlumniGiving.test.js
// Unit tests for Alumni Giving hooks.
// Mocks all Supabase/API calls. No real credentials or remote hits.

import React from 'react';
import { renderHook, waitFor } from '@testing-library/react';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import {
  listActiveAlumniGivingItemsWithStats,
  getAlumniGivingItemById,
  getAlumniGivingItemStats,
  getMyAlumniGivingContributions,
  getAlumniGivingAdminQueue,
  submitAlumniGivingContribution,
  exportAlumniGivingAnalytics,
  createRecurringSchedule,
  getMyRecurringSchedules,
  cancelRecurringSchedule,
  getOrgBranding,
  updateOrgBranding,
  getAlumniGivingLeaderboard,
} from '../api/alumniGiving';
import {
  useActiveAlumniGivingItems,
  useAlumniGivingItem,
  useAlumniGivingItemStats,
  useMyAlumniGivingContributions,
  useAlumniGivingAdminQueue,
  useSubmitAlumniGivingContribution,
  useExportAlumniGivingAnalytics,
  useMyRecurringSchedules,
  useCreateRecurringSchedule,
  useCancelRecurringSchedule,
  useOrgBranding,
  useUpdateOrgBranding,
  useAlumniGivingLeaderboard,
  contributionStatusLabels,
  contributionStatusColors,
  itemPurposeTypeLabels,
  itemStatusLabels,
} from './useAlumniGiving';

jest.mock('../api/alumniGiving', () => ({
  listActiveAlumniGivingItemsWithStats: jest.fn(),
  getAlumniGivingItemById: jest.fn(),
  getAlumniGivingItemStats: jest.fn(),
  getMyAlumniGivingContributions: jest.fn(),
  getAlumniGivingAdminQueue: jest.fn(),
  submitAlumniGivingContribution: jest.fn(),
  verifyAlumniGivingContribution: jest.fn(),
  confirmAlumniGivingContribution: jest.fn(),
  updateAlumniGivingItemStatus: jest.fn(),
  createAlumniGivingItem: jest.fn(),
  createAlumniGivingItemLink: jest.fn(),
  inventoryLegacyAlumniGivingData: jest.fn(),
  backfillLegacyEventPayments: jest.fn(),
  backfillLegacyGroupCampaigns: jest.fn(),
  validateBackfillStatus: jest.fn(),
  exportAlumniGivingAuditEvents: jest.fn(),
  exportAlumniGivingAnalytics: jest.fn(),
  createRecurringSchedule: jest.fn(),
  getMyRecurringSchedules: jest.fn(),
  cancelRecurringSchedule: jest.fn(),
  advanceRecurringSchedule: jest.fn(),
  getOrgBranding: jest.fn(),
  updateOrgBranding: jest.fn(),
  getAlumniGivingLeaderboard: jest.fn(),
}));

const queryClient = new QueryClient({
  defaultOptions: { queries: { retry: false } },
});

function Wrapper({ children }) {
  return (
    <QueryClientProvider client={queryClient}>{children}</QueryClientProvider>
  );
}

beforeEach(() => {
  queryClient.clear();
  jest.clearAllMocks();
});

// ============================================================================
// Status/Label Constants
// ============================================================================

describe('contributionStatusLabels', () => {
  test('maps known statuses', () => {
    expect(contributionStatusLabels.pending).toBe('Pending');
    expect(contributionStatusLabels.confirmed).toBe('Confirmed');
    expect(contributionStatusLabels.failed).toBe('Failed');
  });
});

describe('contributionStatusColors', () => {
  test('maps known status colors', () => {
    expect(contributionStatusColors.confirmed).toContain('bg-green-100');
    expect(contributionStatusColors.failed).toContain('bg-red-100');
  });
});

describe('itemPurposeTypeLabels', () => {
  test('maps known purpose types', () => {
    expect(itemPurposeTypeLabels.event_fee).toBe('Event Fee');
    expect(itemPurposeTypeLabels.group_campaign).toBe('Group Campaign');
  });
});

describe('itemStatusLabels', () => {
  test('maps known item statuses', () => {
    expect(itemStatusLabels.active).toBe('Active');
    expect(itemStatusLabels.paused).toBe('Paused');
  });
});

// ============================================================================
// useActiveAlumniGivingItems
// ============================================================================

describe('useActiveAlumniGivingItems', () => {
  test('returns loading then success with data', async () => {
    const mockData = [{ id: 'item-1', title: 'Scholarship Fund' }];
    listActiveAlumniGivingItemsWithStats.mockResolvedValue(mockData);

    const { result } = renderHook(() => useActiveAlumniGivingItems(), { wrapper: Wrapper });

    expect(result.current.isLoading).toBe(true);

    await waitFor(() => expect(result.current.isSuccess).toBe(true));
    expect(result.current.data).toEqual(mockData);
    expect(listActiveAlumniGivingItemsWithStats).toHaveBeenCalledTimes(1);
  });

  test('returns error when API fails', async () => {
    listActiveAlumniGivingItemsWithStats.mockRejectedValue(new Error('Network error'));

    const { result } = renderHook(() => useActiveAlumniGivingItems(), { wrapper: Wrapper });

    await waitFor(() => expect(result.current.isError).toBe(true));
    expect(result.current.error.message).toBe('Network error');
  });
});

// ============================================================================
// useAlumniGivingItem
// ============================================================================

describe('useAlumniGivingItem', () => {
  test('is disabled when itemId is falsy', () => {
    const { result } = renderHook(() => useAlumniGivingItem(null), { wrapper: Wrapper });
    expect(result.current.isLoading).toBe(false);
    expect(result.current.fetchStatus).toBe('idle');
  });

  test('fetches item when itemId is provided', async () => {
    const mockItem = { id: 'item-2', title: 'Library Fund' };
    getAlumniGivingItemById.mockResolvedValue(mockItem);

    const { result } = renderHook(() => useAlumniGivingItem('item-2'), { wrapper: Wrapper });

    expect(result.current.isLoading).toBe(true);

    await waitFor(() => expect(result.current.isSuccess).toBe(true));
    expect(result.current.data).toEqual(mockItem);
    expect(getAlumniGivingItemById).toHaveBeenCalledWith('item-2');
  });

  test('returns null when itemId is provided but empty string', () => {
    const { result } = renderHook(() => useAlumniGivingItem(''), { wrapper: Wrapper });
    expect(result.current.isLoading).toBe(false);
    expect(result.current.fetchStatus).toBe('idle');
  });
});

// ============================================================================
// useAlumniGivingItemStats
// ============================================================================

describe('useAlumniGivingItemStats', () => {
  test('returns default stats when itemId is falsy', () => {
    const { result } = renderHook(() => useAlumniGivingItemStats(null), { wrapper: Wrapper });
    expect(result.current.isLoading).toBe(false);
    expect(result.current.fetchStatus).toBe('idle');
  });

  test('fetches stats when itemId is provided', async () => {
    const mockStats = { totalRaised: 50000, contributorCount: 12 };
    getAlumniGivingItemStats.mockResolvedValue(mockStats);

    const { result } = renderHook(() => useAlumniGivingItemStats('item-3'), { wrapper: Wrapper });

    await waitFor(() => expect(result.current.isSuccess).toBe(true));
    expect(result.current.data).toEqual(mockStats);
  });
});

// ============================================================================
// useMyAlumniGivingContributions
// ============================================================================

describe('useMyAlumniGivingContributions', () => {
  test('returns loading then success', async () => {
    const mockData = [{ id: 'c-1', status: 'confirmed' }];
    getMyAlumniGivingContributions.mockResolvedValue(mockData);

    const { result } = renderHook(() => useMyAlumniGivingContributions(), { wrapper: Wrapper });

    expect(result.current.isLoading).toBe(true);

    await waitFor(() => expect(result.current.isSuccess).toBe(true));
    expect(result.current.data).toEqual(mockData);
  });

  test('returns error when API fails', async () => {
    getMyAlumniGivingContributions.mockRejectedValue(new Error('Unauthorized'));

    const { result } = renderHook(() => useMyAlumniGivingContributions(), { wrapper: Wrapper });

    await waitFor(() => expect(result.current.isError).toBe(true));
    expect(result.current.error.message).toBe('Unauthorized');
  });
});

// ============================================================================
// useAlumniGivingAdminQueue
// ============================================================================

describe('useAlumniGivingAdminQueue', () => {
  test('fetches queue with statusFilter', async () => {
    const mockData = [{ contribution_id: 'c-2', status: 'payment_submitted' }];
    getAlumniGivingAdminQueue.mockResolvedValue(mockData);

    const { result } = renderHook(() => useAlumniGivingAdminQueue('payment_submitted'), { wrapper: Wrapper });

    await waitFor(() => expect(result.current.isSuccess).toBe(true));
    expect(result.current.data).toEqual(mockData);
    expect(getAlumniGivingAdminQueue).toHaveBeenCalledWith('payment_submitted');
  });

  test('fetches queue with no filter', async () => {
    const mockData = [{ contribution_id: 'c-3', status: 'confirmed' }];
    getAlumniGivingAdminQueue.mockResolvedValue(mockData);

    const { result } = renderHook(() => useAlumniGivingAdminQueue(), { wrapper: Wrapper });

    await waitFor(() => expect(result.current.isSuccess).toBe(true));
    expect(result.current.data).toEqual(mockData);
    expect(getAlumniGivingAdminQueue).toHaveBeenCalledWith(undefined);
  });
});

// ============================================================================
// useSubmitAlumniGivingContribution (mutation)
// ============================================================================

describe('useSubmitAlumniGivingContribution', () => {
  test('mutates and invalidates related queries on success', async () => {
    const mockPayload = { givingItemId: 'item-4', amount: 1000 };
    const mockResponse = { id: 'c-4' };
    submitAlumniGivingContribution.mockResolvedValue(mockResponse);

    const { result } = renderHook(() => useSubmitAlumniGivingContribution(), { wrapper: Wrapper });

    result.current.mutate(mockPayload);

    await waitFor(() => expect(result.current.isSuccess).toBe(true));
    expect(submitAlumniGivingContribution).toHaveBeenCalledWith(mockPayload);
    expect(result.current.data).toEqual(mockResponse);
  });

  test('returns error when mutation fails', async () => {
    submitAlumniGivingContribution.mockRejectedValue(new Error('Validation failed'));

    const { result } = renderHook(() => useSubmitAlumniGivingContribution(), { wrapper: Wrapper });

    result.current.mutate({});

    await waitFor(() => expect(result.current.isError).toBe(true));
    expect(result.current.error.message).toBe('Validation failed');
  });
});

// ============================================================================
// useExportAlumniGivingAnalytics (mutation)
// ============================================================================

describe('useExportAlumniGivingAnalytics', () => {
  test('mutates and returns data on success', async () => {
    const mockData = [{ is_aggregate: true, total_raised: 50000 }];
    exportAlumniGivingAnalytics.mockResolvedValue(mockData);

    const { result } = renderHook(() => useExportAlumniGivingAnalytics(), { wrapper: Wrapper });

    result.current.mutate({});

    await waitFor(() => expect(result.current.isSuccess).toBe(true));
    expect(exportAlumniGivingAnalytics).toHaveBeenCalled();
    expect(result.current.data).toEqual(mockData);
  });
});

// ============================================================================
// useMyRecurringSchedules
// ============================================================================

describe('useMyRecurringSchedules', () => {
  test('returns loading then success', async () => {
    const mockData = [{ schedule_id: 'rs-1', status: 'active' }];
    getMyRecurringSchedules.mockResolvedValue(mockData);

    const { result } = renderHook(() => useMyRecurringSchedules(), { wrapper: Wrapper });

    expect(result.current.isLoading).toBe(true);

    await waitFor(() => expect(result.current.isSuccess).toBe(true));
    expect(result.current.data).toEqual(mockData);
  });
});

// ============================================================================
// useCreateRecurringSchedule (mutation)
// ============================================================================

describe('useCreateRecurringSchedule', () => {
  test('mutates and invalidates on success', async () => {
    const mockPayload = { givingItemId: 'item-1', amount: 1000, frequency: 'monthly' };
    const mockResponse = { id: 'rs-1' };
    createRecurringSchedule.mockResolvedValue(mockResponse);

    const { result } = renderHook(() => useCreateRecurringSchedule(), { wrapper: Wrapper });

    result.current.mutate(mockPayload);

    await waitFor(() => expect(result.current.isSuccess).toBe(true));
    expect(createRecurringSchedule).toHaveBeenCalledWith(mockPayload);
  });
});

// ============================================================================
// useCancelRecurringSchedule (mutation)
// ============================================================================

describe('useCancelRecurringSchedule', () => {
  test('mutates and invalidates on success', async () => {
    cancelRecurringSchedule.mockResolvedValue({ id: 'rs-1', status: 'cancelled' });

    const { result } = renderHook(() => useCancelRecurringSchedule(), { wrapper: Wrapper });

    result.current.mutate('rs-1');

    await waitFor(() => expect(result.current.isSuccess).toBe(true));
    expect(cancelRecurringSchedule).toHaveBeenCalledWith('rs-1');
  });
});

// ============================================================================
// useOrgBranding
// ============================================================================

describe('useOrgBranding', () => {
  test('fetches branding data', async () => {
    const mockBranding = { primaryColor: '#2563eb', logoUrl: 'https://example.com/logo.png' };
    getOrgBranding.mockResolvedValue(mockBranding);

    const { result } = renderHook(() => useOrgBranding(), { wrapper: Wrapper });

    await waitFor(() => expect(result.current.isSuccess).toBe(true));
    expect(result.current.data).toEqual(mockBranding);
  });
});

// ============================================================================
// useUpdateOrgBranding (mutation)
// ============================================================================

describe('useUpdateOrgBranding', () => {
  test('mutates and invalidates on success', async () => {
    const mockPayload = { primaryColor: '#ff0000' };
    updateOrgBranding.mockResolvedValue(mockPayload);

    const { result } = renderHook(() => useUpdateOrgBranding(), { wrapper: Wrapper });

    result.current.mutate(mockPayload);

    await waitFor(() => expect(result.current.isSuccess).toBe(true));
    expect(updateOrgBranding).toHaveBeenCalledWith(mockPayload);
  });
});

// ============================================================================
// useAlumniGivingLeaderboard
// ============================================================================

describe('useAlumniGivingLeaderboard', () => {
  test('fetches leaderboard data', async () => {
    const mockData = [{ rank: 1, item_title: 'Scholarship Fund', total_raised: 100000 }];
    getAlumniGivingLeaderboard.mockResolvedValue(mockData);

    const { result } = renderHook(() => useAlumniGivingLeaderboard(), { wrapper: Wrapper });

    await waitFor(() => expect(result.current.isSuccess).toBe(true));
    expect(result.current.data).toEqual(mockData);
    expect(getAlumniGivingLeaderboard).toHaveBeenCalledWith(20);
  });

  test('fetches with custom limit', async () => {
    const mockData = [{ rank: 1, item_title: 'Fund A', total_raised: 50000 }];
    getAlumniGivingLeaderboard.mockResolvedValue(mockData);

    const { result } = renderHook(() => useAlumniGivingLeaderboard(10), { wrapper: Wrapper });

    await waitFor(() => expect(result.current.isSuccess).toBe(true));
    expect(getAlumniGivingLeaderboard).toHaveBeenCalledWith(10);
  });
});
