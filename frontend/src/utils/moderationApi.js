// Frontend API helpers for Events moderation
// Uses SECURITY DEFINER RPCs with admin guard, state validation, and audit logging

import { supabase } from './supabase';
import { mapFeatureFlagError } from './featureFlagErrorMap';

function checkFlagError(error) {
  if (!error) return null;
  const { isFlagDenied, isTierDenied, message } = mapFeatureFlagError(error);
  if (isFlagDenied || isTierDenied) {
    const friendlyError = new Error(message);
    friendlyError.code = isFlagDenied ? 'FEATURE_DISABLED' : 'TIER_DENIED';
    return friendlyError;
  }
  return error;
}

export async function approveEvent(id, _userId) {
  const result = await supabase.rpc('admin_approve_event', { p_event_id: id });
  if (result.error) result.error = checkFlagError(result.error);
  return result;
}

export async function rejectEvent(id, _userId, reason = null) {
  const result = await supabase.rpc('admin_reject_event', { p_event_id: id, p_reason: reason });
  if (result.error) result.error = checkFlagError(result.error);
  return result;
}

export async function fetchPendingEvents() {
  return supabase
    .from('events')
    .select('*')
    .eq('approval_status', 'pending')
    .order('created_at', { ascending: false });
}
