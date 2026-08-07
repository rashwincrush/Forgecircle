/**
 * Placement Lite API helpers
 * ForgeRouter V4 Phase 1
 */

import { supabase } from '../utils/supabase';
import logger from '../utils/logger';

// ---------------------------------------------------------------------------
// Input validation helpers
// ---------------------------------------------------------------------------

const UUID_RE = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

function validateId(id, field = 'id') {
  if (!id || typeof id !== 'string' || !UUID_RE.test(id)) {
    return { error: { message: `Invalid ${field}: expected UUID` } };
  }
  return null;
}

function validatePayload(payload, field = 'payload') {
  if (!payload || typeof payload !== 'object' || Object.keys(payload).length === 0) {
    return { error: { message: `Invalid ${field}: expected non-empty object` } };
  }
  return null;
}

function logAndReturn(result, context) {
  if (result.error) {
    logger.error(`placementApi:${context} failed`, { error: result.error?.message || String(result.error) });
  }
  return result;
}

// ---------------------------------------------------------------------------
// Companies CRM
// ---------------------------------------------------------------------------

const COMPANY_COLUMNS = 'id, name, industry, location, website, linkedin_url, logo_url, verification_status, relationship_status, placement_owner_id, notes, is_public, is_deleted, created_by, created_at, updated_at';

export async function fetchCompaniesForCrm() {
  const { data, error } = await supabase
    .from('companies')
    .select(COMPANY_COLUMNS)
    .order('name', { ascending: true });
  return logAndReturn({ data: data || [], error }, 'fetchCompaniesForCrm');
}

export async function fetchCompanyForCrm(id) {
  const invalid = validateId(id, 'company id');
  if (invalid) return invalid;
  const { data, error } = await supabase
    .from('companies')
    .select(COMPANY_COLUMNS)
    .eq('id', id)
    .single();
  return logAndReturn({ data, error }, 'fetchCompanyForCrm');
}

export async function createCompanyCrm(payload) {
  const invalid = validatePayload(payload, 'company payload');
  if (invalid) return invalid;
  const { data, error } = await supabase
    .from('companies')
    .insert(payload)
    .select(COMPANY_COLUMNS)
    .single();
  return logAndReturn({ data, error }, 'createCompanyCrm');
}

export async function updateCompanyCrm(id, updates) {
  const invalidId = validateId(id, 'company id');
  if (invalidId) return invalidId;
  const invalidPayload = validatePayload(updates, 'updates');
  if (invalidPayload) return invalidPayload;
  const { data, error } = await supabase
    .from('companies')
    .update(updates)
    .eq('id', id)
    .select(COMPANY_COLUMNS)
    .single();
  return logAndReturn({ data, error }, 'updateCompanyCrm');
}

export async function fetchAdminProfiles() {
  // P0 CLS fix: use SECURITY DEFINER RPC (email column is sensitive under CLS)
  const { data: rpcData, error } = await supabase
    .rpc('list_admin_and_po_profiles');
  const data = Array.isArray(rpcData) ? rpcData : [];
  return logAndReturn({ data, error }, 'fetchAdminProfiles');
}

// ---------------------------------------------------------------------------
// Company 360 — related data (uses existing tables + RLS, no backend changes)
// ---------------------------------------------------------------------------

export async function fetchDrivesForCompany(companyId) {
  const { data, error } = await supabase
    .from('placement_drives')
    .select('id, title, academic_year, season, drive_type, status, open_at, close_at, is_deleted')
    .eq('company_id', companyId)
    .order('created_at', { ascending: false });
  return { data: data || [], error };
}

export async function fetchJobsForCompany(companyId) {
  const { data, error } = await supabase
    .from('jobs')
    .select('id, title, job_type, location, status, is_active, is_approved, created_at, placement_status')
    .eq('company_id', companyId)
    .order('created_at', { ascending: false });
  return { data: data || [], error };
}

export async function fetchTeamMembersForCompany(companyId) {
  const { data, error } = await supabase
    .from('company_team_members')
    .select('id, user_id, role, permissions, invited_by, invited_at, joined_at, is_active')
    .eq('company_id', companyId)
    .order('joined_at', { ascending: false });
  return { data: data || [], error };
}

// ---------------------------------------------------------------------------
// Placement Drives
// ---------------------------------------------------------------------------

const DRIVE_COLUMNS = 'id, title, description, academic_year, season, drive_type, status, open_at, close_at, company_id, is_deleted, created_by, created_at, updated_at, companies(name)';

export async function fetchPlacementDrives() {
  const { data, error } = await supabase
    .from('placement_drives')
    .select(DRIVE_COLUMNS)
    .order('created_at', { ascending: false });
  return logAndReturn({ data: data || [], error }, 'fetchPlacementDrives');
}

export async function fetchPlacementDrive(id) {
  const invalid = validateId(id, 'drive id');
  if (invalid) return invalid;
  const { data, error } = await supabase
    .from('placement_drives')
    .select(DRIVE_COLUMNS)
    .eq('id', id)
    .single();
  return logAndReturn({ data, error }, 'fetchPlacementDrive');
}

export async function createPlacementDrive(payload) {
  const invalid = validatePayload(payload, 'drive payload');
  if (invalid) return invalid;
  const { data, error } = await supabase
    .from('placement_drives')
    .insert(payload)
    .select(DRIVE_COLUMNS)
    .single();
  return logAndReturn({ data, error }, 'createPlacementDrive');
}

export async function createPlacementJobForDrive(payload) {
  const invalid = validatePayload(payload, 'job payload');
  if (invalid) return invalid;
  const { data, error } = await supabase
    .from('jobs')
    .insert({
      ...payload,
      placement_visibility: 'drive_only',
      placement_status: 'drive_open',
    })
    .select()
    .single();
  return logAndReturn({ data, error }, 'createPlacementJobForDrive');
}

export async function fetchOpenPlacementDrives() {
  const { data, error } = await supabase
    .from('placement_drives')
    .select('id, title, description, academic_year, season, drive_type, status, open_at, close_at, companies(id, name)')
    .eq('status', 'open')
    .eq('is_deleted', false)
    .order('created_at', { ascending: false });
  return { data: data || [], error };
}

export async function applyToPlacementDrive(driveId, jobId, applicantId) {
  const invalidDrive = validateId(driveId, 'drive id');
  if (invalidDrive) return invalidDrive;
  const invalidJob = validateId(jobId, 'job id');
  if (invalidJob) return invalidJob;
  const invalidApplicant = validateId(applicantId, 'applicant id');
  if (invalidApplicant) return invalidApplicant;
  // Route through server-side RPC that validates drive status, deadline,
  // job linkage, and duplicate applications (S3 fix).
  const { data, error } = await supabase
    .rpc('apply_to_placement_drive_secure', {
      p_drive_id: driveId,
      p_job_id: jobId,
      p_applicant_id: applicantId,
    });
  return logAndReturn({ data, error }, 'applyToPlacementDrive');
}

// Fetch existing applications for a student so the drives section can show
// "Applied" state persistently (S2 fix — prevents duplicate applies on refresh).
export async function fetchMyApplicationsForDrives(applicantId) {
  const invalid = validateId(applicantId, 'applicant id');
  if (invalid) return invalid;
  const { data, error } = await supabase
    .from('job_applications')
    .select('id, job_id, placement_drive_id, placement_status')
    .eq('applicant_id', applicantId)
    .neq('placement_status', 'withdrawn');
  return { data: data || [], error };
}

export async function updatePlacementDrive(id, updates) {
  const invalidId = validateId(id, 'drive id');
  if (invalidId) return invalidId;
  const invalidPayload = validatePayload(updates, 'updates');
  if (invalidPayload) return invalidPayload;

  // If status is being changed, route through RPC so the DB trigger enforces
  // valid state transitions (draft->open/cancelled, open->closed/cancelled,
  // closed->cancelled). Non-status fields still use direct update.
  if (updates.status) {
    const { error: rpcError } = await supabase
      .rpc('update_placement_drive_status', {
        p_drive_id: id,
        p_new_status: updates.status,
      });
    if (rpcError) {
      return logAndReturn({ data: null, error: rpcError }, 'updatePlacementDrive(status)');
    }
    // If there are additional non-status fields to update, apply them now
    const { status: _status, ...restUpdates } = updates;
    if (Object.keys(restUpdates).length > 0) {
      const { data, error } = await supabase
        .from('placement_drives')
        .update(restUpdates)
        .eq('id', id)
        .select(DRIVE_COLUMNS)
        .single();
      return logAndReturn({ data, error }, 'updatePlacementDrive(extra)');
    }
    // Re-fetch the full drive row after status-only update
    const { data: fullData, error: fullError } = await supabase
      .from('placement_drives')
      .select(DRIVE_COLUMNS)
      .eq('id', id)
      .single();
    return logAndReturn({ data: fullData, error: fullError }, 'updatePlacementDrive(refetch)');
  }

  // No status change — direct update for other fields
  const { data, error } = await supabase
    .from('placement_drives')
    .update(updates)
    .eq('id', id)
    .select(DRIVE_COLUMNS)
    .single();
  return logAndReturn({ data, error }, 'updatePlacementDrive');
}

export async function fetchVerifiedCompanies() {
  const { data, error } = await supabase
    .from('companies')
    .select('id, name')
    .eq('verification_status', 'verified')
    .eq('is_deleted', false)
    .order('name', { ascending: true });
  return { data: data || [], error };
}

export async function fetchLinkableJobs() {
  const { data, error } = await supabase
    .from('jobs')
    .select('id, title, company_id, company_name, status')
    .is('placement_drive_id', null)
    .eq('is_approved', true)
    .eq('is_active', true)
    .eq('is_rejected', false)
    .order('created_at', { ascending: false });
  return { data: data || [], error };
}

export async function fetchDriveJobs(driveId) {
  const { data, error } = await supabase
    .from('jobs')
    .select('id, title, company_name, status, created_at')
    .eq('placement_drive_id', driveId)
    .order('created_at', { ascending: false });
  return { data: data || [], error };
}

export async function linkJobsToDrive(driveId, jobIds) {
  const { data, error } = await supabase
    .from('jobs')
    .update({
      placement_drive_id: driveId,
      placement_visibility: 'drive_only',
      placement_status: 'drive_open',
    })
    .in('id', jobIds)
    .select('id, title');
  return { data, error };
}

export async function unlinkJobFromDrive(jobId) {
  const { data, error } = await supabase
    .from('jobs')
    .update({
      placement_drive_id: null,
      placement_visibility: 'all',
      placement_status: 'not_participating',
    })
    .eq('id', jobId)
    .select('id, title');
  return { data, error };
}

export async function fetchPlacementDriveSummary(driveId) {
  const { data, error } = await supabase
    .rpc('get_placement_drive_summary', { p_placement_drive_id: driveId });
  return { data, error };
}

// ---------------------------------------------------------------------------
// Student Placement Profile
// ---------------------------------------------------------------------------

// FC-021 P0 FIX: Updated to match actual student_placement_profiles schema after adding PLM-05 columns
const STUDENT_PLACEMENT_COLUMNS = 'id, profile_id, cgpa, backlog_status, certifications, skills, projects, internship_experience, linkedin_url, github_url, portfolio_url, placement_profile_complete, created_at, updated_at';

export async function fetchStudentPlacementProfile(profileId) {
  const invalid = validateId(profileId, 'profile id');
  if (invalid) return invalid;
  const { data, error } = await supabase
    .from('student_placement_profiles')
    .select(STUDENT_PLACEMENT_COLUMNS)
    .eq('profile_id', profileId)
    .maybeSingle();
  return logAndReturn({ data, error }, 'fetchStudentPlacementProfile');
}

export async function upsertStudentPlacementProfile(payload) {
  const invalid = validatePayload(payload, 'profile payload');
  if (invalid) return invalid;
  const { data, error } = await supabase
    .from('student_placement_profiles')
    .upsert(payload, { onConflict: 'profile_id' })
    .select(STUDENT_PLACEMENT_COLUMNS)
    .single();
  return logAndReturn({ data, error }, 'upsertStudentPlacementProfile');
}

export async function updatePlacementProfileComplete(profileId, complete) {
  const { data, error } = await supabase
    .from('profiles')
    .update({ placement_profile_complete: complete })
    .eq('id', profileId)
    .select()
    .single();
  return { data, error };
}

// ---------------------------------------------------------------------------
// Phase 2 — Eligibility Rules
// ---------------------------------------------------------------------------

const ELIGIBILITY_RULE_COLUMNS = 'id, placement_drive_id, job_id, rule_name, rule_json, min_cgpa, max_backlogs, eligible_departments, eligible_batches, manual_override_allowed, is_active, created_by, updated_by, created_at, updated_at';

export async function fetchEligibilityRules(driveId, jobId = null) {
  const invalid = validateId(driveId, 'drive id');
  if (invalid) return { data: [], error: invalid.error };
  let query = supabase
    .from('placement_eligibility_rules')
    .select(ELIGIBILITY_RULE_COLUMNS)
    .eq('placement_drive_id', driveId)
    .order('created_at', { ascending: false });

  if (jobId) {
    query = query.eq('job_id', jobId);
  }

  const { data, error } = await query;
  return logAndReturn({ data: data || [], error }, 'fetchEligibilityRules');
}

export async function createEligibilityRule(payload) {
  const { data, error } = await supabase
    .from('placement_eligibility_rules')
    .insert(payload)
    .select()
    .single();
  return { data, error };
}

export async function updateEligibilityRule(id, updates) {
  const { data, error } = await supabase
    .from('placement_eligibility_rules')
    .update(updates)
    .eq('id', id)
    .select()
    .single();
  return { data, error };
}

export async function deleteEligibilityRule(id) {
  const { error } = await supabase
    .from('placement_eligibility_rules')
    .delete()
    .eq('id', id);
  return { error };
}

export async function fetchEligibleStudentsForDrive(driveId, jobId = null) {
  const { data, error } = await supabase
    .rpc('get_eligible_students_for_drive', {
      p_drive_id: driveId,
      p_job_id: jobId,
    });
  return { data: data || [], error };
}

// Fetch the history of manual eligibility overrides applied to a drive's
// applications (Phase 2 — Eligibility Overrides).
// Joins through job_applications to filter by drive_id since the overrides
// table only stores application_id, not placement_drive_id directly.
export async function fetchEligibilityOverrideHistory(driveId) {
  const invalid = validateId(driveId, 'drive id');
  if (invalid) return { data: [], error: invalid.error };
  const { data, error } = await supabase
    .from('placement_eligibility_overrides')
    .select(`
      id, eligible, reason, created_at,
      application:application_id (id, placement_drive_id, applicant_id, applicant:applicant_id (id, full_name))
    `)
    .order('created_at', { ascending: false });
  if (error) return logAndReturn({ data: [], error }, 'fetchEligibilityOverrideHistory');
  // Filter client-side by drive_id through the application join
  const filtered = (data || []).filter(
    (row) => row.application?.placement_drive_id === driveId
  );
  return logAndReturn({ data: filtered, error: null }, 'fetchEligibilityOverrideHistory');
}

// ---------------------------------------------------------------------------
// Phase 2 — Applicant Pipeline + Interviews
// ---------------------------------------------------------------------------

export async function fetchDriveApplicants(driveId, limit = 50, offset = 0) {
  const { data, error } = await supabase
    .rpc('get_drive_applicants', {
      p_drive_id: driveId,
      p_limit: limit,
      p_offset: offset,
    });
  return { data: data || [], error };
}

export async function updateApplicationPipelineStatus(applicationId, newStatus, notes = null) {
  const { data, error } = await supabase
    .rpc('update_application_pipeline_status', {
      p_application_id: applicationId,
      p_new_status: newStatus,
      p_notes: notes,
    });
  return { data, error };
}

export async function scheduleInterview(applicationId, scheduledAt, round = 1, notes = null) {
  const { data, error } = await supabase
    .rpc('schedule_interview', {
      p_application_id: applicationId,
      p_scheduled_at: scheduledAt,
      p_round: round,
      p_notes: notes,
    });
  return { data, error };
}

export async function recordInterviewFeedback(applicationId, feedback, outcome, round = null) {
  const { data, error } = await supabase
    .rpc('record_interview_feedback', {
      p_application_id: applicationId,
      p_feedback: feedback,
      p_outcome: outcome,
      p_round: round,
    });
  return { data, error };
}

export async function manualEligibilityOverride(applicationId, eligible, reason) {
  const { data, error } = await supabase
    .rpc('manual_eligibility_override', {
      p_application_id: applicationId,
      p_eligible: eligible,
      p_reason: reason,
    });
  return { data, error };
}

export async function checkStudentEligibilityForDrive(driveId, jobId = null) {
  const { data, error } = await supabase
    .rpc('check_student_eligibility', {
      p_placement_drive_id: driveId,
      p_job_id: jobId,
    });
  return { data, error };
}

// ---------------------------------------------------------------------------
// Phase 2 — Student Own-Status Visibility
// ---------------------------------------------------------------------------

export async function fetchMyPlacementApplications(profileId) {
  const { data, error } = await supabase
    .from('job_applications')
    .select('*, jobs(id, title, company_name)')
    .eq('applicant_id', profileId)
    .not('placement_drive_id', 'is', null)
    .order('created_at', { ascending: false });
  return { data: data || [], error };
}

export async function fetchMyInterviews(profileId) {
  const { data, error } = await supabase
    .from('job_applications')
    .select('*, jobs(id, title, company_name)')
    .eq('applicant_id', profileId)
    .not('placement_drive_id', 'is', null)
    .not('interview_scheduled_at', 'is', null)
    .order('interview_scheduled_at', { ascending: true });
  return { data: data || [], error };
}

// ---------------------------------------------------------------------------
// Phase 3B — Placement Offers (reuse offer_letters table)
// ---------------------------------------------------------------------------

export async function createPlacementOffer(payload) {
  const { data, error } = await supabase
    .rpc('create_placement_offer', payload);
  return { data, error };
}

export async function fetchPlacementOffersForDrive(driveId) {
  // Step 1: resolve job IDs for this drive (subquery via .in() with builder is not supported)
  const { data: jobs, error: jobsError } = await supabase
    .from('jobs')
    .select('id')
    .eq('placement_drive_id', driveId);
  if (jobsError) return { data: [], error: jobsError };
  const jobIds = (jobs || []).map((j) => j.id);
  if (jobIds.length === 0) return { data: [], error: null };

  const { data, error } = await supabase
    .from('offer_letters')
    .select(`
      id,
      application_id,
      job_id,
      file_path,
      file_name,
      status,
      notes,
      ctc,
      role,
      location,
      joining_date,
      offer_source,
      sent_at,
      expires_at,
      jobs:job_id (id, title, company_name),
      application:application_id (
        id,
        applicant_id,
        applicant:applicant_id (id, full_name, department, batch)
      )
    `)
    .eq('offer_source', 'placement_admin')
    .in('job_id', jobIds);
  const offers = (data || []).map((o) => ({
    ...o,
    applicant: o.application?.applicant || null,
  }));
  return { data: offers, error };
}

export async function fetchMyPlacementOffers(profileId) {
  const { data, error } = await supabase
    .from('offer_letters')
    .select(`
      id,
      application_id,
      job_id,
      status,
      notes,
      ctc,
      role,
      location,
      joining_date,
      offer_source,
      sent_at,
      expires_at,
      jobs:job_id (id, title, company_name)
    `)
    .eq('applicant_id', profileId)
    .eq('offer_source', 'placement_admin')
    .order('sent_at', { ascending: false });
  return { data: data || [], error };
}

export async function respondToPlacementOffer(offerId, response, notes = null) {
  const { data, error } = await supabase
    .rpc('respond_to_placement_offer', {
      p_offer_id: offerId,
      p_response: response,
      p_notes: notes,
    });
  return logAndReturn({ data, error }, 'respondToPlacementOffer');
}

export async function withdrawPlacementOffer(offerId) {
  const { data, error } = await supabase
    .rpc('withdraw_placement_offer', {
      p_offer_id: offerId,
    });
  return { data, error };
}

// PLM-03: Withdraw a placement application (student-initiated)
export async function withdrawPlacementApplication(applicationId) {
  const { data, error } = await supabase
    .rpc('withdraw_application', {
      p_application_id: applicationId,
    });
  return logAndReturn({ data, error }, 'withdrawPlacementApplication');
}

// ---------------------------------------------------------------------------
// Phase 3B — Alumni Referrals (reuse jobs + alumni_referrals)
// ---------------------------------------------------------------------------

export async function fetchMySharedLeads(profileId) {
  // Fetch alumni-shared jobs with their referral outcome status
  const { data, error } = await supabase
    .from('jobs')
    .select(`
      id, title, company_name, approval_status, placement_drive_id, created_at,
      alumni_referrals!left(outcome_status)
    `)
    .eq('shared_by_profile_id', profileId)
    .eq('job_origin', 'alumni_shared')
    .order('created_at', { ascending: false });
  // Flatten outcome_status from the joined alumni_referrals array
  const flattened = (data || []).map((lead) => ({
    ...lead,
    outcome_status: Array.isArray(lead.alumni_referrals) && lead.alumni_referrals.length > 0
      ? lead.alumni_referrals[0].outcome_status
      : null,
  }));
  return { data: flattened, error };
}

export async function fetchMyReferralImpact(profileId) {
  const { data, error } = await supabase
    .rpc('get_my_referral_impact');
  return { data, error };
}

export async function fetchAdminReferralImpact(driveId = null) {
  let query = supabase
    .from('alumni_referrals')
    .select(`
      id,
      job_id,
      shared_by_profile_id,
      outcome_status,
      converted_to_application_at,
      converted_to_offer_at,
      jobs:job_id (id, title, company_name, placement_drive_id),
      sharer:shared_by_profile_id (id, full_name)
    `);

  if (driveId) {
    query = query.eq('jobs.placement_drive_id', driveId);
  }

  const { data, error } = await query.order('created_at', { ascending: false });
  return { data: data || [], error };
}

// ---------------------------------------------------------------------------
// Phase 3B — Placement Reports (reuse existing tables)
// ---------------------------------------------------------------------------

export async function fetchDepartmentPlacementReport(driveId) {
  const { data, error } = await supabase
    .rpc('get_department_placement_report', { p_drive_id: driveId });
  return { data: data || [], error };
}

export async function fetchBatchPlacementReport(driveId) {
  const { data, error } = await supabase
    .rpc('get_batch_placement_report', { p_drive_id: driveId });
  return { data: data || [], error };
}

export async function fetchCompanyHiringReport(driveId) {
  const { data, error } = await supabase
    .rpc('get_company_hiring_report', { p_drive_id: driveId });
  return { data: data || [], error };
}

export async function fetchUnplacedStudents(driveId) {
  const { data, error } = await supabase
    .rpc('get_unplaced_students', { p_drive_id: driveId });
  return { data: data || [], error };
}

export async function fetchOfferStatusReport(driveId) {
  const { data, error } = await supabase
    .from('job_applications')
    .select(`
      id,
      placement_status,
      offer_response_status,
      offer_response_timestamp,
      applicant_id,
      job_id,
      jobs:job_id (id, title, company_name),
      applicant:applicant_id (id, full_name, department, batch)
    `)
    .eq('placement_drive_id', driveId)
    .in('placement_status', ['offered', 'hired', 'rejected', 'offer_declined'])
    .order('created_at', { ascending: false });
  return { data: data || [], error };
}

// ---------------------------------------------------------------------------
// Bulk Messaging
// ---------------------------------------------------------------------------

export async function sendDriveBulkMessage(driveId, subject, message, recipientFilter = 'all') {
  const { data, error } = await supabase
    .rpc('send_drive_bulk_message', {
      p_drive_id: driveId,
      p_subject: subject,
      p_message: message,
      p_recipient_filter: recipientFilter,
    });
  return { data, error };
}

// ---------------------------------------------------------------------------
// Cross-Drive Outcome Summary
// ---------------------------------------------------------------------------

export async function fetchPlacementOutcomeSummary(academicYear = null, department = null, batch = null) {
  const { data, error } = await supabase
    .rpc('get_placement_outcome_summary', {
      p_academic_year: academicYear,
      p_department: department,
      p_batch: batch,
    });
  return { data, error };
}

// ---------------------------------------------------------------------------
// Phase 4 — Placement Notifications (wires to existing notifications table)
// ---------------------------------------------------------------------------
// NOTE: Notification helpers intentionally use try-catch and return { error }
// instead of throwing. Notifications are fire-and-forget side-effects — a
// failed notification insert must NOT crash the parent placement workflow
// (e.g., updating an application status or scheduling an interview).
// Callers should check the returned error and log it, but not block on it.
// ---------------------------------------------------------------------------

export async function notifyPlacementStatusChange(applicationId, applicantId, newStatus, driveTitle) {
  try {
    const messages = {
      shortlisted: `Congratulations! You have been shortlisted for ${driveTitle}.`,
      interview_scheduled: `An interview has been scheduled for you for ${driveTitle}. Check your placement status page for details.`,
      interview_completed: `Your interview for ${driveTitle} has been completed. Results will be announced soon.`,
      offered: `You have received a placement offer for ${driveTitle}! Check your placement status page to respond.`,
      hired: `Congratulations! You have been hired through ${driveTitle}!`,
      rejected: `Your application for ${driveTitle} has been updated. Check your placement status page for details.`,
      offer_declined: `Your offer for ${driveTitle} has been recorded as declined. Contact the placement office if this is an error.`,
    };
    const message = messages[newStatus];
    if (!message) return { error: null };
    // Use notify_user RPC (SECURITY DEFINER, bypasses RLS — direct inserts are
    // blocked by notifications_insert_via_function policy when recipient_id ≠ auth.uid()).
    const { error } = await supabase.schema('public').rpc('notify_user', {
      p_recipient_id: applicantId,
      p_type: 'application_status',
      p_title: 'Placement Update',
      p_message: message,
      p_metadata: { application_id: applicationId, status: newStatus, entity_type: 'application' },
    });
    return { error };
  } catch (e) {
    return { error: e };
  }
}

export async function notifyInterviewScheduled(applicantId, driveTitle, scheduledAt, round) {
  try {
    // Use notify_user RPC (SECURITY DEFINER, bypasses RLS).
    const { error } = await supabase.schema('public').rpc('notify_user', {
      p_recipient_id: applicantId,
      p_type: 'interview_scheduled',
      p_title: 'Interview Scheduled',
      p_message: `Your interview (Round ${round}) for ${driveTitle} is scheduled for ${new Date(scheduledAt).toLocaleString()}.`,
      p_metadata: { drive_title: driveTitle, scheduled_at: scheduledAt, round, entity_type: 'application' },
    });
    return { error };
  } catch (e) {
    return { error: e };
  }
}

export async function notifyOfferCreated(applicantId, driveTitle, role, ctc) {
  try {
    // Use notify_user RPC (SECURITY DEFINER, bypasses RLS).
    const { error } = await supabase.schema('public').rpc('notify_user', {
      p_recipient_id: applicantId,
      p_type: 'offer_letter_received',
      p_title: 'Placement Offer Received',
      p_message: `You have received a placement offer for ${role} at ${driveTitle}${ctc ? ` (CTC: ₹${Number(ctc).toLocaleString('en-IN')})` : ''}. Please review and respond.`,
      p_metadata: { drive_title: driveTitle, role, ctc, entity_type: 'application' },
    });
    return { error };
  } catch (e) {
    return { error: e };
  }
}

export async function notifyInterviewRescheduled(applicantId, driveTitle, newTime, round) {
  try {
    // Use notify_user RPC (SECURITY DEFINER, bypasses RLS).
    const { error } = await supabase.schema('public').rpc('notify_user', {
      p_recipient_id: applicantId,
      p_type: 'interview_scheduled',
      p_title: 'Interview Rescheduled',
      p_message: `Your interview (Round ${round}) for ${driveTitle} has been rescheduled to ${new Date(newTime).toLocaleString()}.`,
      p_metadata: { drive_title: driveTitle, new_time: newTime, round, entity_type: 'application' },
    });
    return { error };
  } catch (e) {
    return { error: e };
  }
}

/**
 * P2 fix: Notify eligible students when a placement drive is published (status -> 'open').
 * Fetches eligible students via RPC, then notifies each via notify_user RPC
 * (SECURITY DEFINER, bypasses RLS — direct inserts are blocked when recipient_id ≠ auth.uid()).
 * Fire-and-forget — must not crash the parent workflow.
 * @param {{ driveId: string, driveTitle: string }} params
 * @returns {Promise<{ error: any | null, notified: number }>}
 */
export async function notifyStudentsDrivePublished({ driveId, driveTitle }) {
  try {
    const { data: eligibleStudents, error: eligErr } = await supabase.rpc('get_eligible_students_for_drive', {
      p_drive_id: driveId,
      p_job_id: null,
    });
    if (eligErr || !eligibleStudents || eligibleStudents.length === 0) {
      return { error: eligErr || null, notified: 0 };
    }

    const recipientIds = eligibleStudents
      .map((s) => s.profile_id)
      .filter(Boolean);

    if (recipientIds.length === 0) return { error: null, notified: 0 };

    const title = 'New Placement Drive Open';
    const message = `Placement drive "${driveTitle}" is now open for applications. Check your placement dashboard for details.`;
    const metadata = { drive_id: driveId, drive_title: driveTitle, entity_type: 'placement_drive' };

    // Use notify_user RPC for each student (SECURITY DEFINER bypasses RLS)
    const results = await Promise.all(
      recipientIds.map((rid) =>
        supabase.schema('public').rpc('notify_user', {
          p_recipient_id: rid,
          p_type: 'placement_drive_published',
          p_title: title,
          p_message: message,
          p_metadata: metadata,
        })
      )
    );
    const firstError = results.find((r) => r.error)?.error || null;
    return { error: firstError, notified: recipientIds.length };
  } catch (e) {
    return { error: e, notified: 0 };
  }
}

// ---------------------------------------------------------------------------
// Phase 5 — Action-Driven Fixes (S2/S5/S6/S8/A3/A4/A5/A6/AL5/AL6/E2/E3)
// ---------------------------------------------------------------------------

// RA-FIX-E: Manual fallback for auto-closing expired drives.
// pg_cron runs hourly, but if it fails or isn't installed, this function
// can be called fire-and-forget on dashboard load to close expired drives.
export async function autoCloseExpiredDrives() {
  try {
    const { data, error } = await supabase
      .schema('public')
      .rpc('auto_close_expired_drives');
    if (error) logger.warn('[autoCloseExpiredDrives] RPC error:', error?.message);
    return { data, error };
  } catch (e) {
    logger.warn('[autoCloseExpiredDrives] exception:', e?.message);
    return { data: null, error: e };
  }
}

// S5: Fetch offer with expiry details
export async function fetchMyPlacementOffersWithExpiry(applicantId) {
  const invalid = validateId(applicantId, 'applicant id');
  if (invalid) return invalid;
  const { data, error } = await supabase
    .from('offer_letters')
    .select(`
      id, job_id, application_id, status, file_path, file_name, notes,
      ctc, role, location, joining_date, expires_at, sent_at, responded_at,
      offer_source,
      jobs:job_id (id, title, company_name)
    `)
    .eq('applicant_id', applicantId)
    .eq('offer_source', 'placement_admin')
    .order('sent_at', { ascending: false });
  return { data: data || [], error };
}

// A4: Fetch placement audit trail
export async function fetchPlacementAuditTrail(entityType = null, entityId = null, limit = 50) {
  let query = supabase
    .from('activity_events')
    .select(`
      id, action_code, action_label, actor_id, actor_role,
      category, entity_type, entity_id, old_values, new_values,
      metadata, created_at,
      actor:actor_id (id, full_name)
    `)
    .eq('category', 'placement')
    .order('created_at', { ascending: false })
    .limit(limit);

  if (entityType) {
    query = query.eq('entity_type', entityType);
  }
  if (entityId) {
    query = query.eq('entity_id', entityId);
  }

  const { data, error } = await query;
  return { data: data || [], error };
}

// Fetch legacy user_activity_logs entries related to a given company/entity id.
// Used to surface older activity that predates the activity_events audit trail.
export async function fetchUserActivityLogs(companyId, limit = 20) {
  const invalid = validateId(companyId, 'company id');
  if (invalid) return { data: [], error: invalid.error };
  const { data, error } = await supabase
    .from('user_activity_logs')
    .select('action, meta, route, created_at, user_id')
    .or(`meta->>company_id.eq.${companyId},meta->>entity_id.eq.${companyId}`)
    .order('created_at', { ascending: false })
    .limit(limit);
  return logAndReturn({ data: data || [], error }, 'fetchUserActivityLogs');
}

// A5: Bulk eligibility override
export async function bulkEligibilityOverride(applicationIds, eligible, reason) {
  const results = [];
  for (const appId of applicationIds) {
    const { data, error } = await supabase
      .rpc('manual_eligibility_override', {
        p_application_id: appId,
        p_eligible: eligible,
        p_reason: reason,
      });
    results.push({ applicationId: appId, data, error });
  }
  return { data: results, error: null };
}

// A6: Archive drive (soft delete via is_deleted)
export async function archivePlacementDrive(driveId) {
  const invalid = validateId(driveId, 'drive id');
  if (invalid) return invalid;
  const { data, error } = await supabase
    .from('placement_drives')
    .update({ is_deleted: true, updated_at: new Date().toISOString() })
    .eq('id', driveId)
    .select(DRIVE_COLUMNS)
    .single();
  return logAndReturn({ data, error }, 'archivePlacementDrive');
}

// A6: Unarchive drive
export async function unarchivePlacementDrive(driveId) {
  const invalid = validateId(driveId, 'drive id');
  if (invalid) return invalid;
  const { data, error } = await supabase
    .from('placement_drives')
    .update({ is_deleted: false, updated_at: new Date().toISOString() })
    .eq('id', driveId)
    .select(DRIVE_COLUMNS)
    .single();
  return logAndReturn({ data, error }, 'unarchivePlacementDrive');
}

// A6: Fetch drives with archive filter
export async function fetchPlacementDrivesWithArchive(includeArchived = false) {
  let query = supabase
    .from('placement_drives')
    .select(DRIVE_COLUMNS)
    .order('created_at', { ascending: false });

  if (!includeArchived) {
    query = query.eq('is_deleted', false);
  }

  const { data, error } = await query;
  return logAndReturn({ data: data || [], error }, 'fetchPlacementDrivesWithArchive');
}

// AL5: Fetch shared leads with job status (expired/active)
export async function fetchMySharedLeadsWithStatus(profileId) {
  const { data, error } = await supabase
    .from('jobs')
    .select(`
      id, title, company_name, approval_status, placement_drive_id,
      is_active, is_deleted, status, created_at,
      alumni_referrals!left(outcome_status, converted_to_application_at)
    `)
    .eq('shared_by_profile_id', profileId)
    .eq('job_origin', 'alumni_shared')
    .order('created_at', { ascending: false });

  const flattened = (data || []).map((lead) => ({
    ...lead,
    outcome_status: Array.isArray(lead.alumni_referrals) && lead.alumni_referrals.length > 0
      ? lead.alumni_referrals[0].outcome_status
      : null,
    converted_to_application_at: Array.isArray(lead.alumni_referrals) && lead.alumni_referrals.length > 0
      ? lead.alumni_referrals[0].converted_to_application_at
      : null,
    is_expired: !lead.is_active || lead.is_deleted,
  }));

  return { data: flattened, error };
}

// S8: Student appeal request (creates a notification for placement staff)
export async function submitEligibilityAppeal(driveId, jobId, reason) {
  const { data, error } = await supabase
    .rpc('notify_admin', {
      p_type: 'alert',
      p_title: 'Eligibility Appeal Request',
      p_message: `A student has requested an eligibility appeal for a placement drive. Reason: ${reason}`,
      p_severity: 'info',
      p_entity_type: 'eligibility_appeal',
      p_entity_id: driveId,
      p_action_required: true,
      p_extra_metadata: { drive_id: driveId, job_id: jobId, reason, entity_type: 'appeal' },
      p_include_placement_officer: true,
    });
  return logAndReturn({ data, error }, 'submitEligibilityAppeal');
}

// E2: Set co-owner on a job (for employer co-ownership)
export async function setJobCoOwner(jobId, coOwnerId) {
  const invalidJob = validateId(jobId, 'job id');
  if (invalidJob) return invalidJob;
  const { data, error } = await supabase
    .from('jobs')
    .update({ co_owner_id: coOwnerId })
    .eq('id', jobId)
    .select('id, title, co_owner_id')
    .single();
  return { data, error };
}

// E3: Fetch drive applicants for employer (uses company owner policy)
export async function fetchDriveApplicantsForEmployer(companyId, driveId) {
  const { data, error } = await supabase
    .from('job_applications')
    .select(`
      id, job_id, applicant_id, placement_status, created_at,
      jobs:job_id (id, title, placement_drive_id, placement_visibility),
      applicant:applicant_id (id, full_name, email, department, batch)
    `)
    .eq('jobs.placement_drive_id', driveId)
    .eq('jobs.company_id', companyId)
    .order('created_at', { ascending: false });
  return { data: data || [], error };
}

// AL3: Alumni refers a student to a placement drive
// Creates an alumni_referrals record linking the alumni to a drive job.
// The student gets a notification with a link to the drive.
export async function referStudentToDrive(driveJobId, studentId, alumniProfileId) {
  const invalidJob = validateId(driveJobId, 'job id');
  if (invalidJob) return invalidJob;
  const invalidStudent = validateId(studentId, 'student id');
  if (invalidStudent) return invalidStudent;

  // Create the referral record
  const { data, error } = await supabase
    .from('alumni_referrals')
    .insert({
      job_id: driveJobId,
      shared_by_profile_id: alumniProfileId,
      applicant_id: studentId,
      outcome_status: 'pending',
    })
    .select('id')
    .single();

  if (error) return { data: null, error };

  // Notify the student via notify_user RPC (SECURITY DEFINER, bypasses RLS).
  try {
    await supabase.schema('public').rpc('notify_user', {
      p_recipient_id: studentId,
      p_type: 'referral_received',
      p_title: 'Alumni Referral',
      p_message: 'An alumni has referred you to a placement drive job. Check the placement drives page to apply.',
      p_link: '/placement-drives',
      p_metadata: { job_id: driveJobId, alumni_id: alumniProfileId, referral_id: data.id, entity_type: 'referral' },
    });
  } catch (e) {
    // Notification is best-effort
  }

  return { data, error: null };
}

// AL3: Fetch drive jobs that alumni can refer to
export async function fetchDriveJobsForReferral() {
  const { data, error } = await supabase
    .from('jobs')
    .select(`
      id, title, company_name, placement_drive_id,
      placement_drives:placement_drive_id (id, title, status, academic_year, season)
    `)
    .not('placement_drive_id', 'is', null)
    .eq('placement_visibility', 'drive_only')
    .eq('is_active', true)
    .order('created_at', { ascending: false });
  return { data: data || [], error };
}
