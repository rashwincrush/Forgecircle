// P2-CONTRACT: Semantic API version enforcement for Edge Functions.
// The frontend sends an X-API-Version header; Edge Functions validate it
// against the canonical api_versions table. Missing header is allowed for
// legacy callers; mismatched versions are rejected.

interface ApiVersionCache {
  value: string;
  expiresAt: number;
}

let activeVersionCache: ApiVersionCache | null = null;
const CACHE_TTL_MS = 60_000;

export async function getActiveApiVersion(): Promise<string | null> {
  const now = Date.now();
  if (activeVersionCache && activeVersionCache.expiresAt > now) {
    return activeVersionCache.value;
  }

  try {
    const supabaseUrl = Deno.env.get('SUPABASE_URL');
    const serviceKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY');
    if (!supabaseUrl || !serviceKey) return '1.0';

    const res = await fetch(
      `${supabaseUrl}/rest/v1/api_versions?status=eq.active&select=version&order=released_at.desc&limit=1`,
      {
        headers: {
          'apikey': serviceKey,
          'Authorization': `Bearer ${serviceKey}`,
          'Accept': 'application/vnd.pgrst.array+json',
        },
      }
    );
    if (!res.ok) return '1.0';
    const rows = await res.json();
    const version = rows?.[0]?.version || '1.0';
    activeVersionCache = { value: version, expiresAt: now + CACHE_TTL_MS };
    return version;
  } catch {
    return '1.0';
  }
}

/**
 * Validates the X-API-Version header against the active api_versions row.
 * Returns an error Response if the header is present and does not match.
 * Missing header is allowed for legacy callers.
 */
export async function validateApiVersion(req: Request): Promise<Response | null> {
  const requestedVersion = req.headers.get('x-api-version') || req.headers.get('X-API-Version');
  if (!requestedVersion) return null;

  const activeVersion = await getActiveApiVersion();
  if (activeVersion && requestedVersion !== activeVersion) {
    return new Response(
      JSON.stringify({
        error: 'API version mismatch',
        requestedVersion,
        activeVersion,
      }),
      { status: 426, headers: { 'Content-Type': 'application/json' } }
    );
  }
  return null;
}
