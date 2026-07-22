// CORS headers for Supabase Edge Functions
// This file provides shared CORS headers to be used across all Edge Functions

// Production origins — always allowed
const PRODUCTION_ORIGINS = [
  'https://circle.forgeash.in',
  'https://app.forgecircle.com',
];

// Development origins — only allowed when DENO_DEPLOYMENT_ID is unset (local dev)
const DEV_ORIGINS = [
  'http://localhost:3000',
  'http://localhost:5173',
];

const isLocalDev = Deno.env.get('DENO_DEPLOYMENT_ID') === undefined;

const ALLOWED_ORIGINS = isLocalDev
  ? [...PRODUCTION_ORIGINS, ...DEV_ORIGINS]
  : PRODUCTION_ORIGINS;

function getAllowedOrigin(reqOrigin: string | null): string {
  if (!reqOrigin) return ALLOWED_ORIGINS[0];
  if (ALLOWED_ORIGINS.includes(reqOrigin)) return reqOrigin;
  return ALLOWED_ORIGINS[0];
}

export const corsHeaders = (req?: Request) => ({
  'Access-Control-Allow-Origin': getAllowedOrigin(req?.headers.get('origin') || null),
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
});

/**
 * Helper function to handle OPTIONS requests for CORS preflight
 * @returns Response with CORS headers
 */
export function handleOptionsRequest(req?: Request) {
  return new Response(null, {
    status: 204, // No content
    headers: corsHeaders(req),
  });
}

/**
 * Helper function to add CORS headers to any response
 * @param response The original Response object
 * @param req Optional request to determine allowed origin
 * @returns Response with CORS headers added
 */
export function addCorsHeaders(response: Response, req?: Request): Response {
  // Create a new headers object with all original headers
  const newHeaders = new Headers(response.headers);

  // Add CORS headers
  Object.entries(corsHeaders(req)).forEach(([key, value]) => {
    newHeaders.set(key, value);
  });

  // Create a new response with the same body, status, and updated headers
  return new Response(response.body, {
    status: response.status,
    statusText: response.statusText,
    headers: newHeaders,
  });
}
