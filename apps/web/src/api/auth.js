import { supabase } from '../utils/supabase';

export async function getMyProfileFull() {
  const { data, error } = await supabase.rpc('get_my_profile_full');
  if (error) throw error;
  const row = Array.isArray(data) ? data[0] : data;
  return row;
}

export async function getProfileWithRolesById(userId) {
  const { data, error } = await supabase
    .from('profiles_with_roles')
    .select('effective_role as role, approval_status, is_profile_complete, first_name, last_name, company_name, expected_graduation_year, graduation_year, degree_program')
    .eq('id', userId)
    .single();
  if (error) throw error;
  return data;
}

export async function getMfaAal() {
  const { data, error } = await supabase.auth.mfa.getAuthenticatorAssuranceLevel();
  if (error) throw error;
  return data;
}

export async function getAuthSession() {
  const { data, error } = await supabase.auth.getSession();
  if (error) throw error;
  return data;
}

export async function signUpUser(email, password, options) {
  const { data, error } = await supabase.auth.signUp({
    email,
    password,
    options,
  });
  if (error) {
    if (error.message?.includes('User already registered')) {
      throw new Error('A user with this email already exists. Please try logging in.');
    }
    throw error;
  }
  return data;
}

export async function getCurrentUser() {
  const { data, error } = await supabase.auth.getUser();
  if (error) throw error;
  return data.user;
}

export async function checkRegistrationIdentity(email, phone) {
  const { data, error } = await supabase.rpc('registration_check_identity', {
    p_email: email || null,
    p_phone: phone || null,
  });
  if (error) throw error;
  return data;
}

export async function getProfileById(userId) {
  const { data, error } = await supabase
    .from('profiles')
    .select('id')
    .eq('id', userId)
    .maybeSingle();
  if (error) throw error;
  return data;
}

export async function upsertProfile(profileData) {
  const { error } = await supabase.from('profiles').upsert(profileData);
  if (error) throw error;
}

export async function signOutAuth() {
  const { error } = await supabase.auth.signOut();
  if (error) throw error;
}

export async function checkPasswordHistory(passwordHash) {
  const { data, error } = await supabase.rpc('check_password_history', { p_password_hash: passwordHash });
  if (error) throw error;
  return data;
}

export async function recordPasswordHistory(passwordHash) {
  const { error } = await supabase.rpc('record_password_history', { p_password_hash: passwordHash });
  if (error) throw error;
}

export async function signInWithPassword(email, password) {
  const { error } = await supabase.auth.signInWithPassword({ email, password });
  if (error) throw error;
}

export async function updateOnboardingSkipped(userId) {
  const { error } = await supabase
    .from('profiles')
    .update({ onboarding_skipped: true })
    .eq('id', userId);
  if (error) throw error;
}

export async function updateProfile(userId, profileUpdate) {
  const { error } = await supabase
    .from('profiles')
    .update(profileUpdate)
    .eq('id', userId);
  if (error) throw error;
}

export async function upsertStudentPlacementProfile(record) {
  const { error } = await supabase
    .from('student_placement_profiles')
    .upsert(record, { onConflict: 'profile_id' });
  if (error) throw error;
}

export async function updateUserEmail(email) {
  const { error } = await supabase.auth.updateUser({ email });
  if (error) throw error;
}

export async function resendSignupEmail(email) {
  const { error } = await supabase.auth.resend({ type: 'signup', email });
  if (error) throw error;
}

export async function get2faSettings(userId) {
  const { data, error } = await supabase
    .from('user_2fa_settings')
    .select('is_enabled, backup_codes')
    .eq('user_id', userId)
    .maybeSingle();
  if (error) throw error;
  return data;
}

export async function upsert2faSettings(settings) {
  const { error } = await supabase.from('user_2fa_settings').upsert(settings);
  if (error) throw error;
}

export async function delete2faSettings(userId) {
  const { error } = await supabase
    .from('user_2fa_settings')
    .delete()
    .eq('user_id', userId);
  if (error) throw error;
}

export async function signOutGlobal() {
  const { error } = await supabase.auth.signOut({ scope: 'global' });
  if (error) throw error;
}

export async function updateUserPassword(password) {
  const { error } = await supabase.auth.updateUser({ password });
  if (error) throw error;
}

export async function checkAccountLockout(email) {
  const { data, error } = await supabase.rpc('check_account_lockout', {
    p_email: email.toLowerCase().trim(),
  });
  if (error) throw error;
  return data;
}

export async function getFailedLoginAttempts(email, activeOnly = false) {
  let q = supabase
    .from('failed_login_attempts')
    .select('locked_until, attempt_count')
    .eq('email', email.toLowerCase().trim());
  if (activeOnly) {
    q = q.gt('locked_until', new Date().toISOString());
  }
  const { data, error } = await q
    .order('attempted_at', { ascending: false })
    .limit(1)
    .maybeSingle();
  if (error) throw error;
  return data;
}

export async function recordFailedLogin(email, userAgent) {
  const { error } = await supabase.rpc('record_failed_login', {
    p_email: email,
    p_ip_address: null,
    p_user_agent: userAgent,
  });
  if (error) throw error;
}

export async function resetPasswordForEmail(email, redirectTo) {
  const { error } = await supabase.auth.resetPasswordForEmail(email, { redirectTo });
  if (error) throw error;
}

export async function getSecurityQuestionForEmail(email) {
  const { data, error } = await supabase.rpc('get_security_question_for_email', {
    p_email: email.trim().toLowerCase(),
    p_ip_address: null,
  });
  if (error) throw error;
  return data;
}

export async function verifyAndResetPassword(email, answer, newPassword) {
  const { data, error } = await supabase.rpc('verify_and_reset_password_combined', {
    p_email: email.trim().toLowerCase(),
    p_answer: answer,
    p_new_password: newPassword,
  });
  if (error) throw error;
  return data;
}

export async function clearFailedLogins(email) {
  const { error } = await supabase.rpc('clear_failed_logins', { p_email: email });
  if (error) throw error;
}

export async function logSecurityEvent(eventData) {
  const { error } = await supabase.from('security_events').insert(eventData);
  if (error) throw error;
}

export async function refreshAuthSession() {
  const { data, error } = await supabase.auth.refreshSession();
  if (error) throw error;
  return data;
}

export async function getAuthUser() {
  const { data, error } = await supabase.auth.getUser();
  if (error) throw error;
  return data;
}

export function onAuthStateChange(callback) {
  return supabase.auth.onAuthStateChange(callback);
}

export async function getUserSessions() {
  const { data, error } = await supabase.rpc('get_user_sessions');
  if (error) throw error;
  return data || [];
}

export async function revokeUserSession(sessionId) {
  const { error } = await supabase.rpc('revoke_user_session', { p_session_id: sessionId });
  if (error) throw error;
}

export async function adminGetTableColumns(tableName) {
  const { data, error } = await supabase.rpc('get_table_columns', { table_name: tableName });
  if (error) throw error;
  return data || [];
}

export async function adminInvokeImportProcessor(body) {
  const { data, error } = await supabase.functions.invoke('import-processor', { body });
  if (error) throw error;
  return data;
}
