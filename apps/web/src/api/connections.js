import logger from '../utils/logger';
import { supabase } from '../utils/supabase';
import toast from 'react-hot-toast';

// Returns latest connection edge between a and b (by updated_at then created_at)
export async function getIncomingConnectionRequests(userId) {
  const { data, error } = await supabase
    .from('connections')
    .select(`id, status, created_at, requester:profiles!requester_id(id, full_name, avatar_url, job_title, company)`)
    .eq('recipient_id', userId)
    .eq('status', 'pending');
  if (error) throw error;
  return data || [];
}

export async function getOutgoingConnectionRequests(userId) {
  const { data, error } = await supabase
    .from('connections')
    .select(`id, status, created_at, recipient:profiles!recipient_id(id, full_name, avatar_url, job_title, company)`)
    .eq('requester_id', userId)
    .eq('status', 'pending');
  if (error) throw error;
  return data || [];
}

export async function getConnectionAsRecipient(requestId, userId) {
  const { data, error } = await supabase
    .from('connections')
    .select('id')
    .eq('id', requestId)
    .eq('recipient_id', userId)
    .maybeSingle();
  if (error) throw error;
  return data;
}

export async function getConnectionAsRequester(requestId, userId) {
  const { data, error } = await supabase
    .from('connections')
    .select('id')
    .eq('id', requestId)
    .eq('requester_id', userId)
    .maybeSingle();
  if (error) throw error;
  return data;
}

export async function getLatestEdge(a, b) {
  if (!a || !b || a === b) return null;
  const { data, error } = await supabase
    .from('connections')
    .select('id, requester_id, recipient_id, status, created_at, updated_at')
    .or(`and(requester_id.eq.${a},recipient_id.eq.${b}),and(requester_id.eq.${b},recipient_id.eq.${a})`)
    .order('updated_at', { ascending: false, nullsFirst: false })
    .order('created_at', { ascending: false })
    .limit(1)
    .maybeSingle();
  if (error) throw error;
  return data || null;
}

// Fetch simplified relationship from the directory view
export async function fetchRel(meId, otherId) {
  const { data, error } = await supabase
    .from('v_directory_connection_states')
    .select('status,pending_side')
    .eq('other_user_id', otherId)
    .maybeSingle();
  if (error) throw error;
  return data || { status: null, pending_side: null };
}

// Idempotent connect: accepts incoming if present, treats duplicates as success
export async function idempotentConnect(requesterId, recipientId) {
  if (!requesterId || !recipientId) throw new Error('Missing IDs');
  if (requesterId === recipientId) throw new Error('Cannot connect to yourself');

  // RPC-first (if present on the DB): lets the server own requester_id/status under RLS
  const rpcAttempts = [
    { name: 'request_connection', params: { p_recipient: recipientId } },
  ];
  for (const attempt of rpcAttempts) {
    try {
      const { data, error } = await supabase.rpc(attempt.name, attempt.params);
      if (!error && data) return data;
    } catch (_) { /* try next */ }
  }

  // check existing (either direction)
  const { data: existing, error: findErr } = await supabase
    .from('connections')
    .select('id,status,requester_id,recipient_id')
    .or(`and(requester_id.eq.${requesterId},recipient_id.eq.${recipientId}),and(requester_id.eq.${recipientId},recipient_id.eq.${requesterId})`)
    .order('updated_at', { ascending: false, nullsFirst: false })
    .order('created_at', { ascending: false })
    .limit(1);

  if (findErr) throw findErr;
  if (existing?.length) {
    const edge = existing[0];

    // auto-accept if the *other* person already requested me
    if (edge.status === 'pending' && edge.requester_id === recipientId) {
      const { data, error } = await supabase
        .from('connections')
        .update({ status: 'accepted' })
        .eq('id', edge.id)
        .select()
        .single();
      if (error) throw error;
      return data;
    }

    // revive same-direction declined back to pending
    if (edge.status === 'declined' && edge.requester_id === requesterId) {
      const { data, error } = await supabase
        .from('connections')
        .update({ status: 'pending' })
        .eq('id', edge.id)
        .select()
        .single();
      if (error) throw error;
      return data;
    }

    return edge; // already have something; treat as success
  }

  // Try a series of insert shapes. RLS/triggers may set requester_id/status automatically.
  const payloads = [
    { recipient_id: recipientId },
    { recipient_id: recipientId, status: 'pending' },
    { requester_id: requesterId, recipient_id: recipientId, status: 'pending' },
  ];
  let lastError = null;
  for (const payload of payloads) {
    try {
      const { error } = await supabase
        .from('connections')
        .insert([payload], { returning: 'minimal' });
      if (error) throw error;
      const latest = await getLatestEdge(requesterId, recipientId);
      if (latest) return latest;
      return null;
    } catch (e) {
      const msg = (e?.message || e?.code || '').toString().toLowerCase();
      if (msg.includes('23505') || msg.includes('409') || msg.includes('duplicate') || msg.includes('conflict')) {
        const latest = await getLatestEdge(requesterId, recipientId);
        if (latest) return latest;
        return null;
      }
      lastError = e;
    }
  }
  logger.error('connections.idempotentConnect insert errors', { error: lastError });
  throw lastError;
}

// Deprecated: use idempotentConnect
export async function connectTo(meId, otherId) {
  try {
    await idempotentConnect(meId, otherId);
    toast.success('Connection request sent');
  } catch (error) {
    const code = (error?.code || error?.status || error?.message || '').toString().toLowerCase();
    if (code.includes('23505') || code.includes('409') || code.includes('duplicate') || code.includes('already')) {
      return;
    }
    logger.error('connectTo error', error);
    toast.error('Failed to send request');
    throw error;
  }
}

export async function updateEdge(edgeId, status) {
  // Use RPC wrapper so the DB trigger enforces valid state transitions
  // and authorization is checked server-side
  const { error } = await supabase
    .rpc('update_connection_status', {
      p_connection_id: edgeId,
      p_new_status: status,
    });
  if (error) throw error;
}

export async function cancelPending(meId, otherId) {
  const edge = await getLatestEdge(meId, otherId);
  if (edge?.status === 'pending' && edge.requester_id === meId) {
    try {
      await updateEdge(edge.id, 'cancelled');
    } catch (e) {
      logger.error('cancelPending error', e);
      toast.error('Failed to cancel request');
      throw e;
    }
  }
}

export async function acceptPending(meId, otherId) {
  const edge = await getLatestEdge(meId, otherId);
  if (edge?.status === 'pending' && edge.recipient_id === meId) {
    try {
      // Use server-side RPC which runs as SECURITY DEFINER and lets
      // triggers safely manage dm_threads without direct table access.
      const { error } = await supabase.rpc('connection_accept', {
        p_connection_id: edge.id,
      });
      if (error) {
        logger.error('connection_accept RPC error', error);
        throw error;
      }
    } catch (e) {
      logger.error('acceptPending error', e);
      toast.error('Failed to accept request');
      throw e;
    }
  }
}

export async function declinePending(meId, otherId) {
  const edge = await getLatestEdge(meId, otherId);
  if (edge?.status === 'pending' && edge.recipient_id === meId) {
    try {
      await updateEdge(edge.id, 'declined');
    } catch (e) {
      logger.error('declinePending error', e);
      toast.error('Failed to decline request');
      throw e;
    }
  }
}

export async function deleteConnection(connectionId) {
  const { error } = await supabase.from('connections').delete().eq('id', connectionId);
  if (error) throw error;
}

export async function removeConnection(meId, otherId) {
  const edge = await getLatestEdge(meId, otherId);
  if (edge && (edge.status === 'accepted' || edge.status === 'connected')) {
    try {
      await updateEdge(edge.id, 'removed');
      toast('Connection removed', { icon: '🗑️' });
    } catch (e) {
      logger.error('removeConnection error', e);
      toast.error('Failed to remove connection');
      throw e;
    }
  }
}

// High-level helper: attempt to request connection for a job context
// Tries RPC first if available; falls back to idempotentConnect without blocking the caller
export async function requestConnectionForJob(jobId, employerId, meId) {
  try {
    if (jobId) {
      const { error } = await supabase.rpc('request_connection_for_job', { p_job_id: jobId });
      if (!error) return;
      // If RPC returns an error, fall through to fallback
      logger.warn('request_connection_for_job RPC error, falling back:', error?.message || error);
    }
  } catch (e) {
    // benign: fall back
    logger.warn('request_connection_for_job RPC unavailable, falling back');
  }
  try {
    if (meId && employerId) {
      await idempotentConnect(meId, employerId);
    }
  } catch (e) {
    // Swallow to keep UX smooth; chat page will still gate by connection state
    logger.warn('Fallback idempotentConnect failed (non-fatal):', e?.message || e);
  }
}

// Optional convenience for events (RPC may or may not exist)
export async function requestConnectionForEvent(eventId, organizerId, meId) {
  try {
    if (eventId) {
      const { error } = await supabase.rpc('request_connection_for_event', { p_event_id: eventId });
      if (!error) return;
      logger.warn('request_connection_for_event RPC error, falling back:', error?.message || error);
    }
  } catch (e) {
    logger.warn('request_connection_for_event RPC unavailable, falling back');
  }
  try {
    if (meId && organizerId) {
      await idempotentConnect(meId, organizerId);
    }
  } catch (e) {
    logger.warn('Fallback idempotentConnect failed (non-fatal):', e?.message || e);
  }
}
