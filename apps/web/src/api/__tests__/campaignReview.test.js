/**
 * Campaign Review Workflow — Unit Tests
 * P1-11: Campaign review workflow not tested with all decision types
 * @QAEngineer
 *
 * Verifies:
 * - reviewCampaign with decision='approve'
 * - reviewCampaign with decision='reject'
 * - reviewCampaign with decision='request_changes'
 * - submitCampaignContribution success + error
 * - fetchGroupCampaigns
 * - Admin guard (requireAdmin) is enforced
 */

import {
  reviewCampaign,
  submitCampaignContribution,
  fetchGroupCampaigns,
  verifyCampaignContribution,
} from '../campaigns';
import { supabase } from '../../utils/supabase';

jest.mock('../../utils/supabase', () => ({
  supabase: {
    auth: {
      getUser: jest.fn(),
    },
    from: jest.fn(),
    rpc: jest.fn(),
  },
}));

beforeEach(() => {
  jest.clearAllMocks();

  // Default: authenticated admin user
  supabase.auth.getUser.mockResolvedValue({
    data: { user: { id: 'admin-1' } },
  });

  // Default: profiles lookup returns admin role
  supabase.from.mockImplementation((table) => {
    if (table === 'profiles') {
      return {
        select: jest.fn(() => ({
          eq: jest.fn(() => ({
            maybeSingle: jest.fn().mockResolvedValue({
              data: { role: 'admin' },
              error: null,
            }),
          })),
        })),
      };
    }
    return {
      select: jest.fn(() => ({
        eq: jest.fn(() => ({
          order: jest.fn().mockResolvedValue({ data: [], error: null }),
        })),
      })),
    };
  });
});

// ---------------------------------------------------------------------------
// Helper: verify requireAdmin was called (profiles lookup + auth check)
// ---------------------------------------------------------------------------

function expectRequireAdminCalled() {
  const profileCalls = supabase.from.mock.calls.filter((c) => c[0] === 'profiles');
  expect(profileCalls.length).toBeGreaterThanOrEqual(1);
  expect(supabase.auth.getUser).toHaveBeenCalled();
}

// ---------------------------------------------------------------------------
// reviewCampaign — all decision types
// ---------------------------------------------------------------------------

describe('P1-11: reviewCampaign — all decision types', () => {
  it('decision=approve: calls review_campaign RPC with p_decision=approve', async () => {
    supabase.rpc.mockResolvedValue({ data: { id: 'camp-1', status: 'active' }, error: null });

    const result = await reviewCampaign({
      campaignId: 'camp-1',
      decision: 'approve',
      notes: 'Looks good',
    });

    expect(supabase.rpc).toHaveBeenCalledWith('review_campaign', {
      p_campaign_id: 'camp-1',
      p_decision: 'approve',
      p_notes: 'Looks good',
    });
    expect(result).toEqual({ id: 'camp-1', status: 'active' });
    expectRequireAdminCalled();
  });

  it('decision=reject: calls review_campaign RPC with p_decision=reject', async () => {
    supabase.rpc.mockResolvedValue({ data: { id: 'camp-2', status: 'rejected' }, error: null });

    const result = await reviewCampaign({
      campaignId: 'camp-2',
      decision: 'reject',
      notes: 'Violates guidelines',
    });

    expect(supabase.rpc).toHaveBeenCalledWith('review_campaign', {
      p_campaign_id: 'camp-2',
      p_decision: 'reject',
      p_notes: 'Violates guidelines',
    });
    expect(result).toEqual({ id: 'camp-2', status: 'rejected' });
  });

  it('decision=request_changes: calls review_campaign RPC with p_decision=request_changes', async () => {
    supabase.rpc.mockResolvedValue({
      data: { id: 'camp-3', status: 'changes_requested' },
      error: null,
    });

    const result = await reviewCampaign({
      campaignId: 'camp-3',
      decision: 'request_changes',
      notes: 'Please add compliance disclaimer',
    });

    expect(supabase.rpc).toHaveBeenCalledWith('review_campaign', {
      p_campaign_id: 'camp-3',
      p_decision: 'request_changes',
      p_notes: 'Please add compliance disclaimer',
    });
    expect(result).toEqual({ id: 'camp-3', status: 'changes_requested' });
  });

  it('passes null notes when not provided', async () => {
    supabase.rpc.mockResolvedValue({ data: null, error: null });

    await reviewCampaign({ campaignId: 'camp-4', decision: 'approve' });

    expect(supabase.rpc).toHaveBeenCalledWith('review_campaign', {
      p_campaign_id: 'camp-4',
      p_decision: 'approve',
      p_notes: null,
    });
  });

  it('trims whitespace from notes', async () => {
    supabase.rpc.mockResolvedValue({ data: null, error: null });

    await reviewCampaign({
      campaignId: 'camp-5',
      decision: 'approve',
      notes: '  approved  ',
    });

    expect(supabase.rpc).toHaveBeenCalledWith('review_campaign', {
      p_campaign_id: 'camp-5',
      p_decision: 'approve',
      p_notes: 'approved',
    });
  });

  it('passes null notes when notes is only whitespace', async () => {
    supabase.rpc.mockResolvedValue({ data: null, error: null });

    await reviewCampaign({
      campaignId: 'camp-6',
      decision: 'approve',
      notes: '   ',
    });

    expect(supabase.rpc).toHaveBeenCalledWith('review_campaign', {
      p_campaign_id: 'camp-6',
      p_decision: 'approve',
      p_notes: null,
    });
  });

  it('throws if RPC returns an error', async () => {
    supabase.rpc.mockResolvedValue({
      data: null,
      error: { message: 'Campaign not found' },
    });

    await expect(
      reviewCampaign({ campaignId: 'camp-x', decision: 'approve' })
    ).rejects.toMatchObject({ message: 'Campaign not found' });
  });

  it('throws ADMIN_REQUIRED if user is not admin', async () => {
    supabase.from.mockImplementation((table) => {
      if (table === 'profiles') {
        return {
          select: jest.fn(() => ({
            eq: jest.fn(() => ({
              maybeSingle: jest.fn().mockResolvedValue({
                data: { role: 'member' },
                error: null,
              }),
            })),
          })),
        };
      }
      return { select: jest.fn() };
    });

    await expect(
      reviewCampaign({ campaignId: 'camp-7', decision: 'approve' })
    ).rejects.toThrow('Admin access required');
  });
});

// ---------------------------------------------------------------------------
// submitCampaignContribution — success + error
// ---------------------------------------------------------------------------

describe('P1-11: submitCampaignContribution', () => {
  it('calls submit_campaign_contribution RPC with correct params', async () => {
    supabase.rpc.mockResolvedValue({ data: { id: 'contrib-1' }, error: null });

    const result = await submitCampaignContribution({
      campaignId: 'camp-1',
      amount: 500,
      isAnonymous: false,
      contributorNote: 'Great cause',
      proofReference: 'TXN123',
      proofUploadUrl: 'https://example.com/proof.png',
    });

    expect(supabase.rpc).toHaveBeenCalledWith('submit_campaign_contribution', {
      p_campaign_id: 'camp-1',
      p_amount: 500,
      p_is_anonymous: false,
      p_donor_note: 'Great cause',
      p_proof_reference: 'TXN123',
      p_proof_upload_url: 'https://example.com/proof.png',
    });
    expect(result).toEqual({ id: 'contrib-1' });
  });

  it('defaults isAnonymous to false when not provided', async () => {
    supabase.rpc.mockResolvedValue({ data: null, error: null });

    await submitCampaignContribution({
      campaignId: 'camp-2',
      amount: 1000,
    });

    expect(supabase.rpc).toHaveBeenCalledWith('submit_campaign_contribution', {
      p_campaign_id: 'camp-2',
      p_amount: 1000,
      p_is_anonymous: false,
      p_donor_note: null,
      p_proof_reference: null,
      p_proof_upload_url: null,
    });
  });

  it('passes isAnonymous=true correctly', async () => {
    supabase.rpc.mockResolvedValue({ data: null, error: null });

    await submitCampaignContribution({
      campaignId: 'camp-3',
      amount: 250,
      isAnonymous: true,
    });

    expect(supabase.rpc).toHaveBeenCalledWith('submit_campaign_contribution', {
      p_campaign_id: 'camp-3',
      p_amount: 250,
      p_is_anonymous: true,
      p_donor_note: null,
      p_proof_reference: null,
      p_proof_upload_url: null,
    });
  });

  it('trims contributorNote and proofReference', async () => {
    supabase.rpc.mockResolvedValue({ data: null, error: null });

    await submitCampaignContribution({
      campaignId: 'camp-4',
      amount: 100,
      contributorNote: '  my note  ',
      proofReference: '  REF001  ',
    });

    expect(supabase.rpc).toHaveBeenCalledWith('submit_campaign_contribution', {
      p_campaign_id: 'camp-4',
      p_amount: 100,
      p_is_anonymous: false,
      p_donor_note: 'my note',
      p_proof_reference: 'REF001',
      p_proof_upload_url: null,
    });
  });

  it('throws if RPC returns an error', async () => {
    supabase.rpc.mockResolvedValue({
      data: null,
      error: { message: 'Campaign is not active' },
    });

    await expect(
      submitCampaignContribution({ campaignId: 'camp-x', amount: 100 })
    ).rejects.toMatchObject({ message: 'Campaign is not active' });
  });
});

// ---------------------------------------------------------------------------
// verifyCampaignContribution — admin verification
// ---------------------------------------------------------------------------

describe('P1-11: verifyCampaignContribution', () => {
  it('calls verify_campaign_contribution RPC with decision', async () => {
    supabase.rpc.mockResolvedValue({ data: { id: 'contrib-1', status: 'admin_verified' }, error: null });

    const result = await verifyCampaignContribution({
      contributionId: 'contrib-1',
      decision: 'verify',
      notes: 'Proof confirmed',
    });

    expect(supabase.rpc).toHaveBeenCalledWith('verify_campaign_contribution', {
      p_contribution_id: 'contrib-1',
      p_decision: 'verify',
      p_notes: 'Proof confirmed',
    });
    expect(result).toEqual({ id: 'contrib-1', status: 'admin_verified' });
    expectRequireAdminCalled();
  });

  it('passes null notes when not provided', async () => {
    supabase.rpc.mockResolvedValue({ data: null, error: null });

    await verifyCampaignContribution({
      contributionId: 'contrib-2',
      decision: 'reject',
    });

    expect(supabase.rpc).toHaveBeenCalledWith('verify_campaign_contribution', {
      p_contribution_id: 'contrib-2',
      p_decision: 'reject',
      p_notes: null,
    });
  });
});

// ---------------------------------------------------------------------------
// fetchGroupCampaigns
// ---------------------------------------------------------------------------

describe('fetchGroupCampaigns', () => {
  it('queries group_campaigns filtered by group_id ordered by created_at desc', async () => {
    const mockCampaigns = [
      { id: 'c1', group_id: 'grp-1', title: 'Campaign A' },
      { id: 'c2', group_id: 'grp-1', title: 'Campaign B' },
    ];

    const query = {
      select: jest.fn(() => query),
      eq: jest.fn(() => query),
      order: jest.fn().mockResolvedValue({ data: mockCampaigns, error: null }),
    };
    supabase.from.mockReturnValue(query);

    const result = await fetchGroupCampaigns('grp-1');

    expect(supabase.from).toHaveBeenCalledWith('group_campaigns');
    expect(query.eq).toHaveBeenCalledWith('group_id', 'grp-1');
    expect(query.order).toHaveBeenCalledWith('created_at', { ascending: false });
    expect(result).toEqual(mockCampaigns);
  });

  it('returns empty array when data is null', async () => {
    const query = {
      select: jest.fn(() => query),
      eq: jest.fn(() => query),
      order: jest.fn().mockResolvedValue({ data: null, error: null }),
    };
    supabase.from.mockReturnValue(query);

    const result = await fetchGroupCampaigns('grp-empty');

    expect(result).toEqual([]);
  });

  it('throws if query returns an error', async () => {
    const query = {
      select: jest.fn(() => query),
      eq: jest.fn(() => query),
      order: jest.fn().mockResolvedValue({ data: null, error: { message: 'RLS blocked' } }),
    };
    supabase.from.mockReturnValue(query);

    await expect(fetchGroupCampaigns('grp-x')).rejects.toMatchObject({ message: 'RLS blocked' });
  });
});
