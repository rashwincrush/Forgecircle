import { supabase } from '../utils/supabase';

export async function globalSearch(q) {
  const [companiesRes, drivesRes, applicantsRes] = await Promise.all([
    supabase.from('companies').select('id, name, industry, location').ilike('name', `%${q}%`).limit(5),
    supabase.from('placement_drives').select('id, title, companies(name)').ilike('title', `%${q}%`).eq('is_deleted', false).limit(5),
    supabase.from('profiles_with_roles').select('id, full_name').ilike('full_name', `%${q}%`).eq('effective_role', 'student').eq('is_deleted', false).limit(5),
  ]);
  if (companiesRes.error) throw companiesRes.error;
  if (drivesRes.error) throw drivesRes.error;
  if (applicantsRes.error) throw applicantsRes.error;
  return {
    companies: companiesRes.data || [],
    drives: drivesRes.data || [],
    applicants: applicantsRes.data || [],
  };
}
