import { supabase } from '../utils/supabase';
import { withRetry } from '../utils/withRetry';
import { checkRateLimit, rateLimitKey } from '../utils/clientRateLimiter';

const inflight = new Map();
const sleep = (n) => new Promise((r) => setTimeout(r, n));
const isUuid = (s) => !!s && /^[0-9a-f-]{36}$/i.test(s);

const MAX_BODY_LENGTH = 4000;

export async function ensureDmThreadWith(otherUserId, metadata = {}) {
  if (!otherUserId) throw new Error('otherUserId required');
  const { data: userData, error: userErr } = await supabase.auth.getUser();
  if (userErr) throw userErr;
  const me = userData?.user?.id;
  if (!me) throw new Error('Not authenticated');
  if (!isUuid(me) || !isUuid(otherUserId) || me === otherUserId) throw new Error('invalid-peer');

  if (inflight.has(otherUserId)) return inflight.get(otherUserId);

  const run = async () => {
    const call = async () => {
      // NOTE: The Supabase function ensure_dm_thread_with currently only accepts
      // a single argument (p_other). We keep the metadata parameter in the JS
      // API for potential future use, but we do NOT send it to the RPC to avoid
      // signature mismatches (PGRST202 errors).
      const { data, error } = await supabase.rpc('ensure_dm_thread_with', {
        p_other: otherUserId,
      });
      if (error) throw error;
      if (!isUuid(data)) throw new Error('bad-thread-id');
      return data;
    };

    try {
      return await withRetry(call, { maxRetries: 2, delayMs: 600, timeoutMs: 12000 });
    } catch (e) {
      const code = e?.code || '';
      const msg = String(e?.message || '');
      if (code === '404' || code === '400' || /not\s*found/i.test(msg)) {
        await sleep(500 + Math.random() * 1000);
        return await withRetry(call, { maxRetries: 1, delayMs: 600, timeoutMs: 12000 });
      }
      throw e;
    }
  };

  const p = run().finally(() => inflight.delete(otherUserId));
  inflight.set(otherUserId, p);
  return p;
}

/**
 * TS-MSG-10 — Fire-and-forget notification to the DM recipient.
 * Queries v_my_dm_threads to find the other participant, then sends a
 * 'new_message' notification via the notify_user RPC. Never throws.
 * @param {string} threadId - DM thread UUID
 */
async function notifyDmRecipient(threadId) {
  try {
    const { data: userData } = await supabase.auth.getUser();
    const me = userData?.user?.id;
    if (!me) return;

    // Use the v_my_dm_threads view to get the other participant (recipient)
    const { data: thread, error } = await supabase
      .from('v_my_dm_threads')
      .select('thread_id, other_user_id, other_user_name')
      .eq('thread_id', threadId)
      .maybeSingle();
    if (error || !thread?.other_user_id) return;

    // Fetch sender's display name for the notification message
    const { data: myProfile } = await supabase
      .from('profiles')
      .select('full_name')
      .eq('id', me)
      .maybeSingle();
    const senderName = myProfile?.full_name || 'someone';

    await supabase.schema('public').rpc('notify_user', {
      p_recipient_id: thread.other_user_id,
      p_type: 'new_message',
      p_title: 'New Message',
      p_message: `You have a new message from ${senderName}`,
      p_link: '/messages',
      p_metadata: { entity_type: 'dm', thread_id: threadId },
    });
  } catch (e) {
    // eslint-disable-next-line no-console
    console.warn('notifyDmRecipient: non-fatal failure', e?.message || e);
  }
}

export async function sendDmMessage(threadId, body, metadata = null) {
  if (!threadId) throw new Error('threadId required');
  if (!body || !body.trim()) throw new Error('Message body cannot be empty');
  if (body.length > MAX_BODY_LENGTH) throw new Error(`Message must be ${MAX_BODY_LENGTH} characters or fewer`);

  // Client-side rate limit guard (UX layer only — RLS/RPC is the authoritative boundary)
  const { data: userData, error: userErr } = await supabase.auth.getUser();
  if (!userErr && userData?.user?.id) {
    const rl = checkRateLimit(rateLimitKey('dm:send', userData.user.id), 10, 60000); // 10 messages per minute
    if (!rl.allowed) {
      throw new Error(`Rate limit exceeded. Try again in ${Math.ceil(rl.retryAfterMs / 1000)} seconds.`);
    }
  }

  const p_meta = metadata
    ? {
        message_type: metadata.message_type || 'text',
        ...(metadata.attachment_url && { attachment_url: metadata.attachment_url }),
        ...(metadata.file_name      && { file_name:      metadata.file_name }),
        ...(metadata.file_size      && { file_size:      metadata.file_size }),
        ...(metadata.mime_type      && { mime_type:      metadata.mime_type }),
      }
    : {};

  const call = async () => {
    const { data, error } = await supabase.rpc('send_dm_message', {
      p_thread_id: threadId,
      p_body:      body.trim(),
      p_client_id: null,
      p_meta,
    });
    if (error) throw error;
    return typeof data === 'string' ? data : data?.id;
  };

  const messageId = await withRetry(call, { maxRetries: 2, delayMs: 800, timeoutMs: 15000 });

  // TS-MSG-10: Notification now handled by trg_dispatch_dm_messages DB trigger
  // calling dispatch_notification(). Frontend call removed to prevent duplicates.
  // notifyDmRecipient(threadId).catch((e) => {
  //   // eslint-disable-next-line no-console
  //   console.warn('notifyDmRecipient: non-fatal failure', e?.message || e);
  // });

  return messageId;
}

export async function fetchMyThreads() {
  const call = async () => {
    const { data, error } = await supabase
      .from('v_my_dm_threads')
      .select('*')
      .order('thread_id', { ascending: false });
    if (error) throw error;
    return data || [];
  };
  return withRetry(call, { maxRetries: 2, delayMs: 800, timeoutMs: 15000 });
}

export async function findMyThreadById(threadId) {
  if (!threadId) return null;
  const threads = await fetchMyThreads();
  return (threads || []).find((t) => String(t.thread_id) === String(threadId)) || null;
}

export async function findMyThreadByOtherUserId(otherUserId) {
  if (!otherUserId) return null;
  const threads = await fetchMyThreads();
  return (threads || []).find((t) => String(t.other_user_id) === String(otherUserId)) || null;
}

export function mapDmErrorToMessage(error) {
  const fallback = 'Something went wrong while sending your message. Please try again.';
  if (!error) return fallback;
  const msg = String(error.message || '').toLowerCase();

  if (msg.includes('not a participant')) {
    return 'You cannot send messages in this conversation.';
  }
  if (msg.includes('are_connected') || msg.includes('connection required')) {
    return 'You must be connected to this user to send messages.';
  }
  if (msg.includes('fully approved')) {
    return 'Your account must be approved before you can send messages.';
  }
  if (msg.includes('rate_limit_exceeded') || msg.includes('too many')) {
    return 'You\'re sending messages too quickly. Please slow down and try again.';
  }

  return fallback;
}

export async function exportDmData(userId = null) {
  const call = async () => {
    // Self-export (userId null) uses export_user_data() which uses auth.uid()
    // Admin export of another user's DM data will be handled by dm_export_user_data RPC
    const rpcName = userId ? 'dm_export_user_data' : 'export_user_data';
    const rpcParams = userId ? { p_user_id: userId } : {};
    const { data, error } = await supabase.rpc(rpcName, rpcParams);
    if (error) throw error;
    return data || { threads: [], messages: [], reports_sent: [], reports_received: [] };
  };
  return withRetry(call, { maxRetries: 2, delayMs: 800, timeoutMs: 20000 });
}

// ─── Group Conversations ─────────────────────────────────────────────────────
//
// These functions operate on the `conversations` + `conversation_participants`
// tables (separate from the 1:1 `dm_threads`/`dm_participants` flow). A group
// conversation is created with `is_group = true` and a `group_name`, then each
// selected user is added as a participant. The current user is always included
// as a participant automatically.

/**
 * Search directory users for the group-chat participant picker.
 * Uses the secure directory RPC so role/privacy filtering is enforced server-side.
 * @param {string} query - free-text search (name, company, etc.)
 * @param {number} limit - max results (default 20)
 * @returns {Promise<Array>} profile rows
 */
export async function searchDirectoryUsers(query, limit = 20) {
  const trimmed = (query || '').trim();
  const p_search = trimmed.length ? trimmed : null;
  const { data, error } = await supabase.rpc('get_directory_profiles_secure', {
    p_search,
    p_limit: limit,
    p_offset: 0,
    p_sort_field: 'name',
    p_sort_dir: 'asc',
  });
  if (error) {
    // Fallback to legacy 3-arg signature if the 5-arg RPC is unavailable
    if (!/function.*does not exist|Could not find/i.test(error.message)) throw error;
    const fallback = await supabase.rpc('get_directory_profiles_secure', {
      p_search,
      p_limit: limit,
      p_offset: 0,
    });
    if (fallback.error) throw fallback.error;
    return fallback.data || [];
  }
  return data || [];
}

/**
 * Create a group conversation with a name and multiple participants.
 * The current authenticated user is always added as a participant.
 * @param {string} name - group chat name
 * @param {string[]} participantIds - array of user UUIDs (excluding current user)
 * @returns {Promise<{ conversationId: string, name: string }>}
 */
export async function createGroupConversation(name, participantIds) {
  if (!name || !name.trim()) throw new Error('Group name is required');
  if (!Array.isArray(participantIds) || participantIds.length === 0) {
    throw new Error('At least one participant is required');
  }

  const { data: userData, error: userErr } = await supabase.auth.getUser();
  if (userErr) throw userErr;
  const me = userData?.user?.id;
  if (!me) throw new Error('Not authenticated');

  const trimmedName = name.trim();
  const allParticipants = Array.from(new Set([me, ...participantIds.filter((id) => isUuid(id) && id !== me)]));

  // Insert the group conversation row. Try with group_name first; fall back to
  // a minimal insert if the column is not present in this environment.
  let convId = null;
  const tryInsert = async (payload) => {
    const { data, error } = await supabase
      .from('conversations')
      .insert(payload)
      .select('id')
      .single();
    if (error) throw error;
    return data?.id;
  };

  try {
    convId = await tryInsert({ is_group: true, group_name: trimmedName });
  } catch (e) {
    if (/column.*does not exist|column.*is not known|Could not find.*column|schema cache/i.test(e?.message || '')) {
      convId = await tryInsert({ is_group: true });
    } else {
      throw e;
    }
  }

  if (!isUuid(convId)) throw new Error('Failed to create group conversation');

  // Add all participants to conversation_participants
  const rows = allParticipants.map((userId) => ({ conversation_id: convId, user_id: userId }));
  const { error: partErr } = await supabase.from('conversation_participants').insert(rows);
  if (partErr) {
    // Best-effort cleanup if participant insert fails
    await supabase.from('conversations').delete().eq('id', convId).catch(() => {});
    throw partErr;
  }

  return { conversationId: convId, name: trimmedName };
}

/**
 * Add additional participants to an existing conversation.
 * @param {string} conversationId - conversation UUID
 * @param {string[]} participantIds - user UUIDs to add
 */
export async function addParticipantsToConversation(conversationId, participantIds) {
  if (!isUuid(conversationId)) throw new Error('conversationId required');
  if (!Array.isArray(participantIds) || participantIds.length === 0) {
    throw new Error('participantIds required');
  }
  const rows = participantIds.filter((id) => isUuid(id)).map((userId) => ({
    conversation_id: conversationId,
    user_id: userId,
  }));
  if (rows.length === 0) throw new Error('No valid participant IDs');
  const { error } = await supabase.from('conversation_participants').insert(rows);
  if (error) throw error;
}

/**
 * Remove a single participant from a conversation.
 * @param {string} conversationId - conversation UUID
 * @param {string} participantId - user UUID to remove
 */
export async function removeParticipantFromConversation(conversationId, participantId) {
  if (!isUuid(conversationId) || !isUuid(participantId)) {
    throw new Error('conversationId and participantId required');
  }
  const { error } = await supabase
    .from('conversation_participants')
    .delete()
    .eq('conversation_id', conversationId)
    .eq('user_id', participantId);
  if (error) throw error;
}

/**
 * Fetch the participant list for a conversation.
 * @param {string} conversationId - conversation UUID
 * @returns {Promise<Array>} participant profile rows
 */
export async function fetchConversationParticipants(conversationId) {
  if (!isUuid(conversationId)) throw new Error('conversationId required');
  const { data, error } = await supabase
    .from('conversation_participants')
    .select('user_id, joined_at, user:user_id(id, full_name, avatar_url)')
    .eq('conversation_id', conversationId)
    .order('joined_at', { ascending: true });
  if (error) throw error;
  return data || [];
}

export async function fetchThreadMessages(threadId, options = {}) {
  if (!threadId) throw new Error('threadId required');
  const { since, before, limit = 100 } = options || {};
  let query = supabase
    .from('dm_messages')
    .select('id, thread_id, sender_id, body, created_at, read_at, client_id, metadata')
    .eq('thread_id', threadId)
    .is('deleted_at', null);

  if (since) {
    query = query.gte('created_at', since);
  }
  if (before) {
    query = query.lt('created_at', before);
  }

  const call = async () => {
    const { data, error } = await query
      .order('created_at', { ascending: true })
      .limit(limit);
    if (error) throw error;
    return (data || []).map((msg) => ({
      ...msg,
      content:        msg.body,
      message_type:   msg.metadata?.message_type   ?? 'text',
      attachment_url: msg.metadata?.attachment_url  ?? null,
      file_name:      msg.metadata?.file_name       ?? null,
      file_size:      msg.metadata?.file_size       ?? null,
      mime_type:      msg.metadata?.mime_type       ?? null,
    }));
  };

  return withRetry(call, { maxRetries: 2, delayMs: 800, timeoutMs: 15000 });
}

// ─── Thread / Profile / Storage helpers for the chat UI ──────────────────────

export async function getDmThreadById(threadId) {
  if (!threadId) return null;
  const { data, error } = await supabase
    .from('dm_threads')
    .select('id')
    .eq('id', threadId)
    .maybeSingle();
  if (error) throw error;
  return data;
}

export async function getMyDmThreadByThreadId(threadId) {
  if (!threadId) return null;
  const { data, error } = await supabase
    .from('v_my_dm_threads')
    .select('*')
    .eq('thread_id', threadId)
    .maybeSingle();
  if (error) throw error;
  return data;
}

export async function getMyDmThreadByOtherUserId(otherUserId) {
  if (!otherUserId) return null;
  const { data, error } = await supabase
    .from('v_my_dm_threads')
    .select('*')
    .eq('other_user_id', otherUserId)
    .maybeSingle();
  if (error) throw error;
  return data;
}

export async function getPublicProfileById(userId) {
  if (!userId) return null;
  const { data, error } = await supabase
    .from('alumni_directory_public')
    .select('id, full_name, avatar_url, current_job_title, company_name, location_city, location_country')
    .eq('id', userId)
    .maybeSingle();
  if (error) throw error;
  return data;
}

export async function markDmThreadRead(threadId, userId) {
  if (!threadId || !userId) return;
  const { error } = await supabase.rpc('dm_mark_thread_read', {
    p_thread_id: threadId,
    p_user_id: userId,
  });
  if (error) throw error;
}

export async function uploadMessageAttachment(fileName, file) {
  if (!fileName || !file) throw new Error('fileName and file required');
  const { data, error } = await supabase.storage
    .from('message-attachments')
    .upload(fileName, file, {
      cacheControl: '3600',
      upsert: false,
    });
  if (error) throw error;
  return data;
}

// Re-export legacy helpers used by the chat components while they are
// being moved behind the API boundary.
export { createThread, checkConnectionStatus } from '../utils/supabase';
