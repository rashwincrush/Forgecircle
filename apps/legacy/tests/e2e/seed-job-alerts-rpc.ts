/**
 * @fileoverview Seed dummy job alerts via RPC (same backend path as UI)
 * Does NOT insert directly into DB — uses create_job_alert RPC with auth.
 *
 * Usage:
 *   CANONICAL_TEST_PASSWORD=yourpassword npx ts-node tests/e2e/seed-job-alerts-rpc.ts
 */

import { createClient } from '@supabase/supabase-js';

// Load local env for Supabase credentials (this script runs outside CRA)
const path = require('path');
require('dotenv').config({ path: path.resolve(__dirname, '../../.env.local') });

const SUPABASE_URL = process.env.REACT_APP_SUPABASE_URL || 'https://sjksibkuxvduuuvakwqx.supabase.co';
const SUPABASE_ANON_KEY = process.env.REACT_APP_SUPABASE_ANON_KEY || '';

const SUPER_ADMIN = {
  email: process.env.ADMIN_TEST_EMAIL || 'ashwinproject2024@gmail.com',
  password: process.env.ADMIN_TEST_PASSWORD || process.env.CANONICAL_TEST_PASSWORD || '',
};

// 4 NEW random alerts (different from previous batch)
const NEW_ALERTS = [
  {
    alert_name: 'AI/ML Engineer - Deep Learning Focus',
    keywords: ['AI', 'Machine Learning', 'Deep Learning', 'Python', 'TensorFlow'],
    location: 'Hyderabad',
    job_type: 'full-time',
    experience_level: 'senior',
    min_salary: 1800000,
    max_salary: 3000000,
    frequency: 'weekly',
  },
  {
    alert_name: 'Cloud Solutions Architect - AWS/Azure',
    keywords: ['Cloud', 'AWS', 'Azure', 'DevOps', 'Kubernetes'],
    location: 'Pune',
    job_type: 'full-time',
    experience_level: 'senior',
    min_salary: 2000000,
    max_salary: 3500000,
    frequency: 'biweekly',
  },
  {
    alert_name: 'Data Scientist - Maritime Analytics',
    keywords: ['Data Science', 'Analytics', 'Python', 'SQL', 'Maritime'],
    location: 'Kochi',
    job_type: 'full-time',
    experience_level: 'mid',
    min_salary: 1000000,
    max_salary: 1800000,
    frequency: 'daily',
  },
  {
    alert_name: 'Cybersecurity SOC Analyst',
    keywords: ['Cybersecurity', 'SOC', 'Threat Intelligence', 'SIEM'],
    location: 'Delhi',
    job_type: 'full-time',
    experience_level: 'mid',
    min_salary: 900000,
    max_salary: 1600000,
    frequency: 'weekly',
  },
];

async function seed() {
  if (!SUPER_ADMIN.password) {
    console.error('❌ No password found. Set one of:');
    console.error('   ADMIN_TEST_PASSWORD=yourpassword');
    console.error('   CANONICAL_TEST_PASSWORD=yourpassword');
    process.exit(1);
  }

  const supabase = createClient(SUPABASE_URL, SUPABASE_ANON_KEY);

  console.log(`🔐 Signing in as ${SUPER_ADMIN.email}...`);
  const { data: authData, error: authError } = await supabase.auth.signInWithPassword({
    email: SUPER_ADMIN.email,
    password: SUPER_ADMIN.password,
  });

  if (authError || !authData.session) {
    console.error('❌ Login failed:', authError?.message || 'No session');
    process.exit(1);
  }

  console.log('✅ Signed in');

  for (const alert of NEW_ALERTS) {
    const { data, error } = await supabase.rpc('create_job_alert', {
      p_alert_name: alert.alert_name,
      p_keywords: alert.keywords,
      p_location: alert.location,
      p_job_type: alert.job_type,
      p_experience_level: alert.experience_level,
      p_min_salary: alert.min_salary,
      p_max_salary: alert.max_salary,
      p_frequency: alert.frequency,
      p_is_active: true,
    });

    if (error) {
      console.error(`❌ Failed to create "${alert.alert_name}":`, error.message);
    } else {
      console.log(`✅ Created: ${alert.alert_name}`);
    }
  }

  console.log('\n🎉 Done! Refresh /jobs/alerts to see the alerts.');
  process.exit(0);
}

seed();
