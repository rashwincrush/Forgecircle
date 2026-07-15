require('dotenv').config({ path: '.env.e2e.local' });
require('dotenv').config({ path: '../../.env.e2e.local', override: true });
const URL = process.env.REACT_APP_SUPABASE_URL || process.env.SUPABASE_URL;
const KEY = process.env.SUPABASE_SERVICE_ROLE_KEY;
const PWD = process.env.CANONICAL_TEST_PASSWORD;
const EMAIL = 'placement.officer@forgecircle.in';
const PROFILE_ID = 'ab03b5b8-3183-47d3-8a58-cee303dc7d15';
(async () => {
  // Check if auth user exists
  const listRes = await fetch(`${URL}/auth/v1/admin/users?email=${encodeURIComponent(EMAIL)}`, {
    headers: { Authorization: `Bearer ${KEY}`, apikey: KEY }
  });
  const listData = await listRes.json();
  const users = listData.users || [];
  console.log(`Existing users: ${users.length}`);
  if (users.length > 0) {
    for (const u of users) {
      console.log(`  Deleting ${u.id}...`);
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
      id: PROFILE_ID,
      email: EMAIL,
      password: PWD,
      email_confirm: true,
      user_metadata: { role: 'placement_officer', first_name: 'Placement', last_name: 'Officer' }
    })
  });
  const createData = await createRes.json();
  console.log(`Create status: ${createRes.status}, ID: ${createData.id || createData.msg}`);
})();
