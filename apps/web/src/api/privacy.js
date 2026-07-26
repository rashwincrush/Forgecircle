// Privacy API — wraps GDPR/DPDP RPCs for frontend use
// Branch: fix/p0-boundary-hardening-2026-07-03
// Scope: Cookie consent, data subject requests, privacy consents, breach incidents

import { supabase } from '../utils/supabase';
import { mapFeatureFlagError } from '../utils/featureFlagErrorMap';

/**
 * Client-side role guard for admin-only privacy functions.
 * Throws a clear error if the current user is not admin or super_admin.
 * RLS remains the source of truth, but this prevents silent empty results
 * and gives the user an actionable error message.
 */
async function requireAdmin() {
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) throw new Error('Not authenticated');
  const { data: prof } = await supabase
    .from('profiles')
    .select('role')
    .eq('id', user.id)
    .maybeSingle();
  const role = prof?.role;
  if (role !== 'admin' && role !== 'super_admin') {
    const err = new Error('Admin access required for this operation.');
    err.code = 'ADMIN_REQUIRED';
    throw err;
  }
  return role;
}

/**
 * Client-side role guard for super_admin-only privacy functions.
 * Privacy incidents, sub-processor writes, and retention policy writes
 * are super_admin-only at the RLS level.
 */
async function requireSuperAdmin() {
  const role = await requireAdmin();
  if (role !== 'super_admin') {
    const err = new Error('Super admin access required for this operation.');
    err.code = 'SUPER_ADMIN_REQUIRED';
    throw err;
  }
}

function checkError(error) {
  if (!error) return null;
  const { isFlagDenied, isTierDenied, message } = mapFeatureFlagError(error);
  if (isFlagDenied || isTierDenied) {
    const friendlyError = new Error(message);
    friendlyError.code = isFlagDenied ? 'FEATURE_DISABLED' : 'TIER_DENIED';
    return friendlyError;
  }
  return error;
}

// ============================================================================
// Cookie Consent
// ============================================================================

export async function logCookieConsent({
  anonymousSessionId,
  consentVersion,
  policyVersion,
  categoriesAccepted = [],
  categoriesRejected = [],
  sourcePage = window.location.pathname,
}) {
  const { data, error } = await supabase.rpc('log_cookie_consent', {
    p_anonymous_session_id: anonymousSessionId,
    p_consent_version: consentVersion,
    p_policy_version: policyVersion,
    p_categories_accepted: categoriesAccepted,
    p_categories_rejected: categoriesRejected,
    p_source_page: sourcePage,
  });
  if (error) throw checkError(error);
  return data;
}

export async function getMyCookieConsentHistory() {
  const { data, error } = await supabase.rpc('get_my_cookie_consent_history');
  if (error) throw checkError(error);
  return data || [];
}

// ============================================================================
// Data Subject Requests (GDPR Article 15-21 / DPDP Section 11-12)
// ============================================================================

export async function submitDataSubjectRequest(requestType, details) {
  const { data, error } = await supabase.rpc('submit_data_subject_request', {
    p_request_type: requestType,
    p_details: details,
  });
  if (error) throw checkError(error);
  return data;
}

export async function getMyDataSubjectRequests() {
  const { data, error } = await supabase.rpc('get_my_data_subject_requests');
  if (error) throw checkError(error);
  return data || [];
}

// Admin: get all data subject requests
export async function getAdminDataSubjectRequests() {
  await requireAdmin();
  const { data, error } = await supabase.rpc('get_data_subject_requests_for_admin');
  if (error) throw checkError(error);
  return data || [];
}

// Admin: update data subject request status
export async function updateDataSubjectRequest(requestId, status, adminNotes) {
  await requireAdmin();
  const { data, error } = await supabase.rpc('update_data_subject_request', {
    p_request_id: requestId,
    p_status: status,
    p_admin_notes: adminNotes,
  });
  if (error) throw checkError(error);
  return data;
}

// ============================================================================
// Data Export (GDPR Article 15 / DPDP Section 11)
// ============================================================================

export async function requestMyDataExport() {
  const { data, error } = await supabase.rpc('request_my_data_export');
  if (error) throw checkError(error);
  return data;
}

export async function getMyExportDownloadUrl(exportId) {
  const { data, error } = await supabase.rpc('get_my_export_download_url', {
    p_export_id: exportId,
  });
  if (error) throw checkError(error);
  return data;
}

// ============================================================================
// Account Deletion (GDPR Article 17 / DPDP Section 12)
// ============================================================================

export async function requestAccountDeletion(reason) {
  const { data: { user } } = await supabase.auth.getUser();
  const { data, error } = await supabase
    .from('account_deletion_requests')
    .insert({
      reason,
      user_id: user?.id,
      initiated_by: 'user_self',
    })
    .select()
    .single();
  if (error) throw checkError(error);
  return data;
}

export async function getMyDeletionRequests() {
  const { data, error } = await supabase
    .from('account_deletion_requests')
    .select('*')
    .order('created_at', { ascending: false });
  if (error) throw checkError(error);
  return data || [];
}

// ============================================================================
// Privacy Incidents / Breach Notifications (GDPR Article 33-34 / DPDP Section 8(6))
// ============================================================================

export async function getPrivacyIncidents() {
  await requireSuperAdmin();
  // P2-SEC: Log breach data access for audit trail
  try {
    await supabase.rpc('log_breach_access', { p_action: 'view_incidents' });
  } catch (_) { /* ignore audit logging errors */ }
  const { data, error } = await supabase
    .from('privacy_incidents')
    .select('*')
    .order('created_at', { ascending: false });
  if (error) throw checkError(error);
  return data || [];
}

export async function createPrivacyIncident({ incidentType, severity, summary, details, affectedUsersCount }) {
  await requireSuperAdmin();
  const { data, error } = await supabase
    .from('privacy_incidents')
    .insert({
      incident_type: incidentType,
      severity,
      summary,
      details: details || null,
      affected_users_count: affectedUsersCount || null,
      reported_by: (await supabase.auth.getUser()).data?.user?.id || null,
    })
    .select()
    .single();
  if (error) throw checkError(error);
  // P2-SEC: Log breach incident creation for audit trail
  await supabase.rpc('log_breach_access', {
    p_action: 'create_incident',
    p_incident_id: data?.id || null,
  }).catch(() => {});
  return data;
}

export async function updatePrivacyIncident(id, { status, resolvedAt }) {
  await requireSuperAdmin();
  const updates = {};
  if (status) updates.status = status;
  if (resolvedAt) updates.resolved_at = resolvedAt;
  const { data, error } = await supabase
    .from('privacy_incidents')
    .update(updates)
    .eq('id', id)
    .select()
    .single();
  if (error) throw checkError(error);
  return data;
}

// ============================================================================
// Sub-processor Registry (GDPR Article 28 / DPDP Section 8)
// ============================================================================

export async function getSubProcessors() {
  const { data, error } = await supabase
    .from('sub_processors')
    .select('*')
    .order('name', { ascending: true });
  if (error) throw checkError(error);
  return data || [];
}

// ============================================================================
// Retention Policies (GDPR Article 5(1)(e) / DPDP Section 8)
// ============================================================================

export async function getRetentionPolicies() {
  const { data, error } = await supabase
    .from('retention_policies')
    .select('*')
    .eq('is_active', true)
    .order('module', { ascending: true });
  if (error) throw checkError(error);
  return data || [];
}

// ============================================================================
// Privacy Settings (Profile Visibility / Contact Visibility)
// ============================================================================

export async function getMyPrivacySettings() {
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) throw new Error('Not authenticated');
  const { data, error } = await supabase
    .from('profiles')
    .select('is_private, show_email, show_phone, show_contact_info, searchable_in_directory, profile_visibility')
    .eq('id', user.id)
    .maybeSingle();
  if (error) throw checkError(error);
  return data || {};
}

export async function updateMyPrivacySettings(settings) {
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) throw new Error('Not authenticated');
  const allowedFields = {};
  const permitted = ['is_private', 'show_email', 'show_phone', 'show_contact_info', 'searchable_in_directory', 'profile_visibility'];
  for (const key of permitted) {
    if (key in settings) allowedFields[key] = settings[key];
  }
  const { data, error } = await supabase
    .from('profiles')
    .update(allowedFields)
    .eq('id', user.id)
    .select('is_private, show_email, show_phone, show_contact_info, searchable_in_directory, profile_visibility')
    .maybeSingle();
  if (error) throw checkError(error);
  return data;
}

// ============================================================================
// Granular Consent Management (Data Processing Categories)
// ============================================================================

export async function getMyConsentPreferences() {
  const { data, error } = await supabase.rpc('get_my_consent_preferences');
  if (error) throw checkError(error);
  return data || [];
}

export async function updateMyConsentPreference(consentType, granted) {
  const { data, error } = await supabase.rpc('update_my_consent_preference', {
    p_consent_type: consentType,
    p_granted: granted,
  });
  if (error) throw checkError(error);
  return data;
}
