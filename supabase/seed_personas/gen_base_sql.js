#!/usr/bin/env node
/**
 * gen_base_sql.js — Generates auth.users + profiles INSERT SQL from personas.json
 * Usage: node gen_base_sql.js > seed_01_auth_and_profiles.sql
 */
const fs = require('fs');
const path = require('path');

const personas = JSON.parse(
  fs.readFileSync(path.join(__dirname, 'personas.json'), 'utf8')
).personas.filter(p => p.role !== 'guest');

const PASSWORD_HASH = 'SeedPass123!'; // will be crypt()'d

function sqlEscape(str) {
  if (str === null || str === undefined) return 'NULL';
  return "'" + String(str).replace(/'/g, "''") + "'";
}

function jsonArray(arr) {
  if (!arr || arr.length === 0) return 'ARRAY[]::text[]';
  return `ARRAY[${arr.map(s => sqlEscape(s)).join(',')}]::text[]`;
}

function jsonbVal(obj) {
  if (!obj || Object.keys(obj).length === 0) return "'{}'::jsonb";
  return `'${JSON.stringify(obj).replace(/'/g, "''")}'::jsonb`;
}

function jsonbArray(arr) {
  if (!arr || arr.length === 0) return "'[]'::jsonb";
  return `'${JSON.stringify(arr).replace(/'/g, "''")}'::jsonb`;
}

// ─── auth.users ───
let authSql = '-- SEED: auth.users for 30 authenticated personas\n-- Generated from personas.json\n\n';
authSql += "INSERT INTO auth.users (id, aud, role, email, encrypted_password, email_confirmed_at, raw_app_meta_data, raw_user_meta_data, created_at, updated_at, is_sso_user, is_anonymous)\nVALUES\n";

const authValues = personas.map(p => {
  const meta = {
    first_name: p.first_name,
    last_name: p.last_name,
    full_name: `${p.first_name} ${p.last_name}`,
    role: p.role
  };
  const appMeta = { role: p.role, provider: 'email' };
  return `  (${sqlEscape(p.id)}, 'authenticated', 'authenticated', ${sqlEscape(p.email)}, crypt(${sqlEscape(PASSWORD_HASH)}, gen_salt('bf')), now(), ${jsonbVal(appMeta)}, ${jsonbVal(meta)}, now() - interval '${Math.floor(Math.random()*30)+1} days', now(), false, false)`;
});
authSql += authValues.join(',\n') + '\nON CONFLICT (id) DO NOTHING;\n\n';

// ─── profiles ───
let profileSql = '-- SEED: profiles for 30 authenticated personas\n\n';
profileSql += `INSERT INTO profiles (
  id, email, first_name, last_name, full_name, role,
  graduation_year, degree, major, department, degree_program,
  current_company, current_position, location, current_location,
  job_title, years_experience, headline, bio,
  is_mentor, mentor_status, is_available_for_mentorship, mentorship_topics,
  mentee_status, is_verified, verified, alumni_verification_status,
  is_approved, approval_status, show_in_directory,
  is_employer, is_admin, company_name, company_website, industry,
  skills, languages, interests, social_links,
  student_id, phone_number, privacy_level, verified_at,
  mindset, mental_health, approach, thought_process, cognitive_skills
)
VALUES
`;

const profileValues = personas.map(p => {
  const fullName = `${p.first_name} ${p.last_name}`;
  const approvalStatus = p.is_approved ? 'approved' : 'pending';
  return `  (
    ${sqlEscape(p.id)}, ${sqlEscape(p.email)}, ${sqlEscape(p.first_name)}, ${sqlEscape(p.last_name)}, ${sqlEscape(fullName)}, ${sqlEscape(p.role)}::app_role_enum,
    ${p.batch_year || 'NULL'}, ${sqlEscape(p.degree)}, ${sqlEscape(p.major)}, ${sqlEscape(p.department)}, ${sqlEscape(p.degree_program)},
    ${sqlEscape(p.current_company)}, ${sqlEscape(p.current_position)}, ${sqlEscape(p.location)}, ${sqlEscape(p.current_location)},
    ${sqlEscape(p.job_title)}, ${p.years_experience || 'NULL'}, ${sqlEscape(p.headline)}, ${sqlEscape(p.bio)},
    ${p.is_mentor ? 'true' : 'false'}, ${sqlEscape(p.mentor_status)}, ${p.is_available_for_mentorship ? 'true' : 'false'}, ${jsonArray(p.mentorship_topics)},
    ${sqlEscape(p.mentee_status || 'pending')}, ${p.is_verified ? 'true' : 'false'}, ${p.verified ? 'true' : 'false'}, ${sqlEscape(p.alumni_verification_status)},
    ${p.is_approved ? 'true' : 'false'}, '${approvalStatus}'::profile_approval_status, ${p.show_in_directory ? 'true' : 'false'},
    ${p.is_employer ? 'true' : 'false'}, ${p.is_admin ? 'true' : 'false'}, ${sqlEscape(p.company_name)}, ${sqlEscape(p.company_website)}, ${sqlEscape(p.industry)},
    ${jsonbArray(p.skills)}, ${jsonArray(p.languages)}, ${jsonbArray(p.interests)}, ${jsonbVal(p.social_links)},
    ${sqlEscape(p.student_id)}, NULL, 'public', now(),
    ${sqlEscape(p.mindset)}, ${sqlEscape(p.mental_health)}, ${sqlEscape(p.approach)}, ${sqlEscape(p.thought_process)}, ${sqlEscape(p.cognitive_skills)}
  )`;
});
profileSql += profileValues.join(',\n') + '\nON CONFLICT (id) DO NOTHING;\n';

// Write to file
const outPath = path.join(__dirname, 'seed_01_auth_and_profiles.sql');
fs.writeFileSync(outPath, authSql + '\n' + profileSql + '\n');
console.log(`Written to ${outPath}`);
console.log(`Auth users: ${personas.length}`);
console.log(`Profiles: ${personas.length}`);
