require('dotenv').config({ path: '.env.e2e.local' });
require('dotenv').config({ path: '../../.env.e2e.local', override: true });
const URL = process.env.REACT_APP_SUPABASE_URL || process.env.SUPABASE_URL;
const KEY = process.env.SUPABASE_SERVICE_ROLE_KEY;
const PWD = process.env.CANONICAL_TEST_PASSWORD;
console.log('Password length:', PWD?.length);

const ACCOUNTS = [
  { id: '6bc13e35-c00b-4985-9e38-8cc6b183ba32', email: 'ashwinproject2024@gmail.com' },
  { id: 'd228cabc-8c3c-4a84-ad34-0747945028de', email: 'forgeash320@gmail.com' },
  { id: 'dedac477-8a2e-459a-a541-f2e7b57fffb2', email: 'forgeash83@gmail.com' },
  { id: '8855c09c-13aa-498c-8a90-32cd95ffd576', email: 'forgeashtech@gmail.com' },
];

(async () => {
  for (const acc of ACCOUNTS) {
    // Update the user's password
    const res = await fetch(`${URL}/auth/v1/admin/users/${acc.id}`, {
      method: 'PUT',
      headers: { Authorization: `Bearer ${KEY}`, apikey: KEY, 'Content-Type': 'application/json' },
      body: JSON.stringify({ password: PWD })
    });
    const data = await res.json();
    console.log(`${acc.email}: update status=${res.status}, ${data.id ? 'OK' : data.msg || JSON.stringify(data).slice(0,100)}`);
    
    // Verify by signing in
    const signInRes = await fetch(`${URL}/auth/v1/token?grant_type=password`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json', apikey: KEY },
      body: JSON.stringify({ email: acc.email, password: PWD })
    });
    const signInData = await signInRes.json();
    console.log(`  Sign-in: ${signInRes.status}, ${signInData.access_token ? 'TOKEN OK' : signInData.error_description || 'FAIL'}`);
  }
})();
