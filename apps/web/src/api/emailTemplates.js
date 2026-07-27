// Email Templates API — wraps email template CRUD RPCs for frontend use
// All calls go through Supabase RPCs with RLS enforcement.

import { supabase } from '../utils/supabase';
import logger from '../utils/logger';
import { requireAdmin } from './apiHelpers';

/**
 * Fetch all email templates with optional category filter.
 */
export async function getEmailTemplates({ category, status } = {}) {
  let query = supabase.from('email_templates').select('*').order('updated_at', { ascending: false });
  if (category) query = query.eq('category', category);
  if (status) query = query.eq('status', status);
  const { data, error } = await query;
  if (error) {
    logger.error('getEmailTemplates error:', error);
    throw error;
  }
  return data;
}

/**
 * Fetch a single email template by ID.
 */
export async function getEmailTemplateById(id) {
  const { data, error } = await supabase.from('email_templates').select('*').eq('id', id).maybeSingle();
  if (error) {
    logger.error('getEmailTemplateById error:', error);
    throw error;
  }
  return data;
}

/**
 * Create a new email template.
 */
export async function createEmailTemplate(payload) {
  await requireAdmin();
  const { data, error } = await supabase.from('email_templates').insert(payload).select().single();
  if (error) {
    logger.error('createEmailTemplate error:', error);
    throw error;
  }
  return data;
}

/**
 * Update an existing email template.
 */
export async function updateEmailTemplate(id, payload) {
  await requireAdmin();
  const { data, error } = await supabase.from('email_templates').update(payload).eq('id', id).select().single();
  if (error) {
    logger.error('updateEmailTemplate error:', error);
    throw error;
  }
  return data;
}

/**
 * Delete an email template by ID.
 */
export async function deleteEmailTemplate(id) {
  await requireAdmin();
  const { error } = await supabase.from('email_templates').delete().eq('id', id);
  if (error) {
    logger.error('deleteEmailTemplate error:', error);
    throw error;
  }
  return true;
}

/**
 * Fetch version history for a template.
 */
export async function getEmailTemplateVersions(templateId) {
  const { data, error } = await supabase
    .from('email_template_versions')
    .select('*')
    .eq('template_id', templateId)
    .order('created_at', { ascending: false });
  if (error) {
    logger.error('getEmailTemplateVersions error:', error);
    throw error;
  }
  return data;
}

/**
 * Rollback a template to a previous version.
 */
export async function rollbackEmailTemplateVersion(templateId, versionId) {
  await requireAdmin();
  const { data, error } = await supabase.rpc('rollback_email_template_version', {
    p_template_id: templateId,
    p_version_id: versionId,
  });
  if (error) {
    logger.error('rollbackEmailTemplateVersion error:', error);
    throw error;
  }
  return data;
}

/**
 * Send a test email using a template.
 */
export async function testSendEmailTemplate(templateId, recipientEmail) {
  await requireAdmin();
  const { data, error } = await supabase.functions.invoke('send-templated-email', {
    body: { template_id: templateId, to_email: recipientEmail, is_test: true },
  });
  if (error) {
    logger.error('testSendEmailTemplate error:', error);
    throw error;
  }
  return data;
}
