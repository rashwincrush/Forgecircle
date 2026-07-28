import { supabase } from '../utils/supabase';

export async function getCompaniesByCreator(userId) {
  const { data, error } = await supabase
    .from('companies')
    .select('id')
    .eq('created_by', userId);
  if (error) throw error;
  return data || [];
}

export async function ensureEmployerCompany() {
  const { data, error } = await supabase.rpc('ensure_employer_company');
  if (error) throw error;
  return data;
}

export async function updateCompany(companyId, data) {
  const { error } = await supabase.from('companies').update(data).eq('id', companyId);
  if (error) throw error;
}

export async function getCompanyTeamMembers(companyId) {
  const { data, error } = await supabase.rpc('get_company_team_members', { p_company_id: companyId });
  if (error) throw error;
  return data || [];
}

export async function addCompanyTeamMember(companyId, userEmail, role) {
  const { data, error } = await supabase.rpc('add_company_team_member', {
    p_company_id: companyId,
    p_user_email: userEmail.trim(),
    p_role: role,
  });
  if (error) throw error;
  return data;
}

export async function updateCompanyTeamMemberRole(memberId, newRole, newPermissions) {
  const { data, error } = await supabase.rpc('update_team_member_role', {
    p_member_id: memberId,
    p_new_role: newRole,
    p_new_permissions: newPermissions,
  });
  if (error) throw error;
  return data;
}

export async function removeCompanyTeamMember(memberId) {
  const { data, error } = await supabase.rpc('remove_team_member', { p_member_id: memberId });
  if (error) throw error;
  return data;
}

export async function getCompanyIdsForTeamMember(userId) {
  const { data, error } = await supabase
    .from('company_team_members')
    .select('company_id')
    .eq('user_id', userId);
  if (error) throw error;
  return data || [];
}

export async function getCompanyById(companyId, columns = '*') {
  const { data, error } = await supabase
    .from('companies')
    .select(columns)
    .eq('id', companyId)
    .single();
  if (error) throw error;
  return data;
}

export async function uploadCompanyLogo(file, filePath) {
  const { error: uploadError } = await supabase.storage
    .from('company-logos')
    .upload(filePath, file);
  if (uploadError) throw uploadError;

  const { data: publicUrlData } = supabase.storage
    .from('company-logos')
    .getPublicUrl(filePath);
  return publicUrlData?.publicUrl;
}
