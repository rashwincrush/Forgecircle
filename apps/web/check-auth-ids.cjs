require('dotenv').config({ path: '.env.e2e.local' });
require('dotenv').config({ path: '../../.env.e2e.local', override: true });
const URL = process.env.REACT_APP_SUPABASE_URL || process.env.SUPABASE_URL;
const KEY = process.env.SUPABASE_SERVICE_ROLE_KEY;
const EMAILS = ['ashwinproject2024@gmail.com','forgeash320@gmail.com','forgeash83@gmail.com','forgeashtech@gmail.com','rashwin.kumar0120@gmail.com'];
const PROFILE_IDS = {
  'ashwinproject2024@gmail.com': '6bc13e35-c00b-4985-9e38-8cc6b183ba32',
  'forgeash320@gmail.com': 'd228cabc-8c3c-4a84-ad34-0747945028de',
  'forgeash83@gmail.com': 'dedac477-8a2e-459a-a541-f2e7b57fffb2',
  'forgeashtech@gmail.com': '8855c09c-13aa-498c-8a90-32cd95ffd576',
  'rashwin.kumar0120@gmail.com': '8072df2b-6d7e-4b36-83b9-771c29ae2e40',
};
(async () => {
  for (const email of EMAILS) {
    const res = await fetch(`${URL}/auth/v1/admin/users?email=${encodeURIComponent(email)}`, {
      headers: { Authorization: `Bearer ${KEY}`, apikey: KEY }
    });
    const data = await res.json();
    const users = data.users || [];
    const expectedId = PROFILE_IDS[email];
    const matching = users.filter(u => u.id === expectedId);
    console.log(`${email}: ${users.length} auth users, ${matching.length} match profile ID ${expectedId}`);
    if (users.length > 0 && matching.length === 0) {
      console.log(`  MISMATCH! Auth IDs: ${users.map(u=>u.id).join(', ')}`);
    }
  }
})();
