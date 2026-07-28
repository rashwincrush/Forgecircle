import { supabase } from '../utils/supabase';

export async function getDirectoryPublicProfileById(profileId) {
  return supabase.rpc('get_directory_public_profile_by_id', {
    p_profile_id: profileId,
  });
}

export async function getProfileDegreesEducation(profileId) {
  return supabase
    .from('v_profile_degrees_education')
    .select('education')
    .eq('profile_id', profileId)
    .maybeSingle();
}

export async function getDigestPreference(userId) {
  const { data, error } = await supabase
    .from('profiles')
    .select('digest_preference')
    .eq('id', userId)
    .single();
  if (error) throw error;
  return data?.digest_preference || 'never';
}

export async function getProfileExperienceFallback(profileId) {
  return supabase
    .from('profiles')
    .select('experience')
    .eq('id', profileId)
    .maybeSingle();
}
