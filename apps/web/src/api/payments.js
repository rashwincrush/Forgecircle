// Payment Foundation API — Event Payments
// Branch: feature/payment-foundation-manual-mock
// Scope: manual/mock mode only. No provider SDKs, no real money processing.
//
// EVP-004 — Refund Process Documentation:
// The verify_event_payment('refund') RPC only changes the payment record status
// to 'refunded'. It does NOT move money. In manual/mock mode, refunds require:
//   1. Admin marks payment as 'refunded' via this API (status change only)
//   2. Admin manually processes the actual refund via the original payment channel
//      (bank transfer, UPI reversal, payment gateway dashboard, etc.)
//   3. Admin records the external refund reference in verification_notes
// When a real payment provider (Stripe/Razorpay) is integrated, this RPC should
// be extended to call the provider's refund API before updating the status.

import { supabase } from '../utils/supabase';

/**
 * Client-side role guard for admin-only payment operations.
 * RLS remains the source of truth, but this prevents non-admins from
 * accidentally calling admin-only operations and gives a clear error.
 */
async function requireAdmin() {
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) throw new Error('Not authenticated');
  const { data: prof } = await supabase
    .from('profiles')
    .select('role')
    .eq('id', user.id)
    .maybeSingle();
  const role = prof?.role;
  if (role !== 'admin' && role !== 'super_admin') {
    const err = new Error('Admin access required for this operation.');
    err.code = 'ADMIN_REQUIRED';
    throw err;
  }
}

/**
 * Get payment settings for an event (eligible users only).
 * Uses get_event_payment_info RPC which bypasses restrictive RLS.
 * @param {string} eventId
 */
export async function getEventPaymentInfo(eventId) {
  const { data, error } = await supabase.rpc('get_event_payment_info', {
    p_event_id: eventId,
  });
  if (error) throw error;
  return data || null;
}

/**
 * Submit event payment proof/reference.
 * @param {{ eventId: string, proofReference: string, proofNotes?: string, proofUploadUrl?: string }} params
 */
export async function submitEventPayment({ eventId, proofReference, proofNotes, proofUploadUrl }) {
  const { data, error } = await supabase.rpc('submit_event_payment', {
    p_event_id: eventId,
    p_proof_reference: proofReference,
    p_proof_notes: proofNotes ?? null,
    p_proof_upload_url: proofUploadUrl ?? null,
  });
  if (error) throw error;
  return data;
}

/**
 * Get current user's payment records for a specific event.
 * @param {string} eventId
 * @param {string} userId
 */
export async function getMyEventPaymentRecords(eventId, userId) {
  const { data, error } = await supabase
    .from('event_payment_records')
    .select('*')
    .eq('event_id', eventId)
    .eq('user_id', userId)
    .order('created_at', { ascending: false });
  if (error) throw error;
  return data || [];
}

/**
 * Get all payment records for an event (admin/organizer).
 * @param {string} eventId
 */
export async function getEventPaymentsForAdmin(eventId) {
  await requireAdmin();
  const { data, error } = await supabase
    .from('event_payment_records')
    .select(`
      *,
      user:profiles(id, full_name, first_name, last_name, email, avatar_url)
    `)
    .eq('event_id', eventId)
    .order('created_at', { ascending: false });
  if (error) throw error;
  return data || [];
}

/**
 * Admin: verify/reject/cancel/refund an event payment.
 * @param {{ paymentId: string, decision: 'verify' | 'reject' | 'cancel' | 'refund', notes?: string }} params
 */
export async function verifyEventPayment({ paymentId, decision, notes }) {
  await requireAdmin();
  const { data, error } = await supabase.rpc('verify_event_payment', {
    p_payment_id: paymentId,
    p_decision: decision,
    p_notes: notes ?? null,
  });
  if (error) throw error;
  return data;
}

/**
 * Admin: confirm an admin_verified payment.
 * @param {string} paymentId
 */
export async function confirmEventPayment(paymentId) {
  await requireAdmin();
  const { data, error } = await supabase.rpc('confirm_event_payment', {
    p_payment_id: paymentId,
  });
  if (error) throw error;
  return data;
}

/**
 * Get payment settings for an event (direct query, for organizer editing).
 * @param {string} eventId
 */
export async function getEventPaymentSettings(eventId) {
  const { data, error } = await supabase
    .from('event_payment_settings')
    .select('*')
    .eq('event_id', eventId)
    .maybeSingle();
  if (error) throw error;
  return data || null;
}

/**
 * Upsert event payment settings (organizer/admin only).
 * @param {{ eventId: string, paymentMode: string, amount?: number, currency?: string, manualInstructions?: string, referenceLabel?: string, requiresProof?: boolean, isRefundable?: boolean, refundPolicy?: string }} params
 */
export async function upsertEventPaymentSettings({
  eventId,
  paymentMode,
  amount,
  currency = 'INR',
  manualInstructions,
  referenceLabel,
  requiresProof = true,
  isRefundable = false,
  refundPolicy,
}) {
  await requireAdmin();
  const { data, error } = await supabase
    .from('event_payment_settings')
    .upsert({
      event_id: eventId,
      payment_mode: paymentMode,
      amount: amount ?? null,
      currency,
      manual_instructions: manualInstructions ?? null,
      reference_label: referenceLabel ?? null,
      requires_proof: requiresProof,
      is_refundable: isRefundable,
      refund_policy: refundPolicy ?? null,
      updated_at: new Date().toISOString(),
    }, { onConflict: 'event_id' })
    .select()
    .single();
  if (error) throw error;
  return data;
}
