/**
 * Seed helpers for CIRCLE-27 Profile E2E tests.
 *
 * Uses the shared adminClient (service-role) from _v2-pilot-helpers to create
 * /update realistic canonical profile data for the V2 pilot test accounts.
 */
import { adminClient, ACCOUNTS } from '../_v2-pilot-helpers';

export type Actor = {
  id: string;
  email: string;
  role: string;
  tenant_id: string;
  full_name: string;
};

export type ActorMap = Record<string, Actor>;

// Columns used below are confirmed to exist on the live local `profiles` table.
const CANONICAL_PROFILES: Record<string, Record<string, any>> = {
  [ACCOUNTS.acmeAlumni]: {
    first_name: 'Meera',
    last_name: 'Acme Alumni',
    full_name: 'Meera Acme Alumni',
    role: 'alumni',
    approval_status: 'approved',
    is_approved: true,
    is_active: true,
    show_in_directory: true,
    searchable_in_directory: true,
    profile_visibility: 'all_alumni',
    graduation_year: 2020,
    degree_program: 'B.Tech',
    degree_code: 'BTECH',
    department: 'Marine Engineering',
    department_id: '00000000-0000-0000-0000-000000000101',
    company_name: 'Acme Shipping Ltd',
    current_job_title: 'Marine Engineer',
    current_position: 'Marine Engineer',
    location: 'Mumbai, India',
    headline: 'Marine Engineer at Acme Shipping',
    about: 'Passionate Acme College alumna working in maritime engineering.',
    bio: 'Passionate Acme College alumna working in maritime engineering.',
    achievements: [],
    phone: null,
    phone_number: null,
    industry: 'Maritime',
    company_size: '50-200',
  },
  [ACCOUNTS.acmeStudent]: {
    first_name: 'Kiran',
    last_name: 'Acme Student',
    full_name: 'Kiran Acme Student',
    role: 'student',
    approval_status: 'approved',
    is_approved: true,
    is_active: true,
    show_in_directory: true,
    searchable_in_directory: true,
    profile_visibility: 'all_alumni',
    expected_graduation_year: 2026,
    degree_program: 'B.E. Marine Engineering',
    degree_code: 'BE_ME',
    department: 'Marine Engineering',
    department_id: '00000000-0000-0000-0000-000000000101',
    company_name: 'Acme Maritime Internship',
    current_job_title: 'Student Intern',
    current_position: 'Student Intern',
    location: 'Chennai, India',
    headline: 'Final year marine engineering student',
    about: 'Student at Acme College seeking marine engineering opportunities.',
    bio: 'Student at Acme College seeking marine engineering opportunities.',
    achievements: [],
    phone: null,
    phone_number: null,
    industry: 'Maritime',
  },
  [ACCOUNTS.betaAlumni]: {
    first_name: 'Divya',
    last_name: 'Beta Alumni',
    full_name: 'Divya Beta Alumni',
    role: 'alumni',
    approval_status: 'approved',
    is_approved: true,
    is_active: true,
    show_in_directory: true,
    searchable_in_directory: true,
    profile_visibility: 'all_alumni',
    graduation_year: 2019,
    degree_program: 'B.Sc. Nautical Science',
    degree_code: 'BSC_NS',
    department: 'Nautical Science',
    department_id: '00000000-0000-0000-0000-000000000102',
    company_name: 'Beta Marine Services',
    current_job_title: 'Second Officer',
    current_position: 'Second Officer',
    location: 'Kochi, India',
    headline: 'Second Officer at Beta Marine',
    about: 'Beta Institute alumna navigating global shipping lanes.',
    bio: 'Beta Institute alumna navigating global shipping lanes.',
    achievements: [],
    phone: null,
    phone_number: null,
    industry: 'Maritime',
    company_size: '200-1000',
  },
};

export async function ensureAdminClient() {
  if (!adminClient) {
    throw new Error('adminClient is not available; check SUPABASE_SERVICE_ROLE_KEY env var');
  }
  return adminClient;
}

export async function resolveActors(): Promise<ActorMap> {
  const client = await ensureAdminClient();
  const emails = Object.values(ACCOUNTS);
  const { data, error } = await client
    .from('profiles')
    .select('id,email,role,tenant_id,full_name')
    .in('email', emails);
  if (error) throw error;

  const map: ActorMap = {};
  for (const row of data || []) {
    const key = Object.entries(ACCOUNTS).find(([_, email]) => email === row.email)?.[0];
    if (key) {
      map[key] = {
        id: row.id,
        email: row.email,
        role: row.role,
        tenant_id: row.tenant_id,
        full_name: row.full_name || '',
      };
    }
  }
  return map;
}

export async function seedCanonicalProfiles() {
  const client = await ensureAdminClient();
  const actors = await resolveActors();

  for (const [key, actor] of Object.entries(actors)) {
    const fields = CANONICAL_PROFILES[actor.email];
    if (!fields) continue;

    const payload = {
      ...fields,
      id: actor.id,
      email: actor.email,
      tenant_id: actor.tenant_id,
      updated_at: new Date().toISOString(),
    };

    // Strip any generated/privileged fields that cannot be written directly.
    delete payload.is_profile_complete;

    const { error } = await client
      .from('profiles')
      .upsert(payload, { onConflict: 'id' });
    if (error) {
      console.error(`[profile-seed] Failed to upsert ${actor.email}:`, error.message);
      throw error;
    }
  }

  return actors;
}

export async function clearStudentCompletionFields() {
  const client = await ensureAdminClient();
  const actors = await resolveActors();
  const student = actors.acmeStudent || Object.values(actors).find((a) => a.email === ACCOUNTS.acmeStudent);
  if (!student) return;

  const { error } = await client
    .from('profiles')
    .update({
      last_name: '',
      degree_program: null,
      department: null,
      expected_graduation_year: null,
      graduation_year: null,
      company_name: null,
      current_job_title: null,
      current_position: null,
      headline: null,
      about: null,
      bio: null,
      location: null,
      updated_at: new Date().toISOString(),
    })
    .eq('id', student.id);
  if (error) throw error;
}

export async function clearSecurityQuestion(email: string) {
  const client = await ensureAdminClient();
  const actors = await resolveActors();
  const actor = Object.values(actors).find((a) => a.email === email);
  if (!actor) return;

  const { error } = await client
    .from('security_questions')
    .delete()
    .eq('profile_id', actor.id);
  if (error) throw error;
}

export async function clearResumeProfile(email: string) {
  const client = await ensureAdminClient();
  const actors = await resolveActors();
  const actor = Object.values(actors).find((a) => a.email === email);
  if (!actor) return;

  const { error } = await client
    .from('resume_profiles')
    .delete()
    .eq('user_id', actor.id);
  if (error) throw error;
}

export async function seedAllProfileData() {
  await seedCanonicalProfiles();
}

export async function resetProfileTestData() {
  const client = await ensureAdminClient();
  await seedCanonicalProfiles();

  // Clean slate for the flows that write data.
  // Note: security_questions table is not present in the current local DB,
  // so we skip clearing it here; the security test will surface that gap.
  await clearResumeProfile(ACCOUNTS.acmeStudent);
  await clearStudentCompletionFields();
}
