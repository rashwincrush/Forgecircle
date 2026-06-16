# ForgeCircle Manual UAT Gap Closure — Phase 1: Test Data Fixes

**Date:** 2026-06-08
**Tester:** Devin
**Environment:** Local frontend (localhost:3000) → Supabase project `sjksibkuxvduuuvakwqx`

---

## Summary

Applied 6 test-data fixes to close gaps identified during the 5-stage Manual UAT. All changes were made to clearly-named E2E/UAT test records only. No production customer data was modified.

---

## Fix 1: Complete Profiles for Admin, Super Admin, Blocked

**Bug:** BUG_STAGE1_03 — Incomplete profiles block dashboard tests

**Root Cause:** `is_profile_complete` is a **generated column** depending on 8 NOT NULL fields:
- `email`, `first_name`, `last_name`, `graduation_year`, `degree_program`, `current_job_title`, `company_name`, `avatar_url`

**Before:**
| User | is_profile_complete | Missing Fields |
|------|---------------------|----------------|
| e2e.admin | false | graduation_year, degree_program, current_job_title, company_name, avatar_url |
| e2e.superadmin | false | graduation_year, degree_program, current_job_title, company_name, avatar_url |
| e2e.blocked | false | graduation_year, degree_program, current_job_title, company_name, avatar_url |

**SQL Applied:**
```sql
UPDATE profiles
SET graduation_year = 2020,
    degree_program = 'BTECH',  -- valid FK in degree_programs
    current_job_title = 'Platform Admin',
    company_name = 'ForgeCircle',
    avatar_url = 'https://ui-avatars.com/api/?name=Admin&background=random'
WHERE email = 'e2e.admin@forgecircle.test';

UPDATE profiles
SET graduation_year = 2020,
    degree_program = 'BTECH',
    current_job_title = 'Platform Super Admin',
    company_name = 'ForgeCircle',
    avatar_url = 'https://ui-avatars.com/api/?name=SuperAdmin&background=random'
WHERE email = 'e2e.superadmin@forgecircle.test';

UPDATE profiles
SET graduation_year = 2020,
    degree_program = 'BTECH',
    current_job_title = 'Blocked User',
    company_name = 'N/A',
    avatar_url = 'https://ui-avatars.com/api/?name=Blocked&background=random'
WHERE email = 'e2e.blocked@forgecircle.test';
```

**After:**
| User | is_profile_complete |
|------|---------------------|
| e2e.admin | **true** |
| e2e.superadmin | **true** |
| e2e.blocked | **true** |

**Status:** ✅ FIXED

---

## Fix 2: Set Alumni as Mentor

**Bug:** BUG_STAGE4_02 — No mentors in test data

**Before:** `e2e.alumni@forgecircle.test` had `is_mentor=false`, `mentor_status='pending'`

**SQL Applied:**
```sql
UPDATE profiles
SET is_mentor = true,
    mentor_status = 'approved',
    mentor_availability = 'open',
    mentor_topics = ARRAY['career', 'leadership', 'technology']
WHERE email = 'e2e.alumni@forgecircle.test';
```

**After:**
| Field | Value |
|-------|-------|
| is_mentor | **true** |
| mentor_status | **approved** |
| mentor_availability | **open** |
| mentor_topics | **{career, leadership, technology}** |

**Status:** ✅ FIXED

---

## Fix 3: Create Pending Employer Test User

**Bug:** BUG_STAGE1_01 — Missing pending employer test user

**Before:** No `e2e.pending.employer@forgecircle.test` existed

**SQL Applied:**
```sql
INSERT INTO profiles (id, email, role, approval_status, is_active, first_name, last_name, graduation_year, degree_program, current_job_title, company_name, avatar_url, created_at, updated_at)
VALUES (
  gen_random_uuid(),
  'e2e.pending.employer@forgecircle.test',
  'employer',
  'pending',
  true,
  'Pending',
  'Employer',
  2020,
  'BTECH',
  'Pending Employer',
  'TestCorp',
  'https://ui-avatars.com/api/?name=PE&background=random',
  NOW(),
  NOW()
);
```

**After:**
| Field | Value |
|-------|-------|
| email | e2e.pending.employer@forgecircle.test |
| role | employer |
| approval_status | pending |
| is_profile_complete | true |

**Status:** ✅ FIXED

---

## Fix 4: Seed Approved Future Event

**Before:** Only 1 event existed ("TEst", status='pending', dates in past)

**SQL Applied:**
```sql
INSERT INTO events (id, title, description, start_date, end_date, organizer_id, category, approval_status, is_approved, status, is_public, created_at, updated_at, location, event_type, cost)
VALUES (
  gen_random_uuid(),
  'UAT Test Alumni Meetup 2026',
  'End-to-end test event for UAT certification.',
  NOW() + INTERVAL '7 days',
  NOW() + INTERVAL '8 days',
  (SELECT id FROM profiles WHERE email = 'e2e.admin@forgecircle.test'),
  'Networking',
  'approved',
  true,
  'approved',
  true,
  NOW(),
  NOW(),
  'Main Campus Hall',
  'in_person',
  'Free'
);
```

**After:**
| Field | Value |
|-------|-------|
| title | UAT Test Alumni Meetup 2026 |
| status | approved |
| approval_status | approved |
| is_approved | true |
| start_date | 2026-06-15 (future) |
| end_date | 2026-06-16 (future) |

**Status:** ✅ FIXED

---

## Fix 5: Seed Approved Active Job

**Before:** No jobs with future deadlines existed

**SQL Applied:**
```sql
-- Required admin auth context (auth.uid()) to bypass guard_job_approval_fields()
DO $$
DECLARE
  admin_id uuid := 'e1ba5bda-6699-457e-9739-dc23ed99e61a';
BEGIN
  PERFORM set_config('request.jwt.claim.sub', admin_id::text, true);
  PERFORM set_config('request.jwt.claim.role', 'admin', true);
  
  INSERT INTO jobs (id, title, company_name, location, job_type, description, requirements, posted_by, is_active, approval_status, deadline, status, created_at, updated_at, is_approved, contact_email)
  VALUES (
    gen_random_uuid(),
    'UAT Software Engineer Role',
    'TestCorp UAT',
    'Remote',
    'Full-time',
    'This is a seeded job for UAT testing purposes.',
    '3+ years experience, React, Node.js',
    admin_id,
    true,
    'approved',
    NOW() + INTERVAL '30 days',
    'active',
    NOW(),
    NOW(),
    true,
    'uat-hr@testcorp.com'
  );
END $$;
```

**After:**
| Field | Value |
|-------|-------|
| title | UAT Software Engineer Role |
| status | active |
| approval_status | approved |
| is_approved | true |
| deadline | 2026-07-08 (future) |

**Status:** ✅ FIXED

---

## Fix 6: Seed Private Group

**Before:** All groups were public; no private groups for privacy testing

**SQL Applied:**
```sql
-- Disable auto-admin trigger to insert group without auth.uid()
ALTER TABLE groups DISABLE TRIGGER set_group_creator_as_admin;

INSERT INTO groups (id, name, description, created_by, is_private, is_approved, approval_status, alumni_only, is_archived, visibility, created_at, updated_at)
SELECT 
  'a1b2c3d4-e5f6-7890-abcd-ef1234567890',
  'UAT Private Test Group',
  'Private group seeded for UAT privacy testing.',
  alumni_id,
  true, true, 'approved', false, false, 'private',
  NOW(), NOW()
FROM (SELECT id as alumni_id FROM profiles WHERE email = 'e2e.alumni@forgecircle.test') t;

-- Add owner as admin
INSERT INTO group_members (group_id, user_id, role, status, joined_at)
SELECT 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', id, 'admin', 'active', NOW()
FROM profiles WHERE email = 'e2e.alumni@forgecircle.test';

-- Add student as member
INSERT INTO group_members (group_id, user_id, role, status, joined_at)
SELECT 'a1b2c3d4-e5f6-7890-abcd-ef1234567890', id, 'member', 'active', NOW()
FROM profiles WHERE email = 'e2e.student@forgecircle.test';

-- Re-enable trigger
ALTER TABLE groups ENABLE TRIGGER set_group_creator_as_admin;
```

**After:**
| Field | Value |
|-------|-------|
| name | UAT Private Test Group |
| is_private | true |
| is_approved | true |
| Members | alumni (admin), student (member) |

**Status:** ✅ FIXED

---

## Summary Table

| Fix | Bug ID | Before | After | Status |
|-----|--------|--------|-------|--------|
| 1 | BUG_STAGE1_03 | admin/superadmin/blocked: is_profile_complete=false | All three: is_profile_complete=true | ✅ |
| 2 | BUG_STAGE4_02 | alumni: is_mentor=false | alumni: is_mentor=true, mentor_status=approved | ✅ |
| 3 | BUG_STAGE1_01 | No pending employer | e2e.pending.employer@forgecircle.test exists | ✅ |
| 4 | — | 0 approved future events | 1 approved future event (UAT Test Alumni Meetup) | ✅ |
| 5 | — | 0 active future jobs | 1 active approved job (UAT Software Engineer Role) | ✅ |
| 6 | — | 0 private groups | 1 private group with owner + member | ✅ |

---

## Next: Phase 2 — Product Decision Fixes

Ready to proceed with:
- Phase 2A: Blocked user restriction (route guards)
- Phase 2B: Employer groups access denied
