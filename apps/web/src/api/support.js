// Help & Feedback OS — Support API Layer
// Batch 1C: Frontend Foundation
// No direct table writes. All calls go through SECURITY DEFINER RPCs.

import { supabase } from '../utils/supabase';
import logger from '../utils/logger';
import { withRetry } from '../utils/withRetry';

const MAX_SUBJECT_LEN = 500;
const MAX_DESCRIPTION_LEN = 5000;
const MAX_BODY_LEN = 5000;

function sanitizeText(value, maxLen) {
  if (typeof value !== 'string') return '';
  return value.trim().slice(0, maxLen);
}

function clampInt(value, fallback, min, max) {
  const n = Number(value);
  const valid = Number.isFinite(n) ? n : fallback;
  return Math.min(Math.max(valid, min), max);
}

// ============================================================================
// Ticket creation
// ============================================================================

export async function createSupportTicket(payload) {
  const {
    ticket_type,
    subject,
    description,
    page = '/',
    module = null,
    severity = 'medium',
    screenshot_path = null,
    diagnostics = {},
  } = payload || {};

  const cleanSubject = sanitizeText(subject, MAX_SUBJECT_LEN);
  const cleanDescription = sanitizeText(description, MAX_DESCRIPTION_LEN);

  if (!cleanSubject) {
    throw new Error('Subject is required');
  }
  if (!cleanDescription) {
    throw new Error('Description is required');
  }

  const allowedTypes = ['bug', 'feature', 'improvement', 'question', 'access_issue', 'payment_issue', 'data_issue', 'other'];
  if (!allowedTypes.includes(ticket_type)) {
    throw new Error('Invalid ticket type');
  }

  const allowedSeverity = ['low', 'medium', 'high', 'critical'];
  if (!allowedSeverity.includes(severity)) {
    throw new Error('Invalid severity');
  }

  const { data, error } = await withRetry(() => supabase.rpc('create_support_ticket', {
    p_ticket_type: ticket_type,
    p_subject: cleanSubject,
    p_description: cleanDescription,
    p_page: String(page || '/').slice(0, 500),
    p_module: module ? String(module).slice(0, 100) : null,
    p_severity: severity,
    p_screenshot_path: screenshot_path ? String(screenshot_path).slice(0, 500) : null,
    p_diagnostics: diagnostics && typeof diagnostics === 'object' ? diagnostics : {},
  }), { maxRetries: 2, delayMs: 500, timeoutMs: 15000 });

  if (error) {
    logger.error('create_support_ticket RPC error:', error);
    throw error;
  }

  return data;
}

// ============================================================================
// My tickets list
// ============================================================================

export async function listMySupportTickets({ status = null, limit = 20, offset = 0 } = {}) {
  const safeLimit = clampInt(limit, 20, 1, 100);
  const safeOffset = clampInt(offset, 0, 0, Number.MAX_SAFE_INTEGER);

  const { data, error } = await withRetry(() => supabase.rpc('list_my_support_tickets', {
    p_status: status || null,
    p_limit: safeLimit,
    p_offset: safeOffset,
  }), { maxRetries: 2, delayMs: 500, timeoutMs: 15000 });

  if (error) {
    logger.error('list_my_support_tickets RPC error:', error);
    throw error;
  }

  return data || [];
}

// ============================================================================
// Ticket detail
// ============================================================================

export async function getSupportTicketDetail(ticketId) {
  if (!ticketId) throw new Error('ticketId is required');

  const { data, error } = await withRetry(() => supabase.rpc('get_support_ticket_detail', {
    p_ticket_id: ticketId,
  }), { maxRetries: 2, delayMs: 500, timeoutMs: 15000 });

  if (error) {
    logger.error('get_support_ticket_detail RPC error:', error);
    throw error;
  }

  return data || null;
}

// ============================================================================
// Add message
// ============================================================================

export async function addSupportTicketMessage(payload) {
  const { ticket_id, body, attachment_paths = [], is_internal = false } = payload || {};

  if (!ticket_id) throw new Error('ticket_id is required');

  const cleanBody = sanitizeText(body, MAX_BODY_LEN);
  if (!cleanBody) {
    throw new Error('Message body is required');
  }

  const safeAttachments = Array.isArray(attachment_paths)
    ? attachment_paths.filter((p) => typeof p === 'string').map((p) => p.slice(0, 500))
    : [];

  const { data, error } = await withRetry(() => supabase.rpc('add_support_ticket_message', {
    p_ticket_id: ticket_id,
    p_body: cleanBody,
    p_attachment_paths: safeAttachments,
    p_is_internal: Boolean(is_internal),
  }), { maxRetries: 2, delayMs: 500, timeoutMs: 15000 });

  if (error) {
    logger.error('add_support_ticket_message RPC error:', error);
    throw error;
  }

  return data;
}

// ============================================================================
// Search articles
// ============================================================================

export async function searchSupportArticles({ query = '', module = null, limit = 10 } = {}) {
  const cleanQuery = sanitizeText(query, 200);
  const safeLimit = clampInt(limit, 10, 1, 50);

  const { data, error } = await withRetry(() => supabase.rpc('search_support_articles', {
    p_query: cleanQuery,
    p_module: module ? String(module).slice(0, 100) : null,
    p_limit: safeLimit,
  }), { maxRetries: 2, delayMs: 500, timeoutMs: 15000 });

  if (error) {
    logger.error('search_support_articles RPC error:', error);
    throw error;
  }

  return data || [];
}

// ============================================================================
// Record search
// ============================================================================

export async function recordSupportSearch({ query = '', page = null, module = null, results_count = 0, clicked_article_id = null } = {}) {
  const cleanQuery = sanitizeText(query, 500);

  const { data, error } = await supabase.rpc('record_support_search', {
    p_query: cleanQuery,
    p_page: page ? String(page).slice(0, 500) : null,
    p_module: module ? String(module).slice(0, 100) : null,
    p_results_count: Math.max(Number(results_count) || 0, 0),
    p_clicked_article_id: clicked_article_id || null,
  });

  if (error) {
    logger.error('record_support_search RPC error:', error);
    // Non-critical: do not throw to user
    return null;
  }

  return data;
}

// ============================================================================
// Admin: list support tickets (read-only queue)
// ============================================================================

export async function adminListSupportTickets({
  status = null,
  module = null,
  severity = null,
  assigned_to = null,
  search = null,
  limit = 50,
  offset = 0,
} = {}) {
  const safeLimit = clampInt(limit, 50, 1, 100);
  const safeOffset = clampInt(offset, 0, 0, Number.MAX_SAFE_INTEGER);

  const { data, error } = await withRetry(() => supabase.rpc('admin_list_support_tickets', {
    p_status: status || null,
    p_module: module || null,
    p_severity: severity || null,
    p_assigned_to: assigned_to || null,
    p_search: search ? String(search).slice(0, 200) : null,
    p_limit: safeLimit,
    p_offset: safeOffset,
  }), { maxRetries: 2, delayMs: 500, timeoutMs: 15000 });

  if (error) {
    logger.error('admin_list_support_tickets RPC error:', error);
    throw error;
  }

  return data || [];
}

// ============================================================================
// Admin: update ticket status
// ============================================================================

const ALLOWED_STATUSES = ['open', 'in_progress', 'waiting_user', 'resolved', 'closed', 'spam'];

export async function adminUpdateSupportTicketStatus({ ticketId, newStatus, reason }) {
  if (!ticketId) throw new Error('ticketId is required');
  if (!ALLOWED_STATUSES.includes(newStatus)) {
    throw new Error('Invalid status');
  }

  const { data, error } = await withRetry(() => supabase.rpc('admin_update_support_ticket_status', {
    p_ticket_id: ticketId,
    p_new_status: newStatus,
    p_reason: reason ? String(reason).slice(0, 500) : null,
  }), { maxRetries: 2, delayMs: 500, timeoutMs: 15000 });

  if (error) {
    logger.error('admin_update_support_ticket_status RPC error:', error);
    throw error;
  }

  return data;
}

// ============================================================================
// Admin: assign ticket
// ============================================================================

export async function adminAssignSupportTicket({ ticketId, assignedTo }) {
  if (!ticketId) throw new Error('ticketId is required');

  const { data, error } = await withRetry(() => supabase.rpc('admin_assign_support_ticket', {
    p_ticket_id: ticketId,
    p_assigned_to: assignedTo || null,
  }), { maxRetries: 2, delayMs: 500, timeoutMs: 15000 });

  if (error) {
    logger.error('admin_assign_support_ticket RPC error:', error);
    throw error;
  }

  return data;
}

// ============================================================================
// Admin: add message (public reply or internal note)
// ============================================================================

export async function adminAddSupportTicketMessage({ ticketId, body, isInternal = false, attachmentPaths = [] }) {
  if (!ticketId) throw new Error('ticketId is required');

  const cleanBody = sanitizeText(body, MAX_BODY_LEN);
  if (!cleanBody) {
    throw new Error('Message body is required');
  }

  const safeAttachments = Array.isArray(attachmentPaths)
    ? attachmentPaths.filter((p) => typeof p === 'string').map((p) => p.slice(0, 500))
    : [];

  const { data, error } = await withRetry(() => supabase.rpc('add_support_ticket_message', {
    p_ticket_id: ticketId,
    p_body: cleanBody,
    p_attachment_paths: safeAttachments,
    p_is_internal: Boolean(isInternal),
  }), { maxRetries: 2, delayMs: 500, timeoutMs: 15000 });

  if (error) {
    logger.error('add_support_ticket_message RPC error (admin):', error);
    throw error;
  }

  return data;
}

// ============================================================================
// P2 fix: Notify ticket creator on admin response or status change
// Fire-and-forget — must not crash the parent admin workflow.
// ============================================================================

export async function notifyTicketCreatorReply({ recipientId, ticketId, ticketSubject }) {
  try {
    // Use notify_user RPC (SECURITY DEFINER) to bypass RLS
    const { error } = await supabase.schema('public').rpc('notify_user', {
      p_recipient_id: recipientId,
      p_type: 'support_ticket_reply',
      p_title: 'Support Ticket Update',
      p_message: `Admin replied to your ticket "${ticketSubject}". View the conversation in Help & Support.`,
      p_metadata: { ticket_id: ticketId, ticket_subject: ticketSubject, entity_type: 'support_ticket' },
    });
    return { error };
  } catch (e) {
    return { error: e };
  }
}

export async function notifyTicketCreatorStatusChange({ recipientId, ticketId, ticketSubject, newStatus }) {
  try {
    const statusLabels = {
      open: 'Open',
      in_progress: 'In Progress',
      waiting_user: 'Waiting on You',
      resolved: 'Resolved',
      closed: 'Closed',
      spam: 'Spam',
    };
    const label = statusLabels[newStatus] || newStatus;
    // Use notify_user RPC (SECURITY DEFINER) to bypass RLS
    const { error } = await supabase.schema('public').rpc('notify_user', {
      p_recipient_id: recipientId,
      p_type: 'support_ticket_status',
      p_title: 'Support Ticket Status Updated',
      p_message: `Your ticket "${ticketSubject}" status changed to: ${label}.`,
      p_metadata: { ticket_id: ticketId, ticket_subject: ticketSubject, new_status: newStatus, entity_type: 'support_ticket' },
    });
    return { error };
  } catch (e) {
    return { error: e };
  }
}
