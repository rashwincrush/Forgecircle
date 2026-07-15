require('dotenv').config({ path: '.env.e2e.local' });
require('dotenv').config({ path: '../../.env.e2e.local', override: true });
const URL = process.env.REACT_APP_SUPABASE_URL || process.env.SUPABASE_URL;
const KEY = process.env.SUPABASE_SERVICE_ROLE_KEY;
const PWD = process.env.CANONICAL_TEST_PASSWORD;
const BAD_AUTH_ID = 'ab03b5b8-3183-47d3-8a58-cee303dc7d15';

const ACCOUNTS = [
  { email: 'ashwinproject2024@gmail.com', profileId: '6bc13e35-c00b-4985-9e38-8cc6b183ba32', role: 'super_admin', firstName: 'Super', lastName: 'Admin' },
  { email: 'forgeash320@gmail.com', profileId: 'd228cabc-8c3c-4a84-ad34-0747945028de', role: 'alumni', firstName: 'Forge', lastName: 'Alumni' },
  { email: 'forgeash83@gmail.com', profileId: 'dedac477-8a2e-459a-a541-f2e7b57fffb2', role: 'employer', firstName: 'Forge', lastName: 'Employer' },
  { email: 'forgeashtech@gmail.com', profileId: '8855c09c-13aa-498c-8a90-32cd95ffd576', role: 'student', firstName: 'Forge', lastName: 'Student' },
  { email: 'rashwin.kumar0120@gmail.com', profileId: '8072df2b-6d7e-4b36-83b9-771c29ae2e40', role: 'admin', firstName: 'Ashwin', lastName: 'Kumar' },
];

(async () => {
  // 1. Delete the bad auth user (all 5 emails map to it)
  console.log('Deleting bad auth user...');
  const delRes = await fetch(`${URL}/auth/v1/admin/users/${BAD_AUTH_ID}`, {
    method: 'DELETE',
    headers: { Authorization: `Bearer ${KEY}`, apikey: KEY }
  });
  console.log('Delete status:', delRes.status);

  // 2. Create correct auth users for each account
  for (const acc of ACCOUNTS) {
    console.log(`Creating auth user for ${acc.email} with profile ID ${acc.profileId}...`);
    // First check if any auth user with this email already exists (duplicates)
    const listRes = await fetch(`${URL}/auth/v1/admin/users?email=${encodeURIComponent(acc.email)}`, {
      headers: { Authorization: `Bearer ${KEY}`, apikey: KEY }
    });
    const listData = await listRes.json();
    const existing = listData.users || [];
    if (existing.length > 0) {
      console.log(`  Found ${existing.length} existing users, deleting...`);
      for (const u of existing) {
        await fetch(`${URL}/auth/v1/admin/users/${u.id}`, {
          method: 'DELETE',
          headers: { Authorization: `Bearer ${KEY}`, apikey: KEY }
        });
      }
    }
    // Create with correct profile ID
    const createRes = await fetch(`${URL}/auth/v1/admin/users`, {
      method: 'POST',
      headers: { Authorization: `Bearer ${KEY}`, apikey: KEY, 'Content-Type': 'application/json' },
      body: JSON.stringify({
        id: acc.profileId,
        email: acc.email,
        password: PWD,
        email_confirm: true,
        user_metadata: { role: acc.role, first_name: acc.firstName, last_name: acc.lastName }
      })
    });
    const createData = await createRes.json();
    console.log(`  Create status: ${createRes.status}, ID: ${createData.id || createData.msg || 'OK'}`);
  }
})();
