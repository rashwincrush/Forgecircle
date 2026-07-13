// Admin Moderation API — wraps message report RPCs for admin use
// All calls go through SECURITY DEFINER RPCs with RLS enforcement.

import { supabase } from '../utils/supabase';
import logger from '../utils/logger';

/**
 * List message reports with pagination and filters.
 */
export async function adminListMessageReports({ status, page = 1, pageSize = 20 } = {}) {
  const from = (page - 1) * pageSize;
  const to = from + pageSize - 1;
  let query = supabase.from('message_reports').select('*', { count: 'exact' }).order('created_at', { ascending: false }).range(from, to);
  if (status) query = query.eq('status', status);
  const { data, error, count } = await query;
  if (error) {
    logger.error('adminListMessageReports error:', error);
    throw error;
  }
  return { reports: data, total: count };
}

/**
 * Get aggregate stats for message reports.
 */
export async function adminMessageReportStats() {
  const { data, error } = await supabase.rpc('admin_message_report_stats');
  if (error) {
    logger.error('adminMessageReportStats error:', error);
    throw error;
  }
  return data;
}

/**
 * Resolve a single message report.
 */
export async function adminResolveMessageReport(reportId, resolution, notes) {
  const { data, error } = await supabase.rpc('admin_resolve_message_report', {
    p_report_id: reportId,
    p_resolution: resolution,
    p_notes: notes,
  });
  if (error) {
    logger.error('adminResolveMessageReport error:', error);
    throw error;
  }
  return data;
}

/**
 * Bulk resolve multiple message reports.
 */
export async function adminBulkResolveMessageReports(reportIds, resolution, notes) {
  const { data, error } = await supabase.rpc('admin_bulk_resolve_message_reports', {
    p_report_ids: reportIds,
    p_resolution: resolution,
    p_notes: notes,
  });
  if (error) {
    logger.error('adminBulkResolveMessageReports error:', error);
    throw error;
  }
  return data;
}

/**
 * Export message reports as CSV (returns signed URL or blob).
 */
export async function adminExportMessageReports({ status } = {}) {
  const { data, error } = await supabase.rpc('admin_export_message_reports', {
    p_status: status || null,
  });
  if (error) {
    logger.error('adminExportMessageReports error:', error);
    throw error;
  }
  return data;
}

/**
 * Delete a message report (soft delete).
 */
export async function adminDeleteMessageReport(reportId) {
  const { data, error } = await supabase.rpc('admin_delete_message_report', {
    p_report_id: reportId,
  });
  if (error) {
    logger.error('adminDeleteMessageReport error:', error);
    throw error;
  }
  return data;
}
