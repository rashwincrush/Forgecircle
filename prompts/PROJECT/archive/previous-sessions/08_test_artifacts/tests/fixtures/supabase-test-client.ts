import { createClient } from '@supabase/supabase-js';

function getServiceClient() {
  const url = process.env.E2E_SUPABASE_URL;
  const key = process.env.E2E_SUPABASE_SERVICE_ROLE_KEY;
  if (!url || !key) {
    throw new Error(
      '[E2E] E2E_SUPABASE_URL and E2E_SUPABASE_SERVICE_ROLE_KEY are required for DB-level seeding/cleanup. ' +
        'Set them in .env.e2e or skip seeding tests.'
    );
  }
  return createClient(url, key, {
    auth: { autoRefreshToken: false, persistSession: false },
  });
}

export function tryGetServiceClient() {
  try {
    return getServiceClient();
  } catch {
    return null;
  }
}

export { getServiceClient };
