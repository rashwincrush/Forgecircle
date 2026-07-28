import { supabase } from '../utils/supabase';

export async function getAuthSession() {
  const { data: { session }, error } = await supabase.auth.getSession();
  if (error) throw error;
  return { data: { session } };
}

export async function getJobForOwner(jobId, isAdmin = false, userId = null) {
  let query = supabase
    .from('jobs')
    .select('id, title, posted_by, user_id, created_by, company_id')
    .eq('id', jobId);

  if (!isAdmin && userId) {
    query = query.or(`posted_by.eq.${userId},user_id.eq.${userId},created_by.eq.${userId}`);
  }

  return query.single();
}

export async function getApplicationsForJob(jobId, limit, offset) {
  const { data, error } = await supabase.rpc('get_applications_for_job_v2', {
    p_job_id: jobId,
    p_limit: limit,
    p_offset: offset,
  });
  if (error) throw error;
  return data;
}

export async function getResumePathForViewer(applicationId) {
  const { data, error } = await supabase.rpc(
    'get_job_application_resume_path_for_viewer',
    { p_application_id: applicationId }
  );
  if (error) throw error;
  if (!data) throw new Error('Could not retrieve resume path');
  return data;
}

export async function getSignedResumeUrl(resumePath, expiresIn = 3600) {
  const { data: signed, error } = await supabase
    .storage
    .from('resumes')
    .createSignedUrl(resumePath, expiresIn);
  if (error) throw error;
  if (!signed?.signedUrl) throw new Error('Could not generate resume URL');
  return signed.signedUrl;
}

export async function getProfileByIdForName(applicantId) {
  const { data, error } = await supabase
    .from('profiles')
    .select('full_name, name, first_name, last_name')
    .eq('id', applicantId)
    .maybeSingle();
  if (error) throw error;
  return data;
}

export async function setApplicationStatus(
  applicationId,
  newStatus,
  previousStatus,
  rejectionReason = null,
  notes = null,
  internalNotes = null
) {
  const { error } = await supabase.rpc('set_application_status', {
    p_application_id: applicationId,
    p_status: newStatus,
    p_notes: notes,
    p_rejection_reason: rejectionReason,
    p_internal_notes: internalNotes,
  });
  if (error) throw error;
}

export async function uploadOfferLetter(file, filePath) {
  const { error } = await supabase.storage
    .from('offer-letters')
    .upload(filePath, file, {
      cacheControl: '3600',
    });
  if (error) throw new Error(`Failed to upload file: ${error.message}`);
}

export async function sendOfferLetter(applicationId, filePath, fileName, notes = null) {
  const { data, error } = await supabase.rpc('send_offer_letter', {
    p_application_id: applicationId,
    p_file_path: filePath,
    p_file_name: fileName,
    p_notes: notes,
  });
  if (error) throw error;
  return data;
}

export async function removeOfferLetter(filePath) {
  const { data, error } = await supabase.storage
    .from('offer-letters')
    .remove([filePath]);
  if (error) throw error;
  return data;
}

export async function revertApplicationStatus(applicationId, previousStatus) {
  const { error } = await supabase.rpc('set_application_status', {
    p_application_id: applicationId,
    p_status: previousStatus,
    p_notes: null,
  });
  if (error) throw error;
}

export async function saveApplicationNotes(applicationId, employerInternalNotes, interviewNotes) {
  const { error } = await supabase
    .from('job_applications')
    .update({
      employer_internal_notes: employerInternalNotes,
      interview_notes: interviewNotes,
    })
    .eq('id', applicationId);
  if (error) throw error;
}

export async function getMyJobApplicationStatuses(userId) {
  const { data, error } = await supabase
    .from('job_applications')
    .select(`
      id,
      created_at,
      status,
      resume_url,
      rejection_reason,
      jobs:job_id!inner (id, title, company_name, source_type)
    `)
    .eq('applicant_id', userId)
    .order('created_at', { ascending: false });
  if (error) throw error;
  return data || [];
}

export async function getOfferLetterForApplicant(applicationId) {
  const { data, error } = await supabase.rpc('get_offer_letter_for_applicant', { p_application_id: applicationId });
  if (error) throw error;
  return data;
}

export async function bulkSetApplicationStatus(ids, targetStatus) {
  const { data, error } = await supabase.rpc('bulk_set_application_status', {
    p_application_ids: ids,
    p_status: targetStatus,
    p_notes: null,
  });
  if (error) throw error;
  return data;
}
