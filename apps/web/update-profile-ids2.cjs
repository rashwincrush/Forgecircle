require('dotenv').config({ path: '.env.e2e.local' });
require('dotenv').config({ path: '../../.env.e2e.local', override: true });
const URL = process.env.REACT_APP_SUPABASE_URL || process.env.SUPABASE_URL;
const KEY = process.env.SUPABASE_SERVICE_ROLE_KEY;

const MAPPINGS = [
  { oldId: '6bc13e35-c00b-4985-9e38-8cc6b183ba32', newId: '47e4347a-7a50-49c2-bd8d-be89cb379366', email: 'ashwinproject2024@gmail.com', role: 'super_admin' },
  { oldId: 'd228cabc-8c3c-4a84-ad34-0747945028de', newId: 'fcfe0ca3-c2c0-4cf2-9e47-90e01418adb1', email: 'forgeash320@gmail.com', role: 'alumni' },
  { oldId: 'dedac477-8a2e-459a-a541-f2e7b57fffb2', newId: '17f0fd75-25ff-40d0-90c7-c2d8e6b65250', email: 'forgeash83@gmail.com', role: 'employer' },
  { oldId: '8855c09c-13aa-498c-8a90-32cd95ffd576', newId: 'dd109160-ec46-40f2-a8c4-5534f815f8df', email: 'forgeashtech@gmail.com', role: 'student' },
];

(async () => {
  for (const m of MAPPINGS) {
    // 1. Soft-delete old profile using service role (bypasses RLS)
    const delRes = await fetch(`${URL}/rest/v1/profiles?id=eq.${m.oldId}`, {
      method: 'PATCH',
      headers: {
        Authorization: `Bearer ${KEY}`,
        apikey: KEY,
        'Content-Type': 'application/json',
        Prefer: 'return=representation',
        'x-supabase-key': KEY
      },
      body: JSON.stringify({ deleted_at: new Date().toISOString() })
    });
    const delData = await delRes.json();
    console.log(`${m.email}: soft-delete = ${delRes.status} ${delData.length || 0} rows`);

    // 2. Insert new profile
    const insRes = await fetch(`${URL}/rest/v1/profiles`, {
      method: 'POST',
      headers: {
        Authorization: `Bearer ${KEY}`,
        apikey: KEY,
        'Content-Type': 'application/json',
        Prefer: 'return=representation'
      },
      body: JSON.stringify({
        id: m.newId,
        email: m.email,
        role: m.role,
        approval_status: 'approved',
        is_active: true,
        is_approved: true,
        created_at: new Date().toISOString(),
        updated_at: new Date().toISOString()
      })
    });
    const insData = await insRes.json();
    console.log(`  insert = ${insRes.status}: ${JSON.stringify(insData).slice(0,150)}`);
  }
})();
