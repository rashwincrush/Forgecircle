/**
 * Admin Moderation API — Messaging Reports
 * FADOS V4 — @SecurityAudit + @QAEngineer + @SaaSArchitect
 * Date: 2026-06-16
 *
 * All admin moderation calls go through SECURITY DEFINER RPCs.
 * No direct table writes. No raw SQL. All inputs sanitized.
 */

import { supabase } from '../utils/supabase';
import { withRetry } from '../utils/withRetry';

const MAX_SEARCH_LEN = 200;
const MAX_NOTES_LEN = 2000;
const MAX_PAGE_SIZE = 100;

function sanitizeText(value, maxLen) {
  if (typeof value !== 'string') return '';
  return value.trim().slice(0, maxLen);
}

function clampInt(value, fallback, min, max) {
  const n = Number(value);
  const valid = Number.isFinite(n) ? n : fallback;
  return Math.min(Math.max(valid, min), max);
}

const VALID_STATUSES = ['open', 'under_review', 'resolved', 'dismissed'];
const VALID_RESOLVE_STATUSES = ['under_review', 'resolved', 'dismissed'];

// ============================================================================
// List reports (paginated)
// ============================================================================

export async function adminListMessageReports({
  status = null,
  search = null,
  limit = 50,
  offset = 0,
} = {}) {
  const safeStatus = VALID_STATUSES.includes(status) ? status : null;
  const safeSearch = sanitizeText(search, MAX_SEARCH_LEN) || null;
  const safeLimit = clampInt(limit, 50, 1, MAX_PAGE_SIZE);
  const safeOffset = clampInt(offset, 0, 0, Number.MAX_SAFE_INTEGER);

  const call = async () => {
    const { data, error } = await supabase.rpc('admin_message_reports_paginated', {
      p_status: safeStatus,
      p_search: safeSearch,
      p_limit: safeLimit,
      p_offset: safeOffset,
    });
    if (error) throw error;
    return data || [];
  };

  return withRetry(call, { maxRetries: 2, delayMs: 600, timeoutMs: 15000 });
}

// ============================================================================
// Stats
// ============================================================================

export async function adminMessageReportStats() {
  const call = async () => {
    const { data, error } = await supabase.rpc('admin_message_report_stats');
    if (error) throw error;
    const counts = { open: 0, under_review: 0, resolved: 0, dismissed: 0 };
    (data || []).forEach((row) => {
      counts[row.status] = Number(row.count);
    });
    return counts;
  };

  return withRetry(call, { maxRetries: 2, delayMs: 600, timeoutMs: 10000 });
}

// ============================================================================
// Resolve single report
// ============================================================================

export async function adminResolveMessageReport({ reportId, status, notes = null }) {
  if (!reportId) throw new Error('reportId is required');
  if (!VALID_RESOLVE_STATUSES.includes(status)) {
    throw new Error(`Invalid status. Must be one of: ${VALID_RESOLVE_STATUSES.join(', ')}`);
  }

  const safeNotes = notes ? sanitizeText(notes, MAX_NOTES_LEN) : null;

  const call = async () => {
    const { error } = await supabase.rpc('admin_resolve_message_report', {
      p_report_id: reportId,
      p_status: status,
      p_notes: safeNotes,
    });
    if (error) throw error;
    return { ok: true };
  };

  return withRetry(call, { maxRetries: 2, delayMs: 600, timeoutMs: 10000 });
}

// ============================================================================
// Bulk resolve reports
// ============================================================================

export async function adminBulkResolveMessageReports({ reportIds, status, notes = null }) {
  if (!Array.isArray(reportIds) || reportIds.length === 0) {
    throw new Error('reportIds must be a non-empty array');
  }
  if (!VALID_RESOLVE_STATUSES.includes(status)) {
    throw new Error(`Invalid status. Must be one of: ${VALID_RESOLVE_STATUSES.join(', ')}`);
  }

  const safeNotes = notes ? sanitizeText(notes, MAX_NOTES_LEN) : null;

  const call = async () => {
    const { data, error } = await supabase.rpc('admin_bulk_resolve_message_reports', {
      p_report_ids: reportIds,
      p_status: status,
      p_notes: safeNotes,
    });
    if (error) throw error;
    return { updated: data || reportIds.length };
  };

  return withRetry(call, { maxRetries: 2, delayMs: 600, timeoutMs: 15000 });
}

// ============================================================================
// Export reports (CSV-ready JSON)
// ============================================================================

export async function adminExportMessageReports({ status = null, search = null } = {}) {
  const safeStatus = VALID_STATUSES.includes(status) ? status : null;
  const safeSearch = sanitizeText(search, MAX_SEARCH_LEN) || null;

  const call = async () => {
    const { data, error } = await supabase.rpc('admin_export_message_reports', {
      p_status: safeStatus,
      p_search: safeSearch,
    });
    if (error) throw error;
    return data || [];
  };

  return withRetry(call, { maxRetries: 2, delayMs: 600, timeoutMs: 20000 });
}

// ============================================================================
// Hard delete report (super_admin only)
// ============================================================================

export async function adminDeleteMessageReport(reportId) {
  if (!reportId) throw new Error('reportId is required');

  const call = async () => {
    const { error } = await supabase.rpc('admin_delete_message_report', {
      p_report_id: reportId,
    });
    if (error) throw error;
    return { ok: true };
  };

  return withRetry(call, { maxRetries: 2, delayMs: 600, timeoutMs: 10000 });
}
