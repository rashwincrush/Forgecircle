/**
 * Event Payment Refund Flow — Unit Tests
 * P1-12: Event payment refund flow not tested
 * @QAEngineer
 *
 * Verifies:
 * - verifyEventPayment with decision='approve' (verify)
 * - verifyEventPayment with decision='reject'
 * - verifyEventPayment with decision='refund'
 * - submitEventPayment success + error
 * - getEventPaymentInfo
 * - Admin guard (requireAdmin) is enforced for verify operations
 */

import {
  verifyEventPayment,
  submitEventPayment,
  getEventPaymentInfo,
  confirmEventPayment,
} from '../payments';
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
// Helper: verify requireAdmin was called
// ---------------------------------------------------------------------------

function expectRequireAdminCalled() {
  const profileCalls = supabase.from.mock.calls.filter((c) => c[0] === 'profiles');
  expect(profileCalls.length).toBeGreaterThanOrEqual(1);
  expect(supabase.auth.getUser).toHaveBeenCalled();
}

// ---------------------------------------------------------------------------
// verifyEventPayment — all decision types
// ---------------------------------------------------------------------------

describe('P1-12: verifyEventPayment — all decision types', () => {
  it("decision='verify': calls verify_event_payment RPC with p_decision='verify'", async () => {
    supabase.rpc.mockResolvedValue({
      data: { id: 'pay-1', status: 'admin_verified' },
      error: null,
    });

    const result = await verifyEventPayment({
      paymentId: 'pay-1',
      decision: 'verify',
      notes: 'Proof confirmed',
    });

    expect(supabase.rpc).toHaveBeenCalledWith('verify_event_payment', {
      p_payment_id: 'pay-1',
      p_decision: 'verify',
      p_notes: 'Proof confirmed',
    });
    expect(result).toEqual({ id: 'pay-1', status: 'admin_verified' });
    expectRequireAdminCalled();
  });

  it("decision='reject': calls verify_event_payment RPC with p_decision='reject'", async () => {
    supabase.rpc.mockResolvedValue({
      data: { id: 'pay-2', status: 'rejected' },
      error: null,
    });

    const result = await verifyEventPayment({
      paymentId: 'pay-2',
      decision: 'reject',
      notes: 'Invalid proof',
    });

    expect(supabase.rpc).toHaveBeenCalledWith('verify_event_payment', {
      p_payment_id: 'pay-2',
      p_decision: 'reject',
      p_notes: 'Invalid proof',
    });
    expect(result).toEqual({ id: 'pay-2', status: 'rejected' });
  });

  it("decision='refund': calls verify_event_payment RPC with p_decision='refund'", async () => {
    supabase.rpc.mockResolvedValue({
      data: { id: 'pay-3', status: 'refunded' },
      error: null,
    });

    const result = await verifyEventPayment({
      paymentId: 'pay-3',
      decision: 'refund',
      notes: 'Refund processed via bank transfer REF-001',
    });

    expect(supabase.rpc).toHaveBeenCalledWith('verify_event_payment', {
      p_payment_id: 'pay-3',
      p_decision: 'refund',
      p_notes: 'Refund processed via bank transfer REF-001',
    });
    expect(result).toEqual({ id: 'pay-3', status: 'refunded' });
  });

  it("decision='cancel': calls verify_event_payment RPC with p_decision='cancel'", async () => {
    supabase.rpc.mockResolvedValue({
      data: { id: 'pay-4', status: 'cancelled' },
      error: null,
    });

    const result = await verifyEventPayment({
      paymentId: 'pay-4',
      decision: 'cancel',
      notes: 'Event cancelled',
    });

    expect(supabase.rpc).toHaveBeenCalledWith('verify_event_payment', {
      p_payment_id: 'pay-4',
      p_decision: 'cancel',
      p_notes: 'Event cancelled',
    });
    expect(result).toEqual({ id: 'pay-4', status: 'cancelled' });
  });

  it('passes null notes when not provided', async () => {
    supabase.rpc.mockResolvedValue({ data: null, error: null });

    await verifyEventPayment({ paymentId: 'pay-5', decision: 'verify' });

    expect(supabase.rpc).toHaveBeenCalledWith('verify_event_payment', {
      p_payment_id: 'pay-5',
      p_decision: 'verify',
      p_notes: null,
    });
  });

  it('throws if RPC returns an error', async () => {
    supabase.rpc.mockResolvedValue({
      data: null,
      error: { message: 'Payment not found' },
    });

    await expect(
      verifyEventPayment({ paymentId: 'pay-x', decision: 'verify' })
    ).rejects.toMatchObject({ message: 'Payment not found' });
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
      verifyEventPayment({ paymentId: 'pay-6', decision: 'verify' })
    ).rejects.toThrow('Admin access required');
  });
});

// ---------------------------------------------------------------------------
// submitEventPayment — success + error
// ---------------------------------------------------------------------------

describe('P1-12: submitEventPayment', () => {
  it('calls submit_event_payment RPC with correct params', async () => {
    supabase.rpc.mockResolvedValue({ data: { id: 'pay-10' }, error: null });

    const result = await submitEventPayment({
      eventId: 'evt-1',
      proofReference: 'TXN-ABC-123',
      proofNotes: 'Paid via UPI',
      proofUploadUrl: 'https://example.com/receipt.png',
    });

    expect(supabase.rpc).toHaveBeenCalledWith('submit_event_payment', {
      p_event_id: 'evt-1',
      p_proof_reference: 'TXN-ABC-123',
      p_proof_notes: 'Paid via UPI',
      p_proof_upload_url: 'https://example.com/receipt.png',
    });
    expect(result).toEqual({ id: 'pay-10' });
  });

  it('passes null for optional params when not provided', async () => {
    supabase.rpc.mockResolvedValue({ data: null, error: null });

    await submitEventPayment({
      eventId: 'evt-2',
      proofReference: 'TXN-DEF-456',
    });

    expect(supabase.rpc).toHaveBeenCalledWith('submit_event_payment', {
      p_event_id: 'evt-2',
      p_proof_reference: 'TXN-DEF-456',
      p_proof_notes: null,
      p_proof_upload_url: null,
    });
  });

  it('throws if RPC returns an error', async () => {
    supabase.rpc.mockResolvedValue({
      data: null,
      error: { message: 'Event payment not enabled' },
    });

    await expect(
      submitEventPayment({ eventId: 'evt-x', proofReference: 'REF' })
    ).rejects.toMatchObject({ message: 'Event payment not enabled' });
  });
});

// ---------------------------------------------------------------------------
// getEventPaymentInfo
// ---------------------------------------------------------------------------

describe('P1-12: getEventPaymentInfo', () => {
  it('calls get_event_payment_info RPC with p_event_id', async () => {
    const mockInfo = {
      event_id: 'evt-1',
      payment_mode: 'manual',
      amount: 500,
      currency: 'INR',
      manual_instructions: 'Pay to UPI ID: test@upi',
    };
    supabase.rpc.mockResolvedValue({ data: mockInfo, error: null });

    const result = await getEventPaymentInfo('evt-1');

    expect(supabase.rpc).toHaveBeenCalledWith('get_event_payment_info', {
      p_event_id: 'evt-1',
    });
    expect(result).toEqual(mockInfo);
  });

  it('returns null when RPC returns null data', async () => {
    supabase.rpc.mockResolvedValue({ data: null, error: null });

    const result = await getEventPaymentInfo('evt-empty');

    expect(result).toBeNull();
  });

  it('throws if RPC returns an error', async () => {
    supabase.rpc.mockResolvedValue({
      data: null,
      error: { message: 'Event not found' },
    });

    await expect(getEventPaymentInfo('evt-x')).rejects.toMatchObject({ message: 'Event not found' });
  });
});

// ---------------------------------------------------------------------------
// confirmEventPayment — admin confirmation
// ---------------------------------------------------------------------------

describe('P1-12: confirmEventPayment', () => {
  it('calls confirm_event_payment RPC with p_payment_id', async () => {
    supabase.rpc.mockResolvedValue({
      data: { id: 'pay-1', status: 'confirmed' },
      error: null,
    });

    const result = await confirmEventPayment('pay-1');

    expect(supabase.rpc).toHaveBeenCalledWith('confirm_event_payment', {
      p_payment_id: 'pay-1',
    });
    expect(result).toEqual({ id: 'pay-1', status: 'confirmed' });
    expectRequireAdminCalled();
  });

  it('throws if RPC returns an error', async () => {
    supabase.rpc.mockResolvedValue({
      data: null,
      error: { message: 'Payment not in admin_verified state' },
    });

    await expect(confirmEventPayment('pay-x')).rejects.toMatchObject({
      message: 'Payment not in admin_verified state',
    });
  });
});
