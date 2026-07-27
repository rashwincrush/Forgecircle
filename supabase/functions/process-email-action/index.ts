import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';

const supabase = createClient(
  Deno.env.get('SUPABASE_URL'),
  Deno.env.get('SUPABASE_SERVICE_ROLE_KEY'),
  { db: { schema: 'public' } }
);

const BASE_URL = Deno.env.get('BASE_URL') || 'https://circle.forgeash.in';

/**
 * P0-SEC: Simple in-memory rate limiting per IP to prevent token enumeration.
 * The process_email_action RPC already uses high-entropy tokens stored in the DB
 * with single-use enforcement, but rate limiting adds defense-in-depth.
 */
const rateLimitMap = new Map<string, { count: number; windowStart: number }>();
const RATE_LIMIT_WINDOW_MS = 60_000;
const RATE_LIMIT_MAX = 10;

function checkRateLimit(ip: string): boolean {
  const now = Date.now();
  const entry = rateLimitMap.get(ip);
  if (!entry || now - entry.windowStart > RATE_LIMIT_WINDOW_MS) {
    rateLimitMap.set(ip, { count: 1, windowStart: now });
    return true;
  }
  entry.count++;
  return entry.count <= RATE_LIMIT_MAX;
}

function getClientIp(req: Request): string {
  const forwarded = req.headers.get('x-forwarded-for');
  if (forwarded) return forwarded.split(',')[0].trim();
  const realIp = req.headers.get('x-real-ip');
  if (realIp) return realIp;
  return 'unknown';
}

export default async function handler(req) {
  // P0-SEC: Rate limit to prevent token enumeration
  const clientIp = getClientIp(req);
  if (!checkRateLimit(clientIp)) {
    return htmlResponse(429, 'Too Many Requests', 'You have made too many requests. Please try again later.', false);
  }

  const url = new URL(req.url);
  const token = url.searchParams.get('token');

  if (!token) {
    return htmlResponse(400, 'Invalid Link', 'No action token was provided. Please check your email and try again.', false);
  }

  // P0-SEC: Validate token format (must be UUID-like, not arbitrary input)
  const tokenTrimmed = token.trim();
  if (tokenTrimmed.length < 16 || tokenTrimmed.length > 128 || !/^[a-zA-Z0-9_-]+$/.test(tokenTrimmed)) {
    return htmlResponse(400, 'Invalid Link', 'The action token format is invalid. Please check your email and try again.', false);
  }

  try {
    const { data, error } = await supabase.rpc('process_email_action', {
      p_token: tokenTrimmed
    });

    if (error) {
      console.error('process_email_action error:', error);
      return htmlResponse(400, 'Action Failed', 'This action could not be processed. The link may be invalid or expired.', false);
    }

    if (!data.success) {
      return htmlResponse(400, 'Action Failed', `Error: ${data.error || 'Unknown error'}`, false);
    }

    const actionLabel = data.action === 'approve_job' ? 'Approved' : 'Rejected';
    const actionColor = data.action === 'approve_job' ? '#10b981' : '#ef4444';

    return htmlResponse(200, `${actionLabel} Successfully`, `The job has been ${actionLabel.toLowerCase()}. You can view the full details in the admin dashboard.`, true, actionColor);

  } catch (err) {
    console.error('Edge function error:', err);
    return htmlResponse(500, 'Server Error', 'Something went wrong. Please try again or use the admin dashboard.', false);
  }
}

function htmlResponse(status, title, message, success, accentColor = '#ef4444') {
  const statusText = success ? 'success' : 'error';
  const icon = success ? '&#10003;' : '&#9888;';

  const html = `<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>${title} - ForgeCircle</title>
  <style>
    * { margin: 0; padding: 0; box-sizing: border-box; }
    body {
      font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif;
      background: #f3f4f6;
      min-height: 100vh;
      display: flex;
      align-items: center;
      justify-content: center;
      padding: 20px;
    }
    .card {
      background: #fff;
      border-radius: 16px;
      box-shadow: 0 4px 20px rgba(0,0,0,0.08);
      max-width: 480px;
      width: 100%;
      padding: 48px 40px;
      text-align: center;
    }
    .icon {
      width: 64px;
      height: 64px;
      border-radius: 50%;
      display: flex;
      align-items: center;
      justify-content: center;
      margin: 0 auto 24px;
      font-size: 28px;
      color: #fff;
      background: ${accentColor};
    }
    h1 {
      font-size: 24px;
      color: #111827;
      margin-bottom: 12px;
      font-weight: 700;
    }
    p {
      color: #6b7280;
      line-height: 1.6;
      margin-bottom: 28px;
      font-size: 15px;
    }
    .btn {
      display: inline-block;
      background: #111827;
      color: #fff;
      padding: 12px 28px;
      border-radius: 8px;
      text-decoration: none;
      font-weight: 600;
      font-size: 15px;
      transition: opacity 0.2s;
    }
    .btn:hover { opacity: 0.9; }
    .footer {
      margin-top: 32px;
      padding-top: 24px;
      border-top: 1px solid #e5e7eb;
      font-size: 12px;
      color: #9ca3af;
    }
  </style>
</head>
<body>
  <div class="card">
    <div class="icon">${icon}</div>
    <h1>${title}</h1>
    <p>${message}</p>
    <a href="${BASE_URL}/admin/jobs" class="btn">Go to Admin Dashboard</a>
    <div class="footer">
      ForgeCircle Admin &mdash; ${statusText === 'success' ? 'Action completed' : 'Action could not be completed'}
    </div>
  </div>
</body>
</html>`;

  return new Response(html, {
    status,
    headers: {
      'Content-Type': 'text/html',
      'Cache-Control': 'no-store',
    }
  });
}
