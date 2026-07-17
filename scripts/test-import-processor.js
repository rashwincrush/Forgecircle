#!/usr/bin/env node
if (typeof global.WebSocket === 'undefined') {
  try { global.WebSocket = require('ws'); } catch (_) {}
}
const { createClient } = require('@supabase/supabase-js');

const SUPABASE_URL = process.env.SUPABASE_URL || process.env.REACT_APP_SUPABASE_URL;
const ANON_KEY = process.env.SUPABASE_ANON_KEY || process.env.REACT_APP_SUPABASE_ANON_KEY;
const ADMIN_EMAIL = process.env.ADMIN_EMAIL || 'rashwin.kumar0120@gmail.com';
const ADMIN_PASSWORD = process.env.CANONICAL_TEST_PASSWORD || 'Ashwin@12345';

async function main() {
  const s = createClient(SUPABASE_URL, ANON_KEY, { auth: { persistSession: false } });
  const { data: { session } } = await s.auth.signInWithPassword({ email: ADMIN_EMAIL, password: ADMIN_PASSWORD });
  const res = await s.functions.invoke('import-processor', {
    body: {
      action: 'dry-run',
      filePath: 'nonexistent.csv',
      targetTable: 'profiles',
      columnMapping: { email: 'email' },
      validationMode: 'strict',
      duplicateStrategy: 'skip',
    },
  });
  if (res.error && res.error instanceof Error) {
    console.error('Error:', res.error.message);
  }
  console.log('response', res.response ? await res.response.text().catch(()=>'') : '');
  console.log('data', JSON.stringify(res.data, null, 2));
}

main().catch(e => { console.error(e.message); process.exit(1); });
