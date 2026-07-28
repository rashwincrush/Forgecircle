import { supabase } from '../utils/supabase';

export async function setOnboardingRole(role) {
  const { data, error } = await supabase.functions.invoke('set-role', {
    body: { role },
  });
  if (error) throw error;
  if (data?.error) throw new Error(data.error);
  if (!data?.ok && !data?.success) {
    throw new Error(data?.message || 'Failed to set role');
  }
  return data;
}
