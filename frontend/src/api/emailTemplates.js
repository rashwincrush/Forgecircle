// Email Templates API wrappers

import { supabase } from '../utils/supabase';

/**
 * Get email templates with optional filters
 * @param {{ templateKey?: string, category?: string, isActive?: boolean, search?: string, limit?: number, offset?: number }} params
 */
export async function getEmailTemplates({ templateKey, category, isActive, search, limit = 50, offset = 0 } = {}) {
	const { data, error } = await supabase.rpc('get_email_templates', {
		p_template_key: templateKey ?? null,
		p_category: category ?? null,
		p_is_active: isActive ?? null,
		p_search: search ?? null,
		p_limit: limit,
		p_offset: offset,
	});

	if (error) throw error;
	return data;
}

/**
 * Get email template by ID
 * @param {string} templateId
 */
export async function getEmailTemplateById(templateId) {
	const { data, error } = await supabase.rpc('get_email_template_by_id', {
		p_template_id: templateId,
	});

	if (error) throw error;
	return data;
}

/**
 * Create new email template
 * @param {{ templateKey: string, subject: string, htmlContent: string, textContent?: string, fromEmail?: string, fromName?: string, category?: string, isActive?: boolean }} params
 */
export async function createEmailTemplate({ templateKey, subject, htmlContent, textContent, fromEmail, fromName, category, isActive }) {
	const { data, error } = await supabase.rpc('create_email_template', {
		p_template_key: templateKey,
		p_subject: subject,
		p_html_content: htmlContent,
		p_text_content: textContent ?? null,
		p_from_email: fromEmail ?? 'noreply@forgecircle.com',
		p_from_name: fromName ?? 'ForgeCircle Platform',
		p_category: category ?? 'transactional',
		p_is_active: isActive ?? true,
	});

	if (error) throw error;
	return data;
}

/**
 * Update email template
 * @param {{ templateId: string, subject?: string, htmlContent?: string, textContent?: string, fromEmail?: string, fromName?: string, category?: string, isActive?: boolean, changeNotes?: string }} params
 */
export async function updateEmailTemplate({ templateId, subject, htmlContent, textContent, fromEmail, fromName, category, isActive, changeNotes }) {
	const { data, error } = await supabase.rpc('update_email_template', {
		p_template_id: templateId,
		p_subject: subject ?? null,
		p_html_content: htmlContent ?? null,
		p_text_content: textContent ?? null,
		p_from_email: fromEmail ?? null,
		p_from_name: fromName ?? null,
		p_category: category ?? null,
		p_is_active: isActive ?? null,
		p_change_notes: changeNotes ?? null,
	});

	if (error) throw error;
	return data;
}

/**
 * Delete email template
 * @param {string} templateId
 */
export async function deleteEmailTemplate(templateId) {
	const { data, error } = await supabase.rpc('delete_email_template', {
		p_template_id: templateId,
	});

	if (error) throw error;
	return data;
}

/**
 * Get email template versions
 * @param {{ templateId: string, limit?: number, offset?: number }} params
 */
export async function getEmailTemplateVersions({ templateId, limit = 20, offset = 0 }) {
	const { data, error } = await supabase.rpc('get_email_template_versions', {
		p_template_id: templateId,
		p_limit: limit,
		p_offset: offset,
	});

	if (error) throw error;
	// Map backend column names to frontend expectations
	return data?.map(v => ({
		...v,
		version_number: v.version,
		html_content: v.html_body,
		text_content: v.text_body,
		change_notes: v.change_reason,
	})) || [];
}

/**
 * Rollback email template to specific version
 * @param {{ templateId: string, versionNumber: number }} params
 */
export async function rollbackEmailTemplateVersion({ templateId, versionNumber }) {
	const { data, error } = await supabase.rpc('rollback_email_template_version', {
		p_template_id: templateId,
		p_version_number: versionNumber,
	});

	if (error) throw error;
	return data;
}

/**
 * Test send email template
 * @param {{ templateKey: string, testEmail: string, templateData?: object }} params
 */
export async function testSendEmailTemplate({ templateKey, testEmail, templateData = {} }) {
	const { data, error } = await supabase.rpc('test_send_email_template', {
		p_template_key: templateKey,
		p_test_email: testEmail,
		p_template_data: templateData,
	});

	if (error) throw error;
	return data;
}
