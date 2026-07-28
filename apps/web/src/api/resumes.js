import { supabase } from '../utils/supabase';

export async function getUserResumes(userId) {
  const { data, error } = await supabase
    .from('user_resumes')
    .select('*')
    .eq('user_id', userId)
    .order('uploaded_at', { ascending: false });
  if (error) throw error;
  return data || [];
}

export async function getSignedResumeUrl(path, expiresIn = 3600) {
  const { data: signed, error: signErr } = await supabase.storage
    .from('resumes')
    .createSignedUrl(path, expiresIn);
  if (signErr) throw signErr;
  return signed?.signedUrl || null;
}

export async function uploadResumeFile(file, filePath, contentType = 'application/pdf') {
  const { data, error } = await supabase.storage
    .from('resumes')
    .upload(filePath, file, {
      upsert: true,
      cacheControl: '3600',
      contentType,
    });
  if (error) throw error;
  return data;
}

export async function insertUserResume(resumeData) {
  const { data, error } = await supabase
    .from('user_resumes')
    .insert([resumeData])
    .select();
  if (error) throw error;
  return data;
}

export async function setPrimaryResume(userId, resumeId) {
  const { error } = await supabase.rpc('set_primary_resume', {
    p_user_id: userId,
    p_resume_id: resumeId,
  });
  if (error) throw error;
}

export async function removeResumeFile(filePath) {
  const { error } = await supabase.storage.from('resumes').remove([filePath]);
  if (error) throw error;
}

export async function deleteUserResume(resumeId) {
  const { error } = await supabase.from('user_resumes').delete().eq('id', resumeId);
  if (error) throw error;
}
