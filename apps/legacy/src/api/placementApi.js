/**
 * Placement Lite API helpers
 * FADOS V4 Phase 1
 */

import { supabase } from '../utils/supabase';

// ---------------------------------------------------------------------------
// Companies CRM
// ---------------------------------------------------------------------------

export async function fetchCompaniesForCrm() {
  const { data, error } = await supabase
    .from('companies')
    .select('*')
    .order('name', { ascending: true });
  return { data: data || [], error };
}

export async function fetchCompanyForCrm(id) {
  const { data, error } = await supabase
    .from('companies')
    .select('*')
    .eq('id', id)
    .single();
  return { data, error };
}

export async function createCompanyCrm(payload) {
  const { data, error } = await supabase
    .from('companies')
    .insert(payload)
    .select()
    .single();
  return { data, error };
}

export async function updateCompanyCrm(id, updates) {
  const { data, error } = await supabase
    .from('companies')
    .update(updates)
    .eq('id', id)
    .select()
    .single();
  return { data, error };
}

export async function fetchAdminProfiles() {
  const { data, error } = await supabase
    .from('profiles')
    .select('id, email, full_name, role')
    .in('role', ['admin', 'super_admin'])
    .eq('approval_status', 'approved')
    .eq('is_deleted', false)
    .order('full_name', { ascending: true });
  return { data: data || [], error };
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

export async function fetchPlacementDrives() {
  const { data, error } = await supabase
    .from('placement_drives')
    .select('*, companies(name)')
    .order('created_at', { ascending: false });
  return { data: data || [], error };
}

export async function fetchPlacementDrive(id) {
  const { data, error } = await supabase
    .from('placement_drives')
    .select('*, companies(name)')
    .eq('id', id)
    .single();
  return { data, error };
}

export async function createPlacementDrive(payload) {
  const { data, error } = await supabase
    .from('placement_drives')
    .insert(payload)
    .select()
    .single();
  return { data, error };
}

export async function createPlacementJobForDrive(payload) {
  const { data, error } = await supabase
    .from('jobs')
    .insert({
      ...payload,
      placement_visibility: 'drive_only',
      placement_status: 'drive_open',
    })
    .select()
    .single();
  return { data, error };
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
  const { data, error } = await supabase
    .from('job_applications')
    .insert({
      applicant_id: applicantId,
      placement_drive_id: driveId,
      job_id: jobId,
      placement_status: 'applied',
      status: 'submitted',
    })
    .select()
    .single();
  return { data, error };
}

export async function updatePlacementDrive(id, updates) {
  const { data, error } = await supabase
    .from('placement_drives')
    .update(updates)
    .eq('id', id)
    .select()
    .single();
  return { data, error };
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

export async function fetchStudentPlacementProfile(profileId) {
  const { data, error } = await supabase
    .from('student_placement_profiles')
    .select('*')
    .eq('profile_id', profileId)
    .maybeSingle();
  return { data, error };
}

export async function upsertStudentPlacementProfile(payload) {
  const { data, error } = await supabase
    .from('student_placement_profiles')
    .upsert(payload, { onConflict: 'profile_id' })
    .select()
    .single();
  return { data, error };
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

export async function fetchEligibilityRules(driveId, jobId = null) {
  let query = supabase
    .from('placement_eligibility_rules')
    .select('*')
    .eq('placement_drive_id', driveId)
    .order('created_at', { ascending: false });

  if (jobId) {
    query = query.eq('job_id', jobId);
  }

  const { data, error } = await query;
  return { data: data || [], error };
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

// ---------------------------------------------------------------------------
// Phase 2 — Applicant Pipeline + Interviews
// ---------------------------------------------------------------------------

export async function fetchDriveApplicants(driveId) {
  const { data, error } = await supabase
    .rpc('get_drive_applicants', { p_drive_id: driveId });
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
        applicant:applicant_id (id, full_name, email, department, batch)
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
  return { data, error };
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
  return { data, error };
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
      sharer:shared_by_profile_id (id, full_name, email)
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
    .in('placement_status', ['offered', 'hired', 'rejected'])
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

export async function notifyPlacementStatusChange(applicationId, applicantId, newStatus, driveTitle) {
  try {
    const messages = {
      shortlisted: `Congratulations! You have been shortlisted for ${driveTitle}.`,
      interview_scheduled: `An interview has been scheduled for you for ${driveTitle}. Check your placement status page for details.`,
      interview_completed: `Your interview for ${driveTitle} has been completed. Results will be announced soon.`,
      offered: `You have received a placement offer for ${driveTitle}! Check your placement status page to respond.`,
      hired: `Congratulations! You have been hired through ${driveTitle}!`,
      rejected: `Your application for ${driveTitle} has been updated. Check your placement status page for details.`,
    };
    const message = messages[newStatus];
    if (!message) return { error: null };
    const { error } = await supabase.from('notifications').insert({
      recipient_id: applicantId,
      type: 'application_status',
      title: 'Placement Update',
      message,
      metadata: { application_id: applicationId, status: newStatus, entity_type: 'application' },
    });
    return { error };
  } catch (e) {
    return { error: e };
  }
}

export async function notifyInterviewScheduled(applicantId, driveTitle, scheduledAt, round) {
  try {
    const { error } = await supabase.from('notifications').insert({
      recipient_id: applicantId,
      type: 'interview_scheduled',
      title: 'Interview Scheduled',
      message: `Your interview (Round ${round}) for ${driveTitle} is scheduled for ${new Date(scheduledAt).toLocaleString()}.`,
      metadata: { drive_title: driveTitle, scheduled_at: scheduledAt, round, entity_type: 'application' },
    });
    return { error };
  } catch (e) {
    return { error: e };
  }
}

export async function notifyOfferCreated(applicantId, driveTitle, role, ctc) {
  try {
    const { error } = await supabase.from('notifications').insert({
      recipient_id: applicantId,
      type: 'offer_letter_received',
      title: 'Placement Offer Received',
      message: `You have received a placement offer for ${role} at ${driveTitle}${ctc ? ` (CTC: ₹${Number(ctc).toLocaleString('en-IN')})` : ''}. Please review and respond.`,
      metadata: { drive_title: driveTitle, role, ctc, entity_type: 'application' },
    });
    return { error };
  } catch (e) {
    return { error: e };
  }
}

export async function notifyInterviewRescheduled(applicantId, driveTitle, newTime, round) {
  try {
    const { error } = await supabase.from('notifications').insert({
      recipient_id: applicantId,
      type: 'interview_scheduled',
      title: 'Interview Rescheduled',
      message: `Your interview (Round ${round}) for ${driveTitle} has been rescheduled to ${new Date(newTime).toLocaleString()}.`,
      metadata: { drive_title: driveTitle, new_time: newTime, round, entity_type: 'application' },
    });
    return { error };
  } catch (e) {
    return { error: e };
  }
}
