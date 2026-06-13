// Frontend API helpers for Events moderation
// Uses SECURITY DEFINER RPCs with admin guard, state validation, and audit logging

import { supabase } from './supabase';

export async function approveEvent(id, _userId) {
  return supabase.rpc('admin_approve_event', { p_event_id: id });
}

export async function rejectEvent(id, _userId, reason = null) {
  return supabase.rpc('admin_reject_event', { p_event_id: id, p_reason: reason });
}

export async function fetchPendingEvents() {
  return supabase
    .from('events')
    .select('*')
    .eq('approval_status', 'pending')
    .order('created_at', { ascending: false });
}
