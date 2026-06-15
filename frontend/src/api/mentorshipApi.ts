// frontend/src/api/mentorshipApi.ts
import { supabase } from '../utils/supabase';
import { withRetry } from '../utils/withRetry';
import logger from '../utils/logger';
import type { MentorshipExport } from '../types/mentorship';

/**
 * Canonical API wrapper for all mentorship write operations.
 * All mentorship components must use these functions instead of calling RPCs directly.
 *
 * Enterprise readiness features:
 * - Input validation and sanitization
 * - Retry with exponential backoff for network resilience
 * - GDPR data export support
 */

/* ---------- validation helpers ---------- */

const MAX_MESSAGE_LENGTH = 2000;
const MAX_GOALS_LENGTH = 2000;
const MAX_REASON_LENGTH = 500;
const UUID_REGEX = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

function isValidUuid(value: string): boolean {
  return UUID_REGEX.test(value);
}

function trimToNull(value: string | undefined): string | null {
  if (!value) return null;
  const trimmed = value.trim();
  return trimmed.length > 0 ? trimmed : null;
}

function validateUuid(label: string, value: string): void {
  if (!value || !isValidUuid(value)) {
    throw new Error(`${label} must be a valid UUID`);
  }
}

function validateLength(label: string, value: string | undefined, max: number): void {
  if (value && value.length > max) {
    throw new Error(`${label} must be ${max} characters or fewer`);
  }
}

/* ---------- retry wrapper ---------- */

async function mentorshipRpc<T>(
  rpcName: string,
  params: Record<string, any>
): Promise<T> {
  return withRetry(
    async () => {
      const { data, error } = await supabase.rpc(rpcName, params);
      if (error) throw error;
      return data as T;
    },
    { maxRetries: 3, delayMs: 800, timeoutMs: 15000 }
  );
}

/**
 * Create a mentorship request from the current mentee to the given mentor.
 * RPC: mentorship_request_create(p_mentor_id uuid, p_message text, p_goals text)
 */
export async function createMentorshipRequest(
  mentorId: string,
  message: string,
  goals?: string
): Promise<void> {
  validateUuid('mentorId', mentorId);
  validateLength('message', message, MAX_MESSAGE_LENGTH);
  validateLength('goals', goals, MAX_GOALS_LENGTH);

  await mentorshipRpc('mentorship_request_create', {
    p_mentor_id: mentorId,
    p_message: trimToNull(message),
    p_goals: trimToNull(goals),
  });
}

/**
 * End all active mentorship relationships in either direction between the
 * current user and the given user.
 * RPC: mentorship_end_all_between(p_other_user_id uuid, p_reason text)
 */
export async function endAllMentorshipsWithUser(
  otherUserId: string,
  reason?: string
): Promise<void> {
  validateUuid('otherUserId', otherUserId);
  validateLength('reason', reason, MAX_REASON_LENGTH);

  await mentorshipRpc('mentorship_end_all_between', {
    p_other_user_id: otherUserId,
    p_reason: trimToNull(reason),
  });
}

/**
 * End all mentorships with a user AND disconnect from them at the connection
 * layer, which will also make DM read-only via are_connected/connection
 * gating.
 * RPC: mentorship_full_disconnect(p_other_user_id uuid, p_reason text)
 */
export async function fullDisconnectFromUser(
  otherUserId: string,
  reason?: string
): Promise<void> {
  validateUuid('otherUserId', otherUserId);
  validateLength('reason', reason, MAX_REASON_LENGTH);

  await mentorshipRpc('mentorship_full_disconnect', {
    p_other_user_id: otherUserId,
    p_reason: trimToNull(reason),
  });
}

/**
 * Cancel a mentorship request owned by the current user.
 * RPC: mentorship_request_cancel(p_request_id uuid)
 */
export async function cancelMentorshipRequest(
  requestId: string
): Promise<void> {
  validateUuid('requestId', requestId);

  await mentorshipRpc('mentorship_request_cancel', {
    p_request_id: requestId,
  });
}

/**
 * Respond to a mentorship request as the mentor.
 * RPC: mentorship_request_respond_v2(p_request_id uuid, p_action mentorship_request_status, p_reason text)
 * Returns relationship_id on success for 'accepted', otherwise null.
 */
export async function respondToMentorshipRequest(
  requestId: string,
  status: 'accepted' | 'rejected' | 'cancelled',
  reason?: string
): Promise<{ relationshipId: string | null }> {
  validateUuid('requestId', requestId);
  validateLength('reason', reason, MAX_REASON_LENGTH);

  const data = await mentorshipRpc<any>('mentorship_request_respond_v2', {
    p_request_id: requestId,
    p_action: status,
    p_reason: trimToNull(reason),
  });

  const relationshipId =
    (data && (data as any).relationship_id) ??
    (typeof data === 'string' ? data : null) ??
    null;

  return { relationshipId };
}

/**
 * End an active mentorship relationship.
 * RPC: mentorship_relationship_end(p_relationship_id uuid, p_reason text)
 */
export async function endMentorshipRelationship(
  relationshipId: string,
  reason?: string
): Promise<void> {
  validateUuid('relationshipId', relationshipId);
  validateLength('reason', reason, MAX_REASON_LENGTH);

  await mentorshipRpc('mentorship_relationship_end', {
    p_relationship_id: relationshipId,
    p_reason: trimToNull(reason),
  });
}

/**
 * Cancel a scheduled mentorship video session.
 * RPC: cancel_mentorship_session(p_request_id uuid, p_reason text)
 */
export async function cancelMentorshipSession(
  requestId: string,
  reason: string
): Promise<{ success: boolean; message: string }> {
  validateUuid('requestId', requestId);
  if (!reason || reason.trim().length < 3) {
    throw new Error('Cancellation reason must be at least 3 characters');
  }
  validateLength('reason', reason, MAX_REASON_LENGTH);

  const data = await mentorshipRpc<any>('cancel_mentorship_session', {
    p_request_id: requestId,
    p_reason: reason.trim(),
  });

  return (data as any) ?? { success: true, message: 'Session cancelled successfully' };
}

/**
 * Open (or create) the DM conversation associated with a mentorship relationship.
 * RPC: mentorship_open_chat(p_relationship_id uuid)
 * Returns conversation_id (DM thread id).
 */
export async function openMentorshipChat(
  relationshipId: string
): Promise<{ conversationId: string }> {
  validateUuid('relationshipId', relationshipId);

  const data = await mentorshipRpc<any>('mentorship_open_chat', {
    p_relationship_id: relationshipId,
  });

  const conversationId =
    (typeof data === 'string' ? data : (data as any)?.conversation_id) ?? null;

  if (!conversationId) {
    throw new Error('DM thread creation failed – no conversation ID returned.');
  }

  return { conversationId };
}

/**
 * Block a user for safety. This will:
 * - End all mentorships between the current user and the target
 * - Disconnect them at the connections layer
 * - Mark the connection as blocked for hard DM/relationship gating.
 * RPC: user_block(p_other_user_id uuid, p_reason text)
 */
export async function blockUser(
  otherUserId: string,
  reason?: string
): Promise<void> {
  validateUuid('otherUserId', otherUserId);
  validateLength('reason', reason, MAX_REASON_LENGTH);

  await mentorshipRpc('user_block', {
    p_other_user_id: otherUserId,
    p_reason: trimToNull(reason),
  });
}

/**
 * GDPR Data Subject Access Request (DSAR) export for mentorship data.
 * Returns all mentorship-related data for the authenticated user.
 * RPC: mentorship_export_user_data(p_user_id uuid)
 */
export async function exportMentorshipData(userId?: string): Promise<MentorshipExport> {
  const targetId = userId || '';
  if (targetId && !isValidUuid(targetId)) {
    throw new Error('userId must be a valid UUID');
  }

  const data = await mentorshipRpc<MentorshipExport>('mentorship_export_user_data', {
    p_user_id: targetId || null,
  });

  if (!data) {
    throw new Error('Export failed – no data returned.');
  }

  return data;
}
