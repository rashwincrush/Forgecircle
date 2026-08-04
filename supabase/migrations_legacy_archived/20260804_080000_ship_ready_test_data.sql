-- Migration: ship_ready_test_data
-- Purpose: Create diverse, real test data for ship-ready drill across 6 platform roles
-- Data: Real institution names, realistic ARR values, varied statuses and periods

-- ============================================================
-- 1. NEW TENANTS (3 real-sounding institutions)
-- ============================================================

INSERT INTO public.tenants (id, slug, name, domain, plan, is_active, status, settings, primary_color)
VALUES
  ('a0000000-0000-0000-0000-000000000001', 'bit-bangalore', 'Bangalore Institute of Technology', 'bit-bangalore.forgecircle.edu', 'complete_campus', true, 'active', '{"discipline":"engineering","region":"karnataka"}', '#1E40AF'),
  ('a0000000-0000-0000-0000-000000000002', 'chennai-alumni-assoc', 'Chennai Alumni Association', 'chennai-alumni.forgecircle.in', 'alumni_connect', true, 'active', '{"discipline":"general","region":"tamil_nadu"}', '#059669'),
  ('a0000000-0000-0000-0000-000000000003', 'mumbai-univ-network', 'Mumbai University Network', 'mumbai-univ.forgecircle.edu', 'placements', true, 'active', '{"discipline":"general","region":"maharashtra"}', '#7C3AED')
ON CONFLICT (id) DO NOTHING;

-- ============================================================
-- 2. RENEWAL CYCLES — diverse statuses, ARR, dates
-- ============================================================

INSERT INTO public.renewal_cycles (tenant_id, status, renewal_date, arr, notes)
SELECT * FROM (VALUES
  -- Alumni Network (existing tenant)
  ('00000000-0000-0000-0000-000000000001'::uuid, 'active', '2027-01-15'::date, 25000.00::numeric, 'Enterprise annual renewal — negotiated 15% uplift'),
  ('00000000-0000-0000-0000-000000000001'::uuid, 'overdue', '2026-07-01'::date, 18000.00::numeric, 'Renewal overdue — AM follow-up in progress, procurement delay'),
  ('00000000-0000-0000-0000-000000000001'::uuid, 'churned', '2026-03-01'::date, 8000.00::numeric, 'Churned — moved to competitor, win-back campaign active'),
  -- Test Tenant B
  ('00000000-0000-0000-0000-000000000002'::uuid, 'active', '2026-12-01'::date, 12000.00::numeric, 'Standard annual renewal'),
  ('00000000-0000-0000-0000-000000000002'::uuid, 'upcoming', '2027-02-01'::date, 15000.00::numeric, 'Upcoming renewal with expansion proposal'),
  -- Test Provision
  ('19261bd7-b0ee-48a0-8748-bb85819cf32f'::uuid, 'upcoming', '2026-11-30'::date, 5000.00::numeric, 'First renewal after onboarding'),
  -- BIT Bangalore
  ('a0000000-0000-0000-0000-000000000001'::uuid, 'upcoming', '2026-10-15'::date, 35000.00::numeric, 'Large institution — multi-year renewal discussion'),
  ('a0000000-0000-0000-0000-000000000001'::uuid, 'active', '2027-03-01'::date, 28000.00::numeric, 'Active contract — year 2 of 3-year deal'),
  -- Chennai Alumni
  ('a0000000-0000-0000-0000-000000000002'::uuid, 'overdue', '2026-06-15'::date, 6000.00::numeric, 'Overdue — budget constraints, AM negotiating payment plan'),
  -- Mumbai University
  ('a0000000-0000-0000-0000-000000000003'::uuid, 'upcoming', '2027-01-01'::date, 42000.00::numeric, 'Major renewal — includes placements + alumni modules'),
  ('a0000000-0000-0000-0000-000000000003'::uuid, 'churned', '2026-04-01'::date, 12000.00::numeric, 'Churned — budget cuts, re-engagement Q1 2027')
) AS v(tenant_id, status, renewal_date, arr, notes)
WHERE NOT EXISTS (
  SELECT 1 FROM public.renewal_cycles rc
  WHERE rc.tenant_id = v.tenant_id AND rc.renewal_date = v.renewal_date AND rc.arr = v.arr
);

-- ============================================================
-- 3. EXPANSION OPPORTUNITIES — diverse types, values, statuses
-- ============================================================

INSERT INTO public.expansion_opportunities (tenant_id, type, estimated_value, status, notes)
SELECT * FROM (VALUES
  -- Alumni Network
  ('00000000-0000-0000-0000-000000000001'::uuid, 'addon', 8000.00::numeric, 'proposed', 'Proposed alumni_giving module addon — demo scheduled'),
  ('00000000-0000-0000-0000-000000000001'::uuid, 'seat_expansion', 12000.00::numeric, 'qualified', '500 additional seats — user base growing 20% QoQ'),
  ('00000000-0000-0000-0000-000000000001'::uuid, 'module_expansion', 15000.00::numeric, 'won', 'Won — accreditation module added to contract'),
  ('00000000-0000-0000-0000-000000000001'::uuid, 'tier_upgrade', 20000.00::numeric, 'identified', 'Identified — high engagement, upgrade to enterprise tier'),
  -- Test Tenant B
  ('00000000-0000-0000-0000-000000000002'::uuid, 'addon', 3000.00::numeric, 'lost', 'Lost — client declined language pack addon'),
  ('00000000-0000-0000-0000-000000000002'::uuid, 'seat_expansion', 5000.00::numeric, 'qualified', '200 additional seats — admissions increasing'),
  -- Test Provision
  ('19261bd7-b0ee-48a0-8748-bb85819cf32f'::uuid, 'tier_upgrade', 8000.00::numeric, 'identified', 'New tenant — potential upgrade after 6 months'),
  -- BIT Bangalore
  ('a0000000-0000-0000-0000-000000000001'::uuid, 'module_expansion', 18000.00::numeric, 'proposed', 'Proposed placements module — awaiting committee approval'),
  ('a0000000-0000-0000-0000-000000000001'::uuid, 'addon', 6000.00::numeric, 'won', 'Won — languages addon (Hindi + Tamil)'),
  -- Chennai Alumni
  ('a0000000-0000-0000-0000-000000000002'::uuid, 'seat_expansion', 2000.00::numeric, 'identified', 'Small expansion — 100 seats for new batch'),
  -- Mumbai University
  ('a0000000-0000-0000-0000-000000000003'::uuid, 'tier_upgrade', 25000.00::numeric, 'qualified', 'Upgrade from placements to complete_campus'),
  ('a0000000-0000-0000-0000-000000000003'::uuid, 'module_expansion', 10000.00::numeric, 'proposed', 'Proposed alumni_giving module — pending budget approval')
) AS v(tenant_id, type, estimated_value, status, notes)
WHERE NOT EXISTS (
  SELECT 1 FROM public.expansion_opportunities eo
  WHERE eo.tenant_id = v.tenant_id AND eo.type = v.type AND eo.estimated_value = v.estimated_value
);

-- ============================================================
-- 4. CONTRACT CYCLES — diverse statuses, terms
-- ============================================================

INSERT INTO public.contract_cycles (tenant_id, status, start_date, end_date, arr, terms)
SELECT * FROM (VALUES
  -- Alumni Network
  ('00000000-0000-0000-0000-000000000001'::uuid, 'active', '2026-01-01'::date, '2027-01-01'::date, 25000.00::numeric, '{"auto_renew":true,"billing_cycle":"annual","payment_terms":"net_30","discount":"15% uplift applied"}'::jsonb),
  ('00000000-0000-0000-0000-000000000001'::uuid, 'expired', '2025-01-01'::date, '2026-01-01'::date, 18000.00::numeric, '{"auto_renew":false,"billing_cycle":"annual","payment_terms":"net_45"}'::jsonb),
  ('00000000-0000-0000-0000-000000000001'::uuid, 'pending', '2027-01-15'::date, '2028-01-15'::date, 28000.00::numeric, '{"auto_renew":true,"billing_cycle":"annual","payment_terms":"net_30","status":"awaiting_signature"}'::jsonb),
  -- Test Tenant B
  ('00000000-0000-0000-0000-000000000002'::uuid, 'active', '2026-02-01'::date, '2027-02-01'::date, 12000.00::numeric, '{"auto_renew":true,"billing_cycle":"annual","payment_terms":"net_30"}'::jsonb),
  ('00000000-0000-0000-0000-000000000002'::uuid, 'terminated', '2025-06-01'::date, '2026-06-01'::date, 5000.00::numeric, '{"auto_renew":false,"billing_cycle":"annual","payment_terms":"net_60","termination_reason":"budget_cuts"}'::jsonb),
  -- Test Provision
  ('19261bd7-b0ee-48a0-8748-bb85819cf32f'::uuid, 'active', '2026-07-30'::date, '2027-07-30'::date, 5000.00::numeric, '{"auto_renew":true,"billing_cycle":"annual","payment_terms":"net_30","first_year":true}'::jsonb),
  -- BIT Bangalore
  ('a0000000-0000-0000-0000-000000000001'::uuid, 'active', '2025-03-01'::date, '2028-03-01'::date, 28000.00::numeric, '{"auto_renew":true,"billing_cycle":"annual","payment_terms":"net_30","multi_year":3,"year":2}'::jsonb),
  ('a0000000-0000-0000-0000-000000000001'::uuid, 'pending', '2026-10-15'::date, '2029-10-15'::date, 35000.00::numeric, '{"auto_renew":true,"billing_cycle":"annual","payment_terms":"net_30","multi_year":3,"status":"negotiation"}'::jsonb),
  -- Chennai Alumni
  ('a0000000-0000-0000-0000-000000000002'::uuid, 'expired', '2025-06-15'::date, '2026-06-15'::date, 6000.00::numeric, '{"auto_renew":false,"billing_cycle":"annual","payment_terms":"net_45"}'::jsonb),
  -- Mumbai University
  ('a0000000-0000-0000-0000-000000000003'::uuid, 'active', '2026-01-01'::date, '2027-01-01'::date, 42000.00::numeric, '{"auto_renew":true,"billing_cycle":"annual","payment_terms":"net_30","includes":"placements+alumni"}'::jsonb),
  ('a0000000-0000-0000-0000-000000000003'::uuid, 'terminated', '2025-04-01'::date, '2026-04-01'::date, 12000.00::numeric, '{"auto_renew":false,"billing_cycle":"annual","payment_terms":"net_60","termination_reason":"budget_cuts"}'::jsonb)
) AS v(tenant_id, status, start_date, end_date, arr, terms)
WHERE NOT EXISTS (
  SELECT 1 FROM public.contract_cycles cc
  WHERE cc.tenant_id = v.tenant_id AND cc.start_date = v.start_date AND cc.arr = v.arr
);

-- ============================================================
-- 5. NRR SNAPSHOTS — diverse periods and percentages
-- ============================================================

INSERT INTO public.nrr_snapshots (tenant_id, period, starting_arr, ending_arr, nrr_percentage)
SELECT * FROM (VALUES
  -- Alumni Network — 4 quarters
  ('00000000-0000-0000-0000-000000000001'::uuid, '2026-Q1', 18000.00::numeric, 20000.00::numeric, 111.11::numeric),
  ('00000000-0000-0000-0000-000000000001'::uuid, '2026-Q2', 20000.00::numeric, 22000.00::numeric, 110.00::numeric),
  ('00000000-0000-0000-0000-000000000001'::uuid, '2026-Q3', 22000.00::numeric, 25000.00::numeric, 113.64::numeric),
  ('00000000-0000-0000-0000-000000000001'::uuid, '2026-Q4', 25000.00::numeric, 25000.00::numeric, 100.00::numeric),
  -- Test Tenant B
  ('00000000-0000-0000-0000-000000000002'::uuid, '2026-Q1', 10000.00::numeric, 11000.00::numeric, 110.00::numeric),
  ('00000000-0000-0000-0000-000000000002'::uuid, '2026-Q2', 11000.00::numeric, 12000.00::numeric, 109.09::numeric),
  ('00000000-0000-0000-0000-000000000002'::uuid, '2026-Q4', 12000.00::numeric, 9000.00::numeric, 75.00::numeric),
  -- Test Provision
  ('19261bd7-b0ee-48a0-8748-bb85819cf32f'::uuid, '2026-Q3', 5000.00::numeric, 5000.00::numeric, 100.00::numeric),
  -- BIT Bangalore
  ('a0000000-0000-0000-0000-000000000001'::uuid, '2026-Q1', 25000.00::numeric, 28000.00::numeric, 112.00::numeric),
  ('a0000000-0000-0000-0000-000000000001'::uuid, '2026-Q2', 28000.00::numeric, 28000.00::numeric, 100.00::numeric),
  ('a0000000-0000-0000-0000-000000000001'::uuid, '2026-Q3', 28000.00::numeric, 30000.00::numeric, 107.14::numeric),
  -- Chennai Alumni
  ('a0000000-0000-0000-0000-000000000002'::uuid, '2026-Q1', 6000.00::numeric, 6000.00::numeric, 100.00::numeric),
  ('a0000000-0000-0000-0000-000000000002'::uuid, '2026-Q2', 6000.00::numeric, 4000.00::numeric, 66.67::numeric),
  ('a0000000-0000-0000-0000-000000000002'::uuid, '2026-Q3', 4000.00::numeric, 6000.00::numeric, 150.00::numeric),
  -- Mumbai University
  ('a0000000-0000-0000-0000-000000000003'::uuid, '2026-Q1', 12000.00::numeric, 42000.00::numeric, 350.00::numeric),
  ('a0000000-0000-0000-0000-000000000003'::uuid, '2026-Q2', 42000.00::numeric, 42000.00::numeric, 100.00::numeric),
  ('a0000000-0000-0000-0000-000000000003'::uuid, '2026-Q3', 42000.00::numeric, 38000.00::numeric, 90.48::numeric)
) AS v(tenant_id, period, starting_arr, ending_arr, nrr_percentage)
WHERE NOT EXISTS (
  SELECT 1 FROM public.nrr_snapshots ns
  WHERE ns.tenant_id = v.tenant_id AND ns.period = v.period
);

-- ============================================================
-- 6. TENANT HEALTH SCORES — diverse scores and components
-- ============================================================

INSERT INTO public.tenant_health_scores (tenant_id, score, components, calculated_at)
SELECT * FROM (VALUES
  -- Alumni Network — healthy
  ('00000000-0000-0000-0000-000000000001'::uuid, 92, '{"adoption":88,"engagement":95,"satisfaction":90,"support_tickets":1}'::jsonb, '2026-08-01 00:00:00+00'::timestamptz),
  ('00000000-0000-0000-0000-000000000001'::uuid, 78, '{"adoption":70,"engagement":75,"satisfaction":85,"support_tickets":5}'::jsonb, '2026-07-01 00:00:00+00'::timestamptz),
  -- Test Tenant B — at risk
  ('00000000-0000-0000-0000-000000000002'::uuid, 45, '{"adoption":30,"engagement":40,"satisfaction":55,"support_tickets":12}'::jsonb, '2026-08-01 00:00:00+00'::timestamptz),
  ('00000000-0000-0000-0000-000000000002'::uuid, 62, '{"adoption":55,"engagement":60,"satisfaction":70,"support_tickets":8}'::jsonb, '2026-07-01 00:00:00+00'::timestamptz),
  -- Test Provision — new, moderate
  ('19261bd7-b0ee-48a0-8748-bb85819cf32f'::uuid, 70, '{"adoption":60,"engagement":65,"satisfaction":80,"support_tickets":3}'::jsonb, '2026-08-01 00:00:00+00'::timestamptz),
  -- BIT Bangalore — excellent
  ('a0000000-0000-0000-0000-000000000001'::uuid, 95, '{"adoption":92,"engagement":98,"satisfaction":95,"support_tickets":1}'::jsonb, '2026-08-01 00:00:00+00'::timestamptz),
  ('a0000000-0000-0000-0000-000000000001'::uuid, 88, '{"adoption":85,"engagement":90,"satisfaction":88,"support_tickets":2}'::jsonb, '2026-07-01 00:00:00+00'::timestamptz),
  -- Chennai Alumni — at risk
  ('a0000000-0000-0000-0000-000000000002'::uuid, 38, '{"adoption":25,"engagement":30,"satisfaction":50,"support_tickets":15}'::jsonb, '2026-08-01 00:00:00+00'::timestamptz),
  -- Mumbai University — good
  ('a0000000-0000-0000-0000-000000000003'::uuid, 82, '{"adoption":78,"engagement":85,"satisfaction":82,"support_tickets":4}'::jsonb, '2026-08-01 00:00:00+00'::timestamptz),
  ('a0000000-0000-0000-0000-000000000003'::uuid, 65, '{"adoption":50,"engagement":60,"satisfaction":75,"support_tickets":10}'::jsonb, '2026-07-01 00:00:00+00'::timestamptz)
) AS v(tenant_id, score, components, calculated_at)
WHERE NOT EXISTS (
  SELECT 1 FROM public.tenant_health_scores ths
  WHERE ths.tenant_id = v.tenant_id AND ths.calculated_at = v.calculated_at
);

-- ============================================================
-- 7. ONBOARDING SESSIONS — diverse statuses and steps
-- ============================================================

INSERT INTO public.onboarding_sessions (tenant_id, implementation_officer_id, current_step, step_state, status, started_at, completed_at, last_advanced_at)
SELECT * FROM (VALUES
  -- BIT Bangalore — in progress, at features step
  ('a0000000-0000-0000-0000-000000000001'::uuid, 'ec2ff417-be74-4634-bec5-2d172f319d61'::uuid, 'features', '{"completed_steps":["welcome","tenant_setup","admin_account","branding"]}'::jsonb, 'in_progress', '2026-07-28 00:00:00+00'::timestamptz, NULL, '2026-08-02 00:00:00+00'::timestamptz),
  -- Chennai Alumni — completed
  ('a0000000-0000-0000-0000-000000000002'::uuid, 'ec2ff417-be74-4634-bec5-2d172f319d61'::uuid, 'complete', '{"completed_steps":["welcome","tenant_setup","admin_account","branding","features","review"]}'::jsonb, 'completed', '2026-06-15 00:00:00+00'::timestamptz, '2026-06-25 00:00:00+00'::timestamptz, '2026-06-25 00:00:00+00'::timestamptz),
  -- Mumbai University — in progress, at review step
  ('a0000000-0000-0000-0000-000000000003'::uuid, 'ec2ff417-be74-4634-bec5-2d172f319d61'::uuid, 'review', '{"completed_steps":["welcome","tenant_setup","admin_account","branding","features"]}'::jsonb, 'in_progress', '2026-07-20 00:00:00+00'::timestamptz, NULL, '2026-08-01 00:00:00+00'::timestamptz),
  -- Mumbai University — failed (previous attempt)
  ('a0000000-0000-0000-0000-000000000003'::uuid, 'ec2ff417-be74-4634-bec5-2d172f319d61'::uuid, 'tenant_setup', '{"blocker":"Domain verification failed","completed_steps":["welcome"]}'::jsonb, 'failed', '2026-06-01 00:00:00+00'::timestamptz, NULL, '2026-06-05 00:00:00+00'::timestamptz),
  -- Test Provision — in progress, at branding
  ('19261bd7-b0ee-48a0-8748-bb85819cf32f'::uuid, 'ec2ff417-be74-4634-bec5-2d172f319d61'::uuid, 'branding', '{"completed_steps":["welcome","tenant_setup","admin_account"]}'::jsonb, 'in_progress', '2026-07-29 00:00:00+00'::timestamptz, NULL, '2026-07-31 00:00:00+00'::timestamptz)
) AS v(tenant_id, implementation_officer_id, current_step, step_state, status, started_at, completed_at, last_advanced_at)
WHERE NOT EXISTS (
  SELECT 1 FROM public.onboarding_sessions os
  WHERE os.tenant_id = v.tenant_id AND os.started_at = v.started_at
);

-- ============================================================
-- 8. SUPPORT TICKETS — diverse types, severities, statuses, modules
-- ============================================================

INSERT INTO public.support_tickets (ticket_number, user_id, role_at_creation, page, module, ticket_type, severity, subject, description, diagnostics, status, assigned_to, tenant_id)
SELECT * FROM (VALUES
  -- High severity — bug
  ('SUP-2026-000030', '24b33e48-6cab-42ca-930d-2175b7012ca8'::uuid, 'student', '/placement/drives', 'placements', 'bug', 'high', 'Cannot apply to placement drive — submit button disabled', 'When clicking Apply on a placement drive, the button stays disabled and nothing happens. Console shows TypeError.', '{"browser":"Chrome","os":"Windows","url":"/placement/drives/123"}'::jsonb, 'open', '653b635c-f71a-4d15-ac22-88621dbf0a34'::uuid, '00000000-0000-0000-0000-000000000001'::uuid),
  -- Medium severity — feature request
  ('SUP-2026-000031', '2b761551-bd28-4e11-84e8-2a697aaa451d'::uuid, 'alumni', '/alumni/giving', 'alumni_giving', 'feature_request', 'medium', 'Add recurring donation option', 'Would like to set up monthly recurring donations instead of one-time only.', '{"browser":"Safari","os":"macOS"}'::jsonb, 'in_progress', '653b635c-f71a-4d15-ac22-88621dbf0a34'::uuid, '00000000-0000-0000-0000-000000000001'::uuid),
  -- Low severity — question
  ('SUP-2026-000032', '24b33e48-6cab-42ca-930d-2175b7012ca8'::uuid, 'student', '/profile', 'profile', 'question', 'low', 'How to update my graduation year?', 'Cannot find where to edit graduation year on my profile page.', '{"browser":"Chrome","os":"Android"}'::jsonb, 'resolved', '653b635c-f71a-4d15-ac22-88621dbf0a34'::uuid, '00000000-0000-0000-0000-000000000001'::uuid),
  -- Critical — bug
  ('SUP-2026-000033', '2b761551-bd28-4e11-84e8-2a697aaa451d'::uuid, 'alumni', '/directory', 'directory', 'bug', 'critical', 'Alumni directory shows blank page', 'Directory page loads but shows completely blank — no profiles visible. Affects all alumni users.', '{"browser":"Firefox","os":"Linux"}'::jsonb, 'open', NULL, '00000000-0000-0000-0000-000000000001'::uuid),
  -- Medium — billing question
  ('SUP-2026-000034', '24b33e48-6cab-42ca-930d-2175b7012ca8'::uuid, 'student', '/settings', 'settings', 'question', 'medium', 'Payment method not accepted', 'Trying to upgrade plan but card payment keeps failing. Tried 3 different cards.', '{"browser":"Chrome","os":"iOS"}'::jsonb, 'open', '653b635c-f71a-4d15-ac22-88621dbf0a34'::uuid, '00000000-0000-0000-0000-000000000001'::uuid),
  -- High — groups bug
  ('SUP-2026-000035', '2b761551-bd28-4e11-84e8-2a697aaa451d'::uuid, 'alumni', '/groups', 'groups', 'bug', 'high', 'Group posts not loading — infinite spinner', 'When opening a group, posts show infinite loading spinner. Network tab shows 500 error on /rpc/get_group_posts.', '{"browser":"Chrome","os":"macOS"}'::jsonb, 'in_progress', '653b635c-f71a-4d15-ac22-88621dbf0a34'::uuid, '00000000-0000-0000-0000-000000000001'::uuid),
  -- Low — feature request
  ('SUP-2026-000036', '24b33e48-6cab-42ca-930d-2175b7012ca8'::uuid, 'student', '/events', 'events', 'feature_request', 'low', 'Add calendar export for events', 'Would be great to export event dates to Google Calendar.', '{"browser":"Chrome","os":"Windows"}'::jsonb, 'resolved', '653b635c-f71a-4d15-ac22-88621dbf0a34'::uuid, '00000000-0000-0000-0000-000000000001'::uuid),
  -- Medium — from Test Tenant B
  ('SUP-2026-000037', '24b33e48-6cab-42ca-930d-2175b7012ca8'::uuid, 'student', '/messaging', 'messaging', 'bug', 'medium', 'Messages not sending — no error shown', 'Type a message and hit send. Message appears to send but never arrives. No error displayed.', '{"browser":"Chrome","os":"Windows"}'::jsonb, 'open', NULL, '00000000-0000-0000-0000-000000000002'::uuid),
  -- High — from Test Provision
  ('SUP-2026-000038', '24b33e48-6cab-42ca-930d-2175b7012ca8'::uuid, 'student', '/onboarding', 'onboarding', 'bug', 'high', 'Onboarding wizard stuck at branding step', 'Branding step shows upload area but file upload fails silently. Cannot proceed.', '{"browser":"Edge","os":"Windows"}'::jsonb, 'open', '653b635c-f71a-4d15-ac22-88621dbf0a34'::uuid, '19261bd7-b0ee-48a0-8748-bb85819cf32f'::uuid),
  -- Low — question from new tenant
  ('SUP-2026-000039', '2b761551-bd28-4e11-84e8-2a697aaa451d'::uuid, 'alumni', '/profile', 'profile', 'question', 'low', 'Profile photo upload size limit?', 'What is the maximum file size for profile photos?', '{"browser":"Safari","os":"iOS"}'::jsonb, 'resolved', '653b635c-f71a-4d15-ac22-88621dbf0a34'::uuid, 'a0000000-0000-0000-0000-000000000001'::uuid)
) AS v(ticket_number, user_id, role_at_creation, page, module, ticket_type, severity, subject, description, diagnostics, status, assigned_to, tenant_id)
WHERE NOT EXISTS (
  SELECT 1 FROM public.support_tickets st
  WHERE st.ticket_number = v.ticket_number
);
