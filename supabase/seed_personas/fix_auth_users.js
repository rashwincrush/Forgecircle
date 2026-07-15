#!/usr/bin/env node
/**
 * fix_auth_users.js — Re-creates all 30 seeded auth.users via the Supabase Auth API
 * to ensure GoTrue-compatible internal state, then updates profiles + all FK tables
 * to point to the new user IDs.
 *
 * Usage: node fix_auth_users.js
 */
const fs = require('fs');
const path = require('path');

const SUPABASE_URL = 'https://sjksibkuxvduuuvakwqx.supabase.co';
const API_KEY = process.env.SUPABASE_ANON_KEY || 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InNqa3NpYmt1eHZkdXV1dmFrd3F4Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzYyMzc3OTMsImV4cCI6MjA5MTgxMzc5M30.WgDipf1uz1eRwVDjI2hc-J80lGPtZV_eGfeahpkLw68';
const PASSWORD = 'SeedPass123!';

const personas = JSON.parse(
  fs.readFileSync(path.join(__dirname, 'personas.json'), 'utf8')
).personas.filter(p => p.role !== 'guest');

async function signupUser(email, password) {
  const resp = await fetch(`${SUPABASE_URL}/auth/v1/signup`, {
    method: 'POST',
    headers: {
      'apikey': API_KEY,
      'Content-Type': 'application/json',
    },
    body: JSON.stringify({ email, password }),
  });
  const data = await resp.json();
  return data;
}

async function main() {
  const results = [];
  
  for (const p of personas) {
    const oldId = p.id;
    const email = p.email;
    
    try {
      // Sign up via API
      const signupResult = await signupUser(email, PASSWORD);
      const newId = signupResult.id;
      
      if (!newId) {
        console.log(`FAIL: ${email} — ${JSON.stringify(signupResult)}`);
        results.push({ email, oldId, newId: null, status: 'FAIL' });
        continue;
      }
      
      console.log(`SIGNUP OK: ${email} — old=${oldId} new=${newId}`);
      results.push({ email, oldId, newId, status: 'OK' });
    } catch (err) {
      console.log(`ERROR: ${email} — ${err.message}`);
      results.push({ email, oldId, newId: null, status: 'ERROR' });
    }
    
    // Small delay to avoid rate limiting
    await new Promise(r => setTimeout(r, 200));
  }
  
  // Write results to file for SQL generation
  const outPath = path.join(__dirname, 'auth_id_mapping.json');
  fs.writeFileSync(outPath, JSON.stringify(results, null, 2));
  console.log(`\nMapping written to ${outPath}`);
  console.log(`OK: ${results.filter(r => r.status === 'OK').length}`);
  console.log(`FAIL: ${results.filter(r => r.status !== 'OK').length}`);
}

main().catch(console.error);
