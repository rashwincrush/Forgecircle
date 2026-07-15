/**
 * Alumni Giving API — Unit Tests
 * P0-3 — @QAEngineer
 *
 * Verifies that each exported function calls the correct RPC name,
 * returns data on success, and throws on error.
 */

import {
  createAlumniGivingItem,
  listActiveAlumniGivingItems,
  submitAlumniGivingContribution,
  verifyAlumniGivingContribution,
  confirmAlumniGivingContribution,
} from '../alumniGiving';
import { supabase } from '../../utils/supabase';

jest.mock('../../utils/supabase', () => ({
  supabase: {
    rpc: jest.fn(),
  },
}));

// Let the real featureFlagErrorMap run — it is a pure function.
jest.mock('../apiHelpers', () => ({
  withErrorHandler: (fn) => async (...args) => {
    try {
      const data = await fn(...args);
      return { data, error: null };
    } catch (error) {
      return { data: null, error: { message: String(error?.message || error), code: 'INTERNAL_ERROR' } };
    }
  },
}));

beforeEach(() => {
  jest.clearAllMocks();
});

// ---------------------------------------------------------------------------
// createAlumniGivingItem
// ---------------------------------------------------------------------------

describe('createAlumniGivingItem', () => {
  it('calls create_alumni_giving_item RPC and returns data on success', async () => {
    const mockItem = { id: 'item-1', title: 'Scholarship Fund' };
    supabase.rpc.mockResolvedValue({ data: mockItem, error: null });

    const result = await createAlumniGivingItem({
      title: 'Scholarship Fund',
      purposeType: 'institution_general',
      goalAmount: 100000,
      currency: 'INR',
    });

    expect(result).toEqual(mockItem);
    expect(supabase.rpc).toHaveBeenCalledWith(
      'create_alumni_giving_item',
      expect.objectContaining({
        p_title: 'Scholarship Fund',
        p_purpose_type: 'institution_general',
        p_goal_amount: 100000,
        p_currency: 'INR',
      })
    );
  });

  it('throws when the RPC returns an error', async () => {
    supabase.rpc.mockResolvedValue({
      data: null,
      error: { message: 'Permission denied' },
    });

    try {
      await createAlumniGivingItem({ title: 'Fund' });
      throw new Error('Should have thrown');
    } catch (e) {
      expect(String(e.message || e)).toContain('Permission denied');
    }
  });

  it('maps feature-flag denied errors to a friendly message with code', async () => {
    supabase.rpc.mockResolvedValue({
      data: null,
      error: { message: 'Feature alumni_giving is not enabled' },
    });

    await expect(
      createAlumniGivingItem({ title: 'Fund' })
    ).rejects.toThrow(/currently disabled/i);
  });
});

// ---------------------------------------------------------------------------
// listActiveAlumniGivingItems
// ---------------------------------------------------------------------------

describe('listActiveAlumniGivingItems', () => {
  it('calls list_active_alumni_giving_items_with_stats RPC and returns data', async () => {
    const mockItems = [
      { id: 'item-1', title: 'Fund A', total_raised: 5000 },
      { id: 'item-2', title: 'Fund B', total_raised: 3000 },
    ];
    supabase.rpc.mockResolvedValue({ data: mockItems, error: null });

    const result = await listActiveAlumniGivingItems();

    expect(result).toEqual(mockItems);
    expect(supabase.rpc).toHaveBeenCalledWith('list_active_alumni_giving_items_with_stats');
  });

  it('returns empty array when RPC returns null data', async () => {
    supabase.rpc.mockResolvedValue({ data: null, error: null });

    const result = await listActiveAlumniGivingItems();
    expect(result).toEqual([]);
  });

  it('throws when the RPC returns an error', async () => {
    supabase.rpc.mockResolvedValue({
      data: null,
      error: { message: 'Network failure' },
    });

    try {
      await listActiveAlumniGivingItems();
      throw new Error('Should have thrown');
    } catch (e) {
      expect(String(e.message || e)).toContain('Network failure');
    }
  });
});

// ---------------------------------------------------------------------------
// submitAlumniGivingContribution
// ---------------------------------------------------------------------------

describe('submitAlumniGivingContribution', () => {
  it('calls submit_alumni_giving_contribution RPC with correct params', async () => {
    const mockResult = { id: 'contrib-1', status: 'pending_verification' };
    supabase.rpc.mockResolvedValue({ data: mockResult, error: null });

    const result = await submitAlumniGivingContribution({
      givingItemId: 'item-1',
      amount: 5000,
      proofReference: 'TXN12345',
      isAnonymous: false,
      contributorNote: 'Keep up the good work',
    });

    expect(result).toEqual(mockResult);
    expect(supabase.rpc).toHaveBeenCalledWith(
      'submit_alumni_giving_contribution',
      expect.objectContaining({
        p_giving_item_id: 'item-1',
        p_amount: 5000,
        p_proof_reference: 'TXN12345',
        p_is_anonymous: false,
        p_contributor_note: 'Keep up the good work',
      })
    );
  });

  it('throws when the RPC returns an error', async () => {
    supabase.rpc.mockResolvedValue({
      data: null,
      error: { message: 'Invalid amount' },
    });

    try {
      await submitAlumniGivingContribution({ givingItemId: 'item-1', amount: -100 });
      throw new Error('Should have thrown');
    } catch (e) {
      expect(String(e.message || e)).toContain('Invalid amount');
    }
  });
});

// ---------------------------------------------------------------------------
// verifyAlumniGivingContribution
// ---------------------------------------------------------------------------

describe('verifyAlumniGivingContribution', () => {
  it('calls verify_alumni_giving_contribution RPC with correct params', async () => {
    const mockResult = { id: 'contrib-1', status: 'verified' };
    supabase.rpc.mockResolvedValue({ data: mockResult, error: null });

    const result = await verifyAlumniGivingContribution({
      contributionId: 'contrib-1',
      decision: 'approved',
      notes: 'Proof verified',
    });

    expect(result).toEqual(mockResult);
    expect(supabase.rpc).toHaveBeenCalledWith(
      'verify_alumni_giving_contribution',
      expect.objectContaining({
        p_contribution_id: 'contrib-1',
        p_decision: 'approved',
        p_notes: 'Proof verified',
      })
    );
  });

  it('throws when the RPC returns an error', async () => {
    supabase.rpc.mockResolvedValue({
      data: null,
      error: { message: 'Already verified' },
    });

    try {
      await verifyAlumniGivingContribution({ contributionId: 'contrib-1', decision: 'approved' });
      throw new Error('Should have thrown');
    } catch (e) {
      expect(String(e.message || e)).toContain('Already verified');
    }
  });
});

// ---------------------------------------------------------------------------
// confirmAlumniGivingContribution
// ---------------------------------------------------------------------------

describe('confirmAlumniGivingContribution', () => {
  it('calls confirm_alumni_giving_contribution RPC with correct params', async () => {
    const mockResult = { id: 'contrib-1', status: 'confirmed' };
    supabase.rpc.mockResolvedValue({ data: mockResult, error: null });

    const result = await confirmAlumniGivingContribution({ contributionId: 'contrib-1' });

    expect(result).toEqual(mockResult);
    expect(supabase.rpc).toHaveBeenCalledWith(
      'confirm_alumni_giving_contribution',
      expect.objectContaining({
        p_contribution_id: 'contrib-1',
      })
    );
  });

  it('throws when the RPC returns an error', async () => {
    supabase.rpc.mockResolvedValue({
      data: null,
      error: { message: 'Cannot confirm' },
    });

    try {
      await confirmAlumniGivingContribution({ contributionId: 'contrib-1' });
      throw new Error('Should have thrown');
    } catch (e) {
      expect(String(e.message || e)).toContain('Cannot confirm');
    }
  });
});
