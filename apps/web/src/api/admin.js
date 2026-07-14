// Centralized admin RPC wrappers

import { supabase } from '../utils/supabase';
import { withRetry } from '../utils/withRetry';
import { withErrorHandler } from './apiHelpers';
import logger from '../utils/logger';

const ADMIN_RETRY_OPTS = { maxRetries: 3, delayMs: 800, timeoutMs: 15000 };

/**
 * Update profile approval state via centralized admin RPC.
 * @param {{ profileId: string, decision: string, notes?: string | null }} params
 * decision: 'approve' | 'reject' | 'block' | 'unblock' | 'deactivate' | 'reactivate' | 'reset'
 * @returns {Promise<{ data: any|null, error: { message: string, code: string|null }|null }>}
 */
export const adminUpdateProfileApproval = withErrorHandler(({ profileId, decision, notes }) => {
	return withRetry(async () => {
		const { data, error } = await supabase.rpc('admin_update_profile_approval', {
			p_profile_id: profileId,
			p_decision: decision,
			p_notes: notes ?? null,
		});
		if (error) throw error;
		return data;
	}, ADMIN_RETRY_OPTS);
});

/**
 * List profiles for approval queues with optional filters.
 * @param {{ status?: string | null, role?: string | null, search?: string | null, limit?: number, offset?: number }} params
 * status: 'pending' | 'approved' | 'rejected' | null
 * role: 'alumni' | 'student' | 'employer' | 'admin' | null
 */
export const adminListProfilesForApproval = withErrorHandler(({ status, role, search, limit = 50, offset = 0 }) => {
	return withRetry(async () => {
		const { data, error } = await supabase.rpc('admin_list_profiles_for_approval', {
			p_status: status ?? null,
			p_role: role ?? null,
			p_search: search ?? null,
			p_limit: limit,
			p_offset: offset,
		});
		if (error) throw error;
		return data;
	}, ADMIN_RETRY_OPTS);
});

/**
 * Count profiles for admin queues with optional filters.
 * Mirrors admin_list_profiles_for_approval filters to support pagination.
 * @param {{ status?: string | null, role?: string | null, search?: string | null }} params
 */
export async function adminCountProfilesForApproval({ status, role, search }) {
	return withRetry(async () => {
		const { data, error } = await supabase.rpc('admin_count_profiles_for_approval', {
			p_status: status ?? null,
			p_role: role ?? null,
			p_search: search ?? null,
		});
		if (error) throw error;
		// Normalize various possible shapes into a plain number.
		if (typeof data === 'number') return data;
		if (typeof data === 'string') return Number(data) || 0;
		if (Array.isArray(data) && data.length) {
			const first = data[0];
			if (typeof first === 'number') return first;
			if (typeof first === 'string') return Number(first) || 0;
			if (first && typeof first === 'object') {
				const v = Object.values(first)[0];
				if (typeof v === 'number') return v;
				if (typeof v === 'string') return Number(v) || 0;
			}
		}
		if (data && typeof data === 'object') {
			const v = Object.values(data)[0];
			if (typeof v === 'number') return v;
			if (typeof v === 'string') return Number(v) || 0;
		}
		return 0;
	}, ADMIN_RETRY_OPTS);
}

/**
 * Fetch approval/audit history for a given profile.
 * @param {{ profileId: string, limit?: number, offset?: number }} params
 */
export async function adminGetProfileApprovalAudit({ profileId, limit = 50, offset = 0 }) {
	return withRetry(async () => {
		const { data, error } = await supabase.rpc('admin_get_profile_approval_audit', {
			p_profile_id: profileId,
			p_limit: limit,
			p_offset: offset,
		});
		if (error) throw error;
		return data;
	}, ADMIN_RETRY_OPTS);
}

/**
 * FC-OUTCOME-2-P0: Fetch leadership summary metrics (admin-only, read-only).
 * Returns 8 frozen lifetime metrics defined in
 * reports/FC_OUTCOME_2A_METRIC_DEFINITION_FREEZE.md:
 *   total_alumni, verified_alumni, active_mentorships, jobs_posted,
 *   events_published, verified_donation_total, donor_count,
 *   mentor_sessions_completed
 *
 * TS-OUT-11: When { startDate, endDate } are provided, calls the filtered
 * RPC to scope counts to the given date range. When omitted, calls the
 * original all-time RPC (backward compatible).
 *
 * @param {{ startDate?: string | null, endDate?: string | null }} [params]
 * @returns {Promise<{ data: object | null, error: object | null }>}
 */
export async function fetchOutcomeLeadershipSummary({ startDate, endDate } = {}) {
	if (startDate && endDate) {
		const { data, error } = await supabase.rpc(
			'get_outcome_leadership_summary_filtered',
			{ p_start_date: startDate, p_end_date: endDate },
		);
		return { data: data || null, error };
	}
	const { data, error } = await supabase.rpc('get_outcome_leadership_summary');
	return { data: data || null, error };
}

/**
 * FC-OUTCOME-3B: Fetch placement outcome summary (P1) for admin and placement officers.
 * Returns 11 frozen cross-drive placement metrics defined in
 * reports/FC_OUTCOME_3A_PLACEMENT_OUTCOME_DEFINITION_FREEZE.md.
 * @param {{ academicYear?: string | null, department?: string | null, batch?: string | null }} params
 * @returns {Promise<object>} RPC response data
 */
export async function fetchPlacementOutcomeSummary({ academicYear, department, batch } = {}) {
	return withRetry(async () => {
		const { data, error } = await supabase.rpc('get_placement_outcome_summary', {
			p_academic_year: academicYear || null,
			p_department: department || null,
			p_batch: batch || null,
		});
		if (error) throw error;
		return data || null;
	}, ADMIN_RETRY_OPTS);
}

// ─── User Invitation System ──────────────────────────────────────────────────

/**
 * Create a user invitation (admin-only).
 * @param {{ email: string, role: string, firstName?: string, lastName?: string, departmentId?: string, metadata?: object, expiresDays?: number }} params
 * @returns {Promise<object>} Invitation data including token
 */
export async function adminCreateInvitation({ email, role, firstName, lastName, departmentId, metadata, expiresDays }) {
	return withRetry(async () => {
		const { data, error } = await supabase.rpc('admin_create_invitation', {
			p_email: email,
			p_role: role,
			p_first_name: firstName || null,
			p_last_name: lastName || null,
			p_department_id: departmentId || null,
			p_metadata: metadata || {},
			p_expires_days: expiresDays || 7,
		});
		if (error) throw error;
		return data;
	}, ADMIN_RETRY_OPTS);
}

/**
 * List all invitations (admin-only).
 * @param {{ status?: string, role?: string, limit?: number, offset?: number }} params
 * @returns {Promise<Array>} Array of invitation records
 */
export async function adminListInvitations({ status, role, limit = 50, offset = 0 } = {}) {
	return withRetry(async () => {
		const { data, error } = await supabase.rpc('admin_list_invitations', {
			p_status: status || null,
			p_role: role || null,
			p_limit: limit,
			p_offset: offset,
		});
		if (error) throw error;
		return data || [];
	}, ADMIN_RETRY_OPTS);
}

/**
 * Revoke a pending invitation (admin-only).
 * @param {{ invitationId: string, reason?: string }} params
 * @returns {Promise<object>} Result
 */
export async function adminRevokeInvitation({ invitationId, reason }) {
	return withRetry(async () => {
		const { data, error } = await supabase.rpc('admin_revoke_invitation', {
			p_invitation_id: invitationId,
			p_reason: reason || null,
		});
		if (error) throw error;
		return data;
	}, ADMIN_RETRY_OPTS);
}

/**
 * Resend an invitation with a new token (admin-only).
 * @param {{ invitationId: string }} params
 * @returns {Promise<object>} New invitation data including new token
 */
export async function adminResendInvitation({ invitationId }) {
	return withRetry(async () => {
		const { data, error } = await supabase.rpc('admin_resend_invitation', {
			p_invitation_id: invitationId,
		});
		if (error) throw error;
		return data;
	}, ADMIN_RETRY_OPTS);
}

/**
 * Validate an invitation token (public — no auth required).
 * @param {string} token
 * @returns {Promise<object>} Validation result with invite details if valid
 */
export async function validateInvitationToken(token) {
	const { data, error } = await supabase.rpc('validate_invitation_token', {
		p_token: token,
	});
	if (error) throw error;
	return data;
}

// ─── Feature Flag Management ──────────────────────────────────────────────────

/**
 * Fetch all feature flags from the feature_flags table.
 * All authenticated users can read (RLS policy feature_flags_read_all_authenticated).
 * @returns {Promise<Array<{ key: string, enabled: boolean }>>}
 */
export async function getFeatureFlags() {
	const { data, error } = await supabase
		.from('feature_flags')
		.select('key, enabled')
		.order('key', { ascending: true });
	if (error) throw error;
	return data || [];
}

/**
 * Toggle a feature flag on or off.
 * Admin/super_admin only (RLS policy feature_flags_write_admin_only).
 * @param {string} flagKey
 * @param {boolean} enabled
 * @returns {Promise<{ key: string, enabled: boolean }>}
 */
export async function toggleFeatureFlag(flagKey, enabled) {
	const { data, error } = await withRetry(
		async () => {
			const { data, error } = await supabase
				.from('feature_flags')
				.update({ enabled })
				.eq('key', flagKey)
				.select('key, enabled')
				.single();
			if (error) throw error;
			return data;
		},
		ADMIN_RETRY_OPTS
	);
	if (error) throw error;
	logger.info(`[toggleFeatureFlag] ${flagKey} → ${enabled ? 'enabled' : 'disabled'}`);
	return data;
}

/**
 * Get features that depend on the given flag key.
 * Queries feature_dependencies where depends_on_feature_key = flagKey,
 * returning the features that would be affected if this flag is toggled.
 * @param {string} flagKey
 * @returns {Promise<Array<{ feature_key: string, dependency_type: string, notes: string }>>}
 */
export async function getFeatureFlagDependencies(flagKey) {
	const { data, error } = await supabase
		.from('feature_dependencies')
		.select(`
			feature_key,
			dependency_type,
			notes,
			feature_catalog!feature_dependencies_feature_key_fkey ( display_name, module )
		`)
		.eq('depends_on_feature_key', flagKey);
	if (error) throw error;
	return data || [];
}
