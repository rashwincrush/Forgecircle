import { supabase } from '../utils/supabase';
import { withRetry } from '../utils/withRetry';
import { checkRateLimit, rateLimitKey } from '../utils/clientRateLimiter';

const inflight = new Map();
const sleep = (n) => new Promise((r) => setTimeout(r, n));
const isUuid = (s) => !!s && /^[0-9a-f-]{36}$/i.test(s);

const MAX_BODY_LENGTH = 4000;
const MAX_REASON_LENGTH = 500;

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

  return withRetry(call, { maxRetries: 2, delayMs: 800, timeoutMs: 15000 });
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

export async function reportDmMessage(messageId, reason, details = null) {
  if (!messageId) throw new Error('messageId required');
  if (!reason || !reason.trim()) throw new Error('reason required');
  if (reason.length > MAX_REASON_LENGTH) throw new Error(`Reason must be ${MAX_REASON_LENGTH} characters or fewer`);
  if (details && details.length > 2000) throw new Error('Details must be 2000 characters or fewer');

  const call = async () => {
    const { data, error } = await supabase.rpc('report_dm_message', {
      p_message_id: messageId,
      p_reason: reason.trim(),
      p_details: details || null,
    });
    if (error) throw error;
    return data;
  };

  return withRetry(call, { maxRetries: 2, delayMs: 800, timeoutMs: 15000 });
}

export async function exportDmData(userId = null) {
  const call = async () => {
    const { data, error } = await supabase.rpc('dm_export_user_data', {
      p_user_id: userId,
    });
    if (error) throw error;
    return data || { threads: [], messages: [], reports_sent: [], reports_received: [] };
  };
  return withRetry(call, { maxRetries: 2, delayMs: 800, timeoutMs: 20000 });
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
