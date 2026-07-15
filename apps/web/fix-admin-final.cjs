require('dotenv').config({ path: '.env.e2e.local' });
require('dotenv').config({ path: '../../.env.e2e.local', override: true });
const URL = process.env.REACT_APP_SUPABASE_URL || process.env.SUPABASE_URL;
const KEY = process.env.SUPABASE_SERVICE_ROLE_KEY;
const PWD = process.env.CANONICAL_TEST_PASSWORD;
const ADMIN_EMAIL = 'rashwin.kumar0120@gmail.com';
const ADMIN_ID = '8072df2b-6d7e-4b36-83b9-771c29ae2e40';
(async () => {
  // Recreate admin auth user
  const createRes = await fetch(`${URL}/auth/v1/admin/users`, {
    method: 'POST',
    headers: { Authorization: `Bearer ${KEY}`, apikey: KEY, 'Content-Type': 'application/json' },
    body: JSON.stringify({
      id: ADMIN_ID,
      email: ADMIN_EMAIL,
      password: PWD,
      email_confirm: true,
      user_metadata: { role: 'admin', first_name: 'Ashwin', last_name: 'Kumar' }
    })
  });
  const createData = await createRes.json();
  console.log(`Admin create status: ${createRes.status}, ID: ${createData.id || createData.msg}`);
})();
