/**
 * alumniGiving.test.js
 *
 * Tests the Alumni Giving Hub API layer:
 * - createAlumniGivingItem calls rpc with correct params
 * - submitAlumniGivingContribution calls rpc with correct params
 * - getMyAlumniGivingContributions calls rpc
 * - updateAlumniGivingContribution calls rpc with p_contribution_id, p_contributor_note, p_is_anonymous (new function verification)
 * - deleteAlumniGivingContribution calls rpc with p_contribution_id (new function verification)
 * - throws error when rpc returns error
 */

// Mock supabase client — implementations set in beforeEach (resetMocks: true in jest config)
jest.mock('../../utils/supabase', () => ({
  supabase: { rpc: jest.fn() },
}));

// Mock featureFlagErrorMap (used by createAlumniGivingItem)
const mockMapFeatureFlagError = jest.fn();
jest.mock('../../utils/featureFlagErrorMap', () => ({
  mapFeatureFlagError: mockMapFeatureFlagError,
}));

const { supabase } = require('../../utils/supabase');
const {
  createAlumniGivingItem,
  submitAlumniGivingContribution,
  getMyAlumniGivingContributions,
  updateAlumniGivingContribution,
  deleteAlumniGivingContribution,
} = require('../alumniGiving');

describe('alumniGiving API', () => {
  beforeEach(() => {
    // Re-setup default implementations (resetMocks: true clears them)
    supabase.rpc.mockResolvedValue({ data: null, error: null });
    mockMapFeatureFlagError.mockReturnValue({
      isFlagDenied: false,
      isTierDenied: false,
      code: null,
      message: null,
    });
  });

  test('createAlumniGivingItem calls rpc with correct params', async () => {
    supabase.rpc.mockResolvedValue({ data: { id: 'item-1' }, error: null });

    const payload = {
      title: 'Scholarship Fund',
      description: 'Support deserving students',
      purposeType: 'scholarship',
      goalAmount: 500000,
      currency: 'INR',
      paymentMode: 'manual',
      manualInstructions: 'Transfer to account 12345',
      referenceLabel: 'Transaction ID',
      requiresProof: true,
      isRefundable: false,
      refundPolicy: 'Refunds within 30 days',
      allowAnonymous: true,
      allowStudents: true,
      allowEmployers: false,
      complianceDisclaimer: 'Tax deductible under 80G',
      startsAt: '2026-01-01',
      endsAt: '2026-12-31',
    };

    const result = await createAlumniGivingItem(payload);

    expect(supabase.rpc).toHaveBeenCalledWith('create_alumni_giving_item', {
      p_title: 'Scholarship Fund',
      p_description: 'Support deserving students',
      p_purpose_type: 'scholarship',
      p_goal_amount: 500000,
      p_currency: 'INR',
      p_payment_mode: 'manual',
      p_manual_instructions: 'Transfer to account 12345',
      p_reference_label: 'Transaction ID',
      p_requires_proof: true,
      p_is_refundable: false,
      p_refund_policy: 'Refunds within 30 days',
      p_allow_anonymous: true,
      p_allow_students: true,
      p_allow_employers: false,
      p_compliance_disclaimer: 'Tax deductible under 80G',
      p_starts_at: '2026-01-01',
      p_ends_at: '2026-12-31',
    });
    expect(result).toEqual({ id: 'item-1' });
  });

  test('submitAlumniGivingContribution calls rpc with correct params', async () => {
    supabase.rpc.mockResolvedValue({ data: { id: 'contrib-1' }, error: null });

    const params = {
      givingItemId: 'item-1',
      amount: 5000,
      proofReference: 'TXN-ABC123',
      isAnonymous: false,
      contributorNote: 'Proud to support',
      proofUploadUrl: 'https://example.com/proof.pdf',
    };

    const result = await submitAlumniGivingContribution(params);

    expect(supabase.rpc).toHaveBeenCalledWith('submit_alumni_giving_contribution', {
      p_giving_item_id: 'item-1',
      p_amount: 5000,
      p_proof_reference: 'TXN-ABC123',
      p_is_anonymous: false,
      p_contributor_note: 'Proud to support',
      p_proof_upload_url: 'https://example.com/proof.pdf',
    });
    expect(result).toEqual({ id: 'contrib-1' });
  });

  test('getMyAlumniGivingContributions calls rpc', async () => {
    const mockData = [
      { id: 'contrib-1', amount: 5000, status: 'pending' },
      { id: 'contrib-2', amount: 10000, status: 'verified' },
    ];
    supabase.rpc.mockResolvedValue({ data: mockData, error: null });

    const result = await getMyAlumniGivingContributions();

    expect(supabase.rpc).toHaveBeenCalledWith('get_my_alumni_giving_contributions');
    expect(result).toEqual(mockData);
  });

  test('updateAlumniGivingContribution calls rpc with p_contribution_id, p_contributor_note, p_is_anonymous (new function verification)', async () => {
    supabase.rpc.mockResolvedValue({ data: { id: 'contrib-1', status: 'updated' }, error: null });

    const params = {
      p_contribution_id: 'contrib-1',
      p_contributor_note: 'Updated note from contributor',
      p_is_anonymous: true,
    };

    const result = await updateAlumniGivingContribution(params);

    expect(supabase.rpc).toHaveBeenCalledWith('update_alumni_giving_contribution', {
      p_contribution_id: 'contrib-1',
      p_contributor_note: 'Updated note from contributor',
      p_is_anonymous: true,
    });
    expect(result).toEqual({ id: 'contrib-1', status: 'updated' });
  });

  test('deleteAlumniGivingContribution calls rpc with p_contribution_id (new function verification)', async () => {
    supabase.rpc.mockResolvedValue({ data: { id: 'contrib-1', deleted: true }, error: null });

    const params = {
      p_contribution_id: 'contrib-1',
    };

    const result = await deleteAlumniGivingContribution(params);

    expect(supabase.rpc).toHaveBeenCalledWith('delete_alumni_giving_contribution', {
      p_contribution_id: 'contrib-1',
    });
    expect(result).toEqual({ id: 'contrib-1', deleted: true });
  });

  test('throws error when rpc returns error', async () => {
    const mockError = { message: 'Permission denied', code: '42501' };
    supabase.rpc.mockResolvedValue({ data: null, error: mockError });

    await expect(getMyAlumniGivingContributions()).rejects.toEqual(mockError);
  });

  test('throws error when createAlumniGivingItem rpc returns error (non-flag)', async () => {
    const mockError = { message: 'Database error', code: 'PGRST123' };
    supabase.rpc.mockResolvedValue({ data: null, error: mockError });

    await expect(
      createAlumniGivingItem({ title: 'Test Fund' })
    ).rejects.toEqual(mockError);
  });

  test('throws friendly error when createAlumniGivingItem rpc returns feature-flag denial', async () => {
    mockMapFeatureFlagError.mockReturnValue({
      isFlagDenied: true,
      isTierDenied: false,
      code: 'FEATURE_DISABLED',
      message: 'This feature is currently disabled for your institution. Please contact your administrator.',
    });

    const mockError = { message: 'Feature alumni_giving is not enabled' };
    supabase.rpc.mockResolvedValue({ data: null, error: mockError });

    await expect(
      createAlumniGivingItem({ title: 'Test Fund' })
    ).rejects.toThrow('This feature is currently disabled for your institution. Please contact your administrator.');
  });
});
