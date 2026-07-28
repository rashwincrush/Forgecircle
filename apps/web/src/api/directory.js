import { supabase } from '../utils/supabase';

export async function fetchProfileEducation(ids) {
  if (!ids || ids.length === 0) return [];
  const { data, error } = await supabase
    .from('v_profile_degrees_education')
    .select('profile_id, education')
    .in('profile_id', ids);
  if (error) throw error;
  return data || [];
}

export async function fetchDirectoryConnectionStates() {
  const { data, error } = await supabase
    .from('v_directory_connection_states')
    .select('other_user_id, status, pending_side, edge_ts');
  if (error) throw error;
  return data || [];
}

export async function fetchConnectionCounts(userId) {
  if (!userId) {
    return { received: 0, sent: 0, connected: 0 };
  }

  const [recvRes, sentRes, connRes] = await Promise.all([
    supabase
      .from('connections')
      .select('id', { count: 'exact', head: true })
      .eq('recipient_id', userId)
      .eq('status', 'pending'),
    supabase
      .from('connections')
      .select('id', { count: 'exact', head: true })
      .eq('requester_id', userId)
      .eq('status', 'pending'),
    supabase
      .from('connections')
      .select('id', { count: 'exact', head: true })
      .or(`requester_id.eq.${userId},recipient_id.eq.${userId}`)
      .eq('status', 'accepted'),
  ]);

  return {
    received: recvRes?.count ?? 0,
    sent: sentRes?.count ?? 0,
    connected: connRes?.count ?? 0,
  };
}

export async function fetchApprovedMentorIds() {
  const { data, error } = await supabase
    .from('mentors')
    .select('user_id')
    .eq('status', 'approved');
  if (error) throw error;
  return data || [];
}
