import { supabase } from '../utils/supabase';

export async function getDashboardSummaryForUser(userId, { signal } = {}) {
  const { data, error } = await supabase.rpc('get_dashboard_summary_for_user', { p_user_id: userId }, { abortSignal: signal });
  if (error) throw error;
  return data;
}

export async function getPlatformDashboardSummary() {
  const { data, error } = await supabase.rpc('get_platform_dashboard_summary');
  if (error) throw error;
  return data;
}

export async function predictPlacementOutcome(userId) {
  const { data, error } = await supabase.rpc('predict_placement_outcome', { p_user_id: userId });
  if (error) throw error;
  return data;
}

export async function getAlumniAtCompany(userId, limit = 5) {
  const { data, error } = await supabase.rpc('get_alumni_at_company', {
    p_user_id: userId,
    p_limit: limit,
  });
  if (error) throw error;
  return data;
}

export async function getPeopleYouMayKnow(userId, limit = 5) {
  const { data, error } = await supabase.rpc('get_people_you_may_know', {
    p_user_id: userId,
    p_limit: limit,
  });
  if (error) throw error;
  return data;
}

export async function getCareerTrajectoryJobs(userId, limit = 5) {
  const { data, error } = await supabase.rpc('get_career_trajectory_jobs', {
    p_user_id: userId,
    p_limit: limit,
  });
  if (error) throw error;
  return data;
}

export async function getDrivesMatchingProfile(userId, limit = 5) {
  const { data, error } = await supabase.rpc('get_drives_matching_profile', {
    p_user_id: userId,
    p_limit: limit,
  });
  if (error) throw error;
  return data;
}

export async function getJobDeadlineAlerts(userId) {
  const { data, error } = await supabase.rpc('get_job_deadline_alerts', { p_user_id: userId });
  if (error) throw error;
  return data;
}

export async function getProfileCompletenessScore(userId) {
  const { data, error } = await supabase.rpc('calculate_profile_completeness_score', {
    p_user_id: userId,
  });
  if (error) throw error;
  return data;
}

export async function getPlacementFunnel(academicYear, driveId) {
  const { data, error } = await supabase.rpc('get_placement_funnel', {
    p_academic_year: academicYear || null,
    p_drive_id: driveId || null,
  });
  if (error) throw error;
  return data;
}

export async function getDepartmentPlacementSummary(academicYear) {
  const { data, error } = await supabase.rpc('get_department_placement_summary', {
    p_academic_year: academicYear || null,
  });
  if (error) throw error;
  return data;
}

export async function getJobPostingFunnel(jobId) {
  const { data, error } = await supabase.rpc('get_job_posting_funnel', {
    p_job_id: jobId || null,
  });
  if (error) throw error;
  return data;
}

export async function getAlumniEngagementScores(academicYear, limit = 20) {
  const { data, error } = await supabase.rpc('get_alumni_engagement_scores', {
    p_academic_year: academicYear || null,
    p_limit: limit,
  });
  if (error) throw error;
  return data;
}

export async function getCohortTracking() {
  const { data, error } = await supabase.rpc('get_cohort_tracking', {});
  if (error) throw error;
  return data;
}

export async function getNIRFPlacementReport(academicYear) {
  const { data, error } = await supabase.rpc('get_nirf_placement_report', {
    p_academic_year: academicYear || null,
  });
  if (error) throw error;
  return data;
}

export async function getNAACAlumniOutcomeReport(academicYear) {
  const { data, error } = await supabase.rpc('get_naac_alumni_outcome_report', {
    p_academic_year: academicYear || null,
  });
  if (error) throw error;
  return data;
}

export async function getMentorshipEffectivenessReport() {
  const { data, error } = await supabase.rpc('get_mentorship_effectiveness_report', {});
  if (error) throw error;
  return data;
}

export async function getLatestActiveJob() {
  const { data, error } = await supabase
    .from('jobs')
    .select('id')
    .eq('is_active', true)
    .order('created_at', { ascending: false })
    .limit(1)
    .single();
  if (error && error.code !== 'PGRST116') throw error;
  return data;
}

export async function recommendJobsForUser(limit = 3, offset = 0) {
  const { data, error } = await supabase.rpc('recommend_jobs_for_user', { p_limit: limit, p_offset: offset });
  if (error) throw error;
  return data;
}

export async function recommendMentorsForUser(limit = 3, offset = 0) {
  const { data, error } = await supabase.rpc('recommend_mentors_for_user', { p_limit: limit, p_offset: offset });
  if (error) throw error;
  return data;
}

export async function recommendEventsForUser(limit = 3, offset = 0) {
  const { data, error } = await supabase.rpc('recommend_events_for_user', { p_limit: limit, p_offset: offset });
  if (error) throw error;
  return data;
}
