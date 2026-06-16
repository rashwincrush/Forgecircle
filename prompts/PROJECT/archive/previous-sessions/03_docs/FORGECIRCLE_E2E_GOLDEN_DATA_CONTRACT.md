# ForgeCircle E2E Golden Data Contract
**Golden Dataset Regression Suite**

Version: 1.0
Created: 2026-06-05
Project ID: sjksibkuxvduuuvakwqx

---

## 1. E2E_RUN_ID FORMAT

### Format
```
E2E_RUN_ID = "e2e-{timestamp}-{random}"
Example: "e2e-20260605-abc123"
```

### Usage
- All E2E users have email pattern: `e2e-{role}-{index}@{E2E_RUN_ID}.forgecircle.test`
- All E2E-created records include `e2e_run_id` column where available
- Cleanup queries filter by `e2e_run_id` or email pattern

### Environment Variable
```bash
E2E_RUN_ID="e2e-$(date +%Y%m%d)-$(openssl rand -hex 3)"
```

---

## 2. E2E USERS PER ROLE AND STATE

### Naming Convention
```
Email: e2e-{role}-{index}@{E2E_RUN_ID}.forgecircle.test
Password: E2E_Test_Pass_123!
```

### User Definitions

#### Students (5 users)
| Index | Email | Role | Approval Status | Verification | Notes |
|-------|-------|------|----------------|---------------|-------|
| 0 | e2e-student-0@{E2E_RUN_ID}.forgecircle.test | student | approved | verified | Primary test student |
| 1 | e2e-student-1@{E2E_RUN_ID}.forgecircle.test | student | approved | verified | Job applicant |
| 2 | e2e-student-2@{E2E_RUN_ID}.forgecircle.test | student | approved | verified | Event attendee |
| 3 | e2e-student-3@{E2E_RUN_ID}.forgecircle.test | student | pending | pending | Pending approval test |
| 4 | e2e-student-4@{E2E_RUN_ID}.forgecircle.test | student | rejected | rejected | Rejected account test |

#### Alumni (5 users)
| Index | Email | Role | Approval Status | Mentor Status | Notes |
|-------|-------|------|----------------|---------------|-------|
| 0 | e2e-alumni-0@{E2E_RUN_ID}.forgecircle.test | alumni | approved | approved | Primary mentor |
| 1 | e2e-alumni-1@{E2E_RUN_ID}.forgecircle.test | alumni | approved | approved | Secondary mentor |
| 2 | e2e-alumni-2@{E2E_RUN_ID}.forgecircle.test | alumni | approved | pending | Pending mentor |
| 3 | e2e-alumni-3@{E2E_RUN_ID}.forgecircle.test | alumni | approved | null | Non-mentor alumni |
| 4 | e2e-alumni-4@{E2E_RUN_ID}.forgecircle.test | alumni | pending | null | Pending approval |

#### Employers (5 users)
| Index | Email | Role | Approval Status | Company | Notes |
|-------|-------|------|----------------|---------|-------|
| 0 | e2e-employer-0@{E2E_RUN_ID}.forgecircle.test | employer | approved | TechCorp E2E | Primary employer |
| 1 | e2e-employer-1@{E2E_RUN_ID}.forgecircle.test | employer | approved | DataInc E2E | Secondary employer |
| 2 | e2e-employer-2@{E2E_RUN_ID}.forgecircle.test | employer | approved | StartupXYZ E2E | Startup employer |
| 3 | e2e-employer-3@{E2E_RUN_ID}.forgecircle.test | employer | pending | PendingCo | Pending approval |
| 4 | e2e-employer-4@{E2E_RUN_ID}.forgecircle.test | employer | rejected | RejectedCo | Rejected account |

#### Admins (2 users)
| Index | Email | Role | Notes |
|-------|-------|------|-------|
| 0 | e2e-admin-0@{E2E_RUN_ID}.forgecircle.test | admin | Primary admin |
| 1 | e2e-admin-1@{E2E_RUN_ID}.forgecircle.test | admin | Secondary admin |

#### Super Admin (1 user)
| Index | Email | Role | Notes |
|-------|-------|------|-------|
| 0 | e2e-superadmin-0@{E2E_RUN_ID}.forgecircle.test | super_admin | Super admin |

---

## 3. REQUIRED SEED RECORDS PER TABLE

### profiles Table
**Required:** 18 records (5 students + 5 alumni + 5 employers + 2 admins + 1 super_admin)

**Columns:**
```typescript
{
  id: uuid,
  email: string,  // e2e-{role}-{index}@{E2E_RUN_ID}.forgecircle.test
  first_name: string,  // E2E {Role} {Index}
  last_name: string,  // TestUser
  full_name: string,  // E2E {Role} {Index} TestUser
  role: app_role_enum,  // student, alumni, employer, admin, super_admin
  is_approved: boolean,  // true for approved, false for pending
  alumni_verification_status: text,  // approved, pending, rejected
  mentor_status: text,  // approved, pending, null
  mentee_status: text,  // approved, pending, null
  is_mentor: boolean,  // true for mentors
  is_employer: boolean,  // true for employers
  company_name: string,  // for employers
  company_website: string,  // for employers
  industry: string,  // for employers
  graduation_year: integer,  // for alumni/students
  degree: string,  // for alumni/students
  major: string,  // for alumni/students
  current_position: string,  // for alumni
  current_company: string,  // for alumni
  location: string,  // for all
  bio: string,  // for all
  avatar_url: string,  // optional
  e2e_run_id: string,  // E2E_RUN_ID
  created_at: timestamptz,
  updated_at: timestamptz
}
```

### events Table
**Required:** 5 records

**Event Types:**
- 2 upcoming events
- 1 ongoing event
- 2 past events

**Columns:**
```typescript
{
  id: uuid,
  title: string,  // E2E Event {Index} - {Type}
  description: string,
  short_description: string,
  start_date: timestamptz,
  end_date: timestamptz,
  venue: string,
  location: string,
  event_type: text,  // in-person, virtual, hybrid
  is_virtual: boolean,
  virtual_link: string,
  organizer_id: uuid,  // e2e-admin-0
  organizer_name: string,
  organizer_email: string,
  category: string,
  tags: text[],
  featured_image_url: string,
  sponsor_info: string,
  e2e_run_id: string,
  created_at: timestamptz,
  updated_at: timestamptz
}
```

### event_attendees Table
**Required:** 10 records

**RSVP Status Distribution:**
- 5 going (upcoming events)
- 2 attended (past events)
- 2 cancelled
- 1 not_going

**Columns:**
```typescript
{
  id: uuid,
  event_id: uuid,  // FK to events
  user_id: uuid,  // FK to profiles
  attendance_status: text,  // going, attended, cancelled, not_going
  wants_to_volunteer: boolean,
  e2e_run_id: string,
  created_at: timestamptz,
  updated_at: timestamptz
}
```

### event_feedback Table
**Required:** 3 records (for past events attended)

**Columns:**
```typescript
{
  id: uuid,
  event_id: uuid,  // FK to events
  user_id: uuid,  // FK to profiles
  rating: integer,  // 1-5
  comments: string,
  e2e_run_id: string,
  created_at: timestamptz,
  updated_at: timestamptz
}
```

### jobs Table
**Required:** 5 records

**Job Status Distribution:**
- 2 open jobs
- 2 closed jobs
- 1 draft job

**Columns:**
```typescript
{
  id: uuid,
  title: string,  // E2E Job {Index} - {Position}
  description: string,
  summary: string,
  responsibilities: text[],
  requirements: text[],
  benefits: text[],
  skills: text[],
  nice_to_have_skills: text[],
  industry: string,
  department: string,
  location: string,
  job_type: text,  // full-time, part-time, contract, internship
  experience_level: text,  // entry, mid, senior, executive
  work_mode: text,  // remote, on-site, hybrid
  salary_min: integer,
  salary_max: integer,
  salary_display_inr: string,
  salary_range: string,
  application_deadline: timestamptz,
  posted_by: uuid,  // FK to profiles (employer)
  status: text,  // open, closed, draft
  contact_name: string,
  contact_email: string,
  contact_phone: string,
  about_the_company: string,
  company_logo_url: string,
  e2e_run_id: string,
  created_at: timestamptz,
  updated_at: timestamptz
}
```

### job_applications Table
**Required:** 10 records

**Application Status Distribution:**
- 3 pending
- 2 accepted
- 2 rejected
- 3 withdrawn

**Columns:**
```typescript
{
  id: uuid,
  job_id: uuid,  // FK to jobs
  applicant_id: uuid,  // FK to profiles (student/alumni)
  status: text,  // pending, accepted, rejected, withdrawn
  cover_letter: string,
  resume_url: string,
  applied_at: timestamptz,
  updated_at: timestamptz,
  e2e_run_id: string
}
```

### job_alerts Table
**Required:** 3 records

**Columns:**
```typescript
{
  id: uuid,
  user_id: uuid,  // FK to profiles
  criteria: jsonb,  // { keywords: [], location: "", job_type: "" }
  is_active: boolean,
  e2e_run_id: string,
  created_at: timestamptz,
  updated_at: timestamptz
}
```

### groups Table
**Required:** 5 records

**Group Types:**
- 2 public groups
- 3 private groups

**Columns:**
```typescript
{
  id: uuid,
  name: string,  // E2E Group {Index} - {Topic}
  description: string,
  creator_id: uuid,  // FK to profiles (alumni)
  is_private: boolean,
  category: string,
  tags: text[],
  image_url: string,
  e2e_run_id: string,
  created_at: timestamptz,
  updated_at: timestamptz
}
```

### group_memberships Table
**Required:** 5 records

**Membership Status Distribution:**
- 3 active members
- 2 pending requests

**Columns:**
```typescript
{
  id: uuid,
  group_id: uuid,  // FK to groups
  user_id: uuid,  // FK to profiles
  role: text,  // admin, member
  status: text,  // active, pending
  e2e_run_id: string,
  created_at: timestamptz,
  updated_at: timestamptz
}
```

### connections Table
**Required:** 10 records

**Connection Status Distribution:**
- 5 pending (3 sent, 2 received)
- 3 accepted
- 2 declined

**Columns:**
```typescript
{
  id: uuid,
  requester_id: uuid,  // FK to profiles
  receiver_id: uuid,  // FK to profiles
  status: text,  // pending, accepted, declined, removed
  pending_side: text,  // sent, received
  e2e_run_id: string,
  created_at: timestamptz,
  updated_at: timestamptz
}
```

### mentorship_requests Table
**Required:** 5 records

**Request Status Distribution:**
- 2 pending
- 1 accepted
- 1 declined
- 1 cancelled

**Columns:**
```typescript
{
  id: uuid,
  mentor_id: uuid,  // FK to profiles (alumni with mentor_status=approved)
  mentee_id: uuid,  // FK to profiles (student/alumni)
  status: text,  // pending, accepted, declined, cancelled
  message: string,
  e2e_run_id: string,
  created_at: timestamptz,
  updated_at: timestamptz
}
```

### mentorship_relationships Table
**Required:** 2 records (from accepted requests)

**Columns:**
```typescript
{
  id: uuid,
  mentor_id: uuid,  // FK to profiles
  mentee_id: uuid,  // FK to profiles
  status: text,  // active, paused, completed
  start_date: date,
  end_date: date,
  goals: text[],
  e2e_run_id: string,
  created_at: timestamptz,
  updated_at: timestamptz
}
```

### dm_threads Table
**Required:** 5 records

**Columns:**
```typescript
{
  id: uuid,
  created_by: uuid,  // FK to profiles
  e2e_run_id: string,
  created_at: timestamptz,
  updated_at: timestamptz
}
```

### dm_messages Table
**Required:** 15 records (3 messages per thread)

**Columns:**
```typescript
{
  id: uuid,
  thread_id: uuid,  // FK to dm_threads
  sender_id: uuid,  // FK to profiles
  content: string,
  e2e_run_id: string,
  created_at: timestamptz,
  updated_at: timestamptz
}
```

### dm_participants Table
**Required:** 10 records (2 participants per thread)

**Columns:**
```typescript
{
  id: uuid,
  thread_id: uuid,  // FK to dm_threads
  user_id: uuid,  // FK to profiles
  can_send: boolean,  // true if connected
  e2e_run_id: string,
  created_at: timestamptz,
  updated_at: timestamptz
}
```

### notifications Table
**Required:** 10 records (sample notifications)

**Columns:**
```typescript
{
  id: uuid,
  user_id: uuid,  // FK to profiles
  type: text,  // connection_request, job_application, event_rsvp, etc.
  title: string,
  body: string,
  is_read: boolean,
  action_url: string,
  e2e_run_id: string,
  created_at: timestamptz,
  updated_at: timestamptz
}
```

---

## 4. EXPECTED RELATIONSHIPS

### User → Content Relationships
- **e2e-admin-0** creates all events
- **e2e-employer-0,1,2** create jobs
- **e2e-alumni-0,1** create groups
- **e2e-student-0,1,2** apply to jobs
- **e2e-student-0,1,2** RSVP to events
- **e2e-alumni-0,1** are mentors
- **e2e-student-0,1** request mentorship
- **e2e-student-0,1** connect with alumni

### Connection Flow
1. e2e-student-0 requests connection to e2e-alumni-0 (pending sent)
2. e2e-alumni-0 requests connection to e2e-student-1 (pending received)
3. e2e-student-2 and e2e-alumni-1 are connected (accepted)
4. e2e-student-3 requested connection to e2e-alumni-2 (declined)
5. e2e-student-4 and e2e-alumni-3 were connected (removed)

### Job Application Flow
1. e2e-employer-0 posts 2 open jobs
2. e2e-student-0 applies to job-0 (pending)
3. e2e-student-1 applies to job-0 (accepted)
4. e2e-student-2 applies to job-1 (rejected)
5. e2e-student-0 applies to job-1 (withdrawn)

### Event RSVP Flow
1. e2e-admin-0 creates 5 events
2. e2e-student-0 RSVPs to event-0 (going)
3. e2e-student-1 RSVPs to event-0 (going)
4. e2e-student-2 RSVPs to event-1 (attended, past event)
5. e2e-student-0 RSVPs to event-2 (cancelled)

### Mentorship Flow
1. e2e-alumni-0 is approved mentor
2. e2e-student-0 requests mentorship (pending)
3. e2e-student-1 requests mentorship from e2e-alumni-1 (accepted → relationship)
4. e2e-student-2 requests mentorship (declined)
5. e2e-student-3 cancelled mentorship request

### Messaging Flow
1. Thread between e2e-student-0 and e2e-alumni-0 (connected, can_send=true)
2. Thread between e2e-student-1 and e2e-alumni-1 (connected, can_send=true)
3. Thread between e2e-student-2 and e2e-alumni-2 (not connected, can_send=false)
4. Thread between e2e-employer-0 and e2e-student-0 (connected via job)
5. Thread between e2e-admin-0 and e2e-student-1 (admin communication)

---

## 5. EXPECTED PERMISSIONS

### Student Permissions
- ✅ access:dashboard
- ✅ view:alumni_directory
- ✅ access:events
- ✅ view:jobs
- ✅ apply:jobs
- ✅ request:mentorship
- ✅ access:groups
- ✅ message:users (if connected)
- ✅ access:profile_settings
- ❌ post:jobs
- ❌ events:create
- ❌ groups:create
- ❌ approve_users
- ❌ approve_content
- ❌ manage_settings

### Alumni Permissions
- ✅ access:dashboard
- ✅ view:alumni_directory
- ✅ access:events
- ✅ events:create
- ✅ view:jobs
- ✅ apply:jobs
- ✅ request:mentorship
- ✅ access:groups
- ✅ groups:create
- ✅ message:users (if connected)
- ✅ access:profile_settings
- ❌ post:jobs (unless employer)
- ❌ approve_users
- ❌ approve_content
- ❌ manage_settings

### Employer Permissions
- ✅ access:dashboard
- ✅ access:events
- ✅ view:jobs
- ✅ post:jobs
- ✅ view:job_applications
- ✅ message:users (if connected)
- ✅ access:profile_settings
- ❌ view:alumni_directory (redirected to jobs)
- ❌ access:groups (redirected to events)
- ❌ events:create
- ❌ request:mentorship
- ❌ approve_users
- ❌ approve_content
- ❌ manage_settings

### Admin Permissions
- ✅ All user-facing permissions
- ✅ approve_users
- ✅ approve_content
- ✅ manage_settings
- ❌ Super admin exclusive functions

### Super Admin Permissions
- ✅ All permissions
- ✅ System administration
- ✅ Role changes
- ✅ Feedback reports

---

## 6. CLEANUP STRATEGY

### Cleanup Order (Reverse Dependency)
1. **Notifications** - No FK dependencies
2. **dm_messages** - Depends on dm_threads
3. **dm_participants** - Depends on dm_threads
4. **dm_threads** - Depends on profiles
5. **job_applications** - Depends on jobs and profiles
6. **job_alerts** - Depends on profiles
7. **job_alert_matches** - Depends on job_alerts and jobs
8. **event_feedback** - Depends on events and profiles
9. **event_attendees** - Depends on events and profiles
10. **events** - Depends on profiles
11. **mentorship_relationships** - Depends on mentorship_requests and profiles
12. **mentorship_requests** - Depends on profiles
13. **group_memberships** - Depends on groups and profiles
14. **groups** - Depends on profiles
15. **connections** - Depends on profiles
16. **profiles** - Root table

### Cleanup Query Pattern
```sql
-- Pattern for tables with e2e_run_id column
DELETE FROM {table}
WHERE e2e_run_id = $1;

-- Pattern for tables without e2e_run_id (use email pattern)
DELETE FROM {table}
WHERE user_id IN (
  SELECT id FROM profiles
  WHERE email LIKE $1
);

-- Pattern for tables with creator_id/posted_by/organizer_id
DELETE FROM {table}
WHERE creator_id IN (
  SELECT id FROM profiles
  WHERE email LIKE $1
)
OR posted_by IN (
  SELECT id FROM profiles
  WHERE email LIKE $1
)
OR organizer_id IN (
  SELECT id FROM profiles
  WHERE email LIKE $1
);
```

### Email Pattern for Cleanup
```
LIKE 'e2e-%@{E2E_RUN_ID}.forgecircle.test'
```

### Tables to Skip (Never Clean)
- **profile_approval_audit** - Audit trail
- **email_queue** - Auto-processed
- **email_templates** - System
- **ai_usage_logs** - Analytics

### Transaction Safety
All cleanup operations must run in a single transaction:
```sql
BEGIN;
-- All DELETE statements
COMMIT;
-- On error: ROLLBACK;
```

### Auth Cleanup
After database cleanup, delete auth.users:
```typescript
const { error } = await supabase.auth.admin.deleteUser(
  userId
);
```

---

## 7. SEED DATA GENERATION RULES

### Date Generation
- **Current date**: Use new Date()
- **Upcoming events**: start_date = current + 1-7 days
- **Past events**: start_date = current - 7-30 days
- **Ongoing events**: start_date = current - 1 hour, end_date = current + 1 hour
- **Job deadlines**: current + 14-30 days for open jobs
- **Mentorship start_date**: current date
- **Mentorship end_date**: current + 6 months

### UUID Generation
Use consistent UUIDs based on E2E_RUN_ID:
```typescript
const generateUUID = (suffix: string) => {
  const hash = crypto.createHash('sha256')
    .update(`${E2E_RUN_ID}-${suffix}`)
    .digest('hex');
  return `${hash.substring(0, 8)}-${hash.substring(8, 12)}-${hash.substring(12, 16)}-${hash.substring(16, 20)}-${hash.substring(20, 32)}`;
};
```

### Content Generation
- **Names**: E2E {Role} {Index} TestUser
- **Emails**: e2e-{role}-{index}@{E2E_RUN_ID}.forgecircle.test
- **Titles**: E2E {Entity} {Index} - {Descriptor}
- **Descriptions**: Auto-generated placeholder text
- **Locations**: Major Indian cities (Chennai, Bangalore, Mumbai, Delhi)
- **Companies**: TechCorp E2E, DataInc E2E, StartupXYZ E2E

### Status Logic
- **Approved users**: is_approved = true, alumni_verification_status = 'approved'
- **Pending users**: is_approved = false, alumni_verification_status = 'pending'
- **Rejected users**: is_approved = false, alumni_verification_status = 'rejected'
- **Approved mentors**: mentor_status = 'approved', is_mentor = true
- **Pending mentors**: mentor_status = 'pending', is_mentor = false

---

## 8. VALIDATION CHECKS

### Post-Seed Validation
After seeding, validate:
1. **User count**: 18 profiles created
2. **Role distribution**: 5 students, 5 alumni, 5 employers, 2 admins, 1 super_admin
3. **Event count**: 5 events with correct date ranges
4. **Job count**: 5 jobs with correct status
5. **Connection count**: 10 connections with correct status
6. **Mentorship count**: 5 requests, 2 relationships
7. **Message count**: 5 threads, 15 messages, 10 participants
8. **RSVP count**: 10 event_attendees
9. **Application count**: 10 job_applications
10. **E2E_RUN_ID consistency**: All records tagged correctly

### Validation Queries
```sql
-- Count profiles by role
SELECT role, COUNT(*) FROM profiles WHERE email LIKE $1 GROUP BY role;

-- Count events by type
SELECT
  CASE
    WHEN start_date > NOW() THEN 'upcoming'
    WHEN end_date < NOW() THEN 'past'
    ELSE 'ongoing'
  END as type,
  COUNT(*)
FROM events WHERE e2e_run_id = $1 GROUP BY type;

-- Count connections by status
SELECT status, COUNT(*) FROM connections WHERE e2e_run_id = $1 GROUP BY status;

-- Verify E2E_RUN_ID consistency
SELECT COUNT(*) FROM events WHERE e2e_run_id = $1;
```

---

## 9. ERROR HANDLING

### Seed Errors
- **Duplicate email**: Skip, log warning
- **FK violation**: Rollback, log error, halt
- **Constraint violation**: Rollback, log error, halt
- **Auth failure**: Rollback, log error, halt

### Cleanup Errors
- **Record not found**: Continue (idempotent)
- **FK violation**: Log warning, continue
- **Auth deletion failure**: Log warning, continue
- **Transaction timeout**: Retry with exponential backoff

### Retry Strategy
- **Max retries**: 3
- **Backoff**: 1s, 2s, 4s
- **On final failure**: Log critical, exit with error code 1

---

## 10. SECURITY CONSIDERATIONS

### E2E User Isolation
- E2E users never interact with production users
- E2E users have distinct email domain
- E2E_RUN_ID ensures temporal isolation

### Permission Testing
- Test permission boundaries explicitly
- Verify role-based access control
- Test approval/rejection flows
- Test blocking/unblocking

### Data Privacy
- E2E data is synthetic
- No real PII in seed data
- Cleanup removes all E2E traces
- Audit logs preserved for compliance

---

## 11. PERFORMANCE CONSIDERATIONS

### Seed Performance
- Batch inserts where possible (100 records per batch)
- Use prepared statements
- Disable triggers during seed (if safe)
- Re-enable triggers after seed

### Cleanup Performance
- Use indexed columns (e2e_run_id, email)
- Batch deletes (1000 records per batch)
- Use transactions for atomicity
- Vacuum after cleanup (if needed)

### Concurrent Test Safety
- Use unique E2E_RUN_ID per test run
- Implement row-level locking where needed
- Avoid race conditions in seed/cleanup

---

## 12. MAINTENANCE

### Contract Updates
- Update when schema changes
- Update when new features added
- Update when permissions change
- Version control all changes

### Deprecation Policy
- Deprecated features marked in contract
- Tests for deprecated features skipped
- Cleanup removes deprecated data
- Documentation updated

---

## 13. REFERENCES

### Schema Reference
- Full schema: `/supabase/migrations/`
- Types: `/supabase/types/database.types.ts`
- RLS policies: Individual migration files

### Feature Reference
- Routes: `/frontend/src/App.js`
- Components: `/frontend/src/components/`
- Pages: `/frontend/src/pages/`
- API: `/frontend/src/api/`

### Test Reference
- E2E tests: `/frontend/tests/e2e/`
- Fixtures: `/frontend/tests/fixtures/`
- Utils: `/frontend/tests/utils/`

---

## 14. APPENDIX: SAMPLE DATA

### Sample Profile (Student)
```json
{
  "id": "uuid",
  "email": "e2e-student-0@e2e-20260605-abc123.forgecircle.test",
  "first_name": "E2E Student 0",
  "last_name": "TestUser",
  "full_name": "E2E Student 0 TestUser",
  "role": "student",
  "is_approved": true,
  "alumni_verification_status": "approved",
  "graduation_year": 2025,
  "degree": "B.Tech",
  "major": "Computer Science",
  "location": "Chennai",
  "bio": "E2E test student account",
  "e2e_run_id": "e2e-20260605-abc123"
}
```

### Sample Event
```json
{
  "id": "uuid",
  "title": "E2E Event 0 - Tech Talk",
  "description": "E2E test event",
  "start_date": "2026-06-10T10:00:00Z",
  "end_date": "2026-06-10T12:00:00Z",
  "venue": "Auditorium A",
  "location": "Chennai",
  "event_type": "in-person",
  "organizer_id": "uuid",
  "organizer_name": "E2E Admin 0 TestUser",
  "e2e_run_id": "e2e-20260605-abc123"
}
```

### Sample Job
```json
{
  "id": "uuid",
  "title": "E2E Job 0 - Software Engineer",
  "description": "E2E test job posting",
  "industry": "Technology",
  "location": "Bangalore",
  "job_type": "full-time",
  "experience_level": "mid",
  "work_mode": "hybrid",
  "salary_min": 800000,
  "salary_max": 1200000,
  "posted_by": "uuid",
  "status": "open",
  "e2e_run_id": "e2e-20260605-abc123"
}
```

---

**End of Golden Data Contract**
