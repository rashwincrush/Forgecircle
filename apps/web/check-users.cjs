require('dotenv').config({ path: '.env.e2e.local' });
require('dotenv').config({ path: '../../.env.e2e.local', override: true });
const URL = process.env.REACT_APP_SUPABASE_URL || process.env.SUPABASE_URL;
const KEY = process.env.SUPABASE_SERVICE_ROLE_KEY;
const IDS = ['6bc13e35-c00b-4985-9e38-8cc6b183ba32','d228cabc-8c3c-4a84-ad34-0747945028de','dedac477-8a2e-459a-a541-f2e7b57fffb2','8855c09c-13aa-498c-8a90-32cd95ffd576','8072df2b-6d7e-4b36-83b9-771c29ae2e40','ab03b5b8-3183-47d3-8a58-cee303dc7d15'];
(async () => {
  for (const id of IDS) {
    const res = await fetch(`${URL}/auth/v1/admin/users/${id}`, {
      headers: { Authorization: `Bearer ${KEY}`, apikey: KEY }
    });
    const data = await res.json();
    console.log(`${id}: status=${res.status}, ${data.email || data.msg || 'not found'}`);
  }
})();
