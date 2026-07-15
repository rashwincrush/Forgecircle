#!/usr/bin/env node
/**
 * fix_auth_users_remaining.js — Creates remaining users that weren't created in the first batch
 */
const fs = require('fs');
const path = require('path');

const SUPABASE_URL = 'https://sjksibkuxvduuuvakwqx.supabase.co';
const API_KEY = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InNqa3NpYmt1eHZkdXV1dmFrd3F4Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzYyMzc3OTMsImV4cCI6MjA5MTgxMzc5M30.WgDipf1uz1eRwVDjI2hc-J80lGPtZV_eGfeahpkLw68';
const PASSWORD = 'SeedPass123!';

const personas = JSON.parse(
  fs.readFileSync(path.join(__dirname, 'personas.json'), 'utf8')
).personas.filter(p => p.role !== 'guest');

// Load existing mapping
const mappingPath = path.join(__dirname, 'auth_id_mapping.json');
const existingMapping = JSON.parse(fs.readFileSync(mappingPath, 'utf8'));
const alreadyCreated = new Set(existingMapping.filter(r => r.status === 'OK').map(r => r.email));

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
  const results = [...existingMapping];
  
  for (const p of personas) {
    if (alreadyCreated.has(p.email)) continue;
    
    const oldId = p.id;
    const email = p.email;
    
    try {
      const signupResult = await signupUser(email, PASSWORD);
      const newId = signupResult.id;
      
      if (!newId) {
        console.log(`FAIL: ${email} — ${JSON.stringify(signupResult)}`);
        results.push({ email, oldId, newId: null, status: 'FAIL' });
      } else {
        console.log(`SIGNUP OK: ${email} — old=${oldId} new=${newId}`);
        results.push({ email, oldId, newId, status: 'OK' });
      }
    } catch (err) {
      console.log(`ERROR: ${email} — ${err.message}`);
      results.push({ email, oldId, newId: null, status: 'ERROR' });
    }
    
    // 3 second delay to avoid rate limiting
    await new Promise(r => setTimeout(r, 3000));
  }
  
  fs.writeFileSync(mappingPath, JSON.stringify(results, null, 2));
  console.log(`\nOK: ${results.filter(r => r.status === 'OK').length}`);
  console.log(`FAIL: ${results.filter(r => r.status !== 'OK').length}`);
}

main().catch(console.error);
