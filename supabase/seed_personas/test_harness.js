#!/usr/bin/env node
/**
 * test_harness.js — Shared test utilities for ForgeCircle API testing
 * 
 * Provides:
 * - login(email, password) → { token, user, profile }
 * - queryTable(token, table, filters) → rows
 * - callRPC(token, fn, params) → result
 * - assert(condition, message) → void
 * - TestRunner class for organizing test results
 */

const SUPABASE_URL = 'https://sjksibkuxvduuuvakwqx.supabase.co';
const API_KEY = process.env.SUPABASE_ANON_KEY || 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InNqa3NpYmt1eHZkdXV1dmFrd3F4Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzYyMzc3OTMsImV4cCI6MjA5MTgxMzc5M30.WgDipf1uz1eRwVDjI2hc-J80lGPtZV_eGfeahpkLw68';
const PASSWORD = 'SeedPass123!';

// Persona emails by role
const PERSONAS = {
  alumni: [
    'arjun.mehta@forgecircle.edu',
    'priya.sharma@forgecircle.edu',
    'vikram.nair@forgecircle.edu',
    'ananya.reddy@forgecircle.edu',
    'rohan.gupta@forgecircle.edu',
  ],
  student: [
    'karthik.iyer@student.forgecircle.edu',
    'sneha.patel@student.forgecircle.edu',
    'aditya.verma@student.forgecircle.edu',
    'ishita.bose@student.forgecircle.edu',
    'rahul.singh@student.forgecircle.edu',
  ],
  employer: [
    'nisha.agarwal@techcorp.com',
    'suresh.krishnan@rapidsoft.in',
    'meera.joshi@greenleaf.in',
    'raj.malhotra@legacybank.in',
    'deepak.rao@innovelabs.ai',
  ],
  placement_officer: [
    'anil.kumar@forgecircle.edu',
    'fatima.sheikh@forgecircle.edu',
    'pradeep.saxena@forgecircle.edu',
    'geeta.pillai@forgecircle.edu',
  ],
  admin: [
    'kavita.menon@forgecircle.edu',
    'ramesh.bhat@forgecircle.edu',
    'pooja.chauhan@forgecircle.edu',
    'vivek.tiwari@forgecircle.edu',
  ],
  super_admin: [
    'narayan.i@forgecircle.edu',
    'shobha.d@forgecircle.edu',
    'krishna.m@forgecircle.edu',
    'uma.k@forgecircle.edu',
  ],
};

// Token cache
const tokenCache = new Map();

async function login(email, password = PASSWORD) {
  if (tokenCache.has(email)) {
    return tokenCache.get(email);
  }
  
  const resp = await fetch(`${SUPABASE_URL}/auth/v1/token?grant_type=password`, {
    method: 'POST',
    headers: {
      'apikey': API_KEY,
      'Content-Type': 'application/json',
    },
    body: JSON.stringify({ email, password }),
  });
  
  const data = await resp.json();
  if (!data.access_token) {
    throw new Error(`Login failed for ${email}: ${data.error_description || data.msg}`);
  }
  
  const session = { token: data.access_token, user: data.user, email };
  tokenCache.set(email, session);
  return session;
}

async function loginByRole(role, index = 0) {
  const emails = PERSONAS[role];
  if (!emails || !emails[index]) {
    throw new Error(`No persona for role=${role} index=${index}`);
  }
  return login(emails[index]);
}

function authHeaders(token) {
  return {
    'apikey': API_KEY,
    'Authorization': `Bearer ${token}`,
    'Content-Type': 'application/json',
  };
}

async function queryTable(token, table, { select = '*', filters = {}, limit = 100 } = {}) {
  let url = `${SUPABASE_URL}/rest/v1/${table}?select=${encodeURIComponent(select)}&limit=${limit}`;
  for (const [key, value] of Object.entries(filters)) {
    url += `&${key}=eq.${encodeURIComponent(value)}`;
  }
  
  const resp = await fetch(url, { headers: authHeaders(token) });
  const data = await resp.json();
  return { status: resp.status, data };
}

async function insertRow(token, table, body) {
  const resp = await fetch(`${SUPABASE_URL}/rest/v1/${table}`, {
    method: 'POST',
    headers: { ...authHeaders(token), 'Prefer': 'return=representation' },
    body: JSON.stringify(body),
  });
  const data = await resp.json();
  return { status: resp.status, data };
}

async function updateRow(token, table, filters, body) {
  let url = `${SUPABASE_URL}/rest/v1/${table}?`;
  for (const [key, value] of Object.entries(filters)) {
    url += `&${key}=eq.${encodeURIComponent(value)}`;
  }
  
  const resp = await fetch(url, {
    method: 'PATCH',
    headers: { ...authHeaders(token), 'Prefer': 'return=representation' },
    body: JSON.stringify(body),
  });
  const data = await resp.json();
  return { status: resp.status, data };
}

async function deleteRow(token, table, filters) {
  let url = `${SUPABASE_URL}/rest/v1/${table}?`;
  for (const [key, value] of Object.entries(filters)) {
    url += `&${key}=eq.${encodeURIComponent(value)}`;
  }
  
  const resp = await fetch(url, {
    method: 'DELETE',
    headers: authHeaders(token),
  });
  return { status: resp.status, data: resp.status === 204 ? null : await resp.json() };
}

async function callRPC(token, fn, params = {}) {
  const resp = await fetch(`${SUPABASE_URL}/rest/v1/rpc/${fn}`, {
    method: 'POST',
    headers: authHeaders(token),
    body: JSON.stringify(params),
  });
  const text = await resp.text();
  let data = null;
  if (text) {
    try { data = JSON.parse(text); } catch { data = text; }
  }
  return { status: resp.status, data };
}

// Test runner
class TestRunner {
  constructor(moduleName) {
    this.moduleName = moduleName;
    this.results = [];
    this.pass = 0;
    this.fail = 0;
    this.blocked = 0;
  }

  test(name, fn) {
    try {
      const result = fn();
      if (result === false) {
        this.fail++;
        this.results.push({ name, status: 'FAIL', error: 'Returned false' });
        console.log(`  FAIL: ${name}`);
      } else {
        this.pass++;
        this.results.push({ name, status: 'PASS' });
        console.log(`  PASS: ${name}`);
      }
    } catch (e) {
      this.fail++;
      this.results.push({ name, status: 'FAIL', error: e.message });
      console.log(`  FAIL: ${name} — ${e.message}`);
    }
  }

  async asyncTest(name, fn) {
    try {
      await fn();
      this.pass++;
      this.results.push({ name, status: 'PASS' });
      console.log(`  PASS: ${name}`);
    } catch (e) {
      this.fail++;
      this.results.push({ name, status: 'FAIL', error: e.message });
      console.log(`  FAIL: ${name} — ${e.message}`);
    }
  }

  block(name, reason) {
    this.blocked++;
    this.results.push({ name, status: 'BLOCKED', error: reason });
    console.log(`  BLOCKED: ${name} — ${reason}`);
  }

  expect(condition, message) {
    if (!condition) throw new Error(message);
  }

  expectStatus(resp, expected, context = '') {
    if (resp.status !== expected) {
      throw new Error(`Expected status ${expected}, got ${resp.status}${context ? ' — ' + context : ''} — ${JSON.stringify(resp.data).substring(0, 200)}`);
    }
  }

  expectArray(resp, context = '') {
    if (!Array.isArray(resp.data)) {
      throw new Error(`Expected array, got ${typeof resp.data}${context ? ' — ' + context : ''} — ${JSON.stringify(resp.data).substring(0, 200)}`);
    }
  }

  expectNonEmpty(arr, context = '') {
    if (!arr || arr.length === 0) {
      throw new Error(`Expected non-empty array${context ? ' — ' + context : ''}`);
    }
  }

  summary() {
    console.log(`\n=== ${this.moduleName} Summary ===`);
    console.log(`  PASS: ${this.pass} | FAIL: ${this.fail} | BLOCKED: ${this.blocked}`);
    return { module: this.moduleName, pass: this.pass, fail: this.fail, blocked: this.blocked, results: this.results };
  }
}

module.exports = {
  SUPABASE_URL,
  API_KEY,
  PASSWORD,
  PERSONAS,
  login,
  loginByRole,
  authHeaders,
  queryTable,
  insertRow,
  updateRow,
  deleteRow,
  callRPC,
  TestRunner,
};
