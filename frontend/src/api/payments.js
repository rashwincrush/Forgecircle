// Payment Foundation API — Event Payments
// Branch: feature/payment-foundation-manual-mock
// Scope: manual/mock mode only. No provider SDKs, no real money processing.

import { supabase } from '../utils/supabase';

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
