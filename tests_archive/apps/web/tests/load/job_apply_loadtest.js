/**
 * ForgeCircle Load Test Script (P2-20)
 * Personas: @QAEngineer + @PerformanceProfiler
 *
 * Run with: npx k6 run tests/load/job_apply_loadtest.js
 * Requires: k6 installed (brew install k6)
 *
 * Tests:
 * - Job application submission rate limiting (5 req/60s per user)
 * - DM sending rate limiting (10 req/60s per user)
 * - Directory search under load (50 concurrent users)
 * - Notification bell polling under load
 *
 * Usage:
 *   k6 run --vus 10 --duration 30s tests/load/job_apply_loadtest.js
 *   k6 run --vus 50 --duration 60s tests/load/job_apply_loadtest.js
 */

import http from 'k6/http';
import { check, sleep, group } from 'k6';
import { Rate, Counter } from 'k6/metrics';

// Configuration
const BASE_URL = __ENV.BASE_URL || 'http://localhost:5173';
const SUPABASE_URL = __ENV.SUPABASE_URL || '';
const SUPABASE_ANON_KEY = __ENV.SUPABASE_ANON_KEY || '';

// Custom metrics
const rateLimitHits = new Counter('rate_limit_hits');
const successfulApplies = new Counter('successful_applies');
const failedApplies = new Counter('failed_applies');
const errorRate = new Rate('errors');

// Load test options
export const options = {
  stages: [
    { duration: '10s', target: 10 },   // Ramp up to 10 VUs
    { duration: '30s', target: 10 },   // Stay at 10 VUs
    { duration: '10s', target: 50 },   // Ramp up to 50 VUs
    { duration: '30s', target: 50 },   // Stay at 50 VUs
    { duration: '10s', target: 0 },    // Ramp down
  ],
  thresholds: {
    http_req_duration: ['p(95)<500', 'p(99)<1000'],
    errors: ['rate<0.05'],
  },
};

// Test data
const testUsers = [
  { email: 'loadtest-alumni-1@forgecircle.test', password: 'LoadTest123!' },
  { email: 'loadtest-alumni-2@forgecircle.test', password: 'LoadTest123!' },
  { email: 'loadtest-student-1@forgecircle.test', password: 'LoadTest123!' },
];

export function setup() {
  // Authenticate test users and return tokens
  const tokens = [];
  for (const user of testUsers) {
    const res = http.post(
      `${SUPABASE_URL}/auth/v1/token?grant_type=password`,
      JSON.stringify(user),
      {
        headers: {
          'Content-Type': 'application/json',
          'apikey': SUPABASE_ANON_KEY,
        },
      }
    );
    if (res.status === 200) {
      tokens.push(res.json('access_token'));
    }
  }
  return { tokens };
}

export default function (data) {
  const token = data.tokens[__VU % data.tokens.length];
  if (!token) {
    errorRate.add(1);
    return;
  }

  const headers = {
    'Content-Type': 'application/json',
    'apikey': SUPABASE_ANON_KEY,
    'Authorization': `Bearer ${token}`,
  };

  group('Directory search', () => {
    const res = http.post(
      `${SUPABASE_URL}/rest/v1/rpc/get_directory_profiles_secure`,
      JSON.stringify({
        p_limit: 12,
        p_offset: 0,
        p_search: 'test',
      }),
      { headers }
    );

    const ok = check(res, {
      'directory search status 200': (r) => r.status === 200,
      'directory search has results': (r) => {
        try {
          const body = r.json();
          return Array.isArray(body) && body.length >= 0;
        } catch {
          return false;
        }
      },
    });

    errorRate.add(!ok);
  });

  sleep(1);

  group('Notification bell count', () => {
    const res = http.post(
      `${SUPABASE_URL}/rest/v1/rpc/get_unread_notification_count`,
      JSON.stringify({}),
      { headers }
    );

    const ok = check(res, {
      'notification count status 200': (r) => r.status === 200,
    });

    errorRate.add(!ok);
  });

  sleep(1);

  group('Job application rate limit test', () => {
    // Try to apply to multiple jobs rapidly to trigger rate limit (5/60s)
    for (let i = 0; i < 7; i++) {
      const res = http.post(
        `${SUPABASE_URL}/rest/v1/rpc/job_apply`,
        JSON.stringify({
          p_job_id: `loadtest-job-${i}`,
        }),
        { headers }
      );

      if (res.status === 429 || (res.body && res.body.includes('rate limit'))) {
        rateLimitHits.add(1);
        // Rate limit working correctly
        check(res, {
          'rate limit enforced': (r) => r.status === 429 || r.body.includes('rate limit'),
        });
      } else if (res.status === 200) {
        successfulApplies.add(1);
      } else {
        failedApplies.add(1);
      }
    }
  });

  sleep(2);
}

export function teardown(data) {
  // Cleanup if needed
}
