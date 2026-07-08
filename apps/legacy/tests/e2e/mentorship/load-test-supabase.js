#!/usr/bin/env node
/**
 * Lightweight Load Test — Mentorship Supabase REST API
 * Tests read endpoints with concurrent requests to verify latency
 * under modest load. Non-destructive (read-only queries).
 */

const SUPABASE_URL = process.env.VITE_SUPABASE_URL;
const SUPABASE_ANON_KEY = process.env.VITE_SUPABASE_ANON_KEY;

if (!SUPABASE_URL || !SUPABASE_ANON_KEY) {
  console.error('Error: VITE_SUPABASE_URL and VITE_SUPABASE_ANON_KEY must be set');
  process.exit(1);
}

const ENDPOINTS = [
  // Public mentor directory (approved mentors only)
  `${SUPABASE_URL}/rest/v1/mentors?select=*&status=eq.approved&limit=20`,
  // Mentorship requests with relationships (public filtered by RLS)
  `${SUPABASE_URL}/rest/v1/mentorship_requests?select=*&limit=10`,
  // Active relationships
  `${SUPABASE_URL}/rest/v1/mentorship_relationships?select=*&status=eq.active&limit=10`,
];

async function fetchEndpoint(url, token) {
  const start = performance.now();
  const res = await fetch(url, {
    headers: {
      'apikey': SUPABASE_ANON_KEY,
      'Authorization': token ? `Bearer ${token}` : '',
      'Accept': 'application/json',
    },
  });
  const ms = performance.now() - start;
  return { status: res.status, ms: Math.round(ms), ok: res.ok };
}

async function runBatch(label, token, concurrency, iterations) {
  const latencies = [];
  for (let i = 0; i < iterations; i++) {
    const promises = ENDPOINTS.map(url =>
      fetchEndpoint(url, token)
    );
    const results = await Promise.all(promises);
    results.forEach(r => latencies.push(r.ms));
  }
  const sorted = latencies.sort((a, b) => a - b);
  const avg = Math.round(sorted.reduce((a, b) => a + b, 0) / sorted.length);
  const p50 = sorted[Math.floor(sorted.length * 0.5)];
  const p95 = sorted[Math.floor(sorted.length * 0.95)];
  const p99 = sorted[Math.floor(sorted.length * 0.99)];
  const errors = sorted.filter(ms => ms > 5000).length;
  console.log(
    `${label}: ${sorted.length} reqs | avg=${avg}ms p50=${p50}ms p95=${p95}ms p99=${p99}ms | errors(>5s)=${errors}`
  );
  return { avg, p50, p95, p99, errors, total: sorted.length };
}

async function main() {
  console.log('=== Mentorship Supabase REST Load Test ===');
  console.log(`URL: ${SUPABASE_URL}`);
  console.log(`Endpoints: ${ENDPOINTS.length}`);
  console.log('');

  // 1. Anonymous read (public mentor directory only)
  const anon = await runBatch('anon', null, ENDPOINTS.length, 5);

  // 2. Authenticated read — login as student mentee
  const loginRes = await fetch(`${SUPABASE_URL}/auth/v1/token?grant_type=password`, {
    method: 'POST',
    headers: { 'apikey': SUPABASE_ANON_KEY, 'Content-Type': 'application/json' },
    body: JSON.stringify({
      email: process.env.E2E_STUDENT_MENTEE_EMAIL || 'forgeashtech@gmail.com',
      password: process.env.E2E_DEFAULT_PASSWORD || 'Ashwin@12345',
    }),
  });
  const loginJson = await loginRes.json();
  const token = loginJson.access_token;
  if (!token) {
    console.warn('Auth login failed — skipping authenticated load test');
    console.log(JSON.stringify(loginJson, null, 2));
  } else {
    const auth = await runBatch('auth', token, ENDPOINTS.length, 5);
    console.log('');
    console.log('=== Thresholds ===');
    const allOk = anon.errors === 0 && auth.errors === 0 && anon.p95 < 3000 && auth.p95 < 3000;
    console.log(allOk ? 'PASS: All latency thresholds met (p95 < 3000ms, 0 errors)' : 'WARN: Some thresholds exceeded');
  }
}

main().catch(e => {
  console.error(e);
  process.exit(1);
});
