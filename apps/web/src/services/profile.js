import { supabase } from '../utils/supabase';
import { withRetry } from '../utils/withRetry';
import {
  filterUserEditableProfileFields,
  ADMIN_ONLY_PROFILE_FIELDS,
} from '../lib/profileFields';

// Re-export canonical field allowlist so existing consumers keep working.
export { filterUserEditableProfileFields, ADMIN_ONLY_PROFILE_FIELDS };

// Helper: get current auth user id
async function getAuthUserId() {
  const { data, error } = await supabase.auth.getUser();
  if (error || !data?.user) throw error || new Error('Not authenticated');
  return data.user.id;
}

// Helper: normalize empty string to null
function isEmpty(value) {
  return value === null || value === undefined || (typeof value === 'string' && value.trim() === '');
}

export async function getMyProfile() {
  return withRetry(async () => {
    const userId = await getAuthUserId();
    // P0 CLS fix: use SECURITY DEFINER RPC to bypass column-level security
    // for self-profile (select('*') fails because CLS revoked SELECT on sensitive columns)
    const { data: rpcData, error } = await supabase
      .schema('public').rpc('get_my_profile_full');
    if (error) throw error;
    const row = Array.isArray(rpcData) ? rpcData[0] : rpcData;
    if (!row) throw new Error('Profile not found');
    return row;
  });
}

// Fill-only seed/upsert: never overwrite non-empty columns
export async function upsertMyProfileFillOnly(seed) {
  return withRetry(async () => {
    const userId = await getAuthUserId();
    const seedClean = filterUserEditableProfileFields(seed);

    // P0 CLS fix: fetch existing row via SECURITY DEFINER RPC
    const { data: rpcData, error: fetchErr } = await supabase
      .schema('public').rpc('get_my_profile_full');
    if (fetchErr) throw fetchErr;
    const existing = Array.isArray(rpcData) ? rpcData[0] : rpcData;

    if (!existing) {
      const payload = { id: userId, ...seedClean };
      const { error: insertErr } = await supabase
        .schema('public')
        .from('profiles')
        .insert([payload]);
      if (insertErr) throw insertErr;
      // Re-fetch via RPC to get full row including sensitive columns
      const { data: refetched, error: refetchErr } = await supabase
        .schema('public').rpc('get_my_profile_full');
      if (refetchErr) throw refetchErr;
      return Array.isArray(refetched) ? refetched[0] : refetched;
    }

    // Compute fill-only updates for existing row
    const updates = {};
    Object.entries(seedClean).forEach(([k, v]) => {
      if (isEmpty(existing[k]) && !isEmpty(v)) {
        updates[k] = v;
      }
    });

    if (Object.keys(updates).length === 0) return existing;

    updates.updated_at = new Date().toISOString();
    const { error: updateErr } = await supabase
      .schema('public')
      .from('profiles')
      .update(updates)
      .eq('id', userId);
    if (updateErr) throw updateErr;
    // Re-fetch via RPC to get full row including sensitive columns
    const { data: refetched, error: refetchErr } = await supabase
      .schema('public').rpc('get_my_profile_full');
    if (refetchErr) throw refetchErr;
    return Array.isArray(refetched) ? refetched[0] : refetched;
  });
}

export async function updateMyProfile(patch) {
  return withRetry(async () => {
    const userId = await getAuthUserId();
    const updates = filterUserEditableProfileFields({ ...patch, updated_at: new Date().toISOString() });
    // P0 CLS fix: update without .select() (RETURNING fails on sensitive columns),
    // then re-fetch via SECURITY DEFINER RPC
    const { error } = await supabase
      .schema('public')
      .from('profiles')
      .update(updates)
      .eq('id', userId);
    if (error) throw error;
    const { data: rpcData, error: refetchErr } = await supabase
      .schema('public').rpc('get_my_profile_full');
    if (refetchErr) throw refetchErr;
    return Array.isArray(rpcData) ? rpcData[0] : rpcData;
  });
}
