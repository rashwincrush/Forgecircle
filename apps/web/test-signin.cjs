require('dotenv').config({ path: '.env.e2e.local' });
require('dotenv').config({ path: '../../.env.e2e.local', override: true });
const URL = process.env.REACT_APP_SUPABASE_URL || process.env.SUPABASE_URL;
const KEY = process.env.SUPABASE_SERVICE_ROLE_KEY;
const PWD = process.env.CANONICAL_TEST_PASSWORD;
const EMAILS = ['ashwinproject2024@gmail.com','forgeash320@gmail.com','forgeash83@gmail.com','forgeashtech@gmail.com'];
(async () => {
  for (const email of EMAILS) {
    // Try to sign in via the auth API
    const res = await fetch(`${URL}/auth/v1/token?grant_type=password`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json', apikey: KEY },
      body: JSON.stringify({ email, password: PWD })
    });
    const data = await res.json();
    console.log(`${email}: status=${res.status}, ${data.access_token ? 'TOKEN OK' : data.error_description || data.msg || JSON.stringify(data).slice(0,150)}`);
  }
})();
