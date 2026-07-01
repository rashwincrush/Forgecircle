/**
 * @fileoverview Unit tests for fetchOutcomeLeadershipSummary API wrapper
 * FC-OUTCOME-2-P0 — @QAEngineer
 */

import { fetchOutcomeLeadershipSummary } from '../admin';

const mockRpc = jest.fn();

jest.mock('../../utils/supabase', () => ({
  supabase: {
    rpc: (...args) => mockRpc(...args),
  },
}));

jest.mock('../../utils/withRetry', () => ({
  withRetry: async (fn, _opts) => fn(),
}));

describe('fetchOutcomeLeadershipSummary', () => {
  beforeEach(() => {
    jest.clearAllMocks();
  });

  test('calls get_outcome_leadership_summary RPC with no params', async () => {
    const expectedData = {
      total_alumni: 150,
      verified_alumni: 150,
      active_mentorships: 12,
      jobs_posted: 30,
      events_published: 8,
      verified_donation_total: 50000,
      donor_count: 25,
      mentor_sessions_completed: 45,
    };
    mockRpc.mockResolvedValue({ data: expectedData, error: null });
    const result = await fetchOutcomeLeadershipSummary();
    expect(mockRpc).toHaveBeenCalledWith('get_outcome_leadership_summary');
    expect(result.data).toEqual(expectedData);
    expect(result.error).toBeNull();
  });

  test('returns null data and error on RPC error', async () => {
    mockRpc.mockResolvedValue({ data: null, error: { message: 'Admin access required' } });
    const result = await fetchOutcomeLeadershipSummary();
    expect(result.data).toBeNull();
    expect(result.error).toEqual({ message: 'Admin access required' });
  });

  test('returns null data when RPC returns null', async () => {
    mockRpc.mockResolvedValue({ data: null, error: null });
    const result = await fetchOutcomeLeadershipSummary();
    expect(result.data).toBeNull();
    expect(result.error).toBeNull();
  });
});
