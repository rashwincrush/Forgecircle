// Privacy API — wraps GDPR/DPDP RPCs for frontend use
// Branch: fix/p0-boundary-hardening-2026-07-03
// Scope: Cookie consent, data subject requests, privacy consents, breach incidents

import { supabase } from '../utils/supabase';
import { mapFeatureFlagError } from '../utils/featureFlagErrorMap';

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
  const { data, error } = await supabase.rpc('get_data_subject_requests_for_admin');
  if (error) throw checkError(error);
  return data || [];
}

// Admin: update data subject request status
export async function updateDataSubjectRequest(requestId, status, adminNotes) {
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
  const { data, error } = await supabase
    .from('privacy_incidents')
    .select('*')
    .order('created_at', { ascending: false });
  if (error) throw checkError(error);
  return data || [];
}

export async function createPrivacyIncident({ incidentType, severity, summary, details, affectedUsersCount }) {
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
  return data;
}

export async function updatePrivacyIncident(id, { status, resolvedAt }) {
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
