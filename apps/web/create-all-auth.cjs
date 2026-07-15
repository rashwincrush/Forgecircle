require('dotenv').config({ path: '.env.e2e.local' });
require('dotenv').config({ path: '../../.env.e2e.local', override: true });
const URL = process.env.REACT_APP_SUPABASE_URL || process.env.SUPABASE_URL;
const KEY = process.env.SUPABASE_SERVICE_ROLE_KEY;
const PWD = process.env.CANONICAL_TEST_PASSWORD;

const ACCOUNTS = [
  { email: 'ashwinproject2024@gmail.com', oldProfileId: '6bc13e35-c00b-4985-9e38-8cc6b183ba32', role: 'super_admin', firstName: 'Super', lastName: 'Admin' },
  { email: 'forgeash320@gmail.com', oldProfileId: 'd228cabc-8c3c-4a84-ad34-0747945028de', role: 'alumni', firstName: 'Forge', lastName: 'Alumni' },
  { email: 'forgeash83@gmail.com', oldProfileId: 'dedac477-8a2e-459a-a541-f2e7b57fffb2', role: 'employer', firstName: 'Forge', lastName: 'Employer' },
  { email: 'forgeashtech@gmail.com', oldProfileId: '8855c09c-13aa-498c-8a90-32cd95ffd576', role: 'student', firstName: 'Forge', lastName: 'Student' },
];

(async () => {
  for (const acc of ACCOUNTS) {
    // Create auth user WITHOUT custom id (let Supabase generate it)
    const createRes = await fetch(`${URL}/auth/v1/admin/users`, {
      method: 'POST',
      headers: { Authorization: `Bearer ${KEY}`, apikey: KEY, 'Content-Type': 'application/json' },
      body: JSON.stringify({
        email: acc.email,
        password: PWD,
        email_confirm: true,
        user_metadata: { role: acc.role, first_name: acc.firstName, last_name: acc.lastName }
      })
    });
    const createData = await createRes.json();
    const newAuthId = createData.id;
    console.log(`${acc.email}: created auth user ${newAuthId || createData.msg}`);
    
    if (newAuthId && newAuthId !== acc.oldProfileId) {
      // Update the profile row to use the new auth ID
      // First, update all FK references
      console.log(`  Need to update profile ID from ${acc.oldProfileId} to ${newAuthId}`);
    }
    
    // Verify sign-in
    const signInRes = await fetch(`${URL}/auth/v1/token?grant_type=password`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json', apikey: KEY },
      body: JSON.stringify({ email: acc.email, password: PWD })
    });
    const signInData = await signInRes.json();
    console.log(`  Sign-in: ${signInRes.status}, ${signInData.access_token ? 'OK' : signInData.error_description || 'FAIL'}`);
  }
})();
