/**
 * @fileoverview Unit tests for fetchPlacementOutcomeSummary API wrapper
 * FC-OUTCOME-3B — @QAEngineer
 */

import { fetchPlacementOutcomeSummary } from '../admin';

const mockRpc = jest.fn();

jest.mock('../../utils/supabase', () => ({
  supabase: {
    rpc: (...args) => mockRpc(...args),
  },
}));

jest.mock('../../utils/withRetry', () => ({
  withRetry: async (fn, _opts) => fn(),
}));

describe('fetchPlacementOutcomeSummary', () => {
  beforeEach(() => {
    jest.clearAllMocks();
  });

  const fullSummary = {
    total_eligible_students: 10,
    applied_students: 5,
    shortlisted_students: 3,
    interviewed_students: 2,
    offers_received: 2,
    final_placed_students: 1,
    placement_percentage: 10.0,
    department_wise: [],
    batch_wise: [],
    company_wise: [],
    unplaced_students: [],
  };

  test('calls get_placement_outcome_summary RPC with null params by default', async () => {
    mockRpc.mockResolvedValue({ data: fullSummary, error: null });
    const result = await fetchPlacementOutcomeSummary();
    expect(mockRpc).toHaveBeenCalledWith('get_placement_outcome_summary', {
      p_academic_year: null,
      p_department: null,
      p_batch: null,
    });
    expect(result).toEqual(fullSummary);
  });

  test('calls RPC with provided filters', async () => {
    mockRpc.mockResolvedValue({ data: fullSummary, error: null });
    await fetchPlacementOutcomeSummary({ academicYear: '2026-27', department: 'CSE', batch: '2024' });
    expect(mockRpc).toHaveBeenCalledWith('get_placement_outcome_summary', {
      p_academic_year: '2026-27',
      p_department: 'CSE',
      p_batch: '2024',
    });
  });

  test('throws on RPC error', async () => {
    mockRpc.mockResolvedValue({ data: null, error: new Error('Admin or placement officer access required') });
    await expect(fetchPlacementOutcomeSummary()).rejects.toThrow('Admin or placement officer access required');
  });

  test('returns null when RPC returns null', async () => {
    mockRpc.mockResolvedValue({ data: null, error: null });
    const result = await fetchPlacementOutcomeSummary();
    expect(result).toBeNull();
  });
});
